# thyme 状态总览（2026-12-16 对齐）

> 口径：以真机实测为准。本文件最后更新于 2026-12-16 03:10（CST），
> 这一轮在 COM5 串口与 `ssh root@192.168.1.91` 可用后，把 12-16 上午的改动部署到手机并做了复核。

## 1. 2026-12-16 真机复核（COM5 / SSH）

真机状态：`thyme`，内核 `7.2.0-rc5-sm8250-modem`，rootfs 为 `/dev/sda35`（222G ext4），
开机后 WiFi（`wen-5G`）、`sshd`、串口（CDC-ACM `THYMEDBG01` → COM5）、Xorg/XFCE 正常。
部署前备份在手机 `/root/bk/pre-20261216/`（`usr-local-bin.tgz`、`xfce4-config.tgz`、`X11/`、`thyme-boot.sh`）。

### 1.1 部署并验证通过的改动

| 项 | 结果 |
|---|---|
| `/usr/local/bin/thyme-svc` | 旧文件最后一行是 `esac\r`（带 CR），dash 报 `Syntax error: newline unexpected (expecting ")")`，**守护从开机起就没在跑**（日志反复报错）。换成修复版（LF、Docker 可选）后：`sh -n` 通过，`thyme-svc run` 进程常驻（pid 5815 起），`thyme-svc once` 返回 0，日志出现 `守护启动`，不再有新的报错 |
| `/usr/local/bin/desktop-welcome` | 改成遍历 `power_supply` 取第一个带 `capacity` 的节点；真机当前没有该节点，输出 `电量 : ?%  温度 29C`（不再出现空值） |
| `/usr/local/bin/thyme-sysinfo` | 输出 `温度 29 C   电池 ?% 未知`，不再用 `head -1` 取空串 |
| `/usr/local/bin/thyme-hw` | 已按最新状态改写（见下表输出）；电池改为明确报「没有可用的电池 power_supply 节点」 |
| `/usr/local/bin/thyme-battery`（新） | `thyme-battery -t` → `电池: 未找到 power_supply 节点`（真机确实没有 `capacity` 节点） |
| `/root/vib` | 重做根后丢失；用 `scripts/vib.c` 在手机上 `gcc -O2 -o /root/vib vib.c -lm` 重编。实测：CHIPID=0x97；`0x42` RTP 灌样期间 `SYSST=0x10`、`SYSCTRL=0x42`（与 12-14 工作日志一致）；`/root/vib 170 60 80` 返回 0 |

### 1.2 `thyme-hw` 真机输出（2026-12-16 19:05 UTC）

```
--- 音频 ---        [不可用] 只有 Loopback 声卡
--- 振动 ---        [可用] 用户态工具 /root/vib（AW8697 RTP）
--- 传感器 ---      [不可用] 只有 PMIC 的 ADC（3 个），没有加速度/光线/磁力计
--- 摄像头 ---      [部分] sensor 驱动已绑定: s5khmx s5k3t2 ov13b10；
                    但 camss/VFE 起流失败（camcc 时钟为 0，STREAMON Broken pipe），当前无拍照能力
--- 移动网络 ---    [不可用] 无 WWAN 设备
--- 其他 ---        输入设备: pm8941_pwrkey pm8941_resin gpio-keys fts
                    背光 ae94000.dsi.0；温度 29C；WiFi wen-5G；视频硬解 qcom-iris
                    电池: [不可用] 没有可用的电池 power_supply 节点（pm8150b-battery 驱动未绑定）
```

### 1.3 真机新确认的事实 / 纠正

- **电量/充电不是“取值写错”这么简单**：`/sys/class/power_supply/` 只有 `tcpm-source-psy-c440000.spmi:pmic@2:typec@1500`，没有 `capacity`；
  `/sys/bus/platform/drivers/pm8150b-battery/` 只有 `bind/uevent/module`，**没有绑定任何设备**；`/sys/bus/platform/devices/battery` 的 compatible 是 `simple-battery`（不是电量计）。所以当前内核下电量/充电状态**根本读不到**，需要在 DT/驱动层补充电器与电量计节点（见 `docs/KERNEL-NEXT.md`）。
- **`thyme-svc` 的 20s 巡检此前失效**，不只是 Docker 空拉的问题；已修复并验证。
- **振动工具 `/root/vib` 原本丢失**（重做根时没带过去）；已重编恢复并验证。
- **面板真机确实是 8 个 launcher + 时钟**（`launcher-20..27`：term/kbd/file/settings/ime/cast/web/allsettings；`/root/.config/xfce4/panel` 里没有 launcher-28）；没有 systemload、没有 power-manager 插件。
  仓库 `xfconf/xfce4-panel.xml` 与 8 个 `.desktop` 已按真机覆盖；`icons/a-*.png` 取自真机 `/usr/share/thyme/icons/`。
- **仓库脚本与真机分叉**：真机的 `desktop`（`dbus-run-session` 起会话）、`kbd-toggle`（读 `/etc/thyme-kbd-font`）、`thyme-allsettings`（`GDK_DPI_SCALE=0.72`）、`thyme-cast`（`-listen 127.0.0.1`、`-noxrecord`…）、`screen-guard`、`thyme-powerkey` 与仓库旧版不同；本轮已全部按真机版本对齐，并补上真机存在的 `thyme-files`。
- 音频、相机、传感器、移动网络状态与 12-14 日志一致（见上表），没有新的突破。

## 2. 已可用（真机实测过）

| 能力 | 状态 | 备注 |
|---|---|---|
| 启动 | 可用 | `boot_a` = `boot-wifi.img`（MD5 `F85B046C5309C1D36CDA1A4E9CB9754E`）；根 `/dev/sda35`；启动菜单**选第 2 项** Ubuntu（sda35） |
| 显示 / 背光 / 触控 | 可用 | 1080×2340@90Hz，背光 `ae94000.dsi.0`（max 2047），libinput 1:1（udev 常驻） |
| 桌面 | 可用 | Xorg modesetting + XFCE 4.18 + fcitx5 拼音 + xvkbd；面板 8 launcher + 时钟 |
| 浏览器 / 文件 | 可用 | epiphany-browser；thyme-files（pcmanfm） |
| 投屏 | 可用 | x11vnc `:5901`（127.0.0.1）+ websockify `:6080` + noVNC |
| 电源键 / 长按菜单 | 可用 | 短按切屏、长按 `thyme-powermenu`（zenity 四项） |
| 自动熄屏 / 省电 | 可用 | 背光 + DPMS；`thyme-powersave` |
| WiFi / SSH / 串口 | 可用 | 静态 IP 192.168.1.91/24；sshd；COM5 root shell（CDC-ACM，免密） |
| 服务巡检 | 可用（本轮修） | `thyme-svc` 修复后常驻，`once` 返回 0 |
| 时间同步 | 可用 | 无 RTC，开机 chronyd 校时 |
| 振动 | 可用（本轮恢复） | `/root/vib` 重编，寄存器验证通过 |
| 视频硬解 | 可用 | qcom-iris（`/dev/video0,1`） |
| 温度 | 可用 | thermal_zone 读数，29C |

## 3. 仍有缺口（按影响排序）

| # | 缺口 | 现在到哪了 | 性质 |
|---|---|---|---|
| 1 | **音频** | 只有 Loopback 声卡；CS35L41×2、wcd938x 已 probe 但 rxmacro/txmacro soundwire deferred probe | 内核 DT + ASoC machine driver + UCM |
| 2 | **相机** | 三颗 sensor 驱动已 bind（thyme-hw 实测列出 s5khmx/s5k3t2/ov13b10），但 camss/VFE 起流失败、camcc 时钟为 0 | camss DT → 重编 boot；用户态 libcamera/cam |
| 3 | **电池 / 充电状态** | `power_supply` 只有 tcpm source；`pm8150b-battery` 驱动未绑定、无 `capacity` 节点 | 内核 DT/驱动层补充电器/电量计节点；脚本只能降级显示 `?` |
| 4 | **蜂窝 / SIM** | 内核配置齐、固件已搬 `/lib/firmware`，PIL 固件 `-22` 卡在 SCM/TZ；esoc 路线未试；ModemManager/libqmi 未装 | 内核/固件 + 用户态 |
| 5 | **传感器** | iio 只有 PMIC ADC | 设备树补 sensor 总线与节点 |
| 6 | **锁屏与安全** | 无锁屏、无加密；USB 插上即免密 root shell | 用户态锁屏；init gadget 包装成登录或关闭 |
| 7 | **手机形态 UI** | XFCE 桌面：无手势、通知中心、最近任务、应用抽屉 | Wayland 合成器（Phosh 类）或自建手势层 |
| 8 | **容器服务** | 12-14 重做根后 AstrBot/SnowLuma 不存在，docker/podman 未装；`thyme-svc` 已改为检测到 docker 才管 | 要恢复 QQ 栈需重新安装 |
| 9 | **systemd / OTA / 自动进系统** | 服务靠 shell 守护 + 20s 轮询；每次重启手动选第 2 项 | 未做 |
| 10 | **输入法覆盖** | fcitx5 只覆盖 GTK/Qt；无 XIM；软键盘 xvkbd | `fcitx5-frontend-xim` 或转 Wayland |
| 11 | **USB 存储** | `g_mass_storage` probe -22；只有 CDC-ACM 串口 | 未做 |
| 12 | **完整备份 / 可复现构建** | 导出包只有 37MB cust-root 配置快照（缺脚本/内核树）；本轮已把缺失脚本补进仓库，手机 `/root/bk/pre-20261216/` 有本轮备份 | 全量 rootfs 与内核树需另行备份（`docs/BACKUP.md`） |

## 4. 包内已知不一致（已处理）

- `xfconf/xfce4-panel.xml` 原先是 9 启动器 + systemload + power-manager 插件的旧稿，与真机（8 launcher + 时钟）不符。**已用真机文件覆盖**，并把 8 个 launcher 的 `.desktop` 与 8 个 `a-*.png` 图标收进仓库（`icons/`）。
- `desktop`、`kbd-toggle`、`thyme-allsettings`、`thyme-cast`、`screen-guard`、`thyme-powerkey` 原来与真机版不同，**已按真机版同步**。
- 终版截图里的空电量不是显示层唯一问题，根因是内核没有暴露电池节点（见 1.3）。

## 5. 屏幕键盘与电源菜单修复（2026-12-16 真机验证）

### 5.1 屏幕键盘（xvkbd）

用户反馈「不能正常使用、不能自适应窗口」，真机定位到 4 个问题：

1. **按键无效**：`xfconf-query -c xfwm4 -p /general/focus_hint` 为 `false`，xfwm4 不理会 xvkbd 的 `Client accepts input: False`，点键盘会把焦点抢到 xvkbd 自己身上，XTEST 按键全丢。
   已设 `/general/focus_hint=true` 并 `xfwm4 --replace`（真机验证：xev 焦点保持、收到 `KeyPress Shift_L`、`KeyPress space` 等事件）。仓库 `xfconf/xfwm4.xml` 已同步为 `true`；`thyme-kbd` 启动时也会检查并必要时替换 xfwm4。
2. **键盘被裁切**：xfwm4 边框为左 12 / 上 58 / 右 12 / 下 12；xdotool 读到的 xvkbd 客户端 1080×400 在 x=12 → frame 宽 1104 超出 1080 屏，右侧 24px 被切掉。新 `thyme-kbd` 把 frame 设为 `1080×470 @ (0,1774)`（client 1056×400，底部 2244 = 面板上沿）。
3. **窗口不缩**：弹出键盘时把当前焦点窗口缩到键盘上方，收起还原；支持原为最大化状态的窗口（先 `wmctrl -b remove,maximized_*`，收起时还原并重新最大化）。真机实测：xev 窗口 frame 100,100 624×370 → 适配 → 收起还原，`kbd3.png` 截图显示终端贴齐键盘上沿。
4. **终端本身超屏宽**：旧 `desktop-session` 用 `--geometry=104x27` 生成 1889×1163 的终端（屏宽 1080）→ 改为 `--maximize`（面板「终」的 `thyme-term.desktop` 同步 `--maximize`）。终端现在最大化 1080×2195，键盘弹出后 1043×1679（VTE 按字符格向上取整），在键盘上方。

新增/改动：`scripts/thyme-kbd`（Python，状态存 `/run/thyme-kbd.state`，watcher 每 0.35s 跟随焦点并置顶键盘）、`scripts/kbd-toggle`（改为调用 `thyme-kbd toggle`）、`scripts/desktop-session`、`scripts/thyme-term.desktop`。依赖新增 `x11-utils`（xprop/xwininfo）、`wmctrl`。

### 5.2 电源菜单

- **根因**：`/usr/sbin/reboot`、`/usr/sbin/poweroff` 都是 `../bin/systemctl` 的软链，本机 PID1 是自建 init、没有 systemd → 点击菜单项后命令失败，无任何效果。
- **修复**：新增 `scripts/thyme-power`（Python）：
  - `reboot`：`sync` → `reboot(2)` syscall（arm64 `__NR_reboot=142`，LINUX_REBOOT_CMD_RESTART）；失败退 `/proc/sysrq-trigger` 写 `b`。
  - `poweroff`：同上，`CMD_POWER_OFF`；失败退 sysrq `o`。
  - `fastboot`：`RESTART2` 命令字 `"fastboot"`（失败再试 `"bootloader"`，再不行退 sysrq `b`）；DT 的 `pmic@0 pon@800`（qcom,pm8998-pon）带 `mode-fastboot=2`、`mode-bootloader=2`、`mode-recovery=1`。
  - `test`：用非法 cmd 探测 syscall，真机返回 `ret=-1 errno=22`（EINVAL），证明 syscall 号 142 有效。
- **菜单**：`thyme-powermenu` 五项——「熄屏 / 亮屏」「重启桌面」「重启手机」「重启到 Fastboot」「关机」；后三项调用 `thyme-power`。真机验证菜单渲染 5 项；用 xdotool 点 OK 执行第一项：背光 2047→0、`/run/thyme-screen-off` 生成，`thyme-screen on` 恢复 2047。
- **真机验证（2026-12-16 03:43–03:52 CST）**：
  - `thyme-power fastboot` → 手机进入 Fastboot；PC 上 `fastboot devices` 返回 `461c1f3f	fastboot`；PC 上 `fastboot reboot` 后系统回到桌面（`uptime 0 min`）。
  - `thyme-power reboot` → 设备重启，SSH 断开后重新可用，`uptime` 归零。
  - `thyme-power poweroff` → 触发后 ping/SSH 全部断开，确认设备关机（重新开机需要按电源键）。
  - 说明：`fastboot` 能进说明 qcom-pon 的 `mode-fastboot` 重启模式生效；普通重启/关机分别走 `CMD_RESTART`/`CMD_POWER_OFF`。

## 6. 触控 UI 放大（2026-12-16 真机验证）

用户反馈「桌面各选项太小，不适合手机触控」后：

- **发现设置中心根本起不来**：重做根后缺 `python3-gi` / `gir1.2-gtk-3.0`，`thyme-settings` 报 `ModuleNotFoundError: No module named 'gi'`。已 apt 安装，现可启动。
- **默认档切到 3（超大）**：`thyme-scale 3` → GTK 22pt、标题 24pt、时钟 26pt、键盘 48px、面板 108px。修了 `thyme-scale` 的一个真 bug：档 3 面板 132px 超出 xfce4-panel 的 size 上限（128），日志 `value "132" is invalid or out of range` → 面板退成 48px；而 120px 时 8 个 launcher + 时钟总宽超 1080 被截断（「20:1」）。改成 108px 后 8 图标 + 完整时钟 `20:28`。
- **`thyme-settings` 放大**：CSS 字号 22→30px、tab 字号 34px + min-height 72px、按钮 min-height 88→128px、标题 48px、label.big 40px、entry 104px；窗口 1052×2060；修复 `load_state()` 在亮度 0/恢复竞态时经 `value-changed` 把 `/run/thyme-brightness` 写 0 导致屏幕黑掉的 bug（`_loading` 守卫）。
- **`thyme-allsettings` 重写**：不再打开原 xfce4-settings-manager（22pt 下标签截断、字号小）；新的是 GTK3 大按钮两列网格（11 项，按钮 150px 高，名称 34px / 说明 22px），逐项启动 XFCE 对话框；其中显示/窗口管理器/微调/通知/会话启动/终端首选项这些最小宽度超屏的对话框用 `GDK_DPI_SCALE` 单独缩放至 ≤~1060px。删除无 CLI 入口的面板设置项，以及会把最小宽度顶到 1642px 的 thunar-settings。
- **文件管理器**：旧 `thyme-files` exec 的 pcmanfm 在真机重做根后没安装（只有 thunar）。Thunar 因 root 警告条把最小宽度顶到 1517px（超 1080 屏）且不能缩小；改回头装 `pcmanfm`：libfm 配置 `single_click=1`、`big_icon_size=96`、`small_icon_size=64`，pcmanfm `side_pane_mode=hidden;places`，启动后 `wmctrl` 最大化 → 实测 1080×2183、96px 大图标、单一单击、无侧栏（截图 `pc3.png`）。
- **重启竞态**：`thyme-svc` 的 20s 巡检会在 `desktop restart` 的 X 空窗里再起一个 start（真机出现过两个 dbus-run-session/xfce4-panel/fcitx5）。`desktop` 用 `flock /tmp/thyme-desktop.lock` 串行化，且 `nohup ... 9>&-` 不把锁 fd 继承给长驻子进程；`thyme-svc ensure_desktop` 用 `flock -n` 重试，手动重启期间跳过。
- 真机验证：`thyme-settings` 截图（`ts7.png`）tab 与按钮显著变大；`thyme-allsettings` 截图（`as4.png`）大按钮两列正常；`thyme-files` pcmanfm 截图（`pc3.png`）大图标无侧栏；面板 108px、时钟完整；亮度 2047/2047 保持。

## 7. 屏幕键盘改成手机输入法模式（2026-12-17 真机验证）

- 选用 GitHub 项目 **onboard-osk/onboard**（Ubuntu 24.04 源内 `onboard 1.4.1-5ubuntu6`，GTK3/X11）：内置 **Phone 布局**（4 行大键 qwerty + 12!@ 数字符号 + 退格/回车/空格/emoji 切换），比 xvkbd 的 10 列桌面键盘更像手机输入法。
- 安装 `onboard`、`gir1.2-atspi-2.0`、`at-spi2-core`；`thyme-kbd` 改为 `onboard -l Phone -s 1080x430 -x 0 -y 1802`（面板上沿=2232），贴底满宽 1080、无边框。
- **Onboard 1.4.1 段错误修复**：默认 `org.onboard.keyboard touch-input=multi` + `input-event-source=XInput`，在本机 fts 触摸屏上进入主循环后反复 configure 再 `Segmentation fault`（退出码 139）。在 `thyme-kbd show()` 里强制 `gsettings set org.onboard.keyboard touch-input none`、`input-event-source GTK`、`key-synth XTest` 后稳定运行（`timeout 6 onboard` 返回 124=存活；xev 收 `a` 的 KeyPress/KeyRelease 且焦点仍留在目标窗口）。
- 中文输入：fcitx5 拼音在 Onboard 的 XTest 按键下正常弹候选条（截图 `ob_ime.png`、`ob2.png` 中 `n i` 后候选条 1.你看 2.你可 3.囊括 4.那块 5.宁可… 显示在键盘上方）。
- 自适应：`kbd-toggle` → `thyme-kbd toggle` 保持原逻辑——弹出时焦点窗口缩到键盘上方（终端 1031×1676，frame 顶 0 到 1802），收起时恢复最大化 1080×2183；watcher 每 0.35s 跟随焦点并置顶 Onboard；截图 `ob2.png` 验证。
- 其他：`thyme-kbd` 增加 `ensure_session_env()`（从 fcitx5/xfwm4 进程环境补 DBUS 地址，SSH 下也能启动 Onboard）；hide 用 `pkill -x onboard`。
- 遗留：Onboard 的 emoji/符号页未逐页验证；xvkbd 保留未删，作为回退。

## 8. 仍未上真机验证

- `thyme-battery` 在有电池节点时的弹窗/`-t` 正常路径（真机当前无 battery `power_supply` 节点）。
- 锁屏、init 的 USB root shell 收口未做。
- 音频 / 相机 / 电池 DT / 蜂窝 / 传感器内核工作未做。
