#!/bin/sh
DISPLAY=:0 nohup xterm -fa "DejaVu Sans Mono" -fs 18 -bg "#1e1e2e" -fg "#cdd6f4" -geometry 34x28+40+80 -e sh -c 'echo "THYME MAINLINE DESKTOP"; uname -r; echo; echo "X11 + openbox on msm DRM"; sleep 100000' >/tmp/xterm.log 2>&1 &
sleep 3
pgrep -a xterm
dd if=/dev/fb0 of=/tmp/fb.raw bs=4352 count=2340 2>/dev/null
gzip -1 -c /tmp/fb.raw > /tmp/fb.raw.gz
ls -l /tmp/fb.raw.gz
