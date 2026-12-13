#!/bin/sh
set -e
echo "== 1. 停掉触控桥，桌面不再自动拉起它 =="
pkill -x touchbridge 2>/dev/null || true
python3 - <<'PY'
p = "/usr/local/bin/desktop"
s = open(p).read()
a = s.find("  # 触控桥")
if a >= 0:
    b = s.find("  mkdir -p /tmp/.X11-unix", a)
    s = s[:a] + s[b:]
    open(p, "w").write(s)
    print("bridge block removed")
else:
    print("no block")
PY
sh -n /usr/local/bin/desktop && echo "desktop ok"

echo "== 2. xorg.conf 只留显示，输入交给 udev+libinput 热插拔 =="
cat > /etc/X11/xorg.conf <<'XEOF'
Section "Device"
	Identifier "msm"
	Driver "modesetting"
	Option "AccelMethod" "none"
EndSection

Section "Monitor"
	Identifier "DSI-1"
	Option "PreferredMode" "1080x2340"
EndSection

Section "Screen"
	Identifier "screen0"
	Device "msm"
	Monitor "DSI-1"
	DefaultDepth 24
	SubSection "Display"
		Depth 24
		Modes "1080x2340"
	EndSubSection
EndSection
XEOF

rm -f /dev/input/thyme-touch

echo "== 3. 重启并看识别结果 =="
/usr/local/bin/desktop restart
sleep 10
grep -iE "fts|touchscreen|libinput" /tmp/xorg.log | tail -10
echo "--- devices ---"
DISPLAY=:0 xinput list --short
echo "--- 指针 ---"
DISPLAY=:0 xdotool getmouselocation
