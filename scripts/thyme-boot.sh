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

# 5) 图形桌面（X11 + openbox）
if [ -x /usr/local/bin/desktop ]; then
  /usr/local/bin/desktop start >>/tmp/thyme-boot.log 2>&1
fi

# 6) 时间同步（无 RTC，开机必须校时，否则 apt/HTTPS 全废）
if [ -x /usr/sbin/chronyd ]; then
  pkill -x chronyd 2>/dev/null
  sleep 1
  nohup chronyd -f /etc/chrony/chrony.conf >/tmp/chronyd.log 2>&1 &
fi

# 7) Docker 与常驻服务守护（dockerd / 容器 / sshd 掉了自动拉起）
if [ -x /usr/local/bin/thyme-svc ]; then
  pgrep -f "thyme-svc run" >/dev/null 2>&1 || setsid sh /usr/local/bin/thyme-svc run >>/tmp/thyme-svc.log 2>&1 </dev/null &
  sleep 2
fi

# 8) udev 守护（libinput 依赖它识别触摸屏）
if [ -x /usr/lib/systemd/systemd-udevd ]; then
  mkdir -p /run/udev/rules.d
  pgrep -x systemd-udevd >/dev/null 2>&1 || setsid /usr/lib/systemd/systemd-udevd --daemon >/tmp/udevd.log 2>&1
  sleep 2
  udevadm trigger --action=add --subsystem-match=input >/dev/null 2>&1
fi

# 9) 省电守护：CPU 低负载时把在线核数降到 1（投屏时保底 4 核）
if [ -x /usr/local/bin/thyme-powersave ]; then
  pgrep -f "thyme-powersave run" >/dev/null 2>&1 || \
    setsid /usr/local/bin/thyme-powersave run >>/var/log/thyme-powersave.log 2>&1 </dev/null &
fi

# 10) 电源键（短按熄屏/亮屏，长按电源菜单）+ 空闲自动熄屏守护
if [ -x /usr/local/bin/thyme-powerkey ]; then
  /usr/local/bin/thyme-powerkey start >/dev/null 2>&1
fi
if [ -x /usr/local/bin/screen-guard ]; then
  i=0
  while [ $i -lt 30 ]; do
    DISPLAY=:0 xprintidle >/dev/null 2>&1 && break
    i=$((i+1)); sleep 1
  done
  pgrep -f "[s]creen-guard" >/dev/null 2>&1 || \
    DISPLAY=:0 setsid /usr/local/bin/screen-guard >>/var/log/thyme-screen.log 2>&1 </dev/null &
fi
