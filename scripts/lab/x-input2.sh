#!/bin/sh
mkdir -p /etc/X11
sed -i 's#Driver "libinput"#Driver "evdev"#' /etc/X11/xorg.conf
cat /etc/X11/xorg.conf | grep -A3 'InputDevice'
pkill -f "Xorg :0" 2>/dev/null
sleep 2
chvt 1 2>/dev/null
nohup Xorg :0 -config /etc/X11/xorg.conf -logfile /tmp/xorg3.log -noreset >/tmp/xorg3.out 2>&1 &
sleep 7
echo "--- alive:"; pgrep -a Xorg | head -2
echo "--- input:"; grep -E "Using input driver|evdev|fts-touch|gpio-keys" /tmp/xorg3.log | head -20
echo "--- errors:"; grep -E "^(EE)" /tmp/xorg3.log | head -8
echo "--- udevd:"; ls -l /usr/lib/systemd/systemd-udevd /lib/systemd/systemd-udevd 2>&1 | head -3
