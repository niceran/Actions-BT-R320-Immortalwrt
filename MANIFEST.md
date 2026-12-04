# BT-R320 固件仓库手动覆盖说明（LF 行尾修复版）

## 重要
旧包 `bt-r320-manual-overwrite.zip` 已作废，请只用本包。
本包已把所有文本统一为 LF，解决 GitHub Actions 报 `/bin/bash^M: bad interpreter` 的问题，
并新增 `.gitattributes` 防止以后再次被转成 CRLF。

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

其中 `.github/workflows/*.yml`、`.gitignore`、`files/etc/init.d/01-fix-sysctl`、
`files/etc/opkg/distfeeds.conf` 只是行尾从 CRLF 改为 LF，逻辑没有变化，但建议一并覆盖。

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
