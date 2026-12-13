#!/bin/sh
# 安装/刷新 xorg.conf 并启动 X + openbox
mkdir -p /etc/X11 /var/log

cat > /etc/X11/xorg.conf <<'XEOF'
Section "ServerFlags"
	Option "AllowMouseOpenFail" "true"
	Option "BlankTime" "0"
EndSection

Section "Device"
	Identifier "msm"
	Driver "modesetting"
	Option "AccelMethod" "none"
EndSection

Section "Monitor"
	Identifier "DSI-1"
	Option "DPMS" "false"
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

Section "InputClass"
	Identifier "touchscreen"
	MatchIsTouchscreen "on"
	Driver "libinput"
	Option "Tapping" "on"
EndSection

Section "InputClass"
	Identifier "kbd"
	MatchIsKeyboard "on"
	Driver "libinput"
EndSection

Section "ServerLayout"
	Identifier "layout0"
	Screen "screen0"
EndSection
XEOF

pkill -f "Xorg :0" 2>/dev/null
pkill -f "xinit" 2>/dev/null
pkill openbox 2>/dev/null
sleep 1
chvt 1 2>/dev/null

echo "--- start xorg"
nohup Xorg :0 -config /etc/X11/xorg.conf -logfile /tmp/xorg.log -noreset >/tmp/xorg.out 2>&1 &
sleep 8
echo "--- alive:"; pgrep -a Xorg
echo "--- log:"; tail -n 30 /tmp/xorg.log
echo "--- xrandr:"; DISPLAY=:0 xrandr 2>&1
nohup env DISPLAY=:0 openbox >/tmp/openbox.log 2>&1 &
sleep 2
echo "--- openbox:"; pgrep -a openbox
echo "--- fb stride:"; cat /sys/class/graphics/fb0/stride
