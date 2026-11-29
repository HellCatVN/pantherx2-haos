PANTHER_FIRMWARE_VERSION = 1.0
PANTHER_FIRMWARE_SITE = $(BR2_EXTERNAL_HAOS_PATH)/package/panther_firmware
PANTHER_FIRMWARE_SITE_METHOD = local

define PANTHER_FIRMWARE_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0644 $(@D)/brcmfmac43430-sdio.panther,x2.bin $(TARGET_DIR)/lib/firmware/brcm/brcmfmac43430-sdio.panther,x2.bin
	$(INSTALL) -D -m 0644 $(@D)/brcmfmac43430-sdio.panther,x2.txt $(TARGET_DIR)/lib/firmware/brcm/brcmfmac43430-sdio.panther,x2.txt
	$(INSTALL) -D -m 0644 $(@D)/brcmfmac43430-sdio.panther,x2.clm_blob $(TARGET_DIR)/lib/firmware/brcm/brcmfmac43430-sdio.panther,x2.clm_blob
endef

$(eval $(generic-package))
