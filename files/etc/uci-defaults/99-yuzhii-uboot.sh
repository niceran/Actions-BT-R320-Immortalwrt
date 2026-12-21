#!/bin/sh
#
# 99-yuzhii-uboot.sh - make firmware bootargs explicit for Yuzhii U-Boot
#
# Yuzhii's stock-layout U-Boot normally supplies:
#   bootargs=root=PARTLABEL=rootfs rootwait
# If that variable is missing (e.g. after env reset), set a safe fallback.
# We deliberately do NOT touch bootcmd/bootconf: those belong to U-Boot.

[ -x /usr/sbin/fw_printenv ] || exit 0
[ -x /usr/sbin/fw_setenv ] || exit 0
[ -r /etc/config/ubootenv ] || exit 0

cur="$(fw_printenv -n bootargs 2>/dev/null || true)"
case "$cur" in
	*PARTLABEL=rootfs*)
		# Already correct, nothing to do.
		;;
	*)
		fw_setenv bootargs "root=PARTLABEL=rootfs rootwait console=ttyS0,115200n8" 2>/dev/null || true
		;;
esac

exit 0
