#!/bin/sh
# thyme 主线实机能力盘点（2026-12-13）—— 只读，不改任何东西
S() { echo; echo "===== $* ====="; }

S "BASICS"
uname -a
date -u "+utc=%Y-%m-%dT%H:%M:%SZ  epoch=%s"
uptime
cat /proc/cmdline
echo "hostname=$(hostname)"

S "CPU / MEM"
grep -c processor /proc/cpuinfo
cat /sys/devices/system/cpu/possible /sys/devices/system/cpu/online 2>/dev/null
grep MHz /proc/cpuinfo | sort -u | head -4
free -m | head -3
cat /sys/firmware/devicetree/model 2>/dev/null; echo

S "BLOCK / FS"
cat /proc/partitions | head -20
mount | head -20
df -h | head -10

S "USB GADGET"
ls /sys/class/udc 2>/dev/null
cat /sys/class/udc/*/state 2>/dev/null
ls -l /dev/ttyGS* 2>/dev/null

S "NET / WIFI"
ip -br addr
iw dev wlan0 link 2>/dev/null | head -8
cat /sys/class/net/wlan0/address 2>/dev/null

S "POWER SUPPLY / CHARGE"
ls /sys/class/power_supply 2>/dev/null
for d in /sys/class/power_supply/*; do
  [ -d "$d" ] || continue
  echo "-- $d"
  for f in type capacity voltage_now current_now status health; do
    [ -r "$d/$f" ] && echo "   $f=$(cat $d/$f 2>/dev/null)"
  done
done

S "THERMAL / HWMON"
for z in /sys/class/thermal/thermal_zone*; do
  [ -e "$z/type" ] || continue
  echo "$(basename $z) type=$(cat $z/type 2>/dev/null) temp=$(cat $z/temp 2>/dev/null)"
done
ls /sys/class/hwmon 2>/dev/null
for h in /sys/class/hwmon/hwmon*; do
  [ -e "$h/name" ] && echo "hwmon $(basename $h) name=$(cat $h/name 2>/dev/null)"
done

S "DRM / GPU / DISPLAY"
ls -l /dev/dri 2>/dev/null
ls /sys/class/drm 2>/dev/null
ls /sys/class/backlight 2>/dev/null
for b in /sys/class/backlight/*; do
  [ -d "$b" ] && echo "   $b brightness=$(cat $b/brightness 2>/dev/null)/$(cat $b/max_brightness 2>/dev/null)"
done
ls /dev/fb* 2>/dev/null
cat /sys/class/graphics/fb0/virtual_size 2>/dev/null

S "REMOTEPROC / DSP"
ls /sys/class/remoteproc 2>/dev/null
for r in /sys/class/remoteproc/remoteproc*; do
  [ -d "$r" ] && echo "   $(basename $r) name=$(cat $r/name 2>/dev/null) state=$(cat $r/state 2>/dev/null)"
done
ls /sys/bus/platform/drivers/qcom,qrtr 2>/dev/null | head -3
ls /dev/qrtr* /dev/fastrpc* /dev/snd/* 2>/dev/null

S "SOUND"
ls /proc/asound 2>/dev/null | head -8
cat /proc/asound/cards 2>/dev/null | head -8

S "INPUT / TOUCH"
cat /proc/bus/input/devices 2>/dev/null | grep -E "^N:|^H:" | head -20

S "BLUETOOTH"
ls /sys/class/bluetooth 2>/dev/null
rfkill list 2>/dev/null | head -10

S "VIDEO / CAMERA"
ls /dev/video* /dev/media* /dev/v4l-by-name 2>/dev/null | head -10

S "FIRMWARE LOADED?"
ls /lib/firmware 2>/dev/null | head -20
ls /lib/firmware/qcom/sm8250 2>/dev/null | head -20
ls /lib/firmware/ath11k/QCA6390/hw2.0 2>/dev/null | head -10
dmesg 2>/dev/null | grep -iE "direct-miss|firmware: failed" | head -15

S "DMESG ERRORS (tail)"
dmesg -l err,warn 2>/dev/null | tail -40

S "PKG MGMT"
dpkg -l 2>/dev/null | wc -l
dpkg -l 2>/dev/null | tail -n +6 | awk '{print $2}' | tr '\n' ' ' | fold -w 200 | head -12
cat /etc/apt/sources.list 2>/dev/null | grep -v '^#' | grep -v '^$' | head -6
ls /etc/apt/sources.list.d 2>/dev/null

S "INTERNET"
cat /etc/resolv.conf 2>/dev/null | head -4
ping -c 2 -W 3 8.8.8.8 2>&1 | tail -3
getent hosts archive.ubuntu.com 2>&1 | head -2
echo "INVENTORY_END"
