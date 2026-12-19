# Lomiri（Ubuntu Touch）相机组件 · 现状与缺口分析

日期：2026-12-19
设备：小米 10S（thyme），Ubuntu 24.04 rootfs + Lomiri 0.2.1（昨天起已能进 Lomiri 桌面）

## 结论

**Lomiri 侧原本装不上也没法"开箱"用相机**，缺的不只是一个 App 包，而是三层。
**2026-12-19 晚已从源码把 App 编出来装进 Lomiri 并成功拉起**（见第 0 节），剩下挡在"能取景/拍照"前面的是平台与内核两层：

| 层 | 缺什么 | 证据 |
|---|---|---|
| 应用 | ~~`lomiri-camera-app` 和 `qml-module-qzxing` / `libqzxing3` 不在 Ubuntu 24.04（noble）源里~~ → **已从源码编译安装**（`/usr/bin/lomiri-camera-app`、`/usr/local/lib/libqzxing.so`） | `apt-cache policy lomiri-camera-app` → Candidate: (none)；`apt-cache search qzxing` → 空 |
| 平台 | QtMultimedia 的相机后端 | Ubuntu Touch 在 Android/Halium 机上靠 `qtubuntu-camera` 的 `aalCamera` 插件走 Android HAL；主线内核没有 HAL，Qt 5.15 只剩 GStreamer 后端（`libqt5multimedia5-plugins`） |
| 内核/驱动 | 曝光/增益/对焦控制、ISP | ~~相机 node 只吐 10-bit Bayer packed（`pgAA` 等 RAW），驱动没暴露任何 V4L2 control~~ → 更正：video node 没控制，但子设备有 `exposure`(s5khmx) 与 `focus_absolute`(ak7375)；**无模拟增益、无 ISP**；`pgAA` 为前 4 字节高 8 位 + 第 5 字节 2bit LSB 打包（见第 5 节） |

## 0. 本轮已落地：编译 + 安装 + 拉起

- **运行时依赖已装**：`qml-module-qtsensors qml-module-qtpositioning qml-module-qt-labs-settings qml-module-usermetrics qml-module-qtgraphicaleffects qml-module-qtquick-layouts libqt5multimedia5-plugins gstreamer1.0-tools gstreamer1.0-plugins-bad`
- **QZXing 3.3.0**：从 Debian orig 源码包编成**共享库** `libqzxing.so`（1.6 MB）→ `/usr/local/lib/` + 头文件 `/usr/local/include/qzxing/`。⚠️ 必须 `-DBUILD_SHARED_LIBS=ON`：默认出 `libqzxing.a` 静态库，而 lomiri-camera-app 用 `-DQZXING_LIBRARY` 走 `Q_DECL_IMPORT` 链接动态库。
- **lomiri-camera-app 4.2.1**：`cmake -DCLICK_MODE=OFF -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_PREFIX_PATH=/usr/local` 编译 ~1 分钟，`make install` 装到 `/usr/bin/lomiri-camera-app`、`/usr/share/lomiri-camera-app/`、`/usr/share/applications/lomiri-camera-app.desktop`、各语言 `.mo`。cmake 找不到 `QZXing.pc` 时走 fallback 找到 `/usr/local/lib/libqzxing.so` + `/usr/local/include/qzxing`。
- **启动方式**（要用 Lomiri 会话的环境，否则没 Wayland/DBus）：
  ```sh
  P=$(pgrep -f "lomiri --mode=full-shell" | head -1)
  while IFS= read -r l; do export "$l" 2>/dev/null; done < <(tr '\0' '\n' < /proc/$P/environ | grep -v '^_=')
  /usr/bin/lomiri-camera-app &
  ```
- **运行结果**：进程存活、QML 全量加载（Lomiri.Components 的 Panel.qml / ViewFinderView / ViewFinderOverlay / MediaInfoDialog 等均已实例化并出帧），说明应用层已通。
- **运行时日志暴露的缺口**（`/root/lca-run.log`）：
  - `No media control support for org.qt-project.qt.cameraflashcontrol/5.0`、`…cameraexposurecontrol/5.0` → QtMultimedia 的 V4L2/GStreamer 后端连上了 camera 设备，但设备没有闪光灯/曝光控制；
  - `Unable to query the parameter info: QCameraImageProcessingControl::{WhiteBalancePreset,ColorTemperature,ContrastAdjustment,SaturationAdjustment,BrightnessAdjustment,SharpeningAdjustment} : "Inappropriate ioctl for device"` → V4L2 ioctl 都返回 ENOTTY（RAW sensor 驱动本来就没这些 control）；
  - `qml: updateViewfinderResolution: viewfinder resolutions is not known yet.` + `No viewfinder frames` → 取景器拿不到分辨率和帧（media link 默认 disabled + `pgAA` 不被 v4l2src 认，见第 2 节）；
  - `APP_ID isn't set, the handler can not be registered` → 手动起进程没走 lomiri-app-launch，从桌面图标点进去才带 APP_ID（不影响显示）。
- 复现脚本：`scripts/lomiri-camera-build.sh`（`deps / qzxing / qzxing-install / app / app-install / run`）。源码改放 `/root/lcapp`、`/root/qzxing-src`（`/tmp` 是 tmpfs，重启就没了）。
- 踩坑：`make -j8` 编 QZXing 会把整机拖到失联（ping 不通、串口打不开），须 `nice -n 10 make -j2` 后台跑。

## 1. 应用层：为什么 apt 装不上

- noble 的 Lomiri 软件集只打了这些 App：calculator / clock / docviewer / filemanager / gallery / mediaplayer / music / terminal / morph-browser / system-settings。**没有 camera**。
- Debian forky 有 `lomiri-camera-app 4.2.1-1`（arm64 二进制包 1.2 MB），但依赖里 `libexiv2-28`、`user-session-migration`、`libqzxing3`、`libstdc++6 (>= 14)` 在 noble 都没有（noble 是 libexiv2-27），装 Debian 包会破依赖。→ **只能从源码编**。
- 上游仓库（`gitlab.com/ubports/development/apps/lomiri-camera-app`，GitHub 有镜像）：HEAD 4.2.1，`debian/control` 的构建依赖 17 项、运行时 QML 模块 13 项。

### 源码构建依赖对照（noble 实测）

| 依赖 | noble 状态 |
|---|---|
| qtbase5-dev / qtdeclarative5-dev / qtmultimedia5-dev / qtquickcontrols2-5-dev / libqt5svg5-dev | ✅ 已装 |
| libexiv2-dev（0.27.6） | ✅ 已装（源码用 `EXIV2_VERSION` 宏分版本，0.27 走 `AutoPtr` 分支） |
| libusermetricsinput-dev / libgl-dev / pkgconf / gettext | ✅ 已装 |
| **QZXing（3.3）** | ❌ noble 没有 → ✅ 已从 Debian orig 源码包 `qzxing_3.3.0+dfsg.orig.tar.xz` 编成共享库装到 `/usr/local` |
| `libqt5multimedia5-plugins`（gstreamer 后端） | ✅ 已装 |
| QML 模块：qml-module-qtsensors / -qtpositioning / -qt-labs-settings / -usermetrics / -qtgraphicaleffects / -qtquick-layouts | ✅ 已装 |
| `lomiri-app-launch` / `content-hub` / `qml-module-lomiri-*` | ✅ 已装（Lomiri 主体时装的） |

### 上手步骤（源码在 /root/lcapp、/root/qzxing-src，也可直接用 `scripts/lomiri-camera-build.sh`）

```sh
# 1) QZXing：必须共享库（-DBUILD_SHARED_LIBS=ON），否则默认出静态库，App 链接不上
cd /root/qzxing-src/src && rm -rf build && mkdir build && cd build
cmake .. -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=ON -DQZXING_MULTIMEDIA=ON -DQZXING_USE_QML=ON -DQZXING_USE_DECODER_QR_CODE=ON
nice -n 10 make -j2
install -m644 libqzxing.so* /usr/local/lib/ && ldconfig
install -d /usr/local/include/qzxing
install -m644 ../QZXing.h ../QZXing_global.h ../QZXingImageProvider.h ../CameraImageWrapper.h ../ImageHandler.h ../QZXingFilter.h /usr/local/include/qzxing/

# 2) lomiri-camera-app：cmake 模式关掉 CLICK（按 debian/rules）
cmake -S /root/lcapp -B /root/lcapp/build -DCLICK_MODE=OFF -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release -DCMAKE_PREFIX_PATH=/usr/local
nice -n 10 make -C /root/lcapp/build -j2 && make -C /root/lcapp/build install
```

> 注意：第一次用 `make -j8` 在手机上编 QZXing 时整机失联（ping 不通、COM5 打不开），需物理重启；后续改成 `nice -n 10 -j2` 并 `nohup` 写日志。

## 2. 平台层：QtMultimedia 相机后端断在哪

- `lomiri-camera-app` 的 QML 全程用标准 QtMultimedia `Camera`（`import QtMultimedia 5.9`）+ `CameraApp` C++ 辅助类，**不直接用 libcamera**。
- 在 Ubuntu Touch Android 机上，这个 `Camera` 由 `qtubuntu-camera` 提供的 `aalCamera` 插件落到 Android camera HAL（UBports 官方文档：*QtUbuntu-Camera provides the aalCamera plugin to QtMultimedia … access Android device cameras*）。
- 主线 Linux 没有 Android HAL：noble 里 `apt-cache search qtubuntu` 为空，也没有 `cameraplugin-aal`（Debian 里它也只有 armel/armhf）。
- 剩下的路是 Qt 5.15 的 **GStreamer 后端**（`libgstcamerabin.so`，靠 `gstreamer1.0-plugins-bad` 的 camerabin + `v4l2src`）。它的问题：
  - `v4l2src` 只认 GStreamer 有映射的 V4L2 像素格式，**不认 `pgAA`**（10-bit Bayer GRGR/BGBG packed）；
  - `v4l2src` 不会去配 media 拓扑：冷启动后 `msm_csiphyX → msm_csidX → msm_vfeX_rdiX` 的 link 全是 disabled，格式也是默认 1920×1080 UYVY；
  - 即便取到流，也是 RAW Bayer，没人做 demosaic / 3A。

## 3. 内核/驱动层：相机能出帧，但不是"可用相机"

已验（12-18）：`s5khmx` + `SGRBG10_1X10/3008x2256` → `pgAA`，`v4l2-ctl --stream-mmap` 单帧 8482560 B 正常落盘。缺的：

1. **3A / ISP**：sensor 驱动 `v4l2-ctl -l` 为空，没有任何曝光、增益、对焦控制；抓到的帧是暗噪点。`ak7375` 的 VCM 对焦也未接。
2. **多摄切换**：还只通了主摄 s5khmx；s5k3t2（前摄）、ov13b10（超广角）未验证取流。
3. **media 管线自配置**：现在必须靠 `scripts/cam-capture.sh` 手工 `media-ctl -l/-set-v4l2`；任何想用 `/dev/video2` 的程序（包括未来的 GStreamer 后端）都需要先跑这一步。可用 udev/systemd unit 或一个 `cam-prep.sh` 兜底。
4. **libcamera**：手机上有 `libcamera0.2`（noble 0.2.0），但无 qcom 的 pipeline handler（sm8250 的 camss 支持在 libcamera 主线才刚起步），也没有对应软 ISP / IPA。

## 4. 和"能用的相机"之间差的东西（优先级）

1. ~~运行时 QML 模块 + `libqt5multimedia5-plugins`（apt 一行）~~ ✅
2. ~~编 QZXing + 编 lomiri-camera-app，装进 Lomiri，确认 App 能起、能枚举到设备~~ ✅（能起，QtMultimedia 也认到了 camera 设备，但无控制、无取景帧）
3. 写 `cam-prep.sh`：开机配好 csiphy3→csid0→vfe0_rdi0 的 link 和 `SGRBG10_1X10/3008x2256` 格式（现在只有手动 `scripts/cam-capture.sh`）
4. 真正的取景/拍照：~~需要 libcamera（或自写 GStreamer 插件）把 `pgAA` 转成可显示格式并加 3A —— 这是独立工程~~ → **已落地**（见第 5 节：`cam-prep.sh` + `thyme-cam`，纯 C/V4L2，不需要 libcamera）

## 5. 2026-12-19 深夜：media 管线固化 + pgAA→RGB + 3A 已落地

> 修正第 3 节两条旧结论：
> - **sensor 有曝光控制**。`v4l2-ctl -d /dev/video2 -l` 是空的，但控制项挂在**子设备节点**上：
>   `/dev/v4l-subdev26`（`s5khmx 21-003d`）有 `exposure`（`V4L2_CID_EXPOSURE`，8..2351 行，默认 2351）和
>   `horizontal_flip`/`vertical_flip`；**没有模拟增益**。`/dev/v4l-subdev27`（`ak7375 21-000c`）有
>   `focus_absolute`（`V4L2_CID_FOCUS_ABSOLUTE`，0..1023）——VCM 对焦是能用的。
>   实测曝光控制有效：同场景 exposure 8→2351，亮像素数（>黑+8）从 6 涨到 20199，峰值 94→153。
> - **`pgAA` 的字节布局不是 MIPI RAW10 的内存序**（不是"低 8 位在 b0..b3、高 2 位在 b4"）。
>   实测是**前 4 字节 = 4 个像素的高 8 位（bit9..2），第 5 字节 = 各像素的低 2 位（2bit/像素）**：
>   `pixel_i = (byte_i << 2) | ((byte4 >> (2*i)) & 3)`，i=0..3。
>   证据：按这个顺序解出来黑电平正好是 64（byte_i≈0x10=16 → 16<<2=64，Samsung 10-bit 黑电平目标 64），
>   低 2 位是 ±1.5 LSB 噪声；按 MIPI 顺序解出来只有 2 位有效、低位恒 0x10，整帧全是"噪点"。
>   按正确顺序解出来 + 拉伸即见真实画面（暗房间里手电/灯的反光与墙沿）。

### 新增脚本 / 工具（`scripts/`，手机上装在 `/usr/local/bin/`）

| 文件 | 作用 |
|---|---|
| `cam-prep.sh` | 幂等配管线：开 `msm_csiphy3:1→msm_csid0:0`、`msm_csid0:1→msm_vfe0_rdi0:0` 两条 link；给 `s5khmx`/`csiphy3`/`csid0` 两个 pad 设 `SGRBG10_1X10/3008x2256`；video 节点设 `pgAA 3008x2256`。节点用 `media-ctl -e` 和 `/sys/class/video4linux/*/name` 定位后打印（`SENSOR_DEV=/dev/v4l-subdev26 VCM_DEV=/dev/v4l-subdev27 VIDEO=/dev/video2`） |
| `thyme-cam.c` | 单文件 C 工具（`gcc -O2 -o thyme-cam thyme-cam.c -lm`）：V4L2 mplane mmap 4 缓冲取流 → 解包 pgAA 成 16-bit Bayer → 3A → 双线性去马赛克 → 2×2 缩小 → 写 PPM(P6)。手机上 1 帧含处理约 0.1 s（8 帧 0.9 s） |
| `cam-snap.sh` | `cam-snap.sh out.png [--af --target 180 ...]`：prep → thyme-cam → `convert` 转 PNG |

### 3A 实现（thyme-cam）

- **AE**：目标 `--target`（默认 128，10-bit 去黑后亮度；满量程 959）。读整帧 Gr/Gb/R/B 均值（去黑 64，跳过 32px 边框），算
  `eff = luma_raw * dgain`，误差 `ratio = target/eff` 在 log 空间按 0.45 阻尼调整总增益 `P = exp * dgain`：
  先尽量抬高真实曝光 `exposure = clamp(P, 8, 2351)`，到顶后再抬数字增益 `dgain = clamp(P/2351, 1, 16)`；
  过曝时先降数字增益回到 1，再降 exposure。曝光子设备控制下一帧生效，阻尼 0.45 约 5~10 帧收敛（实测 torch 补光下：第 1 帧 dgain 1.96 eff=55 → 第 8 帧 4.39 eff=124 → 收敛 125.6，target 128）。
- **AWB**：灰世界：`wr = Gmean/Rmean, wb = Gmean/Bmean`，限幅 [0.33, 3.0]，IIR（0.7 旧 + 0.3 新）；亮度 G<4 时跳过防止暗场乱跳。去马赛克后逐通道乘。
- **AF**（`--af`，需 `--vcm`）：绿像素网格平均绝对梯度（中心 60% 区域）做清晰度；VCM `focus_absolute` 先 0..1023 step 64 粗扫（17 点，每次停顿 180 ms），再从最优 ±16/±8/±4 细化，取最大者。
  **实测局限**：唯一能拍到的场景太暗且无纹理（暗房），清晰度 0.89~0.95 基本是噪声，AF 能跑完并正确写入 VCM（读回 832），但真正对焦需要白天/有纹理场景验证。
- **实拍验证（手电补光 `white:flash` brightness=200）**：`thyme-cam --frames 10 --target 180` → dgain 6.18、wb 1.81/1.89，
  得到一张 1504×1128 可读的 RGB 图（暗室墙面/墙角、顶部紫色指示灯、右侧手电光斑），见 `build/cam3a/inst.png`。
  **不补光的暗环境**：luma_raw≈0.4，AE 数字增益顶到 16× 也只能到 eff≈6，图几乎全黑——因为驱动没有模拟增益，这是硬件/驱动上限，不是 3A 的 bug。

### 使用（手机 root）

```sh
thyme-cam-prep                                   # 配管线，打印节点
thyme-cam --frames 10 --target 128 --out /tmp/a.ppm   # 取景 10 帧收敛后存最后一帧
convert /tmp/a.ppm /tmp/a.png
# 或： thyme-cam-snap /tmp/a.png --af --target 180
# 暗环境补光拍：echo 200 > /sys/class/leds/white:flash/brightness; 拍完 echo 0 > 同文件
```
参数：`--frames N --out FILE --prefix P`（每帧 P000.ppm…看 AE/AWB 收敛过程）`--target F --black N --exposure N --no-ae --no-awb --af --white F --quiet --video/--sensor/--vcm`。
默认节点 `/dev/video2 /dev/v4l-subdev26 /dev/v4l-subdev27`。

### 仍未做 / 下一步

- 没接进 `lomiri-camera-app`（QtMultimedia 的 GStreamer 后端不认 pgAA、不会配 media link；要接得写自定义 GStreamer 源插件或让 App 走 libcamera——目前直接用 `thyme-cam` 拍/看）
- 没有实时预览窗口（`thyme-cam` 每帧写文件；后续可加循环写 `/dev/shm/preview.ppm` 再用 QML/显示程序刷）
- 无模拟增益/无 PDAF：暗光只能靠曝光行数+数字增益；AF 仅对比度爬山
- 多摄未接：s5k3t2（前摄 csiphy4/cci1）/ ov13b10（超广角 csiphy2）只有节点未见链路与模式表，未取流过
- 关流后 exposure/focus 值会被驱动恢复默认（下一次运行仍读回实际值即可）