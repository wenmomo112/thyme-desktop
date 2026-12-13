#!/bin/sh
export DISPLAY=:0
W=$(xdotool search --class xfce4-terminal | head -1)
echo "window=$W"
xdotool windowactivate --sync "$W" 2>/dev/null || xdotool windowfocus "$W"
sleep 1
xdotool type --delay 110 "nihao"
sleep 1.5
import -window root /tmp/im1.png
xdotool key space
sleep 1
xdotool type --delay 110 "shijie"
sleep 1.5
import -window root /tmp/im2.png
xdotool key space
sleep 1
import -window root /tmp/im3.png
ls -l /tmp/im1.png /tmp/im2.png /tmp/im3.png
