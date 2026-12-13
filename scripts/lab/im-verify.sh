#!/bin/sh
pid=$(pgrep -x xfce4-terminal | head -1)
envs=$(tr '\0' '\n' < /proc/$pid/environ | grep -E "^DBUS_SESSION_BUS_ADDRESS=|^DISPLAY=|^GTK_IM_MODULE=|^XMODIFIERS=|^LC_ALL=")
eval "export $(echo "$envs" | tr '\n' ' ')"
W=$(xdotool search --class xfce4-terminal | head -1)
xdotool windowactivate --sync "$W"; sleep 0.5

# 先关掉输入法，把命令行敲进去
fcitx5-remote -c
sleep 0.5
xdotool type --delay 40 "cat > /tmp/typed.txt"
xdotool key Return
sleep 0.8
# 再打开输入法，打字
fcitx5-remote -o
fcitx5-remote -s pinyin
sleep 0.8
xdotool type --delay 120 "nihao"
sleep 0.8
xdotool key space
sleep 0.8
xdotool type --delay 120 "shijie"
sleep 0.8
xdotool key space
sleep 0.8
xdotool key Return
sleep 0.8
xdotool key ctrl+d
sleep 1
echo "--- 文件内容（十六进制） ---"
od -c /tmp/typed.txt | head -5
echo "--- 内容 ---"
cat /tmp/typed.txt
echo
