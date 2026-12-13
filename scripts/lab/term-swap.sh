#!/bin/sh
set -e
export DEBIAN_FRONTEND=noninteractive
apt-get install -y --no-install-recommends xfce4-terminal >/tmp/apt-term.log 2>&1 || { tail -15 /tmp/apt-term.log; exit 1; }
command -v xfce4-terminal

# 保留 xterm 作为备用，主终端换成 GTK3 的 xfce4-terminal（能吃 fcitx）
python3 - <<'PY'
p = "/usr/local/bin/desktop-session"
s = open(p).read()
old_start = s.find("xterm -fa")
if old_start >= 0:
    end = s.find("&\n", old_start) + 1
    new = ('xfce4-terminal --disable-server --geometry=104x27+20+40 \\\n'
           '      --font="DejaVu Sans Mono 11" --color-text=#d6e2ea --color-background=#0e1218 \\\n'
           '      --hide-menubar --command=/usr/local/bin/desktop-welcome &\n')
    s = s[:old_start] + new + s[end:]
    open(p, "w").write(s)
    print("terminal swapped")
else:
    print("already swapped")
PY
sed -n '20,30p' /usr/local/bin/desktop-session
sh -n /usr/local/bin/desktop-session && echo "session ok"

/usr/local/bin/desktop restart
sleep 12
echo "--- procs ---"
echo "tint2=$(pgrep -c tint2) ob=$(pgrep -c openbox) term=$(pgrep -c xfce4-terminal) fcitx=$(pgrep -c fcitx5)"
DISPLAY=:0 xdotool search --name "" getwindowname %@ 2>/dev/null | grep -i -E "thyme|desktop" | head -3
