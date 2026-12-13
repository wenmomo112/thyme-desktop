#!/bin/sh
set -e
cat > /usr/local/bin/kbd-toggle <<'KEOF'
#!/bin/sh
export DISPLAY=:0
if pgrep -x onboard >/dev/null 2>&1; then
	pkill -x onboard
	echo "键盘收起"
	exit 0
fi
setsid onboard -t Droid -s 1080x430 -x 0 -y 1500 >/tmp/onboard.log 2>&1 &
sleep 4
if pgrep -x onboard >/dev/null; then echo "键盘已弹出"; else echo "onboard 失败"; tail -6 /tmp/onboard.log; fi
KEOF
chmod +x /usr/local/bin/kbd-toggle
sh -n /usr/local/bin/kbd-toggle && echo ok
pkill -x onboard 2>/dev/null || true
sleep 1
/usr/local/bin/kbd-toggle
sleep 3
DISPLAY=:0 xdotool search --name "onboard" 2>/dev/null | head -2
DISPLAY=:0 import -window root /tmp/final2.png
identify /tmp/final2.png