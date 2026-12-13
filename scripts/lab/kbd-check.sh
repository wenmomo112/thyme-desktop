#!/sh
#!/bin/sh
DISPLAY=:0 xdotool search --class xvkbd 2>/dev/null | while read w; do echo "win=$w"; DISPLAY=:0 xdotool getwindowgeometry $w; DISPLAY=:0 xdotool getwindowname $w; done
sleep 2
DISPLAY=:0 import -window root /tmp/final3.png