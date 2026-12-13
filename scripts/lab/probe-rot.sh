#!/bin/sh
echo "--- debugfs dri"
ls /sys/kernel/debug/dri/ 2>&1
ls /sys/kernel/debug/dri/0/ 2>&1 | head -20
echo "--- summary"
cat /sys/kernel/debug/dri/0/summary 2>&1 | head -40
echo "--- panel orientation in dmesg"
dmesg | grep -i -E "panel|rotation|orient" | head -10
echo "--- xrandr verbose"
DISPLAY=:0 xrandr --verbose 2>&1 | head -40
