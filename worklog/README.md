# worklog —— 当时的原始笔记

这些不是发布版文档，而是干活时写在旁边的笔记，保留了当时的判断、错误结论和改口过程，可以对照 `logs/` 看某个结论是怎么得出的。

| 文件 | 内容 |
|---|---|
| `PROGRESS.md` | 主线进度记录：每次刷机后的现象、假设、下一步；含明确的失败结论（例如哪几条 initramfs 路线走不通） |
| `REPORT.md` | 第一阶段总报告：原厂分区、ABL/fastboot 行为、内核与镜像格式的分析 |
| `RUNBOOK.md` | 现场操作手册：进 fastboot、备份分区、刷入、回滚的具体命令 |
| `FIRMWARE.md` | 固件与分区结构说明（super 动态分区、sparse 格式、vbmeta 链） |
| `MANIFEST.md` / `SHA256SUMS.txt` | 可工作版本的备份清单与校验和（2026-12-13 的“能开机”基线） |

注意：`SHA256SUMS.txt` 对应的是备份镜像（`boot_a-thyme-menu.img`、`userdata-rootfs*.ext4` 等），镜像本身体积太大没有入库，只留清单。
