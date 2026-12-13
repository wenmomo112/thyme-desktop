#!/bin/sh
exec >/tmp/desk.log 2>&1
export DEBIAN_FRONTEND=noninteractive
echo "== step1 dpkg --configure -a"
dpkg --configure -a
echo "== step2 apt -f install"
apt-get -f install -y
echo "== step3 install xorg stack"
apt-get install -y --no-install-recommends \
  xserver-xorg-core xserver-xorg-legacy xserver-xorg-input-libinput \
  xserver-xorg-input-evdev xserver-xorg-video-fbdev xinit openbox xterm \
  x11-xserver-utils x11-apps fonts-dejavu-core dbus-x11
echo "== rc=$?"
echo "== bins"
ls -l /usr/bin/Xorg /usr/bin/openbox /usr/bin/xterm /usr/bin/xinit 2>&1
echo "DESK_DONE"
