#!/bin/sh
set -e
[ -f /usr/local/bin/touchbridge.off ] && mv -f /usr/local/bin/touchbridge.off /usr/local/bin/touchbridge
chmod +x /usr/local/bin/touchbridge
ls -l /usr/local/bin/touchbridge

# 守护里加一条：桥掉了自动拉起（桥没了触控就哑）
python3 - <<'PY'
p = "/usr/local/bin/thyme-svc"
s = open(p).read()
if "ensure_bridge" not in s:
    s = s.replace('ensure_sshd() {', '''ensure_bridge() {
	pgrep -x touchbridge >/dev/null 2>&1 && return 0
	log "touchbridge 不在，拉起"
	[ -x /usr/local/bin/touchbridge ] || return 0
	setsid /usr/local/bin/touchbridge /dev/input/event3 >/tmp/touchbridge.log 2>&1 </dev/null &
	sleep 1
}
ensure_sshd() {''', 1)
    s = s.replace('once() { ensure_wifi;', 'once() { ensure_wifi; ensure_bridge;', 1)
    open(p, "w").write(s)
    print("patched")
else:
    print("already patched")
PY
sh -n /usr/local/bin/thyme-svc && echo "svc ok"

pkill -x touchbridge 2>/dev/null || true
sleep 1
setsid /usr/local/bin/touchbridge /dev/input/event3 >/tmp/touchbridge.log 2>&1 </dev/null &
sleep 2
head -3 /tmp/touchbridge.log
/usr/local/bin/desktop restart
sleep 9
echo "--- xinput ---"
DISPLAY=:0 xinput list --short
echo "--- procs ---"
echo "tint2=$(pgrep -c tint2) openbox=$(pgrep -c openbox) xterm=$(pgrep -c xterm) bridge=$(pgrep -c -x touchbridge)"
DISPLAY=:0 import -window root /tmp/desk5.png && identify /tmp/desk5.png
