# 内核改动（相对主线 Linux 7.2）

这里不是完整内核树，只放**本项目改过的文件**，路径与内核树一致，可直接覆盖。基线是 7.2.0-rc5 加上 thyme 的自制 DT。

```
arch/arm64/boot/dts/qcom/sm8250-xiaomi-thyme.dts         # adsp_mem 地址、电池节点、camss/cci 使能
arch/arm64/boot/dts/qcom/sm8250-xiaomi-thyme-camera.dtsi # 相机子节点（本次未改，作参考上下文）
drivers/remoteproc/qcom_q6v5_pas.c                       # no_autoboot 默认 0
drivers/soc/qcom/mdt_loader.c                            # -EINVAL 且 mem_phys==min_addr 时告警继续
drivers/power/supply/pm8150b-bat.c                       # 新增：PM8150B 电量计
drivers/power/supply/Kconfig                             # + CONFIG_BATTERY_XIAOMI_PM8150B
drivers/power/supply/Makefile                            # + pm8150b-bat.o
config-fragment.txt                                      # 关键 .config 项
```

## 逐项说明

**`CONFIG_INITRAMFS_SOURCE=""`** — 这一项是本轮最关键的发现。原来指向一个救援 rootfs，内核被烤进 initramfs，挂完根分区就停在 `*** THYME RESCUE INIT ***`，永远不 `switch_root`。清空后 `root=/dev/sda35` 直挂。

**`CONFIG_EXTRA_FIRMWARE`（ath11k 三件套）** — 固件放在根分区上，而 ath11k 在 2.0 s probe、根分区 2.3 s 才挂载，`request_firmware` 必然 `-2`。编进内核后不再依赖挂载顺序。代价是 `Image` 从 59.4 MB 涨到 64.1 MB。

**`CONFIG_BATTERY_XIAOMI_PM8150B`** — 树里本来就有 `drivers/power/supply/pm8150b-bat.c`，但没接进构建。补 Kconfig/Makefile 条目并打开，DT 的 `thyme-battery` 从 disabled 改 okay。compatible 为 `xiaomi,thyme-battery` / `xiaomi,umi-battery`，读 `vbat_sns` 的 IIO 通道。

**`adsp_mem` 迁到 `0x89500000`** — 这台机器的 TZ 不实现 `PAS_MEM_SETUP`（任何 pas_id/地址都返回 -22），只按固件 phdr 的 `p_paddr` 校验哈希。ADSP 固件链接地址就是 `0x89500000`（跨度 0x2500000），放在原厂 DT 的 `0x91700000` 必然 AUTH -22。

**`mdt_loader.c`** — 因为 TZ 不做 mem setup，`qcom_mdt_load` 拿到的 `-EINVAL` 不一定是真错误；在 `mem_phys == min_addr` 时打告警继续，让后续认证流程自己判。

**`qcom_q6v5_pas.c` 的 `no_autoboot`** — 调试期默认 1，现在改回 0（恢复自动启动），保留模块参数以备排查。

**`&camss` / `&cci0` / `&cci1` 使能** — 之前相机 sensor 根本不 probe，就是因为这三个节点没开。

## 构建

```sh
export ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu-
make -j"$(nproc)" Image
```

`Image`（含内置固件）约 64.1 MB。打包规则：2048 B `ANDROID!` 头 + `gzip -n Image` + 追加 DTB，`ramdisk_size` 置 0，page size 2048，cmdline 见仓库根 `docs/COLD-BOOT-2026-12-18.md`。
