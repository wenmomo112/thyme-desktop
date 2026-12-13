#!/bin/sh
echo "--- xorg drivers"
ls /usr/lib/xorg/modules/drivers/
echo "--- fb geometry"
cat /sys/class/graphics/fb0/virtual_size
cat /sys/class/graphics/fb0/bits_per_pixel
cat /sys/class/graphics/fb0/stride 2>/dev/null
echo "--- drm connectors"
for c in /sys/class/drm/card0-*/status; do
  d=$(dirname "$c")
  printf '%s %s enabled=%s\n' "$(basename "$d")" "$(cat "$c")" "$(cat "$d/enabled" 2>/dev/null)"
done
echo "--- active vt"
cat /sys/class/tty/tty0/active
echo "--- xorg wrapper"
cat /usr/bin/Xorg
