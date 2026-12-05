# BT-R320 固件仓库手动覆盖说明（v3）

## 重要
旧包 `bt-r320-manual-overwrite-v2.zip` 及更早的包已作废，请只用本包。
本包修复了编译报错：
`cc1: fatal error: .../arch/arm64/boot/dts/mediatek/mt7981b-bt-r320.dts: No such file or directory`

根因：`target/linux/mediatek/image/filogic.mk` 第 1 行把 `DTS_DIR` 改成
`$(DTS_DIR)/mediatek`；上游 `Device/bt_r320` 用 `DEVICE_DTS_DIR := ../dts`
指回 `target/linux/mediatek/dts/`，而旧版覆盖定义漏了这一行，导致编译去
内核源码目录找 DTS。本包已补上：

    DEVICE_DTS_DIR := ../dts

`build.sh` 也会自动检查并补上这一行，即使误传旧版 filogic.mk 也不会再犯。

## 一、用本包覆盖/新增以下文件（20 个）

.gitattributes
.gitignore
.github/workflows/bt-r320-24.10-6.6.yml
.github/workflows/clean-up.yml
.github/workflows/image-builder.yml
Packages.sh
README.md
bt-r320-24.10-6.6.md
bt-r320.config
build.sh
diy-part1.sh
dts/filogic.mk
dts/mt7981b-bt-r320.dts
files/etc/init.d/01-fix-sysctl
files/etc/opkg/distfeeds.conf
files/etc/uci-defaults/99-system-defaults
files/etc/uci-defaults/99-yuzhii-uboot.sh
files/etc/uci-defaults/zzzz-vantage-theme
yuzhii/README.md
yuzhii/mt7981-bt-r320-gpt.json

请务必覆盖 `dts/filogic.mk`、`dts/mt7981b-bt-r320.dts` 和 `build.sh`。
建议仍把整个 `files/` 目录一起上传。

## 二、删除以下旧文件（5 个）

dts/01_leds
dts/02_network
dts/mediatek_filogic
dts/platform.sh
dts/mt7981b-globitel-bt-r320-emmc.dts    # 已由 dts/mt7981b-bt-r320.dts 取代

## 三、覆盖后

在 GitHub 仓库触发 Actions -> "Build bt-r320 ImmortalWrt 24.10-6.6" -> Run workflow。

本次固件包含：
- Yuzhii0718 U-Boot default/stock eMMC GPT 布局适配
- Vantage 主题 + Vantage 仪表盘（v1.3.0，首次启动自动选中）
- Tailscale 及 LuCI 管理页面、中文翻译
- 默认主机名/设备名与 Wi-Fi SSID 前缀 Lwrt
- 全部文本为 LF 行尾，避免 /bin/bash^M 错误
