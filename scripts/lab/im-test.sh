#!/bin/sh
export DISPLAY=:0
W=$(xdotool search --name "desktop-welcome" | head -1)
echo "window=$W"
xdotool windowactivate --sync "$W" 2>/dev/null || xdotool windowfocus "$W"
sleep 0.5
xdotool type --delay 90 "nihao"
sleep 1.2
import -window root /tmp/im1.png
xdotool key space
sleep 0.8
xdotool type --delay 90 "shijie"
sleep 1.2
import -window root /tmp/im2.png
xdotool key space
sleep 0.8
import -window root /tmp/im3.png
echo "--- fcitx state ---"
fcitx5-remote -n 2>&1 || true
ls -l /tmp/im1.png /tmp/im2.png /tmp/im3.png
