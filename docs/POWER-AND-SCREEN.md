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
