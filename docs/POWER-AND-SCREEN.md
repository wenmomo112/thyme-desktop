# 电源与屏幕：只关屏，不冻系统

## 1. 需求

- 闲置一段时间后自动息屏（省电、防烧屏）
- **不清理内存、不停 CPU**：容器（snowluma、astrbot）、sshd、docker 全部保持活着
- 任意触摸/按键立即恢复

因此排除所有会让内核进休眠的手段：`systemctl suspend`、`echo mem > /sys/power/state`、`rtcwake`。这条路径在本机也不可用——**没有 RTC**，唤醒源不完整。

## 2. 两条通道

| 通道 | 写入 | 效果 |
|---|---|---|
| 背光 | `/sys/class/backlight/ae94000.dsi.0/brightness` ← 0 | 面板背光全灭（最省电） |
| DPMS | `DISPLAY=:0 xset dpms force off` | 显示控制器停扫，面板进入 off |

恢复时反序：`xset dpms force on` → 背光回写原值（2047）。

## 3. 实现

`/usr/local/bin/screen-guard`（配置 `/etc/thyme-screen.conf`）：

```sh
TIMEOUT=180            # 空闲秒数
BLANK_BRIGHTNESS=0     # 息屏背光值
```

循环每秒读 `DISPLAY=:0 xprintidle`（毫秒），跨过阈值就关，回到阈值内就开。`xprintidle` 来自 `xprintidle` 包（`x11-utils` 不含）。

选择 `xprintidle` 而不是 X 自带 saver 的原因：X 的 screen saver 需要客户端参与，且默认 600s 的 DPMS 计时器会和我们抢控制权；自己轮询最可控。

## 4. 实测

| 阶段 | 背光 | DPMS | 系统 |
|---|---|---|---|
| 空闲 12s（TIMEOUT=10） | 0 | Monitor is **Off** | Mem 1671/11409 MB，uptime 4041s 连续 |
| 一次输入 | 2047 | Monitor is **On** | 容器 2 个运行中 |

日志 `/tmp/screen-guard.log`：

```
14:06:45 息屏（空闲 143356ms），背光→0，DPMS off
14:06:59 唤醒，背光→2047
```

## 5. 为什么"点一下屏幕就亮"是天然的

`xprintidle` 读的是 X 的空闲计数器，任何输入事件都会重置它 —— 触摸（libinput）、按键（gpio-keys / pwrkey）都算。所以不需要额外配置唤醒源，也不需要 `xset s reset`。

## 6. 时间同步

板子**没有 RTC**，断电即丢时间。开机钩子第 6 段跑 `chronyd`，联网后自动校时，实测偏差 0.36ms。没有这一步，`apt`、HTTPS、容器证书会全部失败。

## 7. 可加但未做

- 背光渐变（0 → 2047 分 20 级，0.4 秒过渡），避免硬切刺眼
- 环境光自适应（本机 `cooling_device*` 有，但没有 ALS 节点）
- 抬手亮屏（需要 proximity/加速度计用户态，本机未接）
- 亮度滑杆 UI（tint2 需自定义 executer 脚本）


## 8. 电源键"按一下只闪一下就回来"的两个真实原因

现象：按一次电源键，屏幕黑一瞬立刻亮回，看起来像"没生效"。查下来是两个独立 bug 叠在一起。

**① 驱动重复上报 release，脚本把每一次抬起都当成一次结算**

`pm8941_pwrkey` 会重复上报 release 事件。早期 `thyme-powerkey` 的 `loop()` 里写的是：

```python
if value == 1:          # 按下
    pressed_at = time.time()
elif value == 0:        # 抬起 —— 每次抬起都直接结算
    held = time.time() - pressed_at
    ... toggle_screen()
```

于是一次物理按键产生 `off` + `on` 两条指令，屏幕只闪一下。日志证据（同一秒两行）：

```
18:31:36 短按 0.31s → 切屏
/var/log/thyme-screen.log: 18:31:36 off（背光 0）
                          18:31:36 on（背光 2047）
```

修法：加 `down` 状态机 + 0.4s 抖动窗口。

- `value == 1` 且当前未按下 → 置 `down`、记时间戳
- `value == 0` 且 `down` 为真 → 结算动作、清 `down`
- 没有配对按下的孤立 release → 直接丢弃

**② 投屏标志把自动熄屏永久挡死**

`screen-guard` 原来只要 `/run/thyme-cast-active` 存在就 `sleep 3; continue`，而这个标志是 desktop-session 起投屏时**无条件**创建的。于是即使没有任何 VNC 客户端连着，自动熄屏也永远不触发 —— `/var/log/thyme-screen.log` 里只有"启动"，从来没有"息屏"。

修法：`cast_busy()` —— 标志存在 **且** `ss -Htn state established` 里真有 `:5901` / `:6080` 连接，才算投屏中：

```sh
cast_busy() {
	[ -f /run/thyme-cast-active ] || return 1
	command -v ss >/dev/null 2>&1 || return 0
	ss -Htn state established 2>/dev/null | grep -q ':5901 ' && return 0
	ss -Htn state established 2>/dev/null | grep -q ':6080 ' && return 0
	return 1
}
```

实测：无客户端时 `TIMEOUT=10` 的守护在空闲 12.5s 后正常把背光写 0。

## 9. 长按电源键 → 电源菜单

`xfce4-session-logout` 在这套根上**不可用**：它要 `dbus-launch`，根里没有，弹出来的是 `Failed to execute child process "dbus-launch"` 而不是菜单；而且它真注销会把没有显示管理器的会话直接搞黑。

现方案 `thyme-powermenu`：`zenity --list` 四项（熄屏 / 亮屏、重启桌面、重启手机、关机），纯本地动作，不走 dbus。

两个坑：

1. 先 `apt install -y zenity dbus-x11`。缺 `dbus-launch` 时 GTK 程序会卡在 `Unable to acquire session bus`。
2. **zenity 4 的 GOption 不接受选项值里的非 ASCII**：`--column=操作` 直接报 `This option is not available. Please see --help for all possible usages.`。所有选项名/值必须 ASCII（`--column=item --hide-header`），中文只能放在行数据里。
