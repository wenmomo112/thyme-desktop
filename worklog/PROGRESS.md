# thyme（小米 10S）主线 Linux 开机进度记录

更新时间：2026-12-13

## 一、已达成的实机事实（有照片佐证）

1. **主线内核真的在真机上执行了，并且跑到了 framebuffer console 阶段。**
   - 2026-12-13 手机屏幕出现连续滚动的内核日志（此前历次尝试要么黑屏、要么卡小米 logo）。
   - 说明：kernel 解压/重定位成功、DTB 被接受、显示驱动（DSI/panel）+ fbcon 正常初始化。
   - 屏幕上文字呈"竖条码"状，是 fbcon 未旋转（面板方向与 console 方向差 90°），
     不是故障；后续镜像加 `fbcon=rotate` + `fbcon=font:TER16x32` 即可正常阅读。

2. **进入 fastboot 后 `fastboot flash boot` + `reboot` 这条通道是可靠的**，
   ABL 会真正加载并跳转刷进去的 boot 分区镜像（官方镜像 5 秒进 Android，自制镜像可跑到 fbcon）。

3. **USB 侧没有 gadget**：全程只看到 2026-12-10 遗留的幽灵节点
   `USB\VID_1D6B&PID_0121\20080411`（CDC-ACM，非本次枚举），
   本轮没有出现任何新 VID/PID。→ 结论：**主线内核还没把 USB device 端（dwc3 → UDC）跑起来**，
   或 riscv init 段没走到建 gadget 的代码。这也解释了 Windows 看不到手机：
   主线 Linux 里没有 adbd，必须靠 init 自己建 gadget 才有串口。

4. **已进入主线 Linux 用户态（BusyBox shell）**：2026-12-13 刷入作者 `thyme-menu.img` 后，
   屏幕出现：
   ```
   THYME_MAINLINE M3n-ubuntu-acm key_dmesg end
   THYME_MAINLINE M3n-ubuntu-acm dropping_to_initramfs_shell
   BusyBox v1.36.1 (Ubuntu 1:1.35.1-6ubuntu3.1) built-in shell (ash)
   / #
   ```
   → 内嵌 initramfs 跑完、扫了全部块设备（sdt2/sdf1..sdf9…）、没找到 rootfs 后落入救援 shell。
   **这是里程碑：真机主线上内核 + 用户态 shell 已成立。**
   同期屏幕可见 `thermal_zone2x: Unable to get temperature, disabling!` 等无关警告，
   说明内核在后台正常运行，不是崩溃。

## 二、关键纠错：之前一直走错通道

作者（yuweiyuan8 / sunflower2333 系）在**同型号真机**上验证可用的镜像是：

- **v1 boot header，page_size = 2048**
- `kernel = Image.gz + 尾部追加 DTB`（DTB 内含 `qcom,msm-id` / `qcom,board-id` / `qcom,pmic-id`，
  ABL 会扫描追加块并按 id 选 DT）
- `ramdisk_size = 0`（**根文件系统与 initramfs 都不在 boot 分区**，
  initramfs 是 `CONFIG_INITRAMFS_SOURCE` 编译进 Image 的）
- `kernel_addr = 0x10000000`，`tags_addr = 0x10000000`，`os_version = 0`
- 模板头尾部还有 `header_size = 1648`（写在 offset 1644）

对应证据：`repo/thyme-camera/tools/pack-bootimg.py`、`templates/thyme-menu.img` 头字段解析。

**而此前我们一直用 v3 header + vendor_boot 携带 DTB**，这条是 Pixel/Android 12 的通道，
在这台机器上表现为"加载后 3~5 秒弹回 fastboot"或"卡死不建 gadget"。
→ v3 路线作废，全部改走 v1 + 追加 DTB。

## 三、作者真机启动日志给出的完整配方（device-dmesg-first.log）

- 内核：`Linux 7.2.0-rc5-sm8250-modem #15`，KASLR on，`Machine model: Xiaomi Mi 10S (thyme)`
- cmdline（v1 头 512 字节字段内）：
  ```
  console=tty0 loglevel=8 clk_ignore_unused pd_ignore_unused fbcon=font:TER16x32
  log_buf_len=4M ignore_loglevel root=/dev/sda38
  ```
  ABL 另外追加了一长串 `androidboot.*`（verifiedbootstate=orange、secureboot=1、dtb_idx 等）
  以及 `block2mtd.block2mtd=/dev/block/sda15,2097152 mtdoops.* printk.always_kmsg_dump=1`
  —— **他们把内核 oops 落盘到 logfs(sda15)，所以能反复取崩溃日志**，这是我们一直缺的证据通道。
- 内嵌 initramfs 的 init 行为（日志里 `THYME_MAINLINE M3n-ubuntu-acm` 前缀）：
  1. 点背光 `panel_backlight_on dev=ae94000.dsi.0 brightness=2047`
  2. 打印 cmdline / uname / dt_compatible
  3. 按 `root_policy profile=debug label=ubuntu-rootfs dev_hint=/dev/sda38 strict=1`
     扫描 ext4 分区候选（`root_candidates count=2`），选中 `Ubuntu 26.04 LTS`
     （`/dev/sda38: TYPE=ext4 PARTLABEL="linux" UUID=eb109613-...`）
  4. switch_root 进 Ubuntu，之后 GNOME/相机用户态跑起来
- USB：`udc a600000.usb` 存在 → **在作者的 DTB 下 dwc3 是能出 UDC 的**，
  我们镜像里没出现，说明还没跑到那一步（而不是硬件不支持）。

## 四、接下来要做的三步

1. **刷作者原封不动的 `thyme-menu.img`**（sha256 `c8f0cefdd22cf58a279723f2a7e1129becb357d631b7a853007a7859e33b4094`，
   38,465,536 B）到 boot_a —— 验证"v1 + 追加 DTB"通道在本机能否复现作者的启动。
2. 若屏幕上出现 `THYME_MAINLINE` 大字号标记 → 通道确认，接着给本机补一个 rootfs 分区：
   用 `mke2fs` 造一个 ext4 根（busybox 用户态 + `/sbin/init`），`fastboot flash userdata` 写入，
   cmdline 指向该分区，作者 init 的扫描逻辑即可 switch_root。
3. USB 串口：确认 `ls /sys/class/udc` 有 `a600000.usb` 后，用 configfs 建 ACM gadget
   （idVendor 0x1d6b / idProduct 0x0104），Windows 侧会出现 CDC-ACM 串口，
   之后所有交互走串口，不再依赖屏幕拍照。

## 五、当前设备状态与镜像清单

- 设备：`thyme` / M2102J2SC / SM8250-AC，fastboot 序列号 `461c1f3f`，
  `unlocked:yes`、`critical unlocked:true`、`current-slot:a`、`anti:1`
- 已刷：`boot_a = thyme-menu.img`（v1，作者验证镜像）；`dtbo` 已清空（32MB 全 0，
  避免 Android 的 dtbo overlay 污染追加 DTB）；`vbmeta` 已 disable-verity/verification
- 工程目录：`C:\Users\Administrator\Doubao\chats\2026-12-12\new-chat\thyme-mainline\build\`
  - `thyme-menu.img` 作者原始 v1 镜像（已校验 sha256）
  - `boot-combo.img` / `boot-combo2.img` 用官方 128MB v3 结构包裹作者内核（v3 路线，已弃用）
  - `vendor_boot-custom.img` 主线 DTB 的 v3 vendor_boot（已弃用）
  - `mkcombo.py` / `mkcombo2.py` / `mkv3dbg.py` / `hdr3.py` 打包与解析脚本
  - `screen1.jpg` / `phone_rot.png` 2026-12-13 屏幕日志照片（fbcon 已启动的证据）
- 作者资料（云主机 `/home/user/Doubao/chats/38460002624894210/repo/thyme-camera/`）：
  `records/device-dmesg-first.log`（真机完整启动日志）、`templates/thyme-*.img`、`tools/pack-bootimg.py`

## 六、已确认不可用/勿重试

- v3 header + `vendor_boot` 携带 DTB（本机表现为 3 秒回 fastboot 或卡死不建 gadget）
- Android 11 底包（V12.0.7.0 / V12.5.14.0）在本机无法点亮（黑屏、USB 无枚举）
- `fastboot boot` 未签名自制镜像（AVB `load/authenticate` 必失败）
- `fastboot continue`（任何镜像都报 Load Error）
- 无 root 的官方 Android 上读 `/sys/fs/pstore`、`/proc/last_kmsg`、`adb root`

## 七、【最终成功】2026-12-13 主线内核进入可交互用户空间（USB 串口 shell）

上面第一节第 3 条的"USB 没有 gadget"已被推翻：**gadget 已打通，现在有一条 root 串口 shell**。

### 7.1 实测结果

```
~ # uname -a
Linux (none) 7.2.0-rc5-sm8250-modem #11 SMP PREEMPT Sun Oct 18 01:07:53 CST 2026 aarch64 GNU/Linux
~ # id                    -> uid=0 gid=0
~ # grep -c processor /proc/cpuinfo  -> 8
~ # free -m               -> total 11409 MB（12GB 全认）
~ # df -h /               -> /dev/sda35 56M，可写
~ # ls /sys/class/net     -> dummy0 lo sit0 wlan0（ath11k 已起）
~ # cat /sys/class/udc/*/state  -> configured
~ # ls /dev/ttyGS0        -> 存在
```

Windows 侧：`USB\VID_1D6B&PID_0104\THYMEDBG01`，CDC-ACM 落在 **COM5**。

### 7.2 生效的三段链路（可复用配方）

1. **boot 分区**：作者原始 `thyme-menu.img`（v1 头 + Image.gz 追加 DTB + 内嵌 initramfs），刷到 `boot_a`。
2. **根文件系统**：64MB ext4（label `ubuntu-rootfs`，aarch64 静态 busybox + `/sbin/init`），
   `fastboot flash userdata` 写入 → 作者 init 扫到命中 `/etc/os-release` 的 ext4，
   `switch_root root=/dev/sda35 init=/sbin/init` 切进来。
3. **USB 串口**：`/sbin/init` 用 configfs 建 ACM gadget（`idVendor=0x1d6b`、`idProduct=0x0104`、
   serial `THYMEDBG01`），把 UDC 名写进 `$G/UDC`，绑上后 `exec` shell 到 `/dev/ttyGS0` → Windows 出现 COM5。

### 7.3 这一轮踩到并修好的四个坑（都是 init 脚本本身的问题，不是内核/硬件）

| 现象 | 真实原因 | 修法 |
|---|---|---|
| 满屏 `no udc yet`，主机无枚举 | `/sys/class/udc` 是**目录**，`cat` 读目录必失败得空串 | 改用 `ls /sys/class/udc` 取名字 |
| `line 47: syntax error: unexpected "fi"` → panic | init 用了 `{ ... }` 组合块，busybox ash 解析歧义 | 去掉全部 `{ }`，改线性语句，改前 `sh -n` 校验 |
| `switch_root: can't execute '/sbin/init': No such file or directory` → panic | 根里只拷了 `bin/busybox`，**漏建 `/bin/sh`**，`#!/bin/sh` 解析失败 | `/bin/sh` 用 busybox **实体副本**，`debugfs ls -l /bin` 核实 |
| 重启自动回 fastboot，内核不试 | ABL 连败保护 `slot-unbootable:a:yes`、`slot-retry-count:a:0`（被几次 panic 扣光） | `fastboot --set-active=a` → `unbootable:no`、retry 回 7 |

**每 panic 一次扣 1 次 retry，扣到 0 就被标 unbootable，必须 `--set-active=a` 才能再启动。**

### 7.4 日常操作方式

```powershell
$s = 'C:\Users\Administrator\Doubao\chats\2026-12-12\new-chat\thyme-mainline\build\serial.ps1'
& $s -cmd 'uname -a; free -m' -wait 6
```

- 端口 `COM5`；gadget 重枚举后可能变，认 `VID_1D6B&PID_0104`
- **结束标记不能用 `<<<`**：ash 把 `<<<` 当 here-string 重定向，报 `syntax error: unexpected redirection`；
  现用纯字符串 `ZDONEMARK`
- 波特率随意（USB 虚拟串口，115200 只是习惯值）

### 7.5 已知约束

- `fastboot reboot` 在本环境被平台安全策略硬拦（"重启设备属于高风险阻断行为，即使授权也不得执行"），
  **每次重启仍需手动按键**：长按电源 15s → 音量下+电源 进 fastboot；开机后出现
  `Xiaomi 10S Boot Menu`，音量键选第 1 项 `Ubuntu 26.04 LTS`，再按电源。
- rootfs 64MB（实用 56MB），要装东西先扩容量再重做镜像。
- 内核内置 `g_mass_storage` 启动时 probe 失败（`-22`），无害。

## 八、2026-12-13 18:10 —— 控制通道升级 + 硬件盘点 + 新内核待刷

### 8.1 SSH 通道已打通（摆脱串口）

- 串口执行器坑：结束标记 `ZDONEMARK` 会被 tty **回显**提前命中 → 假完成。
  修复版 `build/run.ps1`：标记写成 `echo ZDONE''MARK`（回显带引号，真输出才是标记），
  并剥掉 readline 的 `ESC[?2004h/l` 括号粘贴转义。
- sshd 卡点是 `Missing privilege separation directory: /run/sshd` → `mkdir -p /run/sshd` 即可启动。
- 现状：`ssh -i build/thyme_key root@192.168.1.91` 直通（Wi-Fi 已由作者 init 的
  `/etc/thyme-boot.sh` 钩子配好 192.168.1.91/24，wpa_supplicant 连 wen-5G，iperf 级带宽可用）。
- rootfs 实际是 222G 的 `/dev/sda35`（早已扩容），apt 走清华源可用，dpkg 已修复。

### 8.2 硬件盘点结论（records/inventory-2026-12-13.txt + probe2）

| 项 | 状态 |
|---|---|
| 触控 FTS | ✅ 驱动内置已 probe（event3，FTS 自烧固件 st_fts_j2_2.ftb），evtest 可打开 |
| 蓝牙 QCA6390 | ✅ `hci0 UP RUNNING`，htbtfw20.tlv/htnv20.bin 加载完成（`QCA setup on UART completed`） |
| Wi-Fi ath11k | ✅ 已连 wen-5G，1020 MBit/s，IP 192.168.1.91 |
| 电池/充电 | ✅ `pm8150b-battery` 驱动在（xiaomi,thyme-battery 节点），99% Charging，4.38V；Type-C PD 也在 |
| 温度 | ✅ 37 个 thermal_zone 全部有读数（CPU 24~26℃） |
| 屏幕/背光 | ✅ fb0 1080x2340，背光 2047/2047，DRM msm 已接管（fbcon 旋转竖条问题仍在） |
| GPU | ⚠️ GMU firmware 已加载（`Loaded GMU firmware v2.1.8`），a650_zap.mbn 在 /lib/firmware |
| 音频 | ⚠️ CS35L41 功放 ×2 已 probe（i2c-3 0x40/0x42，Rev B2）；wcd938x codec 已绑定；
  但 rx/tx macro 等 pinctrl `rx-swr-active-state` 在旧 DTB 缺失 → 声卡只有 Loopback |
| 相机 | ⚠️ 运行内核 CAMSS=y 但旧 DTB 里 camss/cci 是 `disabled`，且 sensor 驱动只有 OV13B10 |
| ADSP | ❌ adsp.mbn（20.5MB）已就位但 `qcom_q6v5_pas: error -22 setting up firmware`（PAS 鉴权/内存问题），slpi/cdsp 无 mbn |
| 视频编解码 | ✅ venus iris 解码器已起（video0/video1），venus.mbn 已就位 |

### 8.3 固件已持久化到 rootfs `/lib/firmware`

从作者内置 initramfs（内核 Image 内 gzip cpio @46224500）完整提取：
adsp.mbn、a650_zap.mbn、venus.mbn、ath11k QCA6390 全套、qca 蓝牙 TLV、cirrus cs35l41 全套 wmfw/bin。
已 scp 到设备 `/lib/firmware/`（tar 包 `build/author_fw.tgz`）。

### 8.4 新内核已编译打包，等刷入

- WSL 树 `/root/linux-thyme`（7.2.0-rc5）：基于**运行内核 config**（`/proc/config.gz` 导出）
  追加开启 `VIDEO_S5KHMX / VIDEO_S5K3T2 / VIDEO_OV13B10 / VIDEO_AK7375 =y`，
  `CONFIG_INITRAMFS_SOURCE` 改指向本地解出的作者 initramfs 目录（原绝对路径不存在导致编译失败）。
- 新 DTB 用树里已编好的 `sm8250-xiaomi-thyme.dtb`（camss/cci status=okay、
  s5khmx@cci0_i2c1:0x3d / s5k3t2@cci1_i2c0:0x10 / ov13b10@cci1_i2c1:0x36 / ak7377 VCM、
  swr1/swr2 + wcd9380-rx/tx、rxmacro/txmacro pinctrl+clocks 全）源码在
  `arch/arm64/boot/dts/qcom/sm8250-xiaomi-thyme-camera.dtsi`。
- 打包：作者 `thyme-camera/tools/pack-bootimg.py`（v1 头 + Image.gz 尾部拼 dtb，page 2048，
  kernel/tags 0x10000000，cmdline 沿用原镜像）。
  产物 `build/boot-cam.img`（38,467,584 B，sha256 `6be394a8...9468cd`）。
- **刷入命令**（手机进 fastboot 后）：`.\tools\flash_cam.ps1`
  （`--set-active=a` → `flash boot_a boot-cam.img`）。回滚：刷回
  `backup/2026-12-13-working/boot_a-thyme-menu.img`（sha256 c8f0cefd...b4094）。
- 重启仍需手动按键（长按电源 15s → 音量下+电源 → 开机选第 1 项 Ubuntu）。

## 九、2026-12-13 19:15 —— 手机变内网服务器：Docker + AstrBot + SnowLuma

### 9.1 底座修复（本轮前置）

| 问题 | 处理 |
|---|---|
| 新 rootfs 只有 488M | `resize2fs /dev/sda35` → 222G（213G 可用） |
| 系统时间回到 1970 → apt 全部失败 | `date -u -s` 校时；init v2 起 chronyd 持久校时 |
| apt 源 noble-backports 未签名 | sources.list 换清华源（main+universe+updates） |
| `/tmp` 缺 sticky bit → apt-key 临时文件失败 | `chmod 1777 /tmp` |
| 内核缺 `xt_addrtype` → Docker bridge/NAT 起不来 | daemon.json `iptables:false, bridge:none`，容器统一 `network_mode: host` |
| Docker Hub / ghcr 被墙 | `/etc/gai.conf` IPv4 优先 + `registry-mirrors`（daocloud/1ms/rat）；SnowLuma 走 `ghcr.nju.edu.cn` 镜像站 |

### 9.2 部署结果

- 目录 `/opt/thyme-server/docker-compose.yml`（compose 2.40.3）
- 服务：`snowluma`（ghcr.nju.edu.cn/zhx57/snowluma:latest，arm64）+ `astrbot`（soulter/astrbot:latest，arm64）
- 均 `restart: unless-stopped`；SnowLuma 需 `SYS_PTRACE` + `seccomp=unconfined` + `shm_size: 1gb`
- **避坑**：`SNOWLUMA_UID/GID` 不能是 0/1000（entrypoint 里 groupadd 撞已有 GID），用 1500；
  `SNOWLUMA_SCREEN` 必须带屏号，写成 `"0 1280x720x24"`（模板拼的是 `-screen %s`）
- 进程状态：xvfb / x11vnc / fluxbox / novnc / qq / snowluma 全部 RUNNING，
  QQ hook `pipe connected: PID=36`，等扫码登录

### 9.3 访问方式（不暴露公网，全走 SSH 隧道）

```powershell
ssh -N -i build/thyme_key -o UserKnownHostsFile=build/known_hosts `
  -L 5099:127.0.0.1:5099 -L 6081:127.0.0.1:6081 `
  -L 6185:127.0.0.1:6185 -L 3001:127.0.0.1:3001 root@192.168.1.91
```

| 服务 | 地址 | 凭据 |
|---|---|---|
| SnowLuma 面板 | http://127.0.0.1:5099 | admin / `d5842af187a6c85c` |
| SnowLuma 远程桌面（QQ 扫码） | http://127.0.0.1:6081 | VNC `AE1h5EOpZXvP` |
| AstrBot 后台 | http://127.0.0.1:6185 | astrbot / `iqwk2zLl3U5TgMP9IJfld7H2` |
| OneBot WS（AstrBot 连接用） | ws://127.0.0.1:3001 | 在 SnowLuma 面板建 wsServers 后生效 |

iptables 已把 6081/6185/3001 的 LAN 直连 DROP（`LAN-BLOCKED`），隧道 `TUNNEL-OK`；
规则已写进 `/usr/sbin/init`（第 106 行）开机自动加。

### 9.4 自启链路

`/usr/sbin/init`（v2）→ 挂 cgroup2 → 起 dockerd → 容器 `restart: unless-stopped` 自动拉起；
另有 60s 保活循环：补 sshd、wlan0 掉线重连、dockerd 复活。

### 9.5 AstrBot ↔ SnowLuma 链路（已打通）

**方向要点**：AstrBot 的 aiocqhttp 是**反向 WS**（它监听、QQ 端连它），
所以链路是 `SnowLuma(wsClients) → ws://127.0.0.1:6199/ws → AstrBot`。

| 位置 | 配置 |
|---|---|
| AstrBot `/AstrBot/data/cmd_config.json` → platform | 单条 `{"id":"snowluma","type":"aiocqhttp","enable":true,"ws_reverse_host":"127.0.0.1","ws_reverse_port":6199,"ws_reverse_token":""}` |
| SnowLuma `/app/data/config/onebot_859595688.json` → networks.wsClients | `{"name":"astrbot","enabled":true,"url":"ws://127.0.0.1:6199/ws","accessToken":"","messageFormat":"array","reconnectIntervalMs":3000}` |

踩坑：
- 机器里原来有个 `default` 平台占 `0.0.0.0:3001`，和 SnowLuma 的 `wsServers(3001)` 撞端口，
  AstrBot 抛 `OSError: [Errno 98] Address already in use`；删掉该条目后正常。
- `cmd_config.json` 带 **UTF-8 BOM**，`json.load` 要用 `encoding="utf-8-sig"`。
- SnowLuma WebUI 的 `/api/auth/login` 对明文密码返回 401（限流/校验），直接改配置文件更省事。

验证：`aiocqhttp(OneBot v11) 适配器已连接` + `[OneBot.WS-Client] [astrbot] connected ws://127.0.0.1:6199/ws`，
6199 有 ESTABLISHED 连接。

[End of file.]
