#!/usr/bin/env bash
# build-local.sh — build HAOS panther-x2 từ source trong Docker arm64 local (iterate nhanh)
# Cách dùng: ./build/build-local.sh
# Env: BASE_URL, BASE_REF, MACHINE, DEFCONFIG, BUILD_DIR
set -euo pipefail

BASE_URL="${BASE_URL:-https://github.com/ha-china/HAOS-CN.git}"
BASE_REF="${BASE_REF:-main}"
MACHINE="${MACHINE:-panther-x2}"
DEFCONFIG="${DEFCONFIG:-panther_x2}"
REPO="$(cd "$(dirname "$0")/.." && pwd)"
WORK="${WORK:-$REPO/build-local}"
OS="$WORK/os"

log() { echo -e "[build-local] $*"; }

# 1. Clone base lần đầu (giữ lại giữa các lần build để không mất buildroot objects)
if [[ ! -d "$OS/.git" ]]; then
    log "Clone $BASE_URL ($BASE_REF)..."
    git clone --recursive --depth 1 -b "$BASE_REF" "$BASE_URL" "$OS"
fi

# 2. Áp overlay (mỗi lần chạy đều đồng bộ lại từ repo)
log "Áp overlay panther-x2..."
mkdir -p "$OS/buildroot-external/board" "$OS/buildroot-external/package"
rm -rf "$OS/buildroot-external/board/$MACHINE" "$OS/buildroot-external/package/panther_firmware"
cp -r "$REPO/haos-machine/board/$MACHINE" "$OS/buildroot-external/board/$MACHINE"
cp -r "$REPO/haos-machine/buildroot-external/package/panther_firmware" \
      "$OS/buildroot-external/package/panther_firmware"
cp "$REPO/haos-machine/configs/${DEFCONFIG}_defconfig" "$OS/buildroot-external/configs/"
grep -q panther_firmware "$OS/buildroot-external/Config.in" 2>/dev/null || \
    echo 'source "$BR2_EXTERNAL_HAOS_PATH/package/panther_firmware/Config.in"' \
        >> "$OS/buildroot-external/Config.in"

# 3. Builder image (Dockerfile.builder — lấy từ operating-system chính chủ, multi-arch)
log "Build builder image..."
docker build -f "$REPO/build/Dockerfile.builder" -t haos-panther-builder "$REPO/build"

# 4. Build (log đầy đủ ghi vào $OS/build.log để iterate)
log "Bắt đầu make ${DEFCONFIG}_defconfig && make -j\$(nproc) — log: $OS/build.log"
docker run --rm --platform linux/arm64 \
    -v "$OS":/build -v panther-build-cache:/cache \
    haos-panther-builder \
    bash -c "make ${DEFCONFIG}_defconfig && make -j\$(nproc) > /build/build.log 2>&1; rc=\$?; tail -40 /build/build.log; exit \$rc"

# 5. Thu outputs
log "Thu outputs..."
mkdir -p "$REPO/output-build/from-source"
find "$OS/output/images" -type f \( -name "*.img.xz" -o -name "*.img" -o -name "*.raucb" \) \
    -newer "$OS/Makefile" -exec cp -v {} "$REPO/output-build/from-source/" \; 2>/dev/null || \
find "$OS/output/images" -type f -exec ls -la {} \; 2>/dev/null || true
log "XONG (hoặc xem lỗi ở $OS/build.log — grep -nE 'ERROR|Error 2' build.log)"
