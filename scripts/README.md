# scripts —— 设备侧脚本

两块内容：

- `harness/`：从 Windows 主机驱动手机的脚本。`rsh.ps1` 是最常用的那个（`ssh -i thyme_key` 直连 192.168.1.91，跑一条命令并回显）；`ser.ps1` / `serial.ps1` / `ser_raw.ps1` 抓 COM4 串口；`sendfiles.ps1` / `send-all.ps1` / `send-deb.ps1` 走 USB 往设备推包；`test_*.ps1` 是内核与镜像的验证矩阵（auth、vbmeta、dtb、gzip、cpio、ofw 等十二条，对应 `logs/boot-tests/`）。
- `lab/`：直接写在设备上跑的实验脚本，也是最终方案的来源。命名基本对应当时的迭代顺序：

  | 前缀 | 用途 |
  |---|---|
  | `desk-*`、`install-desktop.sh`、`setup-desktop.sh` | 桌面从空 X 到可用形态的几轮重构 |
  | `x-*`、`touch-*`、`deploy-touch.sh` | 触控：Xorg InputDevice → uinput 桥 → udev + libinput 绝对定位 |
  | `abs-*`、`inj-test.sh`、`evdump*` | 绝对坐标校验与 1 px 误差注入自测 |
  | `im-*` | fcitx5 安装、默认输入法切换、主题与字号 |
  | `kbd-*`、`term-swap.sh` | 虚拟键盘唤起/收起、终端替换 |
  | `svc-install.sh`、`init-*`、`thyme-boot*.sh` | 容器与守护常驻、initramfs init 的多版迭代 |
  | `screen-guard.sh`、`screen-test.sh` | 只关屏不冻系统的超时息屏 |
  | `probe-*`、`audit.sh`、`final-state.sh`、`polish.sh` | 现场探测与收尾核验 |

正式版脚本在仓库根目录的 `scripts/`（40+ 个文件，含 2026-12-16 真机复核后补回的 thyme-settings/thyme-orient/ime-toggle/thyme-files/thyme-battery/vib.c 与 8 个面板 launcher `.desktop`）；这里的 `lab/` 是它们的中间形态（含已废弃的 `touchbridge.c`），保留是为了让「为什么最后是这套」可追溯。

> 同步原则（2026-12-16 实测后）：`desktop` 必须用 `dbus-run-session` 起会话（否则 GTK 应用收不到输入法切换）；`kbd-toggle` 读 `/etc/thyme-kbd-font`；`thyme-allsettings` 带 `GDK_DPI_SCALE=0.72`；`thyme-cast` 用 `-listen 127.0.0.1`。改脚本前先和手机 `/usr/local/bin/` 对一遍。

> 2026-12-16 新增的键盘/电源脚本：`thyme-kbd`（虚拟键盘贴底满宽 + 窗口自适应；需要 `x11-utils`、`wmctrl`；2026-12-17 起启动 **Onboard Phone 布局**做手机输入法式键盘，`touch-input none`/`input-event-source GTK`/`key-synth XTest` 规避段错误）、`thyme-power`（无 systemd 的 reboot/poweroff/fastboot，直接走 `reboot(2)` syscall + sysrq 兜底）、`thyme-powermenu`（五项菜单）。`kbd-toggle` 现在只是 `exec /usr/local/bin/thyme-kbd toggle`。
