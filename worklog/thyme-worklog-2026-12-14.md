# 小米 10S（thyme）主线 Linux —— 工作日志

- 日期覆盖：**2026-12-13 22:00 → 2026-12-16**（UTC+8）
- 设备：Xiaomi thyme / SM8250-AC，序列号 `461c1f3f`，当前槽位 **a**
- 内核：`7.2.0-rc5-sm8250-modem`（boot_a 内为 `boot-cam2.img` 派生物）
- 根分区：`/dev/sda35`（ext4，222GB，label `ubuntu-rootfs`，UUID `cb071fd4-2411-4d70-894a-0a69c9cecf65`）；救援根 `/dev/sda29`（1GB，label `rescue-root`）
- 投屏：`http://192.168.1.91:6080/vnc.html`，密码 `******`

---

## 一、本轮（13:00 之后）要解决的问题

手机在一次重启后进入"半死"状态：屏幕停在 `Ubuntu 24.04.5 LTS thyme tty1 / thyme login:`，同时 **WiFi 不通、USB 串口不出现、SSH 连不上**，只能进 fastboot。用户的核心疑问：**是不是刷相机固件/传感器那次改坏了什么？**

## 二、结论

1. **相机那次只替换了 `boot_a` 里的内核 Image + 追加设备树（DTB）**，没有写任何分区，没有改启动参数。
   - 四个镜像 cmdline 逐字比对（`boot-cam.img`、`boot-cam2.img`、`boot-rescue.img`、`backup-20261214/boot_a.img`）完全一致：
     `console=tty0 loglevel=8 clk_ignore_unused pd_ignore_unused fbcon=font:TER16x32 log_buf_len=4M ignore_loglevel root=/dev/sda38`
2. **设备树里 USB 与无线的节点没有被相机改动影响。** cam2 的 DTB 反编译成 8240 行 DTS 与备份对比：
   - `dwc3@a600000`（USB gadget 控制器）、`pcie@1c00000`、`pcie@1c08000`、`qca6390`、`bt_qca6390` 的属性和 `status` 逐行相同；
   - 差异只有：`cci@ac4f000` 由 `disabled` → `okay`；新增 `camera@3d`/`camera@10`/`camera@36`、`ak7375`、`thyme_camera_macro_avdd` 等相机供电 regulator 与 pinctrl；另有一批 phandle 顺移（无害）。
3. **所以"USB 串口 + WiFi 同时消失"不是相机 DT 造成的**，而是用户态那一段没跑起来：内核起了、agetty 起了（所以有 login），但 `/etc/thyme-boot.sh` 没跑完或前几段退出，WiFi/sshd/投屏/桌面全部没起；同一份 init 里 gadget 那段若 configfs/udc 未就绪会静默失败。

---

## 三、13:00 之后的时间线（失败排查）

### 1. 失联确认
- `ping 192.168.1.91` → `DestinationHostUnreachable`；22 / 6080 均不通。
- 串口不存在：枚举里只有 COM1（主板）、COM3（`1A86:CA21` 触摸屏）、COM4（`1D6B:0121`，挂外部 HUB，不是手机）。

### 2. 进 fastboot：a 槽被打死
```
(bootloader) slot-retry-count:a:0
(bootloader) slot-unbootable:a:yes
(bootloader) slot-successful:a:no
```
- 原因：a 槽连续多次启动失败，ABL 标记 unbootable，之后每次开机直接回 fastboot。
- 处理：`fastboot --set-active=a` → `unbootable:a=no`、`retry:a=7`。

### 3. 三次救援尝试（均未打通串口）

| 方案 | 做法 | 结果 |
|---|---|---|
| 救援 1 | `fastboot boot boot-rescue.img`（header 带 ramdisk，静态 init） | `Booting OKAY`，串口未出现，屏幕仍 login → ABL 没把 ramdisk 交给内核 |
| 救援 2 | initramfs 编进内核（`CONFIG_INITRAMFS_SOURCE`），`fastboot boot boot-rescue2.img` | `Booting OKAY`，仍无 gadget；重建内核体积 76.9MB→59.7MB，判断新内核启动即失效、看门狗复位回落 a 槽 |
| 救援 3 | 救援根写 `cust` 分区 + `boot_a` 改 `root=PARTLABEL=cust init=/rescue-init` | **黑屏**，回 fastboot → 没挂上 `cust`，panic |

> 附带事实：`slot-unbootable:a=yes` 时 `fastboot boot` 一律 `Failed to load/authenticate boot image: Load Error`；`--set-active=a` 后恢复正常。

### 4. TWRP 通道
`fastboot boot tools-img\twrp-thyme.img` → `Booting OKAY`，但 `adb devices` 始终为空（无 adbd），不可用。

### 5. 当前 boot_a
已刷 `build\boot-sh.img`：
```
... loglevel=8 root=/dev/sda38 rw init=/bin/sh
```
正常系统 + 直接 root shell（**不要密码**）。目的：插 OTG 键盘敲一条 `/etc/thyme-boot.sh` 把服务拉起来，恢复 SSH/投屏后远程接手。

---

## 四、可用 / 不可用

**可用**
- `fastboot flash boot_a`（v1 header mirror 可启动）、`fastboot --set-active=a`、`fastboot getvar all`
- 振动：`0x04=0x42`（RTP）→ 连续 8kHz 灌样 → `0x04=0x43` 停；**不要写 `0x05 GO`**
- 相机内核侧：`media-ctl -d0 -p` 三摄齐全（s5khmx / s5k3t2 / ov13b10 + ak7375）

**无效（别重试）**
- unbootable 状态下 `fastboot boot` → Load Error
- header 带 ramdisk 的自制镜像（ABL 不交内核）
- TWRP + adb（无 adbd）
- `root=PARTLABEL=cust`（黑屏 panic）
- COM1 / COM3 / COM4 不是手机（第 3 次确认）

---

## 五、待办

1. 确认是否有 OTG 键盘 → `init=/bin/sh` 下执行 `/etc/thyme-boot.sh` 恢复带内通道
2. 若无法输入：改用根分区里已存在的可执行（如 `/usr/sbin/sshd`），或按 `cust` 真实 `/dev/sdaN` 重刷，不用 PARTLABEL
3. 拿到带内后第一件事：`/tmp/thyme-boot.log`、`/etc/thyme-boot.sh` 现行内容、`dmesg | grep -iE 'ath11k|usb|dwc3|configfs'`
4. 收尾：`aw86927.c` 改 AW8697 profile（ID 读 `0x00` 认 `0x97`、FF 走 RTP、跳过 SRAM init）
5. 基带需 PMIC QPON/SPMI PON 时序；GitHub 还缺凭据（本地提交 `88ce8b9` 就绪）

---

## 六、回滚清单

- boot_a 回相机版：`fastboot flash boot_a build\boot-cam2.img`（MD5 `FB102E2600E0B73E985827428C6801F6`）
- boot_a 回备份：`fastboot flash boot_a build\backup-20261214\boot_a.img`
- `cust` 曾被写入救援根（512MB ext4，含 `/rescue-init`）；需要时从 ROM 包对应镜像刷回，不影响 Ubuntu 根/boot/modem/persist
- 槽位异常：`fastboot --set-active=a`

---

# 七、补记：12-13 22:00 → 12-14 13:00（按本地文件时间戳还原）

## 22:00–22:07 桌面第一版收尾（面板 / 输入法 / 键盘 / 熄屏）
- 键盘与输入法：`kbd-fix2.sh`、`kbd-check.sh`、`im-font.sh`、`im-theme.sh`（fcitx5 主题字体），`ime-toggle`、`kbd-toggle`
- 会话与面板：`desktop-session`（xfwm4 → 壁纸 → 面板 → 输入法）、`thyme-svc`、`xorg.conf`（modesetting + libinput，1080×2340）
- 熄屏：`screen-guard.sh`（xprintidle 判空闲）、`screen-test.sh`、`audit.sh`
- 截图：`final2/final3`、`im-demo1/2/3`、`desktop-clean`、`f_a`、`f_b`

## 23:35–23:44 设置中心（自绘 29KB 程序）
- `thyme-settings`：显示（亮度 2047/2047、90/60Hz、四向旋转）、网络、输入法、系统四页；字号四档（默认 15pt）
- 配套：`thyme-orient`、`thyme-scale`、`thyme-files`、`ime-toggle`、`probe-settings.sh`、`deploy-settings.sh`、`test-pages/tabs/tabs2.sh`、`_tune*.py`
- 截图 `s1`、`p1–p4`、`q0–q4`、`r1–r4`

## 23:44–23:49 切换到 XFCE
- `probe-pkgs.sh` → `install-xfce.sh`（xorg + xfce4 全套 + fcitx5 + noto-cjk，下载 246MB）
- `probe-start.sh`、`probe-xfce.sh`、`deploy-xfce.sh`、`switch-session.sh`；会话 `desktop-session-xfce`

## 23:49–00:01 面板 8 图标 + 投屏
- `restart-panel.sh`、`panel-live/2.sh`、`panel-8.sh`、`panel-8b.sh`、`panel-reset.sh`、`probe-panelxml/path.sh`、`session-restart.sh`
- 投屏：`install-cast.sh`、`thyme-cast`（Xorg + x11vnc + websockify）；`screen-guard-cast`
- 截图 `x1`–`x11` 及每版面板条

## 00:01–00:19 监控 / 任务管理器 / 中文本地化
- 打包 `thyme-xfce-cast.tgz`(1,111,203)、`thyme-monitor-zh.tgz`(2,964,235)、`thyme-tweak.tgz`(403,073)
- `install-monitor*.sh`、`thyme-sysinfo`、`thyme-hw`、`desktop-welcome`、`thyme-allsettings`
- 中文：`zh-audit.sh`、`zh-install.sh`、`zh-restore*.sh`（生成 `zh_CN.UTF-8`）
- `thyme-taskman` 与 `taskmanager-zh.png`

## 00:27–00:34 电源与外设试配（未落地）
- `ps-audit/test/probe/build.sh`；`sim-audit1–6`、`sim-try1–4`（SIM/基带试探，均未成功）

## 00:44–01:01 熄屏 / 电源键 / 省电 / 清理 / 开机钩子
- `thyme-screen`、`thyme-resident`、`thyme-powerkey`(4,569)、`pk-selftest.py`、`thyme-prune`(3,469)、`screen-guard`、`thyme-powersave`(5,535)
- `thyme-boot.sh`(2,878，9 段)、`boot-tail.sh`；截图 `shot-power.png`

## 01:55–02:01 相机内核（被怀疑的那次改动）
- `_dt.sh`：合入 `sm8250-xiaomi-thyme-camera.dtsi` —— `camss@ac6a000` okay、`cci@ac4f000` okay、新增 `camera@3d`(s5khmx)/`camera@10`(s5k3t2)/`camera@36`(ov13b10)/`ak7375`、相机 regulator 与 pinctrl
- `_patch_aw.py`/`_patch_aw2.py`：aw86927 补 `awinic,aw8697` compatible + CHIPID 降级（只为打日志）
- `_pack_cam2.py`/`_hdr*.py` → `boot-cam2.img`（38,428,672B，MD5 `FB102E26…`），cmdline `root=/dev/sda38`
- 02:02 `libcamera-src.tgz`(2,187,838)、02:03 `hw-verify.sh`

## 03:17–03:28 rootfs 重做 + SSH 打通
- `_chk_r8.sh`、`_mk_r9.sh`、`_chk_r9.sh`、`_mk_r9b.sh` → `rootfs9.ext4`(512MB，label `ubuntu-rootfs`) → 刷 userdata → 扩到 225GB
- `fix2.sh`：`chown -R root:root /bin /sbin /lib /usr /etc /var /root /opt /boot /home`（rootfs 按 uid 1234 打包，sshd StrictModes 拒绝）、`chmod 1777 /tmp /var/tmp`、`/etc/passwd` 补 `sshd:x:115:65534`、`date -u -s` 校时

## 03:42–03:51 相机实测
- 主摄 `3000×2256 ABGR8888`、30fps、27MB/帧；`thyme-shot1.jpg` 全黑（`exposure 2351/2351`、`gain 104/1024`）→ 没光
- 解包预览 `thyme-rawprev.jpg`、`dev-abgr2jpg.py`、`dev-raw2jpg2.py`、`dev-mean.py`
- libcamera 枚举补丁：无 `/sys/class/media` → `-Dudev=disabled` + 直接扫 `/dev/media*`，`cam -l` 才列出三摄

## 04:11–04:27 桌面重部署（第二轮）
- `deploy-desktop.tgz`(3,479,097) → `install-desktop.sh` 铺 23 个脚本
- 三坑：`/etc/hosts` 0 字节（`x11vnc -localhost` 绑 IPv6 失败 → 改 `-listen 127.0.0.1`）、未生成 `zh_CN.UTF-8`（中文全方块）、面板 launcher 目录缺失且运行中 `xfce4-panel` 会回写配置（须先 `desktop stop`）
- 截图 `desk-deploy1/2/3`、`desk-final`、`desk-settings1/2`

## 04:31–04:39 仓库整理 + 振动测试程序
- `_mk_repo_assets.py`；`dev-vib2.c`、`dev-vib3.c`、`dev-vib.c`

## 05:00 前 振动定论
- 四组对比：`0x42` 预填后写 GO / `0x42` 先 GO / `0x42` 不写 GO / `0x40`(BST 关)+GO
- 结论：`0x04=0x42`（RTP）**不写 `0x05=0x01`** 时 `SYSCTRL` 稳定 `0x42`、`SYSST` 稳定 `0x10`，能驱动马达；写了 GO 100ms 内回 `0x43`、不振
- 固化 `/root/vib [频率Hz] [时长ms] [幅度]`，60ms / 800ms 复测正常；用户确认"振动正常"

## 04:46 起 设备失联 → 本轮主线
`rfs-probe.sh`、`rfs-dump.sh`、`rfs-probe2.sh`、`kc-probe.sh`、`cc-probe.sh`、`mk-rescue.sh`、`rescue-init.c`、`boot-rescue.img`(04:49)、`mk-rescue2.sh`/`boot-rescue2.img`(05:54)；13:08 后 `showcmd.py`、`dump-dtb.sh`、`dtb-diff*.sh`、`dtbdiffnodes.py`、`mk-rescue3.sh`、`pack3.py`、`pack-sh.py`

---

# 八、本轮产物（`thyme-mainline\build\`）

| 文件 | 大小 | 说明 |
|---|---|---|
| `boot-sh.img` | 38,428,672 | 当前 boot_a：`root=/dev/sda38 init=/bin/sh` |
| `boot-cam2.img` | 38,428,672 | 相机内核（MD5 `FB102E26…`），可回滚 |
| `boot-rescue.img` | 38,688,768 | header 带 ramdisk（ABL 不认） |
| `boot-rescue2.img` | 21,250,048 | 内建 initramfs 的重建内核（启动即失效） |
| `boot-rescue3.img` | 38,428,672 | `root=PARTLABEL=cust`（黑屏） |
| `rescue-rootfs.ext4` | 536,870,912 | 注入 `/rescue-init` 的救援根（已写 cust） |
| `rescue-init.c` | — | 静态救援 init（挂根 → gadget → ttyGS0 → chroot sshd） |
| `rootfs9.ext4` | 536,870,912 | 最小 Ubuntu 根（label `ubuntu-rootfs`） |

---

# 九、补记：12-14 13:30 → 18:00（根迁移 + 桌面修复 + 发布）

## 1. 根分区迁移（13:30 前后）
- 根从 `/dev/sda38` 换到 **`/dev/sda35`**（222GB，label `ubuntu-rootfs`，UUID `cb071fd4-2411-4d70-894a-0a69c9cecf65`）；救援根 `/dev/sda29`（1GB，label `rescue-root`）。
- initramfs 启动菜单出现 **两个** Ubuntu 候选：第 1 项 = sda29、第 2 项 = sda35。实测 **sda35 那套可用、sda29 那套不可用**，sda29 仅留作救援。
- 当前 boot：`boot-root35.img`（13:53）→ **`boot-wifi.img`（15:38，root35 + WiFi 设备树补丁，`fdt-patch-wifi.py` 生成，MD5 `F85B046C…`）**。`boot-root35.img.bak` 与 `boot-root35.img` 同 MD5（`3404E123…`），即补丁前版本。

## 2. 桌面两个"手感"缺陷（已实测修好）
- **电源键"只闪一下"**：`pm8941_pwrkey` 会重复上报 release，旧 `thyme-powerkey` 每个 `value==0` 都结算 → 一次物理按键在 `/var/log/thyme-powerkey.log` 里同秒出现"短按 0.31s → 切屏" + `/var/log/thyme-screen.log` 里 `off（背光 0）`紧接 `on（背光 2047）`。修法：加 `down` 状态机（只有 `value==1` 且未按下才置位记时，`value==0` 且 `down` 为真才结算）+ 0.4s 抖动窗口，孤立 release 丢弃。
- **自动熄屏永不触发**：`screen-guard` 见到 `/run/thyme-cast-active` 就 `sleep 3; continue`，而这个标志由 desktop-session 起投屏时**无条件**创建，实测 5901/6080 上无任何 established 连接。修法：`cast_busy()` —— 标志存在 **且** `ss -Htn state established` 里真有 `:5901`/`:6080` 才算投屏中，空闲唤醒时 `rm -f /run/thyme-screen-off`。
- 验证：手动 `thyme-screen off/on` 背光 2047→0→2047；临时 `TIMEOUT=10` 守护空闲 12518ms 后写背光 0；新 powerkey 进程正常监听 event0。

## 3. 长按电源键 → 电源菜单
- 旧 `xfce4-session-logout` 弹 `Failed to execute child process "dbus-launch"`（这套根没有 `dbus-launch`），且注销会把无显示管理器的会话搞黑 → 弃用。
- 改自建 `thyme-powermenu`（zenity）：四项——熄屏/亮屏、重启桌面、重启手机、关机，820×1080。
- 排障：装 `zenity` 后报 `Unable to acquire session bus` → 补 `dbus-x11`；仍 `This option is not available` → 二分发现 **中文只出现在 `--column` 选项值里才报错**，改为选项全 ASCII（`--column=item --hide-header --title=Power`）、中文只放行数据，成功弹窗（`build\menu-final.png`）。

## 4. 面板 8 个汉字图标"消失"的真因 = `HOME=/`
- `tr '\0' '\n' < /proc/$(pgrep -x xfce4-panel)/environ` 输出 `HOME=/`（desktop-session 没设 HOME，继承 PID1），面板读的是 `/.config/xfce4`，而 8 汉字图标配置在 `/root/.config/xfce4`。
- 修法：`desktop`、`desktop-session` 顶部加 `export HOME=/root`，`desktop restart` 后恢复 8 个彩色圆标（终/键/文/置/英/投/网/全）+ 百里香壁纸 + 时钟 + 欢迎终端（`build\desk-now.png`）。
- 坑：`desktop restart` 内部 `pkill -f "desktop-session"` 会把命令行里含该字样的 SSH shell 一起杀（rsh 返回 -1）。

## 5. 浏览器
- 装 `epiphany-browser`，实测能开窗（`build\epi-test.png`）；面板"网"按钮 Exec 即 `epiphany-browser`。

## 6. 相机（结论：驱动/DT 层，装 App 无解）
- `/dev/video0..15` 全在、`media0` 拓扑完整；三颗传感器驱动都编进内核且 **都 bound**：`21-003d→s5khmx`（csiphy3）、`23-0036→ov13b10`（csiphy2）、`22-0010→s5k3t2`（csiphy4），镜头 `ak7375 21-000c`。
- 手建链路 `s5khmx→csiphy3→csid0→vfe0_rdi0→/dev/video2`，各级格式统一 `SGRBG10_1X10/3008x2256`、链路 ENABLED，`VIDIOC_STREAMON` 仍 `-1 (Broken pipe)`、落盘 0 字节；sensor 开 `test_pattern=1` 同样失败；失败瞬间 `dmesg` 无新日志。
- `clk_summary` 里 `gcc_qmip_camera_rt_ahb_clk`、`gcc_qmip_camera_nrt_ahb_clk`、`gcc_camera_xo_clk`、`gcc_camera_sf_axi_clk` 全为 0 且 `no_connection_id` → camss 没给相机子系统上电上时钟。
- 结论：卡在 camss/VFE 与 DT（camcc 时钟、power-domain），要改 DT 重编 boot；应用层装相机 App 只会黑屏。收尾已 `media-ctl -r` 复位、`test_pattern=0`。

## 7. AstrBot / SnowLuma
- `find / -xdev` 按 `*astrbot*`/`*snowluma*` 0 命中；`/root/bk/cust-root-20261214.tgz` 内也 0 命中；`docker`/`podman` 均未安装；`/root` 只有 `bk`、`deploy-*.tgz`、`thyme-libcamera-v070`（只有源码，无 `cam/qcam` 运行时）。
- 判断：这套根里从未部署过，需确认项目来源后重装。

## 8. 发布到 GitHub
- 账号 `wenmomo112`（邮箱 `614122614@qq.com`）；**云主机上 `gh` 已登录该账号**，工作副本 `/home/user/Doubao/chats/38460002624894210/thyme-desktop`，直接 `git push origin main`。
- 推送 `a36e891..bdeae04` → https://github.com/wenmomo112/thyme-desktop
- 改动：`scripts/screen-guard`（`cast_busy()`）、`scripts/thyme-powerkey`（状态机）、新增 `scripts/thyme-powermenu`、`scripts/desktop`/`desktop-session`（`export HOME=/root`）、`docs/POWER-AND-SCREEN.md`（第 8/9 节）、`docs/xfce-and-cast.md`、`docs/GAPS.md`、`README.md`。

# 十、2026-12-16：记忆库与导出
- 建文件式记忆库（无专用记忆工具，`tool_search` 只返回不相关工具）：
  - Windows：`…\.doubao\agent_mode\workspace\memory\{README.md,thyme-project.md}`
  - 云主机：`/home/user/.doubao/agent_mode/workspace/memory/{README.md,thyme-project.md}`
- 内容：账号表（GitHub / root / WiFi）、两环境分工、设备参数、常用命令、11 条坑、当前进度、CHANGELOG。
- 本日志 + 记忆库 + 有效产物 + 凭据导出到 `E:\thyme-导出-2026-12-16`。


# 十一、2026-12-16 下午：桌面“好多功能不能用”修复

用户反馈：设置页按钮无效、面板图标点了没反应、功能缺失，认为不如 12-13 第一版。

## 根因（两个，都在应用层，不是窗口管理器）
1. **onboard 屏幕键盘开机常驻**：`/etc/xdg/autostart/onboard-autostart.desktop` 以 `-l Phone -s 1080x430 -y 1802` 启动，430px 高的键盘正好压在底部 8 个图标上 → 点面板其实点在键盘上。处理：移到 `/etc/xdg/autostart-disabled/`，并 `pkill -x onboard`。
2. **设置应用主循环被 wifi 命令堵死**：`wifi` 脚本因 `wpa.conf` 缺 `ctrl_interface` 每次 `status` 要卡约 10 秒，而 `tick()` 每 2 秒同步调 `wifi_summary()`(timeout 8) 与 `fill_saved()`(timeout 10) → 界面整个冻住，任何按钮点了都不处理。这解释了为什么亮度/刷新率点击完全没反应。

## 改动（已上机并验证）
- `thyme-settings` v3：`wifi_summary()` 25s 缓存 + 单次 timeout 1.5；`fill_saved()` 12s 缓存 + timeout 2；`tick()` 只在“网络”页刷 wifi；`main()` 加 `flock /run/thyme-settings.lock` 单实例，重复点击只把已有窗口提到前面。旧文件备份为 `/usr/local/bin/thyme-settings.bak`。
- 另停用 `xfce4-power-manager`（与自家 screen-guard/电源键逻辑重复），移到 autostart-disabled。
- 清理重复 websockify（10 → 1）、顺手杀掉 6 个残留设置实例。

## 验证结果（xdotool 模拟点击 + 读节点）
- 亮度：2047 → 614（30%）→ 2047（100%），`/run/thyme-brightness` 同步写入。
- 刷新率：点击后 `xrandr` 变 `1080x2340 90.00*`，界面蓝色高亮跟随。
- 面板：终→终端窗口出现；键→键盘只在点按时出现、再点收起；网→epiphany 启动；置→只保留 1 个设置进程并前置窗口。
- 结论：**不需要回滚 openbox/tint2 第一版**，坏的是键盘遮挡 + 事件循环阻塞，现网版本已恢复可用。

## 仍未解决（老实记录）
- WiFi 页真实数据要等 `wpa.conf` 加 `ctrl_interface=/run/wpa_supplicant` 并重启 wpa_supplicant（会短暂断网，尚未执行）。
- 电池百分比缺 power_supply 节点；相机卡在 camss/DT（见第九节），均非应用层可修。

## 补记：投屏按钮“点不开”的两个真因（同日下午）
1. **屏幕被转成横屏**：中途误触发过一次方向切换，`xrandr` 变成 `2340x1080` 且 `rotate left`，面板跑到屏幕右侧，于是在原坐标点“投”落空。已 `thyme-orient normal` 复位并写回 `/etc/thyme-orient`。
2. **点开了没有任何提示**：`thyme-cast start` 只往 stdout 打印网址和密码，面板启动没有终端，用户看到的现象就是“没反应”。为此新增 `thyme-toast`（Python/GTK 画卡片，不依赖 zenity），`thyme-cast` 开/关都会弹 15 秒提示，写明网址、6 位密码和“再点一次即关闭”。
   - 附带发现：zenity 在本机**没有 LANG 时会把中文参数当成非法 UTF-8**，退回英文默认文案（`All updates are complete.`）；面板 env 只有 LANG 没有 LC_ALL 时也会踩到。所以提示框最终不用 zenity，改为 stdin 传 UTF-8 的 Python 实现，彻底绕开 argv+locale 问题。
3. 现状：`thyme-cast status` = 运行中，`x11vnc=1 / websockify=1`，无重复进程；`/etc/thyme-orient` = normal。

## 补记 2：投屏“网页能开、但服务器未连接”
- 现象：`/tmp/thyme-cast.log` 里 12:54 连续出现 `Failed to connect to 127.0.0.1:5901: [Errno 111] Connection refused`，而 `ss -ltn` 只有 6080 在听。即 **websockify 还活着、x11vnc 已经死了**，网页照常打开，连 VNC 一律被拒。
- 根因：投屏是两个独立进程，原来是“点一次就一次性启动”，没有谁负责重启；一边挂了另一边就成了空壳。之前 `pkill` 清理、重复启动也各自留下孤儿 websockify（最多见过 8～10 个同抢 6080）。
- 改法：新增 `/usr/local/bin/thyme-cast-super` 守护。`/run/thyme-cast-active` 存在时，用 **PID 记账**（不再靠 pgrep 匹配，避免同名进程反复拉起）确保 x11vnc 与 websockify 都在，任一挂掉 2～3 秒内重拉；点关闭时先摘标记再收两个子进程。
- 验证：`thyme-cast start` → `运行中，ws=1 vnc=1`；手动 `pkill x11vnc` → 6 秒后仍 `运行中，ws=1 vnc=1`，supervisor 日志记 `start x11vnc pid=22579`；`5901` 回 `RFB 003.008\n`；从电脑访问 `http://192.168.1.91:6080/vnc.html` 返回 200。

## 补记 3：投屏卡顿调优
- 卡的主因不是带宽（局域网千兆/百兆都够），而是 **x11vnc 的 wait/defer 各 20ms**：每次画面变化先等 20ms 再攒 20ms 一起发，等于每次操作平白多 40ms 延迟，手感就是“点一下要等一下”。
- 改动（写入 `/usr/local/bin/thyme-cast-super` + `/etc/thyme-cast.conf`）：
  - `VNC_WAIT=5`、`VNC_DEFER=5`（默认 20/20）
  - `-threads`：多线程 LibVNCServer，8 核机器上编码不再单线程排队
  - `-cursor most`、保留 `-speeds lan`
  - 新增 `VNC_SCALE`（留空=原生；0.8=864x1872，像素少 36%）
  - noVNC 链接加 `quality=6&compression=2`（Tight/JPEG 质量与 zlib 级别，降带宽不降太多清晰度）
- 部署后 `x11vnc ... -wait 5 -defer 5 -threads -cursor most -speeds lan`，`thyme-cast status` 运行中，6080/5901 都在听，页面 200。
- 若仍卡：把 `/etc/thyme-cast.conf` 的 `VNC_SCALE` 填 `0.8`（或 `0.75`），点一次“投”重开；再卡可继续降到 `0.6`。

## 补记 4：全部自研脚本合并为单文件 thyme（2026-12-16）
- 规模：原 `/usr/local/bin` 下 32 个自研脚本 3112 行 / 110,203 字节 → 合并为单个 `/usr/local/bin/thyme`（1355 行 / 86,165 字节；行数 43.5%、字节 78.2%），其余 30 个命令名全部改为指向它的符号链接，按 argv[0] 分派。
- 清理：删掉 `thyme-settings.bak`、`__pycache__`、`epiphany-browser` 独立副本（改为链接）；补回设备上原本缺失的 `thyme-prune`（`thyme-resident`/`thyme-screen` 的引用不再落空）。
- 备份：`/root/bk/thyme-code-20261216.tgz`、`/root/bk/thyme-boot.sh.20261216`；`/etc/thyme-boot.sh` 改为两行 `exec /usr/local/bin/thyme boot`。本地源码 `build/consolidated/thyme`。
- 合并中发现并修掉的缺陷：① `R()` 未 strip 导致投屏 URL 中间带换行；② `desktop stop` 未清理 `thyme-cast-super`；③ powerkey 用 fork 后命令行仍显示 `thyme-svc`，改为 re-exec（ps 现显示 `thyme-powerkey foreground`）；④ `kb_frame` 坐标元组顺序写错，屏幕键盘找不到 onboard 窗口（kbd-toggle 失效），已按旧版 `frame_of` 修正；⑤ `wpa_supplicant` 控制目录 `/run/wpa_supplicant` 在启动前补建（下次重启生效）。
- 冒烟通过（新代码实测）：desktop restart、设置中心/全部设置/任务管理器/文件管理器/电源菜单 窗口与截图、toast、ime-toggle、kbd-toggle 开→缩窗口+键盘、关→还原并杀 onboard、sysinfo/hw/resident/proxy/cast/powerkey/powersave/svc 状态均正常。
- 关于“1%”：30+ 功能压不到 1%（1% ≈ 30 行 / 1.1 KB），目前为行数 43.5%、字节 78.2% 的紧凑单文件。

## 补记 5：触控坐标错乱（2026-12-17）
- 现象：屏幕已是 1080x2340 竖屏（xrandr normal），但触摸设备 fts(id=7) 的 Coordinate Transformation Matrix 还是 left 的 `0 -1 1 1 0 0 0 0 1`，导致触摸映射被转 90°；`/etc/thyme-orient` = left。
- 根因：会话里 `thyme-orient` 在 `xfsettingsd` 之前执行；xfsettingsd 启动时按 `~/.config/xfce4/xfconf/xfce-perchannel-xml/displays.xml`（Rotation=0）调用 RandR 把旋转重置为 normal，而触摸矩阵没人改回来。16:01 重启桌面会话时首次触发（orient 文件 16:01:07 写入，xfsettingsd 同秒启动）。另 `thyme-settings` 的刷新率切换 `xrandr --output DSI-1 --mode 1080x2340 --rate N` 不带 `--rotate`，也会把旋转复位成 normal，同样留下错误矩阵。
- 修复（已部署，md5 4b5adf3e937958e90e0cb8cd26f164ae）：① cmd_session 里把 `cmd_orient([])` 移到 xfsettingsd 启动并等 1 秒之后，fcitx5 启动后再补一次 `cmd_orient([])`；② 设置中心 set_mode 改为 `xrandr --output DSI-1 --mode 1080x2340 --rate %d --rotate <当前方向>`。
- 验证：`desktop restart` 后仍为 `DSI-1 2340x1080+0+0 left`，fts 矩阵 `0 -1 1 1 0 0 0 0 1`，与 /etc/thyme-orient=left 一致；60Hz/90Hz 带 --rotate 切换后保持 left，截图横屏画面正常，powerkey/powersave/svc 守护未受影响。

## 补记 6：窗口超出屏幕不会自动缩放 / 无法下拉（2026-12-17）
- 现象：横屏 2340x1080 下打开「设置」，窗口仍是竖屏尺寸 1052x2060，下半截在屏幕外，看不到也够不着。
- 修复：① `thyme-settings` / `thyme-allsettings` 打开时按 `_NET_WORKAREA`（`kb_wa()`）钳制窗口尺寸与位置（横屏得到 1052x952），内部页面本身是 ScrolledWindow 可滚动；② 新增 `thyme-winfit` 守护（`cmd_winfit`，符号链接 → thyme，会话和 `thyme-svc once` 拉起、`desktop stop` 清理）：每 1.5s 查 `wmctrl -lG`，任何超出工作区的窗口自动 `wmctrl -ir -e` 缩回工作区并移回屏内，跳过面板/onboard/toast，同一窗口 3s 冷却；③ 电源菜单 zenity 的 height 由固定 1080 改为 `min(1080, wh-90)`。
- 验证：部署后守护自动把当时打开的设置窗口 1052x2060+14+0 → 1052x960+14+4；md5 58bd040accf7fc93b6bbec62a45536f1；`thyme-winfit` 进程 14332 运行中。

## 补记 7：WiFi 状态显示修复 + 蓝牙支持 + 中文电源管理页（2026-12-17）
- WiFi：现象「手机实际连着 WiFi 但 wifi status 报控制接口未就绪」。根因 `/run/wpa_supplicant` 不存在 + `/etc/wpa_supplicant/wpa.conf` 无 `ctrl_interface=`。已写 sed 加 `ctrl_interface=/run/wpa_supplicant`（备份 /root/bk/wpa.conf.bak-20261217），cmd_boot 已加 `os.makedirs("/run/wpa_supplicant")`；重启 wpa_supplicant 后 `wifi status` 正常（wen-5G 192.168.1.91）。
- 蓝牙：装了 bluez 5.72（apt 直连，需 `-o Acquire::http::Proxy=false`），固件 `/lib/firmware/qca/htbtfw20.tlv`(210704B)+htnv20.bin。单文件新增 `cmd_bt`（thyme-bt/bt：status|on|off|scan|paired|pair|connect|disconnect|forget|discoverable|alias|raw），`bt_ensure()/bt_show()/bt_paired()/bt_scan()` 封装 bluetoothctl；cmd_boot 与 svc once 已接入自动起 dbus system + bluetoothd + power on + 设置别名 thyme；设置中心新增「蓝牙」页（开关、扫描列表点选配对、已配对列表 连接/断开/忘记）。
  - 注意：当前这次开机的 hci0 因之前用截断固件尝试下载进入坏状态（0xfc00 tx timeout，unbind/bind 和 /sys/class/bluetooth/hci0/reset 都救不回），需要整机重启一次让芯片重新上电下载固件；静默重启命令被系统拦截，需用户手动重启后验证。
- 电源管理页中文：原「全部设置→电源管理」打开 xfce4-power-manager-settings（无中文翻译且 xfpm 守护未运行）。改为自写 GTK 中文页 `cmd_powercfg`（别名 thyme-powercfg，c.py 末尾）：屏幕亮度滑条+25/50/100%、自动息屏（TIMEOUT 滑条 + 保存息屏超时 + 立即息屏）、性能与省电（thyme-powersave status + 自动/锁定1/4/8核）、电源操作（重启桌面/重启手机/关机/重启到 Fastboot，均带确认）。ALLSET 中「电源管理」改为 thyme-powercfg；on_item 统一加 LANG=zh_CN.UTF-8。
  - 另外补装了 XFCE 官方简体中文翻译 .mo（po 取自 github xfce-mirror，本地 build/po2mo.py 编译）到 /usr/share/locale/zh_CN/LC_MESSAGES/：xfce4-power-manager、xfce4-settings、xfwm4、xfce4-notifyd、xfce4-session、xfce4-terminal。
- 当前设备 md5：173ba45e5a927a104f993c7ace579e01；截图 shot-powercfg*.png。
## 补记 8：电量无法显示（DT 里 thyme-battery 被 disabled）（2026-12-17）
- 现象：`/sys/class/power_supply` 只有 tcpm-source-psy，没有电池节点；`thyme sysinfo` 电池 ?%。
- 根因：内核里 `pm8150b_bat` 驱动在（kallsyms: pm8150b_bat_probe/of_match），运行时 DT 里 `/thyme-battery`（compatible=xiaomi,thyme-battery, io-channels=<&pm8150b_adc 0x84>）status="disabled"（dts 注释说被 FG-GEN4 取代，但该驱动内核里没有），所以没有 platform 设备、驱动没绑定。configfs overlay 不可用（/sys/kernel/config/device-tree 不存在）。
- 修复：取 build/boot-wifi.img（当前 boot_a 里跑的就是它，k=38425294）解出 dtb（142962B），用设备上新装的 dtc（apt-get install device-tree-compiler）反编译→把 thyme-battery 的 status 改 okay→重编译 dtb（142958B）→ 重新打包 build/boot-batt.img（md5 c544e832e6eaf4492bd504fd2c6ac129，kernel payload=gz+新dtb，k=38425290）→ scp 到 /tmp 后用 dd 直接写 /dev/sde12（boot_a，当前不在挂载中），回读 md5 一致验证。
- 下一步：需用户重启手机生效；重启同时会让蓝牙 QCA6390 重新上电加载固件（顺带解决之前 hci0 tx timeout）。
- 工具：build/po2mo.py（po→mo）、/tmp/tbat*.sh、本地 build/boot-batt.dtb、build/thyme-batt-overlay.dts（未用到）。
## 补记 9：投屏“手机点开、电脑连不上”真正原因（2026-12-17）
- 复现：手机 thyme-cast status 一切正常（x11vnc+websockify 都在，6080 可连），但从电脑连接浏览器卡在“连接中…”。
- 真因：x11vnc 进程活着、5901 仍是 LISTEN，但 `ss -ltn` 里 Recv-Q 越堆越大 —— libvncserver 卡死不再 accept。日志：10:34:02 一次异常握手 `webSocketsHandshake: unknown connection error` 之后，x11vnc 主循环/线程就再也不接新连接。嫌疑是补记3 为提速加的 `-threads`（libvncserver 多线程模式的已知不稳定点）。
- 修复（b.py cmd_cast_super）：
  1) 去掉 `-threads`；
  2) 加 `-noipv6`（之前它还会在 [::]:5900/5901 上额外监听，不需要）；
  3) 守护里每 10s 真连一次 127.0.0.1:5901 读 RFB 问候语，连续 2 次失败判死 → kill 并重启 x11vnc；日志 >8MB 自动清空。
- 验证：`kill -STOP` 冻结 x11vnc → 12s 内日志 `probe failed(1/2)` → `unresponsive -> restart pid=19980` → 新 pid 21237 起来；电脑端 ws 握手 101 + 收到 `RFB 003.008` banner，HTTP /vnc.html 200；手机端跑完整 VNC 握手（auth OK、ServerInit 2340x1080、name thyme:0）。
- UX：cast_url 附带 `&password=<pin>`，浏览器打开免输密码直连；toast 文案同步改。
- 部署：thyme md5 8765c1cf72a3eab498984ff0e0c584e1（106572→102573 chars），已 scp 生效。
- 备注：手机 uptime 仍 1 天 5 小时，用户还没重启，boot_a 电量修复与蓝牙固件尚未生效。
## 补记 10：重启后验收（2026-12-17 20:11 本地 / 10:48 UTC）
- 重启后全部生效：`/sys/class/power_supply/pm8150b-battery` 出现，cap=98% status=Charging，`thyme sysinfo` 显示 电池 98% Charging。
- 蓝牙：`thyme-bt status` = 已开启 (8C:AA:CE:88:EF:DD, 名称 thyme)，可配对: 是；boot-hook 日志 `bluetooth: on`。
- WiFi：wen-5G 已连；SSH 恢复。
- 投屏：开机自动起 thyme-cast-super，x11vnc(-noipv6 无 -threads) + websockify 6080 都在，电脑端 ws 握手 101 + RFB banner 正常。
- 备注：重启后开机第一分钟 `thyme-cast status` 曾短暂报 websockify 不在（supervisor 启动慢 2 秒），随后自愈。
## 补记 11：重启后桌面变英文、图标全变、点不开（2026-12-17 晚）
- 现象：重启后面板变成出厂默认样式（英文菜单、蓝色通用图标、点图标没反应），之前自定的 终/键/文/置/英/投/网/全 面板全丢。
- 根因：开机 hook 由 /sbin/init 拉起，init 环境里 `HOME=/`。`cmd_boot → desktop start → dbus-run-session → 桌面会话 → dbus 激活 xfconfd`，xfconfd 继承了 HOME=/，于是它把配置读/写到 `/.config/xfce4/xfconf/...`（全新默认配置：默认面板 Applications、英文、通用图标），而不是 `/root/.config`。手动 `desktop start`（ssh 登录环境 HOME=/root）就没问题，所以以前看不到。
- 修复：
  1) a.py cmd_boot 开头强制 `HOME=/root USER=root LOGNAME=root LANG=zh_CN.UTF-8 LANGUAGE=zh_CN:zh LC_MESSAGES=zh_CN.UTF-8`；
  2) desktop_start 给 `dbus-run-session` 传显式 env（HOME=/root, LANG=zh_CN.UTF-8, XDG_RUNTIME_DIR=/tmp/runtime-root 等）；
  3) desktop_stop 里补杀 `xfconfd`。
- 另一个坑：xfce4-panel 自身的中文翻译包本来就没装（只装了 6 个），补拉 xfce-mirror/xfce4-panel master po/zh_CN.po；并发现 build/po2mo.py 把 msgid="" 的头部条目丢了 → mo 没有 charset=UTF-8，gettext 按 ASCII 解码，中文全废（之前 6 个 mo 其实同理）。修 po2mo 保留头部，7 个 mo 全部重编重装。
- 验证：删 `/.config` → `desktop stop/start`（thyme 新版 md5 504bad421bb43f77acaab8bb8883b29e）→ xfconfd HOME=/root；截图面板恢复彩色中文图标 终键文置英投网全；xdotool 点「置」成功弹出设置窗口；右键面板菜单中文「面板/添加新项目/面板首选项/锁定面板/注销/帮助/关于」；终端标题也成「Terminal 终端」。
- 产物：build/xfce4-panel.mo、build/zh_CN_xfce4-panel.po，更新 build/po2mo.py，截图 build/consolidated/shot-menu2.png。

## 补记 12：Sunshine + Moonlight 串流替代卡顿 noVNC（2026-12-17）
- 选型：用户从 GitHub 同类方案中选择 Sunshine + Moonlight。手机为 arm64 Ubuntu 24.04，安装官方 `sunshine_2026.914.233613-1+ubuntu24.04_arm64.deb`；电脑端使用 Moonlight Portable 6.2.0（`build/moonlight/Moonlight.exe`），已通过 PIN 配对，客户端 ID `bfd88ca3a9ea0c93`。
- 编码现状：内核/Mesa 未提供可用 VAAPI/NVENC/Vulkan 硬编，Sunshine 实际使用 `libx264 [software]`。原生 `2340x1080@30` 主机编码约 254% CPU、仅约 11fps；降到 `1170x540` 并设置 `sw_preset=ultrafast`、`min_threads=6` 后静态横屏可到 30fps，但横屏旋转采集仍有方向问题。
- 方向限制：Xorg 根桌面是 `2340x1080`，物理面板模式为 `1080x2340`，日常通过 XRandR `left` 旋转；Sunshine X11/KMS 均按未旋转物理输出采集，Linux 侧未找到可靠旋转补偿，Moonlight Windows 客户端也无画面旋转选项。当前采用“串流时临时切回竖屏原生方向”的可用方案。
- 自动化：
  - `/usr/local/bin/sunshine-start`：设置 `HOME/DISPLAY/XAUTHORITY/XDG_RUNTIME_DIR`、上线 CPU、performance governor、关闭 DPMS 后启动 Sunshine。
  - `/usr/local/bin/thyme-sunshine-orient in|out`：串流前保存原方向（默认 `left`）、锁 8 核、写 `/run/thyme-cast-active`、切 `normal` 并同步触摸矩阵；退出后恢复原方向、清理投屏活跃标记并回到省电自动模式。
  - Windows 桌面新增 `手机投屏-Sunshine.bat` 与 `thyme-sunshine-connect.ps1`：连接前 SSH 执行 `in`，Moonlight 退出后自动执行 `out`。已实测连接时 X 屏幕为 `1080x2340`、8 核、Moonlight `540x1170@30fps`，关闭后恢复 `2340x1080` 与 `left` 触摸矩阵。
  - `build/consolidated/a.py` 的 `cmd_boot()` 已加入 Sunshine 开机拉起；重新拼接部署后的 thyme md5 为 `958c846176a3cf0408958c2561ed13dd`。
- 访问信息：Sunshine Web/API `https://192.168.1.91:47990`，Basic Auth `root:******`；默认应用 `Desktop`。旧 x11vnc/noVNC（`6080`，密码 `******`）保留为兜底，面板“投”按钮暂未改接。
- 未完成验收：真实鼠标/键盘/绝对坐标手感、Moonlight 异常崩溃后的手机侧看门狗恢复、串流声音（当前 PulseAudio 权限失败）、面板入口切换、GitHub 提交。稳定后建议把 Sunshine 日志级别从 `debug` 调回 `info`。
- 本地产物：`build/thyme-sunshine-orient.sh`、`build/sunshine-start.sh`、`build/moonlight/`、`build/手机投屏-Sunshine.bat`、`thyme-sunshine-connect.ps1`，以及排障脚本 `build/tsun1.sh`～`build/tsun9.sh`。

## 补记 13：安全收敛与 Git 历史清理（2026-12-18）
- 旧 root 密码曾进入公开仓库历史，已视为泄露；设备当前密码与 `/sbin/init` 开机重置行均已轮换，新密码仅保存到离线凭据导出目录。
- SSH 改为仅密钥：`PermitRootLogin prohibit-password`、`PasswordAuthentication no`、`KbdInteractiveAuthentication no`、`ChallengeResponseAuthentication no`；现有密钥新连接验证通过。
- 旧 x11vnc/noVNC 改为仅监听 `127.0.0.1`，`/etc/thyme-cast.conf` 增加 `ENABLED=0`，桌面会话不再自动拉起；手动兜底使用 `thyme-cast start --force` + SSH 隧道。
- 删除 URL 自动登录密码和旧 6 位数字 PIN 文件；重新启用时用 `secrets` 生成 8 位随机 VNC 口令（VNC 经典认证有效长度上限），口令只保存在 root-only 文件。
- Sunshine Web 旧密码曾写入日志并进入 Git 历史，已轮换。
- 合并版 thyme 部署 MD5：`82d4ab10d3f459b938a9bd5bde201112`；`thyme-cast` 与 `thyme-cast-super` 均为指向 `thyme` 的符号链接。
- Git 历史使用正则替换 `root:<密码>` 等泄露字面量后强推；GitHub 远端历史缓存/fork 无法由本地强推立即消除，因此密码轮换是必要措施。

## 补记 14：DHCP 网络改造（2026-12-18）
- 手机原网络为写死的 `192.168.1.91/24`、网关 `192.168.1.1`，无 DHCP 客户端；已安装 `udhcpc`，新增 `/usr/local/bin/thyme-net`、`/usr/local/share/thyme-udhcpc.script` 和 `/etc/thyme-net.conf`。
- `thyme-net` 采用 DHCP 优先、25 秒超时回退静态地址；DHCP 回调写入 `/run/thyme-dhcp-wlan0.env`、路由和 DNS，日志持久化到 `/var/log/thyme-net.log`。
- 迁移期间 `KEEP_FALLBACK=1`，拿到 DHCP 租约后保留旧 `192.168.1.91/24` 作为 secondary，避免切换时 SSH 失联。实测 DHCP 地址为 `192.168.1.11`，`.11` 与 `.91` 均可 SSH，HTTP 外网访问返回 200。
- 合并版 thyme 的开机网络钩子、`thyme-svc` 断线重连和 `wifi connect/reload/ip` 均改为调用 `thyme-net up`；新增 `wifi dhcp`、`wifi static`。
- 同步修复含引号/反斜杠 SSID 或 PSK 的 wpa_cli 转义，并校验 WPA 密码长度（8–63；64 位十六进制按原始 PSK 处理）。
- 部署 MD5：`a9ace2fbc5b70eeff8daa513423ee538`；旧版备份 `/usr/local/bin/thyme.bak-dhcp`。
- 待手动重启验收：确认 `/sbin/init → thyme boot` 路径下 DHCP、SSH、桌面和 Sunshine 自启正常；稳定后可将 `KEEP_FALLBACK` 改为 `0`。

## 补记 15：CRLF/ShellCheck 防回归门禁（2026-12-18）
- 新增 `scripts/ci/check-line-endings.sh` 与 `scripts/ci/check-shell.sh`：检查 shell/Python/systemd/网络/桌面/设备树等运行时文本是否含 CR，并对 83 个 shell 文件执行 `bash -n`；安装 ShellCheck 后按 `error` 级别阻断。
- 新增 `.github/workflows/quality.yml`，push/PR 自动执行同样检查；新增 `scripts/githooks/pre-commit` 与 `scripts/install-git-hooks.sh`，本地提交前只检查暂存文件。
- `.gitattributes` 改为 Linux 运行时文件强制 LF、Windows `.ps1/.bat/.cmd` 保留 CRLF；门禁实际发现并归一化了残留 CRLF 的 `scripts/xorg.conf`、`scripts/tint2rc`。
- 已用临时 CRLF 文件和语法错误文件验证检查均返回非零；当前全量检查通过。说明见 `docs/QUALITY-CHECKS.md`。
