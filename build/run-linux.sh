#!/usr/bin/env bash
# run-linux.sh — chạy shell Linux privileged để build/pack image (trên macOS qua Docker)
# Loop devices + mount ext4 hoạt động bên trong Docker VM Linux.
set -euo pipefail
REPO="$(cd "$(dirname "$0")/.." && pwd)"

exec docker run -it --rm --privileged \
    --platform linux/arm64 \
    -v /dev:/dev \
    -v "$REPO:/repo" \
    debian:bookworm-slim \
    sh -c "apt-get update -qq >/dev/null 2>&1 && apt-get install -y -qq \
        xz-utils gzip jq dosfstools e2fsprogs kpartx udev strace curl ca-certificates \
        binutils bzip2 fdisk parted losetup >/dev/null 2>&1; \
        echo '== Linux build env sẵn sàng (/repo = repo của bạn) =='; exec bash"
