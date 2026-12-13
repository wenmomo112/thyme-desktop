#!/bin/sh
set -e
echo "--- locale before"; locale 2>&1 | head -3; echo "LANG=$LANG"
# 1) 全局 UTF-8
printf 'LANG=C.UTF-8\nLC_ALL=C.UTF-8\n' > /etc/default/locale
grep -q 'LANG=' /etc/environment 2>/dev/null || printf 'LANG=C.UTF-8\n' >> /etc/environment

# 2) 会话里显式导出
sed -i 's#^export XDG_RUNTIME_DIR.*#export LANG=C.UTF-8\nexport LC_ALL=C.UTF-8\nexport XDG_RUNTIME_DIR=/tmp/runtime-root#' /usr/local/bin/desktop-session
head -6 /usr/local/bin/desktop-session

# 3) 装 imagemagick
DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends imagemagick > /tmp/im.log 2>&1
echo "--- import:"; ls -l /usr/bin/import 2>&1
tail -2 /tmp/im.log
