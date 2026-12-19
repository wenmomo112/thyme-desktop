# 系统设置（lomiri-system-settings）界面适配屏幕 — 2026-12-20

设备：小米 10S（thyme，Lomiri / Ubuntu Touch 24.04 移植），1080×2340 物理屏，
`GRID_UNIT_PX=21`，Qt Wayland dpr=3，逻辑屏 360×759。

## 现象

从应用抽屉打开“系统设置”：

- 起初看起来“正好铺满屏”（其实是列表样式，右侧物理 x≈1047 处有一条竖分割线）；
- 点击任何条目（Wi-Fi、蓝牙、声音、背景…）界面没有任何变化，只有条目短暂变灰；
- 顶部下拉/飞行模式开关等“开关类”控件反而能响应。

截图（修复前）：`screenshots/settings-scaling-20261220/0-before-list-layout-wifi-highlighted.png`、
`0b-before-from-drawer.png`、`0c-before-column-divider-1047px.png`（右栏被挤出屏幕）。

## 根因

与 Morph 浏览器同源：**Lomiri 用物理像素给 Wayland 窗口下发 configure(1080×2277)**，
Qt 把它当逻辑像素，QML 看到的窗口宽度 = 1080（而可见只有 360 逻辑单位）。

lomiri-system-settings 1.1.0 的 `MainWindow.qml`（编译进二进制 qrc）：

```qml
USSAdaptivePageLayout {
    layouts: [ PageColumnsLayout {
        when: width >= units.gu(90)          // gu=7 → 630；1080 ≥ 630 → 平板双栏
        PageColumn { preferredWidth: units.gu(50) }   // 350 → 物理 1050 ≈ 分割线 1047
        PageColumn { fillWidth: true }
    } ]
}
```

- 1080 宽 → 触发**双栏/平板布局**：左栏固定 `gu(50)`≈350 逻辑单位（物理 1047），右栏只剩 10 逻辑单位
  挤在屏幕最右边（那条竖线+缝隙里的分隔线就是被压扁的右栏）；
- 点击条目时 `loadPluginByName()` 把详情页 push 到**右栏** → 详情页其实加载了（日志可见
  `qml-plugins/wifi/PageComponent.qml` 等），但只显示 30 物理像素宽的一小条，肉眼以为“没反应”；
- 之前的 `libthymewlscale.so`（v3）只缩放触摸坐标，没改窗口尺寸，所以怎么点都看不到页面。

## 修复（不改二进制，全靠 LD_PRELOAD 垫片）

`scripts/thyme-wlscale.cpp`（v4）在原触摸缩放之外新增一个钩子：

1. `QWindowSystemInterface::handleGeometryChange<DefaultDelivery>`
   —— 当 `dpr>1.5` 且请求的矩形宽度 `> 1.5 × 逻辑屏宽`（即 1080 那个假尺寸）时，把它除以 dpr
   收敛成 **360×759**；QML 自带的隐式尺寸（315×630，已是逻辑值）不动。
2. `QWindowSystemInterface::handleTouchEvent<DefaultDelivery>`
   —— 只要 `dpr>1.5` 就把触摸点 ÷dpr（v3 需要 `window width > screen*1.5` 才生效，窗口收敛后
   该条件不再成立，故简化）。release 事件 `window==nullptr` 用缓存系数。

窗口变成 360 逻辑宽后：`width(360) < units.gu(90)(630)` → **单栏手机布局**，图标宫格（3 列）铺满屏幕，
详情页正常推入。

安装/注入（已在手机执行，脚本可重复跑）：

```sh
sh scripts/morph-scaling-fix.sh            # 编译装 /usr/local/lib/thyme/libthymewlscale.so
                                           # 给 morph-browser.desktop 与 lomiri-system-settings.desktop
                                           # 的 Exec 前加 env LD_PRELOAD=...
```

`/usr/share/applications/lomiri-system-settings.desktop`：
`Exec=env LD_PRELOAD=/usr/local/lib/thyme/libthymewlscale.so lomiri-system-settings %u`
（原文件备份 `/root/bk/thyme-scale/lomiri-system-settings.desktop.orig`；旧 v3 垫片备份
`/root/bk/thyme-scale/libthymewlscale.so.v3`）

## 验证（截图见 screenshots/settings-scaling-20261220/）

| 场景 | 结果 |
| --- | --- |
| 抽屉 → 系统设置 | 手机单栏图标宫格（网络：Wi-Fi/蓝牙/VPN；个人：背景&外观/声音/语言和文字/通知/手势；系统：鼠标和触控板/Time and Date/Security & Privacy），全部在屏内 —— `2-after-fix-from-drawer.png` |
| 点 Wi-Fi 图标 | 进入 Wi-Fi 页（标题“Wi-Fi”+返回箭头、开关开、已连接 wen-5G、连接到隐藏网络…、曾连接网络），点返回箭头可回到宫格 —— `3-wifi-page-opened.png` |
| 飞行模式开关 | 可正常开/关（此前旧垫片下也验证过） |
| 带参直启 `lomiri-system-settings sound` | 声音页正常显示（静音模式/短信提示音 Xylo/按键音…）—— `4-sound-page-direct-launch.png` |
| Morph 回归 | 升级到 v4 垫片后从抽屉打开 Morph，百度首页正常、工具栏完整、触摸正常 —— `5-morph-regression-ok.png` |

shim 调试输出（`THYME_SHIM_DEBUG=1 lomiri-system-settings`）：

```
[SHIM] geom 315x630 dpr=3.00 -> 315x630     # QML 隐式尺寸，不动
[SHIM] geom 1080x2277 dpr=3.00 -> 360x759   # Lomiri 的物理像素 configure，收敛
[SHIM] touch n=1 f=0.333 w=360              # 触摸 ÷3
```

## 已知遗留

- 部分宫格磁贴（蓝牙/背景&外观/声音/通知 等）在**宫格内点击不跳转**，但带参直启页面正常
  （`lomiri-system-settings sound` 可显示声音页）；而 **“手势”磁贴被点击会让 Lomiri shell
  SIGSEGV 崩溃**（两次复现，日志 `Mir fatal error: ... SIGSEGV`，随后 lightdm 回到锁屏；
  `systemctl restart lightdm` 可凭 `/etc/lightdm/lightdm.conf.d/50-thyme-autologin.conf`
  自动登录 phablet 恢复）。原因未定位，暂勿点击“手势”。
- 列表中 “Time and Date” / “Security & Privacy” 仍为英文（对应 gettext 域未见 zh_CN 翻译）。