# Morph 浏览器适配屏幕 / 缩放修复（2026-12-20，thyme / 小米10S，Lomiri 24.04）

## 现象
- 从应用抽屉启动“浏览器”（Morph，Qt Wayland 应用）：界面巨大、被屏幕裁切，无法操作。
- 用户反馈：浏览器不能适应屏幕宽度，页面也不能双指缩放。

## 根因（三层）
1. `QT_WAYLAND_FORCE_DPI`：`/usr/bin/lomiri-session` 与 `/usr/bin/lomiri-greeter-wrapper` 按
   `GRID_UNIT_PX(21) * 12 = 252` 导出 `QT_WAYLAND_FORCE_DPI`，并 `dbus-update-activation-environment`
   注入整个会话。Qt 把 dpr 算成 9（`Screen=137x297 dpr=9 gu=8`），Morph 界面/网页被放大约 3.4 倍。
2. Lomiri 最大化 Wayland 窗口时下发 **物理像素** configure：去掉 FORCE_DPI 后 dpr=3、`Screen=411x891`，
   但 `xdg_toplevel.configure` 仍是 `1080x2277`（360x759 逻辑 × 3）。QML 世界因此宽 1080，
   而屏幕只能看到 360 逻辑单位宽 → 地址栏右侧/抽屉菜单按钮溢出屏外。
3. 该状态下合成器 `wl_touch` 直接发送物理像素坐标（如 `x=1005,y=63`），而 QML 布局在 360 逻辑宽里，
   点击全部错位；且 `wl_touch.up` 没有坐标，QtWayland 复用缓存的原始坐标并经
   `handleTouchEvent(window=nullptr, …)` 送出（释放点也需同样缩放）。

## 修复
脚本：`scripts/morph-scaling-fix.sh`（垫片源码 `scripts/thyme-wlscale.cpp`）。备份在 `/root/bk/thyme-scale/`。

| 层 | 改动 |
|---|---|
| 会话环境 | 注释 `lomiri-session` / `lomiri-greeter-wrapper` 中 `QT_WAYLAND_FORCE_DPI` 的导出与注入；`systemctl --user unset-environment QT_WAYLAND_FORCE_DPI`（逐变量，多变量单行会报错） |
| QML | `BrowserWindow.qml` 增加 `thymeScaledConfigure = dpr>1.5 && width > Screen.width*1.5` 及 `thymeContentWidth/Height = width/dpr`；`morph-browser.qml` 中 `Browser` 不再 `anchors.fill: parent`，改为 `x:0;y:0;width/height: window.thymeContentWidth/Height`（360×759 逻辑尺寸画进 1080 物理缓冲） |
| 输入 | `libthymewlscale.so`（LD_PRELOAD）：拦截 `QWindowSystemInterface::handleTouchEvent<DefaultDelivery>`，当窗口处于超尺寸状态时把触摸点坐标 ×1/dpr；up 事件 `window==nullptr` 时沿用上一次的系数 |
| 启动 | `/usr/share/applications/morph-browser.desktop` 的 `Exec=` 改为 `env LD_PRELOAD=/usr/local/lib/thyme/libthymewlscale.so morph-browser %u`（只对 Morph 生效；用 shell 脚本替换 `/usr/bin/morph-browser` 会导致 lomiri-app-launch 启动失败，勿用） |

另：`/etc/profile.d/thyme-proxy.sh`（指向 PC 的 192.168.1.4:9999 代理）在本机不通时会让所有网页
`net::ERR`；已删除（备份在 `/root/bk/sys/`）。Morph `searchEngine` 改为 `baidu`。

## 验证（真机，从应用抽屉点“浏览器”启动）
- 布局：整窗逻辑宽 360（`win 1080x2277 → thymeContentWidth=360`），页签栏/地址栏/阅读/收藏/≡菜单按钮全部在屏内。
- 触摸：`[SHIM]` 日志显示 down 与 up 均按 1/3 缩放（`1005,63 → 335,21`）；地址栏可点、maliit 键盘弹出/收起、新标签页热站正常显示。
- 截图：`screenshots/morph-scaling-20261220/`。

- 触摸（真机注入 + `THYME_SHIM_DEBUG=1` 日志复核，2026-12-20 06:28）：
  - 网页内容区：打开 `https://www.baidu.com`，tap 文章链接 → 成功跳转文章页（`4-baidu-article-loaded.png`）。
  - 双指缩放：`pinch 250→850` 页面放大（`5-pinch-zoom-in.png`），`pinch 850→200` 还原（`6-pinch-zoom-out-restored.png`）。
  - ≡ 菜单：tap 物理 (1005,212) 弹出完整中文抽屉（新窗口/书签/历史/下载/设置/缩放/电脑模式…，`7-drawer-menu-open.png`）。
  - 此前在新标签页热站瓦片上“无反应”是因为该页的瓦片点击判定区与注入点不匹配，并非 webview 触摸失效。
- 截图：`screenshots/morph-scaling-20261220/`。

## 结论
布局、地址栏/键盘、网页点击、双指缩放、菜单全部在真机验证通过；无已知遗留。
回滚：`/root/bk/thyme-scale/*.orig` 与 `/root/bk/sys/*.orig`。