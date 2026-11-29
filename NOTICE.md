# NOTICE — thành phần bên thứ ba trong repo này

| Thành phần | Nguồn | License | Ghi chú |
|---|---|---|---|
| `assets/installer-ref/zwgusb2haos_open.sh` | WaxGourd installer (decode từ `zwgusb2haos_panther-x2`, binary nhúng trong image 冬瓜HAOS 18.4) | **MIT** (theo header của chính script) | Script gốc 1499 dòng, decode bằng dynamic tracing. Chỉ dùng làm tham khảo |
| `assets/dtb/rk3566-panther-x2.{dtb,dts}` | DTB từ kernel `6.1.107-ophub` (WaxGourd 18.4 image); DTS decompile bằng dtc | **GPL-2.0** (kernel DTS) | Nguồn gốc: ophub/amlogic-s9xxx-armbian ecosystem, contributor tdleiyao |
| `assets/firmware/brcm/brcmfmac43430-sdio.panther,x2.*` | Extract từ rootfs HAOS 18.4 của WaxGourd | Broadcom firmware license (redistributable, xem `LICENCE.broadcom_bcm43xx` trong linux-firmware); NVRAM `.txt` là dữ liệu board-specific | Chip AP6212 (BCM43430) trên Panther X2 |
| `haos-machine/board/panther-x2/*` | Base từ `ha-china/HAOS-CN` `buildroot-external/board/panther/x2` | **Apache-2.0** | Đã chỉnh sửa: xem git history |
| `haos-machine/.../0001-rk3566-panther-x2-device-tree.patch` | `ha-china/HAOS-CN` | Apache-2.0 | DTS cho kernel mainline |
| Kiến trúc installer | `ophub/amlogic-s9xxx-armbian` build system | GPL-2.0 | Shell image được build từ dự án này |

## Lưu ý phân phối

- Image HAOS do scripts trong repo tạo ra chứa thành phần GPL/Apache — phân phối tuân thủ license tương ứng, kèm source links.
- Firmware `panther,x2` NVRAM là dữ liệu board-specific extract từ image WaxGourd — dùng cho mục đích tương thích thiết bị của bạn. Nếu WaxGourd yêu cầu khác, tự tạo NVRAM theo datasheet AP6212.
- Đừng push binary image lớn (>50MB) vào git — dùng `build/download-waxgourd.sh` để fetch khi cần.
