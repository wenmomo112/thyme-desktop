# Thyme Desktop —— 把一台小米 10S 变成能触摸的 Linux 桌面

> 用主线内核（Linux 7.2）+ Ubuntu rootfs，在一台官方系统已「救砖」多次的小米 10S 上，从零跑起一个可日常操作、可触摸、可中文输入的图形桌面，并把它变成一台常驻的 Docker 服务器。

设备：**Xiaomi Mi 10S（codename `thyme` / M2102J2SC / SM8250-AC，骁龙 870）**
系统：**Linux 7.2.0-rc5-sm8250-modem + Ubuntu 26.04 rootfs（ext4，写在 userdata 分区）**
桌面：**Xorg(modesetting) + XFCE 4.18（xfwm4 / xfce4-panel / thunar / fcitx5 拼音）+ noVNC 投屏**

![XFCE 桌面](screenshots/xfce-desktop.jpg)
![设置中心](screenshots/xfce-settings.jpg)

早期 openbox + tint2 版本（保留在 `scripts/` 里作历史）：

![openbox 版](screenshots/f_a.jpg)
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
    → setsid sh /etc/thyme-boot.sh（开机钩子，8 段）
```

`/usr/sbin/init` 里的 CDC-ACM gadget 是这套方案的生命线：手机插 USB 就是 `USB\VID_1D6B&PID_0104\THYMEDBG01` → Windows 上出现 **COM5**，`root@thyme:/#` 直接可用，不需要 adb。

## 2. 桌面长什么样（当前 XFCE 版）

- **窗口管理**：`xfwm4`，深色 `Adwaita:dark` 主题，标题栏随字号档位缩放
- **面板**：`xfce4-panel` 底部 96px，8 个彩色圆角汉字启动器（终 / 键 / 文 / 置 / 英 / 投 / 网 / 全）+ 数字时钟；图标是自绘 PNG（`deploy/icons/a-*.png`），不依赖图标主题
- **壁纸**：`feh --bg-fill /usr/share/thyme/wall.png` 铺 1080×2340 竖图
- **终端**：`xfce4-terminal` 开机欢迎面板（内核/内存/无线/地址/命令提示），字号跟 `thyme-scale` 档位走
- **输入法**：`fcitx5 + pinyin`，`fcitx5-remote -o` 开机即中文；候选窗字号 `Noto Sans CJK SC`
- **设置中心**：`thyme-settings`（GTK3 纯触摸布局）——显示（亮度/90-60Hz/四向旋转）、网络、输入法、系统四页签
- **投屏**：`thyme-cast` = `x11vnc` :5901（仅 127.0.0.1）+ `websockify` :6080 + noVNC，浏览器打开 `http://<ip>:6080/vnc.html` 即可看真机画面并反向操作
- **息屏 / 电源键**：`screen-guard` 空闲 180s 背光归零 + DPMS off；`thyme-powerkey` 短按熄屏、长按弹电源菜单

关键设计不变：整个桌面跑在一条 `dbus-run-session -- desktop-session` 里，fcitx5、面板、终端共享同一条 session bus，输入法切换才能被 GTK 应用感知。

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

- `dockerd` + 两个容器（`snowluma` / `astrbot`），全部 `network_mode=host`（内核缺 `xt_addrtype`，iptables/bridge 不可用，只能 host 网络），`restart=unless-stopped`
- `/usr/local/bin/thyme-svc`：20 秒一轮巡检 `wifi / sshd / dockerd / 容器 / 桌面 / 屏幕守护`，缺谁拉谁，日志 `/tmp/thyme-svc.log`
- 开机钩子 `/etc/thyme-boot.sh` 共 8 段：wlan0 → wpa_supplicant（5G 优先，失败退 2.4G）→ 静态 IP/路由/DNS → sshd → 桌面 → chrony（**无 RTC，必须开机校时**）→ thyme-svc → udevd

## 5. 屏幕超时息屏（只关屏，不冻系统）

需求很明确：**息屏但不清理内存、不停 CPU**。所以不能用 `systemctl suspend`，也不能让内核进 `mem`。

`/usr/local/bin/screen-guard` 只做两条动作：

```
空闲 ≥ TIMEOUT  →  背光写 0 + xset dpms force off
出现输入        →  xset dpms force on + 背光回写原值
```

默认 `TIMEOUT=180`，配置在 `/etc/thyme-screen.conf`。实测（临时把超时压到 10 秒）：

| 阶段 | 背光 | DPMS | 系统状态 |
|---|---|---|---|
| 空闲 12s | 0 | Monitor is **Off** | 内存 1671/11409 MB，uptime 连续 4041s |
| 一次输入后 | 2047 | Monitor is **On** | 容器 2 个仍在跑 |

触摸和按键都会重置 X 的空闲计数，所以「点一下屏幕就亮」天然成立，不需要额外唤醒源。

## 6. 目录结构

```
thyme-desktop-project/
├── README.md                  # 本文件
├── deploy/                    # ← 当前 XFCE 部署包（铺到任意新 rootfs 用这一套）
│   ├── install-desktop.sh     #   一键安装：脚本/图标/桌面项/xfconf/xorg.conf/壁纸
│   ├── fix-panel-locale.sh    #   面板 launcher 目录 + 中文 locale + 图标缓存
│   ├── fix-panel-xml.py       #   把 xfce4-panel.xml 的 items 写回 thyme-*.desktop
│   ├── make-icons.py          #   生成 8 枚彩色圆角汉字图标（Pillow）
│   ├── thyme-boot.sh          #   开机钩子 9 段（udev 提前到 X 之前）
│   ├── xorg.conf              #   modesetting + libinput 触摸，1080x2340
│   ├── bin/                   #   23 个可执行：desktop / desktop-session / thyme-*
│   ├── applications/          #   thyme-*.desktop
│   ├── icons/                 #   原包图标 + a-*.png 彩色图标
│   ├── xfconf/                #   5 份 xfce 配置（母本）
│   └── assets/wall.jpg        #   壁纸
├── docs/
│   ├── ARCHITECTURE.md        # 启动链、分区、init、gadget
│   ├── DEPLOY-XFCE.md         # XFCE 部署手册 + 三个坑（localhost/locale/launcher）
│   ├── INPUT-AND-TOUCH.md     # 触控排查全过程（含所有失败路径）
│   ├── POWER-AND-SCREEN.md    # 息屏/背光/DPMS/无 RTC 校时
│   └── GAPS.md                # 与成熟移动 Linux 的差距清单
├── scripts/                   # 早期 openbox + tint2 版本（历史，仍可用）
│   ├── desktop                # start/stop/restart/status/shot
│   ├── desktop-session        # 旧会话入口（openbox/tint2/终端/fcitx5/screen-guard）
│   ├── desktop-welcome        # 中文欢迎面板
│   ├── kbd-toggle             # xvkbd 开合
│   ├── wifi                   # wpa_cli 封装（status/list/connect/disconnect/ip）
│   ├── thyme-svc              # 20s 巡检守护
│   ├── thyme-boot.sh          # 旧开机钩子 8 段
│   ├── screen-guard           # 息屏守护
│   ├── xorg.conf              # 只有 Device/Monitor/Screen，输入交给 udev
│   └── tint2rc                # 面板配置（tint2 17 新语法）
└── screenshots/
```

## 7. 复现步骤（简版）

前提：已经能用 `flash boot_a` 刷入带 v1 header 的 `thyme-menu.img`，`userdata` 上是 ext4 rootfs。

```sh
# 1) 装依赖（约 250MB 下载、800MB 落地）
apt-get install -y --no-install-recommends \
  xserver-xorg xinit x11-xserver-utils xserver-xorg-input-libinput \
  xfce4-session xfwm4 xfce4-panel xfce4-settings xfce4-power-manager \
  xfce4-notifyd xfce4-appfinder xfce4-terminal thunar thunar-volman tumbler \
  fcitx5 fcitx5-chinese-addons fcitx5-frontend-gtk3 fcitx5-frontend-qt5 \
  fonts-noto-cjk x11vnc websockify novnc feh imagemagick xprintidle xdotool xvkbd \
  dbus udev chrony python3-gi gir1.2-gtk-3.0 locales
# 2) 铺脚本/图标/配置/壁纸
sh deploy/install-desktop.sh
# 3) 中文 locale + 面板 launcher + 图标缓存
sh deploy/fix-panel-locale.sh && python3 deploy/fix-panel-xml.py
# 4) 开机钩子（udev 先于 X）
install -m755 deploy/thyme-boot.sh /etc/thyme-boot.sh
# 5) 启动 / 重启用这套
desktop start      # 或 desktop restart
```

投屏：`thyme-cast start` → 浏览器开 `http://<手机IP>:6080/vnc.html`，6 位密码见 `thyme-cast pin`。

## 8. 和成熟移动 Linux 的差距

| 维度 | 本项目现状 | 成熟系统（Android / Lomiri / Phosh） | 差在哪 |
|---|---|---|---|
| 显示 | X 直出 1080×2340@90Hz | 同 | 持平 |
| 触控 | libinput 绝对 1:1，单点点击/拖动 | 多点手势、双指缩放、滑动返回 | 缺手势层（X 应用不吃多点） |
| 息屏 | 背光归零 + DPMS | 同上 + 亮度曲线、抬手亮屏 | 缺亮度 UI、无 proximity |
| 电源 | 常驻不休眠，无 RTC | 深度睡眠 + 唤醒源管理 | 主动取舍：不睡换容器不休 |
| 音频 | 只有 Loopback 声卡，无真实 codec | 完整播放/录音 | 硬缺口，需补 ASoC 通路 |
| 相机 | `/dev/video0/1` 存在，无用户态 | 完整相机栈 | 只有节点 |
| 输入法 | fcitx5 拼音（GTK 生效） | 系统级全局 | XIM 缺失，纯 X 程序打不了中文 |
| 桌面 | XFCE 4.18（面板/文件管理/通知/设置中心）+ noVNC 投屏 | 应用抽屉、手势、多任务视图 | 缺手势与任务切换界面 |
| 电池 | 无电池节点，面板电量插件为空 | 完整电源管理 | 内核侧电池驱动缺失 |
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
- **`/etc/hosts` 是空的** → `localhost` 只解析到 `::1`，`x11vnc -localhost` 绑 IPv6 失败（`ListenOnTCPPort: Cannot assign requested address` → `Error: could not obtain listening port`），投屏永远起不来。写 `127.0.0.1 localhost` 三行，或干脆用 `-listen 127.0.0.1`
- **没生成 `zh_CN.UTF-8` locale** → 终端/GTK 中文全是方块，日志只给一句 `Locale not supported by C library`。装 `locales` + `locale-gen zh_CN.UTF-8`
- **`xfce4-panel` 的 launcher 目录缺失** → 8 个格子全变通用齿轮，而且面板会把 `items` 改写成自己生成的 `17971931181.desktop` 之类名字；必须先在 `~/.config/xfce4/panel/launcher-N/` 放好桌面项，再写 `items`
- 新画的图标要放 `/usr/share/thyme/icons/` 并用**绝对路径**写进 `.desktop`，这样不依赖图标主题、不受 hicolor 尺寸目录影响

## 10. 许可

MIT。作者 init 与 `thyme-menu.img` 沿用原项目（`thyme-mainline`）的分发方式，本仓库只包含我们自己写的部署脚本与文档。


---

## 更新记录

### 2026-12-14

- **电源键修好**：`pm8941_pwrkey` 重复上报 release，早期脚本一次按键会触发 `off`+`on`（屏幕只闪一下）。`thyme-powerkey` 加按下/抬起状态机 + 0.4s 抖动窗口。
- **自动熄屏修好**：`screen-guard` 原来见到 `/run/thyme-cast-active` 就永久跳过，而该标志是无条件创建的。现改为 `cast_busy()`：标志存在 **且** `ss` 里真有 `:5901`/`:6080` 连接才算投屏中。
- **长按电源键 → 电源菜单**：新增 `deploy/bin/thyme-powermenu`（zenity 四项：熄屏/亮屏、重启桌面、重启手机、关机）。不再用 `xfce4-session-logout`（它要 `dbus-launch`，本根没有）。
- **面板图标"消失"的真因**：`desktop-session` 没设 `HOME`，面板读的是 `/.config`，8 个汉字图标配置在 `/root/.config` 里没被用到。已在 `desktop` / `desktop-session` 开头加 `export HOME=/root`。
- **浏览器**：根里原本一个都没有，`epiphany-browser` 已补上，「网」按钮可用。
- **相机**：驱动齐全且 bind 正常，但手建链路后 `VIDIOC_STREAMON` 仍 `-1 (Broken pipe)`，相机 AHB/XO/AXI 时钟全为 0 —— 卡在 camss/VFE 与 DT，应用层无解。详见 `docs/GAPS.md`。