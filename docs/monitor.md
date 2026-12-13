# 进程管理与资源查看

手机上想知道「谁在吃 CPU、内存还剩多少、哪个进程能不能杀掉」，桌面版 Linux 的套路可以直接搬过来。

## 三处入口

| 位置 | 是什么 | 能做什么 |
|---|---|---|
| 面板第 8 个图标「进程」 | `xfce4-taskmanager` 的包装脚本 `thyme-taskman` | 进程树、搜索、CPU/内存条、右键结束进程 |
| 面板右侧两条竖条 | `xfce4-systemload-plugin`（CPU + 内存） | 常驻一眼看占用，2 秒刷新 |
| 终端 `thyme-sysinfo` | 纯 `/proc`、`/sys` 读取 | 一屏输出内核、负载、CPU%、内存、温度、电池、磁盘、RSS 前 10 |

`thyme-sysinfo` 的真实输出：

```
内核    7.2.0-rc5-sm8250-modem   架构 arm64
运行    0 天 3 小时   负载 0.44 0.30 0.31   318 个进程
CPU     13%   内存 2160 / 11409 MB (19%)
温度    43 C   电池 87% Discharging
磁盘    9.4G / 222G  (5%)

占用最高的进程（按 RSS 排序）：
    PID   %CPU   RSS(KB)  命令
   1480    3.5    471976  qq
  20321    0.6    380284  python
   23323    4.8    176476  Xorg
```

## 面板上的两个细节（踩坑记录）

**1. systemload 插件的配置项是嵌套的**，不是平的。写成 `/plugins/plugin-19/cpu = true` 会被忽略，插件按默认值渲染，于是面板上会出现 `cpu mem swap net` 一排大字标签，把时钟和电量挤出屏幕。正确结构：

```xml
<property name="plugin-19" type="string" value="systemload">
  <property name="update-interval" type="uint" value="2"/>
  <property name="cpu" type="empty">
    <property name="enabled" type="bool" value="true"/>
    <property name="use-label" type="bool" value="false"/>
  </property>
  <property name="memory" type="empty">
    <property name="enabled" type="bool" value="true"/>
    <property name="use-label" type="bool" value="false"/>
  </property>
  <property name="swap"    type="empty"><property name="enabled" type="bool" value="false"/></property>
  <property name="network" type="empty"><property name="enabled" type="bool" value="false"/></property>
  <property name="uptime"  type="empty"><property name="enabled" type="bool" value="false"/></property>
</property>
```

可用键名可以从二进制里直接读：`strings libsystemload.so | grep '/cpu/'`。

**2. 面板放 9 个图标 + 时钟 + 电量之后会挤**。把 `systemload` 的标签关掉、面板高度保持 84px 才能 9 个入口全露出来；再往上加图标就得降高度或缩时钟字号。

## 任务管理器窗口尺寸

`xfce4-taskmanager` 默认按桌面尺寸开窗，1080×2340 上会铺满并顶到状态栏。`thyme-taskman` 用 `xdotool` 把它撑到 1020×1560 并移到 `30,300`，手指点得准：

```sh
setsid xfce4-taskmanager >/tmp/taskman.log 2>&1 &
# 等窗口出现后再 set，否则 xdotool 找不到
ID=$(xdotool search --class xfce4-taskmanager | tail -1)
xdotool windowsize "$ID" 1020 1560
xdotool windowmove "$ID" 30 300
```

## 内存占用参考

XFCE 全家桶 + fcitx5 + 面板监控插件，空闲时内存约 **2.1 / 11.4 GB**，其中 Xorg 约 180MB、面板约 60MB。比之前 openbox 方案高，但换来设置中心、文件管理器、任务管理器、电源管理这些现成组件。
