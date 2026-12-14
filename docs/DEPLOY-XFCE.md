# XFCE 桌面部署手册（新 rootfs 重装实录）

> 场景：换了一个全新的 rootfs（Ubuntu 24.04/26.04，ext4 写 `userdata`），要把之前那套桌面原样搬回去。
> 结论：**包 + 一个 `deploy/` 目录 + 三步脚本**，20 分钟能复原到「面板、输入法、投屏、设置中心」全在位。

## 1. 装哪些包

```sh
apt-get install -y --no-install-recommends \
  xserver-xorg xserver-xorg-core xinit x11-xserver-utils \
  xserver-xorg-input-libinput xserver-xorg-video-fbdev xinput \
  xfce4-session xfwm4 xfce4-panel xfce4-settings xfce4-power-manager \
  xfce4-notifyd xfce4-appfinder xfce4-terminal thunar thunar-volman tumbler \
  exo-utils gtk2-engines-pixbuf \
  fcitx5 fcitx5-chinese-addons fcitx5-frontend-gtk3 fcitx5-frontend-qt5 \
  fonts-noto-cjk fonts-dejavu-core \
  x11vnc websockify novnc feh imagemagick xprintidle xdotool xvkbd \
  dbus udev chrony python3-gi gir1.2-gtk-3.0 desktop-file-utils locales
```

- 下载约 **246MB**，落地 **789MB**；`--no-install-recommends` 能砍掉一半（不装 LibreOffice、不装 xfce4-goodies 全家桶）。
- `xvkbd` 是 `kbd-toggle` 的依赖，装面板「键」按钮才有用。
- `epiphany-browser` 可选（面板「网」按钮），204MB 左右，按需装。
- 这套 rootfs **没有 systemd**，所以 `dbus`、`udev`、`chrony` 都要手动拉（见第 4 节）。

## 2. 铺文件（deploy/ 包）

```sh
tar -xzf deploy-desktop.tgz -C /root/deploy        # 或直接从仓库 deploy/ 拷
sh /root/deploy/install-desktop.sh
```

安装器做的事：

| 目标 | 内容 |
|---|---|
| `/usr/local/bin/` | 23 个脚本，`755` |
| `/usr/share/applications/` | `thyme-*.desktop`（4 个） |
| `/usr/share/icons/hicolor/48x48/apps/` | 原包 5 枚图标 |
| `/usr/share/thyme/wall.png` | 壁纸 |
| `/usr/share/thyme/xfconf/` | 5 份 xfconf 母本（便于恢复） |
| `~/.config/xfce4/xfconf/xfce-perchannel-xml/` | 同 5 份，生效副本 |
| `/etc/X11/xorg.conf` | modesetting + libinput，1080x2340 |
| `/etc/thyme-{scale,term-font,kbd-font}` | 字号档位、终端字体、键盘字号 |

## 3. 三个坑（这次真撞上了）

### 3.1 `/etc/hosts` 空文件 → 投屏起不来

现象：`thyme-cast start` 报「投屏已开」，但 `pgrep x11vnc` 没有进程，`websockify` 在跑、5901 端口不监听。

```
x11vnc: ListenOnTCPPort: Cannot assign requested address
x11vnc: listen6: bind: Cannot assign requested address
x11vnc: Not listening on IPv6 interface.
x11vnc: Error: could not obtain listening port.
```

根因：镜像里 `/etc/hosts` 是 0 字节，`getent hosts localhost` 只返回 `::1`；
`-localhost` 让 x11vnc 去绑 loopback，IPv6 bind 失败后整体放弃。

修：

```sh
printf '127.0.0.1\tlocalhost\n127.0.1.1\tthyme\n::1\tlocalhost ip6-localhost ip6-loopback\n' > /etc/hosts
sed -i 's/-localhost -rfbauth/-listen 127.0.0.1 -rfbauth/' /usr/local/bin/thyme-cast
```

两者都写进了 `deploy/thyme-boot.sh` 与 `deploy/bin/thyme-cast`，重装不会再犯。

### 3.2 没有 `zh_CN.UTF-8` → 中文全是方块

现象：终端里「内核」「机器」显示成 □□□，`desktop-session` 日志：

```
xfce4-terminal-WARNING: Locale not supported by C library.
	Gtk-WARNING: Using the fallback 'C' locale.
```

`fonts-noto-cjk` 装了也没用——fontconfig 只有在 locale 是中文时才做 CJK 回退。

修：

```sh
apt-get install -y locales
grep -qx 'zh_CN.UTF-8 UTF-8' /etc/locale.gen || echo 'zh_CN.UTF-8 UTF-8' >> /etc/locale.gen
locale-gen zh_CN.UTF-8      # 之后 desktop restart，中文立刻正常
```

### 3.3 面板 launcher 目录缺失 → 8 个格子全是齿轮

`xfce4-panel` 的 launcher 插件不是把 `.desktop` 直接放在 `items` 里，而是去
`~/.config/xfce4/panel/launcher-<id>/` 找文件。只拷 `xfce4-panel.xml` 的话：

- 面板启动时找不到文件 → 图标退化成通用齿轮；
- 面板退出时**回写配置**，把 `items` 改成它自动生成的 `17971931181.desktop`，原配置被吃掉。

修（两段都要）：

```sh
sh deploy/fix-panel-locale.sh      # 建 launcher-20..27 并塞好 thyme-*.desktop
desktop stop                       # 关键：先停会话，否则 xfconfd 会覆盖 xml
python3 deploy/fix-panel-xml.py    # 把 items 写回 thyme-term/kbd/file/settings/ime/cast/web/allsettings
desktop start
```

面板 8 个格子的最终映射：

| plugin | 桌面项 | 图标 |
|---|---|---|
| 20 | `thyme-term.desktop` → `xfce4-terminal` | 终（绿） |
| 21 | `thyme-kbd.desktop` → `kbd-toggle` | 键（蓝） |
| 22 | `thyme-file.desktop` → `thyme-files` | 文（黄） |
| 23 | `thyme-settings.desktop` → `thyme-settings` | 置（紫） |
| 24 | `thyme-ime.desktop` → `ime-toggle` | 英（红） |
| 25 | `thyme-cast.desktop` → `thyme-cast toggle` | 投（青） |
| 26 | `thyme-web.desktop` → `epiphany-browser` | 网（橙） |
| 27 | `thyme-allsettings.desktop` → `thyme-allsettings` | 全（灰） |

图标是 `deploy/make-icons.py` 用 Pillow 画的 128×128 圆角方块 + 白色汉字（思源黑体），
写进 `/usr/share/thyme/icons/a-*.png`，`.desktop` 里用**绝对路径**引用 —— 不依赖图标主题，换窗口管理器也不会变。

## 4. 开机顺序（有依赖，不能乱）

`/etc/thyme-boot.sh` 现在是 9 段：

1. 基本修正：`chown root:root /root`、`chmod 1777 /tmp /var/tmp`、写 `/etc/hosts`、`resize2fs /dev/sda35`
2. `wlan0` up + `wpa_supplicant`（5G 优先，失败退 2.4G）+ 静态 IP/路由/DNS
3. `sshd`（`mkdir /run/sshd` + 缺 key 时 `ssh-keygen -A`）
4. **`systemd-udevd --daemon` + `udevadm trigger --subsystem-match=input`** ← 必须在 X 之前，否则 libinput 认不到触摸屏
5. `desktop start`（Xorg :0 + `dbus-run-session -- desktop-session`）
6. `chronyd`（**无 RTC**，不校时 apt/HTTPS 全废）
7. `thyme-powersave run`
8. `thyme-powerkey start`（`/dev/input/event0` = `pm8941_pwrkey`）
9. `screen-guard`（等 `xprintidle` 可用再起）+ `thyme-svc run`

两个容易踩的点：

- `thyme-powerkey start` 会 fork 后台，但**继承 stdout**；在 SSH 里直接跑会一直挂着不返回。
  必须 `/usr/local/bin/thyme-powerkey start >/dev/null 2>&1 </dev/null`。
- `screen-guard` 需要 `DISPLAY=:0`，所以要先等 X 起来（脚本里用 30 次 `xprintidle` 探测兜住）。

## 5. 验收清单

```sh
desktop status        # Xorg :0 / xfwm4 / xfce4-panel / fcitx5 / screen-guard
thyme-cast status     # 运行中 + 6 位密码
curl -sI http://127.0.0.1:6080/vnc.html | head -1     # HTTP/1.1 200 OK
DISPLAY=:0 import -window root /tmp/desk.png          # 截屏看画面
DISPLAY=:0 xdotool search --onlyvisible --name . ...  # 看窗口是否真的 map
```

实测结果（本轮）：

- `desktop status` 五个进程全在，`xfce4-panel` 8 图标 + 时钟、壁纸、欢迎终端都在；
- `thyme-cast status` → `http://192.168.1.91:6080/vnc.html`，密码 474282，`vnc.html` 返回 200；
- `thyme-settings` 能开：显示页（亮度 2047/2047、90/60Hz、四向旋转）、网络、输入法、系统四页签。

## 6. 已知缺口

- **没有电池节点**：`/sys/class/power_supply` 只有 `tcpm-source-psy-*`（USB 供电），没有 `battery`，
  所以面板电量插件挂不上、欢迎页「电量」是空的。属内核侧电源驱动缺失，不是部署问题。
- **`thyme-svc` 里的 docker 巡检段**：rootfs 上没装 docker 时该段会静默跳过（`command -v dockerd` 判断），
  想恢复「会自我修复的容器服务器」要另装 dockerd 与两个容器。
- **虚拟键盘**：`xvkbd` 在 XFCE 下可用，但 `thyme-scale` 改字号后要重新 toggle 一次才按新字号弹出。

## HOME 必须是 /root（最容易复发的一个坑）

`desktop-session` 早期没有设 `HOME`，继承自 PID1，实际值是 `/`。后果是 xfce4-panel 读写的是 `/.config/xfce4`，而那套 8 个汉字图标的面板配置在 `/root/.config` 里 —— 面板会静默退回 XFCE 默认的六宫格（终端/文件/浏览器/搜索…），看起来像"图标部署失败"。

现已在 `desktop` 与 `desktop-session` 顶部加了 `export HOME=/root`。验收判据：

```sh
tr '\0' '\n' < /proc/$(pgrep -x xfce4-panel | head -1)/environ | grep HOME   # 必须是 HOME=/root
```

## 额外 apt 依赖

| 包 | 用途 | 不装会怎样 |
|---|---|---|
| `zenity` | 电源菜单 | 长按电源键无反应 |
| `dbus-x11` | 提供 `dbus-launch` | GTK 程序报 `Failed to execute child process "dbus-launch"` |
| `epiphany-browser` | 面板"网"按钮 | 点了没反应（根里原本一个浏览器都没有） |