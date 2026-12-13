#!/bin/sh
pid=$(pgrep -x xfce4-terminal | head -1)
echo "term pid=$pid"
envs=$(tr '\0' '\n' < /proc/$pid/environ | grep -E "^DBUS_SESSION_BUS_ADDRESS=|^DISPLAY=|^GTK_IM_MODULE=|^XMODIFIERS=|^LC_ALL=")
echo "$envs"
eval "export $(echo "$envs" | tr '\n' ' ')"
echo "--- remote ---"
fcitx5-remote -n 2>&1
fcitx5-remote 2>&1
echo "--- fcitx procs ---"
pgrep -a fcitx5
echo "--- log ---"
tail -n 8 /tmp/fcitx5.log
echo "--- gtk im module ---"
ls -l /usr/lib/aarch64-linux-gnu/gtk-3.0/3.0.0/immodules/ 2>/dev/null | head -5
echo "--- addons ---"
fcitx5-diagnose 2>&1 | grep -n -i -E "fcitx is running|input method|xim|gtk|im module" | head -20
