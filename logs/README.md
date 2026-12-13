# logs —— 真机过程日志（原始证据）

这个目录不是事后编的总结，而是这台小米 10S 从「只能进 fastboot」到「桌面能点、能打字、能息屏」整个过程中留下的原始记录。

## 目录说明

| 路径 | 内容 | 来源 |
|---|---|---|
| `dsh/` | 三份会话实录：内核与早期启动、启动链与刷写、桌面/触控/输入法/服务。逐条保留设备侧命令与真实输出 | dsh（DeepSeek Harness）会话存储 `~/.dsh/sessions/*/session.v4.jsonl.zstd` 导出 |
| `serial/` | USB CDC-ACM 串口（COM4）抓到的内核与 initramfs 输出、fastboot 探测、设备在线监测 | `ser.ps1` / `serial.ps1` 抓取 |
| `boot-tests/` | initv6 / initv8 / initv9 三代 initramfs 的实测日志与现场状态快照 | 每次刷入后由串口回读 |
| `reports/` | 两份阶段性测试报告（含失败原因与下一轮假设） | 现场整理 |
| `inventory/` | 设备清单：分区表、ABL 变量、内核运行配置、包与库清单 | `adb`/`fastboot` 现场采集 |

## 关于 `dsh/` 的处理方式

会话原文有 2 MB 以上，且包含与项目无关的机器内容。为了让这些日志可以公开，导出时做了三件事：

1. **只保留相关命令**：命中 `thyme`、`10S`、`sm8250`、`fastboot`、`serial`、`/dev/input`、`xorg`、`libinput`、`fcitx`、`dpms`、`192.168.1.91` 等关键词的调用才留下，其余（例如与本项目无关的个人目录列表）全部剔除。
2. **脱敏**：root 密码、WiFi 密码、SSH 私钥、账号信息统一替换为 `***`；`C:\Users\Administrator` 替换为 `C:\Users\<user>`。
3. **截断**：单条输出保留前 1100 字符，长日志请对照 `serial/`、`boot-tests/` 里的原始文件。

每个文件头部都写了原始会话 ID、工作目录、时间跨度、原始记录条数与保留条数，可回溯。

## 读日志的推荐顺序

1. `dsh/01-kernel-and-early-boot.md` —— 内核第一次在真机上跑起来，`tryN no udc yet` 是怎么一点点清掉的；
2. `dsh/02-boot-chain-and-flashing.md` —— boot_a/boot_b、dtbo、vbmeta 的备份与焊接，以及为什么必须走 `thyme-menu.img`；
3. `dsh/03-desktop-touch-ime-services.md` —— 桌面、libinput 绝对定位、fcitx5、服务常驻、DPMS 息屏的完整调试链；
4. `serial/`、`boot-tests/` —— 上面三步的原始证据；
5. `reports/`、`inventory/` —— 阶段性结论与硬件事实表。

> 提醒：这些日志来自一台真实在用的机器，含设备序列号、IP、分区偏移等现场信息。它们对复现有用，但不适合直接当作模板套到别人的机器上。
