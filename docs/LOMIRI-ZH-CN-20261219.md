# Lomiri 汉化 + Morph 浏览器适配屏幕（2026-12-19）

## 背景

手机（thyme）已跑 Lomiri 0.2.1（Ubuntu 24.04 noble rootfs）。系统界面是英文；Morph 浏览器（morph-browser 1.1.0）打开后网页按桌面宽度渲染、不适配 1080×2340 的竖屏。

## 汉化：改了什么

| 层 | 怎么做 |
|---|---|
| locale | `/etc/locale.conf`（=/etc/default/locale 软链）改成 `LANG=zh_CN.UTF-8`、`LANGUAGE=zh_CN:en`；再写 `~/.config/environment.d/10-locale.conf`（phablet 与 root）兜底 systemd 用户会话。`zh_CN.utf8` 原本已在 `locale -a` 里。LightDM 读 /etc/locale.conf 给会话设环境，重启会话后 `lomiri` 进程的 env 里是 `LANG=zh_CN.UTF-8` |
| 翻译文件 | noble 的 Lomiri 包**根本没带 zh_CN 的 .mo**（`qml-module-lomiri-components` 只装了 149 个语言目录，还缺 `lomiri-ui-toolkit.mo`；`dpkg -V` 报缺失）。Ubuntu 的 `language-pack-zh-hans` 只覆盖 main 仓库的包（413 个 .mo 落在 `/usr/share/locale-langpack/zh_CN/`），不含 Lomiri。→ 从 UBports 上游取 `.po` 自己 `msgfmt` 到 `/usr/share/locale/zh_CN/LC_MESSAGES/`：`lomiri.mo`（199 条）、`lomiri-ui-toolkit.mo`（50 条）、`lomiri-system-settings.mo`（690 条）、`morph-browser.mo`。po 原件存在仓库 `l10n/zh_CN/` |
| 字体 | 系统已有 Noto CJK（`fonts-noto-cjk`），无需再装 |
| 生效 | 以 phablet 身份 `systemctl --user set-environment LANG=zh_CN.UTF-8 LANGUAGE=zh_CN:en` 后 `systemctl --user restart lomiri.service`（外壳进程重启，当前会话环境变量直接变了；不重启整机） |

复现脚本：`scripts/lomiri-zh-browser-fix.sh`（locale → 编 .mo → 改浏览器配置 → 设会话环境并重启 lomiri.service）。

注意：nm 手机重启后 /etc/locale.conf 会保留；/usr/share/locale 下的 .mo 也保留（在 rootfs 上）。只有 /tmp 是 tmpfs 会丢。

## Morph 浏览器适配屏幕

1. 配置：`/home/phablet/.config/morph-browser/morph-browser.conf` 里
   - `autoFitToWidthEnabled=true`（页面自动缩放以适应宽度；原来是 false）
   - `setDesktopMode=false`（保持移动版 UA/布局）
2. 窗口尺寸：实测 Lomiri 外壳会强制设置窗口几何为 360×759 逻辑像素（逻辑屏 411×891，缩放 2.625 → 实际 945×1993 物理像素），默认 `BrowserWindow.qml` 写的 `units.gu(100)×units.gu(75)` 会被外壳覆盖，窗口本身不会超出屏幕；所以没有改 QML，保持原版文件（改动尝试已回滚）。
   - 在浏览器进程里 `units.gu(1)=8`（而外壳里是 21；qtwayland 下按 screen dpi 算），`Screen.width=137/devicePixelRatio=9`（分像素单位），不是 411 逻辑像素——写 QML 补丁时不要拿这些值当像素用。
3. 坑：从 ssh 直接拉起 `morph-browser` 会因为环境里没有 `DISPLAY`，在 `QtSystemInfo` 的 `QScreenSaver → XGetScreenSaver` 空 Display 段错误（gdb 已确认）。**从 Lomiri 应用抽屉启动没问题（LAL 会带 `DISPLAY=:0`）**；手工测试要加 `DISPLAY=:0`，并把 fd 上限提高（phablet 默认 `ulimit -n 1024` 太小，QtWebEngine 会报 inotify/EMFILE）。
4. 建议（未做）：给 phablet 加 `/etc/security/limits.d/90-phablet.conf`（`nofile 65536`）以及 `/etc/sysctl.d/` 里 `fs.inotify.max_user_instances=512`，避免 QtWebEngine 的 file watcher 报错。