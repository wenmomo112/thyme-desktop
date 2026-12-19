#!/bin/sh
# Lomiri（Ubuntu Touch）汉化 + Morph 浏览器适配屏幕
# 在 thyme 手机上以 root 运行（假设本文件所在仓库的 l10n/zh_CN/*.po 已随仓库拷到 /root/lcapp-zh/ 或同目录）
#
# 1) locale 切到 zh_CN.UTF-8（LightDM 读 /etc/locale.conf，/etc/default/locale 是它的软链）
# 2) 编译安装 4 个 gettext 文本域的中文 .mo（noble 软件包不带 zh_CN，Ubuntu 语言包也只有 main 里的包）：
#      lomiri（外壳）、lomiri-ui-toolkit（组件）、lomiri-system-settings（系统设置）、morph-browser（浏览器）
#    po 来源：gitlab.com/ubports/development/core/{lomiri,lomiri-ui-toolkit,lomiri-system-settings}/po/zh_CN.po
#              raw.githubusercontent.com/ubports/morph-browser/xenial/po/zh_CN.po
# 3) Morph 浏览器：打开 autoFitToWidthEnabled（页面自动缩放以适应宽度），保持非桌面模式
# 4) 把 zh_CN 写进 phablet 的 systemd 用户会话环境并重启 lomiri.service 生效
#
# 注意：
#  - make -j8 / 大量 apt 安装等重负载命令不要用；本脚本都很轻
#  - 直接 ssh 拉起 morph-browser 时要带 DISPLAY=:0，否则 libQt5SystemInfo 的
#    QScreenSaver 会在 XGetScreenSaver 空指针处段错误（Lomiri 从应用抽屉启动时会自带 DISPLAY）
set -u
PO_DIR=${PO_DIR:-$(dirname "$0")/../l10n/zh_CN}
UID_PHABLET=$(id -u phablet)
RUNTIME=/run/user/$UID_PHABLET
BUS=unix:path=$RUNTIME/bus
CONF=/home/phablet/.config/morph-browser/morph-browser.conf

# 1) locale
printf 'LANG=zh_CN.UTF-8\nLANGUAGE=zh_CN:en\n' > /etc/locale.conf
mkdir -p /home/phablet/.config/environment.d /root/.config/environment.d
printf 'LANG=zh_CN.UTF-8\nLANGUAGE=zh_CN:en\n' > /home/phablet/.config/environment.d/10-locale.conf
printf 'LANG=zh_CN.UTF-8\nLANGUAGE=zh_CN:en\n' > /root/.config/environment.d/10-locale.conf
chown -R phablet:phablet /home/phablet/.config/environment.d

# 2) .mo
install -d /usr/share/locale/zh_CN/LC_MESSAGES
for d in lomiri lomiri-ui-toolkit lomiri-system-settings morph-browser; do
  if [ -f "$PO_DIR/$d.po" ]; then
    msgfmt -o "/usr/share/locale/zh_CN/LC_MESSAGES/$d.mo" "$PO_DIR/$d.po" && echo "mo ok: $d"
  else
    echo "missing po: $PO_DIR/$d.po"
  fi
done

# 2b) 应用抽屉里缺中文名的桌面入口补 Name[zh_CN]
python3 - <<'EOF'
import re
m = {
 "/usr/share/applications/morph-browser.desktop": "浏览器",
 "/usr/share/applications/lomiri-docviewer-app.desktop": "文档查看器",
 "/usr/share/applications/lomiri-system-settings.desktop": "系统设置",
}
for p, zh in m.items():
    s = open(p, encoding="utf-8").read()
    if "Name[zh_CN]" in s:
        continue
    s = re.sub(r"(?m)^(Name=.*)$", r"\1\nName[zh_CN]=" + zh, s, count=1)
    open(p, "w", encoding="utf-8").write(s)
EOF

# 3) morph 浏览器配置
if [ -f "$CONF" ]; then
  sed -i 's/^autoFitToWidthEnabled=.*/autoFitToWidthEnabled=true/' "$CONF"
  chown phablet:phablet "$CONF"
fi

# 4) 会话环境 + 重启外壳
if command -v runuser >/dev/null; then
  runuser -u phablet -- env XDG_RUNTIME_DIR="$RUNTIME" DBUS_SESSION_BUS_ADDRESS="$BUS" \
    systemctl --user set-environment LANG=zh_CN.UTF-8 LANGUAGE=zh_CN:en
  runuser -u phablet -- env XDG_RUNTIME_DIR="$RUNTIME" DBUS_SESSION_BUS_ADDRESS="$BUS" \
    systemctl --user restart lomiri.service
fi
echo "done: 重新看手机屏幕应为中文；Morph 页面会按宽度自适应"