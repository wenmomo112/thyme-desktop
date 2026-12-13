# 触控排查全过程：为什么指针"跟手但不对"

> 这条链路的结论只有一句话：**触屏只上报 `ABS_MT_*`、不上报 `ABS_X/ABS_Y`，evdev 就会把它降级成"绝对触控板"做差分**。解决办法不是改驱动，而是把 udev 跑起来、让 libinput 接管。

## 1. 症状

- 手指在屏幕上滑动 → 指针会动，但位移方向和距离和手指无关，像在拖一个带加速度的鼠标
- 手指点某处 → 指针不会停在该处，位置是累积出来的
- 完全无法点击小按钮

## 2. 分层定位

### 2.1 内核层：事件是有的

```sh
od -tu4 /dev/input/event3 | head      # 364KB 事件流，ABS_MT_* 正常
cat /proc/bus/input/devices           # fts → event3
```

内核与驱动没有问题。

### 2.2 X 层：事件进不来

```sh
DISPLAY=:0 xinput test 6              # 零行输出（core 事件看不到）
DISPLAY=:0 xinput test-xi2 6          # 也没有 RawMotion
```

### 2.3 日志给出根因

`/tmp/xorg.log`：

```
evdev: fts-touch: Forcing relative x/y axes to exist
evdev: fts-touch: ignoring absolute axes
evdev: fts-touch: Found absolute touchpad
```

`xf86-input-evdev` 的判断逻辑：设备有 `ABS_MT_POSITION_X/Y` 但没有 `ABS_X/ABS_Y` → 当作"绝对触控板" → 内部把绝对坐标转成相对位移 + 指针加速。

## 3. 失败路径（别重复踩）

| 尝试 | 结果 | 原因 |
|---|---|---|
| `Option "Device" "/dev/input/event3"` + libinput | `libinput bug: udev device never initialized` | libinput 依赖 udev 数据库，没有 udevd 就没有 `ID_INPUT_*` 属性 |
| 显式绑 evdev 到 event3 | 进 X，但只有相对事件 | 还是 evdev 的触控板分支 |
| 自写 uinput 桥 `touchbridge` v1~v3 | X 认成 `thyme-touch` id=6，`initialized for absolute axes`，`test-xi2` 有 `RawMotion`+`RawButtonPress`，点击能抢焦点 | **仍不跟手**：角点测试指针停 (514,1227) 而桥记录 (61,60)，说明 evdev 还在做绝对→相对 |
| `onboard` 虚拟键盘 | 启动即退 | 缺 `gsettings-desktop-schemas` + Atspi typelib |

`touchbridge` 的设计（保留在仓库外，源码见 `build/touchbridge.c`）：读 `/dev/input/event3` 的 MT 槽位 → 取第一个触点 → 通过 `/dev/uinput` 造一个 `ABS_X/Y + BTN_LEFT + INPUT_PROP_DIRECT` 的单点设备。v3 去掉了 `BTN_TOOL_FINGER`（会被识别成触控板）。**思路没错，但它解决的是"设备不认识"，不是"设备被误判"。**

## 4. 正解：udev + libinput

```sh
# 1) 装 udev（Ubuntu 里 /usr/lib/systemd/systemd-udevd 才是真二进制，/usr/lib/udev/udevd 是 udevadm 软链）
setsid /usr/lib/systemd/systemd-udevd --daemon
udevadm trigger --subsystem-match=input
udevadm info -n /dev/input/event3 | grep ID_INPUT_TOUCHSCREEN     # → 1

# 2) 清空 xorg.conf 里所有 InputDevice 段
# 3) 重启桌面
desktop restart
```

X 日志变为：

```
fts: Applying InputClass "libinput touchscreen catchall"
```

`xinput list` 里 `fts` 是 id=7 的 slave pointer，属性：

```
Coordinate Transformation Matrix: 1,0,0, 0,1,0, 0,0,1     # 单位阵 = 1:1
```

## 5. 绝对定位自测（零接触）

不想靠手指反复猜，就造一个注入设备验证映射关系：

```c
// inj2-touch：/dev/uinput 造设备，INPUT_PROP_DIRECT + ABS_X/Y + ABS_MT_* + BTN_TOUCH
```

通过 FIFO 喂坐标，读 `DISPLAY=:0 xdotool getmouselocation`：

| 注入 | 指针 | 误差 |
|---|---|---|
| (120,240) | (119,239) | 1px |
| (980,2200) | (979,2199) | 1px |
| (540,1170) | (539,1169) | 1px |

结论：1:1 绝对映射成立，误差来自 X 的整数取整。

## 6. 收尾清单

- 下线 uinput 桥：`desktop` 里的启动块删除、`thyme-svc` 的 `ensure_bridge` 删除、`/dev/input/thyme-touch` 软链清理
- 开机钩子第 8 段常驻 `udevd`
- 触摸屏点击语义 = 左键（libinput 触摸屏默认），所以 openbox 右键菜单不可达；需要时用面板或 shell

## 7. 若仍不跟手，怎么继续查

1. `DISPLAY=:0 xinput list-props 7` 看变换矩阵是否被改成非单位阵
2. `cat /tmp/xorg.log | grep -i "touchscreen\|ignoring absolute"`，若又出现 `Found absolute touchpad`，说明 udev 没起或属性丢了
3. 手指点屏幕左上/右下各一次，若都"固定偏移"，是矩阵问题；若"比例缩放"，是 `ABS_MT` 的范围（0..1079 / 0..2339）与实际分辨率不一致
