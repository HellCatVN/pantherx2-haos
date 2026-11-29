# pantherx2 installer — bản build đầu tiên (2026-11-29)

## Đây là gì?

Installer image boot từ TF card, tự cài **HAOS 18.4** vào eMMC Panther X2 rồi tự tắt máy —
cơ chế y hệt 盲刷 của WaxGourd, nhưng installer là bản sạch đã decode + rewrite trong repo này.

Nội dung eMMC sau cài: **HAOS 18.4 (build WaxGourd, kernel 6.1.172-haos, RKNPU built-in,
WiFi AP6212 hoạt động)** — chính là bản đang chạy tốt trên hộp trước sự cố OTA.

## Cách dùng

1. Flash `pantherx2-installer-*.img.gz` ra TF card (≥8GB) bằng balenaEtcher / `dd`
2. Tắt hộp, cắm TF, cấp điện
3. Đợi: LED/nháy — installer tự `dd` HAOS vào eMMC rồi **tự poweroff** (~3-5 phút)
4. **Rút TF card**, bật lại → HAOS boot từ eMMC, WiFi sống lại
5. Khôi phục config: Settings → Backups → Restore từ Google Drive Backup của bạn

## ⚠️ Cảnh báo

- Cài đặt **ghi đè toàn bộ eMMC** — dữ liệu cũ biến mất (khôi phục được từ backup nếu có)
- **Rút TF sau khi poweroff** — nếu giữ TF, lần boot sau sẽ cài lại từ đầu
- OS-OTA: image này là build WaxGourd (machine=green) — **ĐỪNG bấm OS update** trong UI
  (đã chứng minh: OTA green chính chủ giết WiFi). Nâng OS = flash installer bản mới.
  Core + add-ons update bình thường.

## Files

| File | Mô tả |
|---|---|
| `pantherx2-installer-*.img.gz` | Installer image flash TF |
| `pantherx2-installer-*.img.gz.sha256` | Checksum |
| `haos_panther-x2_cn-18.4.release.*.img.xz` | HAOS image thuần (dd trực tiếp ra eMMC, không qua TF installer) |

## Credits

WaxGourd (冬瓜HA) — HAOS build + installer gốc MIT · ha-china/HAOS-CN — DTS mainline ·
ophub — Armbian shell · chi tiết: `FINDINGS.md` trong repo.
