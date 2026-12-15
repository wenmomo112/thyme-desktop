# 发布指南：这个项目适合发在哪里

## 结论先说

**豆包开放平台（open.doubao.com）不适合。** 它是「插件 / Skill / 工作台」的分发市场，用户在里面装的是能在豆包里调用能力的插件（要 MCP endpoint 或 Skill 包）。我们这个是**真机移植 + 桌面部署**的工程，没有任何服务能在豆包里被调用，投上去只会卡在审核（缺可调用能力）。

这个项目真正的读者在三个地方：

| 平台 | 适配度 | 为什么 | 发什么 |
|---|---|---|---|
| **GitHub 仓库** | ★★★★★ | 有脚本、有文档、有复现步骤，天然该进版本库 | 整个 `thyme-desktop-project/`，MIT |
| **酷安（Coolapk）** | ★★★★★ | 受众就是「同机型玩机党」，小米 10S 有专门的机型板块 | 图文帖：截图 + 关键坑 + 仓库链接 |
| **少数派 / 掘金 / CSDN** | ★★★★ | 长文技术复盘，适合「为什么 evdev 会把触屏当触控板」这类内容 | 1200~2000 字带图技术文 |
| **XDA / postmarketOS wiki** | ★★★★ | 国际受众，thyme 属于 SM8250 家族，有共同话题 | 英文版 README + 精简帖子 |
| **B 站** | ★★★ | 桌面跑起来的 30 秒视频比图文有说服力 | 录屏，标题党一点 |
| 豆包开放平台 | ★ | 无「可被豆包调用的能力」 | 不建议 |

**推荐组合：GitHub 仓库（底座）→ 酷安发帖（拉人）→ 少数派/掘金长文（沉淀）。** 三处内容同源，仓库里放完整工程，帖子里放结论和链接。

## 酷安帖正文（可直接粘贴）

标题候选：
- 《把小米 10S 刷成 Ubuntu 桌面，能触摸、能打中文》
- 《小米 10S 主线 Linux 实战：从回 fastboot 到 1:1 触控》
- 《一台会自我修复的手机服务器：thyme + Ubuntu + Docker》

---
正文：

先说结论：这台小米 10S（thyme / M2102J2SC）现在跑的是 **Linux 7.2 主线内核 + Ubuntu 26.04 rootfs**，桌面是 Xorg + openbox + tint2，能用手指点、能打中文、闲置自动息屏，后台还常驻着 Docker 和两个服务。

**一、最难的其实不是内核**

自制内核刷进 `boot_a` 会 3~5 秒弹回 fastboot，试了六次才确认是 **boot header 版本**的问题：Android 12 的 v3 header 会被 ABL 拒绝，必须用 v1（page 2048、ramdisk_size 0、kernel 用 Image.gz 并追加 DTB、header_size 写在 offset 1644）。另外 A 槽不接受未签名镜像的 `fastboot boot`，只能 `flash boot_a`。

根文件系统没地方放，最后写进 `userdata`（`/dev/sda35`，ext4，222G）。作者 init 扫到 ext4 + 读到 `/etc/os-release` 后直接 `switch_root` 过去，这一步通了，屏幕才第一次出现 Ubuntu 的登录壳。

**二、触控：一个特别会误导人的坑**

现象是「手指划，指针会动，但永远不跟手」，第一反应都是驱动坏了。实际内核完全正常：`od -tu4 /dev/input/event3` 能抓到满屏的 `ABS_MT_*`。

真正的原因在 X 的输入栈：这块 `fts` 触摸屏**只上报多点事件，没有 `ABS_X/ABS_Y`**。`xf86-input-evdev` 遇到这种设备会把它当「绝对触控板」，内部做绝对→相对差分，所以指针只跟位移量走。日志里那句 `Found absolute touchpad` 就是证据。

试过绑 evdev、试过自己写 uinput 桥（把多点翻成单点绝对坐标），都不行——桥接之后 evdev 照样做差分。最后正解是**把 udev 跑起来**（`/usr/lib/systemd/systemd-udevd --daemon` + `udevadm trigger`），`xorg.conf` 里输入设备段全删，交给 libinput。日志变成 `libinput touchscreen catchall`，指针立刻跟手。

验证没靠手感，靠注入：造一个 uinput 设备喂坐标，(120,240) 落 (119,239)，(980,2200) 落 (979,2199)，误差 1px，变换矩阵是单位阵。

**三、桌面和输入法**

- 面板 tint2 底部 92px，四个自绘图标：终端 / 键盘 / 文件 / 浏览器
- 虚拟键盘 xvkbd 贴底 1080×400，字体顶到 34px，面板一键开合
- 输入法 fcitx5 + 拼音，**必须整条桌面跑在 `dbus-run-session` 里**，否则 GTK 应用收不到 IM 切换
- 终端从 xterm 换成 xfce4-terminal：Ubuntu 的 fcitx5 没带 XIM 模块，xterm 打不了中文

**四、息屏：只要不冻系统**

需求很明确——息屏但不清内存、不停 CPU。所以不能用 suspend。自己写了个 20 行的守护：空闲超过 180 秒就把背光写 0 + `xset dpms force off`，任何输入立刻 `force on` 并回写亮度。实测息屏时内存 1671/11409 MB、uptime 连续、容器照跑。

**五、它现在是什么水平**

显示和触控已经追平成熟系统（1080×2340@90Hz 直出、1:1 绝对映射）。差得最远的是**音频**（只有 Loopback，声卡 codec 没通）和**移动端 UI 语义**（没有手势、通知、多任务），后者要换 Wayland 合成器才谈得上。

一句话：现在它是一台「能跑 X 的 Linux 服务器 + 可触摸桌面」，当主力手机不够，当随身 DevBox 够用。

**六、想复现的话**

仓库里有 `desktop` / `desktop-session` / `thyme-svc` / `screen-guard` / `thyme-boot.sh` 全套脚本、xorg.conf、tint2 配置，以及四篇文档（启动链、触控排查全过程、电源与屏幕、差距清单）。

⚠️ 风险提示：根文件系统在 `userdata`，`fastboot -w` 或刷官方包会直接抹掉；`boot_a` 刷错就回 fastboot，务必先备份可用镜像。重启只能长按电源 12~15 秒，再在 Boot Menu **选第 2 项**（sda35 `ubuntu-rootfs`；第 1 项 sda29 救援根不可用）。

---

## GitHub 发布步骤

```bash
cd thyme-desktop-project
git init -b main
git add .
git commit -m "feat: thyme mainline Linux desktop on Xiaomi 10S"
# 建空仓库后
git remote add origin https://github.com/<你的账号>/thyme-desktop.git
git push -u origin main
```

发布时建议：
- 仓库描述：`Xiaomi Mi 10S (thyme) → mainline Linux + Ubuntu + touch-friendly desktop`
- Topics：`xiaomi-10s` `thyme` `sm8250` `mainline-linux` `ubuntu` `x11` `libinput` `postmarketos`
- 首图用 `screenshots/f_a.jpg`（桌面），第二张 `f_b.jpg`（键盘），第三张 `im-demo3-crop.jpg`（拼音候选窗）

## 各平台的差异处理

| 平台 | 要改的地方 |
|---|---|
| 酷安 | 标题带机型；正文控制在 1500 字内；图片 3~5 张；结尾放仓库链接 |
| 少数派 | 开头加一段「为什么做这件事」；去掉玩机黑话；补一张启动链示意图 |
| 掘金 / CSDN | 突出「evdev vs libinput」的技术分析，代码块保留，标题偏技术 |
| XDA | 英文，重点是 boot header 与 AVB 那两段，附 dmesg |
| B 站 | 录 30 秒：解锁 → 桌面出现 → 手指点图标 → 键盘弹出 → 打「你好」 |
