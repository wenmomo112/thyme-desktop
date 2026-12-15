# thyme 状态总览（2026-12-16 对齐）

> 口径：以 `02-工作日志/thyme-工作日志-2026-12-14.md`（覆盖到 12-16）为准，仓库里 12-14 上午写的旧结论已在本轮文档中更正。
> 本文件只记录“截至 2026-12-16 已确认的事实”与“仓库侧刚补上但还没上真机的改动”，不夸大。

## 1. 已可用（真机实测过）

| 能力 | 状态 | 备注 |
|---|---|---|
| 启动 | 可用 | `boot_a` = `boot-wifi.img`（MD5 `F85B046C5309C1D36CDA1A4E9CB9754E`）；根 `/dev/sda35`（222G ext4）；启动菜单**选第 2 项** Ubuntu（sda35） |
| 显示 / 背光 / 触控 | 可用 | 1080×2340@90Hz，背光 `ae94000.dsi.0`（max 2047），libinput 1:1（udev 必须常驻） |
| 桌面 | 可用 | Xorg modesetting + XFCE 4.18（xfwm4/panel/thunar/xfce4-settings）+ fcitx5 拼音 + xvkbd |
| 浏览器 / 文件 / 进程 | 可用 | epiphany-browser；thunar；xfce4-taskmanager |
| 投屏 | 可用 | x11vnc `:5901`（仅回环）+ websockify `:6080` + noVNC，1080×2340 约 8~12 fps |
| 电源键 / 长按菜单 | 可用 | 短按切屏、长按弹自建菜单（zenity）；`pm8941_pwrkey` 重复 release 已用状态机处理 |
| 自动熄屏 / 省电 | 可用 | 背光+DPMS，不动内存；投屏判断改为 `cast_busy()`；CPU 核数按忙闲自动调整 |
| WiFi / SSH / 串口 | 可用 | 静态 IP、sshd、USB CDC-ACM root shell（免密，见缺口） |
| 时间同步 | 可用 | 无 RTC，开机 chronyd 校时 |
| 振动 | 可用 | 12-14 05:00 已固化 `/root/vib [Hz] [ms] [幅]`（AW8697 RTP），真机确认能振 |
| 视频硬解 | 可用 | qcom-iris（`/dev/video0,1`） |

## 2. 有缺口 / 未通（按影响排序）

| # | 缺口 | 现在到哪了 | 性质 |
|---|---|---|---|
| 1 | **音频** | 只有 Loopback 声卡；12-13 探测：CS35L41 功放 ×2、wcd938x codec 已 probe，但 rxmacro/txmacro 的 soundwire 卡在 deferred probe（DT 缺 rx/tx-swr pinctrl 等），之后没有“已出声”的验证 | 内核 DT + ASoC machine driver + UCM，最大工作量 |
| 2 | **相机** | 三颗 sensor（s5khmx / ov13b10 / s5k3t2）驱动都已 bind、media 拓扑完整；但 `VIDIOC_STREAMON` 返回 Broken pipe，camcc 相机时钟全为 0 且 `no_connection_id` | camss DT（camcc 时钟/power-domain）→ 重编 boot；用户态（libcamera 源码在，无运行程序） |
| 3 | **蜂窝 / SIM** | 内核配置齐、固件已搬 `/lib/firmware`；PIL 固件 `-22` 卡在 SCM/TZ 校验；esoc/Sahara 路线未试；ModemManager/libqmi 未装 | 内核 + 固件信任链，通话/短信/移动数据都还没有 |
| 4 | **传感器** | `/sys/bus/iio/devices` 只有 PMIC ADC | 设备树补 sensor 总线与节点 → 自动旋转/抬手亮屏/环境光 |
| 5 | **锁屏与安全** | 无锁屏、无加密；USB 插上即免密 root shell | 用户态（slock/light-locker 或自建锁屏）；init gadget 包装成登录或关闭 |
| 6 | **手机形态 UI** | 仍是 XFCE 桌面：无手势、通知中心、最近任务、应用抽屉 | 需要 Wayland 合成器（Phosh 类）或 X 上自建手势层 |
| 7 | **电量显示** | 电池 sysfs 能读，但终版截图（12-14 17:16）欢迎页显示 `电量 : %` 空值、面板只有图标+时钟、没有电量百分比/CPU 内存条 | 已修 `desktop-welcome` / `thyme-sysinfo` / `thyme-hw` 取电池的写法；新增 `thyme-battery`；面板插件依赖 UPower/system bus，这套根没有 systemd，**仍需真机确认** |
| 8 | **容器服务** | 12-14 重做根分区后 AstrBot / SnowLuma 不存在，docker/podman 未装；但旧 README 与 `thyme-svc` 还在每 20s 拉 dockerd | 仓库侧已改 `thyme-svc` 为“检测到 docker 才管”（本轮改）；要恢复 QQ 栈需重新安装 |
| 9 | **systemd / OTA / 自动进系统** | 服务靠 shell 守护 + 20s 轮询；每次重启要长按电源 12~15s + 音量键手动选第 2 项 | 未做 |
| 10 | **输入法覆盖** | fcitx5 对 GTK/Qt 有效；无 XIM，xterm 类纯 X 程序打不了中文；软键盘是 xvkbd | 装 fcitx5-frontend-xim 或转 Wayland |
| 11 | **USB 存储** | `g_mass_storage` probe -22；只有 CDC-ACM 串口 | 未做 |
| 12 | **完整备份 / 可复现构建** | 导出包只有 37MB `cust-root` 配置快照（`usr/local/bin` 只含 wifi）；无完整 rootfs 镜像、无内核源码树与打包脚本 | 本轮已把设备上在用的脚本补进仓库；全量 rootfs 与内核树仍需在真机/构建机补齐 |

## 3. 本轮（2026-12-16）仓库侧补齐的内容

- 补回设备上在跑、但仓库缺失的脚本：`thyme-settings`（GTK3 设置中心）、`thyme-orient`、`ime-toggle`、`scripts/lab/touchbridge.c`。
- 补齐面板引用的 5 个 `.desktop`：`thyme-term` / `thyme-kbd` / `thyme-settings` / `thyme-ime` / `thyme-web`。
- 修电量取值：`desktop-welcome`、`thyme-sysinfo`、`thyme-hw` 改为找第一个带 `capacity` 的节点；新增 `thyme-battery`（弹窗/`-t` 打印）。
- `thyme-svc`：Docker 变成可选探测，不再对不存在的 dockerd 干等 60 秒。
- `desktop`：去掉早已废弃的 touchbridge 启动块，停止逻辑与 XFCE 对齐，`pkill -f` 用 `[d]` 写法防自杀。
- `thyme-hw`：振动按 `/root/vib` 报可用、相机按 sensor 驱动绑定报“部分（起流失败）”、新增音频与移动网络探测。
- 文档：新增本文件、`docs/KERNEL-NEXT.md`；重写 `docs/GAPS.md`、`docs/hardware.md`；更正 `README.md`、`docs/ARCHITECTURE.md` 中过时的结论。

## 4. 包内已知不一致（需真机核对）

- `xfconf/xfce4-panel.xml` 是 9 个启动器 + systemload + clock + power-manager-plugin（84px），而 12-14 17:16 的终版截图 `desk-now.png` 只有 8 个汉字图标 + 时钟。说明设备上的面板配置与仓库 XML 不同步；**覆盖 xfconf 前先在真机确认**（先杀 xfconfd 再写）。
- 终版截图里欢迎页电量为空、无电量图标，已按第 7 项修复脚本，但未上真机验证。
- 导出包 README 的“9 个启动器 / 电量 CPU 内存条”属期望值，不是当前真机截图的状态。
