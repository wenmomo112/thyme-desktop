#!/bin/sh
pid=$(pgrep -x xfce4-terminal | head -1)
envs=$(tr '\0' '\n' < /proc/$pid/environ | grep -E "^DBUS_SESSION_BUS_ADDRESS=|^DISPLAY=|^GTK_IM_MODULE=|^XMODIFIERS=|^LC_ALL=")
eval "export $(echo "$envs" | tr '\n' ' ')"
echo "--- profile ---"
cat /root/.config/fcitx5/profile
echo "--- 可用输入法 ---"
fcitx5-remote -o 2>&1 | head -5
echo "--- 切换到 pinyin ---"
fcitx5-remote -s pinyin 2>&1
sleep 1
echo "now: $(fcitx5-remote -n 2>&1)"
