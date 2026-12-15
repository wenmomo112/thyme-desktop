# 电源键、熄屏与省电

这一页把三件原本"看起来是软件问题、其实各有各的坑"的事讲清楚：**按电源键为什么不熄屏**、
**熄屏之后该不该清内存**、**CPU 什么时候该降到单核**。全部脚本都在 `scripts/`，设备上落在 `/usr/local/bin`。

## 1. 电源键：硬件有，但没人"接"

真机的电源键是 PMIC 上的 `pm8941_pwrkey`，`/proc/bus/input/devices` 里能看到：

```
N: Name="pm8941_pwrkey"
H: Handlers=kbd event0
B: KEY=10000000000000 0        ← 只有 KEY_POWER(116) 一个键
```

它一直是"好的"：键值能上报，`evtest` 能看到 `EV_KEY KEY_POWER value 1/0`。
按住不熄屏的原因是**整条链路没有人做动作**：

| 环节 | 现状 |
|---|---|
| 内核 → input 子系统 | 正常，事件在 `event0` 上 |
| Xorg `libinput` | 把 `KEY_POWER` 映射成 `XF86PowerOff` keysym，但没人绑动作 |
| `xfce4-power-manager` | `power-button-action=0`，含义正是"什么都不做" |

所以补一个很小的守护就够了，不需要改桌面。

**`thyme-powerkey`**（python3，无第三方依赖）直接读 `event0` 的 `input_event`：

```c
struct input_event { struct timeval time(16B); uint16 type; uint16 code; int32 value; }  // 24 字节
```

- `type==EV_KEY && code==KEY_POWER`
- 按下记时刻，抬起算时长：
  - **< 2.0s → 短按**：`thyme-screen toggle`（熄屏/亮屏）
- **≥ 2.0s → 长按**：拉起自建 `thyme-powermenu`（zenity 五项：熄屏/亮屏、重启桌面、重启手机、重启到 Fastboot、关机；旧版 `xfce4-session-logout` 依赖 dbus-launch，已弃用）

> 2026-12-16 真机修复：本机没有 systemd，`/usr/sbin/reboot`、`/usr/sbin/poweroff` 是 `systemctl` 的软链，点了没反应。
> 菜单里的重启/关机/Fastboot 改为调用 `thyme-power`：直接走 `reboot(2)` syscall（arm64 `__NR_reboot=142`）+ `/proc/sysrq-trigger` 兜底；
> Fastboot 用 `LINUX_REBOOT_CMD_RESTART2` 的命令字 `"fastboot"`/`"bootloader"`（DT `pmic@0 pon@800` 的 `mode-fastboot=2`、`mode-bootloader=2`）。

按键在**抬起**时才判定，所以长按不会在按住过程中误触发；`pm8941` 不上报 autorepeat，也不需要处理 repeat。

自测不按真机键：`scripts/pk-selftest.py` 用 `/dev/uinput` 造一个同名的虚拟电源键，注入短按/长按，
验证 `off → on` 与电源菜单窗口都出现（日志见 `/var/log/thyme-powerkey.log`）。

```
$ thyme-powerkey status
运行中 pid 30715，设备 /dev/input/event0
$ thyme-powerkey log
2026-12-13 16:51:47 短按 0.20s → 切屏
2026-12-13 16:51:54 长按 2.5s → 电源菜单
```

## 2. 熄屏：只关背光和 DPMS，不动内存

`thyme-screen` 是唯一入口，`screen-guard`（空闲计时）和 `thyme-powerkey`（电源键）都只是它的调用者：

| 命令 | 做什么 |
|---|---|
| `thyme-screen off` | 背光写 0、`xset dpms force off`、置手动锁 `/run/thyme-screen-off`、**触发清理** |
| `thyme-screen off --auto` | 空闲自动熄屏用，不置锁（触摸可唤醒） |
| `thyme-screen on` | 恢复 `/run/thyme-brightness` 里的亮度、DPMS on、清锁 |
| `thyme-screen toggle` / `status` | 切换 / 查状态 |

两个状态互斥规则，都是踩过才知道要分开的：

- **手动熄屏（电源键）优先于投屏常亮**：正在投屏时按电源键，屏幕就该黑，不能被 `screen-guard` 的"投屏保持常亮"再拉起来。
- **手动熄屏不会被触摸唤醒**，只等下一次电源键；**空闲自动熄屏**则摸一下就亮。前者是手机语义，后者是电脑语义，混在一起会出现"刚一熄屏就被自己的手指亮回去"。

实测（投屏中、`timeout=180`）：

```
$ thyme-screen off
  1: 背光=0 状态=off
  2: 背光=0 状态=off
  3: 背光=0 状态=off      ← 看板一直在跑，但屏幕就是黑的
$ thyme-screen on
亮屏后 背光=2047 状态=on
```

## 3. 熄屏清理：只清"没有设为常驻"的图形任务

需求是手机式的：熄屏后把后台 App 收掉，省内存省电；但系统组件不能碰。所以分成三档：

**（1）内置保护**——窗口管理器、面板及其插件、`xfsettingsd`/`xfconfd`、通知、电源管理、输入法、虚拟键盘、
投屏服务（`x11vnc`/`websockify`）、本项目全部 `thyme-*` 脚本。

**（2）用户常驻名单** `/etc/thyme-resident.conf`，一行一个进程名，支持通配：

```
$ thyme-resident add bilibili      # 熄屏后不被清理
$ thyme-resident list              # 当前有哪些图形进程，* = 常驻
PID     常驻 进程
7305    *    xfce4-panel
7360         xfce4-terminal
$
$ thyme-resident dry               # 只看看"下次熄屏会清掉谁"
```

**（3）死会话遗留**——前几轮 X 会话退出后没被回收的进程（真机上曾经堆了 8 个 `fcitx5`、7 个 `xfce4-notifyd`、
3 个 `websockify`）。判定方式：**启动时间早于当前 `xfwm4`**（`/proc/<pid>/stat` 第 22 字段），
这类进程连内置保护都不再适用，直接清掉。一次实测清掉 22 个，内存与进程表立刻干净。

**硬保护**：`Xorg`、`systemd*`、`dbus-daemon`、`desktop-session`、`python3` 等永不参与清理。

清理的动作是「`SIGTERM` → 等 3 秒 → 仍活着 `SIGKILL`」，日志进 `/var/log/thyme-screen.log`：

```
2026-12-13 16:50:23 off（背光 0）
prune: 清理 1 个任务（常驻名单:  ）
```

### 三个把会话搞挂过的坑

1. **别把 `desktop-session` 当普通进程清掉**。它不是"一个 App"，是整会话的父进程；第一次写清理时漏了它，
   `SIGTERM` 下去 XFCE 整套（含 panel、fcitx5、xfwm4）跟着退出，屏幕上只剩 X 的纯黑背景。
   现在 `desktop-session`/`dbus-run-session`/`sh`/`dash`/`bash`/`python3` 都在硬保护名单里。
2. **dash 的 `case` 不认变量里的 `|`**：`BUILTIN='a|b|c'; case x in $BUILTIN)` **不会**按 `|` 分支，
   整个串被当成一个字面模式，白名单等于失效（表现为 `fcitx5`、`Xorg` 全都进了清理名单）。
   必须写成空格分隔 + `for p in $BUILTIN; do case "$x" in $p) ...`。
3. **函数里的 `continue` 不算循环控制**：`is_builtin "$base" && continue` 写在函数体内会出错/无效，
   要写成 `if is_builtin "$base"; then continue; fi`。

## 4. 省电：CPU 闲时只留一个核

`thyme-powersave` 读 `/proc/stat` 算忙闲比，按档位写 `/sys/devices/system/cpu/cpuN/online`：

| 忙 % | 在线核 |
|---|---|
| < 15% | 1（`cpu0`） |
| 15–40% | 2 |
| 40–70% | 4 |
| ≥ 70% | 8 |

采样 3 秒，**连续两次命中**且距上次变更 ≥ 15 秒才动手（避免抖）。两个强制项：

- 背光为 0（熄屏）→ 直接 1 核；
- `/run/thyme-cast-active` 存在（在投屏）→ 保底 4 核，编码需要算力。

手动档：`/run/thyme-powersave.mode` 里写 `1|2|4|8` 就锁定，写 `auto` 或删掉回到自动。

```
$ thyme-powersave status
在线核心 : 4/8  （0-3）
平均负载 : 0.57 0.53 0.64
当前频率 : 1.80 GHz  （策略 schedutil）
守护     : 运行中 pid=30530  模式=auto
$ thyme-powersave set 1 && thyme-powersave status   # 手动单核
在线核心 : 1/8  （0）
```

## 5. 开机怎么起

`/etc/thyme-boot.sh` 的第 9、10 段（幂等，重复跑不会起两份）：

```sh
# 9) 省电守护
pgrep -f "thyme-powersave run" >/dev/null || setsid thyme-powersave run >>/var/log/thyme-powersave.log 2>&1 </dev/null &

# 10) 电源键 + 空闲熄屏（等 X 就绪，最多 30 秒）
thyme-powerkey start
while [ $i -lt 30 ]; do DISPLAY=:0 xprintidle >/dev/null 2>&1 && break; i=$((i+1)); sleep 1; done
pgrep -f "[s]creen-guard" >/dev/null || DISPLAY=:0 setsid screen-guard >>/var/log/thyme-screen.log 2>&1 </dev/null &
```

## 6. 文件与配置一览

| 路径 | 作用 |
|---|---|
| `/usr/local/bin/thyme-powerkey` | 电源键守护（短按切屏 / 长按电源菜单），日志 `/var/log/thyme-powerkey.log` |
| `/usr/local/bin/thyme-screen` | 熄屏/亮屏唯一入口，日志 `/var/log/thyme-screen.log` |
| `/usr/local/bin/screen-guard` | 空闲计时，到点 `thyme-screen off --auto` |
| `/usr/local/bin/thyme-prune` | 清理非常驻图形任务，`--dry` 干跑 |
| `/usr/local/bin/thyme-resident` | 常驻名单管理，配置 `/etc/thyme-resident.conf` |
| `/usr/local/bin/thyme-powersave` | 核数调度，日志 `/var/log/thyme-powersave.log`、可选 `/etc/thyme-powersave.conf` |
| `/etc/thyme-screen.conf` | `TIMEOUT=180`、`BLANK_BRIGHTNESS=0` |
| `/run/thyme-screen-off` | 手动熄屏锁（电源键置位，`thyme-screen on` 清除） |
| `/run/thyme-cast-active` | 投屏中标志（保底 4 核、默认不自动熄屏） |
