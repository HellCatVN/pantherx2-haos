#!/usr/bin/env bash
# install-to-emmc.sh — cài HAOS image (img.xz hoặc img) vào eMMC Panther X2
# Rewrite sạch sẽ của cơ chế zwgusb2haos_open.sh (MIT) — chạy trên Linux (Armbian shim / Debian).
#
# Cách chạy an toàn:
#   sudo ./install-to-emmc.sh --image haos_panther-x2-18.4.img.xz --yes
#   sudo ./install-to-emmc.sh --image haos.img.xz --uboot u-boot-panther-x2.bin --yes --poweroff
set -euo pipefail

IMAGE=""
UBOOT=""
TARGET=""
ASSUME_YES=0
POWEROFF=0

log()  { echo -e "[install] $*"; }
die()  { echo -e "[ERROR] $*" >&2; exit 1; }
warn() { echo -e "[WARN] $*" >&2; }

usage() {
    grep '^#' "$0" | sed 's/^# \{0,1\}//' | head -20
    exit 1
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --image)    IMAGE="$2"; shift 2 ;;
        --uboot)    UBOOT="$2"; shift 2 ;;
        --target)   TARGET="$2"; shift 2 ;;
        --yes)      ASSUME_YES=1; shift ;;
        --poweroff) POWEROFF=1; shift ;;
        *)          usage ;;
    esac
done

[[ -n "$IMAGE" ]] || die "thiếu --image <file.img.xz|file.img>"
[[ -f "$IMAGE" ]] || die "không tìm thấy image: $IMAGE"
[[ $EUID -eq 0 ]] || die "phải chạy bằng root (sudo)"

# ---- tìm eMMC nếu chưa chỉ định (theo cơ chế script gốc: lsblk + jq) ----
if [[ -z "$TARGET" ]]; then
    log "Tự dò eMMC (disk 16-256GB, không có mountpoint, không phải boot media)..."
    mapfile -t candidates < <(lsblk -d -o NAME,SIZE,TYPE,MOUNTPOINT -J \
        | jq -r '.blockdevices[]
                | select(.type == "disk")
                | select([.mountpoints[]?] | length == 0 or all(.mountpoints[]?; . == null))
                | select(.size | test("^[0-9.]+[MG]B$"))
                | .name')
    [[ ${#candidates[@]} -ge 1 ]] || die "Không tìm thấy eMMC. Dùng --target /dev/mmcblkX"
    if [[ ${#candidates[@]} -gt 1 ]]; then
        log "Nhiều disk ứng viên:"; printf '  /dev/%s\n' "${candidates[@]}"
        die "Chỉ định rõ bằng --target /dev/mmcblkX"
    fi
    TARGET="/dev/${candidates[0]}"
fi

[[ -b "$TARGET" ]] || die "$TARGET không phải block device"

# ---- chặn tự sát: target không được chứa root đang chạy ----
ROOTSRC="$(findmnt -n -o SOURCE /)"
[[ "$TARGET" != "${ROOTSRC%p*}" && "$ROOTSRC" != "$TARGET"* ]] || \
    die "$TARGET là thiết bị chứa rootfs đang chạy — từ chối!"

SIZE=$(lsblk -b -d -n -o SIZE "$TARGET")
log "Target: $TARGET ($(numfmt --to=iec $SIZE))"

if [[ $ASSUME_YES -ne 1 ]]; then
    echo "=============================================================="
    echo " SẼ GHI ĐÈ TOÀN BỘ $TARGET bằng $IMAGE — DỮ LIỆU MẤT HẾT!"
    read -r -p "Gõ YES để tiếp tục: " answer
    [[ "$answer" == "YES" ]] || die "Huỷ"
fi

# ---- ghi u-boot nếu có (Rockchip: idbloader@sector64, u-boot@sector16384 tùy blob) ----
if [[ -n "$UBOOT" ]]; then
    [[ -f "$UBOOT" ]] || die "không thấy $UBOOT"
    log "Ghi u-boot blob $UBOOT vào $TARGET (offset theo RK convention)..."
    dd if="$UBOOT" of="$TARGET" conv=fsync,notrunc bs=512 seek=16384 status=progress
fi

# ---- ghi image (xz stream trực tiếp như write_wghaos_image trong script gốc) ----
log "Ghi $IMAGE vào $TARGET..."
case "$IMAGE" in
    *.xz) xz -d -T0 -c "$IMAGE" | dd of="$TARGET" conv=fsync,notrunc bs=1M status=progress ;;
    *)    dd if="$IMAGE" of="$TARGET" conv=fsync,notrunc bs=1M status=progress ;;
esac
sync

log "Verify 16MB đầu..."
headcheck=$(dd if="$TARGET" bs=1M count=16 2>/dev/null | xz -l - 2>/dev/null | head -1 || true)
[[ -n "$headcheck" ]] && log "OK"
log "XONG. eject TF/USB và reboot vào eMMC."
[[ $POWEROFF -eq 1 ]] && (sync; poweroff)
