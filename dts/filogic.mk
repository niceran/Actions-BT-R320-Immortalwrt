# Globitel BT-R320 (eMMC) - Yuzhii U-Boot stock GPT layout
#
# Appended to target/linux/mediatek/image/filogic.mk by build.sh.
# Redefines the upstream Device/bt_r320 so the firmware keeps the
# standard board name "bt,r320" while using the tuned DTS and packages.

define Device/bt_r320
  DEVICE_VENDOR := Globitel
  DEVICE_MODEL := BT-R320
  DEVICE_DTS := mt7981b-bt-r320
  DEVICE_DTS_DIR := ../dts
  DEVICE_PACKAGES := kmod-usb3 kmod-mt7915e kmod-mt7981-firmware mt7981-wo-firmware \
    automount coremark blkid blockdev fdisk f2fsck mkf2fs kmod-fs-f2fs \
    kmod-mmc e2fsprogs kmod-fs-ext4 exfat-mkfs dosfstools f2fs-tools
  KERNEL := kernel-bin | lzma | fit lzma $$(KDIR)/image-$$(firstword $$(DEVICE_DTS)).dtb
  KERNEL_INITRAMFS := kernel-bin | lzma | \
    fit lzma $$(KDIR)/image-$$(firstword $$(DEVICE_DTS)).dtb with-initrd | pad-to 64k
  IMAGES := sysupgrade.bin
  IMAGE/sysupgrade.bin := sysupgrade-tar | append-metadata
endef
TARGET_DEVICES += bt_r320
