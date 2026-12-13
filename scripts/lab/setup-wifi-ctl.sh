#!/bin/sh
# 建立 wpa_supplicant 控制接口 + 安装 wifi 调试命令（一次性）
set -e
mkdir -p /run/wpa_supplicant

# 1) wpa.conf 增加 ctrl_interface / update_config（保留原有 network 块）
CONF=/etc/wpa_supplicant/wpa.conf
if [ -f "$CONF" ]; then
  grep -q ctrl_interface "$CONF" || {
    cp "$CONF" "$CONF.bak"
    sed -i '1i ctrl_interface=/run/wpa_supplicant\nctrl_interface_group=0\nupdate_config=1' "$CONF"
  }
  echo "--- $CONF"
  head -6 "$CONF"
  grep -c 'network={' "$CONF"
fi

# 2) 安装 wifi 命令
if [ -f /tmp/wifi ]; then
  install -m 0755 /tmp/wifi /usr/local/bin/wifi
fi
ls -l /usr/local/bin/wifi /usr/sbin/wpa_cli

# 3) 后台重启 wpa_supplicant（会短暂断网，用 nohup 避免 SSH 断开影响）
cat > /tmp/wpa-restart.sh <<'EOS'
#!/bin/sh
sleep 1
pkill -x wpa_supplicant 2>/dev/null
sleep 2
ip link set wlan0 up
wpa_supplicant -B -i wlan0 -D nl80211 -c /etc/wpa_supplicant/wpa.conf -f /tmp/wpa.log
i=0
while [ $i -lt 30 ]; do
  i=$((i+1)); sleep 1
  iw dev wlan0 link 2>/dev/null | grep -q '^Connected' && break
done
ip addr replace 192.168.1.91/24 dev wlan0 2>/dev/null
ip route replace default via 192.168.1.1 dev wlan0 2>/dev/null
printf 'nameserver 192.168.1.1\nnameserver 8.8.8.8\n' > /etc/resolv.conf
echo "restart ok $(date): $(iw dev wlan0 link | head -1)" >> /tmp/wpa-restart.log
EOS
chmod +x /tmp/wpa-restart.sh
nohup /tmp/wpa-restart.sh >/tmp/wpa-restart.out 2>&1 &
echo "restart scheduled"
