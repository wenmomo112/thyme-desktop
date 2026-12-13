#!/bin/sh
echo "=== X input devices"
grep -E "libinput|touch|fts|Input device|Adding input" /tmp/xorg.log | head -25
echo "=== wpa bits"
ls -l /usr/sbin/wpa_supplicant /usr/sbin/wpa_cli /usr/bin/wpa_cli 2>&1
echo "--- running wpa:"
ps -ef | grep -c "[w]pa_supplicant"
ps -ef | grep "[w]pa_supplicant" | head -3
echo "--- boot hook:"
cat /etc/thyme-boot.sh 2>&1 | head -40
echo "--- wpa conf:"
ls -l /etc/wpa_supplicant/ 2>&1
echo "--- ctrl socket:"
ls -l /var/run/wpa_supplicant/ /run/wpa_supplicant/ 2>&1 | head -10
