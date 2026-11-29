# OTA riêng cho panther-x2 — hai phương án

Bối cảnh: supervisor lấy **ota_url từ version JSON** do version-check service trả về
(`supervisor/updater.py::ota_url` — fixture chính chủ:
`"ota": "https://os-artifacts.home-assistant.io/{version}/{os_name}_{board}-{version}.raucb"`).
`machine=green` + version JSON mặc định → OS update tải image green chính chủ → giết WiFi.

## Phương án 1 — Chặn an toàn (không cần server)

Đơn giản nhất, khuyến nghị cho cá nhân cho tới khi có mirror:

Sửa image build (hoặc file `/etc/hosts` qua File editor — không bền qua OTA, chỉ trong
image build mới bền): trỏ các host version-check về `127.0.0.1`:

```
127.0.0.1 version.home-assistant.io
127.0.0.1 channels.home-assistant.io
127.0.0.1 os-artifacts.home-assistant.io
```

→ OS update không bao giờ tải được build green; nâng OS bằng flash installer mới.
HA Core/add-ons vẫn update bình thường (khác đường network).

Trong overlay HAOS: thêm file `board/panther-x2/rootfs-overlay/etc/hosts` —
Kiểm tra cơ chế rootfs-overlay của base trước (official hỗ trợ `BR2_ROOTFS_OVERLAY`
trong defconfig; hoặc thêm vào package `panther_firmware` ở trên — gọn nhất):
append dòng vào `panther-firmware.mk`:

```make
	echo "127.0.0.1 version.home-assistant.io" >> $(TARGET_DIR)/etc/hosts
	echo "127.0.0.1 channels.home-assistant.io" >> $(TARGET_DIR)/etc/hosts
	echo "127.0.0.1 os-artifacts.home-assistant.io" >> $(TARGET_DIR)/etc/hosts
```

## Phương án 2 — Mirror đầy đủ (theo mô hình HAOS-CN)

1. **Host mirror**: bất kỳ static server (nginx / GitHub Pages / Cloudflare R2).
   Layout bắt chước os-artifacts:

```
https://ota.<bạn>.duckdns.org/
├── version.json               ← template bên dưới, {board} = green
└── 18.4/haos_green-18.4.raucb  ← image CỦA BẠN (build panther với machine green)
```

2. `version.json` tối thiểu (đối chiếu `tests/fixtures/version_stable.json` trong
   repo supervisor):

```json
{
  "ota": "https://ota.<bạn>.duckdns.org/{version}/haos_green-{version}.raucb",
  "supervisor": "…", "homeassistant": "…", "hassos": "…"
}
```

3. **Chỉ version-check**: cách gọn nhất không cần đụng supervisor — giữ DNS chính chủ
   cho mọi thứ, chỉ redirect host version-check về mirror của bạn (hosts file hoặc
   router DNS wildcard), nội dung version.json trả về bản HAOS **của bạn**.
   OS update trong UI sẽ tải đúng file từ mirror.

4. Bảo trì: mirror phải luôn có `haos_green-<x>.raucb` KHỚP phiên bản đang publish,
   và file đó phải là build panther-x2 của bạn (đặt tên green vì supervisor xây URL
   theo machine id).

## Kiểm chứng

- Sau khi bật, `ha os info` (hoặc supervisor API `/info`) phải thấy `ota = <URL của bạn>`.
- Test update: dùng `ha os update` với bản mới trong mirror, theo dõi slot A/B (`/os/info`).
