# 把整个桌面切成中文

原生中文界面在这台机器上不是改个 `LANG` 就完事的，rootfs 本身被裁剪过。

## 问题 1：locale 根本没生成

```
$ locale -a | grep zh          # 空
```

装 `locales` + `language-pack-zh-hans` + `language-pack-gnome-zh-hans`，然后：

```
locale-gen zh_CN.UTF-8
```

`/etc/default/locale`：

```
LANG=zh_CN.UTF-8
LANGUAGE=zh_CN:zh
```

## 问题 2：`*.mo` 翻译文件被 dpkg 排除掉了

改完 locale，界面还是英文。查一下：

```
$ ls /usr/share/locale/zh_CN/LC_MESSAGES/
# 空目录
$ dpkg -L xfce4-panel | grep zh_CN
/usr/share/locale/zh_CN/LC_MESSAGES/xfce4-panel.mo   # 包里明明有
```

原因在 `/etc/dpkg/dpkg.cfg.d/excludes`：

```
# Drop all translations
path-exclude=/usr/share/locale/*/LC_MESSAGES/*.mo
```

这是做精简镜像时省空间用的。把这一行去掉（`man`/`doc` 的排除可以留着），再强制重装组件，文件才会被解包出来：

```sh
sed -i.conf '/path-exclude=\/usr\/share\/locale/d' /etc/dpkg/dpkg.cfg.d/excludes
apt-get install -y --reinstall --no-install-recommends \
  xfce4-panel thunar xfwm4 xfce4-settings xfce4-session xfce4-taskmanager \
  xfce4-appfinder xfce4-power-manager xfce4-notifyd xfce4-terminal \
  exo-utils thunar-volman tumbler libxfce4ui-2-0 libxfce4util7 \
  libgarcon-1-0 libgarcon-common libthunarx-3-0 libxfce4panel-2.0-4
```

重装后 `/usr/share/locale` 的 `.mo` 从 45 个恢复到 666 个，`zh_CN` 拿到：

```
garcon.mo  thunar-volman.mo  xfce4-appfinder.mo  xfce4-notifyd.mo
xfce4-panel.mo  xfce4-session.mo  xfce4-settings.mo
xfce4-taskmanager.mo  xfce4-terminal.mo  xfwm4.mo
```

## 问题 3：会话里要把语言变量显式传下去

`/usr/local/bin/desktop-session` 里原来是 `LANG=C.UTF-8 / LC_ALL=C.UTF-8`，子进程全被锁成英文。改成：

```sh
export LANG=zh_CN.UTF-8
export LANGUAGE=zh_CN:zh
export LC_MESSAGES=zh_CN.UTF-8
unset LC_ALL            # LC_ALL 会压掉其它全部 LC_*，必须去掉
```

## 效果

设置管理器、任务管理器、面板右键菜单、终端菜单都成了中文（实测截图见 `screens/settings-zh.png`）。

## 已知缺翻译的地方

`thunar`（文件管理器）和 `libxfce4ui` 在当前的 Ubuntu 24.04 arm64 源里打包时就没有 `zh_CN` 的 `.mo`（`dpkg -L thunar | grep locale` 为 0），所以它内部菜单仍是英文；GTK 自带对话框靠 `language-pack-gnome-zh-hans` 已经是中文。要彻底补上，得从上游 XFCE 仓库取 `po/zh_CN.po` 用 `msgfmt` 自己编一份放进 `/usr/share/locale/zh_CN/LC_MESSAGES/`。
