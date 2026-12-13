# artifacts —— 过程中的屏幕证据

全部是从手机 `/dev/fb0` 直接 dump 的原始帧（`dd if=/dev/fb0`），不是截屏软件产物；早期几张是内核日志刷屏时的屏幕照片/搬移图。

| 文件 | 阶段 | 说明 |
|---|---|---|
| `screens/01-kernel-boot-screen.jpg` | 内核 | 主线内核第一次输出到 msmdrmfb，`tryN no udc yet` 还在 |
| `screens/02-kernel-tail-rotated.jpg` | 内核 | 同一帧旋转 90° 后，能看到 framebuffer console 的尾部 |
| `screens/03-kernel-log-tail-0.jpg`<br>`screens/04-kernel-log-tail-1.jpg` | 内核 | 日志尾部两段，用于确认 USB gadget 注册位置 |
| `screens/05-fb-detail-zoom.jpg` | 显示 | 1:1 像素放大，验证 1080×2340 32bpp 没有色偏与行错位 |
| `screens/06-xorg-raw-fb-native.jpg`<br>`screens/07-xorg-after-rot.jpg` | X11 | Xorg 起来前后同一块屏的原始帧，用来判定旋转方向 |
| `screens/10-desktop-first-paint.jpg` | 桌面 | 第一次成形的桌面（tint2 面板 + 壁纸） |
| `screens/11-desktop-panels.jpg` | 桌面 | 面板高度/图标间距调整后 |
| `screens/12-desktop-iteration-5.jpg`<br>`screens/13-desktop-iteration-7.jpg` | 桌面 | 中途两版，触控还没改成绝对定位，点哪都偏 |
| `screens/14-desktop-touch-1to1.jpg` | 触控 | 换成 libinput 绝对定位后，点击与落点 1:1 |
| `screens/15-desktop-final.jpg` | 桌面 | 最终桌面形态 |
| `screens/16-desktop-with-kbd.jpg` | 输入 | 虚拟键盘弹出，面板自动让位 |
| `screens/20-ime-candidate-window.jpg`<br>`screens/21-ime-crop.jpg` | 输入法 | fcitx5 拼音候选窗第一次出现 |
| `screens/22-ime-pinyin-crop.jpg`<br>`screens/23-ime-pinyin-final-crop.jpg` | 输入法 | 候选窗配色与字号调整前后 |
| `wallpaper/thyme-wall.jpg` | 素材 | 这台机器用的壁纸（百里香叶），1043×2260 |

`screens/` 里的图片都压过：最长边 1100 px、JPEG q82，体积从几 MB 降到几十到两百多 KB，避免仓库被截图撑大。
