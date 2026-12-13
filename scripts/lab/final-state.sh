#!/sh
#!/bin/sh
set -e
# 桥不再需要（libinput 直接认 fts 触摸屏），把守护里的 ensure_bridge 去掉
python3 - <<'PY'
p = "/usr/local/bin/thyme-svc"
s = open(p).read()
if "ensure_bridge" in s:
    import re
    s = re.sub(r"ensure_bridge\(\) \{.*?\n\}\n", "", s, flags=re.S)
    s = s.replace("once() { ensure_wifi; ensure_bridge;", "once() { ensure_wifi;")
    open(p, "w").write(s)
    print("bridge removed from svc:", "ensure_bridge" not in s)
else:
    print("already clean")
PY
sh -n /usr/local/bin/thyme-svc && echo "svc ok"
pkill -x touchbridge 2>/dev/null || true
rm -f /dev/input/thyme-touch

# 重启桌面，出一个干净状态
/usr/local/bin/desktop restart
sleep 12
echo "--- procs ---"
echo "tint2=$(pgrep -c tint2) ob=$(pgrep -c openbox) term=$(pgrep -c xfce4-terminal) fcitx=$(pgrep -c fcitx5) udevd=$(pgrep -c systemd-udevd)"
echo "--- input ---"
DISPLAY=:0 xinput list --short | grep -v "Virtual core"
echo "--- 截屏 ---"
DISPLAY=:0 import -window root /tmp/final1.png
# 弹出键盘再截一张
/usr/local/bin/kbd-toggle
sleep 4
DISPLAY=:0 import -window root /tmp/final2.png
identify /tmp/final1.png /tmp/final2.png
