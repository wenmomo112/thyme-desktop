#!/bin/sh
# s5khmx（主摄）首帧抓取：thyme / SM8250 / qcom-camss
#
# 关键点：camss 的 video 节点 pixelformat 必须和 csid 输出 pad 的 mbus code 严格对应，
# 否则 video_check_format() 直接返回 -EPIPE，用户态看到的就是 VIDIOC_STREAMON
# 返回 -1 (Broken pipe)，而 dmesg 里不会有任何记录（这个分支不打日志，只有
# pipeline_start 失败时才打 "Failed to start media pipeline"）。
#
# s5khmx 驱动实际吐出的是 SGRBG10_1X10/3008x2256（设 1504x1128 会被 clamp 回全分辨率），
# 对应的 V4L2 像素格式是 pgAA（10-bit Bayer GRGR/BGBG Packed），不是 pBAA。
#
# 用法：./cam-capture.sh [输出文件]   默认 /tmp/frame.raw（3008x2256 打包 10bit，8482560 B）

set -e
OUT=${1:-/tmp/frame.raw}
M=/dev/media0

media-ctl -d $M -l '"msm_csiphy3":1 -> "msm_csid0":0[1]'
media-ctl -d $M -l '"msm_csid0":1 -> "msm_vfe0_rdi0":0[1]'

media-ctl -d $M --set-v4l2 '"s5khmx 21-003d":0[fmt:SGRBG10_1X10/3008x2256]'
media-ctl -d $M --set-v4l2 '"msm_csiphy3":0[fmt:SGRBG10_1X10/3008x2256]'
media-ctl -d $M --set-v4l2 '"msm_csid0":0[fmt:SGRBG10_1X10/3008x2256]'
media-ctl -d $M --set-v4l2 '"msm_csid0":1[fmt:SGRBG10_1X10/3008x2256]'

v4l2-ctl -d /dev/video2 --set-fmt-video=width=3008,height=2256,pixelformat=pgAA
v4l2-ctl -d /dev/video2 --stream-mmap --stream-count=1 --stream-to="$OUT"
ls -l "$OUT"
