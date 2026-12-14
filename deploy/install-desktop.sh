#!/bin/sh
# install-desktop.sh —— 把 deploy 包铺进系统（脚本/桌面项/图标/xfconf/xorg.conf/壁纸）
set -e
B=$(cd "$(dirname "$0")" && pwd)

mkdir -p /usr/local/bin /usr/share/applications /usr/share/icons/hicolor/48x48/apps \
         /usr/share/thyme/xfconf /root/.config/xfce4/xfconf/xfce-perchannel-xml /etc/X11

install -m755 "$B"/bin/* /usr/local/bin/

# 运行期依赖：缺 zenity → 长按电源键没有菜单；缺 dbus-x11（dbus-launch）→ GTK 程序报
# "Failed to execute child process dbus-launch"；缺 epiphany-browser → 面板「网」点了没反应
for p in zenity dbus-x11 epiphany-browser; do
  dpkg -s "$p" >/dev/null 2>&1 || apt-get install -y --no-install-recommends "$p" || \
    echo "install-desktop: 警告，$p 未安装（离线？）"
done

for f in "$B"/applications/*.desktop; do cp -f "$f" /usr/share/applications/; done
for f in "$B"/icons/*.png; do cp -f "$f" /usr/share/icons/hicolor/48x48/apps/; done
# 壁纸（png/jpg 都认，统一落到 /usr/share/thyme/wall.png 供 feh 使用）
W=""
for c in "$B/share/wall.png" "$B/assets/wall.png" "$B/assets/wall.jpg"; do
  if [ -f "$c" ]; then W="$c"; break; fi
done
[ -n "$W" ] && cp -f "$W" /usr/share/thyme/wall.png

for f in "$B"/xfconf/*.xml; do
  cp -f "$f" /root/.config/xfce4/xfconf/xfce-perchannel-xml/
  cp -f "$f" /usr/share/thyme/xfconf/
done

cp -f "$B"/xorg.conf /etc/X11/xorg.conf

# 默认字号档位 + 终端字体
[ -f /etc/thyme-scale ] || echo 1 > /etc/thyme-scale
[ -f /etc/thyme-term-font ] || echo "DejaVu Sans Mono 15" > /etc/thyme-term-font
[ -f /etc/thyme-kbd-font ] || echo "36" > /etc/thyme-kbd-font

gtk-update-icon-cache -q -f /usr/share/icons/hicolor >/dev/null 2>&1 || true
update-desktop-database /usr/share/applications >/dev/null 2>&1 || true

echo "install-desktop: OK ($(ls /usr/local/bin | wc -l) 个命令, $(ls /usr/share/applications/thyme-*.desktop | wc -l) 个桌面项)"
