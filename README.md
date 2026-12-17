# Thyme Desktop —— 把一台小米 10S 变成能触摸的 Linux 桌面

> 用主线内核（Linux 7.2）+ Ubuntu rootfs，在一台官方系统已「救砖」多次的小米 10S 上，从零跑起一个可日常操作、可触摸、可中文输入的图形桌面，并把它变成一台常驻的 Docker 服务器。

设备：**Xiaomi Mi 10S（codename `thyme` / M2102J2SC / SM8250-AC，骁龙 870）**
系统：**Linux 7.2.0-rc5-sm8250-modem + Ubuntu 26.04 rootfs（ext4，写在 userdata 分区）**
桌面：**Xorg(modesetting) + XFCE 4.18（xfwm4 / xfce4-panel / thunar / xfce4-settings）+ fcitx5 拼音 + xvkbd + noVNC 投屏**

> **这一页不是从零开始的。** 内核移植、`thyme-menu.img`（v1 boot header + 追加 DTB）和 initramfs 里的 init，全部来自
> [yuweiyuan8/linux-xiaomi-thyme-mainline](https://github.com/yuweiyuan8/linux-xiaomi-thyme-mainline)；
> 本仓库只做它上面的那一层：把 rootfs 换成 Ubuntu、把桌面做出来、把触摸/输入法/投屏/监控补齐。
> 完整致谢见 [第 12 节](#12-致谢与第三方组件)。

![桌面](screenshots/f_a.jpg)
![带虚拟键盘](screenshots/f_b.jpg)
![拼音候选窗](screenshots/im-demo3-crop.jpg)

---

## 1. 这件事的难点在哪

小米 10S 的官方系统是 Android 12 + AVB 校验 + ABL（bootloader）严格签名。往这台机器上装「非 Android」系统，会依次撞上四道墙：

| 关卡 | 现象 | 结论 |
|---|---|---|
| boot header 版本 | 自制内核刷进 `boot_a` 后 3~5 秒弹回 fastboot | v3 header 被 ABL 拒绝；必须用 **v1 header** |
| page size / ramdisk | 同上 | `page=2048`、`ramdisk_size=0`、`kernel=Image.gz + 追加 DTB`、`kernel_addr=tags_addr=0x10000000`、`header_size` 写在 offset 1644 |
| 未签名镜像 | `fastboot boot` 直接 AVB 失败，A 槽通道被拒 | 只能 `flash boot_a`，B 槽通道可 `boot` |
| 根文件系统 | Android 分区表没有给 Linux 留位置 | 把 ext4 rootfs 写进 **`userdata`（/dev/sda35）**，由作者 init 的 `switch_root` 接管 |

最后跑通的链路是：

```
ABL → boot_a(thyme-menu.img, v1 header)
    → THYME_MAINLINE kernel
    → dropping_to_initramfs_shell（作者 init）
    → 扫描块设备 ext4 + 读 /etc/os-release
    → switch_root root=/dev/sda35 init=/sbin/init
    → 我们的 /usr/sbin/init（configfs 建 CDC-ACM gadget，shell 落到 /dev/ttyGS0）
    → setsid sh /etc/thyme-boot.sh（开机钩子，10 段）
```

`/usr/sbin/init` 里的 CDC-ACM gadget 是这套方案的生命线：手机插 USB 就是 `USB\VID_1D6B&PID_0104\THYMEDBG01` → Windows 上出现 **COM5**，`root@thyme:/#` 直接可用，不需要 adb。

## 2. 桌面长什么样

第一阶段是 `openbox + tint2 + 自写脚本`，能跑但「不完整」；第二阶段换成 **XFCE 4.18**（apt 里的 arm64 官方包），
自写的那套只保留真正缺的部分（WiFi 因为没有 NetworkManager 才自己写）。

- **窗口管理**：`xfwm4`，主题 `Default-xhdpi`，标题 16px，按钮布局 `|C`（手机上只留关闭键，双击标题最大化）
- **面板**：`xfce4-panel` 底部 84px，8 个启动器 —— 终 / 键 / 文 / 设置 / 中英 / 投屏 / 网 / 全部设置，加右侧时钟。`xfconf/xfce4-panel.xml` 与 8 个 launcher `.desktop`、图标均按 2026-12-16 真机实测版同步（无电量/资源条；电量能力见 `docs/STATUS.md`）
- **设置**：面板「设置」= 自写中心（WiFi 扫描连接、亮度、旋转、字号、输入法、息屏超时）；「全部设置」= `xfce4-settings-manager`（显示/键盘/外观/触摸/电源全套）
- **文件**：`thunar`（单击打开、图标视图、缩略图），桌面项 `thyme-file.desktop`
- **壁纸**：`feh --bg-fill` 铺 1080×2340 竖图
- **终端**：`xfce4-terminal` 启动即欢迎面板（内核/内存/无线/电量/温度/常用命令）
- **进程**：面板「进程」= `xfce4-taskmanager`（`thyme-taskman` 包装成 1020×1560 手指尺寸），进程树、搜索、结束进程
- **资源**：面板两条竖条是 `xfce4-systemload-plugin`（CPU/内存，2 秒刷新）；终端 `thyme-sysinfo` 一屏输出 CPU%/内存/温度/电池/磁盘/RSS 前 10
- **虚拟键盘（手机输入法模式）**：改用 GitHub 项目 [onboard-osk/onboard](https://github.com/onboard-osk/onboard) 的 **Phone 布局**（4 行大键、12!@ 数字符号、回车/退格/空格/emoji），由 `thyme-kbd` 管理——贴底 1080×430、满宽；弹出时把焦点窗口缩到键盘上方（终端 1031×1676）、收起还原（含最大化状态），watcher 跟随焦点并置顶；中文走 fcitx5 拼音，候选条显示在键盘上方。Onboard 1.4.1 默认 `touch-input=multi`+`XInput` 在本机 fts 触摸屏上会段错误，`thyme-kbd` 启动前强制 `gsettings set org.onboard.keyboard touch-input none`、`input-event-source GTK`、`key-synth XTest`。面板「键」调用 `kbd-toggle` → `thyme-kbd toggle`（`xvkbd` 仍保留为旧方案）
- **输入法**：`fcitx5 + pinyin`，面板「中英」= `fcitx5-remote -t`，一步切中/英
- **字号档位**：`thyme-scale 0|1|2|3` 一次改 xsettings 字体 + 面板高度 + 时钟字号 + 键盘字号 + 终端字体

关键设计：整个桌面跑在一条 `dbus-run-session -- desktop-session` 里（`xfwm4 → xfsettingsd → fcitx5 → xfce4-panel → screen-guard → 投屏`），
这样 fcitx5、面板、终端共享同一条 session bus，输入法切换才能被 GTK 应用感知。
xfconf 的四个通道母本在 `xfconf/`，换机或重装可整目录覆盖回去（注意先杀 `xfconfd` 再写盘，否则会被缓存写回）。

## 2.5 投屏：浏览器里看真机

协议选的是 Linux 上最成熟的一套：**RFB(VNC) + WebSocket 桥接 + noVNC 前端**
（来源那套远程桌面 `xvfb + x11vnc + fluxbox + noVNC` 也是这个协议栈，区别是我们抓真实 `:0` 屏而不是虚拟屏）。

```sh
x11vnc -display :0 -rfbport 5901 -localhost -rfbauth ~/.thyme-cast.pass \
       -forever -shared -repeat -wait 20 -defer 20 -speeds lan
websockify --web /usr/share/novnc 6080 127.0.0.1:5901
```

- 面板点「投屏」（或 `thyme-cast start`），会打印 `http://<手机IP>:6080/vnc.html` 和 6 位口令
- 电脑浏览器直接打开，无需装客户端；点击等于手指点击，键盘走 fcitx5 拼音
- 投屏期间 `screen-guard` 看到 `/run/thyme-cast-active` 就不息屏（内存/CPU/容器照常）
- Miracast 不适用（这版内核没有 WFD 驱动）；RDP 会和 `:0` 抢会话；scrcpy 是 adb 通道用不上 —— 细节见 `docs/xfce-and-cast.md`

## 2.6 中文化、进程与资源查看、硬件现状

三件事都不靠"手感"，各有实测与文档：

**中文界面**（`docs/zh-cn.md`）——不是改个 `LANG` 就完事。rootfs 做镜像时在 `/etc/dpkg/dpkg.cfg.d/excludes` 里删掉了 `*.mo`，
导致 `zh_CN` 目录是空的：locale 生成了也全是英文。去掉那条 `path-exclude` 后强制重装 XFCE 组件，`.mo` 从 45 个恢复到 666 个，
会话里再显式 `LANG=zh_CN.UTF-8 / LANGUAGE=zh_CN:zh`（`LC_ALL` 必须 unset，它会压掉全部 `LC_*`），设置中心、任务管理器、右键菜单即全中文。

![中文设置中心](screens/settings-zh.png)

**进程与资源**（`docs/monitor.md`）——`thyme-sysinfo` 在真机上给出：

```
CPU     13%   内存 2160 / 11409 MB (19%)
温度    43 C   电池 87% Discharging   # 12-13 探测时输出；12-16 真机无电池 power_supply 节点，电量显示为 ?
   1480    3.5    471976  qq
  23323    4.8    176476  Xorg
```

**硬件现状**（`docs/hardware.md`）——`thyme-hw` 现场探测后用一句话回答"手机外设到底通了几样"：

| 项 | 现状 |
|---|---|
| 触摸 / 按键 / 显示 / 背光 / 温度 / WiFi / 视频硬解 | 已通 |
| 电池 / 充电状态 | **未通**：`/sys/class/power_supply` 只有 `tcpm-source-psy-*`，`pm8150b-battery` 驱动目录无绑定设备、没有 `capacity` 节点（2026-12-16 真机确认）；脚本已降级显示 `?`/未知 |
| 移动网络 / SIM | **未通**：固件已从 Android 分区搬到 `/lib/firmware`，卡在高通 SCM/TZ 认证（`-22`），见 `docs/modem.md` |
| 音频 | **未通**：只有 Loopback 声卡；CS35L41×2 与 wcd938x 已 probe，rxmacro/txmacro soundwire deferred probe |
| 相机 | **未通（卡在起流）**：三颗 sensor 驱动已 bind、media 链路完整，但 `VIDIOC_STREAMON` 返回 Broken pipe、camcc 时钟全为 0，见 `docs/GAPS.md` |
| 加速度/光线等传感器 | **未通**：`iio:device*` 只有 PMIC 的 ADC，I²C 上扫不到 sensor |
| 振动马达 | **已通（用户态）**：`/root/vib` 走 AW8697 RTP（`0x04=0x42`，不写 GO）；12-16 真机重编并验证（ID=0x97，SYSST=0x10，SYSCTRL=0x42），源码 `scripts/vib.c` |

音频 / 相机 / 传感器 / 移动网络都在设备树 + 内核驱动层，装软件绕不过去；下一步逐项步骤见 `docs/KERNEL-NEXT.md`，当前状态总览见 `docs/STATUS.md`。

**电源键 / 熄屏 / 清理 / 省电**（`docs/screen-power.md`）——见第 5 节。

## 3. 触控：从「模拟鼠标」到 1:1 绝对定位

这一节是整件事最值得写下来的部分，因为**症状极具误导性**：手指在屏幕上划，指针确实会动，但永远不跟手 —— 看起来像「触控驱动有问题」，其实是 X 输入栈选错了路径。

现象链：

1. 内核层正常：`od -tu4 /dev/input/event3` 能抓到 364KB 的 `ABS_MT_*` 事件流
2. X 层静默：`xinput test 6` 一行输出都没有
3. `xorg.log` 里写着：`evdev: fts-touch: Forcing relative x/y axes to exist`、`ignoring absolute axes`
4. 根因：这块 `fts` 触摸屏**只上报 `ABS_MT_*`，完全没有 `ABS_X/ABS_Y`**。`xf86-input-evdev` 遇到这种设备会退化到「绝对触控板」分支（`Found absolute touchpad`），内部做绝对→相对差分，指针只跟位移量走

试过但不可行的路径（都保留在 `docs/INPUT-AND-TOUCH.md` 里当反面教材）：

- evdev 显式 `Option "Device"` → `libinput bug: udev device never initialized`
- evdev 显式绑 `/dev/input/event3` → 能进 X，但只出相对事件
- 自写 uinput 桥（把 MT 翻成单点绝对坐标 + `BTN_LEFT`）→ X 认了，`xinput test-xi2` 有 `RawMotion` + `RawButtonPress`，但角点测试指针停在 (514,1227) 而桥记录 (61,60) —— 仍是 evdev 在做绝对→相对换算

**正解**：把 `udev` 真正跑起来，输入全权交给 libinput。

```sh
# 真二进制在 /usr/lib/systemd/systemd-udevd，Ubuntu 里同名文件只是 udevadm 的软链
setsid /usr/lib/systemd/systemd-udevd --daemon
udevadm trigger --subsystem-match=input
# 确认属性
udevadm info -n /dev/input/event3 | grep ID_INPUT_TOUCHSCREEN   # → 1
```

然后 `/etc/X11/xorg.conf` **删掉所有 `InputDevice` 段**，只留 Device / Monitor / Screen。X 日志出现 `fts: Applying InputClass "libinput touchscreen catchall"`，指针立刻跟手。uinput 桥同时下线（留着会多出一个重复指针）。

绝对定位自测（用 uinput 注入设备 `inj2-touch`：`ABS_X/Y + ABS_MT_* + BTN_TOUCH + INPUT_PROP_DIRECT`）：

| 注入坐标 | 指针落点 |
|---|---|
| (120, 240) | (119, 239) |
| (980, 2200) | (979, 2199) |
| (540, 1170) | (539, 1169) |

误差 1px，`Coordinate Transformation Matrix` 是单位阵，即 1:1 绝对映射。

## 4. 服务常驻：一台会自我修复的手机服务器

- 12-13 曾部署 `dockerd` + 两个容器（`snowluma` / `astrbot`，`network_mode=host`）；**12-14 重做根分区后已不存在，docker/podman 未安装**（以工作日志为准）
- `/usr/local/bin/thyme-svc`：20 秒一轮巡检 `wifi / sshd / 桌面`，Docker 变为可选（检测到 `dockerd`+`docker` 才管容器），日志 `/tmp/thyme-svc.log`
- 开机钩子 `/etc/thyme-boot.sh` 共 10 段：wlan0 → wpa_supplicant（5G 优先，失败退 2.4G）→ 静态 IP/路由/DNS → sshd → 桌面 → chrony（**无 RTC，必须开机校时**）→ thyme-svc → udevd → thyme-powersave → thyme-powerkey/screen-guard

## 5. 电源键、熄屏与省电

手机上最基础的三件套，这台机器一开始**一件都没有**：按电源键不熄屏（PMIC 的 `pm8941_pwrkey` 事件在 `event0` 上，
但 X 没绑动作、`xfce4-power-manager` 的 `power-button-action=0` 正好是"什么都不做"）；
己空闲息屏只关背光不清内存；CPU 永远 8 核在线。现在三样都补上了，细节见 **`docs/screen-power.md`**。

**电源键**（`thyme-powerkey`，python3 直读 `input_event`，无第三方依赖）：

| 动作 | 结果 |
|---|---|
| 短按 < 2.0s | 熄屏 / 亮屏（`thyme-screen toggle`） |
| 长按 ≥ 2.0s | 自建 `thyme-powermenu` 菜单（zenity 四项：熄屏/亮屏、重启桌面、重启手机、关机） |

抬起时才判定，长按不会误触发；用 `/dev/uinput` 造虚拟电源键做了端到端自测（`scripts/pk-selftest.py`）。

**熄屏**只关背光 + DPMS，内存、容器、CPU 全不动。两种熄屏语义分开：
电源键熄屏置 `/run/thyme-screen-off` 锁，只有再按电源键才亮（投屏中也照样熄，优先于"投屏常亮"）；
空闲自动熄屏不置锁，摸一下就亮。

**熄屏清理**（`thyme-prune`）：清理图形会话里"没有设为常驻"的任务，`thyme-resident add 名字` 即可豁免；
另外会顺手收掉**上一轮会话没被回收的遗留进程**（判定：启动时间早于当前 `xfwm4`）——真机上曾经堆着
8 个 `fcitx5`、7 个 `xfce4-notifyd`、3 个 `websockify`，一次清掉 22 个。
硬保护名单里有 `Xorg` / `desktop-session` / `dbus-*` / `python3` / `thyme-*`（第一次写漏了 `desktop-session`，
一条 `SIGTERM` 把整个 XFCE 会话带走了，详见文档"三个把会话搞挂过的坑"）。

**省电**（`thyme-powersave`）：读 `/proc/stat` 算忙闲比，忙 <15% 就只留 `cpu0`，15–40% 留 2 核，40–70% 留 4 核；
连续两次命中且距上次变更 ≥15 秒才动手。熄屏强制 1 核，投屏（`/run/thyme-cast-active`）保底 4 核。
`thyme-powersave set 1|2|4|8` 手动锁核，`auto` 回自动。

![熄屏与电源键就绪后的桌面](screens/screen-power.png)

## 6. 目录结构

```
thyme-desktop-project/
├── README.md                  # 本文件
├── docs/
│   ├── ARCHITECTURE.md        # 启动链、分区、init、gadget
│   ├── INPUT-AND-TOUCH.md     # 触控排查全过程（含所有失败路径）
│   ├── POWER-AND-SCREEN.md    # 息屏/背光/DPMS/无 RTC 校时
│   ├── screen-power.md        # 电源键、熄屏清理（常驻名单）、省电调度
│   ├── xfce-and-cast.md       # 桌面栈迁移到 XFCE + 投屏协议选型与实现
│   ├── monitor.md             # 进程管理与 CPU/内存/温度查看
│   ├── zh-cn.md               # 把整个桌面切成中文（含 dpkg 删 .mo 的坑）
│   ├── hardware.md            # 音频/相机/传感器/振动/蜂窝的真机探测结论
│   ├── modem.md               # 移动网络/SIM：固件落位与 SCM -22 卡点
│   ├── GAPS.md                # 与成熟移动 Linux 的差距清单（2026-12-16 版）
│   ├── STATUS.md              # 当前状态总览：真机可用项/缺口/包内不一致
│   ├── KERNEL-NEXT.md         # 音频/相机/蜂窝/传感器的下一步内核工作
│   └── BACKUP.md              # 导出包缺的配置快照/rootfs/DTS 备份怎么补
├── xfconf/                    # XFCE 四通道母本：xsettings/xfwm4/thunar/panel/power
├── scripts/
│   ├── desktop                # start/stop/restart/status（dbus-run-session 起桌面）
│   ├── desktop-session        # 会话总入口（xfwm4→xfsettingsd→fcitx5→panel→screen-guard→投屏）
│   ├── desktop-welcome        # 中文欢迎面板
│   ├── thyme-settings         # GTK3 设置中心（亮度/WiFi/输入法/旋转/字号/息屏）
│   ├── thyme-orient           # 四向旋转 + libinput 触摸矩阵
│   ├── ime-toggle             # 中/英一键切换
│   ├── thyme-battery          # 从 sysfs 读电量并显示（弹窗 / -t 打印）
│   ├── thyme-kbd              # xvkbd 管理：贴底满宽 + 焦点窗口自适应 + watcher（依赖 x11-utils、wmctrl）
│   ├── thyme-power            # 无 systemd 的关机/重启/Fastboot（reboot(2) syscall + sysrq 兜底）
│   ├── thyme-powermenu        # 长按电源键菜单：熄屏/重启桌面/重启手机/重启到 Fastboot/关机
│   ├── thyme-term/kbd/file/settings/ime/cast/web/allsettings.desktop  # 面板 8 个 launcher（真机版）
│   ├── vib.c                  # /root/vib 源码：AW8697 RTP 振动（gcc -O2 -o /root/vib vib.c -lm）
│   ├── thyme-scale            # 0~3 档统一改字号/面板高度/键盘字号
│   ├── thyme-cast             # 投屏开关（x11vnc + websockify + noVNC）
│   ├── thyme-taskman          # 任务管理器包装（窗口撑到 1020×1560）
│   ├── thyme-sysinfo          # 终端速查：CPU/内存/温度/电池/进程排行
│   ├── thyme-hw               # 硬件支持自检（相机/传感器/振动是否可用）
│   ├── kbd-toggle             # xvkbd 开合
│   ├── wifi                   # wpa_cli 封装（status/list/connect/disconnect/ip）
│   ├── thyme-svc              # 20s 巡检守护
│   ├── thyme-boot.sh          # 开机钩子 10 段（联网/sshd/桌面/校时/省电/电源键）
│   ├── screen-guard           # 空闲息屏守护（投屏常亮、电源键熄屏优先）
│   ├── thyme-screen           # 熄屏/亮屏唯一入口（背光 + DPMS + 触发清理）
│   ├── thyme-prune            # 熄屏清理：非常驻图形任务 + 死会话遗留
│   ├── thyme-resident         # 常驻名单管理（add/del/list/dry）
│   ├── thyme-powerkey         # 电源键守护（短按切屏 / 长按电源菜单）
│   ├── thyme-powersave        # 省电：低负载降到 1 核，投屏保底 4 核
│   ├── pk-selftest.py         # 用 uinput 虚拟电源键做端到端自测
│   ├── xorg.conf              # 只有 Device/Monitor/Screen，输入交给 udev
│   ├── tint2rc                # 旧版 tint2 面板配置（保留备查）
│   ├── harness/               # Windows 侧驱动脚本：ssh 远程执行、串口抓取、镜像验证矩阵
│   └── lab/                   # 设备上跑过的中间版本脚本（含 touchbridge.c），迭代过程可追溯
├── worklog/                   # 当时的原始笔记（PROGRESS/REPORT/RUNBOOK/FIRMWARE + 备份清单）
├── logs/                      # 真机过程日志：dsh 会话实录、串口、启动测试、阶段性报告、设备清单
├── artifacts/                 # 过程截图：从内核刷屏到最终桌面、输入法候选窗、壁纸
└── screenshots/
```

## 7. 复现步骤（简版）

前提：已经能用 `flash boot_a` 刷入带 v1 header 的 `thyme-menu.img`，`userdata` 上是 ext4 rootfs。

```sh
# 1) 装依赖（桌面用 XFCE 官方 arm64 包，不手搓）
apt-get install -y xserver-xorg-core xserver-xorg-video-modesetting \
  xfce4-session xfwm4 xfce4-panel xfce4-settings xfce4-power-manager \
  xfce4-power-manager-plugins xfce4-appfinder xfce4-terminal thunar thunar-volman tumbler \
  xvkbd feh fcitx5 fcitx5-chinese-addons fonts-wqy-zenhei udev x11vnc novnc websockify \
  x11-utils xinput wmctrl pcmanfm python3-gi gir1.2-gtk-3.0 onboard gir1.2-atspi-2.0
# 2) 部署脚本与配置
install -m755 scripts/* /usr/local/bin/
install -m644 scripts/xorg.conf /etc/X11/xorg.conf
mkdir -p /root/.config/xfce4/xfconf/xfce-perchannel-xml && cp xfconf/*.xml $_
# 2b) 面板 launcher 条目与自定义图标（按 launcher-20..27 编号，真机 8 个）
mkdir -p /usr/share/thyme/icons && install -m644 icons/a-*.png /usr/share/thyme/icons/
# 每个 .desktop 放到 /root/.config/xfce4/panel/launcher-NN/（编号与 xfconf/xfce4-panel.xml 对应）
# 3) 开机钩子
install -m755 scripts/thyme-boot.sh /etc/thyme-boot.sh
# 4) 启动桌面 + 投屏
desktop start && thyme-cast start
```

## 8. 和成熟移动 Linux 的差距

| 维度 | 本项目现状 | 成熟系统（Android / Lomiri / Phosh） | 差在哪 |
|---|---|---|---|
| 显示 | X 直出 1080×2340@90Hz | 同 | 持平 |
| 触控 | libinput 绝对 1:1，单点点击/拖动 | 多点手势、双指缩放、滑动返回 | 缺手势层（X 应用不吃多点） |
| 息屏 | 背光归零 + DPMS | 同上 + 亮度曲线、抬手亮屏 | 缺亮度 UI、无 proximity |
| 电源 | 常驻不休眠，无 RTC | 深度睡眠 + 唤醒源管理 | 主动取舍：不睡换容器不休 |
| 音频 | 只有 Loopback 声卡，无真实 codec | 完整播放/录音 | 硬缺口，需补 ASoC 通路 |
| 相机 | sensor 驱动已 bind，camcc 时钟为 0 导致 unable to stream | 完整相机栈 | 卡在 camss DT 与用户态 |
| 输入法 | fcitx5 拼音（GTK 生效） | 系统级全局 | XIM 缺失，纯 X 程序打不了中文 |
| 桌面 | XFCE（xfwm4/panel/thunar/settings）| 应用抽屉、通知、多任务 | 结构追平，缺移动端手势与通知聚合 |
| 投屏 | VNC(RFB)+WebSocket+noVNC，浏览器直看真机 | 系统级 Cast/Miracast | 缺系统级发现与硬件编码 |
| 管理 | shell 脚本 + 巡检守护 | systemd 单元、OTA | 无 systemd/OTA/权限模型 |
| 安全 | 无锁屏，SSH 仅公钥 | 锁屏 + SELinux | 无锁屏 |

一句话结论：**显示与触控这条链路已经追平成熟系统，拉得最开的是音频编解码通路和「移动端 UI 语义」那层（手势/通知/多任务）。**

## 9. 踩过的坑（值得抄走的经验）

- `pkill -f <模式>` 会匹配到远程执行器自己（整串命令在 `sh -c` 里），表现为退出码 -1、无输出 → 一律用 `pkill -x`
- 取文件：`scp/sftp` 在作者 init 里不可用（`subsystem request failed`）→ `ssh 'base64 -w0 /path'` 再本地解码
- `import -window root` 必须带 `DISPLAY=:0`，否则静默不落盘
- `xinput test`(core) 看不到按钮事件，要看 `xinput test-xi2`
- Ubuntu 的 fcitx5 没带 XIM 模块（`Cannot find libxim`），`xterm` 打不了中文，必须换 GTK 终端
- 面板配置是 tint2 17 新语法：`background_color` + `background id` 块，旧的 `backgrounds/panel_background_id` 会报 invalid option
- XFCE 换面板配置：**先杀 `xfconfd`（它会把内存里的旧值刷回 XML）→ 再覆盖 XML → 再整会话重启**，否则永远读到旧的 `plugin-ids`
- 一个 `launcher` 插件里放多个 app，面板只显示第一个 + 下拉箭头；要所有图标都露出来，必须每项一个 launcher 插件
- `scp` 在这套作者 init 下不可用（`subsystem request failed`），传文件用 `ssh "printf '%s' '<base64>' | base64 -d > path"` 单命令反而稳

## 10. 过程日志与产物（原始证据）

仓库里的 `logs/`、`artifacts/`、`worklog/` 不是事后写的总结，是当天的原始记录，出了问题可以直接对时间线。

| 位置 | 有什么 | 为什么值得看 |
|---|---|---|
| `logs/dsh/` | 三份会话实录：内核与早期启动、启动链与刷写、桌面/触控/输入法/服务。逐条保留设备侧命令与真实输出 | `tryN no udc yet` 是怎么清掉的、为什么必须 v1 header、libinput 绝对定位最后怎么定的，全在命令行级别写着 |
| `logs/serial/` | USB CDC-ACM（COM4）抓的串口输出、fastboot 探测、设备在线监测 | 开机链断在哪一步，靠这个定位 |
| `logs/boot-tests/` | initv6 / initv8 / initv9 三代 initramfs 的实测日志与现场状态 | 三个失败方向和各自的现象，可直接对照 |
| `logs/reports/` | 两份阶段性测试报告 | 当时的假设、验证方式、结论 |
| `logs/inventory/` | 分区表、ABL 变量、内核运行配置、包与库清单 | 换机器复现时，先确认这些事实对得上 |
| `artifacts/screens/` | 18 张过程截图：内核刷屏 → X 起来 → 面板成形 → 触控 1:1 → 输入法候选窗 | 每个阶段的屏幕长什么样，一眼可比 |
| `worklog/` | 当时的 `PROGRESS.md`、`REPORT.md`、`RUNBOOK.md`、`FIRMWARE.md` 与备份清单 | 保留了错误结论与改口过程，不是美化版 |

`logs/dsh/` 的处理原则：原始会话有 2 MB 以上且混着与项目无关的机器内容，所以**只保留命中关键词的调用**（thyme/10S/sm8250/fastboot/serial/dev/input/xorg/libinput/fcitx/dpms…），并把 root 密码、WiFi 密码、SSH 私钥、账号信息统一抹成 `***`，单条输出截断 1100 字符——原始长日志仍然在 `serial/` 和 `boot-tests/` 里。

## 11. 许可

MIT。作者 init 与 `thyme-menu.img` 沿用原项目 [yuweiyuan8/linux-xiaomi-thyme-mainline](https://github.com/yuweiyuan8/linux-xiaomi-thyme-mainline) 的分发方式，本仓库只包含我们自己写的部署脚本与文档。

## 12. 致谢与第三方组件

### 上一个项目：这台机器能开机的全部原因

**[yuweiyuan8/linux-xiaomi-thyme-mainline](https://github.com/yuweiyuan8/linux-xiaomi-thyme-mainline)**
— 小米 10S（thyme / SM8250）主线内核移植。我们用的是它产出的 `thyme-menu.img`（v1 boot header、`page_size=2048`、
`Image.gz` 尾部追加 DTB、内嵌 initramfs）和 initramfs 里的 init（扫块设备找 ext4 → `switch_root`，
以及 configfs 自建 CDC-ACM gadget 那条 `THYMEDBG01` 串口）。没有它，前面四道墙（ABL 签名、boot header 版本、page size、rootfs 分区）
一道都过不去 —— 我们只是把它接上了一个 Ubuntu 桌面。

上游内核树是 **[sunflower2333/linux](https://github.com/sunflower2333/linux)**（v7.2-rc5 基线）；
SM8250 手机移植的社区分支 **[gitlab.com/sm8250-mainline/linux](https://gitlab.com/sm8250-mainline/linux)** 提供了面板/触控/regulator 的写法参考。

### 中途用到的第三方模块

| 组件 | 用来干什么 | 项目链接 |
|---|---|---|
| **XFCE 4.18**（xfwm4 / xfce4-panel / thunar / xfce4-settings / xfce4-session / xfce4-power-manager / xfce4-notifyd / xfce4-terminal / exo / garcon / tumbler） | 桌面本体：窗口管理、底部面板、设置中心、文件管理器 | https://xfce.org · https://gitlab.xfce.org/xfce |
| **xfce4-taskmanager** | 进程树/结束进程（终端 `thyme-taskman`；真机面板 8 个 launcher 里没有「进程」按钮） | https://gitlab.xfce.org/apps/xfce4-taskmanager |
| **xfce4-systemload-plugin** | 面板右侧 CPU/内存双条 | https://gitlab.xfce.org/panel-plugins/xfce4-systemload-plugin |
| **fcitx5 + fcitx5-chinese-addons（pinyin）** | 中文输入、中英切换（`fcitx5-remote -t`） | https://github.com/fcitx/fcitx5 · https://github.com/fcitx/fcitx5-chinese-addons |
| **xvkbd** | 贴底虚拟键盘（1080×400，34px 字） | https://sourceforge.net/projects/xvkbd/ |
| **xdotool** | 把窗口撑到手指尺寸、模拟点击做自动化验证 | https://github.com/jordansissel/xdotool |
| **feh** | 铺 1080×2340 竖版壁纸 | https://github.com/derf/feh |
| **NetSurf** | 「网」按钮里的轻量浏览器（`netsurf-gtk`） | https://www.netsurf-browser.org/ |
| **x11vnc** | 投屏服务端：抓真实 `:0` 屏 | https://github.com/LibVNC/x11vnc |
| **noVNC** | 投屏前端（浏览器里看手机） | https://github.com/novnc/noVNC |
| **websockify** | RFB ↔ WebSocket 桥接 | https://github.com/novnc/websockify |
| **Android-Image-Kitchen**（osm0sis） | 早期解包官方 `boot.img` / `vendor_boot.img`、看 header 字段 | https://github.com/osm0sis/Android-Image-Kitchen |
| **pil-squasher**（linux-msm） | 把 Android 里 split 格式（`*.mdt + *.b00…`）固件压成单文件 `*.mbn`，供主线 remoteproc 加载 | https://github.com/linux-msm/pil-squasher |
| **ModemManager / libqmi** | 基带就绪后的 QMI 用户态（当前还在等固件通过） | https://gitlab.freedesktop.org/mobile-broadband/ModemManager · https://gitlab.freedesktop.org/mobile-broadband/libqmi |
| **Docker / LXC 镜像**（linuxcontainers, Debian bookworm arm64） | 手机上跑的常驻容器 | https://images.linuxcontainers.org/ |

### 只作为资料查阅（未直接依赖代码）

- postmarketOS wiki — [Xiaomi 11T Pro (xiaomi-thyme)](https://wiki.postmarketos.org/wiki/Xiaomi_11T_Pro_(xiaomi-thyme))：同代号机型的现状与踩坑
- [Linaro：让主线内核跑在 Qualcomm 设备上](https://www.linaro.org/blog/let-s-boot-the-mainline-linux-kernel-on-qualcomm-devices/)：ABL/boot header 的背景
- [Andersson 关于 Android 镜像处理的笔记](https://sx.ix5.org/info/handling-android-images/)：`mbn`/`mdt` 格式

> 如果有遗漏的引用或写错了归属，直接开 issue，我改。


## 更新记录

### 2026-12-16

- **补齐仓库缺件**：加入设备上在用但仓库缺失的 `scripts/thyme-settings`（GTK3 设置中心）、`thyme-orient`、`ime-toggle`、`scripts/lab/touchbridge.c`。
- **面板 launcher 引用项**：补 `scripts/thyme-term.desktop`、`thyme-kbd.desktop`、`thyme-settings.desktop`、`thyme-ime.desktop`、`thyme-web.desktop`。
- **电量显示修复**：`desktop-welcome`、`thyme-sysinfo`、`thyme-hw` 不再用 `cat /sys/class/power_supply/*/capacity | head -1`（多电源节点时取空，终版截图显示 `电量 : %`），改为取第一个带 `capacity` 的节点；新增 `scripts/thyme-battery`。
- **`thyme-svc`**：Docker 改为可选——`dockerd`/`docker` 存在才巡检容器，重做根后不再每 20 秒空拉。
- **`desktop`**：删掉废弃的 touchbridge 启动块（触控已交 udev+libinput）；停止逻辑与 XFCE 对齐；`pkill -f` 改用 `[d]` 写法防自杀。
- **`thyme-hw`**：振动按 `/root/vib` 报可用，相机按 sensor 驱动绑定报“起流失败”，新增音频/移动网络探测，电池/温度取值加固。
- **文档纠偏**：新增 `docs/STATUS.md`、`docs/KERNEL-NEXT.md`；重写 `docs/GAPS.md`、`docs/hardware.md`；更正本文与 `docs/ARCHITECTURE.md` 中相机/振动/音频/容器/启动菜单等过时结论。
- **真机部署验证（COM5 / SSH 可用后）**：
  - **屏幕键盘修复**：根因一是 xfwm4 `/general/focus_hint=false`，点 xvkbd 会抢走焦点导致按键全丢（改 true 并 `xfwm4 --replace` 后 xev 收到 KeyPress/KeyRelease、焦点保持在目标窗口）；根因二是 xvkbd 客户端 1080 宽 + 24px 边框 → 右侧溢出 24px，且 y=1480 离面板还有 200+px。新增 `thyme-kbd`：计算 xfwm4 边框后把键盘 frame 设为 `1080x470@(0,1774)`（client `1056x400`，面板上沿 2244）；弹出时把焦点窗口缩到键盘上方（原 1889px 宽的终端改为 `--maximize`，键盘弹出时 1043×1679 贴齐上方），收起还原；watcher 每 0.35s 跟随焦点/置顶。截图 `kbd3.png` 验证。
  - **电源菜单修复**：`/usr/sbin/reboot`、`/usr/sbin/poweroff` 都是 `systemctl` 软链，本机无 systemd → 点了无效。新增 `thyme-power`（arm64 `__NR_reboot=142`，reboot/poweroff 直接 syscall，失败退 sysrq `b`/`o`；`test` 子命令验证坏 cmd 返回 EINVAL）；菜单新增「重启到 Fastboot」（RESTART2 `"fastboot"`→`"bootloader"`，DT `pmic@0 pon@800` 有 `mode-fastboot=2`/`mode-bootloader=2`）。菜单端到端：点击 OK 选中「熄屏 / 亮屏」→ 背光 2047→0、`/run/thyme-screen-off` 出现；`thyme-screen on` 恢复 2047。
  - **重启/关机/Fastboot 真机实测**：`thyme-power fastboot` → `fastboot devices` 返回 `461c1f3f fastboot`，`fastboot reboot` 后回到桌面；`thyme-power reboot` 后 uptime 归零、SSH 恢复；`thyme-power poweroff` 后 ping/SSH 全断（设备关机，重新开机需按电源键）。
  - **触控 UI 放大（2026-12-16 晚）**：`thyme-scale` 默认档切到 3（GTK 22pt / 时钟 26pt / 键盘 48px / 面板 108px；>128 会被 xfce4-panel 判 out of range，120 时 8 图标+时钟会挤出屏）；`thyme-settings` CSS 全面放大（tab≥72px、按钮≥128px、字号 30/34/40/48px、窗口 1052×2060）并修复打开时写亮度 0 的信号 bug；`thyme-allsettings` 重写为大按钮面板（替代字号小、标签截断的 xfce4-settings-manager，深对话框按 GDK_DPI_SCALE 适配屏宽）；`thyme-files` 从失效的 pcmanfm 脚本改为「实装 pcmanfm + 大图标 96px + 单击 + 无侧栏 + 最大化」（Thunar 的 root 警告条会把最小宽度顶到 1517px）；`desktop` 加 flock 并给长驻子进程 `9>&-` 防锁死；补装 python3-gi/gir1.2-gtk-3.0（重做根后缺失，设置中心曾 ModuleNotFoundError）。
  - **手机输入法式键盘（2026-12-17 凌晨）**：装 `onboard`，`thyme-kbd` 改为启动 `onboard -l Phone -s 1080x430 -x 0 -y 1802`；Onboard 1.4.1 在 fts 触摸屏上因 `multi`+`XInput` 段错误，改 `touch-input none`、`input-event-source GTK`、`key-synth XTest` 后稳定；xev 验证按键到达且焦点保持；fcitx5 拼音候选条（1.你看 2.你可…）显示在键盘上方；弹出时终端缩到 1031×1676，收起恢复最大化；截图 `ob2.png`。
  - 发现 `/usr/local/bin/thyme-svc` 最后一行是 `esac\r`，dash 每 20 秒报 `Syntax error (expecting ")")`，守护从开机起就没跑；部署修复版后进程运行（`sh /usr/local/bin/thyme-svc run`，`once` 返回 0，日志出现 `守护启动`）。
  - 发现手机 `/sys/class/power_supply` 只有 `tcpm-source-psy-*`（无 `capacity`），`pm8150b-battery` 驱动未绑定 → 电量/充电读不到；`desktop-welcome` 输出 `电量 : ?%`，`thyme-sysinfo` 显示 `电池 ?% 未知`，`thyme-battery -t` 报未找到节点。
  - 发现 `/root/vib` 在重做根后丢失；用 `scripts/vib.c` 在手机上 `gcc` 重编并实测：CHIPID=0x97、RTP 期间 SYSST=0x10/SYSCTRL=0x42、`/root/vib` 返回 0。
  - 仓库脚本改为与真机版逐字对齐：`desktop`（dbus-run-session）、`kbd-toggle`（读 `/etc/thyme-kbd-font`）、`thyme-allsettings`（`GDK_DPI_SCALE=0.72`）、`thyme-cast`（`-listen 127.0.0.1`）、`screen-guard`、`thyme-powerkey`、新增 `thyme-files` 与 `vib.c`；`xfconf/*.xml` 与 8 个 launcher `.desktop`、图标 `icons/a-*.png` 取自真机。
  - 真机上 `thyme-hw` 复核：音频仅 Loopback、相机三颗 sensor 已 bind 但起流失败、传感器仅 PMIC ADC、无 WWAN、振动可用、温度 29C；`thyme-svc` 修复版运行正常。

### 2026-12-14

- **电源键**：`pm8941_pwrkey` 重复上报 release，旧逻辑一次按键会 `off`+`on`（只闪一下）。`thyme-powerkey` 加按下/抬起状态机 + 0.4s 抖动窗口。
- **自动熄屏**：`screen-guard` 见到 `/run/thyme-cast-active` 就永久跳过，而该标志是无条件创建的。改为 `cast_busy()`：标志存在 **且** `ss` 里真有 `:5901`/`:6080` 连接才算投屏中。
- **电源菜单**：新增 `scripts/thyme-powermenu`（zenity 四项），不再用依赖 `dbus-launch` 的 `xfce4-session-logout`。
- **面板图标"消失"真因**：`desktop-session` 没设 `HOME`，面板读的是 `/.config`。已补 `export HOME=/root`。
- **浏览器**：补 `epiphany-browser`（这套根原本一个浏览器都没有）。
- **相机**：驱动齐全且 bind 正常，但 `VIDIOC_STREAMON` 返回 `-1 (Broken pipe)`，相机时钟全为 0 —— 卡在 camss/VFE 与 DT，详见 `docs/GAPS.md`。

## Sunshine + Moonlight 串流（2026-12-17）

旧 x11vnc/noVNC 链路保留为兜底；新增 Sunshine + Moonlight 低延迟串流方案。当前软编下推荐竖屏 `540x1170@30fps`，连接前自动切换原生方向并锁定 8 核，退出后恢复日常横屏。

- 部署/参数/限制：[`docs/SUNSHINE-MOONLIGHT.md`](docs/SUNSHINE-MOONLIGHT.md)
- 手机端：`scripts/sunshine-start`、`scripts/thyme-sunshine-orient`
- Windows 端：`scripts/thyme-sunshine-connect.bat` / `.ps1`、`scripts/thyme-sunshine-restore-landscape.bat`
- 合并版主程序：`scripts/thyme`（由 `scripts/thyme-consolidated/a.py`～`d.py` 拼接）
- 完整工作日志：[`worklog/thyme-worklog-2026-12-14.md`](worklog/thyme-worklog-2026-12-14.md)

> 日志中的密码、邮箱等个人信息已在发布副本中脱敏；设备实际凭据保存在本地凭据库。
