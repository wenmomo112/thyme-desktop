#!/sh
#!/bin/sh
echo "=========== 现状体检 ==========="
echo "[1] 显示"
grep -E "^(0|1) " /sys/class/graphics/fb0/virtual_size 2>/dev/null || echo "fb0 无"
echo "fb0: $(cat /sys/class/graphics/fb0/virtual_size 2>/dev/null)  $(cat /sys/class/graphics/fb0/bits_per_pixel 2>/dev/null)bpp"
DISPLAY=:0 xrandr 2>/dev/null | sed -n 2p
echo "backlight: $(cat /sys/class/backlight/*/brightness)/$(cat /sys/class/backlight/*/max_brightness)"

echo "[2] 输入（libinput）"
DISPLAY=:0 xinput list --short 2>/dev/null | grep -v "Virtual core"
DISPLAY=:0 xinput list-props 7 2>/dev/null | grep -iE "libinput (Tap|Natural|Accel)|Device Enabled|Coordinate" | head -6

echo "[3] 桌面组件"
for p in Xorg openbox tint2 xfce4-terminal xvkbd fcitx5 screen-guard systemd-udevd; do printf "%-18s %s\n" $p "$(pgrep -c -x $p 2>/dev/null || echo 0)"; done

echo "[4] 网络"
iw dev wlan0 link 2>/dev/null | sed -n "1,4p"
ip -4 addr show wlan0 2>/dev/null | sed -n "s/.*inet //p"
echo "dns: $(head -1 /etc/resolv.conf)"

echo "[5] 服务/容器"
pgrep -c sshd; docker ps --format "{{.Names}}:{{.Status}}" 2>/dev/null
pgrep -x dockerd >/dev/null && echo "dockerd up"

echo "[6] 时间"
date
chronyc tracking 2>/dev/null | sed -n "s/System time/System time/p"

echo "[7] 存储"
df -h / | tail -1

echo "[8] 硬件缺口（对照成熟系统）"
ls /dev/video* 2>/dev/null || echo "camera: 无 /dev/video*"
ls /dev/snd 2>/dev/null | head -3 || echo "audio: 无 /dev/snd"
ls /sys/class/power_supply/ 2>/dev/null | tr '\n' ' '; echo
ls /sys/class/thermal/ 2>/dev/null | head -4
ls /sys/class/leds/ 2>/dev/null | head -4
grep -c . /proc/modules 2>/dev/null | sed "s/^/modules: /"

echo "[9] 息屏守护"
cat /etc/thyme-screen.conf | grep -v "^#"
tail -2 /tmp/screen-guard.log 2>/dev/null

echo "[10] 开机钩子段落"
grep -nE "^# [0-9]\)" /etc/thyme-boot.sh
