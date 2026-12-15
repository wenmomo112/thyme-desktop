# 下一步内核工作：音频、相机、蜂窝、传感器

> 2026-12-16 整理。这四项都已定位到“内核设备树/驱动”层，应用层绕不过去。
> 本仓库只放结论与可复现步骤；**内核源码树、DTS 修改与 boot 打包脚本不在本仓库**（在工作日志里提到的构建机 `linux-thyme` 树上，
> 上游基线是 sunflower2333/linux 7.2-rc5 + sm8250 主线移植）。动手前先备份当前 `boot_a`（`boot-wifi.img`，MD5 `F85B046C5309C1D36CDA1A4E9CB9754E`）。

## 0. 通用流程（每次改 DT 都按这个来）

```sh
# 在手机上核对当前状态
media-ctl -p -d 0            # 相机拓扑
cat /proc/asound/cards       # 音频
cat /sys/kernel/debug/clk/clk_summary | grep -iE 'cam|camera'
dmesg | grep -iE 'camss|soundwire|rxmacro|txmacro|va_macro|q6v5_pas|esoc|remoteproc'

# 在构建机上
# 1) 修改 arch/arm64/boot/dts/qcom/sm8250-xiaomi-thyme*.dtsi / dts
# 2) make ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- Image dtbs
# 3) 用 pack-bootimg.py（v1 header，page=2048，Image.gz + 追加 DTB，cmdline 沿用现值）重新打包
# 4) fastboot --set-active=a && fastboot flash boot_a build/<新镜像>.img
# 5) 开机（Boot Menu 选第 2 项 sda35）→ 跑对应验证命令
# 6) 失败就刷回 boot-wifi.img / boot-cam2.img，不要连续试错把 a 槽打到 unbootable
```

## 1. 音频（优先级最高，工作量最大）

**现状**：只有 Loopback；`soundwire/rxmacro/txmacro/va_macro` 全部 deferred probe。

**检查命令**
```sh
cat /proc/asound/cards
ls -l /dev/snd
dmesg | grep -iE 'sound|codec|swr|macro|cs35l|wcd938|lpass|q6afe|q6apm|audioreach'
```

**改哪里**
1. DTS：补 lpass 音频子系统的 pinctrl 状态（`i2s2-active-state`、`rx-swr-active-state`、`tx-swr-active-state`）、
   `lpass_audio_cc` / `va_macro` 时钟与 `soundwire@3210000`、`soundwire@3230000`、`codec@3370000` 的 power-domain/时钟引用；
   对照上游 `sm8250.dtsi` 与真实乐金/小米同 SoC 机型（如主线已支持音频的 sm8250 设备）的节点写法。
2. 驱动：确认 `CONFIG_SND_SOC_QCOM`、`CONFIG_SND_SOC_QCOM_SDW`、`CONFIG_SND_SOC_WCD938X`、`CONFIG_SND_SOC_CS35L41` 都在（12-13 的 config 已有 `SND_SOC_QCOM*` 与 `SND_SOC_QCOM_SDW`）；
   如缺 ASoC machine driver（`qcom,sm8250-sndcard` 或 audioreach 方案），需在 `sound/soc/qcom/` 里补/启用。
3. 用户态：安装 `alsa-utils`，配置 UCM（alsa-ucm-conf 的 Qualcomm 方案），配置文件放 `/usr/share/alsa/ucm2/Qualcomm/...`。

**验收**：
```sh
aplay -l                      # 出现非 Loopback 的 card/device
speaker-test -D plughw:0,0 -t sine -f 440 -l 1
alsamixer -c 0                # 能看到 Speaker/HPH 等 kcontrol 且音量可调
```

## 2. 相机（DT camcc → 用户态）

**现状**：sensor bind、media 链路 OK；`VIDIOC_STREAMON` Broken pipe，camcc 时钟全 0。

**检查命令**
```sh
media-ctl -p -d 0
v4l2-ctl --list-devices
cat /sys/kernel/debug/clk/clk_summary | grep -i cam
dmesg | grep -iE 'camss|csiphy|camcc|cam_cc|camcc'
```

**改哪里**
- 在 `camss@ac6a000` 节点补 camcc（camera clock controller）所需时钟与 power-domain：
  12-14 的失败日志点名了 `gcc_qmip_camera_rt_ahb_clk`、`gcc_qmip_camera_nrt_ahb_clk`、`gcc_camera_xo_clk`、`gcc_camera_sf_axi_clk`
  全为 0 且 `no_connection_id`。需要比对 `sm8250.dtsi` 中 `camss` 的 `clocks`/`clock-names`/`power-domains`/`interconnects`，
  以及 `camcc`（cam_cc）节点是否 status=okay、是否被引用；同时确认 `csiphy`、`cci` 的时钟/regulator。
- 起流成功后用户态：主线用 libcamera（构建机已有 libcamera-src，`-Dudev=disabled` 扫 `/dev/media*` 可枚举），
  配 `cam -l` / `qcam`，再考虑 GTK 相机 App。

**验收**：
```sh
media-ctl -d 0 --set-v4l2 '"...":0[fmt:SGRBG10_1X10/3008x2256]'
v4l2-ctl -d /dev/video2 --set-fmt-video=width=3008,height=2256 --stream-mmap --stream-to=/tmp/raw.bin --stream-count=1
# 非 0 字节且帧内容非全黑（sensor test_pattern=1 时不依赖光照）
```

## 3. 蜂窝 / SIM（esoc 路线）

**现状**：`remoteproc0..3` 全 offline；`modem_a` 的 PIL 分片已搬到 `/lib/firmware/qcom/sm8250/umi/`，`squash` 后仍 `-22`。

**下一步**
1. 先走 `remoteproc3`（esoc / SDX55M，Sahara + MHI，不经 qcom_q6v5_pas 的 SCM 校验）：确认 `esoc0` 驱动/firmware 路径（`sdx55m/sbl1.mbn` 已在位），看 `dmesg | grep -iE 'esoc|mhi|sahara|remoteproc'` 与 `ls /sys/class/wwan`。
2. 同时找同机型主线移植社区是否有可用的 modem 固件/release 线索；不要盲目改安全启动或信任链。
3. 基带 MHI 起来后：`apt install modemmanager libqmi-utils`（12-13 记录源里 1.23.4 / 1.35.2），再测 `mmcli -L`、SIM 与数据。

**验收**：`/sys/class/wwan/wwan0` 存在、`mmcli -L` 能列出 modem、`mmcli -m 0` 能看到 SIM。

## 4. 传感器（自动旋转/抬手亮屏/环境光）

**现状**：iio 只有 PMIC ADC。

**下一步**
1. 从 Android 设备树反查：导出包 `04-系统备份/dtbo_a.img`（或构建机 `dts/vendor_boot.dts`、`dts/thyme_overlay.dts`）里找 sensor 的 i2c/spi 从设备与 compatible（不同批次可能不同，必须按本机 DT 核实，不要猜型号）。
2. 对照主线 `sm8250.dtsi` 的 `i2c_*` / `spi_*` 节点，在 `sm8250-xiaomi-thyme*.dtsi` 里补对应总线与从设备节点、pinctrl、供电 regulator。
3. 确认内核 `CONFIG_IIO` 下对应芯片驱动已启用（如 `ls /sys/bus/iio/devices` 有新设备）。
4. 用户态：`iio-sensor-proxy` + 桌面旋转 hook，或由 `thyme-orient` 读取方向事件。

## 5. 电池 / 充电（电量计与充电器节点）

**现状（2026-12-16 真机）**：`/sys/class/power_supply` 只有 `tcpm-source-psy-*`；`/sys/bus/platform/drivers/pm8150b-battery/` 只有 `bind/uevent/module`、没有绑定设备；`/sys/bus/platform/devices/battery` 的 compatible 是 `simple-battery`（参数描述，不是电量计）；`charger@1000` 也没有 driver 绑定。电量/充电状态完全读不到。

**检查命令**
```sh
ls -l /sys/class/power_supply/
ls -l /sys/bus/platform/drivers/pm8150b-battery/
ls /sys/bus/platform/devices | grep -iE 'batt|charg|pm8150'
cat /sys/bus/platform/devices/battery/uevent
dmesg | grep -iE 'pm8150b|battery|charger|qpnp|fuel'
```

**改哪里**
- 对照上游 `sm8250.dtsi` 与同 SoC 机型：在 `c440000.spmi/pmic@2` 下补齐 `charger@1000` 与电量计（`compatible` 以 `drivers/power/supply/qcom_battmgr` / `pm8150b` 源码为准，例如 `qcom,pm8150b-battery`；分清 `simple-battery` 只是 `/battery` 参数节点）的 DT 节点、reg、中断、io-channels。
- 核对内核配置：`pm8150b_bat` 模块已在（driver 目录存在 `module` 软链），但仍需确认 charger/fuel gauge 所需驱动与依赖都启用。
- 绑定成功标志：`/sys/class/power_supply/` 出现带 `capacity`/`status` 的节点，`/sys/bus/platform/drivers/pm8150b-battery/` 出现设备软链。

**验收**
```sh
for d in /sys/class/power_supply/*; do echo "$d: $(cat $d/capacity 2>/dev/null) $(cat $d/status 2>/dev/null)"; done
thyme-battery -t
```
目前用户态脚本已做降级（`?` / 未找到节点），绑定成功后无需改脚本即可显示。

## 6. 安全收尾（用户态，成本低）

- 锁屏：装 `light-locker` 或 `slock`，与电源键/自动熄屏状态联动（注意本根没有 systemd/logind，需要单独确认 D-Bus 依赖）。
- USB 串口 root shell：当前是 init 阶段 `configfs` 建的 CDC-ACM 直接 exec shell，插上即免密 root。建议改成 `gettyle`/`login` 包裹，或在锁屏后禁用；同时确认 sshd 仅公钥登录。
- 这两条都属用户态，不需要等内核工作，但改动前先用 `/root` 备份脚本与 `cp` 原文件。
