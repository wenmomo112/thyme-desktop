# 备份与恢复：导出包目前缺什么、怎么补齐

> 2026-12-16。导出包 `E:\thyme-导出-2026-12-16` 里的 `04-系统备份/cust-root-20261214.tgz` 只有 37MB、3804 项，
> `usr/local/bin` 里只有 `wifi`，没有桌面脚本、没有 `/root` 配置——**它不是完整 rootfs 快照**。
> 分区镜像（boot/vendor_boot/modem/persist/…）都在，但 `userdata`（/dev/sda35，222G 根）没有整盘镜像。

## 1. 现在就能补的（在手机上跑，几十秒）

把“重做根后要恢复的东西”打成一个可搬走的包（不含 /proc /sys /dev /run 与缓存；不打包 `/usr` 全部，只打关键目录）：

```sh
# 手机终端（root）
STAMP=$(date +%Y%m%d)
mkdir -p /root/bk
tar --numeric-owner -czf /root/bk/thyme-config-$STAMP.tgz \
  --exclude='*.pyc' --exclude='__pycache__' --exclude='*.log' \
  /etc/thyme-boot.sh /etc/X11 /etc/wpa_supplicant /etc/ssh /etc/alsa \
  /etc/thyme-* /etc/dnsmasq* /etc/chrony /etc/dpkg/dpkg.cfg.d/excludes \
  /usr/local/bin /usr/local/share/thyme /usr/share/thyme \
  /root/.config /root/.local /root/.thyme-* /root/vib /root/bk
dpkg --get-selections > /root/bk/dpkg-selections-$STAMP.txt
apt-mark showmanual > /root/bk/apt-manual-$STAMP.txt
dpkg -l > /root/bk/dpkg-list-$STAMP.txt
ls -l /usr/local/bin > /root/bk/usr-local-bin-$STAMP.txt
tar -tzf /root/bk/thyme-config-$STAMP.tgz > /root/bk/thyme-config-$STAMP.list

# 传到电脑（Windows 上密钥在 build/thyme_key）
scp -i build/thyme_key root@192.168.1.91:/root/bk/thyme-config-$STAMP.* .
```

> 注意：`thyme-config-*.tgz` 会带上 `/root/.ssh/authorized_keys`、`wpa.conf` 等，按凭据级别保管；
> 桌面脚本在 `/usr/local/bin/thyme-*`，`/root/.config/xfce4` 是面板/窗口配置，这些正是旧快照缺的。
>
> 2026-12-16 真机复核：`/root/vib` 在重做根后丢失，已用仓库 `scripts/vib.c` 在手机上重编恢复；
> 本轮部署前的设备备份在手机 `/root/bk/pre-20261216/`（`usr-local-bin.tgz`、`xfce4-config.tgz`、`X11/`、`thyme-boot.sh`）。

## 2. 完整 rootfs 镜像（可选，按需）

222G 根整盘 dd 到电脑不现实；真要做可复现恢复，推荐用 `tar` 备份到外接盘/网络存储（在手机或 recovery shell 里）：

```sh
# 例：只备份系统目录并排除大cache/容器数据；体积约 10~30G（取决于装的软件）
tar --numeric-owner -cpzf /mnt/usb/thyme-rootfs-$(date +%Y%m%d).tgz \
  --exclude=/proc --exclude=/sys --exclude=/dev --exclude=/run --exclude=/tmp \
  --exclude=/var/cache --exclude=/var/log --exclude=/root/bk \
  / 2>/root/bk/rootfs-tar.err
```
（需要外接盘/挂载点；没有外接盘就按第 1 节做配置级备份 + 保留分区表/分区镜像，并用 `docs/` 里的步骤重建桌面。）

## 3. 内核源码树与 DT 改动（相机/音频/传感器/modem 下一步的前提）

这些不在导出包也不在本仓库，位于构建机的 WSL 树（工作日志 12-13 记录：`/root/linux-thyme`，基于 7.2.0-rc5 运行内核配置，
DT 修改在 `arch/arm64/boot/dts/qcom/sm8250-xiaomi-thyme-camera.dtsi`；打包脚本 `thyme-camera/tools/pack-bootimg.py`;
还有 `_dt.sh`、`_pack_cam2.py`、`_patch_aw*.py`、`fdt-patch-wifi.py`）。
建议至少打包这几样进导出包：`dts/`、`_*.py/_*.sh`、`defconfig`、`pack-bootimg.py`。
恢复步骤与镜像校验见 `README.md`（boot-wifi.img MD5 `F85B046C5309C1D36CDA1A4E9CB9754E`，boot-cam2.img MD5 `FB102E2600E0B73E985827428C6801F6`）。
