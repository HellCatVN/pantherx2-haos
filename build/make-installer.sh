#!/usr/bin/env bash
# make-installer.sh — đóng gói installer image kiểu WaxGourd:
#   ophub Armbian shell (BOOT+ROOTFS) + haos*.img.xz + installer script ở /root
# Chạy trong Linux privileged (dùng build/run-linux.sh trên macOS).
# Cách dùng: make-installer.sh <haos.img.xz> [armbian-base.img.gz]
set -euo pipefail

HAOS_XZ="${1:?usage: make-installer.sh <haos.img.xz> [armbian-base.img.gz]}"
BASE_GZ="${2:-}"
WORK="$(mktemp -d /tmp/panther-installer.XXXXXX)"
REPO="$(cd "$(dirname "$0")/.." && pwd)"
OUT_DIR="${OUT_DIR:-$(cd "$(dirname "$0")/.." && pwd)/output-build}"
mkdir -p "$OUT_DIR"

[[ -f "$HAOS_XZ" ]] || { echo "Không thấy $HAOS_XZ" >&2; exit 1; }

# 1. Tải base ophub Armbian panther-x2 nếu không chỉ định
if [[ -z "$BASE_GZ" ]]; then
    BASE_GZ="$WORK/armbian-panther-x2.img.gz"
    # Link release ophub mới nhất cho panther-x2 (jammy, server) — cập nhật khi cần
    OPURL="${OPHUB_URL:-https://github.com/ophub/amlogic-s9xxx-armbian/releases/download/Armbian_jammy_save_2025.06/Armbian_25.02.0_rockchip_panther-x2_jammy_6.1.137_server_2025.06.01.img.gz}"
    echo "[download] $OPURL"
    curl -fL --retry 3 -o "$BASE_GZ" "$OPURL"
fi

# 2. Giải nén base
gunzip -k "$BASE_GZ"
BASE_IMG="${BASE_GZ%.gz}"

# 3. Loop-mount ROOTFS partition, tiêm installer + haos image
losetup -D || true
LOOP=$(losetup -f --show -P "$BASE_IMG")
cleanup() {
    umount "$MNT" 2>/dev/null || true
    kpartx -d "$LOOP" 2>/dev/null || true
    losetup -d "$LOOP" 2>/dev/null || true
}
trap cleanup EXIT

# chờ kernel partition scan (race với devtmpfs không udev)
for _ in $(seq 1 20); do
    [[ -b "${LOOP}p2" ]] && break
    partprobe "$LOOP" 2>/dev/null || blockdev --rereadpt "$LOOP" 2>/dev/null || true
    sleep 1
done
if [[ -b "${LOOP}p2" ]]; then
    ROOTFS="${LOOP}p2"
else
    kpartx -av "$LOOP"
    sleep 2
    ROOTFS="/dev/mapper/$(basename "$LOOP")p2"
fi
[[ -b "$ROOTFS" ]] || { ls -la /dev/mapper/ "${LOOP}"* 2>/dev/null; echo "Không xác định được p2" >&2; exit 1; }

MNT="$WORK/mnt"; mkdir -p "$MNT"
mount -o rw "$ROOTFS" "$MNT"

install -m 0755 "$REPO/installer/install-to-emmc.sh" "$MNT/root/"
cp "$HAOS_XZ" "$MNT/root/haos_panther-x2.img.xz"

# rc.local: tự chạy installer cuối boot (cơ chế WaxGourd — có countdown/auto-scan)
cat > "$MNT/etc/rc.local" <<'EOF'
#!/bin/sh -e
bash /etc/custom_service/start_service.sh 2>/dev/null || true
cd /root && ./install-to-emmc.sh --image ./haos_panther-x2.img.xz --yes --poweroff || \
    echo "Installer chưa chạy — vào shell root chạy tay"
exit 0
EOF
chmod +x "$MNT/etc/rc.local"

umount "$MNT"
losetup -d "$LOOP"

# 4. Xuất ra .img.gz
OUT="$OUT_DIR/pantherx2-installer-$(date +%Y%m%d).img.gz"
echo "[pack] $OUT"
gzip -c "$BASE_IMG" > "$OUT"
rm -rf "$WORK"
echo "Xong: $OUT"
echo "Flash ra TF card → boot Panther X2 → tự cài HAOS vào eMMC → tự poweroff."
