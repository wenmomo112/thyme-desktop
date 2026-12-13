#!/bin/sh
set -e
export DEBIAN_FRONTEND=noninteractive
echo "== 1. 装 udev（只装守护，不动 init） =="
apt-get install -y --no-install-recommends udev >/tmp/apt-udev.log 2>&1 || { tail -15 /tmp/apt-udev.log; exit 1; }
ls -l /usr/lib/systemd/systemd-udevd /lib/systemd/systemd-udevd 2>/dev/null || true
dpkg -l | grep -E "^ii  (udev|systemd)" | awk '{print $2, $3}' | head -6
ls -l /sbin/init /usr/sbin/init 2>/dev/null | head -3

echo "== 2. 起 udevd =="
mkdir -p /run/udev/rules.d
pgrep -x systemd-udevd >/dev/null 2>&1 || setsid /usr/lib/systemd/systemd-udevd --daemon >/tmp/udevd.log 2>&1
sleep 2
pgrep -a systemd-udevd | head -2
udevadm trigger --action=add --subsystem-match=input >/dev/null 2>&1
udevadm settle --timeout=10 2>/dev/null || true
udevadm info -q property -n /dev/input/event3 2>/dev/null | grep -E "ID_INPUT|NAME" | head -8

echo "== 3. 让 udevd 开机随钩子起 =="
grep -q "systemd-udevd" /etc/thyme-boot.sh || cat >> /etc/thyme-boot.sh <<'HEOF'

# 8) udev 守护（libinput 依赖它识别触摸屏）
if [ -x /usr/lib/systemd/systemd-udevd ]; then
  mkdir -p /run/udev/rules.d
  pgrep -x systemd-udevd >/dev/null 2>&1 || setsid /usr/lib/systemd/systemd-udevd --daemon >/tmp/udevd.log 2>&1
  sleep 2
  udevadm trigger --action=add --subsystem-match=input >/dev/null 2>&1
fi
HEOF
tail -6 /etc/thyme-boot.sh

echo "== 4. X 输入改用 libinput =="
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

Section "InputDevice"
	Identifier "thyme-touch"
	Driver "libinput"
	Option "Device" "/dev/input/thyme-touch"
	Option "CalibrationMatrix" "1 0 0 0 1 0 0 0 1"
	Option "Tapping" "false"
EndSection

Section "InputDevice"
	Identifier "gpio-keys"
	Driver "libinput"
	Option "Device" "/dev/input/event2"
EndSection

Section "ServerLayout"
	Identifier "layout0"
	Screen "screen0"
	InputDevice "thyme-touch" "CorePointer"
	InputDevice "gpio-keys" "CoreKeyboard"
EndSection
XEOF

/usr/local/bin/desktop restart
sleep 10
echo "== 5. 日志 =="
grep -iE "libinput|thyme-touch" /tmp/xorg.log | grep -iE "Device|Adding|initialized|error|bug" | tail -6
echo "== 6. 设备列表 =="
DISPLAY=:0 xinput list --short
