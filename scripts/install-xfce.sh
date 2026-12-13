#!/bin/sh
# 装出这套桌面所需的 arm64 官方包（Ubuntu 24.04/26.04 源）
export DEBIAN_FRONTEND=noninteractive

# 0) 语言：locale + 语言包（镜像里 .mo 可能被裁掉，见 docs/zh-cn.md）
apt-get install -y --no-install-recommends locales language-pack-zh-hans language-pack-gnome-zh-hans
locale-gen zh_CN.UTF-8
printf 'LANG=zh_CN.UTF-8\nLANGUAGE=zh_CN:zh\n' > /etc/default/locale
# 去掉 dpkg 丢弃翻译的规则，否则 zh_CN 的 .mo 会被跳过
sed -i.bak '/path-exclude=\/usr\/share\/locale/d' /etc/dpkg/dpkg.cfg.d/excludes 2>/dev/null

# 1) 桌面栈
apt-get install -y --no-install-recommends \
  xfce4-session xfwm4 xfce4-panel xfce4-settings xfce4-power-manager \
  xfce4-notifyd xfce4-appfinder xfce4-terminal thunar thunar-volman tumbler \
  exo-utils libxfce4ui-utils gtk2-engines-pixbuf

# 2) 进程与资源查看
apt-get install -y --no-install-recommends \
  xfce4-taskmanager xfce4-systemload-plugin

# 3) 强制重装一次，把被裁掉的 .mo 补回（见 docs/zh-cn.md）
apt-get install -y --reinstall --no-install-recommends \
  xfce4-panel thunar xfwm4 xfce4-settings xfce4-session xfce4-taskmanager \
  xfce4-appfinder xfce4-power-manager xfce4-notifyd xfce4-terminal \
  exo-utils thunar-volman tumbler libxfce4ui-2-0 libxfce4util7 \
  libgarcon-1-0 libgarcon-common libthunarx-3-0 libxfce4panel-2.0-4

echo "已完成：XFCE 桌面 + 任务管理器 + 中文语言环境"
