#!/bin/sh
# 全面屏边缘手势灵敏度调优（Lomiri 24.04，thyme / 小米10S）
#
# Lomiri 的触摸边缘手势热区宽度来自 gsettings com.lomiri.Shell edge-drag-width（单位 gu，
# GRID_UNIT_PX=21 → 1 gu = 21 物理像素）。Shell.qml: edgeSize = units.gu(settings.edgeDragWidth)，
# 传给 Launcher / Stage 的 dragAreaWidth。默认 2 gu = 42 px，手指稍离边缘一点就滑不出来
# （实测：从物理 x=60 往右滑打不开应用抽屉；改成 5 gu=105 px 后 x=100 也能打开）。
#
# 用法（手机 root）：  sh scripts/lomiri-gesture-tune.sh [gu值，默认 5]
# 立即生效（GSettings 绑定实时刷新），并写入 phablet 用户 dconf 持久化。
set -eu

GU=${1:-5}
UID_PHABLET=$(id -u phablet)
RUNTIME=/run/user/$UID_PHABLET
BUS=unix:path=$RUNTIME/bus
GS="runuser -u phablet -- env XDG_RUNTIME_DIR=$RUNTIME DBUS_SESSION_BUS_ADDRESS=$BUS gsettings"

$GS set com.lomiri.Shell edge-drag-width "$GU"
echo "edge-drag-width = $($GS get com.lomiri.Shell edge-drag-width)"
echo "（回退默认值： $GS reset com.lomiri.Shell edge-drag-width ）"