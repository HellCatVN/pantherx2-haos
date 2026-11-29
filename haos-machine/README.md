# haos-machine/panther-x2 — overlay cho fork home-assistant/operating-system

Overlay này thêm machine `panther-x2` vào HAOS, cấu trúc 1:1 với layout của
`buildroot-external` trong repo chính chủ (mô hình: `board/nabucasa/green`),
bắt nguồn từ `ha-china/HAOS-CN` + **bổ sung firmware WiFi mà HAOS-CN thiếu**.

## Cách áp vào một fork HAOS

```bash
# 0. Có fork của bạn (official hoặc HAOS-CN)
git clone https://github.com/<bạn>/operating-system && cd operating-system

# 1. Machine board files
cp -r <repo-này>/haos-machine/board/panther-x2 buildroot-external/board/

# 2. Firmware package (điểm khác biệt so với HAOS-CN —WiFi không chạy nếu thiếu)
cp -r <repo-này>/haos-machine/buildroot-external/package/panther_firmware \
      buildroot-external/package/

# 3. Đăng ký package trong buildroot-external
echo 'source "$BR2_EXTERNAL_HAOS_PATH/package/panther_firmware/Config.in"' \
      >> buildroot-external/Config.in
echo 'menu "Panther X2 firmware"' >> buildroot-external/Config.in   # (tuỳ chọn, thẩm mỹ)
grep -q panther_firmware buildroot-external/external.mk || \
  echo 'package/panther_firmware/panther-firmware.mk' >> buildroot-external/package/external.mk
# (tuỳ base: external.mk chính có thể là buildroot-external/external.mk — kiểm tra trước khi append)

# 4. Bật package cho machine này
#    HAOS build dùng buildroot config chung + kernel fragment per-machine.
#    Append vào defconfig aarch64 mà build.sh panther-x2 sử dụng:
echo 'BR2_PACKAGE_PANTHER_FIRMWARE=y' >> buildroot-external/configs/hassos_aarch64_defconfig
#    (tên file defconfig có thể khác theo base — tìm file chứa BR2_PACKAGE_HASSIO)

# 5. Build
./build.sh panther-x2
```

## Bản chất từng file

| File | Vai trò | Nguồn gốc |
|---|---|---|
| `meta` | Định danh machine cho buildsystem + supervisor (`SUPERVISOR_MACHINE=green` — xem README chính, mục OTA) | HAOS-CN |
| `cmdline.txt` | Kernel cmdline (`console=ttyS2,1500000n8 console=tty0`) | HAOS-CN |
| `kernel.config` | Fragment merge vào base kernel config (RK3566 tweaks); base đã có brcmfmac=m (green rootfs có `brcmfmac.ko`) | HAOS-CN |
| `uboot-boot.ush` | u-boot script đọc boot.scr trong hassos-boot, load DTB `rk3566-panther-x2.dtb` | HAOS-CN (từ green) |
| `image-spl-spl.cfg`, `partition-spl-spl.cfg` | genimage partition layout (hybrid MBR+GPT, A/B slots) | HAOS-CN |
| `patches/linux/0001-rk3566-panther-x2-device-tree.patch` | **DTS mainline 579 dòng** cho panther-x2 | HAOS-CN |
| `package/panther_firmware/` | **Bổ sung của repo này**: cài `brcmfmac43430-sdio.panther,x2.{bin,txt,clm_blob}` — linux-firmware mainline không có NVRAM này (verify 2026-11-29, 404 trên git.kernel.org) | firmware extract từ image WaxGourd 18.4 |

## Vì sao `SUPERVISOR_MACHINE=green`

Giữ `green` → supervisor dùng channel OTA chính chủ → **image OTA sẽ là build
green chính chủ và giết WiFi** (sự cố 2026-11-29). Hai lựa chọn khi fork:

1. **An toàn mặc định**: giữ `green` nhưng chặn OS-OTA (xem `ota/README.md`,
   mục "Chặn an toàn"), nâng OS bằng re-flash image tự build.
2. **Đầy đủ**: đổi `SUPERVISOR_MACHINE=panther-x2` + vận hành mirror OTA riêng
   (`ota/README.md` mục "Mirror đầy đủ"), serve
   `haos_panther-x2-<ver>.raucb` theo đúng schema `{ota}/{version}/...`.

## Defconfig + GitHub Actions

- `configs/panther_x2_defconfig` — defconfig hoàn chỉnh (base từ HAOS-CN):
  kernel 6.18 + INTREE DTS `rk3566-panther-x2` (qua patch), u-boot defconfig
  `rock-3c-rk3566` (board RK3566 sibling trong mainline u-boot),
  `HASSIO_MACHINE=green`, `OS_AGENT_BOARD=panther-x2`,
  firmware WiFi qua `BR2_PACKAGE_PANTHER_FIRMWARE=y` (đã thay AP6236 sai chip của
  HAOS-CN — panther-x2 dùng AP6212/BCM43430, verify từ image WaxGourd chạy thật).
- `.github/workflows/build-panther.yml` — build tự hành trên runner `ubuntu-22.04`
  x86_64 của GitHub (cross-compile aarch64 — cùng môi trường upstream và HAOS-CN
  đều build như vậy). Trigger tay: **Actions → Build panther-x2 HAOS → Run workflow**.
  Public repo = miễn phí. Build đầu tiên sẽ verify toàn bộ overlay.
