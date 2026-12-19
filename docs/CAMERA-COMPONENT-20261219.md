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
| 内核/驱动 | 曝光/增益/对焦控制、ISP | 相机 node 只吐 10-bit Bayer packed（`pgAA` 等 RAW），驱动没暴露任何 V4L2 control；首帧 10-bit 值域 min 3 / max 964 / mean 49，整帧噪点 |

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
4. 真正的取景/拍照：需要 libcamera（或自写 GStreamer 插件）把 `pgAA` 转成可显示格式并加 3A —— 这是独立工程