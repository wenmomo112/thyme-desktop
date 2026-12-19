#!/bin/sh
# Lomiri 状态栏/下拉面板指示器汉化（thyme / 小米10S，Lomiri 24.04）
#
# 现象：下拉面板里的标签和条目是英文（Notifications / Rotation / Keyboard / Bluetooth /
#       Network / Flight Mode / Wi-Fi settings… / Sound / Battery / Date & Time / System）。
# 原因：本机 rootfs 被精简过，/usr/share/locale/*/LC_MESSAGES/*.mo 几乎被删光；指示器服务
#       （lomiri-indicator-network、ayatana-indicator-*）的 zh_CN 翻译文件虽在 dpkg 文件清单里，
#       磁盘上已不存在，只能回退英文。语言环境本身没问题（LANG=zh_CN.UTF-8）。
# 做法：从 Ubuntu 源下载这些包的 .deb，只抽出 zh_CN/LC_MESSAGES/*.mo 装回 /usr/share/locale，
#       再重启各指示器的 systemd 用户服务（必要时重启 lomiri.service）。
# 用法（手机 root）：  sh scripts/lomiri-statusbar-zh-fix.sh
set -eu

UID_PHABLET=$(id -u phablet)
RUNTIME=/run/user/$UID_PHABLET
BUS=unix:path=$RUNTIME/bus
SQL="runuser -u phablet -- env XDG_RUNTIME_DIR=$RUNTIME DBUS_SESSION_BUS_ADDRESS=$BUS systemctl --user"

PKGS="lomiri-indicator-network ayatana-indicator-power ayatana-indicator-sound \
ayatana-indicator-datetime ayatana-indicator-bluetooth ayatana-indicator-keyboard \
ayatana-indicator-messages ayatana-indicator-session ayatana-indicator-display ayatana-indicator-common"

WORK=/root/l10n-debs
mkdir -p "$WORK" /usr/share/locale/zh_CN/LC_MESSAGES

installed=0
for p in $PKGS; do
  deb=$(ls "$WORK"/${p}_*.deb 2>/dev/null | head -1 || true)
  if [ -z "$deb" ]; then
    ( cd "$WORK" && timeout 90 apt-get download "$p" >/dev/null 2>&1 ) || { echo "download FAIL: $p"; continue; }
    deb=$(ls "$WORK"/${p}_*.deb 2>/dev/null | head -1 || true)
  fi
  [ -n "$deb" ] || continue
  rm -rf "$WORK/x"
  dpkg-deb -x "$deb" "$WORK/x"
  for mo in "$WORK"/x/usr/share/locale/zh_CN/LC_MESSAGES/*.mo; do
    [ -f "$mo" ] || continue
    install -m 644 "$mo" "/usr/share/locale/zh_CN/LC_MESSAGES/$(basename "$mo")"
    installed=$((installed + 1))
  done
done
rm -rf "$WORK/x"
echo "installed $installed .mo files"

# 重启指示器（不重启 secret-agent），让它们用新翻译重新载入菜单
$SQL restart ayatana-indicator-bluetooth.service ayatana-indicator-datetime.service \
  ayatana-indicator-display.service ayatana-indicator-keyboard.service \
  ayatana-indicator-messages.service ayatana-indicator-power.service \
  ayatana-indicator-session.service ayatana-indicator-sound.service \
  lomiri-indicator-network.service
sleep 4
$SQL is-active ayatana-indicator-sound.service lomiri-indicator-network.service

echo "done. 若下拉面板仍显示英文，执行： $SQL restart lomiri.service"