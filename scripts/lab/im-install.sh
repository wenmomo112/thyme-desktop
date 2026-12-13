#!/bin/sh
export DEBIAN_FRONTEND=noninteractive
apt-get install -y --no-install-recommends onboard fcitx5 fcitx5-chinese-addons fcitx5-frontend-gtk3 dbus-x11 fonts-noto-cjk >/tmp/apt-im.log 2>&1 || { tail -20 /tmp/apt-im.log; exit 1; }
for b in onboard fcitx5 dbus-launch; do printf "%-12s %s\n" $b "$(command -v $b)"; done
dpkg -l | grep -E "^ii  (onboard|fcitx5|fcitx5-chinese)" | awk '{print $2, $3}'