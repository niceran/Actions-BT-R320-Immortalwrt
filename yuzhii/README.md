# BT-R320 + Yuzhii0718 U-Boot 适配说明

本目录记录固件与 Yuzhii U-Boot 的对接约定。固件使用 **stock / default eMMC GPT 布局**，
不要刷 `ubootmod`、`ubi` 或 `openwrt` 变体的 FIP。

## 1. 分区表

`mt7981-bt-r320-gpt.json` 与 Yuzhii 源码 `mt798x_gpt/mt7981-bt_r320.json` 一致，
单位为 512 字节扇区：

| 分区 | 起始 | 结束 | 字节偏移 | 大小 | 用途 |
|------|------|------|----------|------|------|
| GPT | 0 | 33 | 0x0 | 17 KiB | 分区表 |
| u-boot-env | 8192 | 9215 | 0x400000 | 512 KiB | U-Boot 环境变量 |
| factory | 9216 | 13311 | 0x480000 | 2 MiB | EEPROM / MAC（**必须保留**） |
| fip | 13312 | 17407 | 0x680000 | 2 MiB | Yuzhii FIP（U-Boot + ATF） |
| kernel | 17408 | 82943 | 0x880000 | 32 MiB | FIT 内核 + DTB |
| rootfs | 82944 | 2180095 | 0x2880000 | 约 1 GiB | squashfs + overlay |

生成 GPT：把 `mt7981-bt-r320-gpt.json` 放入 Yuzhii 源码的 `mt798x_gpt/` 目录后执行
`make gpt`。

### 与现有 512M rootfs / production 布局的兼容性

BT-R320 常见的原厂 / lgs2007m 分区表前 5 个分区与上表**完全一致**：

| 分区 | 起始扇区 | 结束扇区 |
| --- | --- | --- |
| u-boot-env | 8192 | 9215 |
| factory | 9216 | 13311 |
| fip | 13312 | 17407 |
| kernel | 17408 | 82943 |
| rootfs | 82944 | 1131519（512 MiB） |

其后通常是 `production` 1131520–2180095 与 `userdata`。Yuzhii 版只是把 `rootfs`
延伸到 2180095 并去掉 `production`/`userdata`。

本固件按**分区名** `kernel` / `rootfs` 写入镜像，rootfs 镜像约 160 MiB，小于 512 MiB，
因此：

- 若你当前 U-Boot 是 stock FIT 类型，`kernel` 起始 17408、`rootfs` 起始 82944，
  **无需先刷 Yuzhii GPT** 也能启动和 sysupgrade；
- 环境变量分区同为 `u-boot-env`（0x400000 / 0x80000），`fw_setenv` 配置也一致；
- 但 Yuzhii 的 failsafe Web UI、DHCPD、环境变量管理需要刷入 Yuzhii BL2 + FIP，
  只刷固件不会获得这些功能；
- 若你的分区名或起始扇区不同（例如 ubootmod / `rootfs_2nd` 布局），
  则需先备份并改写为上面的 GPT。

管理地址：本仓库未在 `files/` 中固化 `192.168.6.1`。若通过 `sysupgrade`（不带 `-n`）
升级，现有 LAN IP 会保留；若通过 U-Boot Web UI 全新刷写或使用 `sysupgrade -n`，
首次启动通常是 ImmortalWrt 默认的 `192.168.1.1`。

## 2. 需要刷入的 U-Boot 文件

从 [VIKINGYFY/UBOOT-CI](https://github.com/VIKINGYFY/UBOOT-CI/releases) 或
[Yuzhii0718/bl-mt798x-dhcpd](https://github.com/Yuzhii0718/bl-mt798x-dhcpd) 下载：

- `bl2-mt7981_bt_r320_SP2_*.img`
- `fip-mt7981_bt_r320_SP2-Yuzhii-dhcpd_*.bin`（**default / stock layout 变体**）

BT-R320 的 U-Boot 默认地址为 `192.168.8.1`，电脑可设 `192.168.8.100/24`，
开机按住 RESET 进入 failsafe Web UI 后上传上述文件。

## 3. 固件镜像

本仓库产出：

```text
*-immortalwrt-mediatek-filogic-bt_r320-squashfs-sysupgrade.bin
```

它包含：

- `kernel`：FIT 格式（`kernel-bin | lzma | fit lzma <dtb>`），写入 GPT 的 `kernel` 分区；
- `rootfs`：squashfs，写入 GPT 的 `rootfs` 分区，剩余空间作为 overlay；
- metadata：`board=bt,r320`，与 OpenWrt 上游 `mediatek/filogic` 板级脚本一致。

内核 DTB 的 `compatible` 第一项为 `bt,r320`，因此 `board_name` 为 `bt,r320`，
可以直接复用上游的 `01_leds` / `02_network` / `emmc_do_upgrade` 逻辑。

## 4. U-Boot 环境变量

- env 设备：GPT 分区 `u-boot-env`（`/dev/mmcblk0p1`）
- 偏移：分区内 `0x0`（整盘 `0x400000`）
- 大小：`0x80000`

固件内 `uboot-envtools` 已针对该布局修正；首次启动的 uci-default 会在
`bootargs` 缺失时写入 `root=PARTLABEL=rootfs rootwait console=ttyS0,115200n8`。
不会修改 `bootcmd` / `bootconf`，以保留 Yuzhii failsafe Web UI 的行为。

常用检查：

```sh
board_name
fw_printenv bootargs
lsblk -o NAME,PARTLABEL,SIZE /dev/mmcblk0
```

## 5. 刷机顺序（推荐）

1. 备份整盘（约 1.1 GiB）以及 `factory` 分区中的 MAC/EEPROM。
2. 若当前不是 Yuzhii GPT，先在 Yuzhii U-Boot 的 Flash Editor 中写入上面的 GPT。
3. 通过 failsafe Web UI 更新 BL2 与 FIP（default 变体）。
4. 在同一个 Web UI 的固件升级页上传本仓库的 `sysupgrade.bin`；或在已运行的
   OpenWrt 中执行 `sysupgrade -n <image>`。
5. 重启后确认 `board_name=bt,r320`、网络/Wi-Fi 正常，再设置 root 密码。

> 变砖风险由使用者自行承担。刷 U-Boot 前务必保留可串口救砖的条件。
