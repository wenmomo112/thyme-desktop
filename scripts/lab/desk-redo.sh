#!/bin/sh
set -e
echo "== 1. 装桌面组件 =="
export DEBIAN_FRONTEND=noninteractive
apt-get install -y --no-install-recommends tint2 xvkbd feh pcmanfm netsurf-gtk \
  >/tmp/apt-desk.log 2>&1 || { echo "apt 失败，看日志"; tail -15 /tmp/apt-desk.log; exit 1; }
for b in tint2 xvkbd feh pcmanfm netsurf-gtk; do printf "%-10s %s\n" $b "$(command -v $b)"; done

echo "== 2. 壁纸 =="
mkdir -p /usr/share/thyme
curl -sSL -o /usr/share/thyme/wall.png "https://aka.doubaocdn.com/s/0O8HCsN3IB" || wget -q -O /usr/share/thyme/wall.png "https://aka.doubaocdn.com/s/0O8HCsN3IB"
identify /usr/share/thyme/wall.png

echo "== 3. 图标 =="
mkdir -p /usr/share/thyme/icons
FONT=/usr/share/fonts/truetype/wqy/wqy-zenhei.ttc
mk() { # $1 字  $2 颜色 $3 输出
  convert -size 96x96 xc:none \
    -fill "$2" -draw "roundrectangle 4,4 92,92 18,18" \
    -fill "#0b0f14" -font "$FONT" -pointsize 34 -gravity center -annotate 0 "$1" "$3" 2>/dev/null
}
mk "终" "#7fd1a6" /usr/share/thyme/icons/term.png
mk "键" "#8fb8e8" /usr/share/thyme/icons/kbd.png
mk "文" "#e3c98a" /usr/share/thyme/icons/file.png
mk "网" "#c9a3e8" /usr/share/thyme/icons/web.png
mk "讯" "#e39aa3" /usr/share/thyme/icons/info.png
ls -l /usr/share/thyme/icons

echo "== 4. .desktop 启动项 =="
mkdesk() {
cat > /usr/share/applications/$1.desktop <<DEOF
[Desktop Entry]
Type=Application
Version=1.0
Name=$2
Comment=$2
Exec=$3
Icon=/usr/share/thyme/icons/$4.png
Terminal=false
Categories=Utility;
DEOF
}
mkdesk thyme-term "终端" "xterm" term
mkdesk thyme-kbd  "键盘" "/usr/local/bin/kbd-toggle" kbd
mkdesk thyme-file "文件" "pcmanfm" file
mkdesk thyme-web  "浏览器" "netsurf-gtk" web
ls /usr/share/applications/thyme-*.desktop

echo "== 5. 屏幕键盘开关 =="
cat > /usr/local/bin/kbd-toggle <<'KEOF'
#!/bin/sh
export DISPLAY=:0
if pgrep -x xvkbd >/dev/null 2>&1; then
	pkill -x xvkbd
	exit 0
fi
setsid xvkbd -compact -geometry 1050x330+15+1520 -no-keypad -xrm "*font:*-*-medium-r-normal--24-*-*" >/tmp/xvkbd.log 2>&1 &
sleep 1
pgrep -x xvkbd >/dev/null && echo "键盘已弹出" || echo "xvkbd 启动失败"
KEOF
chmod +x /usr/local/bin/kbd-toggle
sh -n /usr/local/bin/kbd-toggle && echo "kbd-toggle ok"

echo "== 6. tint2 配置 =="
mkdir -p /root/.config/tint2
cat > /root/.config/tint2/tint2rc <<'TEOF'
# thyme 手机桌面面板
backgrounds = 1
background = #12161d 96

panel_monitor = all
panel_position = bottom center horizontal
panel_size = 100% 92
panel_margin = 0 0
panel_padding = 12 8
panel_dock = 0
panel_layer = top
panel_background_id = 1
panel_items = LTC

taskbar_mode = single_desktop
taskbar_padding = 10 10 10
taskbar_background_id = 0
taskbar_name = 0
task_icon = 0
task_text = 1
task_width = 128
task_centered = 1
task_background_id = 0
task_font = DejaVu Sans 13
task_font_color = #b9c6d2 100
task_active_background_id = 1
task_active_font_color = #ffffff 100

clock_font = DejaVu Sans Bold 16
clock_background_id = 0
clock_padding = 12 0
time1_format = %H:%M
time1_font = DejaVu Sans Bold 16
clock_font_color = #dfeaf2 100
time2_format = %m/%d %a
time2_font = DejaVu Sans 11
time2_font_color = #8fa2b3 100

launcher_padding = 8 6
launcher_background_id = 0
launcher_icon_size = 60
launcher_icon_asb = 100 0 0
launcher_item_app = /usr/share/applications/thyme-term.desktop
launcher_item_app = /usr/share/applications/thyme-kbd.desktop
launcher_item_app = /usr/share/applications/thyme-file.desktop
launcher_item_app = /usr/share/applications/thyme-web.desktop

font_shadow = 0
TEOF
echo "tint2rc $(wc -l < /root/.config/tint2/tint2rc) 行"

echo "== 7. openbox 菜单（消警告） =="
mkdir -p /root/.config/openbox
cat > /root/.config/openbox/menu.xml <<'OEOF'
<?xml version="1.0" encoding="UTF-8"?>
<openbox_menu>
<menu id="root-menu" label="thyme">
  <item label="终端"><action name="Execute"><command>xterm</command></action></item>
  <item label="屏幕键盘"><action name="Execute"><command>/usr/local/bin/kbd-toggle</command></action></item>
  <item label="文件管理"><action name="Execute"><command>pcmanfm</command></action></item>
  <item label="浏览器"><action name="Execute"><command>netsurf-gtk</command></action></item>
  <separator/>
  <item label="重开桌面"><action name="Execute"><command>/usr/local/bin/desktop restart</command></action></item>
</menu>
</openbox_menu>
OEOF

echo "== 8. 新的桌面会话 =="
cat > /usr/local/bin/desktop-session <<'DEOF'
#!/bin/sh
export DISPLAY=:0
export LANG=C.UTF-8
export LC_ALL=C.UTF-8
export XDG_RUNTIME_DIR=/tmp/runtime-root
mkdir -p "$XDG_RUNTIME_DIR"

pkill -x tint2 2>/dev/null
xsetroot -solid "#0b0f14" 2>/dev/null

openbox &
sleep 1

# 壁纸
[ -f /usr/share/thyme/wall.png ] && feh --bg-fill /usr/share/thyme/wall.png 2>/dev/null

# 底部面板：启动器 / 任务栏 / 时钟
tint2 &
sleep 1

# 主终端窗口（不是全屏，留出桌面和面板）
xterm -fa "DejaVu Sans Mono" -fs 17 -bg "#0e1218" -fg "#d6e2ea" \
      -geometry 58x22+28+48 -e /usr/local/bin/desktop-welcome &

wait
DEOF
chmod +x /usr/local/bin/desktop-session
sh -n /usr/local/bin/desktop-session && echo "session ok"

echo "== 9. 重启桌面 =="
/usr/local/bin/desktop restart
sleep 8
DISPLAY=:0 xinput list --short | head -6
pgrep -c tint2; pgrep -c openbox; pgrep -c xterm
DISPLAY=:0 import -window root /tmp/desk4.png && identify /tmp/desk4.png
