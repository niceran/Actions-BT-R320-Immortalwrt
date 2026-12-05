# BT-R320 固件仓库手动覆盖说明（v4）

## 重要
旧包 `bt-r320-manual-overwrite-v3.zip` 及更早的包已作废，请只用本包。
本包在 v3 基础上新增 NetWiz 网络设置向导。

## 新增：NetWiz (luci-app-netwiz)

- 来源：https://github.com/huchd0/luci-app-netwiz
- 版本：固定 `v1.7.5`（与其 Makefile 中的 PKG_VERSION 一致）
- 接入方式：`diy-part1.sh` 增加 feed `src-git netwiz ...;v1.7.5`，重复执行不会产生重复行
- 配置：`CONFIG_PACKAGE_luci-app-netwiz=y`
- 翻译：`luci-i18n-netwiz-zh-cn`、`luci-i18n-netwiz-zh-tw`
- 依赖 `luci-base / iwinfo / rpcd / rpcd-mod-iwinfo / luci-compat / ppp-mod-pppoe` 均已在原配置中启用
- 纯脚本应用，无额外编译依赖；入口在 LuCI 菜单末尾「网络向导」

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

本次新增 NetWiz 只需覆盖 `diy-part1.sh`、`bt-r320.config`、`README.md`、
`bt-r320-24.10-6.6.md` 四个文件；建议仍用整包覆盖。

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
- NetWiz 网络设置向导（v1.7.5，简繁中文）
- 默认主机名/设备名与 Wi-Fi SSID 前缀 Lwrt
- 全部文本为 LF 行尾，避免 /bin/bash^M 错误
