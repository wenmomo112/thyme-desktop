# 差距清单：这台手机现在离"能当主力机"还有多远

对照对象：Android 12（原厂）、Ubuntu Touch / Lomiri、postmarketOS + Phosh、Sailfish OS。

## 1. 已经追平的

| 能力 | 现状 | 说明 |
|---|---|---|
| 显示输出 | 1080×2340@90Hz，DRM 直出 | 原生分辨率、原生刷新率 |
| 触控定位 | 1:1 绝对映射，误差 1px | 与成熟系统同一条 libinput 路径 |
| 中文输入 | fcitx5 拼音，候选窗可用 | GTK 应用全通 |
| 虚拟键盘 | xvkbd，贴底 1080×400 | 时间/大小可调 |
| 息屏 | 背光 + DPMS，不动内存/CPU | 需求定制，取舍合理 |
| 网络 | WiFi6 5GHz + 静态 IP + SSH | 实测稳定 |
| 常驻服务 | Docker × 2 + 守护巡检 | 掉线自愈 |

## 2. 明显缺口（按影响排序）

| # | 缺口 | 影响 | 补法 |
|---|---|---|---|
| 1 | **无音频 codec**（只有 Loopback） | 放不了歌、录不了音、没有提示音 | 补 ASoC machine driver + UCM 配置，工作量最大 |
| 2 | **无手机形态 UI**（无手势、无通知、无多任务切换） | 只能当"小电脑"用，不是"手机" | 换 Wayland 合成器（Phosh/wlroots）或上 Lomiri |
| 3 | **纯 X 程序打不了中文**（无 XIM） | `xterm`、部分老程序输入法失效 | 装 `fcitx5-frontend-xim` 或全面转向 GTK/Qt 应用 |
| 4 | **无相机用户态** | `/dev/video0/1` 只是节点 | 需要 CamX/Halide 或 libcamera + ISP 调通 |
| 5 | **无锁屏/无权限模型** | 物理接触即 root | 加 `slock`/`light-locker`，SSH 保持仅公钥 |
| 6 | **无 systemd 单元** | 服务靠 shell 脚本 + 20s 轮询，启动慢一拍 | 迁移到 systemd（本机已装 systemd 二进制，可启用） |
| 7 | **无 OTA** | 升级只能重刷 rootfs | 做 A/B 或 rsync 差量 |
| 8 | **无自动旋转** | 横屏需手动 `xrandr` | 接加速度计 + `iio-sensor-proxy` |
| 9 | **无电池/温度 UI** | 只能 `cat /sys/class/power_supply/*` | tint2 executer 脚本显示电量 |
| 10 | **亮度无 UI** | 只能改配置 | 面板加滑杆/快捷键 |

## 3. 主观评价

- **完成度**：相当于"一台能跑 X 的 Linux 服务器 + 可触摸桌面壳"。日常 SSH/Docker/终端工作流已经可用。
- **不适合**：当主力手机（无音频、无相机、无手势）。
- **适合**：当随身 Linux 服务器 / 学习 ARM 移植的实验平台 / 备用机上的 DevBox。
- **最值得继续投入的两件事**：① 音频通路（决定"能不能当播放器/终端"），② Wayland 合成器（决定"像不像手机"）。

## 4. 风险提示

- 平台层封死了 `fastboot reboot` / `poweroff` / sysrq，重启只能长按电源 12~15 秒，再在 Boot Menu 选第 1 项
- `boot_a` 一旦刷错就是回 fastboot；务必保留 `backup/2026-12-13-working/` 里的 `boot_a-thyme-menu.img`（sha256 `c8f0cefd…b4094`）
- 根文件系统在 `userdata`，`fastboot -w` 或刷官方包会直接抹掉整个系统

## 5. 相机现状（2026-12-14 实测，未解决）

- 三个传感器的驱动都在内核里（`CONFIG_VIDEO_S5KHMX=y`、`CONFIG_VIDEO_S5K3T2=y`、`CONFIG_VIDEO_OV13B10=y`），而且**都正常 bound**：
  `21-003d → s5khmx`（主摄，→ csiphy3）、`23-0036 → ov13b10`（→ csiphy2）、`22-0010 → s5k3t2`（→ csiphy4）。
- 手工建链：`s5khmx → msm_csiphy3 → msm_csid0 → msm_vfe0_rdi0 → /dev/video2`，各级格式统一 `SGRBG10_1X10/3008x2256`，video 节点设成 `pBAA/3008x2256`，`VIDIOC_STREAMON` 仍然返回 `-1 (Broken pipe)`，落盘 0 字节。
- 把 sensor 切到内部测试图案（`test_pattern=1`）后结果一样 —— 所以不是"传感器没出数据"，而是 VFE 起流就没成功。
- 失败瞬间 `dmesg` 一行新日志都没有；`/sys/kernel/debug/clk/clk_summary` 里 `gcc_qmip_camera_rt_ahb_clk`、`gcc_qmip_camera_nrt_ahb_clk`、`gcc_camera_xo_clk`、`gcc_camera_sf_axi_clk` 全是 `0` 且 `no_connection_id` —— **camss 没有给相机子系统上电/上时钟**。
- 结论：卡在 camss / VFE 与 DT（camcc 时钟、power-domain）这一层，**在应用层装任何相机 App 都只会黑屏**。下一步要做的是比对 DTS 里 `camss@ac6a000` 的时钟/电源域引用，改 DT 后重编 boot。