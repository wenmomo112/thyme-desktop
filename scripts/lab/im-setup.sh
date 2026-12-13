#!/bin/sh
set -e
echo "== fcitx5 配置：默认拼音 =="
mkdir -p /root/.config/fcitx5
cat > /root/.config/fcitx5/profile <<'PEOF'
[Groups/0]
Name=Default
Default Layout=us
DefaultIM=pinyin

[Groups/0/Items/0]
Name=keyboard-us
Layout=

[Groups/0/Items/1]
Name=pinyin
Layout=
PEOF
cat > /root/.config/fcitx5/config <<'CEOF'
[General]
[Hotkey]
Enumerate=true
[Behavior]
ActiveByDefault=true
ShareInputState=No
PreeditEnabledByDefault=true
CEOF

echo "== 桌面会话：dbus + fcitx5 =="
cat > /usr/local/bin/desktop-session <<'DEOF'
#!/bin/sh
export DISPLAY=:0
export LANG=C.UTF-8
export LC_ALL=C.UTF-8
export XDG_RUNTIME_DIR=/tmp/runtime-root
export GTK_IM_MODULE=fcitx
export QT_IM_MODULE=fcitx
export XMODIFIERS=@im=fcitx
export XIM=fcitx
export XIM_PROGRAM=fcitx5
mkdir -p "$XDG_RUNTIME_DIR"

pkill -x tint2 2>/dev/null
xsetroot -solid "#0b0f14" 2>/dev/null

openbox &
sleep 1

[ -f /usr/share/thyme/wall.png ] && feh --bg-fill /usr/share/thyme/wall.png 2>/dev/null

# 输入法（拼音）
fcitx5 -d --replace >/tmp/fcitx5.log 2>&1
sleep 2

# 底部面板
tint2 &
sleep 1

# 主终端
xterm -fa "DejaVu Sans Mono" -fs 17 -bg "#0e1218" -fg "#d6e2ea" \
      -geometry 64x24+24+44 -e /usr/local/bin/desktop-welcome &

wait
DEOF
chmod +x /usr/local/bin/desktop-session
sh -n /usr/local/bin/desktop-session && echo "session ok"

echo "== desktop 用 dbus-run-session 包住 =="
python3 - <<'PY'
p = "/usr/local/bin/desktop"
s = open(p).read()
old = 'no-hup env DISPLAY=$XDISPLAY $SESSION'
s = s.replace("nohup env DISPLAY=$XDISPLAY $SESSION >/tmp/desktop-session.log 2>&1 &",
              "nohup env DISPLAY=$XDISPLAY dbus-run-session -- $SESSION >/tmp/desktop-session.log 2>&1 &")
open(p, "w").write(s)
print("dbus-run-session" in s)
PY
grep -n "desktop-session" /usr/local/bin/desktop

echo "== 屏幕键盘换成 onboard =="
cat > /usr/local/bin/kbd-toggle <<'KEOF'
#!/usr/bin/env sh
export DISPLAY=:0
if pgrep -x onboard >/dev/null 2>&1; then
	pkill -x onboard
	echo "键盘收起"
	exit 0
fi
setsid onboard -t Droid -s 1080x430 -d --notifications=0 --show-hide-keyboard=0 >/tmp/onboard.log 2>&1 &
sleep 3
pgrep -x onboard >/dev/null && echo "键盘已弹出" || { echo "onboard 失败"; tail -5 /tmp/onboard.log; }
KEOF
chmod +x /usr/local/bin/kbd-toggle
sh -n /usr/local/bin/kbd-toggle && echo "kbd ok"

echo "== 重启桌面 =="
pkill -x onboard 2>/dev/null || true
/usr/local/bin/desktop restart
sleep 10
echo "--- procs ---"
echo "tint2=$(pgrep -c tint2) ob=$(pgrep -c openbox) xterm=$(pgrep -c xterm) bridge=$(pgrep -c -x touchbridge) fcitx=$(pgrep -c fcitx5) dbus=$(pgrep -c dbus-daemon)"
tail -3 /tmp/desktop-session.log
tail -3 /tmp/fcitx5.log
