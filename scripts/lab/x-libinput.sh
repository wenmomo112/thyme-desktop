#!/bin/sh
set -e
cp -n /etc/X11/xorg.conf /etc/X11/xorg.conf.evdev.bak 2>/dev/null || true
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
	Identifier "fts-touch"
	Driver "libinput"
	Option "Device" "/dev/input/event3"
	Option "TransformationMatrix" "1 0 0 0 1 0 0 0 1"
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
EOF
sh -n /usr/local/bin/desktop
/usr/local/bin/desktop restart >/dev/null 2>&1
sleep 7
echo "--- xorg log (input) ---"
grep -iE "libinput|fts|Open file|never initialized|error" /tmp/xorg.log | tail -15
echo "--- xinput ---"
DISPLAY=:0 xinput list --short 2>&1 | head -8
echo "--- xrandr ---"
DISPLAY=:0 xrandr 2>&1 | head -5
