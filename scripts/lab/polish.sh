#!/bin/sh
echo "--- before:"; cat -n /usr/local/bin/desktop-session
sed -i 's/-fs 15/-fs 18/; s/-geometry 60x40+0+0/-geometry 96x100+0+0/' /usr/local/bin/desktop-session
echo "--- after:"; cat -n /usr/local/bin/desktop-session

# chrony 开机自启
grep -q "chronyd" /etc/thyme-boot.sh || cat >> /etc/thyme-boot.sh <<'EOS'

# 6) 时间同步（无 RTC，开机必须校时，否则 apt/HTTPS 全废）
if [ -x /usr/sbin/chronyd ]; then
  pkill -x chronyd 2>/dev/null
  sleep 1
  nohup chronyd -f /etc/chrony/chrony.conf >/tmp/chronyd.log 2>&1 &
fi
EOS
tail -5 /etc/thyme-boot.sh

echo "--- restart desktop"
/usr/local/bin/desktop restart >/dev/null 2>&1
sleep 5
DISPLAY=:0 import -window root /tmp/desk2.png
ls -l /tmp/desk2.png
DISPLAY=:0 xinput list --short | head -8
