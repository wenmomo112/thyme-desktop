#!/bin/sh
S() { echo; echo "===== $* ====="; }

S "FIRMWARE DIR"
ls -ld /lib/firmware 2>&1
ls /lib/firmware 2>/dev/null | head -20
ls /lib/firmware/qcom 2>/dev/null | head
ls /lib/firmware/ath11k 2>/dev/null | head

S "KERNEL CONFIG (firmware/rproc/audio)"
if [ -r /proc/config.gz ]; then
  zcat /proc/config.gz | grep -E "CONFIG_EXTRA_FIRMWARE|CONFIG_FIRMWARE_IN_KERNEL|CONFIG_DRM_MSM|CONFIG_SND_SOC_QCOM|CONFIG_REMOTEPROC|CONFIG_QCOM_Q6|CONFIG_QCOM_SSR|CONFIG_USB_TYPEC|CONFIG_POWER_SUPPLY|CONFIG_IIO|CONFIG_MEDIA" | head -60
else
  echo "no /proc/config.gz"
  grep -E "CONFIG_EXTRA_FIRMWARE|CONFIG_DRM_MSM|CONFIG_SND_SOC" /boot/config-* 2>/dev/null | head -20
fi

S "DMESG: firmware / rproc / adsp / bt / wifi"
dmesg 2>/dev/null | grep -iE "firmware|rproc|remoteproc|adsp|cdsp|slpi|zap|ath11k|hci_qca|q6|wcd|soundwire|codec" | head -70

S "REMOTEPROC DETAIL"
for r in /sys/class/remoteproc/remoteproc*; do
  echo "-- $r name=$(cat $r/name 2>/dev/null) state=$(cat $r/state 2>/dev/null)"
  ls $r 2>/dev/null | tr '\n' ' '; echo
done
ls -l /sys/bus/platform/drivers/ 2>/dev/null | grep -iE "pas|q6v5|remoteproc" | head

S "BATTERY / CHARGER"
ls -l /sys/class/power_supply/
for d in /sys/class/power_supply/*; do
  echo "-- $d"; cat $d/uevent 2>/dev/null | head -20
done
dmesg 2>/dev/null | grep -iE "bq25|smb1|charger|fuel|fg-gen|pm8150b|battery|typec|tcpm|ucsi" | head -40

S "VIDEO / MEDIA"
for v in /sys/class/video4linux/*; do
  echo "$(basename $v) name=$(cat $v/name 2>/dev/null)"
done
ls /dev/media* /sys/class/media 2>/dev/null

S "TOUCH DETAIL"
dmesg 2>/dev/null | grep -iE "fts|goodix|touch" | head -20
ls -l /dev/input/
cat /sys/class/input/event3/device/name 2>/dev/null

S "GPU / DRM STATE"
ls /sys/kernel/debug/dri/0 2>/dev/null
cat /sys/kernel/debug/dri/0/state 2>/dev/null | head -30

S "CLK / REGULATOR SUMMARY"
grep -c . /sys/kernel/debug/clk/clk_summary 2>/dev/null
head -5 /sys/kernel/debug/clk/clk_summary 2>/dev/null

S "WHO AM I (dtb)"
strings /proc/device-tree/model 2>/dev/null
cat /proc/device-tree/compatible 2>/dev/null | tr '\0' ' '; echo
echo "=== author initramfs menu? ==="
ls /proc/device-tree/chosen 2>/dev/null | head
echo "PROBE2_END"
