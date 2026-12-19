#!/bin/sh
# Lomiri（Ubuntu Touch）相机组件：在 thyme 手机上把 lomiri-camera-app 装起来
#
# 背景：Ubuntu 24.04 (noble) 源里没有 lomiri-camera-app，也没有 QZXing；
# 这里从源码编。用 nice + -j2 避免把 12GB 的手机打死（-j8 实测会把整机拖到失联）。
#
# 用法（在手机上，root）：
#   sh lomiri-camera-build.sh deps     # 装运行时 QML 模块 + gstreamer 后端
#   sh lomiri-camera-build.sh qzxing   # 编 QZXing（源码在 /root/qzxing-src）
#   sh lomiri-camera-build.sh app      # 编 lomiri-camera-app（源码在 /root/lcapp）
#   sh lomiri-camera-build.sh run      # 在 Lomiri 下试启动并抓日志

set -u
J=${J:-2}
LOG=/root/lomiri-camera-build.log
log() { echo "[$(date +%H:%M:%S)] $*" | tee -a "$LOG"; }

case "${1:-all}" in
deps)
  export DEBIAN_FRONTEND=noninteractive
  apt-get install -y --no-install-recommends \
    qml-module-qtsensors qml-module-qtpositioning qml-module-qt-labs-settings \
    qml-module-usermetrics qml-module-qtgraphicaleffects qml-module-qtquick-layouts \
    libqt5multimedia5-plugins gstreamer1.0-tools gstreamer1.0-plugins-bad 2>&1 | tail -4
  ;;
qzxing)
  cd /root/qzxing-src/src || exit 1
  rm -rf build && mkdir -p build && cd build
  # 必须是共享库：lomiri-camera-app 用 Q_DECL_IMPORT 链接 qzxing（-DQZXING_LIBRARY）
  cmake .. -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=ON -DQZXING_MULTIMEDIA=ON -DQZXING_USE_QML=ON \
    -DQZXING_USE_DECODER_QR_CODE=ON >/root/qz-cmake.log 2>&1 || { tail -20 /root/qz-cmake.log; exit 1; }
  nohup nice -n 10 make -j"$J" >/root/qz-make.log 2>&1
  log "QZXing make 已在后台，日志 /root/qz-make.log"
  ;;
qzxing-install)
  cd /root/qzxing-src/src/build || exit 1
  install -m644 libqzxing.so* /usr/local/lib/ && ldconfig
  install -d /usr/local/include/qzxing
  install -m644 ../QZXing.h ../QZXing_global.h ../QZXingImageProvider.h ../CameraImageWrapper.h \
    ../ImageHandler.h ../QZXingFilter.h /usr/local/include/qzxing/
  log "QZXing 已装到 /usr/local"
  ;;
app)
  cd /root/lcapp || exit 1
  cmake -S . -B build -DCLICK_MODE=OFF -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_PREFIX_PATH=/usr/local >/tmp/lca-cmake.log 2>&1 || { tail -30 /tmp/lca-cmake.log; exit 1; }
  nohup nice -n 10 make -C build -j"$J" >/tmp/lca-make.log 2>&1
  log "lomiri-camera-app make 已在后台，日志 /tmp/lca-make.log"
  ;;
app-install)
  cd /root/lcapp || exit 1
  make -C build install >/tmp/lca-install.log 2>&1 && log "已安装" || tail -20 /tmp/lca-install.log
  ;;
run)
  # Lomiri 走 Wayland（qtmir）；先按 cam-capture.sh 的格式把 media 管线配好再拉 app
  sh /usr/local/bin/cam-capture.sh /tmp/_cam_probe.raw >/dev/null 2>&1 || true
  W=$(ls /run/user/0/wayland-* 2>/dev/null | head -1)
  W=${W##*/}; W=${W:-wayland-0}
  XDG_RUNTIME_DIR=/run/user/0 WAYLAND_DISPLAY="$W" QT_QPA_PLATFORM=wayland \
    timeout 20 lomiri-camera-app >/tmp/lca-run.log 2>&1 &
  log "已在后台启动，日志 /tmp/lca-run.log（WAYLAND_DISPLAY=$W）"
  ;;
*)
  echo "usage: $0 {deps|qzxing|qzxing-install|app|app-install|run}"
  ;;
esac