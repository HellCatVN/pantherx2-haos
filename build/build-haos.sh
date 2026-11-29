#!/usr/bin/env bash
# build-haos.sh — build HAOS cho panther-x2 từ source (chạy trên Linux x86-64, cần ~50GB disk + Docker)
# Cách dùng:
#   BASE=official ./build-haos.sh panther-x2    # nền home-assistant/operating-system
#   BASE=haos-cn  ./build-haos.sh panther-x2    # nền ha-china/HAOS-CN (đã có DTS + panther board)
set -euo pipefail

MACHINE="${1:?usage: build-haos.sh <machine-name>}"
BASE="${BASE:-official}"
OVERLAY_DIR="$(cd "$(dirname "$0")/../haos-machine" && pwd)"
BUILD_DIR="${BUILD_DIR:-$PWD/haos-build}"
REPO_DIR="$BUILD_DIR/operating-system"

case "$BASE" in
    official) REPO_URL="https://github.com/home-assistant/operating-system.git" ;;
    haos-cn)  REPO_URL="https://github.com/ha-china/HAOS-CN.git" ;;
    *) echo "BASE phải là official | haos-cn" >&2; exit 1 ;;
esac

mkdir -p "$BUILD_DIR"
if [[ -d "$REPO_DIR/.git" ]]; then
    git -C "$REPO_DIR" fetch --depth 1 origin "$(git -C "$REPO_DIR" rev-parse --abbrev-ref HEAD)"
else
    git clone --depth 1 "$REPO_URL" "$REPO_DIR"
fi
cd "$REPO_DIR"

echo "[1/4] Áp machine overlay: $OVERLAY_DIR/board/$MACHINE"
mkdir -p "buildroot-external/board"
rm -rf "buildroot-external/board/$MACHINE"
cp -r "$OVERLAY_DIR/board/$MACHINE" "buildroot-external/board/"

echo "[2/4] Áp firmware package (bắt buộc — WiFi sẽ chết nếu thiếu)"
mkdir -p "buildroot-external/package"
rm -rf "buildroot-external/package/panther_firmware"
cp -r "$OVERLAY_DIR/buildroot-external/package/panther_firmware" "buildroot-external/package/"

grep -q panther_firmware buildroot-external/Config.in 2>/dev/null || \
    echo 'source "$BR2_EXTERNAL_HAOS_PATH/package/panther_firmware/Config.in"' >> buildroot-external/Config.in
# external.mk của external tree: buildroot-external/external.mk (official) — kiểm tra cả package/external.mk
for mk in buildroot-external/external.mk buildroot-external/package/external.mk; do
    [[ -f "$mk" ]] || continue
    grep -q panther_firmware "$mk" || \
        echo "\$(eval \$(\$(call GENTARGETS,package,panther_firmware)))" >> "$mk"
done

echo "[3/4] Bật BR2_PACKAGE_PANTHER_FIRMWARE trong defconfig"
DEFC=$(grep -rl "BR2_PACKAGE_OS_AGENT\|BR2_PACKAGE_HASSIO\|BR2_TARGET_ROOTFS" \
        buildroot-external/configs/ 2>/dev/null | head -1 || true)
if [[ -z "$DEFC" ]]; then
    DEFC=$(ls buildroot-external/configs/*aarch64*defconfig 2>/dev/null | head -1 || true)
fi
[[ -n "$DEFC" ]] || { echo "Không tìm thấy defconfig — append tay BR2_PACKAGE_PANTHER_FIRMWARE=y"; exit 1; }
grep -q PANTHER_FIRMWARE "$DEFC" || echo "BR2_PACKAGE_PANTHER_FIRMWARE=y" >> "$DEFC"
echo "    defconfig: $DEFC"

echo "[4/4] Build (buildroot — mất 1-3 giờ tuỳ máy)"
# Repo chính chủ build bằng Docker: ./build.sh <machine>
if [[ -f "./build.sh" ]]; then
    ./build.sh "$MACHINE"
else
    make O="$BUILD_DIR/output" "hassos_${MACHINE}_defconfig" 2>/dev/null || \
    make O="$BUILD_DIR/output" panther_x2_defconfig
    make O="$BUILD_DIR/output" -j"$(nproc)"
fi

echo "Sản phẩm trong: $REPO_DIR/output/images/ hoặc release/ (tên: haos_panther-x2-*.img.xz)"
echo "Bước tiếp theo: build/make-installer.sh <file.img.xz>"
