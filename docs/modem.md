# 移动网络 / SIM：走到哪一步，卡在哪

结论先说：**硬件在、内核在、固件也在，卡在高通固件签名（SCM/TZ）这一层**。以下每一步都是真机实测，不是推测。

## 1. 内核这一头其实是齐的

```
CONFIG_QRTR=y                      CONFIG_WWAN=y
CONFIG_QRTR_SMD=y / TUN / MHI      CONFIG_MHI_BUS_SAHARA_MODEM=y
CONFIG_REMOTEPROC=y                CONFIG_MHI_WWAN_CTRL=y / MBIM=y
```

`remoteproc` 四个节点都在：

| 节点 | 名字 | 期望固件 | 状态 |
|---|---|---|---|
| remoteproc0 | slpi | `qcom/sm8250/umi/slpi.mbn` | offline |
| remoteproc1 | cdsp | `qcom/sm8250/umi/cdsp.mbn` | offline |
| remoteproc2 | adsp | `qcom/sm8250/umi/adsp.mbn` | offline |
| remoteproc3 | esoc0 | `sdx55m/sbl1.mbn` | offline |

MHI 硬件也注册了（`mhi0` / `mhi1` / `mhi1_IPCR`，modem ESOC hook 挂着），但 `/sys/class/wwan` 空、
没有 `/dev/wwan*`，网卡只有 `lo / dummy0 / sit0 / wlan0` —— 因为基带侧一次都没起来。

## 2. 固件其实在机器里（关键发现）

Ubuntu rootfs 里 `/lib/firmware` **原本是空的**，但 Android 分区完好，`blkid` 直接给出来：

| 分区 | 设备 | 内容 |
|---|---|---|
| `modem_a` | sde5 (vfat) | `image/` 全套 PIL 分片：`adsp.b00..b18 + adsp.mdt`、`cdsp.*`、`slpi.*`（约 146 MB） |
| `modem_a/image/sdx55m/` | 同上 | `sbl1.mbn`、`qdsp6sw.mbn`、`multi_image.mbn`（约 85 MB） |
| `dsp_a` | sde10 (ext4) | adsp/cdsp/sdsp 的 `.so` 运行时 |
| `sdf` | — | `modemst1` / `modemst2` / `fsg` / `fsc`（IMEI 与校准） |

已把 `modem_a/image` 全量拷到 `/lib/firmware/qcom/sm8250/umi/`（500 个文件），`sdx55m` 拷到 `/lib/firmware/sdx55m/`。

## 3. 为什么还是 -22

`qcom_q6v5_pas` 只认**单文件** `adsp.mbn`，而 Android 是 split 格式，于是试了两种合并：

| 做法 | 结果 |
|---|---|
| `cat adsp.b00 … adsp.b18` 直接拼（20 MB） | `error -22 initializing firmware` |
| [`linux-msm/pil-squasher`](https://github.com/linux-msm/pil-squasher) 按 mdt 头 squash（20189348 B） | 仍然 `can't start rproc adsp: -22` |

-22（EINVAL）出现在 SCM 认证/哈希校验阶段：这套固件是给 Android 的 **TZ 签名版本**签过的，
主线内核走的 `qcom_scm` 校验不认。这不是"文件没放对"，放对了也过不去。

下一步只有三条路，都不轻：

1. **esoc / SDX55M 路径**（`remoteproc3`，走 Sahara + MHI，不经 SCM）—— 这一路还没试过，`sdx55m/sbl1.mbn` 已经在位；
2. **要一组未签名/自签的 modem 固件**（同机型主线移植社区通常会有 release）；
3. **改内核里 `qcom_q6v5_pas` 的加载路径**，绕过 SCM 校验（等于自己拆信任链，风险高）。

用户态这边也还没装：

```sh
apt install modemmanager libqmi-utils        # 1.23.4 / 1.35.2，源里都有
```

装完能做的也只是"基带起来之后把 QMI 接上"，起不来就没东西给它管。

## 4. 现状小结

| 项 | 状态 |
|---|---|
| 内核配置（QRTR/WWAN/MHI/remoteproc） | 齐 |
| 固件文件 | 已从 Android 分区搬到 `/lib/firmware` |
| split → 单文件 | 已解决（pil-squasher） |
| 固件认证（SCM/TZ） | **卡住**，`-22` |
| SDX55M（esoc）通道 | 未尝试 |
| ModemManager / libqmi | 未安装 |
| SIM 卡识别、拨号、数据 | 未开始（依赖上面） |

这一页是"卡点记录"，不是"已完成"。等哪天 esoc 或未签名固件打通，再把这一段改写成成功路径。
