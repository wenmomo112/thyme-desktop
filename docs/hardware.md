# 硬件支持现状：音频 / 相机 / 传感器 / 振动 / 蜂窝

这份文档回答一个很实际的问题：**这台跑主线内核的小米 10S（thyme），除了「能亮屏能上网」，手机上那些外设到底通了几样？**
更新时间：**2026-12-16**（以 12-14 真机工作日志为准；旧版 12-14 上午的"设备树无 CAMSS/无振动节点"结论已过时）。

现场核对：在手机终端跑 `thyme-hw`（本仓库 `scripts/thyme-hw`，本轮已按最新状态改写）。

| 项 | 现状 | 证据 |
|---|---|---|
| 触摸 / 按键 | **已通** | `/dev/input/event3` = `fts`（绝对坐标 1080×2340），`gpio-keys`、`pm8941_pwrkey`、`pm8941_resin` |
| 显示 / 背光 | **已通** | `DSI-1 1080×2340@90Hz`，背光 `ae94000.dsi.0`（0..2047） |
| 温度 | **已通（sysfs）** | `thermal_zone*` 可读（12-16 真机 29C） |
| **电池 / 充电** | **未通** | 12-16 真机：`/sys/class/power_supply` 只有 `tcpm-source-psy-*`；`pm8150b-battery` 驱动目录无绑定设备、无 `capacity` 节点；`/battery` 是 `simple-battery` 描述节点 |
| WiFi | **已通** | `ath11k` + `wpa_supplicant`，5GHz |
| 蓝牙 | **已通（控制器 UP）** | 12-13 盘点 `hci0 UP RUNNING`，QCA6390 固件加载完成；用户态配对/音频未验证 |
| 视频硬解 | **已通** | `qcom-iris` 编解码器（`/dev/video0,1` 是 Venus，不是相机） |
| **音频** | **未通** | 只有 Loopback 声卡；CS35L41×2 功放与 wcd938x codec 已 probe，但 rxmacro/txmacro soundwire deferred probe（缺 pinctrl/时钟） |
| **相机** | **未通（卡在起流）** | 三颗 sensor 驱动都 bind，media 拓扑完整；但 `VIDIOC_STREAMON` = Broken pipe，camcc 相机时钟全 0 |
| **传感器**（加速度/光线/磁力计） | **未通** | `iio:device*` 只有 PMIC 的三个 ADC；I²C 总线上扫不到 sensor |
| **振动** | **已通（用户态）** | `/root/vib [Hz] [ms] [幅]`，AW8697 走 RTP（`0x04=0x42`，不写 GO）；12-16 真机用 `scripts/vib.c` 重编并验证（CHIPID=0x97、SYSST=0x10、SYSCTRL=0x42）。内核没有 `timed_output` 节点 |
| **蜂窝 / SIM** | **未通** | 内核配置齐、固件已搬进 `/lib/firmware`，PIL 固件 `-22` 卡在 SCM/TZ 校验；详见 `docs/modem.md` |

## 逐项说明

### 音频
- 12-13 的探测：`/dev/snd` 有节点，但声卡只有 Loopback；dmesg 里 `soundwire`/`rxmacro`/`txmacro`/`va_macro` 全是 deferred probe：
  `wait for supplier .../i2s2-active-state`、`rxmacro not ready`、`txmacro not ready`、`va_macro: unable to get macro clock`。
- 说明：codec/功放驱动在，但设备树的 pinctrl/时钟没齐，且用户态需要 ASoC machine driver + UCM 才能出声。
- 这之后（包括 12-14 的相机 DT 补丁）**没有任何"已出声"的验证记录**，所以仍按未通算。

### 相机
- 三个传感器驱动都已编进内核并正常 bind：`21-003d → s5khmx`（主摄 → csiphy3）、`23-0036 → ov13b10`（→ csiphy2）、`22-0010 → s5k3t2`（→ csiphy4），镜头 `ak7375 21-000c`。
- 手工建链 `s5khmx → msm_csiphy3 → msm_csid0 → msm_vfe0_rdi0 → /dev/video2`，各级统一 `SGRBG10_1X10/3008x2256`；`VIDIOC_STREAMON` 返回 `-1 (Broken pipe)`、落盘 0 字节。sensor 开 `test_pattern=1` 一样失败。
- 失败瞬间无新 dmesg；`clk_summary` 里 `gcc_qmip_camera_rt_ahb_clk`、`gcc_qmip_camera_nrt_ahb_clk`、`gcc_camera_xo_clk`、`gcc_camera_sf_axi_clk` 全为 0 且 `no_connection_id` → camss 没给相机子系统上电上时钟。
- 结论：卡在 DT 的 `camss@ac6a000` 时钟/power-domain；应用层装相机 App 无解。下一步见 `docs/KERNEL-NEXT.md`。

### 传感器
- `/sys/bus/iio/devices` 只有 PMIC ADC。加速度/光线/磁力计挂在 I²C/SPI 上，主线的 DTS 没有对应节点（或总线没打开）。
- 要真正补上，需要从 Android 的 vendor DTBO（导出包 `04-系统备份/dtbo_a.img`，构建机的 `dts/thyme_overlay.dts`、`dts/vendor_boot.dts` 可直接反编译参考）里找出 sensor 节点，再移植到主线 DTS 重编 boot。

### 电池 / 充电
- 12-16 真机：`/sys/class/power_supply/` 只有 `tcpm-source-psy-c440000.spmi:pmic@2:typec@1500`，没有 `capacity`/`status`/`voltage_now` 可读的电池节点。
- `/sys/bus/platform/drivers/pm8150b-battery/` 只有 `bind/uevent/module`，没有绑定设备；`/sys/bus/platform/devices/battery` 的 OF compatible 是 `simple-battery`（只是电池参数描述，不是电量计）。`c440000.spmi:pmic@2:charger@1000` 也没有 driver 绑定。
- 结果：电量百分比、充电状态、电流/电压都读不到；`thyme-svc`/`thyme-sysinfo`/`thyme-hw`/`desktop-welcome` 与 `thyme-battery` 只能降级显示 `?` 或“未找到节点”。修复要在 DT/驱动层补充电器与电量计节点，见 `docs/KERNEL-NEXT.md` 第 5 节。

### 振动
- 内核里 `pm8xxx-vibrator` / `pwm-vibra` 的节点不是工作路径；实际可用的路径是 12-14 固化的 `/root/vib` 工具：写 `0x04=0x42`（RTP）后灌样，**不要写 `0x05 GO`**（100ms 内回 `0x43`、不振）。
- `thyme-hw` 已改为：检测到可执行 `/root/vib` 即报“可用（用户态工具）”，不再只找 `timed_output`。
- 12-16 复核：`/root/vib` 在重做根后曾丢失，用仓库 `scripts/vib.c` 在手机上 `gcc -O2 -o /root/vib scripts/vib.c -lm` 重新编出，运行返回 0、寄存器状态与 12-14 一致；已恢复到 `/root/vib`。

### 蜂窝 / SIM
- 见 `docs/modem.md`：内核 QRTR/WWAN/MHI/remoteproc 齐、固件齐，卡在 `qcom_q6v5_pas: error -22`（SCM/TZ 认证）。
- 下一步不是装 ModemManager，而是先让基带 remoteproc 起来（esoc/Sahara 路线或社区未签名固件），步骤见 `docs/KERNEL-NEXT.md`。

## 现阶段能做什么

- **USB 摄像头**：UVC 免驱，插上出现新 `/dev/videoN`（`v4l2-ctl --list-devices` 确认），现有 X11 桌面可直接预览。
- **传感器替代**：旋转由 `thyme-orient` 手动切（需 root 的 xrandr + libinput 变换矩阵，见设置中心）；亮度走 `/sys/class/backlight`。
- **振动**：用 `/root/vib 180 60 0x7f` 这类调用；没有系统级触感反馈 API。
- **电量**：`thyme-battery`（本仓库新增）或 `cat /sys/class/power_supply/*/capacity`。

> 所有“未通”项都在内核设备树/驱动层，装软件绕不过去。修改前先备份 boot，回滚见 `README.md` 的备份表。
