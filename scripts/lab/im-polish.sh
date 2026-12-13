#!/bin/sh
set -e
mkdir -p /root/.config/fcitx5/conf
cat > /root/.config/fcitx5/conf/classicui.conf <<'CEOF'
[ClassicUI]
Font=Noto Sans CJK SC 18
MenuFont=Noto Sans CJK SC 16
TrayFont=Noto Sans CJK SC 13
Vertical Candidate List=False
UseCustomFont=True
PerScreenDPI=False
Theme=default
CEOF
cat > /root/.config/fcitx5/conf/pinyin.conf <<'PEOF'
[Pinyin]
DefaultPageSize=7
SpellHint=False
UseVKeyboard=False
PreeditInApplication=True
PEOF

# 会话里 fcitx 起来后强制切到拼音
python3 - <<'PY'
p = "/usr/local/bin/desktop-session"
s = open(p).read()
if "fcitx5-remote -s pinyin" not in s:
    s = s.replace("fcitx5 -d --replace >/tmp/fcitx5.log 2>&1\nsleep 2",
                  "fcitx5 -d --replace >/tmp/fcitx5.log 2>&1\nsleep 3\nfcitx5-remote -o >/dev/null 2>&1\nfcitx5-remote -s pinyin >/dev/null 2>&1")
    open(p, "w").write(s)
    print("pinyin default patched")
else:
    print("already")
PY
grep -n "fcitx5-remote" /usr/local/bin/desktop-session
sh -n /usr/local/bin/desktop-session && echo "session ok"

pkill -x fcitx5 2>/dev/null || true
/usr/local/bin/desktop restart
sleep 12
pid=$(pgrep -x xfce4-terminal | head -1)
eval "export $(tr '\0' '\n' < /proc/$pid/environ | grep -E '^DBUS_SESSION_BUS_ADDRESS=|^DISPLAY=' | tr '\n' ' ')"
echo "IM=$(fcitx5-remote -n 2>&1)"
