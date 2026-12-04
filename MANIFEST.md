# BT-R320 固件仓库手动覆盖说明（v2）

## 重要
旧包 `bt-r320-manual-overwrite-fixed.zip` 已作废，请只用本包。
本包修复了 GitHub Actions 报 `[ERROR] Missing 99-yuzhii-uboot.sh` 的问题：
`build.sh` 现在会先检查工作流已移动的 `openwrt/files/etc/uci-defaults/`；
若该目录里缺少 `99-yuzhii-uboot.sh`、`99-system-defaults`、`zzzz-vantage-theme`，
会自动生成内置兜底版本，编译不再中断。已经存在的脚本不会被覆盖。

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

建议仍然把整个 `files/` 目录一并上传；这样主机名、Wi-Fi 前缀和默认主题
都能按仓库中的脚本生效，而不是依赖 build.sh 的兜底。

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
