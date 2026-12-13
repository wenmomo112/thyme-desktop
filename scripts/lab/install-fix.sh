#!/bin/sh
set -e
cd /tmp
mkdir -p fix
tar xzf /tmp/fixmin.tgz -C /tmp/fix
cp -f /tmp/fix/ip /usr/sbin/ip
cp -f /tmp/fix/iw /usr/sbin/iw
cp -f /tmp/fix/*.so.* /usr/lib/aarch64-linux-gnu/ 2>/dev/null || true
chmod 755 /usr/sbin/ip /usr/sbin/iw
ldconfig 2>/dev/null || true
/usr/sbin/ip link set wlan0 up
/usr/sbin/ip addr replace 192.168.1.91/24 dev wlan0
/usr/sbin/ip route replace default via 192.168.1.1 dev wlan0
mkdir -p /run/sshd
/usr/sbin/sshd
echo FIXDONE
/usr/sbin/ip -br addr show wlan0
echo "sshd=$(pgrep -c sshd)"
