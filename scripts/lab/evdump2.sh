#!/bin/sh
pkill -x xinput 2>/dev/null || true
sleep 1
sed -i 's/^print("total events"/import sys\nprint("total events"/' /tmp/evdump.py 2>/dev/null || true
# 用 -u 关掉输出缓冲
setsid python3 -u /tmp/evdump.py > /tmp/ev2.log 2>&1 </dev/null &
setsid sh -c "DISPLAY=:0 timeout 120 xinput test-xi2 6 > /tmp/xi2.log 2>&1" </dev/null >/dev/null 2>&1 &
sleep 2
echo "listeners up"
echo "--- thyme-touch capabilities ---"
awk '/Name="thyme-touch"/{f=1} f&&/B:/{print} f&&/^$/{f=0}' /proc/bus/input/devices | head -5
DISPLAY=:0 xinput list-props 6 2>&1 | grep -iE "button|mode|abs|transform" | head -8
