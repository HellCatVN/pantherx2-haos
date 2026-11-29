# WaxGourd HAOS — Reverse-Engineering Findings & Independence Roadmap
Date: 2026-11-29 · Target: panther-x2 (RK3566) · Artifacts in this directory

## Artifacts analyzed (SHA-256 in evidence)
- `waxgourd-panther-x2-18.4.img` (3.2GB) — installer image (Armbian shell + inner HAOS)
- `extracted/inner/haos_panther-x2_cn-18.4.release.20261105_230425.6c5ca1b765.img` (1.69GB) — the REAL HAOS build
- `haos_green-18.4.img` — official Home Assistant Green 18.4 (comparison baseline)
- `shim-trace/decrypted_full.sh` — installer script, fully decrypted (1499 lines, MIT license, V4.4)

## Architecture (verified from bytes, not docs)
1. **Installer image** = `ophub/amlogic-s9xxx-armbian` shell (evidence: ext4 mount hint `/armbian/amlogic-s9xxx-armbian/build/tmp_dir/tmp_build/bootfs`; kernel `6.1.107-ophub`; DTB `rk3566-panther-x2.dtb`)
2. Rootfs contains: `root/haos_panther-x2_cn-18.4.release.*.img.xz` (the real HAOS, 505MB), `zwgusb2haos_panther-x2` (shc-encrypted installer script — decrypted: `write_wghaos_image()` = `xz -d < img.xz | dd of=/dev/$EMMC bs=1M`), `dufs` file server on /root
3. Booted from TF/USB, the shim dd-writes the inner HAOS GPT image to eMMC. eMMC then boots standalone: raw u-boot (~200KB region) → `hassos-boot` FAT (`boot.scr`, `dtbs/rk3566-panther-x2.dtb`) → slot kernel (`6.1.172-haos`, squashfs) → slot system (erofs, lz4)

## WaxGourd's actual patches vs official HAOS green 18.4
| Area | WaxGourd | Official green |
|---|---|---|
| Kernel | 6.1.172-haos own buildroot build (2024.08-rc1-8183 pin), **CONFIG_ROCKCHIP_RKNPU built-in** (154 string hits) | 6.18.58-haos, no NPU |
| WiFi firmware | `usr/lib/firmware/brcm/brcmfmac43430-sdio.panther,x2.{bin,txt,clm_blob}` | **absent** |
| DTB | `rk3566-panther-x2.dtb` (root compatible `panther,x2`, BT `brcm,bcm43438-bt`, sdio-pwrseq) | HA Green DTB |
| brcmfmac driver | `.ko` present | `.ko` present |

## Root cause of the OTA WiFi outage (2026-11-29)
- Machine identity `green` is baked into os-agent (Go, build-time constant). Supervisor `ota=null` → OS updates fetch **official green** images from os-artifacts.home-assistant.io.
- Official green lacks: panther DTB, `panther,x2` NVRAM/firmware, RKNPU → after OTA reboot, `wlan0` cannot bind → device offline (WiFi-only setup).

## Long-term independence options
1. **Fork `home-assistant/operating-system`, add machine `panther-x2`** (recommended)
   - Board overlay: `rk3566-panther-x2.dtb` (from ophub), firmware `brcmfmac43430-sdio.panther,x2.*` (copy from WaxGourd rootfs — extractable here), kernel config = green + BRCMFMAC-SDIO + RKNPU (driver source: Rockchip BSP / clfang666/Panther-x2-NPU-VPU)
   - OTA: machine `panther-x2` requires own update server, or keep `green` identity but disable OS-level OTA and re-flash own builds
2. **Armbian + HA Supervised (Docker)** — 100% open-source stack, no private HAOS needed, easiest NPU path; loses HAOS OTA/backup/addon UI
3. Ask/mirror WaxGourd releases (mirror key images; they are downloadable from fw.wghaos.com today)

## Open questions / limitations
- Installer u-boot blob origin (probably ophub u-boot for panther-x2) — not yet diffed
- Custom OTA URL mechanism for os-agent (field exists: supervisor `info.ota`) — exact config surface not yet documented-check
- `decrypted_full.sh` lines >1499 fully readable; last lines cover Android-mode backup regions (624MB@16MB / 4MB@691MB)

## Update 2026-11-29 (lần 2): cộng đồng đã đi đường này trước

- **`ha-china/HAOS-CN`** — fork HAOS cho Trung Quốc, có sẵn `buildroot-external/board/panther/x2/` (base copy từ green, `BOARD_ID=panther-x2`, `SUPERVISOR_MACHINE=green` — giữ nguyên trap OTA) + **DTS patch mainline 579 dòng** (`0001-rk3566-panther-x2-device-tree.patch`) + firmware packages riêng kiểu `ap6256_firmware` (buildroot local package cài firmware + symlink theo DT compatible).
- **linux-firmware mainline KHÔNG có** `brcmfmac43430-sdio.panther,x2.txt` (404 trên git.kernel.org) → mọi build HAOS từ source cho panther-x2 đều phải tự ship NVRAM này. Đây chính là mảnh mà HAOS-CN board dir thiếu (không thấy firmware package cho panther).
- Cơ chế OTA của supervisor: `supervisor/updater.py::ota_url` lấy template từ **version JSON** (`"ota": "https://os-artifacts.home-assistant.io/{version}/{os_name}_{board}-{version}.raucb"` trong tests/fixtures). Override = mirror/patch version service (HAOS-CN làm bằng cách chuyển version-check sang Tencent). OS-agent cũng expose field `ota` (null khi không override).
