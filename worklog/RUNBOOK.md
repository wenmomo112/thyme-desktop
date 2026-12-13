# thyme 主线诊断 — 运行手册（2026-12-13 00:50 更新）

本文件记录**当前真实状态、已确认的证据、以及下一步要执行的动作**。所有命令都在
`C:\Users\Administrator\Doubao\chats\2026-12-12\new-chat\thyme-mainline` 下执行，
fastboot/adb 在 `D:\s\platform-tools\`。

---

## 0. 设备恢复（手机黑屏无反应时）

内核 hard hang 时 `panic=10` 不会触发，手机不会自己回 fastboot。物理复位：

1. 长按 **电源键 12~15 秒**（PMIC 硬复位）
2. 松手后立刻按住 **音量减 + 电源**，直到出现 FASTBOOT
3. `fastboot devices` 应看到 `461c1f3f`

**刷机前必须存在的原厂镜像**（都在 `images/`，不要删）：
`vendor_boot.img`（原厂 96MB dtb 段）、`dtbo.img`（原厂 29 个 overlay）、`boot.img`。

---

## 1. 已确认的事实（带证据）

| 事实 | 证据 |
|---|---|
| ABL 接受并交出控制权 | `fastboot boot build/boot-vhe.img` → `Sending OKAY / Booting OKAY` |
| 内核 7 秒内把 USB 关掉且**永不回连**，之后整机 hard hang | 400ms 全量 USB 差分监视 140s，只有 `- GONE`，无任何 `+ NEW`（含 `1d6b:0104` gadget、adb、9008 EDL） |
| `fastboot boot` 用的 dtb **不是** boot.img 里的 | boot.img 是 header **v3**，v3 没有 dtb 字段；dtb 来自 `vendor_boot` 分区的 dtb 段 |
| 设备上的 vendor_boot 一直是原厂 | dtb 段 1,613,832 字节 = 5 个 FDT 直接拼接（无 `0xD7B7AB1E` 表头），全是安卓 4.19 下游 kona 树 |
| 打错过 dtb | `build/thyme-min.dtb` 的 model = `Qualcomm Technologies, Inc. SM8250 MTP`（不是 thyme） |
| 正确的 dtb 早就编出来了 | `build/thyme-v6.dtb`：model `Xiaomi Mi 10S (thyme)`、`msm-id <0x164 0x20001>`、`board-id <0x2d 0>`，与 `fastboot getvar hw-revision` = **20001** 一致 |
| 屏幕上永远不可能有日志 | 内核内置 config：`# CONFIG_FB_SIMPLE is not set`、`# CONFIG_DRM_SIMPLEDRM is not set`、`CONFIG_DRM=m` |
| pstore 可用但要地址对 | `CONFIG_PSTORE=y / PSTORE_RAM=y / PSTORE_CONSOLE=y` |
| USB ACM gadget 驱动都在 | `CONFIG_USB_G_SERIAL=y / USB_CONFIGFS=y / USB_DWC3=y` |
| 串口驱动都在 | `CONFIG_SERIAL_QCOM_GENI=y / _CONSOLE=y` |
| 面板/触控驱动没进内核 | `strings Image-vhe`：`xiaomi,j2-38-0c-0a` 0 次、`goodix` 0 次 |
| initramfs 本身是好的 | `build/initramfs-v4` 的 init 已含 configfs ACM gadget + ttyGS0 shell + 90s 超时回 fastboot |
| ramoops 地址与 TWRP/MIUI 不共用 | 原 dts 写 `0x27f000000`；下游 MIUI/TWRP 实际挂在 `0xb0000000` |

**结论**：卡点是「内核拿到的是下游 DT（/memory 占位、compatible 对不上）→ 早期死锁；
而它既没有屏幕输出能力，也没有把日志留在能读回来的地方」。不是编译问题，不是 ABL 拒绝。

---

## 2. 本次已准备好的镜像

| 文件 | 内容 |
|---|---|
| `build/vendor_boot-diag.img` | 原厂 vendor_boot 结构，**dtb 段换成 119,984 字节的 thyme 主线 FDT**，ramoops 移到 `0xb0000000`（console 2MB / record 0） |
| `build/boot-diag2.img` | `Image-vhe` + `initramfs-v4`，cmdline `console=ttyGS0,115200 loglevel=8 ignore_loglevel panic=10` |
| `build/dtbo-empty.img` | 合法空 dtb 表（`d7b7ab1e / 32 / 32 / 0 / 32 / 4096`），去掉作用在主线 DT 上的下游 overlay |
| `tools-img/twrp-thyme.img` | thyme TWRP（A15 版），只用来 `adb shell` 读 `/sys/fs/pstore` |

生成它们用的脚本（都在 `tools/`）：`fix_ramoops.py`、`vendor_boot_patch.py`、`pack_boot.py`。

---

## 3. 下一步（手机在 fastboot 后执行）

```powershell
cd C:\Users\Administrator\Doubao\chats\2026-12-12\new-chat\thyme-mainline
.\tools\run_diag_boot.ps1        # 刷 vendor_boot + 空 dtbo，启动，并全程监视 USB
```

判定标准：

- 出现 `+ NEW ... VID_1D6B&PID_0104`（gadget ACM）→ **成功**，串口设备变成 COMx，
  用 PuTTY/`plink -serial COMx` 或 `python -m serial.tools.miniterm COMx 115200` 连进去拿 root shell。
- 出现 `+ NEW ... VID_18D1&PID_D00D` → adb 起来了，`adb shell` 直接进。
- 只有 `- GONE` 之后无任何 `+ NEW` → 还是 hard hang，此时日志在 `0xb0000000` 的 ramoops 里：
  跑 `.\tools\restore_stock.ps1` 恢复原厂，然后 `fastboot boot tools-img\twrp-thyme.img`
  → TWRP 里 `adb shell cat /sys/fs/pstore/console-ramoops*` 把崩溃日志读出来。

## 4. 恢复原厂

```powershell
.\tools\restore_stock.ps1        # 刷回 images/vendor_boot.img + images/dtbo.img
```

`boot_a` 全程没动过，所以恢复 vendor_boot + dtbo 后 Android 就能正常启动。

---

## 5. 2026-12-13 02:45 真机实测新增结论（重要，推翻了之前的假设）

### 5.1 `fastboot boot` 用的是**当前活动槽**的 vendor_boot

设备一直在 **B 槽**（`current-slot: b`，B 槽从未成功启动过），而我们所有 dtb 都刷进了
**A 槽**。所以 00:46 之前"改了十几次 dtb 毫无反应"的真正原因是：ABL 读的是 B 槽的
原厂 vendor_boot。**以后每次实验前必须 `fastboot getvar current-slot` 确认为 a。**

### 5.2 `slot-unbootable` 会伪装成 ABL 拒绝镜像

一旦 A 槽被标记 `slot-unbootable:a: yes`，ABL 对**任何**启动（连原厂 `images/boot.img`）
都返回：

```
Booting  FAILED (remote: 'Failed to load/authenticate boot image: Load Error')
```

这不是镜像坏了，是槽位状态。复位：`fastboot --set-active=a`
（会把 retry-count 置 7、unbootable 置 no）。已验证复位后 Android 立刻能正常启动。

### 5.3 主线内核 + 原厂下游 dtb = 硬死锁

02:39 的对照实验：`boot-diag3.img`（Image-vhe + initramfs-v4）+ 原厂 vendor_boot/dtbo
→ 屏幕黑、USB 全部消失、`panic=10` 不触发、不自动回 fastboot，必须长按电源 12~15s。
**这是 expected 行为，不是新故障。** 结论没变：必须让内核拿到主线自己的 DT。

### 5.4 ABL 要求 boot 镜像按分区大小补齐

`boot` 分区 0xC000000（192MB）。补齐到 201,326,592 字节的镜像 `Sending/Booting` 都 OK；
未补齐（49MB）的镜像会走到 `Load Error` 分支。`pack_ref.py` 已自动补齐。

### 5.5 已下载的救砖/救日志道具

`tools-img/twrp-thyme.img`（201,326,592 字节，thyme 专用 TWRP 3.7.1 A15）。
用途：Android 是 user build 且无 root，`/sys/fs/pstore` 权限拒绝，只有 TWRP 能读。

---

## 6. 当前唯一的卡点：一次 Linux 编译

本机没有 WSL / Docker / 交叉编译器（`wsl --status` = 未安装，需要重启才能装）。
7.2 那棵树的内核二进制必须编译一次，因此准备了：

| 位置 | 作用 |
|---|---|
| `kit/run.sh` | 在任意 Ubuntu 上一次跑完：装依赖 → clone → 改 config → 编 Image+dtb → 收集到 `out/` |
| `build/ref-built/` | 把 `kit` 的 `out/` 内容拷到这里 |
| `tools/pack_ref.py` | 一键生成 `boot-ref.img`、`vendor_boot-ref.img`、以及 logdump 两个变体 |

`kit/run.sh` 的 config 已把 bring-up 必需项从 `=m` 改成 `=y`：
`DRM_MSM` / `DRM_PANEL_XIAOMI_THYME_42020B` / `FB_SIMPLE` / `FRAMEBUFFER_CONSOLE` /
`PSTORE_RAM` / `PSTORE_CONSOLE` / `USB_DWC3` / `USB_CONFIGFS` / `SERIAL_QCOM_GENI_CONSOLE`。

---

## 7. 2026-12-13 03:15 —— 编译已完成，flash 路径改道

### 7.1 内核编出来了（关键进展）

WSL 里装了 Ubuntu 24.04 + `gcc-aarch64-linux-gnu` 13.3，跑通整树编译：

| 文件 | 内容 |
|---|---|
| `build/ref-built/Image` | **Linux 7.2.0-rc5**，aarch64，52,058,624 字节 |
| `build/ref-built/sm8250-xiaomi-thyme.dtb` | 142,962 字节，`msm-id <0x164 0x20001>` / `board-id <0x2d 0>` |
| `build/ref-built/sm8250-xiaomi-thyme-logdump.dtb` | 143,078 字节（救援变体） |
| `build/ref-built/kernel.config` | 编译用配置 |

配置状态：`DRM=y`、`DRM_SIMPLEDRM=y`（7.2 已删 `FB_SIMPLE`，simpledrm 就是替代品）、
`FRAMEBUFFER_CONSOLE=y`、`DRM_PANEL_XIAOMI_THYME_42020B=y`、`PSTORE_RAM=y`、
`PSTORE_CONSOLE=y`、`USB_DWC3/CONFIGFS/G_SERIAL=y`、`SERIAL_QCOM_GENI(_CONSOLE)=y`。
**`DRM_MSM` 仍是 `=m`** —— 第一阶段够用（simpledrm 接管 splash 出日志），第二阶段再接面板时要改 `=y`。

### 7.2 `fastboot boot` 这条路已经死了 —— 改用 flash

实测所有组合都返回 `Booting FAILED (remote: 'Failed to load/authenticate boot image: Load Error')`：

| vendor_boot | dtbo | kernel | 结果 |
|---|---|---|---|
| 原厂 | 原厂 | 6.19 | **Load Error**（连这个基线都失败） |
| 原厂 | 空表 | 6.19 | Load Error |
| 7.2 主线 | 空表 | 7.2 | Load Error |
| 7.2 主线 | no-op overlay | 7.2 | Load Error |

结论：不是镜像内容问题，是 **ABL 在多次启动失败后关闭了内存启动通道**（`slot-unbootable`
已是 no、retry 6、verity 状态都正常，但 `fastboot boot` 依然被拒）。
所以最终方案改成**真机移植的标准做法：把内核 flash 进 `boot_a`，正常启动**。

### 7.3 dtbo 不能是空表

`dtbo-empty.img`（0 个 entry）会让 ABL 直接报 Load Error。已改为 `dtbo-noop.img`：
一个带 `qcom,board-id = <0x2d 0>` + 空 `fragment@0` 的合法 overlay（206 字节 dtbo，
包成标准 dt_table，id/rev/custom 全 0，与原厂表一致），生成脚本 `/mnt/d/wsl/mkdtbo.sh`。

### 7.4 vbmeta / verity 的坑（Android 起不来时看这里）

- `fastboot --disable-verity --disable-verification flash vbmeta_a` 之后，若再刷回
  **开启校验**的原厂 vbmeta，Android 会**直接进 recovery**（verity 状态与 data 不一致）。
- 正确姿势：解锁机保持 `verity off`（`--disable-verity` 刷 vbmeta），Android 才能正常起。
- 回滚脚本 `tools/rollback_stock.ps1` 会连 vbmeta 一起还原。

### 7.5 下一步（手机在 fastboot 后一条命令）

```powershell
.\tools\flash_mainline.ps1
```

它会：`flash boot_a`(7.2 内核) → `flash vendor_boot_a`(主线 dtb) → `flash dtbo_a`(no-op)
→ `set-active a` → `reboot`。**然后盯着屏幕**：simpledrm + fbcon 会印出内核日志，
这就是第一次真正能看见 7.2 死在哪儿（或直接跑起来）。

回滚：`.\tools\rollback_stock.ps1`。

---

## 8. 2026-12-13 03:22 —— `Load Error` 的真正原因（决定性）

### 8.1 A 槽的 fastboot boot 通道已死，B 槽是好的

同一时刻、同一个镜像 `build/boot-vhe.img`：

| 当前槽 | 结果 |
|---|---|
| **A 槽** | `Booting FAILED (remote: 'Failed to load/authenticate boot image: Load Error')` |
| **B 槽** | **`Booting OKAY`** |

所以 `Load Error` 不是镜像问题、不是 dtb 问题、不是 vbmeta 问题，而是
**A 槽被反复失败的启动试验搞进了某种 ABL 层面的拒绝状态**。
`--set-active=a` 能清 `slot-unbootable`，但清不掉这个拒绝。

**结论：所有主线启动实验一律在 B 槽做。**

```powershell
fastboot --set-active=b
fastboot flash dtbo_b build/dtbo-noop.img
fastboot flash vendor_boot_b build/vendor_boot-ref.img
fastboot boot build/boot-ref.img
```

A 槽保持原厂、可随时切回当 Android 用（实测已恢复：`adb device` 在线）。

### 8.2 B 槽原厂状态

B 槽从未成功启动过（`slot-successful:b: no`），它的 vendor_boot_b / dtbo_b 是原厂内容，
之前没人动过。刷 B 槽不会影响 A 槽里的 Android。

### 8.3 vendor_boot 镜像必须补齐到 96MB

`vendor_boot` 分区 = `0x6000000` = 100,663,296 字节，原厂文件正好是这个大小。
我们打的只有 151,552 字节 —— 虽然 dtb_size 头字段是对的，但分区尾部残留旧数据有被
误读的风险。`tools/pack_ref.py` 下一步需要补齐（待改）。

### 8.4 设备状态速查

- USB 出现 `18D1:D00D` = fastboot
- USB 出现 `18D1:4EE7` / `adb device` = Android
- USB 出现 `1D6B:0104` = **主线 gadget 成功**（ACE 通了，这是目标）
- USB 全无、无 EDL = 内核 hard hang，长按电源 12~15s + vol-down 进 fastboot
