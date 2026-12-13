# 备份说明 —— 2026-12-13 可用状态（主线 Linux + USB 串口 shell）

本目录是"能让小米 10S 主线内核开机并给出 root 串口 shell"的完整快照。

## 文件

| 文件 | 说明 | SHA256 |
|---|---|---|
| `boot_a-thyme-menu.img` | 38,465,536 B，作者 v1 boot 镜像（v1 头 + Image.gz 追加 DTB + 内嵌 initramfs），刷到 `boot_a` | `c8f0cefdd22cf58a279723f2a7e1129becb357d631b7a853007a7859e33b4094` |
| `userdata-rootfs5.ext4` | 64MB ext4，label `ubuntu-rootfs`；busybox + `/sbin/init`（建 ACM gadget → 绑 UDC → shell 给 ttyGS0） | `fca8d18b622d3487b332cebca117ed56c50a4e5bb0479d06d2757464546ef5da` |
| `serial.ps1` | Windows 侧串口命令封装（默认 COM5，标记 `ZDONEMARK`） | — |
| `PROGRESS.md` | 完整进度/踩坑记录（含第七节最终成功） | — |
| `live-device-inventory.txt` | 真机运行时抓的 uname / cmdline / CPU / 内存 | — |

## 恢复步骤（设备进 fastboot 后执行）

```powershell
$fb = 'D:\s\platform-tools\fastboot.exe'
& $fb --set-active=a                      # 关键：清 ABL 连败标记，retry 恢复 7
& $fb flash boot_a  .\boot_a-thyme-menu.img
& $fb flash userdata .\userdata-rootfs5.ext4
```

然后手动重启：

1. 长按电源 15 秒强制关机
2. 音量下 + 电源 → fastboot（若只是想开机可跳过）
3. 开机后出现 `Xiaomi 10S Boot Menu`，音量键选第 1 项 `Ubuntu 26.04 LTS`，按电源
4. 电脑侧出现 `VID_1D6B&PID_0104\THYMEDBG01` 的 CDC-ACM 串口（通常 COM5）

## 已验证的真机事实

- 内核 `7.2.0-rc5-sm8250-modem #11`，aarch64，8 核，内存 11409MB
- 根文件系统 `/dev/sda35` 可写挂在 `/`（56MB 可用）
- `uid=0`，`wlan0` 存在（ath11k 已起）
- `/sys/class/udc/*/state` = `configured`

## 注意

- 改 init 前务必 `sh -n` 校验，并确认 `/bin/sh`、`/sbin/init` 是实体文件（不是坏链接）
- 任何一次 panic 都会扣 A 槽 retry，扣到 0 后被标 `slot-unbootable:yes`，重启直接回 fastboot，
  必须 `fastboot --set-active=a` 才能恢复
- `fastboot reboot` 在本环境被平台安全策略拦截，重启只能手动按键
