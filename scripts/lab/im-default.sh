#!/bin/sh
set -e
python3 - <<'PY'
p = "/usr/local/bin/desktop-session"
s = open(p).read()
s = s.replace("fcitx5-remote -o >/dev/null 2>&1\nfcitx5-remote -s pinyin >/dev/null 2>&1\n", "")
if "sleep 2\nfcitx5-remote" not in s:
    s = s.replace("--command=/usr/local/bin/desktop-welcome &\n",
                  "--command=/usr/local/bin/desktop-welcome &\n\nsleep 3\nfcitx5-remote -o >/dev/null 2>&1\nfcitx5-remote -s pinyin >/dev/null 2>&1\n")
    open(p,"w").write(s)
print("ok")
PY
sed -n "22,40p" /usr/local/bin/desktop-session
sh -n /usr/local/bin/desktop-session
/usr/local/bin/desktop restart
sleep 14
pid=$(pgrep -x xfce4-terminal | head -1)
eval "export $(tr '\0' '\n' < /proc/$pid/environ | grep -E '^DBUS_SESSION_BUS_ADDRESS=|^DISPLAY=' | tr '\n' ' ')"
echo "IM=$(fcitx5-remote -n 2>&1)"
ls -l /root/.local/share/fcitx5/ 2>/dev/null | head -4