# pantherx2-haos — Home Assistant OS tự build cho Panther X2 (RK3566)

Repo này cho phép bạn **build và duy trì image Home Assistant OS cho Panther X2 một cách độc lập**, dựa trên cơ chế đã reverse-engineer từ image của WaxGourd (冬瓜HAOS).

> Xem `FINDINGS.md` cho toàn bộ bằng chứng phân tích.

## Tại sao repo này tồn tại

WaxGourd HAOS là firmware cho thị trường Trung Quốc, download phụ thuộc `fw.wghaos.com`. Quan trọng hơn: image của họ khai báo `machine=green` nên **OS OTA về channel chính chủ sẽ giết WiFi** (thiếu firmware `panther,x2` + sai DTB) — đúng sự cố đã xảy ra 2026-11-29.

Repo này cung cấp:

1. **`assets/`** — các mảnh ghép đã extract từ image thật: DTB, firmware WiFi, installer script gốc (MIT)
2. **`haos-machine/`** — overlay machine `panther-x2` để cắm vào fork của `home-assistant/operating-system` (mô hình theo `ha-china/HAOS-CN` + **fix thiếu firmware WiFi** mà HAOS-CN chưa có)
3. **`build/`** — scripts: build HAOS từ source, đóng gói installer image, download bootstrap từ WaxGourd
4. **`installer/`** — script cài eMMC sạch sẽ, có thể đọc được (thay cho bản shc-mã-hóa)
5. **`ota/`** — hướng dẫn mirror OTA riêng để không bao giờ bị channel green chiếm slot

## Quickstart

### 1. Bootstrap (dùng image WaxGourd có sẵn, không build gì)

```bash
./build/download-waxgourd.sh          # tải 18.4 từ fw.wghaos.com + verify sha256
./build/run-linux.sh                  # vào môi trường Linux privileged (trên macOS dùng Docker)
./build/make-installer.sh waxgourd-panther-x2-18.4.img.xz   # đóng gói installer của bạn
```

### 2. Build HAOS từ source (độc lập hoàn toàn, cần máy Linux x86-64 mạnh)

```bash
BASE=official ./build/build-haos.sh panther-x2     # clone operating-system + overlay + build
BASE=haos-cn  ./build/build-haos.sh panther-x2     # hoặc dựa trên fork HAOS-CN
# sản phẩm: output/haos_panther-x2-*.img.xz
```

### 3. Cài lên eMMC

Boot installer image từ TF/USB → chạy `installer/install-to-emmc.sh` (hoặc script tự chạy như cơ chế WaxGourd), hoặc flash thẳng image HAOS ra eMMC từ máy Linux.

## Trạng thái — cái gì đã verify, cái gì chưa

| Thành phần | Trạng thái |
|---|---|
| DTB `rk3566-panther-x2` | ✅ extract từ image chạy thật (WaxGourd 18.4), kèm DTS decompile 5370 dòng |
| Firmware WiFi `brcmfmac43430-sdio.panther,x2.*` | ✅ extract từ rootfs đang chạy (chip AP6212/BCM43430) |
| Cơ chế cài đặt (dd inner image → eMMC) | ✅ decode từ installer script gốc |
| Overlay machine cho HAOS fork | 🟡 cấu trúc đúng chuẩn repo chính chủ (mô hình green/HAOS-CN), cần test build + boot trên máy thật |
| RKNPU NPU | 🟡 kernel của WaxGourd build-in; overlay này chưa thêm (chưa mainline). Nguồn tham khảo: `clfang666/Panther-x2-NPU-VPU` |
| Custom OTA | 🟡 thiết kế trong `ota/README.md`, cần server của bạn |

## Credits

- **WaxGourd (冬瓜HA)** — installer script gốc MIT license, image firmware nguồn tham khảo
- **ha-china/HAOS-CN** — cấu trúc machine overlay `panther/x2` + DTS patch mainline (Apache-2.0)
- **ophub/amlogic-s9xxx-armbian** — Armbian shell + kernel cho panther-x2
- **home-assistant/operating-system** — nền HAOS (Apache-2.0)

Chi tiết license: xem `NOTICE.md`.
