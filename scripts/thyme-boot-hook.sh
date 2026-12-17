#!/bin/sh
# thyme 引导钩子（部署位置：/etc/thyme-boot.sh，由 /sbin/init 调用）
#
# 背景：内核以「无 initramfs、直接 root=/dev/sda35」的方式启动，内置驱动会在
# 根分区挂载之前 probe（ath11k 在 2.0s，挂载在 2.3s）。凡是固件放在 rootfs 上的
# 驱动都会 -ENOENT：
#   - ath11k_pci -> amss.bin 读不到 -> 没有 wlan0
#   - qcom_q6v5_pas(adsp) -> adsp.mbn 读不到 -> remoteproc 停在 offline
# 本钩子在根分区可用后补做这些事，然后交给 thyme CLI 完成联网/桌面/服务。
#
# 1) 固件自愈：/lib/firmware 缺 ath11k 固件时从 modem 分区补齐
# 2) ADSP：offline 就 start（deferred probe 会让声卡随后自己起来）
# 3) Wi-Fi：主线 ath11k 无匹配 BDF 时 MAC 全零，链路无法 up，补本地管理 MAC
# 4) 接口名统一成 wlan0（thyme CLI 与 /etc/thyme-net.conf 都以 wlan0 为准）

FW=/lib/firmware/ath11k/QCA6390/hw2.0
if [ ! -s "$FW/amss.bin" ]; then
  mkdir -p /mnt/modem "$FW"
  mountpoint -q /mnt/modem || mount -o ro /dev/sde5 /mnt/modem 2>/dev/null
  S=/mnt/modem/image/qca6390
  [ -s "$S/amss20.bin" ] && cp "$S/amss20.bin" "$FW/amss.bin"
  [ -s "$S/m3.bin" ]     && cp "$S/m3.bin"     "$FW/m3.bin"
  [ -s "$S/bdwlan.elf" ] && cp "$S/bdwlan.elf" "$FW/board.bin"
  [ -s "$S/regdb.bin" ]  && cp "$S/regdb.bin"  "$FW/regdb.bin"
fi

i=0
while [ $i -lt 20 ]; do
  for r in /sys/class/remoteproc/remoteproc*; do
    [ -e "$r/name" ] || continue
    if [ "$(cat "$r/name")" = "adsp" ]; then
      [ "$(cat "$r/state")" = "offline" ] && echo start > "$r/state"
    fi
  done
  [ -d /sys/class/net/wlan0 ] && break
  i=$((i+1)); sleep 1
done

i=0
while [ $i -lt 40 ]; do
  for d in /sys/class/net/wlp* /sys/class/net/wlx*; do
    [ -d "$d" ] || continue
    [ -d /sys/class/net/wlan0 ] && break
    n=$(basename "$d")
    ip link set "$n" down 2>/dev/null
    ip link set "$n" name wlan0 2>/dev/null
  done
  [ -d /sys/class/net/wlan0 ] && break
  i=$((i+1)); sleep 1
done

case "$(cat /sys/class/net/wlan0/address 2>/dev/null)" in
  00:00:00:00:00:00|"") ip link set wlan0 address 02:11:22:33:44:55 2>/dev/null ;;
esac

exec /usr/local/bin/thyme boot
