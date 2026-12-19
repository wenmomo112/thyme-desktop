#!/bin/sh
# thyme (小米 10S / SM8250 / qcom-camss) 主摄 media 管线一键配置
#
# 做的事（幂等，可反复跑）：
#   1) 打开 s5khmx -> csiphy3 -> csid0 -> vfe0_rdi0 链路
#   2) 把 4 个子设备 pad 的格式都设成 SGRBG10_1X10/3008x2256
#   3) 把 VFE0 的 video 节点设成 3008x2256 pgAA
#   4) 打印定位到的设备节点（sensor / vcm / video），供 thyme-cam 使用
#
# 背景：
#  - 冷启动后 csiphy3:1->csid0:0 和 csid0:1->vfe0_rdi0:0 都是 disabled；
#    v4l2-ctl 不会自己配拓扑，必须手工 media-ctl。
#  - 子设备格式和 video 节点 pixelformat 必须严格匹配（SGRBG10_1X10 <-> pgAA），
#    否则 STREAMON 返回 EPIPE(Link has been severed)，dmesg 只有 call_s_stream WARN。
#  - 每次 media-ctl -l 只能带一个 -l（多个 -l 只有最后一个生效）。
#  - 格式设错/链路没开时硬起 STREAMON 会卡死在等帧；此时 kill 掉 v4l2-ctl 再重来即可，
#    必要时重跑本脚本恢复链路。
#
# 用法： cam-prep.sh [video节点名]   默认 msm_vfe0_video0
set -e
VIDNAME=${1:-msm_vfe0_video0}
M=/dev/media0
W=3008; H=2256
SENSOR='s5khmx 21-003d'
VCM='ak7375 21-000c'
FMT="fmt:SGRBG10_1X10/${W}x${H}"

# --- 定位节点 ---
# media-ctl -e 直接打印设备节点路径（如 /dev/v4l-subdev26）
devnode() { media-ctl -d "$M" -e "$1" 2>/dev/null | head -1 | tr -d ' '; }
SENSOR_DEV=$(devnode "$SENSOR")
VCM_DEV=$(devnode "$VCM" || true)
VIDEO=""
for n in /sys/class/video4linux/video*; do
  [ "$(cat "$n/name" 2>/dev/null)" = "$VIDNAME" ] && VIDEO="/dev/$(basename "$n")"
done
[ -n "$VIDEO" ] || { echo "找不到 video 节点 $VIDNAME" >&2; exit 1; }
[ -n "$SENSOR_DEV" ] || { echo "找不到 sensor 子设备 $SENSOR" >&2; exit 1; }

# --- 链路 ---
media-ctl -d "$M" -l '"msm_csiphy3":1 -> "msm_csid0":0[1]'
media-ctl -d "$M" -l '"msm_csid0":1 -> "msm_vfe0_rdi0":0[1]'

# --- 子设备格式 ---
media-ctl -d "$M" --set-v4l2 "\"$SENSOR\":0[$FMT]"
media-ctl -d "$M" --set-v4l2 "\"msm_csiphy3\":0[$FMT]"
media-ctl -d "$M" --set-v4l2 "\"msm_csid0\":0[$FMT]"
media-ctl -d "$M" --set-v4l2 "\"msm_csid0\":1[$FMT]"

# --- video 节点格式 ---
v4l2-ctl -d "$VIDEO" --set-fmt-video=width=$W,height=$H,pixelformat=pgAA

echo "SENSOR_DEV=$SENSOR_DEV"
echo "VCM_DEV=${VCM_DEV:-none}"
echo "VIDEO=$VIDEO"
media-ctl -d "$M" -p | grep -E 'csiphy3":1 ->|csid0":1 ->' || true
v4l2-ctl -d "$VIDEO" --get-fmt-video | sed -n '2,3p'