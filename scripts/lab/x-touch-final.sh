#!/bin/sh
set -e
cat > /etc/X11/xorg.conf <<'EOF'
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

Section "InputDevice"
	Identifier "thyme-touch"
	Driver "evdev"
	Option "Device" "/dev/input/thyme-touch"
	Option "Emulate3Buttons" "false"
EndSection

Section "InputDevice"
	Identifier "gpio-keys"
	Driver "evdev"
	Option "Device" "/dev/input/event2"
EndSection

Section "ServerLayout"
	Identifier "layout0"
	Screen "screen0"
	InputDevice "thyme-touch" "CorePointer"
	InputDevice "gpio-keys" "CoreKeyboard"
EndSection
EOF

# 桌面启动前先确保桥在跑
grep -q "touchbridge" /usr/local/bin/desktop || sed -i '2a\
# 触控桥：fts 只报 MT 事件，转成单点绝对坐标给 X
pgrep -x touchbridge >/dev/null || { nohup /usr/local/bin/touchbridge /dev/input/event3 >/tmp/touchbridge.log 2>\&1 \& sleep 1; }
' /usr/local/bin/desktop

/usr/local/bin/desktop restart >/dev/null 2>&1
sleep 8
echo "--- log ---"
grep -iE "thyme-touch|absolute|initialized for|faking|nothing to|no absolute" /tmp/xorg.log | tail -12
echo "--- xinput ---"
DISPLAY=:0 xinput list --short 2>&1 | head -8
echo "--- window ---"
DISPLAY=:0 xdotool search --name desktop-welcome 2>&1 | head -3
DISPLAY=:0 import -window root /tmp/desk3.png 2>&1 && ls -l /tmp/desk3.png
