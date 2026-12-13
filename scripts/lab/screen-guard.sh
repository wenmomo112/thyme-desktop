#!/bin/sh
set -e
echo "== 装 xprintidle =="
export DEBIAN_FRONTEND=noninteractive
apt-get install -y --no-install-recommends xprintidle >/tmp/apt-idle.log 2>&1 || { tail -8 /tmp/apt-idle.log; }
command -v xprintidle || { apt-cache policy xprintidle | sed -n 3p; exit 1; }

echo "== 息屏守护 =="
cat > /etc/thyme-screen.conf <<'CEOF'
# 息屏保护：只关背光 + DPMS，不动内存、不停 CPU
# 空闲多少秒后息屏
TIMEOUT=180
# 息屏时把背光写到这个值（0 = 全灭）
BLANK_BRIGHTNESS=0
CEOF

cat > /usr/local/bin/screen-guard <<'GEOF'
#!/bin/sh
# 只做两件事：背光归零 + DPMS off；内存、进程、容器全部保持运行
BL=$(ls -d /sys/class/backlight/* 2>/dev/null | head -1)
LOG=/tmp/screen-guard.log
[ -f /etc/thyme-screen.conf ] && . /etc/thyme-screen.conf
TIMEOUT=${TIMEOUT:-180}
BLANK_BRIGHTNESS=${BLANK_BRIGHTNESS:-0}
MAXBR=2047
[ -n "$BL" ] && [ -r "$BL/max_brightness" ] && MAXBR=$(cat "$BL/max_brightness")
SAVED=$MAXBR
[ -n "$BL" ] && [ -r "$BL/brightness" ] && SAVED=$(cat "$BL/brightness")
[ "$SAVED" -gt 0 ] 2>/dev/null || SAVED=$MAXBR

log() { echo "$(date '+%F %T') $*" >> "$LOG"; }
off=0
log "启动：timeout=${TIMEOUT}s backlight=$BL saved=$SAVED/$MAXBR"

while : ; do
	idle=$(DISPLAY=:0 xprintidle 2>/dev/null)
	[ -z "$idle" ] && { sleep 2; continue; }
	thr=$((TIMEOUT * 1000))
	if [ "$off" -eq 0 ] && [ "$idle" -ge "$thr" ]; then
		[ -n "$BL" ] && echo "$BLANK_BRIGHTNESS" > "$BL/brightness" 2>/dev/null
		DISPLAY=:0 xset dpms force off >/dev/null 2>&1
		off=1
		log "息屏（空闲 ${idle}ms），背光→${BLANK_BRIGHTNESS}，DPMS off"
	elif [ "$off" -eq 1 ] && [ "$idle" -lt "$thr" ]; then
		DISPLAY=:0 xset dpms force on >/dev/null 2>&1
		[ -n "$BL" ] && echo "$SAVED" > "$BL/brightness" 2>/dev/null
		off=0
		log "唤醒，背光→${SAVED}"
	fi
	sleep 1
done
GEOF
chmod +x /usr/local/bin/screen-guard
sh -n /usr/local/bin/screen-guard && echo "screen-guard ok"

echo "== 挂到桌面会话 =="
grep -q "screen-guard" /usr/local/bin/desktop-session || cat >> /usr/local/bin/desktop-session <<'HEOF'
HEOF
python3 - <<'PY'
p = "/usr/local/bin/desktop-session"
s = open(p).read()
if "screen-guard" not in s:
    s = s.replace("tint2 &\nsleep 1\n", "tint2 &\nsleep 1\n\n# 息屏保护（背光 + DPMS，不碰内存/CPU）\npgrep -f screen-guard >/dev/null 2>&1 || setsid /usr/local/bin/screen-guard >/dev/null 2>&1 &\n")
    open(p, "w").write(s)
print("session patched:", "screen-guard" in open(p).read())
PY
sh -n /usr/local/bin/desktop-session && echo "session ok"

echo "== 守护里也加一条 =="
python3 - <<'PY'
p = "/usr/local/bin/thyme-svc"
s = open(p).read()
if "ensure_screen" not in s:
    s = s.replace("ensure_desktop() {", '''ensure_screen() {
	pgrep -f screen-guard >/dev/null 2>&1 && return 0
	[ -x /usr/local/bin/screen-guard ] && setsid /usr/local/bin/screen-guard >/dev/null 2>&1 &
}
ensure_desktop() {''', 1)
    s = s.replace("ensure_desktop; }", "ensure_desktop; ensure_screen; }", 1)
    open(p, "w").write(s)
print("svc patched:", "ensure_screen" in open(p).read())
PY
sh -n /usr/local/bin/thyme-svc && echo "svc ok"
