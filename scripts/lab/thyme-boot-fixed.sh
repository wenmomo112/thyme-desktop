#!/bin/sh
# 开机联网 + sshd（由 init 调用，失败不影响系统）
exec >>/tmp/thyme-boot.log 2>&1
echo "boot-hook start $(date)"

# 1) 拉起 wlan0
ip link set wlan0 up 2>/dev/null
iw dev wlan0 set power_save off 2>/dev/null

# 2) wpa_supplicant（先试 5G 配置，失败再试 2.4G）
CONF=/etc/wpa_supplicant/wpa.conf
[ -f "$CONF" ] || CONF=/etc/wpa_supplicant/wpa-24g.conf
if [ -f "$CONF" ]; then
  pkill -x wpa_supplicant 2>/dev/null
  sleep 1
  wpa_supplicant -B -i wlan0 -D nl80211 -c "$CONF" -f /tmp/wpa.log
  i=0
  while [ $i -lt 30 ]; do
    i=$((i+1))
    sleep 1
    iw dev wlan0 link 2>/dev/null | grep -q "^Connected" && break
  done
fi

# 3) 地址 + 路由 + DNS
ip addr replace 192.168.1.91/24 dev wlan0 2>/dev/null
ip route replace default via 192.168.1.1 dev wlan0 2>/dev/null
printf 'nameserver 192.168.1.1\nnameserver 8.8.8.8\n' > /etc/resolv.conf

# 4) sshd
mkdir -p /run/sshd
[ -f /etc/ssh/ssh_host_ed25519_key ] || ssh-keygen -A >/dev/null 2>&1
pkill -x sshd 2>/dev/null
sleep 1
/usr/sbin/sshd 2>/tmp/sshd.err
echo "boot-hook done; link=$(iw dev wlan0 link 2>/dev/null | head -1); sshd=$(pgrep -c sshd)"
