#!/bin/sh
set -e
cat > /usr/local/bin/kbd-toggle <<'KEOF'
#!/bin/sh
export DISPLAY=:0
if pgrep -x xvkbd >/dev/null 2>&1; then
	pkill -x xvkbd
	echo "键盘收起"
	exit 0
fi
setsid xvkbd -compact -no-keypad -geometry 1080x400+0+1480 \
	-xrm "*font:*-dejavu sans-medium-r-normal--34-*-*-*-*-*-iso10646-1" \
	-xrm "*KbdFont:*-dejavu sans-medium-r-normal--34-*-*-*-*-*-iso10646-1" \
	>/tmp/xvkbd.log 2>&1 &
sleep 3
if pgrep -x xvkbd >/dev/null; then echo "键盘已弹出"; else echo "xvkbd 失败"; tail -5 /tmp/xvkbd.log; fi
KEOF
chmod +x /usr/local/bin/kbd-toggle
sh -n /usr/local/bin/kbd-toggle && echo ok
pkill -x onboard 2>/dev/null || true
pkill -x xvkbd 2>/dev/null || true
sleep 1
/usr/local/bin/kbd-toggle
sleep 2
DISPLAY=:0 import -window root /tmp/final2.png