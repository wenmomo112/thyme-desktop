#!/bin/sh
# 一键拍一张：配管线 -> thyme-cam 取帧+3A -> ImageMagick 转 PNG
# 用法: cam-snap.sh out.png [thyme-cam 的其它参数...]
#   cam-snap.sh /tmp/a.png                     默认 10 帧收敛、target 128
#   cam-snap.sh /tmp/a.png --af --target 180   先对焦再拍、目标亮一点
# 说明：夜间/暗环境传感器没有模拟增益控制（驱动只暴露 exposure），
#       想看清画面：echo 200 > /sys/class/leds/white:flash/brightness 开手电补光，拍完 echo 0 关掉。
set -e
OUT=${1:?用法: cam-snap.sh out.png [thyme-cam 参数...]}
shift
thyme-cam-prep >/dev/null
TMP="${OUT%.png}.ppm"
thyme-cam "$@" --out "$TMP"
convert "$TMP" "$OUT"
rm -f "$TMP"
echo "saved $OUT"