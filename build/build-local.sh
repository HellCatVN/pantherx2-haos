#!/usr/bin/env bash
# build-local.sh — build HAOS panther-x2 từ source trong Docker arm64 local (v2)
#
# Kiến trúc merge (giống cách HAOS-CN tự build):
#   official operating-system (18.4)     ← nền: Makefile, buildroot submodule, Dockerfile
#   + ha-china/HAOS-CN buildroot-external  ← machine panther/x2 + kernel config + DTS patch
#   + overlay của repo này                 ← firmware WiFi AP6212/panther,x2 + defconfig
#
# Source tree nằm trong Docker volume `panther-os-src` (filesystem của Docker VM —
# tránh bug virtiofs của Docker Desktop macOS: file tạo trên host bị make wildcard
# nhìn thấy thiếu/nham qua readdir cache).
#
# Cách dùng: BASE=haos-cn|official ./build/build-local.sh
# Env: OFFICIAL_REF (18.4), HAOSCN_REF (main), MACHINE_ID, VOL (volume name)
set -euo pipefail

BASE="${BASE:-haos-cn}"
OFFICIAL_REF="${OFFICIAL_REF:-18.4}"
HAOSCN_REF="${HAOSCN_REF:-main}"
BOARD_DIR="panther/x2"
DEFCONFIG="panther_x2"
REPO="$(cd "$(dirname "$0")/.." && pwd)"
VOL="${VOL:-panther-os-src}"
OUT="$REPO/output-build"

log() { echo -e "[build-local] $*"; }

# Output dir trên host (container → host ghi ngược: chiều này ổn)
mkdir -p "$OUT/from-source"

# Tất cả thao tác source tree chạy INSIDE container (volume VM-local)
log "Bắt đầu: clone + merge + overlay + make (chạy trong container arm64)..."
docker run --rm --platform linux/arm64 --entrypoint "" --privileged \
    -v "$VOL":/build -v "$VOL"-cache:/cache \
    -v /var/run/docker.sock:/var/run/docker.sock \
    -v "$REPO/haos-machine":/overlay:ro \
    -v "$OUT/from-source":/out \
    -e BASE="$BASE" -e OFFICIAL_REF="$OFFICIAL_REF" -e HAOSCN_REF="$HAOSCN_REF" \
    -e BOARD_DIR="$BOARD_DIR" -e DEFCONFIG="$DEFCONFIG" \
    haos-panther-builder \
    bash -c 'set -euo pipefail
OS=/build
log() { echo -e "[in-container] $*"; }

# 1. Nền official (giữ lại giữa các lần chạy)
if [[ ! -d "$OS/.git" ]]; then
    log "Clone home-assistant/operating-system ($OFFICIAL_REF)..."
    git config --global --add safe.directory '"'"'*'"'"'
    git clone --recursive --depth 1 -b "$OFFICIAL_REF" \
        https://github.com/home-assistant/operating-system.git "$OS"
fi

# 2. Merge HAOS-CN buildroot-external
if [[ "$BASE" == "haos-cn" ]]; then
    log "Clone + merge ha-china/HAOS-CN ($HAOSCN_REF)..."
    rm -rf /tmp/ext
    git clone --depth 1 -b "$HAOSCN_REF" https://github.com/ha-china/HAOS-CN.git /tmp/ext
    rsync -a /tmp/ext/buildroot-external/ "$OS/buildroot-external/"
fi

# 3. Overlay panther-x2 của repo này (ghi đè board/defconfig + thêm firmware package)
log "Áp overlay panther-x2..."
mkdir -p "$OS/buildroot-external/board" "$OS/buildroot-external/package"
rm -rf "$OS/buildroot-external/board/$BOARD_DIR" \
       "$OS/buildroot-external/package/panther_firmware"
cp -r /overlay/board/panther-x2 "$OS/buildroot-external/board/$BOARD_DIR"
cp -r /overlay/buildroot-external/package/panther_firmware \
      "$OS/buildroot-external/package/panther_firmware"
cp /overlay/configs/${DEFCONFIG}_defconfig "$OS/buildroot-external/configs/"
grep -q panther_firmware "$OS/buildroot-external/Config.in" 2>/dev/null || \
    echo "source \"\$BR2_EXTERNAL_HAOS_PATH/package/panther_firmware/Config.in\"" \
        >> "$OS/buildroot-external/Config.in"
# external.mk của official đã có: include $(sort $(wildcard package/*/*.mk))
# → package panther_firmware tự động được include, không cần đăng ký gì thêm

# 4. Build
log "make ${DEFCONFIG}_defconfig && make -j$(nproc)..."
make ${DEFCONFIG}_defconfig
make -j"$(nproc)" > /build/build.log 2>&1
log "make hoàn tất — outputs:"
ls -la "$OS/output/images/" 2>/dev/null || true

# 5. Copy outputs ra host mount
mkdir -p /out
cp -av "$OS/output/images/"* /out/ 2>/dev/null || \
    log "Không tìm thấy file output nào trong $OS/output/images"
' | tail -60

log "Xong. Outputs: $OUT/from-source/"
ls -la "$OUT/from-source/" 2>/dev/null || true
