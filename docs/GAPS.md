# 差距清单：这台手机现在离"能当主力机"还有多远

对照对象：Android 12（原厂）、Ubuntu Touch / Lomiri、postmarketOS + Phosh、Sailfish OS。
更新时间：**2026-12-16**（旧版 12-14 上午的结论已更正，口径以工作日志为准）。

## 1. 已经追平的

| 能力 | 现状 | 说明 |
|---|---|---|
| 显示输出 | 1080×2340@90Hz，DRM 直出 | 原生分辨率、原生刷新率 |
| 触控定位 | 1:1 绝对映射，误差 1px | 与成熟系统同一条 libinput 路径（udev 常驻） |
| 中文输入 | fcitx5 拼音，候选窗可用 | GTK/Qt 应用通，纯 X 程序缺 XIM |
| 虚拟键盘 | xvkbd，贴底 1080×400 | 时间/大小可调 |
| 息屏 | 背光 + DPMS，不动内存/CPU | 需求定制，取舍合理 |
| 电源键 / 电源菜单 | 短按切屏、长按弹菜单 | 状态机 + 抖动窗口，实测 |
| 网络 | WiFi6 5GHz + 静态 IP + SSH | 实测稳定 |
| 振动 | `/root/vib`（AW8697 RTP） | 12-16 在真机上重编并验证（ID=0x97，SYSST=0x10/SYSCTRL=0x42），源码 `scripts/vib.c` |
| 服务巡检 | `thyme-svc` | 12-16 真机修复（旧文件末尾带 CR 导致 dash 语法错误，守护从未跑起来），修复版已验证常驻 |
| 视频硬解 | qcom-iris | `/dev/video0,1` |

## 2. 明显缺口（按影响排序）

| # | 缺口 | 影响 | 现状 / 补法 |
|---|---|---|---|
| 1 | **无音频通路** | 放不了歌、录不了音、没有提示音 | 只有 Loopback；CS35L41×2 与 wcd938x 已 probe，但 rxmacro/txmacro soundwire deferred probe；补 DT pinctrl + ASoC machine driver + UCM，工作量最大 |
| 2 | **无手机形态 UI** | 只能当"小电脑"用，不是"手机" | XFCE：无手势、通知中心、多任务切换、应用抽屉；换 Wayland 合成器（Phosh/wlroots）或上 Lomiri |
| 3 | **无锁屏 / 无权限模型** | 物理接触即 root；USB 一插就是免密 root shell | 加 slock/light-locker 或自建锁屏；init 的 CDC-ACM shell 改为登录或关闭 |
| 4 | **无相机可用性** | 有节点不能出图 | 三颗 sensor 已 bind，但 camss/VFE 起流 Broken pipe、camcc 时钟全 0；改 DT camss 时钟/power-domain 重编 boot + libcamera 用户态 |
| 5 | **无移动网络 / SIM** | 不能通话/短信/移动数据 | PIL 固件 `-22` 卡在 SCM/TZ；可走 esoc/Sahara 路线或未签名固件；ModemManager/libqmi 未装 |
| 6 | **无传感器** | 不能自动旋转/抬手亮屏/环境光 | iio 只有 PMIC ADC；DT 补 sensor 总线与节点 |
| 7 | **无 systemd 单元 / OTA** | 服务靠 shell + 20s 轮询；每次重启手动选启动项；升级只能重刷 | 迁移 systemd 或轻量 init；做 A/B 或 rsync 差量 |
| 8 | **电量 / 充电状态读不到** | 面板没有电量百分比/CPU 内存条；欢迎页曾显示空值 | 12-16 真机确认：`/sys/class/power_supply` 只有 `tcpm-source-psy-*`，`pm8150b-battery` 驱动未绑定、无 `capacity` 节点。脚本已做降级显示（`?` / 未找到节点 + `thyme-battery`）；根因在内核 DT/驱动层，需补充电器与电量计节点 |
| 9 | **无应用生态** | 没有手机 App，只能用桌面程序 | 属定位选择：当随身 Linux 服务器/DevBox 可接受 |
| 10 | **纯 X 程序打不了中文** | `xterm` 等输入法失效 | 装 `fcitx5-frontend-xim` 或全面转向 GTK/Qt 应用 |
| 11 | **USB 存储不可用** | `g_mass_storage` probe -22 | 未做 |

## 3. 主观评价

- **完成度**：一台能触屏、中文、可投屏的 Linux 桌面 + 随身服务器（SSH/终端/浏览器/文件/任务管理）。
- **不适合**：当主力手机（无音频、无相机、无蜂窝、无手势、无锁屏）。
- **最值得继续投入的两件事**：① 音频通路（决定"能不能当播放器/语音终端"），② 手机形态 UI 与锁屏（决定"像不像手机 / 是否安全"）。

## 4. 风险提示

- `fastboot reboot` / `poweroff` / sysrq 在 agent 侧是被拦的；重启靠长按电源 12~15 秒，再在 Boot Menu **选第 2 项**（sda35）。
- 根文件系统在 `userdata`（/dev/sda35），`fastboot -w` 或刷官方包会直接抹掉整个系统。
- boot 回滚：`boot-cam2.img`（相机内核，MD5 `FB102E26…`）与 `boot-wifi.img`（当前，MD5 `F85B046C…`）都在导出包 `05-启动镜像/`。
- 导出包的 `cust-root` 快照不是完整 rootfs（只有 37MB，`usr/local/bin` 下仅 `wifi`），手机挂了无法只靠它恢复桌面；需要另行全量备份 `/`。

## 5. 相机：驱动齐全但起不了流（2026-12-14 实测）

- 三个传感器驱动都编进内核且正常 bind：`21-003d → s5khmx`（主摄，→ csiphy3）、`23-0036 → ov13b10`（→ csiphy2）、`22-0010 → s5k3t2`（→ csiphy4）。
- 手工建链：`s5khmx → msm_csiphy3 → msm_csid0 → msm_vfe0_rdi0 → /dev/video2`，各级统一 `SGRBG10_1X10/3008x2256`，video 节点设 `pBAA/3008x2256`；`VIDIOC_STREAMON` 返回 `-1 (Broken pipe)`，落盘 0 字节。
- sensor 切内部测试图案（`test_pattern=1`）后结果一样 —— 不是传感器不出数据，是 VFE 起流失败。
- 失败瞬间 `dmesg` 无新日志；`clk_summary` 里 `gcc_qmip_camera_rt_ahb_clk`、`gcc_qmip_camera_nrt_ahb_clk`、`gcc_camera_xo_clk`、`gcc_camera_sf_axi_clk` 全是 `0` 且 `no_connection_id` —— camss 没有给相机子系统上电/上时钟。
- 结论：卡在 camss/VFE 与 DT（camcc 时钟、power-domain）。**在应用层装任何相机 App 都只会黑屏**；下一步见 `docs/KERNEL-NEXT.md`。

## 6. 音频现状（12-13 探测，之后未复测）

- `sound` / `soundwire` / `codec` 在 12-13 的 dmesg 里 deferred probe：`wait for supplier .../i2s2-active-state`、`rxmacro not ready`、`txmacro not ready`、`va_macro: unable to get macro clock`。
- CS35L41 功放 ×2（i2c-3 0x40/0x42）与 wcd938x codec 已 probe；`/dev/snd` 存在但声卡只有 Loopback。
- 需要 DT 补 pinctrl（rx/tx-swr-active-state、i2s2 active）/时钟，再补 ASoC machine driver + UCM；步骤见 `docs/KERNEL-NEXT.md`。

## 7. 2026-12-16 真机复核补记

- **面板**：真机是 8 个 launcher（终/键/文/设置/中英/投屏/网/全部设置）+ 时钟；仓库 `xfconf/xfce4-panel.xml`、8 个 `.desktop`、`icons/a-*.png` 已按真机同步。
- **脚本分叉**：`desktop`（`dbus-run-session`）、`kbd-toggle`（读 `/etc/thyme-kbd-font`）、`thyme-allsettings`（`GDK_DPI_SCALE=0.72`）、`thyme-cast`（`-listen 127.0.0.1`）等以真机版为准，仓库已同步；`thyme-files`、`vib.c` 已收回仓库。
- **电池**：没有电量计/充电器 `power_supply` 节点；`pm8150b-battery` 驱动目录无绑定设备，`/battery` 是 `simple-battery` 描述节点。电量显示只能降级，等内核补齐（见 `docs/KERNEL-NEXT.md` 第 5 节）。
- **相机**：thyme-hw 现场确认三颗 sensor 驱动已 bind（s5khmx、s5k3t2、ov13b10），其余同第 5 节。
- **服务巡检**：旧 `/usr/local/bin/thyme-svc` 末尾 `esac\r` 导致语法错误、守护未运行；已替换为修复版并验证 `once` 返回 0、常驻进程存在。
