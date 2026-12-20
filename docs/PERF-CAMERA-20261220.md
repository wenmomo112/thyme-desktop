# 系统卡顿根因 & 相机取景/拍照落地（2026-12-20）

真机：小米 10S（thyme，Lomiri / Ubuntu Touch 24.04 移植，1080×2340，骁龙 870 / Adreno 650）。
对应提交：本文件所在提交（`fix(camera+perf): ...`）。

---

## 一、卡顿：根因是「所有 Qt/EGL 应用都在用 llvmpipe 软件渲染」

### 现象
- 打开相机等任意 QtQuick 应用时，整机明显发卡；`top -H` 可见每个应用进程里有 8 个 `llvmpipe-N`
  线程各吃 20~27% CPU，相机 app 整进程 400%+ CPU。
- Lomiri 合成器（shell）本身**是 GPU 加速的**（`freedreno / FD650 / GLES 3.2 Mesa 25.2.8`），
  所以桌面滑动尚可，但一开应用就卡。

### 根因链
1. Lomiri（Mir Wayland 前端）通过 `zwp_linux_dmabuf_v1` **只宣告 version 3**，没有
   `zwp_linux_dmabuf_feedback_v1`（v4 才有），也没有 `wl_drm`（`wayland-info` 实测）。
2. Mesa 25.2.8 的 Wayland EGL 平台（`platform_wayland.c`）在：
   - `zwp_linux_dmabuf_v1` 版本 < 4 → 无法 `get_default_feedback` 拿不到 `main_device`；
   - 且没有 `wl_drm` 可回退（`HAVE_BIND_WL_DISPLAY` 路径）
   时，`dri2_dpy->fd_render_gpu` 保持 -1 → `loader_get_driver_for_fd(-1)` 失败
   （日志：`libEGL warning: failed to get driver name for fd -1`、
   `MESA-LOADER: failed to retrieve device information`）→ 回退到 **swrast / llvmpipe 软件光栅**。
3. 附带发现：本机内核 DRM 驱动 uevent 为 `DRIVER=msm_dpu`，而 Mesa 驱动表里叫 `msm`
   （`drmGetVersion` 返回已归一成 `msm`），不是主因——已写 `LD_PRELOAD` 垫片
   `scripts/thyme-drm-uevent-fix.c`（改写 uevent + `drmGetVersion`）验证过，单靠它仍 llvmpipe，
   因为卡在 dmabuf feedback 缺失。该垫片**仅作排障遗留**，未做全局启用（默认不加载，别装进
   `/etc/environment`）。
4. 其它已排除：`MESA_LOADER_DRIVER_OVERRIDE=msm|freedreno`、turnip Vulkan（
   `TU ... VK_ERROR_INCOMPATIBLE_DRIVER`）、zink（`ZINK: failed to choose pdev`）均不可用。

### 已做的缓解（已部署到手机）
- `/etc/environment` 与 `/home/phablet/.config/environment.d/20-thyme-perf.conf` 增加
  `LP_NUM_THREADS=2`，并 `systemctl --user set-environment LP_NUM_THREADS=2`：
  限制每个应用的 llvmpipe 线程数从 8 → 2，给 shell 与前台应用留出核心。
- 实测：通过启动器（`lomiri-app-launch lomiri-camera-app`）启动相机后进程环境里
  `LP_NUM_THREADS=2`、`QT_GSTREAMER_CAMERABIN_VIDEOSRC=thymecamsrc` 均已生效，
  整进程 CPU 由 ~400% 降到 ~270~320%（含取景解码+拍照）。

### 彻底解决需要（未做，后续）
- 升级 Mir/Lomiri，使 Wayland 前端宣告 `zwp_linux_dmabuf_feedback_v1`（dmabuf v4 feedback），
  或提供 `wl_drm`；或
- 重编 Mesa 增加「无 feedback 时回落 `/dev/dri/renderD128`」的补丁。
  在此之前所有 Qt 应用只能软件渲染，`LP_NUM_THREADS=2` 是最小代价的止血。

---

## 二、相机：取景 + 拍照已真正生效

### 组件
- `scripts/gst-thymecamsrc.c`（v2，已装机 `/usr/lib/aarch64-linux-gnu/gstreamer-1.0/libgstthymecam.so`）
  GStreamer 源插件 `thymecamsrc`：`/dev/video2`（msm_vfe0_video0，pgAA 3008×2256，10-bit Bayer GRBG）
  → 4 线程按行并行解包 → 2×2 超像素去马赛克 → 整数 8.8 定点双线性缩放 → RGB 输出（给 camerabin
  的 `viewfinderbin-queue` 消费）；12 fps 固定节拍；每 4 行采样做 AE（曝光/数字增益）与 AWB。
- `/usr/local/bin/thyme-cam-prep`：一次性准备 8 条 media 链路、s5khmx 曝光/增益初值、ak7375 VCM
  等（幂等；日志 `/tmp/thyme-cam-prep-<uid>.log`，按 euid 区分 root/phablet，修复原先 root 写不了
  phablet 日志文件的问题）。
- `/usr/share/applications/lomiri-camera-app.desktop`：`Exec=` 改为
  `env QT_GSTREAMER_CAMERABIN_VIDEOSRC=thymecamsrc lomiri-camera-app %u`（原文件备份 `.orig`）。
- `/home/phablet/Pictures/camera.ubports/` 属主修正为 `phablet:phablet`（原先 root 建目录导致
  phablet 存图报 `CameraBin error: Error while writing to file`，「资源忙或不可用」）。

### 实测（真机）
- 取景：`lomiri-app-launch lomiri-camera-app`（即应用启动器同一条路径）后 9 秒截图，
  上半屏实时画面（天花板/灯）随镜头变化，AE 把画面从很暗拉到可见
  （`screenshots/camera-perf-20261220/camera-launcher-viewfinder-0816.png`）。
- 拍照：在屏幕下方中央（540,2050）点一下，2 秒内
  `/home/phablet/Pictures/camera.ubports/IMG_00000003.jpg`（1920×1080，301 KB，phablet 所有）落盘，
  内容与取景一致（`screenshots/camera-perf-20261220/camera-shutter-tap-IMG_00000003.jpg`）。
  此前自动产生的 `IMG_00000001.jpg` 亦为有效 1920×1080 JPEG。
- 独立验证：`gst-launch-1.0 thymecamsrc num-buffers=30 ! fakesink` 30 帧 2.8 s，
  12 fps、每帧 CPU 约 130~180 ms，日志 `frame N: luma=.. exp=.. dgain=.. wb=../..` 正常。

### 已知限制
- 相机 app 的**界面控件（快门按钮、顶栏模式切换等 QML 覆盖层）不可见**：窗口内只有
  1080×608 的 16:9 取景画面，其余区域空白（黑色/白色，取决于启动方式）。
  但触控仍生效——点屏幕下方中央仍会触发快门并出图（说明覆盖层存在只是没画出来，
  疑与软件渲染下 Lomiri Components 面板/纹理绘制或窗口高度 `units.gu(80)` 布局有关，
  未继续深挖）。手动启动带 `APP_ID` / `APP_DESKTOP_FILE_PATH` 也一样。
- 视频录制、音频未适配；分辨率固定 1920×1080@12fps。
- 相机 app 在 llvmpipe 下 CPU 偏高（见上节）；关掉相机后即释放。

---

## 三、复现/维护命令
```bash
# 启动器同一路径启动相机（phablet）
runuser -u phablet -- env XDG_RUNTIME_DIR=/run/user/32011 \
  DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/32011/bus \
  lomiri-app-launch lomiri-camera-app
# 确认插件与环境生效
tr '\0' '\n' < /proc/$(pgrep -x lomiri-camera-a)/environ | grep -E 'LP_NUM_THREADS|QT_GSTREAMER'
# 停止
pkill -x lomiri-camera-a
# 插件独立测试
gst-launch-1.0 thymecamsrc num-buffers=30 ! fakesink
```