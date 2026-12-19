#!/bin/sh
# Morph 浏览器适配屏幕（thyme / 小米10S Lomiri 24.04 移植版）—— 2026-12-20
#
# 根因（三层叠加）：
#  1) lomiri-session / lomiri-greeter-wrapper 导出 QT_WAYLAND_FORCE_DPI=GRID_UNIT_PX*12=252，
#     Qt 把 dpr 算成 9（Screen 137x297 单位），Morph 界面/网页被放大约 3.4 倍、被屏幕裁切。
#  2) 去掉 FORCE_DPI 后 dpr=3、Screen=411x891，但 Lomiri 仍按“物理像素”给 Wayland 窗口下发
#     configure(1080x2277)：QML 世界变成 1080 宽（实际可见只有 360 逻辑单位），地址栏/菜单按钮溢出屏外。
#  3) 该状态下合成器按物理像素送触摸坐标（如 x=1005），与 360 逻辑宽的 QML 布局错位。
#
# 本脚本做的事（全部可重复执行，备份在 /root/bk/thyme-scale/）：
#  A. 去掉 lomiri-session / lomiri-greeter-wrapper 的 QT_WAYLAND_FORCE_DPI，并清掉用户会话里
#     已注入的 QT_WAYLAND_FORCE_DPI（systemctl --user unset-environment，逐个变量）。
#  B. 给 Morph 打两个 QML 补丁（[thyme-fix] 标记）：布局按 逻辑=窗口/dpr 计算（360x759），
#     把整个界面画进 1080 物理像素缓冲。
#  C. 编译安装 LD_PRELOAD 垫片 libthymewlscale.so（源码 scripts/thyme-wlscale.cpp）：
#     - 在 QWindowSystemInterface::handleGeometryChange 处把 Lomiri 下发的物理像素
#       configure（1080x2277）收敛成逻辑尺寸（360x759，即 物理/dpr），让 QML 拿到手机尺寸窗口；
#     - 在 QWindowSystemInterface::handleTouchEvent 处把合成器送来的物理像素触摸坐标除以 dpr。
#  D. 在 morph-browser.desktop 与 lomiri-system-settings.desktop 的 Exec 前加
#     env LD_PRELOAD=/usr/local/lib/thyme/libthymewlscale.so（仅这两个应用生效；
#     不要用 shell 包装 /usr/bin/morph-browser——lomiri-app-launch 下会启动失败）。
#     系统设置正是靠 (C) 的窗口收敛从“平板双栏/列表”变回手机图标宫格，否则点击条目后
#     详情页被推进屏幕外的第二栏，看起来毫无反应（见 docs/SETTINGS-SCALING-20261220.md）。
#
# 用法（手机 root）：  sh scripts/morph-scaling-fix.sh [thyme-wlscale.cpp 的路径]
# 生效：重启 lomiri.service 或直接重开浏览器。
set -eu

SRC_CPP=${1:-$(dirname "$0")/thyme-wlscale.cpp}
UID_PHABLET=$(id -u phablet)
RUNTIME=/run/user/$UID_PHABLET
BUS=unix:path=$RUNTIME/bus
BK=/root/bk/thyme-scale
SHIM=/usr/local/lib/thyme/libthymewlscale.so
mkdir -p "$BK"

# ---------- A. 去掉 QT_WAYLAND_FORCE_DPI ----------
python3 - <<'EOF'
import os, shutil
bk = "/root/bk/thyme-scale"
for p in ("/usr/bin/lomiri-session", "/usr/bin/lomiri-greeter-wrapper"):
    if not os.path.exists(p):
        continue
    s = open(p, encoding="utf-8", errors="surrogateescape").read()
    if "[thyme-fix] no FORCE_DPI" in s:
        print("already patched:", p); continue
    b = os.path.join(bk, os.path.basename(p) + ".orig")
    if not os.path.exists(b):
        shutil.copy2(p, b)
    out = []
    for line in s.splitlines(True):
        st = line.lstrip()
        if "QT_WAYLAND_FORCE_DPI" in line and not st.startswith("#"):
            out.append("# [thyme-fix] no FORCE_DPI " + st)
        else:
            out.append(line)
    # make sure FORCE_DPI is not re-inherited
    s2 = "".join(out)
    if "unset QT_WAYLAND_FORCE_DPI" not in s2 and "/lomiri-session" in p:
        s2 = s2.replace("#!/bin/sh\n", "#!/bin/sh\n# [thyme-fix] no FORCE_DPI\nunset QT_WAYLAND_FORCE_DPI\n", 1)
    open(p, "w", encoding="utf-8", errors="surrogateescape").write(s2)
    print("patched:", p)
EOF
chmod 755 /usr/bin/lomiri-session /usr/bin/lomiri-greeter-wrapper 2>/dev/null || true

if id phablet >/dev/null 2>&1; then
  for v in QT_WAYLAND_FORCE_DPI http_proxy https_proxy all_proxy HTTP_PROXY HTTPS_PROXY ALL_PROXY no_proxy NO_PROXY; do
    runuser -u phablet -- env XDG_RUNTIME_DIR="$RUNTIME" DBUS_SESSION_BUS_ADDRESS="$BUS" \
      systemctl --user unset-environment "$v" >/dev/null 2>&1 || true
  done
fi

# ---------- B. Morph QML 补丁（逻辑单位布局） ----------
python3 - <<'EOF'
import os, shutil
bk = "/root/bk/thyme-scale"
def backup(p):
    b = os.path.join(bk, p.replace("/", "_") + ".orig")
    if not os.path.exists(b):
        shutil.copy2(p, b)
    return b

p = "/usr/share/morph-browser/BrowserWindow.qml"
s = open(p, encoding="utf-8").read()
if "[thyme-fix]" not in s:
    backup(p)
    old = "    property bool hasTouchScreen: false\n"
    new = old + """    // [thyme-fix] Lomiri maximizes with physical-pixel configure sizes on this port; keep QML
    // layout in logical units so the 1080-wide physical buffer is filled at dpr 3.
    readonly property bool thymeScaledConfigure: Screen.devicePixelRatio > 1.5 && width > Screen.width * 1.5
    readonly property real thymeContentWidth: thymeScaledConfigure ? width / Screen.devicePixelRatio : width
    readonly property real thymeContentHeight: thymeScaledConfigure ? height / Screen.devicePixelRatio : height
"""
    assert old in s, "BrowserWindow.qml pattern not found"
    s = s.replace(old, new, 1)
    open(p, "w", encoding="utf-8").write(s)
    print("patched:", p)
else:
    print("already patched:", p)

p = "/usr/share/morph-browser/webbrowser/morph-browser.qml"
s = open(p, encoding="utf-8").read()
if "[thyme-fix]" not in s:
    backup(p)
    old = "            Browser {\n                id: browser\n                anchors.fill: parent\n"
    new = ("            Browser {\n                id: browser\n"
           "                // [thyme-fix] logical content size (see BrowserWindow.thymeContentWidth)\n"
           "                x: 0; y: 0\n"
           "                width: window.thymeContentWidth\n"
           "                height: window.thymeContentHeight\n")
    assert old in s, "morph-browser.qml pattern not found"
    s = s.replace(old, new, 1)
    open(p, "w", encoding="utf-8").write(s)
    print("patched:", p)
else:
    print("already patched:", p)
EOF

# ---------- C. 编译安装输入缩放垫片 ----------
install -d -m 755 /usr/local/lib/thyme
I=/usr/include/aarch64-linux-gnu/qt5
g++ -shared -fPIC -O2 -o /tmp/libthymewlscale.so "$SRC_CPP" \
    -I$I -I$I/QtCore -I$I/QtGui \
    -I$I/QtCore/5.15.13 -I$I/QtCore/5.15.13/QtCore \
    -I$I/QtGui/5.15.13 -I$I/QtGui/5.15.13/QtGui \
    -L/usr/lib/aarch64-linux-gnu -lQt5Core -lQt5Gui -ldl
install -m 755 /tmp/libthymewlscale.so "$SHIM"
rm -f /tmp/libthymewlscale.so
echo "installed: $SHIM"

# ---------- D. 仅对 Morph / 系统设置注入 LD_PRELOAD ----------
python3 - <<'EOF'
import os, shutil
bkdir = "/root/bk/thyme-scale"
for p in ("/usr/share/applications/morph-browser.desktop",
          "/usr/share/applications/lomiri-system-settings.desktop"):
    if not os.path.exists(p):
        print("skip (missing):", p); continue
    bk = os.path.join(bkdir, os.path.basename(p) + ".orig")
    if not os.path.exists(bk):
        shutil.copy2(p, bk)
    s = open(p, encoding="utf-8").read()
    if "libthymewlscale.so" not in s:
        out = []
        for line in s.splitlines():
            if line.startswith("Exec="):
                rest = line[len("Exec="):].strip()
                if rest.startswith("env "):
                    rest = rest[4:]
                line = "Exec=env LD_PRELOAD=/usr/local/lib/thyme/libthymewlscale.so " + rest
            out.append(line)
        open(p, "w", encoding="utf-8").write("\n".join(out) + "\n")
        print("patched:", p)
    else:
        print("already patched:", p)
EOF

echo "done. 重启 lomiri.service 或重开浏览器/系统设置后生效。"
echo "（可选）THYME_SHIM_DEBUG=1 启动应用可在 stderr 看到 [SHIM] geom/touch 日志。"