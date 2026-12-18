#!/bin/bash
#
# build.sh - prepare ImmortalWrt 24.10 (Linux 6.6) for Globitel BT-R320
#            with Yuzhii0718 U-Boot (stock eMMC GPT layout)
#
# Runs as DIY_P2_SH from the GitHub Actions workflow, after .config and
# the files/ overlay have been moved into the OpenWrt source tree.
#

set -euo pipefail

WORKSPACE="${GITHUB_WORKSPACE:-$(pwd)}"

# Locate the OpenWrt source tree (workflow cwd is already openwrt/).
if [ -d "$PWD/target/linux/mediatek" ]; then
  OPENWRT_DIR="$PWD"
elif [ -d "$PWD/openwrt/target/linux/mediatek" ]; then
  OPENWRT_DIR="$PWD/openwrt"
else
  echo "[ERROR] Cannot locate OpenWrt source tree" >&2
  exit 1
fi

log() { echo "[bt-r320] $*"; }

# ---------------------------------------------------------------------------
# 1. Device tree: overwrite upstream mt7981b-bt-r320.dts with our tuned copy.
#    Board compatible stays "bt,r320" so upstream board.d/sysupgrade work.
# ---------------------------------------------------------------------------
DTS_SRC="$WORKSPACE/dts/mt7981b-bt-r320.dts"
DTS_DST="$OPENWRT_DIR/target/linux/mediatek/dts/mt7981b-bt-r320.dts"
[ -f "$DTS_SRC" ] || { echo "[ERROR] Missing $DTS_SRC" >&2; exit 1; }
cp -f "$DTS_SRC" "$DTS_DST"
log "installed DTS -> target/linux/mediatek/dts/mt7981b-bt-r320.dts"

# ---------------------------------------------------------------------------
# 2. Image definition: append our Device/bt_r320 override (Yuzhii GPT layout).
# ---------------------------------------------------------------------------
MK_SRC="$WORKSPACE/dts/filogic.mk"
MK_DST="$OPENWRT_DIR/target/linux/mediatek/image/filogic.mk"
[ -f "$MK_SRC" ] || { echo "[ERROR] Missing $MK_SRC" >&2; exit 1; }
if ! grep -q 'Yuzhii U-Boot stock GPT layout' "$MK_DST"; then
  printf '\n' >> "$MK_DST"
  cat "$MK_SRC" >> "$MK_DST"
  log "appended Device/bt_r320 override to filogic.mk"
else
  log "Device/bt_r320 override already present"
fi

# filogic.mk redefines DTS_DIR to .../boot/dts/mediatek, so the device must
# point DEVICE_DTS_DIR back at target/linux/mediatek/dts (where we installed
# the DTS above). Older copies of our override omitted this line.
python3 - "$MK_DST" <<'MKFIX_EOF'
import sys

path = sys.argv[1]
with open(path, encoding="utf-8") as f:
    data = f.read()

marker = "Yuzhii U-Boot stock GPT layout"
pos = data.find(marker)
if pos < 0:
    raise SystemExit("filogic.mk: bt_r320 override marker not found")

block = data[pos:]
if "DEVICE_DTS_DIR := ../dts" not in block:
    needle = "  DEVICE_DTS := mt7981b-bt-r320\n"
    if needle not in block:
        raise SystemExit("filogic.mk: DEVICE_DTS line not found in override")
    block = block.replace(needle, needle + "  DEVICE_DTS_DIR := ../dts\n", 1)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(data[:pos] + block)
    print("[bt-r320] fixed DEVICE_DTS_DIR in Device/bt_r320 override")
MKFIX_EOF

# ---------------------------------------------------------------------------
# 3. U-Boot environment access.
#
#    Yuzhii GPT uses partition "u-boot-env" at 0x400000 with size 0x80000.
#    Upstream lists bt,r320 in the FIT/NMBM branch (partition "ubootenv"),
#    which points fw_setenv at the wrong area. Move it to the eMMC branch.
# ---------------------------------------------------------------------------
ENVTOOLS="$OPENWRT_DIR/package/boot/uboot-envtools/files/mediatek_filogic"
python3 - "$ENVTOOLS" <<'PY'
import sys

path = sys.argv[1]
with open(path, encoding="utf-8") as f:
    data = f.read()

needle = "bt,r320|\\\n"
anchor = "glinet,gl-mt2500|\\\n"

if "bt,r320" not in data:
    raise SystemExit("uboot-envtools: bt,r320 entry not found")

# Remove only the FIT/NMBM branch occurrence (there must be exactly one).
if data.count(needle) != 1:
    raise SystemExit(
        "uboot-envtools: expected exactly one FIT-branch bt,r320 entry, "
        f"found {data.count(needle)}"
    )
data = data.replace(needle, "", 1)

# Add to the stock eMMC branch (u-boot-env partition, 0x80000 bytes).
if anchor not in data:
    raise SystemExit("uboot-envtools: glinet,gl-mt2500 anchor not found")
if needle not in data:
    data = data.replace(anchor, needle + anchor, 1)

with open(path, "w", encoding="utf-8", newline="\n") as f:
    f.write(data)
PY
log "uboot-envtools configured for Yuzhii u-boot-env partition"

# ---------------------------------------------------------------------------
# 4. First-boot uci-defaults.
#
#    The workflow runs "mv files openwrt/files" before this script, so the
#    repo-level overlay is normally already installed under $OPENWRT_DIR/files.
#    Check that location first. If a helper was not uploaded at all, generate
#    a known-good copy here so the build never fails and the requested
#    defaults (Lwrt naming + Vantage theme) are still present in the image.
# ---------------------------------------------------------------------------
install_default() {
  local name="$1"
  local src="$WORKSPACE/files/etc/uci-defaults/$name"
  local dst="$OPENWRT_DIR/files/etc/uci-defaults/$name"

  mkdir -p "$(dirname "$dst")"

  if [ -f "$src" ]; then
    install -m 0755 "$src" "$dst"
    log "installed $name from repo overlay"
    return
  fi

  if [ -f "$dst" ]; then
    chmod +x "$dst"
    log "$name already present"
    return
  fi

  case "$name" in
    99-yuzhii-uboot.sh)
      cat > "$dst" <<'YUZ_EOF'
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
YUZ_EOF
      ;;
    99-system-defaults)
      cat > "$dst" <<'SYS_EOF'
#!/bin/sh
#
# 99-system-defaults - Per-device system defaults
#
# These settings are safe to run at first boot.
# Users can modify them via LuCI or CLI.
#
# SECURITY NOTE: Passwords are NOT set here.
# Set root password and WiFi key via LuCI after first boot.

# Default device identity. Tailscale uses the system hostname for its
# machine name unless overridden later by the administrator.
uci set system.@system[0].hostname='Lwrt'
uci set system.@system[0].description='Lwrt'

# Set timezone to Asia/Shanghai (adjust as needed)
uci set system.@system[0].timezone='CST-8'
uci set system.@system[0].tzoff='8'

# Apply settings
uci commit system

# Default Wi-Fi SSID prefix. ImmortalWrt/mac80211 generates
# "ImmortalWrt" (or "ImmortalWrt_<suffix>") on first boot, before
# uci-defaults run. Replace that prefix with "Lwrt" while keeping any
# generated suffix; for plain defaults use a band suffix so 2.4G and 5G
# remain distinguishable.
wifi_changed=0
for s in $(uci show wireless 2>/dev/null | sed -n 's/^wireless\.\([^.]*\)\.ssid=.*/\1/p'); do
	old=$(uci -q get "wireless.$s.ssid")
	[ -n "$old" ] || continue

	case "$old" in
		Lwrt*)
			continue
			;;
		ImmortalWrt_*|OpenWrt_*)
			new="Lwrt_${old#*_}"
			;;
		*)
			dev=$(uci -q get "wireless.$s.device")
			band=$(uci -q get "wireless.$dev.band")
			case "$band" in
				2g|2.4g) new='Lwrt_2.4G' ;;
				5g)      new='Lwrt_5G' ;;
				6g)      new='Lwrt_6G' ;;
				*)       new='Lwrt' ;;
			esac
			;;
	esac

	if [ "$old" != "$new" ]; then
		uci set "wireless.$s.ssid=$new"
		wifi_changed=1
	fi
done

[ "$wifi_changed" = 1 ] && uci commit wireless

exit 0
SYS_EOF
      ;;
    01-disable-uevent-helper)
      cat > "$dst" <<'UEVENT_EOF'
#!/bin/sh
#
# 01-disable-uevent-helper - prevent the legacy uevent helper crash.
#
# procd handles uevents over netlink. /sbin/hotplug does not exist on this
# image, but Linux 6.6 can still crash while preparing the helper environment
# for variable-heavy uevents if the helper path is nonempty.
# The kernel patch fixes the root cause; clearing this at boot is a safety net.

[ -w /proc/sys/kernel/hotplug ] || exit 0
printf '' > /proc/sys/kernel/hotplug 2>/dev/null || true

exit 0
UEVENT_EOF
      ;;
    zzzz-vantage-theme)
      cat > "$dst" <<'VNT_EOF'
#!/bin/sh
#
# zzzz-vantage-theme - make Vantage the default LuCI theme on first boot.
#
# The theme package registers and selects itself from
# /etc/uci-defaults/30_luci-theme-vantage. Some firmware images also ship a
# theme override, so this script sorts last and wins deterministically.
# It runs only once; changing the theme later in LuCI is never overwritten.

uci -q set luci.themes.Vantage=/luci-static/vantage
uci -q set luci.main.mediaurlbase=/luci-static/vantage
uci -q commit luci

exit 0
VNT_EOF
      ;;
    *)
      echo "[ERROR] No built-in fallback for $name" >&2
      return 1
      ;;
  esac

  chmod 0755 "$dst"
  log "generated $name fallback (missing from repo overlay)"
}

install_default 99-yuzhii-uboot.sh
install_default 99-system-defaults
install_default zzzz-vantage-theme
install_default 01-disable-uevent-helper

# ---------------------------------------------------------------------------
# 5. Kernel uevent-helper crash fix (BT-R320 auto-reboot).
#
#    Linux 6.6.133 can crash in kernel_execve() when CONFIG_UEVENT_HELPER
#    is enabled with a nonempty helper path and a uevent carries enough
#    variables: add_uevent_var() fills all 64 envp slots without leaving
#    room for the NULL terminator. Install the upstream one-line fix as a
#    kernel patch and neutralise the (nonexistent) /sbin/hotplug helper.
# ---------------------------------------------------------------------------
PATCH_SRC="$WORKSPACE/patches/kernel/912-kobject-uevent-reserve-envp-terminator.patch"
PATCH_DIR="$OPENWRT_DIR/target/linux/generic/hack-6.6"
PATCH_DST="$PATCH_DIR/912-kobject-uevent-reserve-envp-terminator.patch"
[ -f "$PATCH_SRC" ] || { echo "[ERROR] Missing $PATCH_SRC" >&2; exit 1; }
mkdir -p "$PATCH_DIR"
if [ -f "$PATCH_DST" ] && cmp -s "$PATCH_SRC" "$PATCH_DST"; then
  log "kernel uevent patch already installed"
else
  cp -f "$PATCH_SRC" "$PATCH_DST"
  log "installed kernel uevent patch -> target/linux/generic/hack-6.6/"
fi

KERNEL_CONFIG="$OPENWRT_DIR/target/linux/generic/config-6.6"
python3 - "$KERNEL_CONFIG" <<'KCFG_EOF'
import sys

path = sys.argv[1]
with open(path, encoding="utf-8") as f:
    data = f.read()

needle = 'CONFIG_UEVENT_HELPER_PATH="/sbin/hotplug"\n'
replacement = 'CONFIG_UEVENT_HELPER_PATH=""\n'

if replacement in data:
    print("[bt-r320] uevent helper path already neutralised")
elif needle in data:
    data = data.replace(needle, replacement, 1)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(data)
    print("[bt-r320] neutralised uevent helper path in kernel config")
else:
    raise SystemExit("config-6.6: UEVENT_HELPER_PATH line not found")
KCFG_EOF

# ---------------------------------------------------------------------------
# 6. LuCI Argon theme (kept from the original build).
# ---------------------------------------------------------------------------
rm -rf "$OPENWRT_DIR/feeds/luci/themes/luci-theme-argon" \
       "$OPENWRT_DIR/package/luci-theme-argon" 2>/dev/null || true
git clone --depth=1 https://github.com/jerrykuku/luci-theme-argon.git \
  "$OPENWRT_DIR/package/luci-theme-argon"

rm -rf "$OPENWRT_DIR/feeds/luci/applications/luci-app-argon-config" \
       "$OPENWRT_DIR/package/luci-app-argon-config" 2>/dev/null || true
git clone --depth=1 https://github.com/jerrykuku/luci-app-argon-config.git \
  "$OPENWRT_DIR/package/luci-app-argon-config"
log "argon theme installed"

# ---------------------------------------------------------------------------
# 7. Firmware image prefix.
# ---------------------------------------------------------------------------
python3 - "$OPENWRT_DIR/include/image.mk" <<'PY'
import sys

path = sys.argv[1]
prefix = 'IMG_PREFIX:=$(shell TZ="Asia/Shanghai" date +"%Y%m%d")-24.10-6.6-'
with open(path, encoding="utf-8") as f:
    lines = f.readlines()

out = []
changed = False
for line in lines:
    if line.startswith("IMG_PREFIX:="):
        if line.rstrip("\n") != prefix:
            out.append(prefix + "\n")
            changed = True
        else:
            out.append(line)
    else:
        out.append(line)

if not any(line.startswith("IMG_PREFIX:=") for line in lines):
    raise SystemExit("include/image.mk: IMG_PREFIX not found")

with open(path, "w", encoding="utf-8", newline="\n") as f:
    f.writelines(out)
PY
log "image prefix set to <date>-24.10-6.6-"

echo
echo "=========================================="
echo "  BT-R320 / Yuzhii U-Boot build preparation OK"
echo "=========================================="
