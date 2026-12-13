#!/bin/sh
set -e
echo "== xorg.conf 当前 =="
grep -A3 'Section "InputDevice"' /etc/X11/xorg.conf | head -8

echo "== 更新 /usr/local/bin/desktop =="
cat > /usr/local/bin/desktop <<'DEOF'
#!/bin/sh
# desktop —— 手机上的图形桌面控制
# 用法: desktop start|stop|restart|status|shot
XDISPLAY=:0
SESSION=/usr/local/bin/desktop-session

still_alive() { pgrep -f "Xorg $XDISPLAY" >/dev/null 2>&1; }

start() {
  if still_alive; then echo "X 已在运行"; return 0; fi
  # 触控桥：内核 fts 只上报 ABS_MT，evdev 会当成相对轴鼠标而不动，先起桥
  if [ -x /usr/local/bin/touchbridge ]; then
    pgrep -x touchbridge >/dev/null 2>&1 || {
      setsid /usr/local/bin/touchbridge /dev/input/event3 >/tmp/touchbridge.log 2>&1 </dev/null &
      sleep 1
    }
  fi
  mkdir -p /tmp/.X11-unix /var/log
  chvt 1 2>/dev/null
  nohup Xorg $XDISPLAY -config /etc/X11/xorg.conf -logfile /tmp/xorg.log -noreset >/tmp/xorg.out 2>&1 &
  i=0
  while [ $i -lt 40 ]; do
    i=$((i+1)); sleep 0.5
    still_alive && DISPLAY=$XDISPLAY xdpyinfo >/dev/null 2>&1 && break
  done
  sleep 1
  nohup env DISPLAY=$XDISPLAY $SESSION >/tmp/desktop-session.log 2>&1 &
  sleep 2
  echo "X: $(pgrep -f "Xorg $XDISPLAY" | head -1)  openbox: $(pgrep -c openbox)"
}

stop() {
  pkill -f "desktop-session" 2>/dev/null
  pkill openbox 2>/dev/null
  pkill xterm 2>/dev/null
  pkill -f "Xorg $XDISPLAY" 2>/dev/null
  echo "已停止"
}

case "$1" in
  start) start ;;
  stop) stop ;;
  restart) stop; sleep 2; start ;;
  status)
    still_alive && echo "X 运行中 pid=$(pgrep -f "Xorg $XDISPLAY" | head -1)" || echo "X 未运行"
    echo "openbox=$(pgrep -c openbox) xterm=$(pgrep -c xterm)"
    DISPLAY=$XDISPLAY xrandr 2>/dev/null | head -3
    ;;
  shot)
    DISPLAY=$XDISPLAY import -window root /tmp/desktop-shot.png && ls -l /tmp/desktop-shot.png
    ;;
  *) echo "用法: desktop start|stop|restart|status|shot" ;;
esac
DEOF
chmod +x /usr/local/bin/desktop
sh -n /usr/local/bin/desktop && echo "sh -n ok"

echo "== 保证桥在跑 =="
pgrep -x touchbridge >/dev/null 2>&1 || { setsid /usr/local/bin/touchbridge /dev/input/event3 >/tmp/touchbridge.log 2>&1 </dev/null & sleep 2; }
ls -l /dev/input/thyme-touch

echo "== 重启桌面 =="
/usr/local/bin/desktop restart
sleep 8
echo "--- input log ---"
grep -iE "thyme-touch|absolute|initialized for|faking|Failed to|no buttons" /tmp/xorg.log | tail -12
echo "--- xinput ---"
DISPLAY=:0 xinput list --short
