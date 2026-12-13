#!/bin/sh
# 全屏终端面板 + 时间同步
sed -i 's#-geometry 60x40+0+0#-geometry 98x110+0+0 -fs 18#' /usr/local/bin/desktop-session
grep xterm /usr/local/bin/desktop-session

echo "--- 时间同步"
DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends chrony > /tmp/chrony.log 2>&1
sed -i '1i server ntp.aliyun.com iburst\nserver ntp.tencent.com iburst\nmakestep 1.0 3\nrtcsync' /etc/chrony/chrony.conf 2>/dev/null
pkill -x chronyd 2>/dev/null
mkdir -p /var/lib/chrony
nohup chronyd -f /etc/chrony/chrony.conf > /tmp/chronyd.log 2>&1 &
sleep 8
echo "date: $(date -u)"
chronyc -n sources 2>&1 | head -4
chronyc -n tracking 2>&1 | grep -E "System time|Last offset" | head -3
