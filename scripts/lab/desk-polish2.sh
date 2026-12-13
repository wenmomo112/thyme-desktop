#!/bin/sh
set -e
# 1) 去掉 xfce4-terminal 1.1x 已废弃的参数
python3 - <<'PY'
p = "/usr/local/bin/desktop-session"
s = open(p).read()
s = s.replace('--color-text=#d6e2ea --color-background=#0e1218 ', '')
open(p, "w").write(s)
print("color args removed:", "--color-text" not in s)
PY
sh -n /usr/local/bin/desktop-session && echo "session ok"

# 2) tint2 用新版配置语法重写
cat > /root/.config/tint2/tint2rc <<'TEOF'
#---- thyme 手机桌面面板（tint2 17 语法）----

# Background 1
background_color = #12161d 96
border_color = #000000 0
border_width = 0
rounded = 0

# Panel
panel_monitor = all
panel_position = bottom center horizontal
panel_size = 100% 92
panel_margin = 0 0
panel_padding = 12 8
panel_dock = 0
panel_layer = top
panel_background_id = 1
panel_items = LTC

# Taskbar
taskbar_mode = single_desktop
taskbar_padding = 10 10 10
taskbar_background_id = 1
taskbar_name = 0

# Task
task_icon = 0
task_text = 1
task_width = 130
task_centered = 1
task_background_id = 1
task_font = DejaVu Sans 13
task_font_color = #b9c6d2 100
task_active_background_id = 1
task_active_font_color = #ffffff 100

# Clock
time1_format = %H:%M
time1_font = DejaVu Sans Bold 16
clock_font_color = #dfeaf2 100
time2_format = %m/%d %a
time2_font = DejaVu Sans 11
time2_font_color = #8fa2b3 100
clock_background_id = 1
clock_padding = 12 0

# Launcher
launcher_padding = 8 6
launcher_background_id = 1
launcher_icon_size = 60
launcher_item_app = /usr/share/applications/thyme-term.desktop
launcher_item_app = /usr/share/applications/thyme-kbd.desktop
launcher_item_app = /usr/share/applications/thyme-file.desktop
launcher_item_app = /usr/share/applications/thyme-web.desktop

# Fonts
font_shadow = 0
TEOF

# 3) 桌面启动项改成 xfce4-terminal + 触控板备用
cat > /usr/share/applications/thyme-term.desktop <<'DEOF'
[Desktop Entry]
Type=Application
Version=1.0
Name=终端
Comment=终端
Exec=xfce4-terminal --disable-server
Icon=/usr/share/thyme/icons/term.png
Terminal=false
Categories=Utility;
DEOF

/usr/local/bin/desktop restart
sleep 12
echo "--- procs ---"
echo "tint2=$(pgrep -c tint2) ob=$(pgrep -c openbox) term=$(pgrep -c xfce4-terminal) fcitx=$(pgrep -c fcitx5)"
echo "--- tint2 报错 ---"
grep -E "invalid option|error" /tmp/desktop-session.log | head -5 || echo "无"
DISPLAY=:0 xdotool search --name "thyme" getwindowname %@ 2>/dev/null | head -3
DISPLAY=:0 xdotool search --class xfce4-terminal | head -2
