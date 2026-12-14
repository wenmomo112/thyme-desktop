# 桌面栈：为什么从 openbox 换成 XFCE，以及怎么投屏

这一篇记录第二阶段的两件事：**把「手搓的 openbox+tint2」换成成熟的 XFCE 组件**，
以及**做一个真正能用的投屏**（电脑浏览器里看到真机画面、能把触摸/点击回灌给手机）。

---

## 1. 换栈的原因

第一版桌面是用 `openbox + tint2 + 一堆自写脚本` 拼出来的：能跑，但「不完整」——
没有设置入口，改 WiFi、亮度、键盘、旋转都要开终端敲命令；没有文件管理器；
输入法只有键盘图标，没有中英切换按钮。自写脚本越堆越多，反而不如直接装成熟的桌面。

所以第二阶段直接装 **XFCE 4.18**（Ubuntu noble 官方 arm64 包，一次 `apt install` 就有）：

```sh
apt-get install -y --no-install-recommends \
  xfce4-session xfwm4 xfce4-panel xfce4-settings xfce4-power-manager \
  xfce4-power-manager-plugins xfce4-appfinder xfce4-terminal \
  thunar thunar-volman tumbler exo-utils
```

拿到的能力（都是上游维护的，不用手搓）：

| 需求 | XFCE 提供 |
|---|---|
| 设置入口 | `xfce4-settings-manager`（面板「全部设置」图标）→ 显示、键盘、外观、鼠标/触摸、电源、窗口管理器 |
| 屏幕旋转 | 设置管理器里的「显示」，或保留我们的 `thyme-orient`（同时改 libinput 触摸矩阵） |
| 窗口与字体大小 | `thyme-scale` 0~3 四档，一次改 xsettings 字体 + 面板高度 + 时钟字号 + 键盘字号 |
| 文件管理器 | `thunar`，单击打开、图标视图、缩略图 |
| 网络 | 这台机器没有 NetworkManager（WiFi 走 `wpa_supplicant`），所以保留自写的「网络」页：扫描/连接/断开/静态 IP |
| 电池 | `xfce4-power-manager` 面板插件（电流、充电、百分比） |

`xfconf` 的四个通道都以 XML 落在 `/root/.config/xfce4/xfconf/xfce-perchannel-xml/`，
仓库里 `xfconf/` 就是母本，可直接覆盖回去：

```
xfconf/xsettings.xml        主题 Adwaita + 暗色、字号、DPI、输入法模块 fcitx
xfconf/xfwm4.xml            窗口主题 Default-xhdpi、标题字号 16、按钮布局 |C（只留关闭）
xfconf/thunar.xml           单击打开、文件夹优先、缩略图
xfconf/xfce4-power-manager.xml  DPMS 全关（息屏交给 screen-guard）、电池图标常显
xfconf/xfce4-panel.xml      底部 96px 面板：8 个启动器 + 时钟 + 电量
```

> 踩过的坑：**直接覆盖 XML 会被 xfconfd 的缓存写回**。
> 正确顺序是「先杀 xfconfd（让它把旧值刷盘）→ 再写文件 → 再整会话重启」；
> 否则你看到的永远是 `plugin-ids = 1,2,3`（见 `scripts/` 里 `session-restart.sh` 的顺序注释）。
> 另一个坑：一个 launcher 插件里塞 7 个入口，面板只会显示第一个 + 一个下拉箭头；
> 手机上要 8 个都露出来，必须**每个入口一个 launcher 插件**。

### 面板布局（1080 × 2340 竖屏，96px 高）

```
[终] [键] [文] [设置] [中英] [网] [投屏] [全部设置]   18:00   电量
```

- `Terminal` 终端 · `键盘` 虚拟键盘开关 · `文` Thunar 文件 · `设置` 自写设置中心（WiFi/亮度/旋转/输入法）
- `中英` 一键切 fcitx5 中/英（`fcitx5-remote -t`）
- `网` 浏览器 · `投屏` 投屏开关 · `全部设置` XFCE 设置管理器

会话入口是 `scripts/desktop-session`：`xfwm4 → xfsettingsd → fcitx5 → xfce4-panel → 息屏守护 → 投屏`，
没有用 `xfce4-session` 靠自动保存/恢复干活，避免每次开机被会话状态牵着走。

---

## 2. 投屏：协议选型

先说**来源那套用的是什么**。这台手机里早先跑的「远程桌面」是 SnowLuma 容器里的
`xvfb + x11vnc + fluxbox + noVNC`，协议栈是：

```
浏览器  ──WebSocket──▶  websockify  ──TCP/RFB──▶  x11vnc  ──X11──▶  X server
```

也就是 **RFB（VNC 协议）+ WebSocket 桥接 + noVNC 前端**。这几乎是 Linux 上最成熟的
「网页里看桌面」组合，优点是零客户端安装、鼠标/键盘/触摸都能回传。

其它协议在这台机器上的可行性：

| 协议 | 结论 |
|---|---|
| **RFB/VNC** | ✅ 选它。`x11vnc` 直接抓真实 `:0`（不是 xvfb 虚拟屏），服务端在 apt 里就有 |
| WebSocket+noVNC | ✅ 选它。浏览器直接看，手机端不用装 viewer |
| Miracast（Wi-Fi Display） | ❌ 需要内核 WFD 驱动 + wpa_supplicant 的 Wi-Fi Display 支持，这条主线内核没有 |
| RDP（xrdp） | ⚠️ 可以装，但要独立 Xorg 会话，会和现成桌面抢 `:0`，收益不大 |
| scrcpy | ❌ 那是 Android/adb 的通道，这里 `:0` 是纯 X11，用不上 |

所以实现就是「把这套栈从容器里搬到系统层」：

```sh
x11vnc -display :0 -rfbport 5901 -localhost -rfbauth ~/.thyme-cast.pass \
       -forever -shared -repeat -wait 20 -defer 20 -speeds lan
websockify --web /usr/share/novnc 6080 127.0.0.1:5901
```

- `-localhost`：RFB 只监听回环，外部一律走 6080 的 WebSocket，少开一个口子
- `-repeat`：画面重复变化也推（滑屏、视频不糊）
- `-wait 20 -defer 20`：1080×2340 全屏编码时压一下 CPU（Adreno 那边还要画桌面）
- 6 位数字口令存在 `~/.thyme-cast.pass`（`x11vnc -storepasswd` 生成的 DES 混淆文件），
  明文只在 `~/.thyme-cast.pin` 里给本机 root 看

`scripts/thyme-cast` 提供 `start/stop/toggle/status/pin/url`，投屏开着的时候
会 `touch /run/thyme-cast-active`，`screen-guard` 看到这个标志就**不自动息屏**（但内存、CPU、容器照常跑）。

### 用起来

1. 手机面板点「投屏」（或 `thyme-cast start`），命令行会打印地址和 6 位密码；
2. 电脑浏览器打开 `http://<手机IP>:6080/vnc.html`（`vnc_lite.html` 支持 `?password=` 免输入）；
3. 画面即真机 `:0`，点击等于手指点击，键盘输入会进 fcitx5 走拼音。

> 性能参考：Wi-Fi 5GHz 下 1080×2340 全屏 ≈ 8~12 fps，滑屏跟手，看文字/操作够用；
> 真要高帧率，可把 `PORT_RFB` 换成本机 viewer（Remmina/TigerVNC）直连 `5901`（需把 `-localhost` 去掉）。

---

## 3. 顺带补齐的三件事

| 问题 | 处理 |
|---|---|
| 没设置入口 | 面板「设置」= 自写中心（WiFi/亮度/旋转/输入法/息屏），「全部设置」= XFCE 全量设置 |
| 没有中英切换 | 面板「中英」+ 输入法页大按钮，都是 `fcitx5-remote -t`；输入法页还能切拼音/关输入法/重载 |
| 没有文件系统 | `thunar`（`Install?` 无），桌面项 `thyme-file.desktop → thunar`，单击打开 |
| 超时息屏 | `screen-guard`：空闲 N 秒背光归零 + `xset dpms force off`，**不杀进程、不清内存**，触摸即恢复用户亮度 |

搜狗输入法的情况：官方 Linux 包只发 amd64（且基于 fcitx4），这台是 arm64 + fcitx5，
装上去会和现有输入法框架打架；所以中文输入继续用 `fcitx5-pinyin`（apt 里的 arm64 原生包），
中英切换用面板按钮解决。若之后要试搜狗，建议单独装 fcitx4 并存而不是替换框架。

> 已知小瑕疵：`xfce4-settings-manager` 是固定网格，18pt 字号下部分标签会截断（入口可点），需要更整齐可临时把字号降到 14 档。


## HOME 必须是 /root（面板图标"消失"的真因）

`desktop-session` 早期没有设 `HOME`，继承自 PID1，实际值是 `/`。结果是 xfce4-panel 读写的是 `/.config/xfce4`，而那套 8 个汉字图标的面板配置在 `/root/.config/xfce4` 里 —— 面板静默退回 XFCE 默认六宫格（终端/文件/浏览器/搜索），看起来像"图标部署失败"。

已在 `desktop` 与 `desktop-session` 顶部加 `export HOME=/root`。验收：

```sh
tr '\0' '\n' < /proc/$(pgrep -x xfce4-panel | head -1)/environ | grep HOME   # 期望 HOME=/root
```

同一轮还发现：投屏常亮的判据也要改（见 `docs/POWER-AND-SCREEN.md` 第 8 节），`/run/thyme-cast-active` 存在不等于有人在看。

## 额外 apt 依赖

| 包 | 用途 | 不装会怎样 |
|---|---|---|
| `zenity` | 电源菜单 | 长按电源键没有菜单 |
| `dbus-x11` | 提供 `dbus-launch` | GTK 程序报 `Failed to execute child process dbus-launch` |
| `epiphany-browser` | 面板「网」按钮 | 点了没反应（这套根原本一个浏览器都没有） |
