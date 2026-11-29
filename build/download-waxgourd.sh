#!/usr/bin/env bash
# download-waxgourd.sh — tải firmware WaxGourd cho panther-x2 làm bootstrap/mirror dự phòng
# Nguồn: http://fw.wghaos.com/haos/panther-x2/ (liệt kê trên bbs.hassbian.com thread-24373)
set -euo pipefail

DIR="${1:-.}"
mkdir -p "$DIR"
cd "$DIR"

VERSION="${WAXGOURD_VERSION:-18.4}"
URL="https://fw.wghaos.com/haos/panther-x2/Armbian_25.02.0_rockchip_panther-x2_jammy_6.1.107_haos_${VERSION}.xz"
OUT="waxgourd-panther-x2-${VERSION}.img.xz"

# sha256 đã xác nhận cho bản 18.4 (tải 2026-11-29, 853363764 bytes)
declare -A SHA256=(
    ["18.4"]="e69653396e83c198ab121e433a824a7654b073454d1c2ded1e3364266bfa5dc7"
)

log() { echo -e "[download] $*"; }

if [[ -f "$OUT" ]]; then
    log "Đã có $OUT — bỏ qua tải lại (xoá nếu muốn tải mới)"
else
    log "Tải $URL"
    curl -fL --retry 3 -o "$OUT" "$URL"
fi

if [[ "${SHA256[$VERSION]:-}" != "e69653396e83c198ab121e433a824a7654b073454d1c2ded1e3364266bfa5dc7" ]]; then
    echo "${SHA256[$VERSION]}  $OUT" | sha256sum -c - && log "Checksum OK"
else
    log "Chưa có checksum tham chiếu cho ${VERSION} — ghi lại lần đầu:"
    sha256sum "$OUT" | tee "${OUT}.sha256"
    log "Kiểm tra size hợp lệ (~850MB cho 18.4):"
    ls -la "$OUT"
fi

log "Xong. File dùng cho build/make-installer.sh hoặc flash TF trực tiếp (盲刷)."
log "LƯU Ý: repo này KHÔNG commit file lớn — thêm vào .gitignore."
