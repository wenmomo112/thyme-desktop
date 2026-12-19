# deploy —— 一键把 XFCE 桌面铺到 rootfs

这一套就是手机 `/usr/local/bin` 上的**实际运行版本**，可以原样搬到任何一个空 rootfs。

## 目录

```
deploy/
├── install-desktop.sh      # 主安装器：脚本 / 桌面项 / 图标 / xfconf / xorg.conf / 壁纸
├── fix-panel-locale.sh     # 面板 launcher 目录 + 中文 locale + 图标缓存
├── fix-panel-xml.py        # 把 xfce4-panel.xml 的 items 写回 thyme-*.desktop
├── make-icons.py           # 生成 8 枚彩色圆角汉字图标（需要 Pillow + Noto CJK）
├── thyme-boot.sh           # 开机钩子 9 段（udev 排在 X 之前）
├── init                    # 自定义 PID1：挂载/getty/串口/网络钩子/sshd；密码经 THYME_ROOT_PASSWORD 注入
├── xorg.conf               # modesetting + libinput，1080x2340
├── bin/                    # 23 个可执行脚本
├── applications/           # thyme-*.desktop
├── icons/                  # 原包 5 枚 + a-*.png 彩色图标
├── xfconf/                 # 5 份 xfce 配置（母本）
└── assets/wall.jpg         # 壁纸（1080x2340）
```

## bin/ 里有什么

| 脚本 | 作用 |
|---|---|
| `desktop` | 会话总控：`start/stop/restart/status`，起 Xorg :0 再 `dbus-run-session -- desktop-session` |
| `desktop-session` | XFCE 启动序列：xfwm4 → thyme-orient → 壁纸 → xfsettingsd → fcitx5 → 面板/电源管理 → screen-guard → thyme-cast → 欢迎终端 |
| `desktop-welcome` | 开机终端欢迎面板（内核/内存/无线/地址/常用命令） |
| `thyme-orient` | 屏幕方向 + 触摸矩阵同步 |
| `thyme-scale` | 界面字号/密度四档（0~3），改 GTK、xsettings、面板高度、终端字体 |
| `thyme-cast` | 投屏：x11vnc(5901, 仅 127.0.0.1) + websockify(6080) + noVNC |
| `screen-guard` | 空闲熄屏（背光归零 + DPMS off），投屏中不息屏 |
| `thyme-powerkey` | 电源键：短按熄屏/亮屏，长按弹 XFCE 电源菜单 |
| `thyme-powersave` | 低负载降核省电（投屏时保底 4 核） |
| `thyme-settings` | GTK3 设置中心（显示/网络/输入法/系统） |
| `thyme-allsettings` | 「全部设置」入口 |
| `thyme-hw` / `thyme-sysinfo` | 硬件巡检 / 系统信息 |
| `thyme-taskman` | 图形任务管理器 |
| `thyme-files` | 文件管理入口 |
| `ime-toggle` / `kbd-toggle` | 中英切换 / xvkbd 虚拟键盘开合 |
| `thyme-screen` / `thyme-resident` / `thyme-svc` | 屏幕、常驻进程、服务巡检 |

## 三步装完

```sh
sh deploy/install-desktop.sh          # 1. 拷文件
sh deploy/fix-panel-locale.sh         # 2. launcher 目录 + zh_CN.UTF-8 + fc-cache
python3 deploy/fix-panel-xml.py       # 3. 面板 items 写回 thyme-*.desktop
install -m755 deploy/thyme-boot.sh /etc/thyme-boot.sh
desktop start
```

依赖见仓库 README §7；`install-desktop.sh` 只做拷贝，不装包。

## 注意

- `fix-panel-xml.py` 必须在**会话停掉时**改 xml（运行中的 xfconfd 会覆盖文件），
  所以正确顺序是 `desktop stop` → 改 xml → `desktop start`。
- `x11vnc` 用 `-listen 127.0.0.1` 而不是 `-localhost`：本系统 `/etc/hosts` 曾为空，
  `localhost` 只解析到 `::1`，绑 IPv6 会直接失败。
- 图标一律用绝对路径（`/usr/share/thyme/icons/...`），不依赖图标主题。
