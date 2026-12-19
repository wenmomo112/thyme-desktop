# Lomiri 状态栏汉化 + 全面屏手势灵敏度（2026-12-20，thyme / 小米10S）

## 一、状态栏（下拉指示器面板）未汉化

**现象**：从屏幕顶部下拉（或应用内右缘内滑）弹出的指示器面板里，标签和条目都是英文：
Notifications / Rotation / Keyboard / Bluetooth / Network / Flight Mode / Wi-Fi / Wi-Fi settings… / Sound / Battery / Date & Time / System。

**原因**：本机 rootfs 被精简过，`/usr/share/locale/*/LC_MESSAGES/*.mo` 几乎被删光
（`/usr/share/locale/zh_CN/LC_MESSAGES/` 只剩 40 个：Qt `.qm`、之前汉化补的 `lomiri.mo` 等 4 个、xfce 几个）。
`dpkg -l` 里 `lomiri-indicator-network`、`ayatana-indicator-*` 都带 `zh_CN/LC_MESSAGES/*.mo` 的文件清单，
但磁盘上文件不存在（`dpkg -V` 报 missing），指示器只能回退英文。
语言环境本身没问题：lomiri 与指示器进程都是 `LANG=zh_CN.UTF-8`、`LANGUAGE=zh_CN:en`。

**修复**：`scripts/lomiri-statusbar-zh-fix.sh`
- `apt-get download` 对应的 Ubuntu noble 包，`dpkg-deb -x` 只抽出 `zh_CN/LC_MESSAGES/*.mo` 安装到
  `/usr/share/locale/zh_CN/LC_MESSAGES/`：`lomiri-indicator-network`、`ayatana-indicator-{power,sound,datetime,bluetooth,keyboard,messages,session,display}`、`ayatana-common` 共 9 个 `.mo`。
- `systemctl --user restart` 各指示器服务（不重启 secret-agent）；如面板缓存未刷新，再 `restart lomiri.service`。
- 备注：之前 `lomiri-zh-browser-fix.sh` 编译的 `lomiri.mo` 已覆盖外壳自身文案（如“没有正在运行的应用”）。

**验证**（重启指示器 + lomiri.service 后，顶部下拉）：标签为 通知/旋转/键盘/蓝牙/网络/声音/电池/时间和日期/系统，
条目为 飞行模式/Wi-Fi/Wi-Fi 设置…（见 `screenshots/lomiri-statusbar-gesture-20261220/3-*.png、4-*.png`）。

## 二、全面屏边缘手势不敏感

**原因**：Lomiri 触摸边缘热区宽度来自 gsettings `com.lomiri.Shell edge-drag-width`（单位 gu，
本机 GRID_UNIT_PX=21 → 1 gu = 21 物理像素）。`Shell.qml` 中 `edgeSize = units.gu(settings.edgeDragWidth)`，
传给 `Launcher`（左缘抽屉）和 `Stage`（右缘）的 `dragAreaWidth`。默认 **2 gu = 42 px**（约 2.6 mm），
手指稍离开边缘就滑不出来。另有 `edge-barrier-*` 仅作用于鼠标指针，不影响触摸。

**修复**：`scripts/lomiri-gesture-tune.sh [gu]`（默认 5）
`gsettings set com.lomiri.Shell edge-drag-width 5` → 105 px 热区，GSettings 绑定实时生效并持久化到 phablet dconf。

**实测**（触摸注入 + 截图）：
| 设定 | 热区 | 从边缘内 x 起滑 | 结果 |
|---|---|---|---|
| 默认 2 gu | 42 px | x=60 px 右滑 | 打不开抽屉（`1-*.png`） |
| 4 gu | 84 px | x=75 px 右滑 | 打开抽屉（`1b-*.png`） |
| **5 gu（采用）** | 105 px | x=100 px 右滑 | 打开抽屉（`2-*.png`） |

右缘内滑（打开/关闭指示器面板或应用概览）同样正常。

## 备注
- 诊断期间一次全量 `dpkg -V` 把手机拖到无响应，强制重启后恢复；后续避免在手机上做全盘校验。
- 截图目录：`screenshots/lomiri-statusbar-gesture-20261220/`。