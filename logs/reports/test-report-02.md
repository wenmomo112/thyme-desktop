# 测试线轮次报告 02 — v8（configfs ACM）/ v9（g_serial 兜底）

时间：2026-12-13 02:59–03:27 CST（UTC+8）
设备：Xiaomi Mi 10S thyme / SM8250，序列号 `461c1f3f`，product `thyme`，slot `a`，unlocked，secure yes。
环境：本地 Windows，fastboot/adb 在 `D:\s\platform-tools\`。

## 1. 结论先行

- **打包缺陷已消除**：v8/v9 的 Image 都是合法 raw arm64 Image（头 `1f 20 03 d5 27 90 6b 14`，magic `ARMd`），不再是上一轮的 PE/COFF。
- **v8**：ABL 接受镜像并交出控制权（`Booting OKAY`），但内核没有起来任何 USB gadget；USB 仅见 fastboot 口 GONE，无 ACM `1D6B:0104`、无 adb。pstore 未能读回（见 §4）。
- **v9**：ABL 在加载/鉴权阶段返回 `Load Error`，内核未运行；与 v8 的 boot 打包一致，唯一明显变量是 vendor_boot 镜像（§5）。
- 收尾已把 `dtbo_a`、`vendor_boot_a` 刷回原厂；`boot_a`、super、modem 全程未写。

## 2. 交付物与离线校验（刷前全部核对通过）

### v8 — configfs ACM
| 项 | 值 |
|---|---|
| Image | `build\Image-initv8`，47,218,696 B |
| sha256 | `7b849ef105282757e5044b07d3ef1fdc32cf692c23f2da906f5e68022d82a396` OK |
| 头 8 字节 | `1f 20 03 d5 27 90 6b 14`，raw stext，非 MZ/PE |
| boot 镜像 | `build\boot-initv8.img` 201,326,592 B，kernel 47,218,696，ramdisk 0 |
| cmdline | `console=ttyMSM0,115200n8 console=ttyGS0,115200 earlycon=qcom_geni,0xa90000 panic=10 loglevel=8` |

### v9 — 内建 g_serial + configfs 兜底，新 peripheral dtb
| 项 | 值 |
|---|---|
| Image | `build\Image-initv9`，47,218,696 B |
| sha256 | `6dafd72910f71a15d960114ec1f054ebbd353c652174a8d1a6f00241ba046d70` OK |
| 头 8 字节 | `1f 20 03 d5 27 90 6b 14`，raw stext，非 MZ/PE；arm64 头 text_off 0 / image_size 0x2f80000 / flags 0xa / magic `ARMd`，与 v8 完全一致 |
| dtb | `build\thyme-initv9.dtb`，122,435 B，sha256 `f595793b21c5f919f430efa5a4d8612794137819c42bf3c9b3a769274de75897` OK，FDT `d00dfeed`；含 `xiaomi,thyme`、`qcom,sm8250`、`peripheral`，无 otg/host |
| boot 镜像 | `build\boot-initv9.img` 201,326,592 B，kernel 47,218,696，ramdisk 0 |
| vendor_boot | `build\vendor_boot-initv9.img` 100,663,296 B，v3，ramdisk 2191，**dtb 段 122,435 B**（以原厂 `images\vendor_boot.img` 为基底重打） |

## 3. 时间线与硬证据

### v8（`build\test-initv8.log` / `usb-initv8.log` / `initv8-result.txt`）
| 时间 | 事件 | 证据 |
|---|---|---|
| 02:59:06 | 预检：`461c1f3f fastboot`，product thyme，slot `a`，`slot-successful:a yes / b no`，unlocked yes，`slot-unbootable:a no` | `build\initv8-preflight.log` |
| 02:59:24 | 体检：kernel 段 @0x1000 头 8 字节 `1F 20 03 D5 27 90 6B 14`，通过 | `test-initv8.log` |
| 02:59:32 | 刷 `dtbo_a` ← `dtbo-empty.img` OKAY | `test-initv8.log` |
| 02:59:34 | 刷 `vendor_boot_a` ← `vendor_boot-diag.img` OKAY（128 KB） | `test-initv8.log` |
| 02:59:38 | `fastboot boot boot-initv8.img`：Sending 196608 KB OKAY [8.733s]，**`Booting OKAY [0.260s]`**，Finished 9.657s；**无 Load Error** | `test-initv8.log` |
| 03:00:20 | `- GONE VID_18D1&PID_D00D\461C1F3F`（启动后约 32s） | `usb-initv8.log` |
| 03:06:13 | 轮询结束：无 `+ NEW 1D6B:0104`，无 adb 4EE7/D00D gadget，无 EDL 05C6:9008；判定 no gadget | `test-initv8.log` |

v8 分类：**ABL 已加载内核，但主线内核未拉起 USB gadget / shell**（对照上一轮 v6/v7 的 Load Error，这是进展：镜像格式问题已解决，剩下是内核早期启动/bring-up）。

### v9（`build\test-initv9.log` / `usb-initv9.log` / `initv9-result.txt`）
| 时间 | 事件 | 证据 |
|---|---|---|
| 03:17:57 | 预检：fastboot，slot `a`，`slot-unbootable:a no`，retry 6，unlocked yes | `build\initv9-preflight.log` |
| 03:18:03 | 刷 `dtbo_a` ← `dtbo-empty.img` OKAY | `test-initv9.log` |
| 03:18:03 | 刷 `vendor_boot_a` ← `vendor_boot-initv9.img`（98304 KB）OKAY | `test-initv9.log` |
| 03:18:06 | `fastboot boot boot-initv9.img`：Sending OKAY [4.607s]，**`Booting FAILED (remote: 'Failed to load/authenticate boot image: Load Error')`** | `test-initv9.log` |
| 03:18:38 | `- GONE VID_18D1&PID_D00D\461C1F3F` | `usb-initv9.log` |
| 03:20:02 | `+ NEW VID_18D1&PID_4EE7\461C1F3F`（GONE 后约 84s），随后该节点消失；无 ACM、无 EDL | `usb-initv9.log` |
| 03:23–03:25 | 设备从 USB 消失（fastboot/adb/PnP 全空），期间 D00D 短暂闪现后又掉；`device-watch-v9.log` | `build\device-watch-v9.log` |
| 03:26:42 | 回 fastboot 后刷回原厂 `dtbo_a`（32768 KB OKAY）、`vendor_boot_a`（98304 KB OKAY） | `build\restore-after-v9.log` |

v9 分类：**ABL 加载/鉴权阶段拒绝，内核未运行**。4EE7 的短暂出现更像 ABL 失败后回落到原厂 Android 的过渡枚举，不是主线 init 的兜底分支。

## 4. pstore 未能读回（本轮受限项）

- 按手册应在「仅 GONE」后 restore 原厂 → `fastboot boot tools-img\twrp-thyme.img` → TWRP 读 `/sys/fs/pstore/console-ramoops*`。
- 第一次 TWRP：`Load Error`，当时 `slot-unbootable:a yes`；`fastboot --set-active=a` 清掉（unbootable no，retry 7）。
- 第二次 TWRP：`Booting OKAY`，adb 出现 `461c1f3f recovery` 约 25s，随后设备自行落到原厂 Android（4EE7，4.19.157-perf，`ro.build.type=user`）。user 构建 shell uid 2000 对 `/sys/fs/pstore` Permission denied；`/proc/last_kmsg`、`/sys/class/ramoops` 均不存在。
- 第三、四次 TWRP：unbootable 已为 no、retry 重置到 7，仍 `Load Error`，TWRP adb 未再起来。按「不盲试」规则停止重试。
- 结论：v8 内核在 ramoops `0xb0000000` 里的日志本轮**没能读回**。

## 5. 待编译线 / 下一轮排查的开放点

1. **v8 与 v9 的 ABL 表现不一致**：两者 boot 镜像打包方式相同、kernel arm64 头逐字段一致；v8 `Booting OKAY`，v9 `Load Error`。明显变量是 vendor_boot：
   - v8 用 `vendor_boot-diag.img`（131 KB 精简 vendor_boot，dtb 119,984 B）；
   - v9 用 `vendor_boot-initv9.img`（96 MB 原厂基底重打，dtb 122,435 B）。
   - 离线解析 v9 vendor_boot：magic `VNDRBOOT`、v3、page 4096、ramdisk 2191、header 2112、dtb 122,435，结构正常。
   - 另不能排除 ABL slot/auth 瞬态：TWRP 在 `--set-active=a` 后曾 OKAY 一次，之后重试又回到 Load Error。
2. 建议下一轮：先复现「v8 同款精简 vendor_boot + v9 新 dtb」的组合，以隔离是 dtb/vendor_boot 打包问题还是 Image 本身问题；并在 `fastboot boot` 前 `--set-active=a` 复位槽位状态。
3. pstore 通道仍需一个能稳定停留的 recovery；当前 TWRP 会在约 25s 内自行回落 Android。

## 6. 当前设备状态

- 分区：`dtbo_a`、`vendor_boot_a` 已回原厂；`boot_a`、super、modem 未写。
- 槽位：current-slot `a`，`slot-unbootable:a no`，`slot-successful:a yes`，product thyme。
- 设备在 fastboot 与掉线之间反复；未执行 `fastboot reboot`（此前被主机策略拦截）。若长时间无 USB，需人工长按电源 12~15s，再 vol- + power 进 fastboot。

## 7. 本轮脚本 / 工具改动（均 ASCII，parse OK）

- `tools\run_test_boot.ps1`：新增 PE/COFF 前置体检；`-VendorBoot` / `-Dtbo` 可选参数；按 `getvar current-slot` 选 `dtbo_<slot>` / `vendor_boot_<slot>`，无法判定槽位则 abort。
- `tools\enter_fastboot.ps1`：修掉 `$fb` 输出变量与 `$FB` 路径变量大小写同名覆盖导致的调用失败；轮询 fastboot 并记录 slot/product。
- `tools\capture_pstore.ps1`：TWRP 引导 + pstore 拉取；匹配 `device` 与 `recovery`；启动前 `--set-active=a` 复位槽位。
- `tools\verify_image.py`：大小 / sha256 / 头部 PE 与 raw stext 判定。
- `tools\make_boot.py`、`tools\make_vendor_boot.py`：按既定 cmdline 打 boot；以原厂 vendor_boot 为基底换 dtb 并回读 dtb 段大小。
- `tools\image_header.py`、`tools\vendor_boot_header.py`：arm64 Image 头与 vendor_boot 头离线核对。
- `tools\device_watch.ps1`：`-OutLog` 指定日志名，5s 一轮分类 FASTBOOT_READY / ADB_ANDROID / EDL / EMPTY。

## 8. 落盘清单（build 目录）

- 结果：`initv8-result.txt`、`initv9-result.txt`、`initv8-preflight.log`、`initv9-preflight.log`、`restore-after-v9.log`、`device-watch-v9.log`
- 实验日志：`test-initv8.log`、`usb-initv8.log`、`test-initv9.log`、`usb-initv9.log`
- 镜像：`Image-initv8`、`boot-initv8.img`、`Image-initv9`、`boot-initv9.img`、`thyme-initv9.dtb`、`vendor_boot-initv9.img`
