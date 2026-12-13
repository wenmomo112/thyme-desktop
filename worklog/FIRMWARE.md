# thyme 主线移植：固件（firmware blob）清点与就位报告

数据来源：`xiaomi.eu_THYME_OS1.0.4.0.TGACNXM_13.zip`（thyme / M2102J2SC / SM8250-AC）
产出时间：2026-12-12

## 一、结论先说

**主线跑起来所需的 vendor 固件，现在齐了。** 四个远程处理器（ADSP/CDSP/SLPI/Modem 除外的三个）、GPU 的 zap 着色器与 GMU、Wi-Fi（QCA6390）的 amss/m3、蓝牙 TLV 固件、视频解码（venus），全部从 ROM 里取出来了，并按主线内核期望的路径摆好了。

仍然缺的**不是固件，是驱动**：充电（SMB1390/SMB1355）与电量计（FG-gen4）在主线没有驱动，这一项固件齐了也没用。

## 二、三个必须纠正的事实

| 我之前的说法 | 实际情况 | 证据 |
|---|---|---|
| Wi-Fi/BT 是 WCN6855 | **QCA6390** | 设备树 `bt_qca6390 { compatible = "qca,qca6390"; }`；`modem.img` 里是 `image/qca6390/`；蓝牙固件是 `htbtfw20.tlv`/`htnv20.bin` |
| Modem 是集成 X55 | **外挂 SDX55 模块** | `modem.img` 内含 `image/sdx55m/{sbl1,xbl_cfg,tz,hyp,aop,apps,qdsp6sw}.mbn`，是一套独立的小系统 |
| `super.img.0~13` 是同一镜像的顺序分片 | **14 个各自独立的 sparse 镜像**，每个都描述完整的 9.13GB 输出，只有自己那一段是真实数据，其余是 DONT_CARE | 每个分片都有独立的 28 字节 sparse 头；按顺序覆盖写入同一输出文件才能得到完整 super |

第三点很关键：把它们简单 `cat` 到一起再解稀疏，只能得到前 0.56GB 有数据、system/vendor 全是零的废镜像——我第一次就是这么做的，导致 vendor 分区读出全零。正确做法是每个分片单独解稀疏、**覆盖写到同一个输出文件**。

## 三、super 分区布局（解析自 LP metadata，v10.2）

block device：`super`，9.13GB，单一物理设备。12 个逻辑分区，其中 slot b 全空（当前 slot = a）。

| 分区 | 大小 | 物理偏移 | 文件系统 |
|---|---|---|---|
| odm_a | 18 MB | 0.001 GB | ext4 |
| product_a | 4.34 GB | 0.020 GB | ext4 |
| system_a | 1.09 GB | 4.357 GB | ext4 |
| system_ext_a | 0.71 GB | 5.452 GB | ext4 |
| vendor_a | 1.80 GB | 6.158 GB | ext4 |
| mi_ext_a | 17 MB | 7.956 GB | ext4 |

解析工具：`tools/unsparse_super.py`（14 分片覆盖式解稀疏）、`tools/lp_meta.py`（LP 元数据）、`tools/ext4.py`（纯 Python ext4 读取，支持基址偏移）。

## 四、已就位的固件清单

全部在 `firmware/` 下，对应设备上 `/lib/firmware/` 的摆放方式。

### 1. 远程处理器（`firmware/qcom/sm8250/`）

| 文件 | 大小 | 消费方 |
|---|---|---|
| `adsp.mdt` + `adsp.b00`–`b18` | 约 21 MB | `qcom,sm8250-adsp-pas`（音频/传感器 DSP） |
| `cdsp.mdt` + `cdsp.b00`–`b11` | 约 5.9 MB | `qcom,sm8250-cdsp-pas`（计算 DSP） |
| `slpi.mdt` + `slpi.b00`–`b20` | 约 7.6 MB | `qcom,sm8250-slpi-pas`（低功耗岛，传感器） |
| `venus.mdt` + `venus.b00`–`b19` | 约 1.0 MB | venus 视频编解码 |

注意 cdsp 缺 b07/b10、venus 缺 b11–b18，这是原厂就这样（mdt 的 hash 表只引用存在的段），不是提取漏了。

### 2. GPU（`firmware/qcom/sm8250/`，取自 vendor 分区 `/firmware`）

| 文件 | 大小 | 用途 |
|---|---|---|
| `a650_zap.mdt` + `b00`–`b02` + `a650_zap.elf` | 22 KB | Adreno 650 的 zap 着色器，**没有它 GPU 起不来** |
| `a650_gmu.bin` | 41 KB | GMU 固件（GPU 管理单元） |
| `a650_sqe.fw` | 31 KB | SQE 微码 |

### 3. Wi-Fi / 蓝牙（`firmware/ath11k/QCA6390/`）

| 文件 | 大小 | 用途 |
|---|---|---|
| `hw2.0/amss.bin`（原 `amss20.bin`） | 4.35 MB | ath11k 主固件 |
| `hw2.0/m3.bin` | 266 KB | ath11k M3 固件 |
| `board/bdwlan.e01`–`e25`、`bdwlan.elf` | 各 57 KB | 板级数据（BDF），26 个变体 |

蓝牙侧在 `images/bluetooth.img`（FAT16）里：`htbtfw10.tlv`、`htbtfw20.tlv`、`htnv10.bin`、`htnv20.bin`。主线 `hci_qca` 的 `qcom,qca6390-bt` 正是找 `htbtfw20.tlv`/`htnv20.bin` 这一对，名称完全对得上。

`board-2.bin` 主线要用，但原厂给的是按板子分号的 `bdwlan.eXX`。需要用 ath11k 的 `ath11k-bdencoder` 从对应 `bdwlan` 生成；先试 `linux-firmware` 里通用的 QCA6390 `board-2.bin` 更快。

### 4. 其他

`ipa_fws.*`、`ipa_uc.*`（IPA 网络加速，外挂 modem 场景基本用不到）、`CAMERA_ICP.elf`（相机 ICP，主线 CAMSS 不用它）。

## 五、`dsp.img` 是什么

64MB，**ext4**，里面是 `adsp/` 和 `cdsp/` 两个目录的用户态 DSP 库：`fastrpc_shell_0`、`fastrpc_shell_3`、各类音频解码模块（AAC/FLAC/LDAC/WMA）、Fluence 降噪模块等。

这些是**安卓 ADSP 音频框架的 .so 模块**，主线用的是完全不同的 q6apm/audioreach 栈，这些文件一个都用不上。所以主线上"音频能不能响"取决于 WCD9380 codec 驱动 + 自己搭 machine driver，跟这个分区无关。

## 六、还缺什么（都不是固件问题）

| 项 | 状态 |
|---|---|
| 充电（SMB1390 charge pump / SMB1355 / PM8150B SMB5） | **主线无驱动**，必须自己写，否则手机跑不了几分钟就关机 |
| 电量计 FG-gen4 | **主线无驱动**，`pm8150b.dtsi` 里连节点都没有 |
| 触控 GT9889 | 主线只有 `goodix,gt9916`，且不烧固件，需自写 |
| 面板 | 已生成两套驱动骨架，待确定实机批次 |
| 相机 sensor | CAMSS（ISP）有，sensor 驱动全无 |
| Modem | 外挂 SDX55，主线 `q6v5_pas` 无 `sm8250-mpss-pas`，基本放弃 |

## 七、下一步建议

1. 把 `firmware/` 整个塞进 rootfs 的 `/lib/firmware/`，在板级 dts 里给 adsp/cdsp/slpi/venus 节点写 `firmware-name = "qcom/sm8250/xxx.mdt"`。
2. 先只验证"能点亮"：UFS + 显示 + 面板 + GPU（zap 有了），不碰音频和 Wi-Fi。
3. 充电驱动必须在真机跑长测试前搞定，可以先用 USB 直供 + 只读 ADC 电压做临时判断，但别指望这样能稳定跑。