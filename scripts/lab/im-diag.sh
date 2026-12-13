#!/bin/sh
export DISPLAY=:0
setsid xterm -geometry 90x40 -e sh -c "fcitx5-diagnose >/tmp/diag.log 2>&1; echo ===REMOTE=== >>/tmp/diag.log; fcitx5-remote -n >>/tmp/diag.log 2>&1" &
sleep 12
grep -nE "XIM|xim|DBus|dbus|Frontend|Error|error|Current Input Method|Available Input Methods" /tmp/diag.log | head -40