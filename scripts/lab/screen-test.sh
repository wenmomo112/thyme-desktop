#!/bin/sh
set -e
BL=$(ls -d /sys/class/backlight/* | head -1)
echo "== 测试模式：TIMEOUT=10 =="
sed -i 's/^TIMEOUT=.*/TIMEOUT=10/' /etc/thyme-screen.conf
pkill -f screen-guard 2>/dev/null || true
sleep 1
setsid /usr/local/bin/screen-guard >/dev/null 2>&1 &
sleep 3
echo "t0  brightness=$(cat $BL/brightness)  idle=$(DISPLAY=:0 xprintidle)"
sleep 11
echo "t1  brightness=$(cat $BL/brightness)  idle=$(DISPLAY=:0 xprintidle)"
DISPLAY=:0 xset q | grep -A2 "DPMS" | tail -3
echo "== 模拟一次输入（等同手指点屏幕） =="
DISPLAY=:0 xdotool mousemove 500 1200
sleep 4
echo "t2  brightness=$(cat $BL/brightness)  idle=$(DISPLAY=:0 xprintidle)"
DISPLAY=:0 xset q | grep -A2 "DPMS" | tail -3
echo "== 内存/CPU 没被动 =="
free -m | head -2
echo "uptime: $(cut -d. -f1 /proc/uptime)s  容器: $(docker ps -q | wc -l) 个"
echo "--- guard log ---"
tail -6 /tmp/screen-guard.log
echo "== 恢复 TIMEOUT=180 =="
sed -i 's/^TIMEOUT=.*/TIMEOUT=180/' /etc/thyme-screen.conf
pkill -f screen-guard 2>/dev/null || true
sleep 1
setsid /usr/local/bin/screen-guard >/dev/null 2>&1 &
sleep 2
cat /etc/thyme-screen.conf | grep TIMEOUT
pgrep -f screen-guard >/dev/null && echo "guard 已按 180s 重启"
