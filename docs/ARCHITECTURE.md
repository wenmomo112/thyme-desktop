# 架构：这台手机是怎么启动到一个 Linux 桌面的

## 1. 分区与角色

| 分区 | 设备节点 | 用途 |
|---|---|---|
| `boot_a` | — | 刷入 `thyme-menu.img`（v1 boot header + 主线内核 + 作者 init） |
| `userdata` | `/dev/sda35` | 222G ext4，label `ubuntu-rootfs`，我们的根文件系统 |
| `misc` | `/dev/sda11` | 4MB BCB，ABL 读取启动指令 |
| `vendor_boot` | `/dev/sda26` | 96MB，未使用（主线 DTB 塞这里会回 fastboot） |
| `vbmeta` | `/dev/sda31/32` | AVB 校验 |

## 2. boot header 关键字段（v1）

```
page_size        2048
kernel           Image.gz + 追加 DTB（同一段）
ramdisk_size     0
kernel_addr      0x10000000
tags_addr        0x10000000
header_size      写在 offset 1644（值 1648）
```

用 v3 header（Android 12 默认）刷进去必然 3~5 秒回 fastboot —— 这是整套方案最早卡死的地方，试了 6 次以上。

## 3. 启动链

```
ABL
 └─ boot_a / thyme-menu.img
     └─ THYME_MAINLINE kernel（7.2.0-rc5-sm8250-modem）
         └─ 作者 init（initramfs）
             ├─ 打印 dropping_to_initramfs_shell（busybox ash 兜底）
             ├─ 扫描块设备找 ext4
             ├─ 读 <root>/etc/os-release，命中 Ubuntu
             └─ switch_root root=/dev/sda35 init=/sbin/init
                 └─ 我们的 /usr/sbin/init
                     ├─ configfs 建 CDC-ACM gadget（1d6b:0104, serial THYMEDBG01）
                     │   绑 a600000.usb，shell exec 到 /dev/ttyGS0 → Windows COM5
                     ├─ iptables LAN 封锁规则（第 106 行附近）
                     └─ 第 81 行 setsid sh /etc/thyme-boot.sh
                         ├─ 1) 起 wlan0 + iw power_save off
                         ├─ 2) wpa_supplicant（5G 优先，失败退 2.4G）
                         ├─ 3) 静态 IP + 路由 + DNS（192.168.1.91/24）
                         ├─ 4) sshd（mkdir /run/sshd + ssh-keygen -A）
                         ├─ 5) desktop start
                         ├─ 6) chronyd（无 RTC，必须校时）
                         ├─ 7) thyme-svc run（20s 巡检；Docker 为可选）
                         ├─ 8) udevd + udevadm trigger（libinput 依赖）
                         ├─ 9) thyme-powersave（CPU 核数调度）
                         └─ 10) thyme-powerkey + screen-guard（电源键/空闲熄屏）
```

## 4. 为什么用 CDC-ACM 而不是 adb

作者 init 的 initramfs 阶段没有 adb 守护，Android 的 adbd 也不存在。用 configfs 自建一个 ACM gadget，代价是几行 echo，收益是**任何一台装了通用串口驱动的机器插上线就有 root shell**，不依赖 adb 版本、不需要 udev 规则。串口名固定为 `THYMEDBG01`，Windows 侧稳定落在 COM5。

## 5. 桌面进程树（XFCE 版，2026-12-16 对齐）

```
desktop start
 └─ Xorg -config /etc/X11/xorg.conf -logfile /tmp/xorg.log -noreset :0
     └─ desktop-session（由 desktop 以 env DISPLAY=:0 启动）
         ├─ xfwm4
         ├─ thyme-orient（恢复方向 + libinput 触摸矩阵）
         ├─ xfsettingsd
         ├─ fcitx5 -d --replace
         ├─ xfce4-panel + xfce4-power-manager
         ├─ screen-guard（背光 + DPMS）
         ├─ thyme-cast（x11vnc + websockify，可关）
         └─ xfce4-terminal --command=desktop-welcome
```

`dbus-run-session` 是必须的：fcitx5 与 GTK 应用要共享 session bus 才能收到 IM 切换。

## 6. xorg.conf 为什么只剩三段

```conf
Section "Device"   Driver "modesetting"  Option "AccelMethod" "none"  EndSection
Section "Monitor"  Identifier "DSI-1"    Option "PreferredMode" "1080x2340" EndSection
Section "Screen"   ... 1080x2340 ...
```

任何 `InputDevice` 段都会把设备从 udev/libinput 手里抢走。删干净之后，X 日志出现：

```
fts: Applying InputClass "libinput touchscreen catchall"
```

触摸屏由 libinput 直接管理，绝对坐标 1:1 进入 X。

## 7. 硬件事实表

| 项 | 值 |
|---|---|
| SoC | SM8250-AC（骁龙 870），8 核 |
| 内存 | 11409 MB |
| 显示 | `card0` + `renderD128`，fb0 `msmdrmfb` 1080×2340 32bpp，DSI-1 @90Hz |
| 触摸 | `fts` → `/dev/input/event3`，`ID_INPUT_TOUCHSCREEN=1`，仅 `ABS_MT_*` |
| 背光 | `/sys/class/backlight/ae94000.dsi.0`，max 2047 |
| 电池 | `pm8150b-battery` |
| 无线 | ath11k，wlan0，WiFi6 5GHz 5180MHz |
| 蓝牙 | hci0 UP |
| 按键 | `gpio-keys`(event2)、`pm8941_pwrkey`(event0)、`pm8941_resin`(event1) |
| 音频 | 仅 `Loopback` 声卡；CS35L41×2 / wcd938x 已 probe，rx/tx macro soundwire deferred probe |
| 相机 | 三颗 sensor 驱动已 bind；camss/VFE 起流失败（camcc 时钟为 0），无用户态相机程序 |
| 振动 | 用户态 `/root/vib` 可用（AW8697 RTP）；内核无 timed_output 节点 |
| 移动网络 | modem 固件卡在 SCM/TZ `-22`，`/sys/class/wwan` 为空 |
| 模块 | 0（全部 built-in） |

## 8. 重启的唯一路径

平台硬拦 `fastboot reboot`、sysrq、`poweroff`，因此：

1. 长按电源 12~15 秒断电
2. 出现 `Xiaomi 10S Boot Menu`
3. 音量键选第 2 项 `Ubuntu 26.04 LTS [ubuntu-rootfs /dev/sda35]`（第 1 项 sda29 救援根不可用）
4. 按电源确认

如果担心 `slot-unbootable`，先 `fastboot --set-active=a`。
