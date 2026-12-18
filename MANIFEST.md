# BT-R320 固件仓库手动覆盖说明（v5）

## 重要
旧包 `bt-r320-manual-overwrite-v4.zip` 及更早的包已作废，请只用本包。
本包修复设备上反复出现的无规律自动重启（Linux 6.6 uevent helper 内核崩溃）。

## 本次修复内容（v5 新增）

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

## 一、用本包覆盖/新增以下文件（22 个）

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
files/etc/opkg/distfeeds.conf
files/etc/uci-defaults/01-disable-uevent-helper
files/etc/uci-defaults/99-system-defaults
files/etc/uci-defaults/99-yuzhii-uboot.sh
files/etc/uci-defaults/zzzz-vantage-theme
yuzhii/README.md
yuzhii/mt7981-bt-r320-gpt.json

本次修复至少需要覆盖：
- patches/kernel/912-kobject-uevent-reserve-envp-terminator.patch（新增）
- files/etc/uci-defaults/01-disable-uevent-helper（新增）
- build.sh
- README.md
- bt-r320-24.10-6.6.md

建议直接用 v5 整包覆盖，避免再漏文件。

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

本次固件包含：
- Linux 6.6 uevent helper 崩溃修复（消除自动重启）
- Yuzhii0718 U-Boot default/stock eMMC GPT 布局适配
- Vantage 主题 + Vantage 仪表盘（v1.3.0，首次启动自动选中）
- Tailscale 及 LuCI 管理页面、中文翻译
- NetWiz 网络设置向导（v1.7.5，简繁中文）
- 默认主机名/设备名与 Wi-Fi SSID 前缀 Lwrt
- 全部文本为 LF 行尾，避免 /bin/bash^M 错误
