#!/bin/sh
# 部署最终 xorg.conf（显式绑定 fts 触控 + gpio 按键）并重启 X 验证输入
mkdir -p /etc/X11 /run/sshd

cat > /etc/X11/xorg.conf <<'XEOF'
Section "ServerFlags"
	Option "AllowMouseOpenFail" "true"
	Option "BlankTime" "0"
	Option "DontZap" "false"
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

Section "InputDevice"
	Identifier "fts-touch"
	Driver "libinput"
	Option "Device" "/dev/input/event3"
	Option "Tapping" "on"
	Option "TappingButtonMap" "lrm"
	Option "ScrollMethod" "twofinger"
	Option "NaturalScrolling" "false"
EndSection

Section "InputDevice"
	Identifier "gpio-keys"
	Driver "libinput"
	Option "Device" "/dev/input/event2"
EndSection

Section "ServerLayout"
	Identifier "layout0"
	Screen "screen0"
	InputDevice "fts-touch" "CorePointer"
	InputDevice "gpio-keys" "CoreKeyboard"
EndSection
XEOF

echo "--- conf written"
grep -c Section /etc/X11/xorg.conf

pkill -f "Xorg :0" 2>/dev/null
pkill openbox 2>/dev/null
pkill xterm 2>/dev/null
sleep 2
chvt 1 2>/dev/null
ls -l /dev/input/event3 /dev/input/event2

nohup Xorg :0 -config /etc/X11/xorg.conf -logfile /tmp/xorg2.log -noreset >/tmp/xorg2.out 2>&1 &
sleep 8
echo "--- alive:"; pgrep -a Xorg | head -2
echo "--- input add log:"
grep -E "libinput|Adding|Using|fts|gpio" /tmp/xorg2.log | head -25
echo "--- errors:"
grep -E "^(EE)|failed|No such" /tmp/xorg2.log | head -10
