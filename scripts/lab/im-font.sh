#!/sh
#!/bin/sh
mkdir -p /root/.config/fcitx5/conf
cat > /root/.config/fcitx5/conf/classicui.conf <<'CEOF'
[ClassicUI]
Theme=default
Font="Noto Sans CJK SC 20"
MenuFont="Noto Sans CJK SC 18"
TrayFont="Noto Sans CJK SC 14"
Vertical Candidate List=True
WheelForPaging=True
FontDPI=132
CEOF
pkill -x fcitx5 || true
sleep 2
echo done