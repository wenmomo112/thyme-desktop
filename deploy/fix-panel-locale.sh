#!/bin/sh
# fix-panel-locale.sh —— 补面板 launcher 目录 + 图标位置 + 中文 locale

ICON=/usr/share/thyme/icons
mkdir -p "$ICON"
cp -f /usr/share/icons/hicolor/48x48/apps/*.png "$ICON"/ 2>/dev/null

L=/root/.config/xfce4/panel
mk() {  # mk <plugin-id> <file> <Name> <Exec> <Icon>
  mkdir -p "$L/launcher-$1"
  cat > "$L/launcher-$1/$2" <<EOF
[Desktop Entry]
Type=Application
Name=$3
Exec=$4
Icon=$5
Terminal=false
StartupNotify=false
EOF
}

mk 20 thyme-term.desktop       "终端"    "xfce4-terminal --disable-server"  utilities-terminal
mk 21 thyme-kbd.desktop        "键盘"    "/usr/local/bin/kbd-toggle"        input-keyboard
mk 22 thyme-file.desktop       "文件"    "/usr/local/bin/thyme-files"       system-file-manager
mk 23 thyme-settings.desktop   "设置"    "/usr/local/bin/thyme-settings"    "$ICON/settings.png"
mk 24 thyme-ime.desktop        "中英"    "/usr/local/bin/ime-toggle"        "$ICON/ime.png"
mk 25 thyme-cast.desktop       "投屏"    "/usr/local/bin/thyme-cast toggle" "$ICON/cast.png"
mk 26 thyme-web.desktop        "浏览器"  "epiphany-browser"                 web-browser
mk 27 thyme-allsettings.desktop "全部设置" "/usr/local/bin/thyme-allsettings" "$ICON/allset.png"

# 面板 items 指回这些文件
set_i() { xfconf-query -c xfce4-panel -p "/plugins/plugin-$1/items" -t string -s "$2" 2>/dev/null || true; }
set_i 20 thyme-term.desktop
set_i 21 thyme-kbd.desktop
set_i 22 thyme-file.desktop
set_i 23 thyme-settings.desktop
set_i 24 thyme-ime.desktop
set_i 25 thyme-cast.desktop
set_i 26 thyme-web.desktop
set_i 27 thyme-allsettings.desktop

# 中文 locale（终端/GTK 不再显示方块）
if ! locale -a | grep -qi "zh_CN.utf8"; then
  grep -qx "zh_CN.UTF-8 UTF-8" /etc/locale.gen 2>/dev/null || echo "zh_CN.UTF-8 UTF-8" >> /etc/locale.gen
  (locale-gen zh_CN.UTF-8 || localedef -i zh_CN -f UTF-8 zh_CN.UTF-8) >/tmp/locale-gen.log 2>&1
fi
fc-cache -f >/dev/null 2>&1

echo "panel items:"; grep -A2 'value="launcher"' /root/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml | grep '<value' | head -10
echo "locale:"; locale -a | grep -i zh_CN || echo none
