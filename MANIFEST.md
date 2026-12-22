# BT-R320 固件仓库手动覆盖说明（v6.1）

## 重要
旧包 `bt-r320-manual-overwrite-v5.zip` 及更早的包已作废，请只用本包。
本包在 v5（uevent helper 崩溃修复）基础上，新增 XxEasyMesh + FRPC 插件、
闭源 mtwifi 兼容层，以及 LuCI 改管理员密码 `bad salt` 修复——**直刷固件后全部自动生效，无需任何设备上手操作**。

v6.1 增量：新增 `ensure-agent-role.sh` 常驻守护（每 60 秒兜底 role=agent）。
uci-defaults 只在首次启动跑一次，"保留配置"刷机不会重跑；此守护保证每次刷机/重启后自动修回 agent，无需手动干预。

## 本次修复内容（v6 新增）

### A. XxEasyMesh + FRPC（编译期）
- `bt-r320.config` 启用：`xxeasymesh`、`luci-app-xxeasymesh`、`frpc`、`luci-app-frpc`、
  `luci-i18n-frpc-zh-cn`、`kmod-nft-bridge`；已移除 `mtk-easymesh`（与 XxEasyMesh 冲突）。
- `Packages.sh` 从 GitHub 稀疏拉取两份源码（xxeasymesh 预编译 aarch64 二进制 + LuCI 界面），
  并统一 LF 行尾，避免 `bad interpreter`。已实测上游路径有效。
- `files/` 内置兼容层（overlay，刷进 rootfs，开机自启），修复闭源 mtwifi 下三处问题：
  1. WiFi/BSS/客户端不上报 → `hostapd-compat.uc` 用 ucode 发布 `hostapd.ra0/rax0`；
  2. 模板 SSID 不生效 → `sync-template.sh` 镜像到真实 radio + `60-xxeasymesh-compat` 建占位 section；
  3. 节点名显示 `xx_openwrt` → `hostname-display.sh` 经 Controller API 注册真实主机名。

### B. LuCI 改管理员密码报 `passwd: bad salt`（编译期 + 首次启动）
- 根因：busybox passwd 默认 sha256，musl crypt 仅支持 MD5；LuCI 写死调 `busybox passwd` 不带 `-a`。
- `files/etc/uci-defaults/61-luci-passwd-md5` 首次启动幂等给该调用加 `-a md5`，并补 dnsmasq 国内上游 DNS
  （否则本地解析 REFUSED，opkg/NTP 全断）。已实测幂等且能自愈。

## 本次修复内容（v5 新增，保留）

根因：Linux 6.6.133 中 `CONFIG_UEVENT_HELPER=y` 且 helper 路径为
`/sbin/hotplug`（该文件并不存在）。当某个 uevent 携带足够多的环境变量时，
`lib/kobject_uevent.c` 的 `add_uevent_var()` 会把 64 个 envp 槽占满，
不留 NULL 终止符；`kernel_execve()` 越界读到无效指针导致 Oops，
`panic_on_oops=1` + `panic=3` 让设备 3 秒后重启。

pstore 调用栈：`__pi_strnlen → copy_string_kernel → kernel_execve →
call_usermodehelper_exec_async`。

修复两层：
1. 编译期：新增内核补丁
   `patches/kernel/912-kobject-uevent-reserve-envp-terminator.patch`，
   `build.sh` 会自动安装到 `target/linux/generic/hack-6.6/` 由构建系统应用。
   补丁把 `env->envp_idx >= ARRAY_SIZE(env->envp)` 改为
   `env->envp_idx >= ARRAY_SIZE(env->envp) - 1`。
   同时把 `target/linux/generic/config-6.6` 里的
   `CONFIG_UEVENT_HELPER_PATH` 改为空值，直接禁用 helper。
2. 运行时：新增首次启动脚本 `files/etc/uci-defaults/01-disable-uevent-helper`，
   清空 `/proc/sys/kernel/hotplug`。procd 使用 netlink 处理 uevent，
   不依赖这个 helper。

注意：如果漏传 `patches/` 目录，`build.sh` 会明确报错并停止，
不会编译出仍会重启的固件。

## 一、用本包覆盖/新增以下文件（30 个）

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
patches/kernel/912-kobject-uevent-reserve-envp-terminator.patch
files/etc/init.d/01-fix-sysctl
files/etc/init.d/xxeasymesh-compat
files/etc/opkg/distfeeds.conf
files/etc/uci-defaults/01-disable-uevent-helper
files/etc/uci-defaults/60-xxeasymesh-compat
files/etc/uci-defaults/61-luci-passwd-md5
files/etc/uci-defaults/99-system-defaults
files/etc/uci-defaults/99-yuzhii-uboot.sh
files/etc/uci-defaults/zzzz-vantage-theme
files/usr/share/xxeasymesh-compat/hostapd-compat.uc
files/usr/share/xxeasymesh-compat/hostname-display.json.tpl
files/usr/share/xxeasymesh-compat/hostname-display.sh
files/usr/share/xxeasymesh-compat/sync-template.sh
files/usr/share/xxeasymesh-compat/ensure-agent-role.sh
yuzhii/README.md
yuzhii/mt7981-bt-r320-gpt.json

本次 v6 新增至少要覆盖（XxEasyMesh + 改密码修复）：
- bt-r320.config（启用插件，已移除 mtk-easymesh）
- Packages.sh（拉取两份源码 + LF 化）
- files/etc/init.d/xxeasymesh-compat（新增）
- files/etc/uci-defaults/60-xxeasymesh-compat（新增，建占位 section）
- files/etc/uci-defaults/61-luci-passwd-md5（新增，改密码 bad salt + DNS）
- files/usr/share/xxeasymesh-compat/ 下 5 个文件（新增，含 ensure-agent-role.sh 常驻守护）
- README.md、bt-r320-24.10-6.6.md

建议直接用 v6 整包覆盖，避免再漏文件。可行的话，用 `bt-r320-xxeasymesh-compat.patch`
在干净克隆上 `git apply` 一次性拿到 README/config 说明 + 7 个 files/ 文件。

## 二、删除以下旧文件（5 个）

dts/01_leds
dts/02_network
dts/mediatek_filogic
dts/platform.sh
dts/mt7981b-globitel-bt-r320-emmc.dts    # 已由 dts/mt7981b-bt-r320.dts 取代

## 三、覆盖后

在 GitHub 仓库触发 Actions -> "Build bt-r320 ImmortalWrt 24.10-6.6" -> Run workflow。

编译并刷入新固件后，可在路由器上只读验证：

    cat /proc/sys/kernel/hotplug
    zcat /proc/config.gz | grep UEVENT_HELPER_PATH

预期第一行输出为空，第二行为 `CONFIG_UEVENT_HELPER_PATH=""`。
观察一段时间后 `/sys/fs/pstore/` 不应再新增 Oops/Panic 记录，uptime 持续增长。

刷入 v6 固件后，可在路由器上只读验证 XxEasyMesh 与改密码修复：

    /etc/init.d/xxeasymesh-compat status
    ubus list | grep hostapd
    grep 'busybox passwd' /usr/lib/lua/luci/sys.lua
    uci show dhcp.@dnsmasq[0].server

预期：服务 running；出现 `hostapd.ra0`/`hostapd.rax0`；passwd 那行含 `-a md5`；
dnsmasq server 含 223.5.5.5/119.29.29.29。然后在 LuCI 网页改一次 root 密码确认不再报 bad salt。

本次固件包含：
- Linux 6.6 uevent helper 崩溃修复（消除自动重启）
- XxEasyMesh 2.0.3 + LuCI 界面 + FRPC（含闭源 mtwifi 兼容层，模板/WiFi 上报/主机名全部自动修复）
- LuCI 改管理员密码 bad salt 修复 + dnsmasq 上游 DNS 兜底（NTP/opkg 正常）
- Yuzhii0718 U-Boot default/stock eMMC GPT 布局适配
- Vantage 主题 + Vantage 仪表盘（自动跟踪上游 `main` 最新版，首次启动自动选中）
- Tailscale 及 LuCI 管理页面、中文翻译
- NetWiz 网络设置向导（v1.7.5，简繁中文）
- 默认主机名/设备名与 Wi-Fi SSID 前缀 Lwrt
- 全部文本为 LF 行尾，避免 /bin/bash^M 错误
