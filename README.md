# Actions-BT-R320-ImmortalWrt 24.10-6.6

本仓库用于通过 GitHub Actions 自动编译适用于 **Globitel BT-R320** 的 ImmortalWrt 固件，源码基于 `padavanonly/immortalwrt-mt798x-6.6` 的 `openwrt-24.10-6.6` 分支。

> 重要提示：刷机存在风险。请在操作前备份原厂固件、分区表、MAC 地址、EEPROM/Factory 分区等关键数据。因误刷、断电、分区不匹配等原因导致的设备异常或变砖，需自行承担风险。

## 项目特性

- 自动拉取 ImmortalWrt 24.10 / Linux 6.6 源码进行编译
- 适配 Globitel BT-R320 eMMC 版本
- **支持 Yuzhii0718 U-Boot（default / stock eMMC GPT 布局）引导**
- 支持 GitHub Actions 手动触发云编译
- 自动上传编译产物到 GitHub Actions Artifact
- 可自动发布固件到 GitHub Releases
- **默认使用 LuCI Vantage 主题 + 仪表盘**（自动跟踪上游 `main` 最新版本，无需手动固定版本号），同时保留 Argon 作为备用
- 内置 Tailscale 及 LuCI 管理页面
- 内置 [NetWiz 网络设置向导](https://github.com/huchd0/luci-app-netwiz)（v1.7.5，含简繁中文）
- **修复 Linux 6.6 uevent helper 内核崩溃导致的自动重启**（内核补丁 + 运行时兜底）
- 默认主机名 / 设备名称与 Wi-Fi SSID 前缀统一为 `Lwrt`
- 包含 eMMC、USB、EXT4、F2FS 等常用存储支持

## 适配设备

| 项目 | 说明 |
| --- | --- |
| 设备型号 | Globitel BT-R320 |
| SoC | MediaTek MT7981B |
| CPU | 2 × Cortex-A53 |
| 内存 | 1GB DDR4 |
| 存储 | eMMC 版本 |
| 无线 | MediaTek MT7976C Wi-Fi 6 |
| 有线网络 | 4个千兆口 |
| 目标系统 | ImmortalWrt 24.10 / Kernel 6.6 |

## 仓库结构

```text
.
├── .github/workflows/              # GitHub Actions 工作流
│   └── bt-r320-24.10-6.6.yml        # 主编译工作流
├── dts/                             # 设备树与镜像定义
│   ├── mt7981b-bt-r320.dts          # 内核 DTS（compatible: bt,r320）
│   └── filogic.mk                   # Device/bt_r320 镜像定义覆盖
├── patches/kernel/                  # 编译期自动应用的内核补丁
│   └── 912-kobject-uevent-reserve-envp-terminator.patch
├── files/etc/uci-defaults/          # 首次启动配置
│   ├── 01-disable-uevent-helper     # 清空失效的 uevent helper（防重启兜底）
│   ├── 99-system-defaults           # Lwrt 名称/主机名/Wi-Fi 前缀
│   ├── 99-yuzhii-uboot.sh           # Yuzhii U-Boot bootargs 兜底
│   └── zzzz-vantage-theme           # 强制 Vantage 为默认主题
├── yuzhii/                          # Yuzhii U-Boot 适配资料
│   ├── mt7981-bt-r320-gpt.json      # eMMC GPT 分区表
│   └── README.md                    # 引导与刷机说明
├── bt-r320.config                   # OpenWrt/ImmortalWrt 编译配置
├── build.sh                         # 编译前自定义脚本
├── diy-part1.sh                     # feeds 更新前自定义脚本
├── Packages.sh                      # 自定义软件包脚本
└── bt-r320-24.10-6.6.md             # Release 说明文件
```

## 云编译方法

### 1. Fork 或克隆仓库

如果需要自行编译，请先 Fork 本仓库，或克隆到自己的 GitHub 账号下。

### 2. 手动触发工作流

进入 GitHub 仓库页面：

```text
Actions -> Build bt-r320 ImmortalWrt 24.10-6.6 -> Run workflow
```

点击 `Run workflow` 后，GitHub Actions 会开始云编译。

### 3. 查看编译进度

编译过程通常需要较长时间，具体耗时取决于 GitHub Actions 当前运行环境、网络状态、源码更新情况和软件包数量。

如编译失败，请优先查看以下步骤日志：

- `Load custom configuration`
- `Download package`
- `Compile firmware`
- `Generate release tag`
- `Upload firmware to release`

## 固件下载

编译成功后，固件通常可以从两个位置获取：

1. **Actions Artifact**
   - 打开对应的工作流运行记录
   - 在页面底部下载 `OpenWrt_firmware_*` 产物

2. **GitHub Releases**
   - 如果 `UPLOAD_RELEASE` 为 `true`，编译成功后会自动创建 Release
   - 固件文件会上传到对应 Release 页面

## 重要配置说明

主要环境变量位于：

```text
.github/workflows/bt-r320-24.10-6.6.yml
```

常用字段说明：

| 字段 | 说明 |
| --- | --- |
| `REPO_URL` | ImmortalWrt 源码仓库 |
| `REPO_BRANCH` | 源码分支 |
| `CONFIG_FILE` | 编译配置文件 |
| `DIY_P1_SH` | feeds 更新前执行脚本 |
| `DIY_P2_SH` | feeds 安装后、编译前执行脚本 |
| `UPLOAD_FIRMWARE` | 是否上传固件产物 |
| `UPLOAD_RELEASE` | 是否发布到 GitHub Releases |

## DTS 与设备适配说明

本项目使用自定义 DTS 文件：

```text
dts/mt7981b-bt-r320.dts
```

编译时会覆盖上游的 `target/linux/mediatek/dts/mt7981b-bt-r320.dts`，并复用上游的
`Device/bt_r320` 名字（由 `dts/filogic.mk` 覆盖镜像定义）。注意 `filogic.mk`
第 1 行把 `DTS_DIR` 改成了内核源码里的 `.../dts/mediatek`，所以设备定义必须保留
`DEVICE_DTS_DIR := ../dts`，让 DTB 从 `target/linux/mediatek/dts/` 编译；
`build.sh` 也会自动补上这一行。关键约定：

- `compatible` 第一项为 `bt,r320`，因此 `board_name` 为 `bt,r320`，可直接复用上游
  `mediatek/filogic` 的 LED、网络与 sysupgrade 逻辑；
- 内存按实际 1GB DDR4 声明；
- MAC 从 `factory` 分区的 `0x24` / `0x2a` 读取，Wi-Fi EEPROM 从 `0x0` 读取；
- 内核使用 FIT 格式，U-Boot 从 GPT `kernel` 分区加载；
- rootfs 使用 squashfs，剩余空间作为 overlay，通过 `root=PARTLABEL=rootfs` 挂载。

如果修改 DTS，请重点检查：

- `compatible` 顺序（第一项决定 `board_name`）
- `pinctrl-0` 引用的节点是否已在 `&pio` 中定义
- `nvmem-cells` 引用的 Factory / EEPROM / MAC 节点是否存在
- 花括号、分号、节点层级是否符合 DTS 语法

## Yuzhii U-Boot 支持

本固件面向 **Yuzhii0718 U-Boot 的 default / stock eMMC GPT 布局**，不适配
`ubootmod` / `ubi` / `openwrt` 变体。要点：

| 项目 | 值 |
| --- | --- |
| GPT 定义 | `yuzhii/mt7981-bt-r320-gpt.json` |
| U-Boot env | GPT 分区 `u-boot-env`，整盘 `0x400000`，大小 `0x80000` |
| kernel | GPT 分区 `kernel`，起始 `0x880000`，32 MiB，FIT 镜像 |
| rootfs | GPT 分区 `rootfs`，起始 `0x2880000` |
| 启动参数 | `root=PARTLABEL=rootfs rootwait console=ttyS0,115200n8` |
| U-Boot 文件 | `bl2-mt7981_bt_r320_SP2_*.img` + `fip-mt7981_bt_r320_SP2-Yuzhii-dhcpd_*.bin` |

`build.sh` 会把 `uboot-envtools` 中的 `bt,r320` 从 FIT/NMBM 分支移到 eMMC 分支，
使 `fw_setenv` / `fw_printenv` 正确指向 `u-boot-env` 分区。首次启动的
`99-yuzhii-uboot.sh` 仅会在 `bootargs` 缺失时写入兜底值，不改动 `bootcmd`。

工作流会先把仓库的 `files/` 移到 `openwrt/files/` 再执行 `build.sh`。现在
`build.sh` 会先检查 `openwrt/files/etc/uci-defaults/`；即使 `files/` 目录漏传，
也会自动生成 `99-yuzhii-uboot.sh`、`99-system-defaults`、`zzzz-vantage-theme` 和
`01-disable-uevent-helper`，不会因缺少单个脚本而中断编译。已存在的脚本不会被覆盖。

完整的刷机顺序、Web UI 地址与备份建议见 [`yuzhii/README.md`](yuzhii/README.md)。

## 内核自动重启修复

本固件修复了 BT-R320 在 Linux 6.6.133 上出现的**无规律自动重启**。根因是
`CONFIG_UEVENT_HELPER=y` 且 helper 路径指向不存在的 `/sbin/hotplug`：当某个 uevent
携带足够多的环境变量时，`lib/kobject_uevent.c` 的 `add_uevent_var()` 会把 64 个
`envp` 槽占满而不留 NULL 终止符，随后 `kernel_execve()` 越界读取并触发空指针 Oops，
`panic=3` 使设备 3 秒后重启。pstore 中的调用栈为
`__pi_strnlen → copy_string_kernel → kernel_execve → call_usermodehelper_exec_async`。

修复分两层：

1. **编译期**：`build.sh` 把
   `patches/kernel/912-kobject-uevent-reserve-envp-terminator.patch` 安装到
   `target/linux/generic/hack-6.6/`，由 OpenWrt 构建系统自动应用。补丁把
   `env->envp_idx >= ARRAY_SIZE(env->envp)` 改为
   `env->envp_idx >= ARRAY_SIZE(env->envp) - 1`，为终止符保留最后一个槽位。
   同时把 `target/linux/generic/config-6.6` 中的
   `CONFIG_UEVENT_HELPER_PATH` 置为空，直接禁用失效的 helper。
2. **运行时**：首次启动脚本 `01-disable-uevent-helper` 清空
   `/proc/sys/kernel/hotplug`。procd 通过 netlink 处理 uevent，不依赖该 helper。

两层措施互不冲突；即使漏传 `patches/` 目录，`build.sh` 也会因找不到补丁而明确报错，
避免编译出仍会重启的固件。

## 默认主题、名称与内置应用

| 项目 | 默认值 | 说明 |
| --- | --- | --- |
| LuCI 主题 | [Vantage](https://github.com/anothaDev/luci-theme-vantage) | 自动跟踪上游 `main` 最新版本（不固定版本号，每次编译取最新）；`zzzz-vantage-theme` 在首次启动时强制选中，之后可自由切换 |
| Vantage 仪表盘 | `luci-app-vantage` | 登录后默认落地页，显示网络链路、CPU/内存、Wi-Fi、客户端、端口与防火墙状态，含中文翻译 |
| 主机名 / 设备名称 | `Lwrt` | 同时作为 system description 与 Tailscale 默认机器名 |
| Wi-Fi SSID | `Lwrt`、`Lwrt_2.4G`、`Lwrt_5G` | 由 `99-system-defaults` 替换首次启动时生成的 `ImmortalWrt` 前缀；若原 SSID 带随机后缀则保留为 `Lwrt_<后缀>` |
| Tailscale | `tailscale` + `luci-app-tailscale` | 守护进程来自 `immortalwrt/packages` feed，LuCI 页面来自 `asvow/luci-app-tailscale`，含中文翻译 |
| NetWiz | `luci-app-netwiz` | 极简网络设置向导，固定 `v1.7.5`，通过 feed 接入，含简体/繁体中文翻译 |
| XxEasyMesh | `xxeasymesh` + `luci-app-xxeasymesh` + 兼容层 | EasyMesh R2 控制器/代理守护进程（预编译 aarch64 二进制，2.0.3），内置 Web UI :7890；加入 LuCI 概览页（服务 → XxEasyMesh）；固件内置 `files/usr/share/xxeasymesh-compat/` 兼容层，修复闭源 mtwifi 下 WiFi 信息不上报与模板 SSID 不生效的问题；替代原 mtk-easymesh |
| FRP 客户端 | `frpc` + `luci-app-frpc` | frp 内网穿透客户端（feeds 内置 v0.51.3），含 LuCI 管理页与简体中文翻译 |

`diy-part1.sh` 负责加入 Vantage 与 NetWiz feed，`Packages.sh` 负责拉取 Tailscale 的 LuCI 页面。
NetWiz 是纯脚本应用，无需额外编译依赖；在 LuCI 菜单末尾的「网络向导」中打开。
首次开机后仍需在 LuCI 的 Tailscale 页面登录并加入你的 tailnet；固件不预置任何密钥。

### XxEasyMesh 与 FRP 客户端

- `Packages.sh` 从 `qwe-qaq/Actions-OpenWrt-AN758X` 稀疏克隆 `packages/xxeasymesh` 子目录到 `openwrt/package/`，并把自带的 CRLF 脚本转成 LF（否则 `/etc/init.d/xxeasymesh` 在设备上会报 bad interpreter）。
- `xxeasymeshd` 是**上游预编译的 aarch64 静态 Go 二进制**，本包不交叉编译，只做 sha256 校验与安装。BT-R320 的 `CONFIG_ARCH="aarch64"`，因此能通过 Makefile 的架构检查。上游没有公开源码；固件内含 `mtk_turnkey` 与 H3C 两套厂商参数。
- `luci-app-xxeasymesh` 从 `qwe-qaq/Actions-PonWrt-AN758X` 稀疏克隆 `packages/luci-app-xxeasymesh` 子目录到 `openwrt/package/`，是纯 LuCI 界面包（`LUCI_PKGARCH:=all`，无二进制），提供「服务 → XxEasyMesh」概览页（状态/日志/票据登录/重启/配置回滚/一键转 AP 代理）。它的 rpcd 与 cgi-bin 脚本同为 CRLF，打包前一并转成 LF。
- 守护进程自带 Web 管理界面 `http://<路由器IP>:7890/`；同时可用 LuCI → 服务 → XxEasyMesh 查看状态。默认 `enabled=1`，开机自启；依赖 `nftables` + `kmod-nft-bridge` + `ubus` + `jshn` + `rpcd`，相关配置已启用。
- 这是与 mtk-easymesh（wapp/bs20）**二选一**的方案：已移除 `luci-app-mtk-easymesh` 及其语言包和 `mtwifi-wapp`，避免两套 EasyMesh 同时改写无线配置。XxEasyMesh 通过 UCI/ubus 与 hostapd 交互，实际联网效果需在真机验证。
- `frpc` / `luci-app-frpc` / `luci-i18n-frpc-zh-cn` 来自 `immortalwrt/packages` 与 `immortalwrt/luci` 的 `openwrt-24.10` feed，无需额外仓库。默认未启用服务，需在 LuCI → 服务 → Frp 客户端内填写服务端地址与 token 后启用。

#### XxEasyMesh 兼容层（已随固件固化）

BT-R320 用闭源 mtwifi 驱动，与预编译 `xxeasymeshd` 的标准 OpenWrt HAL 假设不兼容。固件通过 `files/` overlay 内置了在真机验证过的四处修复，无需刷机后手动操作：

- **Agent 角色固化 + 运行时自愈**：出厂配置为 `role=auto` + 空 `controller_url`，`xxeasymeshd` 会把自己判定为 `controller_headless`，不做 agent，Controller 既收不到本机 IP/WiFi 状态也下不了模板。两层保障：① `60-xxeasymesh-compat` 首次启动时把 `auto`/`controller_headless`/空的 role 设为 `agent`，空 URL 设为 `http://192.168.100.1:7890`（尊重手动配置，mode 100755）；② **`ensure-agent-role.sh` 常驻守护**每 60 秒检查一次 role/URL，发现退回 `auto`/`controller_headless` 就自动改回 `agent` 并重启 agent。这是关键补充——uci-defaults 只在首次启动跑一次，**"保留配置"刷机时不会重跑**，靠它才能保证每次刷机/重启后都自动修回 agent，无需任何手动操作。手动改成 `controller` 的会被尊重，不会被覆盖。
- **WiFi 信息上报**：mtwifi 的 hostapd 只注册全局 `hostapd` ubus 对象，没有 `hostapd.<接口名>` 对象（且闭源驱动无 nl80211，`iw dev` 不可用），导致 Agent 读不到本地 BSS，主节点显示 `has_wifi:false`、`bsses:null`。兼容层用 ucode（`hostapd-compat.uc`）发布 `hostapd.ra0` / `hostapd.rax0` 对象，实现 `get_status` / `get_clients`，数据取自 `iwinfo` ubus。修复后主节点能看到本机的 Radio/BSS、信道、客户端，信道规划与漫游引导恢复正常。
- **模板 SSID 生效**：`xxeasymeshd` 把控制器下发的模板写进通用 `default_radio0/1` section，但这些 section 在 mtwifi 下没有真实 netdev（ifname 为 `0`），实际广播走 `default_MT7981_1_1/2`。`sync-template.sh` 守护进程检测模板变化后，把 ssid/encryption/key 镜像到真实 section 并按需重载对应 radio（仅在字段变化时动作，平时零 reload）；重载后会补一次 `ip link set ra0/rax0 up`，避免闭源驱动把接口留在 DOWN。`60-xxeasymesh-compat` 在首次启动时创建 `radio0/1`（`disabled=1`）与 `default_radio0/1` 占位 section，让 Agent 的 `uci set wireless.default_radioX.*` 不再报 `Invalid argument`（否则 tx_guard 会无限回滚）；占位 device 禁用是为了避免 netifd 在同一 phy 上启动第二个 hostapd 导致真实接口变成 `ifname 0`。
- **节点显示真实主机名**：预编译 `xxeasymeshd` 上报固定的 `vendor_name="XxEasyMesh OpenWrt Native Node"`，从不发送系统主机名，主节点 UI 因此把本机显示为 `xx_openwrt`，无法在前端代码里改（前端 JS 编译进二进制）。`hostname-display.sh` 从 `/proc/sys/kernel/hostname` 和本机 AL MAC OUI 生成厂商 profile，通过 Controller 的 `/api/xxeasymesh/v1/vendors/save` API 注册 `display_name = 真实主机名`（如 `Lwrt`）；profile 的 caps 逐字段复制 native `xx_openwrt`，不改变任何 mesh 行为。守护进程每 120 秒重推一次，Controller 重启后也能自愈。
- **开机自启**：`/etc/init.d/xxeasymesh-compat`（`USE_PROCD=1`、`START=90`，早于 xxeasymesh 的 `95`）用 procd 托管四个守护进程（`hostapd-compat.uc`、`sync-template.sh`、`hostname-display.sh`、`ensure-agent-role.sh`）并支持异常自动拉起，`60-xxeasymesh-compat` 在首次启动时 enable 服务。
- 相关文件：`files/etc/init.d/xxeasymesh-compat`、`files/etc/uci-defaults/60-xxeasymesh-compat`、`files/usr/share/xxeasymesh-compat/hostapd-compat.uc`、`files/usr/share/xxeasymesh-compat/sync-template.sh`、`files/usr/share/xxeasymesh-compat/hostname-display.sh`、`files/usr/share/xxeasymesh-compat/hostname-display.json.tpl`、`files/usr/share/xxeasymesh-compat/ensure-agent-role.sh`。若以后换用开源 `wpad`/mac80211 驱动或上游修复了 HAL，可移除这一层。

#### LuCI 管理员密码修复（已随固件固化）

这套固件的 musl `crypt()` 只支持 MD5（`$1$`），而 busybox `passwd` 默认用 SHA-256；LuCI 改密码时写死调用 `busybox passwd`（不带 `-a`），导致 `crypt()` 返回 NULL、报 `bad salt`，网页上改不了管理员密码。`files/etc/uci-defaults/61-luci-passwd-md5` 在首次启动时幂等修补 `luci.sys.user.setpasswd`，改用 `busybox passwd -a md5`，并补齐 dnsmasq 上游 DNS（`223.5.5.5` / `119.29.29.29`），顺带解决 `127.0.0.1` 解析 REFUSED、NTP 不同步、opkg 下载失败这一串连锁问题。真机验证：修补后 `setpasswd()` 返回 0、shadow 正确写入 MD5 哈希，网页可正常改密码。

## 刷机前准备

刷机前建议至少完成以下备份：

1. 原厂完整固件
2. eMMC 分区表
3. Factory / EEPROM 分区
4. MAC 地址信息
5. U-Boot 环境变量
6. 当前可正常启动的系统镜像

建议具备 UART 串口救砖条件后再进行首次刷机。

## 风险提示

请确认以下事项后再刷写固件：

- 设备确实为 Globitel BT-R320 eMMC 版本
- 固件与设备分区布局匹配
- 已准备好回滚方案
- 刷机过程中避免断电
- 不要将其他设备型号固件刷入本设备

如果设备硬件批次、分区布局或启动方式与本仓库定义不同，可能导致无法启动。

## 常见问题

### 编译失败怎么办？

优先查看 GitHub Actions 中 `Compile firmware` 的失败日志。常见原因包括：

- DTS 语法错误
- DTS 引用了不存在的节点标签
- 软件包源码拉取失败
- feeds 包冲突
- GitHub Actions 磁盘空间不足

### 找不到固件产物怎么办？

请确认工作流是否完整成功。如果 `Compile firmware` 失败，后续上传步骤会被跳过，不会生成固件产物。

### 是否可以直接用于生产环境？

不建议直接用于生产环境。建议先在测试设备上验证网络、无线、存储、升级、回滚等功能。

### 默认管理地址和密码是什么？

具体以 ImmortalWrt 构建结果为准。首次启动后请尽快通过 LuCI 或 SSH 设置安全密码，并检查防火墙、远程访问等配置。

## 免责声明

本项目仅供学习、研究和合法自用。刷机和修改固件存在风险，使用者应自行确认设备型号、硬件版本、分区布局和回滚方案。因使用本项目导致的任何设备损坏、数据丢失或其他后果，项目维护者不承担责任。

## 致谢

- [ImmortalWrt](https://github.com/immortalwrt/immortalwrt)
- [padavanonly/immortalwrt-mt798x-6.6](https://github.com/padavanonly/immortalwrt-mt798x-6.6)
- [P3TERX Actions-OpenWrt](https://github.com/P3TERX/Actions-OpenWrt)
- OpenWrt / ImmortalWrt 社区贡献者
- 维云模型开发平台 https://vsllm.com
