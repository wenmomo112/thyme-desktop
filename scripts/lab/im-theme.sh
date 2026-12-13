#!/sh
#!/bin/sh
cp -n /usr/share/fcitx5/themes/default/theme.conf /usr/share/fcitx5/themes/default/theme.conf.bak
sed -i "s/^Font=Sans 10$/Font=Noto Sans CJK SC 18/" /usr/share/fcitx5/themes/default/theme.conf
sed -i "/^\[InputPanel\]/a MarginTop=8\nMarginBottom=8" /usr/share/fcitx5/themes/default/theme.conf
grep -n -A6 "\[InputPanel\]" /usr/share/fcitx5/themes/default/theme.conf | head -8
pkill -x fcitx5 || true
sleep 2
pid=$(pgrep -x xfce4-terminal | head -1)
eval "export $(tr "\0" "\n" < /proc/$pid/environ | grep -E "^DBUS_SESSION_BUS_ADDRESS=|^DISPLAY=" | tr "\n" " ")"
fcitx5 -d >/tmp/fcitx5.log 2>&1
sleep 3
fcitx5-remote -s pinyin
echo IM=$(fcitx5-remote -n)