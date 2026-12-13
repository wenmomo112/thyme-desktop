# 测试线轮次报告 01 — thyme（SM8250 / Mi 10S，序列号 461c1f3f）

时间：2026-12-13 凌晨（CST, UTC+8）
环境：本地 Windows `client:582478:3172564064565242`，PowerShell，未连云主机、未编译内核。
结论先行：**v6 内核没有被 ABL 加载，失败发生在引导加载阶段；根因是交付的 Image 为 PE/COFF EFI 可执行文件，不是 raw arm64 Image。** 设备分区已恢复原厂，boot_a / super / modem 全程未写。

---

## 1. 时间线（均为设备侧实测，附日志）

| 时间 | 事件 | 证据 |
|---|---|---|
| 01:36 | 预检：fastboot `461c1f3f` 在线；必备镜像清点齐全；pyserial 3.5 装好 | `build\preflight-phase1.log` |
| 01:48:09 | 下载 `Image-initv6`，大小 48,736,768 B，sha256 与给定值一致 | `build\initv6-status.txt` |
| 01:48:41 | 打出 `boot-initv6.img`（201,326,592 B，kernel=48,736,768，ramdisk=0），header `ANDROID!`、cmdline 校验通过 | `build\boot-initv6.img` |
| 01:49:18 | 首次启动尝试前预检：设备不在 fastboot，脚本中止 exit 1，未刷任何分区 | `build\test-initv6.log` |
| 01:51–01:53 | 对 `1D6B:0121`/COM4 取证：挂在外部 Hub，主动敲击 0 字节，60s 观察无掉线/重枚举 | `build\com4-probe.log`、`build\com4-watch.log`、`build\com4-findings.txt` |
| 01:55 | 手机自行回到原厂 Android，adb 在线：内核 `4.19.157-perf`，UDC `a600000.dwc3`，dmesg/cmdline 对 shell 拒绝 | `build\adb-stock-probe.log` |
| 01:58:23 | 重新进入 fastboot：`461c1f3f fastboot`，`product: thyme`，slot `a`，仅这一个序列号 | `build\test-initv6.log` |
| 01:58:25 | 刷 `dtbo_a` ← `dtbo-empty.img` OKAY；刷 `vendor_boot_a` ← `vendor_boot-diag.img` OKAY | `build\test-initv6.log` |
| 01:58:30 | `fastboot boot build\boot-initv6.img`：`Sending 'boot.img' (196608 KB) OKAY [4.639s]`，随后 **`Booting FAILED (remote: 'Failed to load/authenticate boot image: Load Error')`** | `build\test-initv6.log` |
| 02:00:19.347 | USB 差分：`18D1:D00D\461C1F3F` `- GONE` | `build\usb-initv6.log` |
| 02:00:31.800 | `18D1:4EE7\461C1F3F` `+ NEW`（GONE 后 12s） | `build\usb-initv6.log` |
| 02:00:49.595 | `18D1:4EE7` `- GONE`（在线 18s） | `build\usb-initv6.log` |
| 之后 | 未出现 `1D6B:0104` ACM，未出现持续的 `18D1:D00D` adb；未生成 serial/adb 日志 | `build\usb-initv6.log` |
| 恢复阶段 | `dtbo_a` ← 原厂 `images\dtbo.img`（32,768 KB OKAY）；`vendor_boot_a` ← 原厂 `images\vendor_boot.img`（98,304 KB OKAY） | 本轮实测输出 |

> 注：fastboot 刷写时的 `Fetching super ... FAILED (remote: 'unknown command')` 为已知良性消息，按既有约定忽略。

## 2. 硬证据：PE/COFF 文件头（判定依据）

### 2.1 `build\Image-initv6`（被 ABL 拒绝的镜像）
- 内核段起始（boot 镜像偏移 0x1000）前 8 字节：`4D 5A 40 FA 27 70 6F 14`
- `0x3C` 处 e_lfanew = `0x40`；`0x40` 处签名 `50 45 00 00`（`PE\0\0`）
- COFF machine = `0xAA64`（ARM64）；段表：`.text` vsz=rawsz=`0x1CC0000` rawptr=`0x10000`，`.data` vsz=`0x1430000` rawsz=`0x11AAA00` rawptr=`0x1CD0000`
- 结论：**PE/COFF EFI 可执行文件**（vmlinux.efi / Image.efi 一类），不是 raw `arch/arm64/boot/Image`。

### 2.2 上一轮 ABL 能接受的 `build\Image-vhe`（对照）
- 前 8 字节：`1F 20 03 D5 27 D8 78 14` —— raw arm64 头部：NOP + 跳 stext 的分支指令。

### 2.3 机制
Xiaomi ABL 按 raw Image 加载到 text_offset 并跳到 stext；无法把 PE/COFF EFI 镜像当 raw Image 启动，因此在 `Booting` 阶段报 `Load Error`。**内核根本没有进入**，这不是 hard hang / panic，ramoops 里也没有本轮 mainline 日志可抓，故未走 TWRP pstore 流程。

### 2.4 v7 备用镜像同样有该缺陷（未刷）
- `build\Image-initv7` 前 8 字节同样是 `4D 5A 40 FA 27 70 6F 14`，`PE\0\0` 在 0x40；照常会被 ABL 拒。
- v7 的改动（内建 g_serial、`dr_mode=peripheral`）解决不了打包格式问题。

## 3. v7 离线产物（已核对，待 raw Image 后再用）

| 文件 | 大小 | sha256 | 校验 |
|---|---|---|---|
| `build\Image-initv7` | 48,736,768 B | `47ae728463188db16d7f678c9d68ced5b188788e391cdbbf3ea6a859ec1dc7c4` | 一致；**但为 PE/COFF，不可启动** |
| `build\thyme-initv7.dtb` | 122,091 B | `0b2c05dad13a1a6562f881cd4a67b9e47d97e3dbe8077a3b54e27d97923ffb91` | 一致；FDT magic `d00dfeed`，compatible `xiaomi,thyme` / `qcom,sm8250`，`dr_mode=peripheral`，无 `host` |
| `build\vendor_boot-initv7.img` | 131,072 B | — | 原厂 vendor_boot 基底 + 新 dtb，dtb 段 = 122,091 B，vendor ramdisk 保留 2191 B |

## 4. 当前设备状态

- fastboot：无设备；adb：无设备；USB 上无 `18D1` / `05C6` / `2717` / `461C1F3F` 节点。
- 分区：`boot_a` 未改动；`dtbo_a`、`vendor_boot_a` 已刷回原厂镜像；super / modem 未碰。
- `fastboot reboot` 被主机安全策略拦截未执行；设备随后自行退出 fastboot 掉线。
- 另有一颗无关外设 `1D6B:0121`（COM4）挂在外部 Hub，非手机，静音，已在 `com4-findings.txt` 记录，不计作控制台证据。

## 5. 本轮脚本改动（离线完成，未触碰设备）

1. `tools\run_test_boot.ps1` 新增**内核镜像体检**，位于任何 flash / `fastboot boot` 之前：
   - 读 boot 镜像 kernel 段（偏移 0x1000）前 64 字节，日志记录前 8 字节十六进制。
   - 前两字节 `4D 5A`（MZ）或偏移 0x40 出现 `PE\0\0` → 判定 PE/COFF EFI，直接 abort exit 1，拒绝刷/启动。
   - 非 raw stext pattern `1F 20 03 D5` 时给 WARN（不阻断）。
   - 已用 `boot-initv6.img` dry-run 验证：正确读出 `4D 5A 40 FA 27 70 6F 14` 并 abort，未触发任何刷写。
2. `tools\restore_stock.ps1` 已 ASCII 化重写：校验 `461c1f3f` 在线 → 刷 `dtbo_a` 原厂 → 刷 `vendor_boot_a` 原厂 → reboot；不碰 boot_a。原脚本在 PS 5.1 下因 UTF-8 CJK 被当 ANSI 解析、字符串里的 `<>` 被当成保留运算符而解析失败。
3. 排查结果：`run_diag_boot.ps1`、`flash_when_ready.ps1`、`run_test_boot.ps1` 均为 0 非 ASCII 字节且解析通过；仅 `restore_stock.ps1` 原先有 111 个非 ASCII 字节，已修。

## 6. 下一步等待项

- 编译线关闭 `CONFIG_EFI_ZBOOT`，交付 **raw `arch/arm64/boot/Image`**（预期 `Image-initv8` configfs 版 / `Image-initv9` g_serial 版 + 新 dtb），附 URL、字节数、sha256。
- 设备重新出现在 fastboot（`461c1f3f`）后执行：
  ```
  tools\run_test_boot.ps1 -BootImg build\boot-initv8.img -Tag initv8
  ```
- 判据（只看硬证据）：`+ NEW ... 1D6B:0104` 且串口出现 `THYME_INIT_REACHED` 或 `/ #` 提示符；或出现 `18D1:D00D` adb；仅 `- GONE` 无 `+ NEW` = 未起来。启动后约 90~110s 内 GONE 后重新出现 fastboot/adb 节点，记为 init 兜底 `reboot -f` 分支，单独标注。
- 若设备一直不出现，再确认是否需要人工 vol- + power 进 fastboot；不自行反复重试。

## 7. 落盘清单（build 目录）

- 证据：`test-initv6.log`、`usb-initv6.log`、`initv6-result.txt`、`initv6-status.txt`、`preflight-phase1.log`、`com4-probe.log`、`com4-watch.log`、`com4-findings.txt`、`adb-stock-probe.log`
- 镜像：`Image-initv6`、`boot-initv6.img`、`Image-initv7`、`thyme-initv7.dtb`、`vendor_boot-initv7.img`

## 8. 02:28–02:33 设备回归观测（`build\device-watch.log`）

- 起观时设备在 fastboot：`461c1f3f fastboot`，节点 `USB\VID_18D1&PID_D00D\461C1F3F`，仅这一个序列号；`product: thyme`。
- 02:30:58 fastboot 节点 `D00D` GONE（PnP 短暂空窗）；02:32:35 枚举到 Android adb 复合口 `USB\VID_18D1&PID_4EE7\461C1F3F`；02:33:28 `adb devices`：USB `461c1f3f device` + WiFi `192.168.1.9:5555 device`。**设备自行退出 fastboot 回到原厂 Android。**
- 只读复核（`build\adb-stock-probe2.log`）：`ro.boot.slot_suffix=_a`，型号 `M2102J2SC`，内核 `4.19.157-perf-g92c089fc2d37`，UDC `a600000.dwc3`，Android 13。运行槽位为 **a**。
- 备注：观测中段 fastboot 曾报 `current-slot: b`（`slot-successful:a:yes / b:no`，两侧均 `unbootable:no`），但实际启动到 Android 的是 `_a`；下一轮实验前以 `adb reboot bootloader` 进 fastboot，并在刷写前再次核对活动槽位，确保 diag 镜像落到活动槽。
- 未执行任何刷写；未主动 reboot（fastboot reboot 此前被主机策略拦截）。等待编译线 raw Image（v8/v9 + dtb）URL 与校验值。
