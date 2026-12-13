#!/bin/sh
# 部署桌面控制脚本 + 开机自启 + 验证
set -e
for f in desktop desktop-session desktop-welcome; do
  if [ -f "/tmp/$f" ]; then install -m 0755 "/tmp/$f" "/usr/local/bin/$f"; fi
done
ls -l /usr/local/bin/desktop /usr/local/bin/desktop-session /usr/local/bin/desktop-welcome

# 开机自启：在 boot hook 末尾拉起桌面（若未运行）
if [ -f /etc/thyme-boot.sh ]; then
  grep -q "desktop start" /etc/thyme-boot.sh || cat >> /etc/thyme-boot.sh <<'EOS'

# 5) 图形桌面（X11 + openbox）
if [ -x /usr/local/bin/desktop ]; then
  /usr/local/bin/desktop start >>/tmp/thyme-boot.log 2>&1
fi
EOS
  echo "--- boot hook tail:"; tail -6 /etc/thyme-boot.sh
fi

echo "--- desktop restart"
/usr/local/bin/desktop restart
sleep 3
/usr/local/bin/desktop status
echo "--- session log:"
tail -5 /tmp/desktop-session.log 2>&1
