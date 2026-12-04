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
# 4. Runtime U-Boot environment helper (installed via files/ overlay).
# ---------------------------------------------------------------------------
ENV_HOOK_SRC="$WORKSPACE/files/etc/uci-defaults/99-yuzhii-uboot.sh"
ENV_HOOK_DST="$OPENWRT_DIR/files/etc/uci-defaults/99-yuzhii-uboot.sh"
if [ -f "$ENV_HOOK_SRC" ]; then
  install -m 0755 "$ENV_HOOK_SRC" "$ENV_HOOK_DST"
  log "installed U-Boot env uci-default"
elif [ -f "$ENV_HOOK_DST" ]; then
  chmod +x "$ENV_HOOK_DST"
  log "U-Boot env uci-default already present"
else
  echo "[ERROR] Missing 99-yuzhii-uboot.sh" >&2
  exit 1
fi

# ---------------------------------------------------------------------------
# 5. LuCI Argon theme (kept from the original build).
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
# 6. Firmware image prefix.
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
