#!/bin/sh
# thyme 主线 Ubuntu rootfs 的 PID1（v2：+Docker +chrony +NTP 时间）
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export PATH

say() {
  echo "$*" >/dev/kmsg 2>/dev/null
  echo "$*" >/dev/console 2>/dev/null
}

# --- 基础挂载 ---
mount -t proc proc /proc 2>/dev/null
mount -t sysfs sysfs /sys 2>/dev/null
mount -t devtmpfs devtmpfs /dev 2>/dev/null
mount -t devpts devpts /dev/pts 2>/dev/null
mount -t tmpfs tmpfs /run 2>/dev/null
mkdir -p /dev/pts /run /tmp /var/log /etc/ssh /root/.ssh /run/sshd /sys/fs/cgroup
chmod 1777 /tmp 2>/dev/null

echo thyme > /etc/hostname 2>/dev/null
hostname thyme 2>/dev/null

say "*** THYME BOOT v2 *** kernel=$(uname -r)"

# --- cgroup2（Docker 需要） ---
mount -t cgroup2 none /sys/fs/cgroup 2>/dev/null

# --- root 密码 ---
echo 'root:***REMOVED***' | chpasswd 2>/dev/null && say "root password set"

# --- 屏幕/串口 getty 兜底 ---
setsid /sbin/agetty --noclear tty1 38400 linux >/dev/null 2>&1 &
setsid /sbin/agetty --noclear ttyGS0 115200 linux >/dev/null 2>&1 &

# --- USB configfs gadget ---
(
  G=/sys/kernel/config/usb_gadget/g1
  mount -t configfs configfs /sys/kernel/config 2>/dev/null
  mkdir -p "$G" 2>/dev/null
  [ -d "$G" ] || exit 0
  mkdir -p "$G/strings/0x409" "$G/configs/c.1/strings/0x409" "$G/functions/acm.usb0" 2>/dev/null
  echo 0x1d6b > "$G/idVendor" 2>/dev/null
  echo 0x0104 > "$G/idProduct" 2>/dev/null
  echo 0x0100 > "$G/bcdDevice" 2>/dev/null
  echo 0x0200 > "$G/bcdUSB" 2>/dev/null
  echo THYMEDBG01 > "$G/strings/0x409/serialnumber" 2>/dev/null
  echo Thyme > "$G/strings/0x409/manufacturer" 2>/dev/null
  echo "Mainline Ubuntu" > "$G/strings/0x409/product" 2>/dev/null
  echo ACM > "$G/configs/c.1/strings/0x409/configuration" 2>/dev/null
  ln -sf "$G/functions/acm.usb0" "$G/configs/c.1/acm.usb0" 2>/dev/null
  i=0
  while [ $i -lt 20 ]; do
    i=$((i+1))
    U=$(ls /sys/class/udc 2>/dev/null | head -n 1)
    if [ -n "$U" ]; then
      echo "$U" > "$G/UDC" 2>/dev/null
      if [ -n "$(cat "$G/UDC" 2>/dev/null)" ]; then
        say "gadget bound udc=$U"
        break
      fi
    fi
    sleep 1
  done
) &

# --- 串口 shell ---
(
  i=0
  while [ $i -lt 40 ]; do
    i=$((i+1))
    [ -c /dev/ttyGS0 ] && break
    sleep 1
  done
  if [ -c /dev/ttyGS0 ]; then
    say "serial shell on ttyGS0"
    setsid sh -c 'exec </dev/ttyGS0 >/dev/ttyGS0 2>&1; exec /bin/bash -i'
  fi
) &

# --- 网络 + sshd ---
setsid sh /etc/thyme-boot.sh >/tmp/thyme-boot.log 2>&1 &

# --- 时间：chrony（wifi 起来后自动校时，apt/docker TLS 需要） ---
(
  sleep 8
  [ -x /usr/sbin/chronyd ] && setsid /usr/sbin/chronyd -x >/tmp/chronyd.log 2>&1
) &

# --- Docker（容器 restart=unless-stopped 由 daemon 自动拉起） ---
(
  sleep 3
  if [ -x /usr/bin/dockerd ]; then
    setsid /usr/bin/dockerd >/var/log/dockerd.log 2>&1 &
    say "dockerd started"
  fi
) &

# --- sshd 兜底 ---
(
  sleep 25
  mkdir -p /run/sshd
  [ -f /etc/ssh/ssh_host_ed25519_key ] || ssh-keygen -A >/dev/null 2>&1
  pgrep -x sshd >/dev/null 2>&1 || /usr/sbin/sshd 2>/tmp/sshd.err
) &

say "init done, pid1 loop"
while true; do
  sleep 60
  mkdir -p /run/sshd
  pgrep -x sshd >/dev/null 2>&1 || /usr/sbin/sshd 2>/dev/null
  # WiFi 掉线自动重连
  if ! ip link show wlan0 2>/dev/null | grep -q "state UP"; then
    ip link set wlan0 up 2>/dev/null
    pkill -x wpa_supplicant 2>/dev/null
    sleep 1
    wpa_supplicant -B -i wlan0 -D nl80211 -c /etc/wpa_supplicant/wpa.conf >/dev/null 2>&1
    sleep 5
    ip addr replace 192.168.1.91/24 dev wlan0 2>/dev/null
    ip route replace default via 192.168.1.1 dev wlan0 2>/dev/null
  fi
  # dockerd 保活
  if [ -x /usr/bin/dockerd ] && ! pgrep -x dockerd >/dev/null 2>&1; then
    setsid /usr/bin/dockerd >/var/log/dockerd.log 2>&1 &
  fi
done
