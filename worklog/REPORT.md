# Xiaomi Mi 10S（thyme）主线 Linux 移植 — 硬件取证报告

生成时间：2026-12-12　设备串号：461c1f3f　系统包：xiaomi.eu_THYME_OS1.0.4.0.TGACNXM_13（Android 13）

---

## 1. 手机当前状态（fastboot 实测）

| 项目 | 值 | 说明 |
|---|---|---|
| product | `thyme` | 小米 10S，型号 M2102J2SC |
| SoC | SM8250-AC（骁龙 870，kona v2.1） | dtb 中 `model = "Qualcomm Technologies, Inc. kona v2.1 SoC"` |
| Bootloader | **unlocked: yes** | 已解锁，可刷自定义镜像 |
| secure | yes | 安全启动熔丝在位；靠解锁状态放行自定义镜像 |
| current-slot | a | A/B 双分区设备 |
| slot a | successful: yes, retry 6 | 当前系统可用 |
| slot b | successful: no, retry 7 | B 槽从未成功启动过（不用管） |
| anti | 1 | 防回滚计数 1，**不要刷更低版本官方固件** |
| kernel 引导方式 | `kernel:uefi` | 走 Xiaomi ABL，本质是 UEFI 引导链 |
| boot_a 分区 | 0xC000000（192 MB） | 空间很充裕，能塞大内核 |
| vendor_boot_a | 0x6000000（96 MB） | 装 dtb + vendor ramdisk |
| super | 0x220000000（8.5 GB） | system/vendor/product 等动态分区 |
| 电池 | 4313 mV，soc-ok | 电量足够刷写 |

结论：**这块机器具备从零移植主线的前提条件**（BL 已解锁、A/B 可回滚、fastboot 正常）。

---

## 2. ROM 包结构解读（哪些能用、哪些不能）

4.10 GB，fastboot 刷机包格式：

| 文件 | 内容 | 对移植的价值 |
|---|---|---|
| `images/boot.img` | v3 头，kernel 50.2 MB + ramdisk 47.6 MB (gzip) | 内核是 **Linux 4.19.157-perf**（clang 10 编译）。可作下游参考，**不能当主线用** |
| `images/vendor_boot.img` | v3 头，vendor_ramdisk 2.1 KB，dtb 1.54 MB | dtb 是 kona SoC 公共部分，硬件地址/时钟/PMIC 的权威来源 |
| `images/dtbo.img` | 29 个 overlay，其中 **#5 = `xiaomi thyme`** | 机型专属硬件全在这里：面板、触控、GPIO、regulator |
| `images/modem.img` | FAT16（等于 `/vendor/firmware_mnt`） | 基带固件；主线跑通话时才会用到 |
| `images/bluetooth.img` | FAT16 | 蓝牙固件（主线一般从 linux-firmware 取，一般不需要） |
| `images/dsp.img` | 原始二进制 | ADSP/CDSP 固件载体 |
| `images/super.img.0~13` | Android **sparse** 镜像切片 | 真正的 `/vendor`（含 WLAN、ADSP 固件、touch 固件 bin）在里面，需要 unsparse + lpunpack 才能取 |
| `xbl / abl / tz / hyp / cmnlib*` | 引导与安全固件 | **只在救砖时用**，不要动 |

> 关键认知：包里没有“驱动”可以直接搬到主线。设备树给的是**硬件描述**，内核驱动要靠主线代码 + 你自己写。

---

## 3. 从 dtbo 提取到的硬件清单

来源：`dts/thyme_overlay.dts`（`model = "Qualcomm Technologies, Inc. xiaomi thyme"`）

| 子系统 | 器件 / 节点 | 主线移植要点 |
|---|---|---|
| PMIC | PM8150 / PM8150B / PM8150L / PM8009 | 主线 `pm8150.dtsi` 等齐全，直接 include |
| 充电 | SMB1390（主充）+ SMB1355（并联） | 主线有 `qcom,smb1390` 相关支持，需核对 |
| 电量计 | `qcom,fg-gen4` | 主线有 `qcom-pm8150b` fuel gauge（在 pm8150b） |
| 显示面板 | 候选节点：`j3s_37_02_0a`（1080×2400@144 上限）、`k81_35_02_0b`、`l81a_42_04_0a`；均为 DSI **video mode** | 实际用哪块由 ABL 传的 panel id 决定；主线需自写 panel driver，初始化序列可从本 dts 直接抄 |
| 触控 | **Goodix GT9889** @ i2c 0x5d，固件 `goodix_gt9886_fw_J2.bin` | ⚠️ 主线 `goodix.yaml` 只支持到 gt9286/gt967，**不含 gt9889**；另有 `goodix_berlin` 驱动（GT99xx 系列），是否兼容需验证。**这是第一个难点** |
| 指纹 | `goodix,fingerprint`（屏下光学） | 主线基本无望，优先级最低 |
| 存储 | `qcom,ufs-phy-qmp-v4` | 主线 UFS 驱动成熟，能跑 |
| 背光 | `qcom,pm8150l-spmi-wled` | 主线有 wled 驱动 |
| NFC | 有（中断 + pinctrl 已定义） | 需核对具体型号（NXP/ST） |
| 音频 | 走 kona snd-card | 主线 `qcom,q6afe`/`q6asm` 可用，codec 需核对 |
| 基带 | SoC 内置 X55 | 主线 modem 支持极弱，最后再做 |

触控相关 GPIO（可直接用于 dts）：

```dts
goodix,reset-gpio = <&tlmm 0x26 0>;      /* GPIO 38 */
goodix,irq-gpio   = <&tlmm 0x27 0x2800>; /* GPIO 39, 上拉 */
goodix,panel-max-x = <1080>; goodix,panel-max-y = <2339>;  /* 0x437 / 0x923 */
goodix,fw-name    = "goodix_gt9886_fw_J2.bin";
```

---

## 4. 上游现状（决定工作量的关键）

| 检查项 | 结果 |
|---|---|
| SM8250（kona）主线支持 | **成熟**：CPU/PSCI、UART、UFS、USB、display 框架、remoteproc 都已 upstream |
| 主线 `arch/arm64/boot/dts/qcom/sm8250-xiaomi-thyme.dts` | **不存在**（已验证 404） |
| 主线里其他小米 SM8250 手机 dts | 也不存在（`sm8250-xiaomi-umi`、`sm8250-xiaomi-elish` 均无）；主线 SM8250 只有 MTP/RB5 等参考板 |
| postmarketOS 设备列表 | Xiaomi 分类里**没有 Mi 10S** |
| 社区主线树 | `gitlab.com/sm8250-mainline/linux`（SM8250 手机移植的主要工作分支，含面板/触控/regulator 经验补丁） |
| 主线 goodix 触控 | 不支持 GT9889（见上） |

**含义**：SoC 底座不用从零写，但**机型板级 + 面板驱动 + 触控驱动三块要自己补**，工作量属于“中等偏上”，不是“一键移植”。

---

## 5. 建议的实施顺序

**第 0 步｜环境**
把编译放到 Linux 上（你的「云主机」环境合适）：`git`、`aarch64-linux-gnu-` 或 clang、`dtc`、`mkbootimg`（Android boot v3/v4 打包）。

**第 1 步｜选对基线，别从 torvalds 裸主线起步**
```bash
git clone https://gitlab.com/sm8250-mainline/linux
# 检出 sm8250/v6.x 分支，里面已有 kona 手机的面板/触控/PMIC 经验
```

**第 2 步｜写第一个 dts**
新建 `arch/arm64/boot/dts/qcom/sm8250-xiaomi-thyme.dts`：
- `compatible = "xiaomi,thyme", "qcom,sm8250";`
- 从 `sm8250-mtp.dts` 抄骨架（PMIC include、UFS、USB、UART）
- 从本报告的 `thyme_overlay.dts` 抄引脚、regulator、面板、触控节点
- 在 `Documentation/devicetree/bindings/arm/qcom.yaml` 增加 `xiaomi,thyme`

**第 3 步｜最小启动（不刷机）**
只开 UART + UFS + USB，用 `fastboot boot boot.img` 内存加载：
```bash
mkbootimg --header_version 4 --kernel Image --ramdisk initramfs.gz \
          --dtb sm8250-xiaomi-thyme.dtb --pagesize 4096 -o boot.img
fastboot boot boot.img
```
- ABL 会按 board-id 选 dtb，**dtb 要打进镜像**，不要指望它自己去分区里找
- 先加 `earlycon` + `pstore/ramoops`，黑屏时还能拿到 log
- 风险可控：只是内存启动，断电即恢复；A 槽保持可用

**第 4 步｜显示**
从 `thyme_overlay.dts` 的 `qcom,mdss-dsi-j3s_37_02_0a-*` 里提取 `panel-init-sequence`，按主线 `panel-mipi-dsi` 写 panel driver（DSC 要一并处理）。

**第 5 步｜触控**
GT9889 需要驱动。两条路：把 `goodix_berlin` 改造成支持 9889，或从厂商 4.19 驱动移植。跑通前先用 USB 键鼠 / USB 网络登录。

**第 6 步｜外壳功能**
充电与电量计 → WLAN（QCA6390，固件已取出，见 FIRMWARE.md）→ 音频 → 传感器 → 最后才是 modem。

---

## 6. 本次已产出文件

```
thyme-mainline/
├─ images/                 boot.img / vendor_boot.img / dtbo.img（从 ROM 抽取）
├─ unpack/boot/            kernel（Linux 4.19.157-perf, 50 MB）、ramdisk（gzip）
├─ unpack/vendor_boot/     dtb（kona v2.1 SoC 基线, 1.54 MB）
├─ unpack/dtbo/            29 个 overlay，05_index5.dtb = xiaomi thyme
├─ dts/
│   ├─ vendor_boot.dts     kona SoC 设备树（可读版）
│   └─ thyme_overlay.dts   thyme 机型设备树（可读版，硬件信息都在这里）
└─ tools/unpack_android.py 自写的 boot/vendor_boot/dtbo 解包 + FDT 反编译工具
```

---

## 7. 风险提示

1. `anti: 1` + 已解锁：**不要刷低于当前版本的官方固件**，也不要用第三方工具乱写 xbl/abl/tz。
2. 任何时候保留 A 槽可启动；刷写只碰 `boot_a`，出问题 `fastboot --set-active=a` 回滚。
3. 主线内核拿到显示之前，机器会“黑屏但已启动”，必须提前准备好 UART 或 USB 网络，否则无法调试。
4. 网上有“小米 10S 主线全部功能可用”的视频（内核版本写 7.2），**我没有找到对应的上游代码或设备树可核实**，建议当参考而非依据。

---

## 8. 修订与补充（固件清点之后）

本报告第 3、5 节原有几处偏乐观/不准确的表述，以本节为准：

1. **Wi-Fi/蓝牙是 QCA6390，不是 WCN6855**。设备树 `bt_qca6390`、`modem.img` 里的 `image/qca6390/`、蓝牙固件 `htbtfw20.tlv`/`htnv20.bin` 三方互证。主线 `ath11k` 与 `hci_qca`（`qcom,qca6390-bt`）都支持。
2. **Modem 是外挂 SDX55**，不是集成的 X55。`modem.img` 里有 `sdx55m/` 一整套 sbl1/xbl/tz/hyp/aop/apps/qdsp6sw，等于一台独立小系统。主线 `q6v5_pas` 没有 `sm8250-mpss-pas`，这一项直接放弃。
3. **PM8150B 在主线只有 PON / VBUS / Type-C / ADC**，没有充电器（SMB5）也没有电量计（FG）建模；SMB1390 只有安卓下游 dts 出现过，主线无驱动。充电 + 电量计是整条路线里最硬的缺口。
4. **触控 GT9889 主线不支持**：`goodix_berlin_i2c.c` 只匹配 `goodix,gt9916`，且注释写明只能驱动"已烧好固件/配置"的 Rev A/D，不负责烧录。
5. **`super.img.0~13` 是 14 个独立 sparse 镜像**，各自描述完整 9.13GB 输出、只带自己那一片数据。必须逐个解稀疏并覆盖写入同一文件；直接拼接再解会得到 system/vendor 全零的废镜像。
6. **`dsp.img` 是 ext4**，装的是 ADSP/CDSP 用户态库（fastrpc shell、音频解码模块），主线 q6apm/audioreach 栈用不到。
7. 固件已全部就位：`firmware/qcom/sm8250/`（adsp/cdsp/slpi/venus + a650 zap/GMU/SQE）、`firmware/ath11k/QCA6390/`（amss/m3/bdwlan）。详见 `FIRMWARE.md`。