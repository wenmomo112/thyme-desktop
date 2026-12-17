# Sunshine + Moonlight 串流说明（2026-12-17）

本文记录用 Sunshine + Moonlight 替代卡顿的 x11vnc/noVNC 链路的实测结果、限制和自动化脚本。

## 1. 环境

- 设备：小米 10S（thyme），Ubuntu 24.04 arm64，Xfce/Xorg `:0`。
- 手机端：Sunshine `2026.914.233613-1+ubuntu24.04`。
- 电脑端：Moonlight Qt Portable `6.2.0`，Windows x64。
- 网络：同一局域网，手机静态地址 `192.168.1.91`。

Sunshine 安装后没有可用的 systemd 服务，因此使用 `scripts/sunshine-start` 手动准备 X11、运行时目录、CPU 策略后启动。

## 2. 性能结论

当前内核/Mesa 下没有可用的 VAAPI/NVENC/Vulkan 硬件编码器，Sunshine 实际使用：

```text
Found H.264 encoder: libx264 [software]
```

实测：

- 原生 `2340x1080@30fps`、20 Mbps：CPU 约 254%，实际约 11fps，主机处理平均约 177ms。
- `1170x540@30fps` + `sw_preset=ultrafast` + `min_threads=6`：静态桌面可到 30fps。
- 竖屏原生 `540x1170@30fps`、10 Mbps、8 核在线：约 30fps，主机处理平均约 28.7ms，网络延迟约 1ms，无丢帧。

## 3. 横屏旋转限制

日常 Xorg 根屏幕为 `2340x1080`，物理面板模式是 `1080x2340`，通过 XRandR `left` 旋转为横屏。

Sunshine 的 X11/KMS 采集后端按未旋转的物理输出采集，日志中表现为：

```text
Streaming display: DSI-1 with res 1080x2340 offset by 0x0
```

Moonlight Windows 客户端没有画面旋转选项，因此当前稳定方案是：**串流前临时切回竖屏原生方向，退出后恢复原横屏方向和触摸矩阵。**

## 4. 自动化脚本

### 手机端

- `scripts/sunshine-start`：设置 `HOME`、`DISPLAY`、`XAUTHORITY`、`XDG_RUNTIME_DIR`，尝试上线 CPU、设置 performance governor、关闭 DPMS，然后启动 Sunshine。
- `scripts/thyme-sunshine-orient in`：
  1. 保存当前方向到 `/run/thyme-sunshine-prev-orient`；
  2. `thyme-powersave set 8`；
  3. 创建 `/run/thyme-cast-active`；
  4. 切换到 `normal` 竖屏并同步触摸屏变换矩阵。
- `scripts/thyme-sunshine-orient out`：
  1. 恢复之前保存的方向（默认 `left`）；
  2. 清理投屏活跃标记；
  3. 恢复省电守护自动模式；
  4. 同步触摸矩阵。

### Windows 端

- `scripts/thyme-sunshine-connect.ps1`：连接前通过 SSH 执行 `thyme-sunshine-orient in`，等待 Moonlight 退出后执行 `out`。
- `scripts/thyme-sunshine-connect.bat`：双击启动 PowerShell 脚本。
- `scripts/thyme-sunshine-restore-landscape.bat`：Moonlight 异常退出、方向未恢复时手动恢复横屏。

已验证的 Moonlight 参数：

```text
stream 192.168.1.91 Desktop
  --resolution 540x1170 --fps 30 --bitrate 10000
  --display-mode windowed --absolute-mouse
  --video-codec H.264
```

性能浮层会遮挡小分辨率画面，因此启动脚本默认不带 `--performance-overlay`；需要排障时可临时加回。

## 5. 配对与管理接口

Sunshine Web 管理端口为 `47990/tcp`，局域网访问：

```text
https://<手机IP>:47990
```

新版 PIN 配对流程需要先通过已认证接口获取活动 `pairing_id`，再提交 PIN、设备名和该 ID。配对成功后 Moonlight 会保存客户端凭据。

默认应用为 `Desktop`。Sunshine 配置和应用列表位于：

```text
/root/.config/sunshine/sunshine.conf
/root/.config/sunshine/apps.json
```

## 6. 开机自启

合并版 `scripts/thyme` 的 `cmd_boot()` 已加入：桌面启动后检测 `/usr/local/bin/sunshine-start`，若 Sunshine 未运行则延迟拉起。

部署时按既有流程由 `thyme-consolidated/a.py`、`b.py`、`c.py`、`d.py` 拼接为单文件 `thyme`，做 AST 检查后覆盖 `/usr/local/bin/thyme`。

## 7. 兜底链路

旧 x11vnc/noVNC 链路继续保留：

- noVNC 端口：`6080`
- VNC 端口：`5901`
- 服务管理：`thyme-cast start|stop|restart|status|url`

面板“投”按钮尚未改接 Sunshine，当前 Windows 端使用独立快捷方式启动。

## 8. 尚未完成

- 真实鼠标、键盘、绝对坐标和触摸回传手感验收。
- Moonlight 崩溃或 Windows 强制重启后的手机侧看门狗自动恢复横屏。
- Sunshine 音频采集；当前 PulseAudio 会话权限未打通。
- 面板入口改为 Sunshine / 双链路菜单。
- 稳定后将 Sunshine 日志级别从 `debug` 调回 `info`。
