# 硬件支持现状：相机 / 传感器 / 振动

这份文档回答一个很实际的问题：**这台跑主线内核的小米 10S，除了「能亮屏能上网」，手机上那些外设到底通了几样？**

结论用 `thyme-hw` 在真机上探测得出（脚本在 `scripts/thyme-hw`），不靠猜测。

```
$ thyme-hw
========= thyme 硬件支持自检 =========
内核 7.2.0-rc5-sm8250-modem  设备 thyme / SM8250 (小米 10S)

--- 振动 ---
  [不可用] 没有振动器节点
--- 传感器 ---
  [不可用] 只有 PMIC 的 ADC（3 个），没有加速度/光线/磁力计
--- 摄像头 ---
  [不可用] 没有摄像头（/dev/video0,1 是 Qualcomm Venus 编解码器）

--- 其他已有 ---
  [可用] 输入设备：pm8941_pwrkey pm8941_resin gpio-keys fts
  [可用] 背光 /sys/class/backlight/ae94000.dsi.0
  [可用] 电池 86%  温度 44C
  [可用] WiFi wen-5G
  [可用] 视频硬件编解码 qcom-iris
```

## 逐项说明

| 项 | 现状 | 证据 |
|---|---|---|
| 触摸 / 按键 | **已通** | `/dev/input/event3` = `fts`（绝对坐标 1080×2340），`gpio-keys` 管音量/电源键 |
| 显示 / 背光 | **已通** | `DSI-1 1080×2340@90Hz`，背光 `ae94000.dsi.0`（0..2047） |
| 电池 / 温度 | **已通** | `capacity 86`、`thermal_zone0 44C`，面板有电量图标 |
| WiFi | **已通** | `wpa_supplicant` + `wpa_cli`，`wen-5G` 5180MHz |
| 视频硬解 | **已通** | `qcom-iris-decoder/encoder`（`/dev/video0,1`） |
| **相机** | **未通** | 设备树里没有 CAMSS / CSI / 传感器节点，`/dev/video*` 全是 Venus 编解码器 |
| **传感器**（加速度/光线/磁力计） | **未通** | `iio:device*` 只有 PMIC 的三个 ADC；I²C 总线上扫不到 sensor |
| **振动马达** | **未通** | 内核编进了 `CONFIG_INPUT_PM8XXX_VIBRATOR`、`CONFIG_INPUT_PWM_VIBRA`，但设备树没有对应节点，驱动没绑定，因此没有 `/sys/class/timed_output/vibrator` |

## 为什么通不了（不是少装个软件的事）

这三样都在**内核设备树 + 驱动**这一层：

1. **相机**：需要 `camss`（CSI/ISP 控制器）、`csiphy`、对应 sensor（10S 上是 IMX586 一类）的设备树节点，还要用户态影像栈（libcamera 的 QC IPA 或旧版 HAL）。当前镜像是预编译的 `7.2.0-rc5-sm8250-modem`，设备树里根本没这些节点，装 `cheese`/`ffmpeg` 也只会看到 Venus 编解码器。
2. **传感器**：加速度计挂在 I²C/SPI 上，需要设备树把那条 sensor 总线打开并声明具体芯片（如 `st,lsm6dso`）。真机上 `i2cdetect` 扫了 i2c-1/3/11/13/15/20，只有触摸和 PMIC 的地址响应。
3. **振动**：SM8250 的振动马达一般挂在 PMIC 的 PWM/GPIO 上，需要 `vibrator` 节点（`compatible = "qcom,pm8xxx-vibrator"` 之类）。驱动在，节点不在，就没设备可开。

要真正补上，得改 DTS 并重新编译内核 + 打包 boot 镜像。这一步可以单独开一期做，属于 kernel 层工作，不是桌面层能绕过的。

## 现阶段能做什么

- **USB 摄像头**：UVC 是免驱的，插上就出现新的 `/dev/videoN`（`v4l2-ctl --list-devices` 可确认），现有 X11 桌面可直接预览。
- **传感器替代**：旋转由面板 `thyme-orient` 手动切（三档），不依赖陀螺仪；亮度走 `/sys/class/backlight` 手动档。
- **振动替代**：无。软件层面无法驱动没有节点的硬件。

想核对随时在终端跑 `thyme-hw` —— 它会现场探测再下结论，不会因为"手机一般有相机"就报可用。
