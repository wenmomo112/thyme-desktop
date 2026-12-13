# dsh 实录 · C:\Users\Administrator\Doubao\chats\2026

- 会话：`session-6911c515-527c-42dd-b1ea-1ebc1746ddc4`
- 工作目录：`D:\s`
- 原始时间跨度：12-13 00:34:53 → 12-13 03:26:27（CST）
- 原始记录 1673 条，其中与本项目相关并保留的命令 181 条

> 从 dsh（DeepSeek Harness）会话原始记录 `session.v4.jsonl.zstd` 导出。只保留与 thyme / 小米 10S / 内核 / 串口 / 触控 / 桌面相关的命令与输出；与本项目无关的个人文件列表已剔除。密码、密钥、账号信息已抹除为 `***`，超长输出截断。


## 轮次 1 · 12-13 00:44:36

```sh
$ ls -la "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" 2>&1 | head -60
```
```text
total 193
drwxrwxrwx 1 <user>s None   4096 Dec 12 18:58 .
drwxrwxrwx 1 <user>s None      0 Dec 12 17:58 ..
-rwxrwxrwx 1 <user>s None   5922 Dec 12 18:23 FIRMWARE.md
-rwxrwxrwx 1 <user>s None  10018 Dec 12 18:23 REPORT.md
drwxrwxrwx 1 <user>s None  16384 Dec 13 00:30 build
drwxrwxrwx 1 <user>s None   4096 Dec 12 18:25 dts
drwxrwxrwx 1 <user>s None      0 Dec 12 18:13 firmware
-rwxrwxrwx 1 <user>s None    464 Dec 12 18:13 fw_bluetooth.txt
-rwxrwxrwx 1 <user>s None   1347 Dec 12 18:12 fw_bluetooth_dsp.txt
-rwxrwxrwx 1 <user>s None 114434 Dec 12 18:13 fw_modem.txt
drwxrwxrwx 1 <user>s None   4096 Dec 12 18:07 generated
drwxrwxrwx 1 <user>s None   8192 Dec 12 20:46 images
drwxrwxrwx 1 <user>s None      0 Dec 12 18:04 panels
drwxrwxrwx 1 <user>s None   8192 Dec 13 00:33 tools
drwxrwxrwx 1 <user>s None      0 Dec 12 17:59 unpack
-rwxrwxrwx 1 <user>s None  17656 Dec 12 18:23 vendor_fw_list.txt
[exit code: 0]
```
```sh
$ du -sh "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" 2>&1; find "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" -maxdepth 2 -type d 2>/dev/null | head -50
```
```text
20G	C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline
C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline
C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/build
C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/dts
C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/firmware
C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/firmware/ath11k
C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/firmware/qcom
C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/generated
C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/images
C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/panels
C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/tools
C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/unpack
C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/unpack/boot
C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/unpack/dtbo
C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/unpack/vendor_boot
[exit c
... (共 1107 字符，截断)
```
```sh
$ C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/REPORT.md
```
```text
[cwd: resolvedFrom=D:\s; cwdSource=workingDirectory.]
=== FILE: C:\Users\<user>\Doubao\chats\2026-12-12\new-chat\thyme-mainline\REPORT.md (Lines 1-167 of 167) ===
[Notice: revision=fdff8b76095f180135f63aa8c73f11be2182fe6c5d72f8cf15d9924f4f014555; bytes=10018.]
1 | # Xiaomi Mi 10S（thyme）主线 Linux 移植 — 硬件取证报告
2 | 
3 | 生成时间：2026-12-12　设备串号：461c1f3f　系统包：xiaomi.eu_THYME_OS1.0.4.0.TGACNXM_13（Android 13）
4 | 
5 | ---
6 | 
7 | ## 1. 手机当前状态（fastboot 实测）
8 | 
9 | | 项目 | 值 | 说明 |
10 | |---|---|---|
11 | | product | `thyme` | 小米 10S，型号 M2102J2SC |
12 | | SoC | SM8250-AC（骁龙 870，kona v2.1） | dtb 中 `model = "Qualcomm Technologies, Inc. kona v2.1 SoC"` |
13 | | Bootloader | **unlocked: yes** | 已解锁，可刷自定义镜像 |
14 | | secure | yes | 安全启动熔丝在位；靠解锁状态放行自定义镜像 |
15 | | current-slot | a | A/B 双分区设备 |
16 | | slot a | successful: yes, retry 6 | 当前系统可用 |
17 | | slot b | successful: no, retry 7 | B 槽从未成功启动过（不用管） |
18 | | anti | 1 | 防回滚计数 1，**不要刷更低版本官方固件** |
19 | | kernel 引导方式 | `kernel:uefi` | 走 Xiaomi ABL，本质是 UEFI 引导链 |
20 | | boot_a 分区 | 0xC000000（192 MB） | 空间很充裕，能塞大内核 |
21 | | vendor_boot_a | 0x6000000（96 MB） | 
... (共 8044 字符，截断)
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && ls -la build | head -40 && echo "=== images ===" && ls -la images | head -40 && echo "=== tools ===" && ls -la tools | head -40
```
```text
total 3756664
drwxrwxrwx 1 <user>s None     16384 Dec 13 00:30 .
drwxrwxrwx 1 <user>s None      4096 Dec 12 18:58 ..
-rwxrwxrwx 1 <user>s None  48695304 Dec 13 00:19 Image-bimg
-rwxrwxrwx 1 <user>s None  48695304 Dec 13 00:21 Image-bimg2
-rwxrwxrwx 1 <user>s None  50280960 Dec 12 23:54 Image-headprobe
-rwxrwxrwx 1 <user>s None  50211328 Dec 12 21:10 Image-old
-rwxrwxrwx 1 <user>s None  50280960 Dec 12 23:47 Image-probe
-rwxrwxrwx 1 <user>s None  50211328 Dec 12 21:31 Image-v5
-rwxrwxrwx 1 <user>s None  50280960 Dec 12 21:53 Image-v6
-rwxrwxrwx 1 <user>s None  48695304 Dec 13 00:30 Image-vhe
-rwxrwxrwx 1 <user>s None    541632 Dec 12 23:17 base0-p.dtb
-rwxrwxrwx 1 <user>s None    540195 Dec 12 22:54 base0.dtb
-rwxrwxrwx 1 <user>s None    541628 Dec 12 23:17 base1-p.dtb
-rwxrwxrwx 1 <user>s None    540191 Dec 12 22:54 base1.dtb
-rwxrwxrwx 1 <user>s None    534712 Dec 12 23:17 base2-p.dtb
-rwxrwxrwx 1 <user>s None    533273 Dec 12 22:54 base2.dtb
-rwxrwxrwx 1 <user>s None       173 Dec 12 22:54 base3.dtb
-rwxrwxrwx 1 <user>s None   1618145 Dec 12 23:17 base_dtbs-p.bin
-rwxrwxrwx 1 <user
... (共 5562 字符，截断)
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && echo "=== build all files, newest 40 ===" && ls -lat build | head -50 && echo "=== non-img in build ===" && ls -la build | grep -viE "\.img$|\.dtb$|Image"
```
```text
=== build all files, newest 40 ===
total 3756664
-rwxrwxrwx 1 <user>s None 201326592 Dec 13 00:30 boot-vhe.img
drwxrwxrwx 1 <user>s None     16384 Dec 13 00:30 .
drwxrwxrwx 1 <user>s None      4096 Dec 12 18:58 ..
-rwxrwxrwx 1 <user>s None  48695304 Dec 13 00:30 Image-vhe
-rwxrwxrwx 1 <user>s None 201326592 Dec 13 00:21 boot-bimg2.img
-rwxrwxrwx 1 <user>s None  48695304 Dec 13 00:21 Image-bimg2
-rwxrwxrwx 1 <user>s None 201326592 Dec 13 00:19 boot-bimg.img
-rwxrwxrwx 1 <user>s None  48695304 Dec 13 00:19 Image-bimg
-rwxrwxrwx 1 <user>s None 201326592 Dec 12 23:54 boot-headprobe.img
-rwxrwxrwx 1 <user>s None  50280960 Dec 12 23:54 Image-headprobe
-rwxrwxrwx 1 <user>s None 201326592 Dec 12 23:51 boot-probe-nokaslr.img
-rwxrwxrwx 1 <user>s None 201326592 Dec 12 23:48 boot-probe.img
-rwxrwxrwx 1 <user>s None  50280960 Dec 12 23:47 Image-probe
-rwxrwxrwx 1 <user>s None 100663296 Dec 12 23:17 vendor_boot-v10.img
-rwxrwxrwx 1 <user>s None   1618145 Dec 12 23:17 base_dtbs-p.bin
-rwxrwxrwx 1 <user>s None    534712 Dec 12 23:17 base2-p.dtb
-rwxrwxrwx 1 <user>s None    541628 Dec 12 23:17 base1
... (共 3823 字符，截断)
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && echo "=== md/log/txt anywhere ===" && find . -maxdepth 3 -iname "*.md" -o -maxdepth 3 -iname "*.log" -o -maxdepth 3 -iname "*.txt" -o -maxdepth 3 -iname "*.json" | grep -v super | head -40
```
```text
=== md/log/txt anywhere ===
./FIRMWARE.md
./fw_bluetooth.txt
./fw_bluetooth_dsp.txt
./fw_modem.txt
./generated/panel-xiaomi-j2-38-0c-0a.init-seq.txt
./generated/panel-xiaomi-j2-42-02-0b.init-seq.txt
./generated/README.md
./images/lp_parts.json
./REPORT.md
./vendor_fw_list.txt
[exit code: 0]
```
```sh
$ C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/tools/dtb_ids.py
```
```text
[cwd: resolvedFrom=D:\s; cwdSource=workingDirectory.]
=== FILE: C:\Users\<user>\Doubao\chats\2026-12-12\new-chat\thyme-mainline\tools\dtb_ids.py (Lines 1-63 of 63) ===
[Notice: revision=cc485e13eca6496940350515750f8ad0fb66b87552595b3be09d7fc2ab9107c5; bytes=1926.]
1 | import struct, sys
2 | 
3 | def parse_fdt(path):
4 |     d = open(path, 'rb').read()
5 |     magic, totalsize, off_dt_struct, off_dt_strings, off_mem_rsvmap = struct.unpack_from('>IIIII', d, 0)
6 |     assert magic == 0xD00DFEED, hex(magic)
7 |     pos = off_dt_struct
8 |     depth = 0
9 |     path_stack = []
10 |     nodes = {}
11 |     def read_str(p):
12 |         e = d.index(b'\\0', p)
13 |         return d[p:e].decode('utf-8', 'replace')
14 |     cur_path = '/'
15 |     while True:
16 |         tag = struct.unpack_from('>I', d, pos)[0]
17 |         pos += 4
18 |         if tag == 1:
19 |             name = read_str(pos)
20 |             pos += len(name.encode()) + 1
21 |             pos = (pos + 3) & ~3
22 |             if depth == 0:
23 |                 cur_path = '/'
24 |             else:
25 |                 c
... (共 2750 字符，截断)
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && ls -la dts generated && echo "=== README ===" && cat generated/README.md
```
```text
dts:
total 2149
drwxrwxrwx 1 <user>s None    4096 Dec 12 18:25 .
drwxrwxrwx 1 <user>s None    4096 Dec 12 18:58 ..
-rwxrwxrwx 1 <user>s None   10859 Dec 12 18:25 sm8250-xiaomi-thyme.dts
-rwxrwxrwx 1 <user>s None 1205039 Dec 12 17:59 thyme_overlay.dts
-rwxrwxrwx 1 <user>s None  975064 Dec 12 17:59 vendor_boot.dts
generated:
total 49
drwxrwxrwx 1 <user>s None  4096 Dec 12 18:07 .
drwxrwxrwx 1 <user>s None  4096 Dec 12 18:58 ..
-rwxrwxrwx 1 <user>s None  4954 Dec 12 18:07 README.md
-rwxrwxrwx 1 <user>s None 14711 Dec 12 18:07 panel-xiaomi-j2-38-0c-0a.c
-rwxrwxrwx 1 <user>s None   691 Dec 12 18:07 panel-xiaomi-j2-38-0c-0a.dtsi
-rwxrwxrwx 1 <user>s None  1568 Dec 12 18:07 panel-xiaomi-j2-38-0c-0a.init-seq.txt
-rwxrwxrwx 1 <user>s None 12715 Dec 12 18:07 panel-xiaomi-j2-42-02-0b.c
-rwxrwxrwx 1 <user>s None   691 Dec 12 18:07 panel-xiaomi-j2-42-02-0b.dtsi
-rwxrwxrwx 1 <user>s None  1844 Dec 12 18:07 panel-xiaomi-j2-42-02-0b.init-seq.txt
-rwxrwxrwx 1 <user>s None  1004 Dec 12 18:07 xiaomi-j2-38-0c-0a.yaml
-rwxrwxrwx 1 <user>s None  1004 Dec 12 18:07 xiaomi-j2-42-02-0b.yaml
=== README ===
# 面
... (共 4601 字符，截断)
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && echo "=== pack_boot.py ===" && cat tools/pack_boot.py && echo "=== patch_base_usb.py head ===" && head -60 tools/patch_base_usb.py
```
```text
=== pack_boot.py ===
#!/usr/bin/env python3
"""Build an Android boot image (header v3) around a raw arm64 Image.
Usage:
    python tools/pack_boot.py --kernel Image --ramdisk initramfs.cpio.gz \
        --cmdline "console=ttyMSM0,115200n8" --out build/boot.img
"""
import argparse
import os
import struct
BOOT_MAGIC = b"ANDROID!"
V3_HEADER_SIZE = 1580
def pad(data, page):
    rem = len(data) % page
    return data if rem == 0 else data + b"\0" * (page - rem)
def build_boot_v3(kernel, ramdisk, cmdline, page_size=4096):
    k = open(kernel, "rb").read()
    r = open(ramdisk, "rb").read() if ramdisk else b""
    cb = cmdline.encode("utf-8")
    if len(cb) >= 1536:
        raise ValueError("cmdline too long")
    hdr = bytearray(page_size)
    hdr[0:8] = BOOT_MAGIC
    struct.pack_into("<9I", hdr, 8,
                     len(k),          # kernel_size
                     len(r),          # ramdisk_size
                     0,               # os_version
                     V3_HEADER_SIZE,  # header_size
                     0, 0, 0, 0,      # reserved[4]
                     3)           
... (共 3667 字符，截断)
```
```sh
$ which adb fastboot 2>&1; adb devices 2>&1 | head -5; echo "---fastboot---"; fastboot devices 2>&1 | head -5
```
```text
niu: line 1: adb: command not found
---fastboot---
niu: line 1: fastboot: command not found
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/build" && for f in Image-bimg Image-vhe Image-probe; do echo "=== $f ==="; python -c " import sys,struct d=open('$f','rb').read() print('size',len(d)) print('magic',hex(struct.unpack_from('<I'
... (共 617 字符，截断)
```
```text
=== Image-bimg ===
size 48695304
magic 0x644d5241
text_offset 0x644d5241
image_size 0x0
flags 0x0
Linux version 6.19.14 (user@vefaas-x5g3p9dd-4cye0nvasq-dcei3l010r6q382nh3b0-sandbox) (aarch64-linux-gnu-gcc (Ubuntu 11.4.0-1ubuntu1~22.04.4) 11.4.0, GNU ld (GNU Binutils for Ubuntu) 2.38) # SMP PREEMPT 
Linux version 6.19.14 (user@vefaas-x5g3p9dd-4cye0nvasq-dcei3l010r6q382nh3b0-sandbox) (aarch64-linux-gnu-gcc (Ubuntu 11.4.0-1ubuntu1~22.04.4) 11.4.0, GNU ld (GNU Binutils for Ubuntu) 2.38) #6 SMP PREEMPT Sun Dec 13 00:18:12 +08 2026
=== Image-vhe ===
size 48695304
magic 0x644d5241
text_offset 0x644d5241
image_size 0x0
flags 0x0
Linux version 6.19.14 (user@vefaas-x5g3p9dd-4cye0nvasq-dcei3l010r6q382nh3b0-sandbox) (aarch64-linux-gnu-gcc (Ubuntu 11.4.0-1ubuntu1~22.04.4) 11.4.0, GNU ld (GNU Binutils for Ubuntu) 2.38) # SMP PREEMPT 
Linux version 6.19.14 (user@vefaas-x5g3p9dd-4cye0nvasq-dcei3l010r6q382nh3b0-sandbox) (aarch64-linux-gnu-gcc (Ubuntu 11.4.0-1ubuntu1~22.04.4) 11.4.0, GNU ld (GNU Binutils for Ubuntu) 2.38) #9 SMP PREEMPT Sun Dec 13 00:29:14 +08 2026
=== Image-probe ===
size 50280960
m
... (共 1627 字符，截断)
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && sed -n '60,200p' tools/patch_base_usb.py
```
```text
break
    if mem is not None:
        ac = root.get("#address-cells")
        sc = root.get("#size-cells")
        ac = struct.unpack(">I", ac)[0] if ac else 2
        sc = struct.unpack(">I", sc)[0] if sc else 2
        cells = []
        for shift in range((ac - 1) * 32, -1, -32):
            cells.append((MEM_BASE >> shift) & 0xFFFFFFFF)
        for shift in range((sc - 1) * 32, -1, -32):
            cells.append((MEM_SIZE >> shift) & 0xFFFFFFFF)
        mem.set("reg", U32(*cells))
        print("memory -> base 0x%x size 0x%x (ac=%d sc=%d, %d cells)"
              % (MEM_BASE, MEM_SIZE, ac, sc, len(cells)))
    def collect(n):
        p = n.get("phandle")
        if p:
            used.add(struct.unpack(">I", p)[0])
        for c in n.children:
            collect(c)
    collect(root)
    soc = root.child("soc") or root.child("soc@0")
    ss = None
    for c in soc.children:
        cp = c.get("compatible") or b""
        if c.name.startswith("ssusb@") and b"dwc-usb3-msm" in cp:
            ss = c
            break
    assert ss is not None, "no ssusb"
    # ---- glue node ----
  
... (共 3503 字符，截断)
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && ls -la unpack/boot unpack/vendor_boot unpack/dtbo 2>&1 | head -60
```
```text
unpack/boot:
total 100132
drwxrwxrwx 1 <user>s None        0 Dec 12 17:58 .
drwxrwxrwx 1 <user>s None        0 Dec 12 17:59 ..
-rwxrwxrwx 1 <user>s None 52654096 Dec 12 17:59 kernel
-rwxrwxrwx 1 <user>s None 49879597 Dec 12 17:59 ramdisk
unpack/dtbo:
total 13125
drwxrwxrwx 1 <user>s None  12288 Dec 12 17:59 .
drwxrwxrwx 1 <user>s None      0 Dec 12 17:59 ..
-rwxrwxrwx 1 <user>s None 485837 Dec 12 17:59 00_index0.dtb
-rwxrwxrwx 1 <user>s None 491026 Dec 12 17:59 01_index1.dtb
-rwxrwxrwx 1 <user>s None 444453 Dec 12 17:59 02_index2.dtb
-rwxrwxrwx 1 <user>s None 484189 Dec 12 17:59 03_index3.dtb
-rwxrwxrwx 1 <user>s None 487508 Dec 12 17:59 04_index4.dtb
-rwxrwxrwx 1 <user>s None 484885 Dec 12 17:59 05_index5.dtb
-rwxrwxrwx 1 <user>s None 426452 Dec 12 17:59 06_index6.dtb
-rwxrwxrwx 1 <user>s None 488405 Dec 12 17:59 07_index7.dtb
-rwxrwxrwx 1 <user>s None 444710 Dec 12 17:59 08_index8.dtb
-rwxrwxrwx 1 <user>s None 444582 Dec 12 17:59 09_Qualcomm_Technologies,_Inc._kona_standalone_MTP.dtb
-rwxrwxrwx 1 <user>s None 451415 Dec 12 17:59 10_index10.dtb
-rwxrwxrwx 1 <user>s None 454996 Dec 1
... (共 2481 字符，截断)
```
```sh
$ C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/dts/sm8250-xiaomi-thyme.dts
```
```text
[cwd: resolvedFrom=D:\s; cwdSource=workingDirectory.]
=== FILE: C:\Users\<user>\Doubao\chats\2026-12-12\new-chat\thyme-mainline\dts\sm8250-xiaomi-thyme.dts (Lines 1-395 of 395) ===
[Notice: revision=4aebd40aa9b760dafa80ed2a0e6faa80d7f794d1fd518d0fd51eca6eae43ad5e; bytes=10859.]
1 | // SPDX-License-Identifier: BSD-3-Clause
2 | /*
3 |  * Xiaomi Mi 10S (thyme) — mainline device tree, 第一版
4 |  *
5 |  * 硬件来源：dtbo 的 05_index5.dtb（xiaomi thyme overlay）+ vendor_boot 的 kona 基线
6 |  * 节点写法来源：arch/arm64/boot/dts/qcom/sm8250-mtp.dts（同一内核版本的既有用法）
7 |  *
8 |  * 范围：这条 dts 只声明「CPU/内存 + PMIC 供电 + UFS + 三个远程处理器 + GPU + USB」
9 |  *      这几个已经拿到固件、主线驱动也齐的部分。显示、触控、Wi-Fi、音频、
10 |  *      相机、充电在文件后半段以 TODO 形式给出落点，但没有写成 status = "okay"，
11 |  *      避免一上电就在已知缺驱动的子系统上翻车。
12 |  *
13 |  * 未验证事项（务必先核对再编译）：
14 |  *   1. 内存大小按 8GB 填的，12GB 版本要改 memory 节点的 reg。
15 |  *   2. UFS 的四路供电映射是从 thyme overlay 的 __fixups__ 里读出来的
16 |  *      （vcc=pm8150_l17, vccq=pm8150_l6, vdda-phy=pm8150_l5, vdda-pll=pm8150_l9），
17 |  *      与 sm8250-mtp 完全一致，所以下方 PMIC 电压表沿用了 mtp 的数值。
18 |  *   3. 本文件没有经过 dtc 编译（工作机上没有内核源码树），只做了括号/分号配平自检。
... (共 12708 字符，截断)
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && cat tools/vendor_boot_patch.py
```
```text
#!/usr/bin/env python3
"""Inspect / repack an Android vendor_boot image (header v3/v4).
Usage:
    python vendor_boot_patch.py info  images/vendor_boot.img
    python vendor_boot_patch.py patch images/vendor_boot.img out.img \
            [--ramdisk new.cpio.gz] [--dtb new.dtb]
"""
import argparse
import struct
import sys
MAGIC = b"VNDRBOOT"
def parse(buf):
    if buf[:8] != MAGIC:
        raise SystemExit("not a vendor_boot image (magic %r)" % buf[:8])
    h = {}
    h["header_version"] = struct.unpack_from("<I", buf, 8)[0]
    h["page_size"] = struct.unpack_from("<I", buf, 12)[0]
    h["kernel_addr"] = struct.unpack_from("<I", buf, 16)[0]
    h["ramdisk_addr"] = struct.unpack_from("<I", buf, 20)[0]
    h["vendor_ramdisk_size"] = struct.unpack_from("<I", buf, 24)[0]
    h["cmdline"] = buf[28:28 + 2048].split(b"\0")[0].decode("utf-8", "replace")
    h["tags_addr"] = struct.unpack_from("<I", buf, 2076)[0]
    h["name"] = buf[2080:2096].split(b"\0")[0].decode("utf-8", "replace")
    h["header_size"] = struct.unpack_from("<I", buf, 2096)[0]
    h["dtb_size"] = struct.unpack_from("<I", b
... (共 3953 字符，截断)
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && python tools/dtb_ids.py unpack/vendor_boot/dtb build/base0.dtb build/base0-p.dtb build/base1.dtb build/thyme-min.dtb unpack/dtbo/05_index5.dtb 2>&1 | head -60
```
```text
===== unpack/vendor_boot/dtb
  qcom,msm-id = 0000016400020001 -> [0, 0, 1, 100, 0, 2, 0, 1]
  qcom,board-id = 0000000000000000 -> [0, 0, 0, 0, 0, 0, 0, 0]
  model = 5175616c636f6d6d20546563686e6f6c6f676965732c20496e632e206b6f6e612076322e3120536f4300 -> [81, 117, 97, 108, 99, 111, 109, 109, 32, 84, 101, 99, 104, 110, 111, 108, 111, 103, 105, 101, 115, 44, 32, 73, 110, 99, 46, 32, 107, 111, 110, 97, 32, 118, 50, 46, 49, 32, 83, 111, 67, 0]
  compatible = 71636f6d2c6b6f6e6100 -> [113, 99, 111, 109, 44, 107, 111, 110, 97, 0]
  root prop names: ['#address-cells', '#size-cells', 'compatible', 'interrupt-parent', 'model', 'qcom,board-id', 'qcom,msm-id']
===== build/base0.dtb
  qcom,msm-id = 0000016400020001 -> [0, 0, 1, 100, 0, 2, 0, 1]
  qcom,board-id = 0000000000000000 -> [0, 0, 0, 0, 0, 0, 0, 0]
  model = 5175616c636f6d6d20546563686e6f6c6f676965732c20496e632e206b6f6e612076322e3120536f4300 -> [81, 117, 97, 108, 99, 111, 109, 109, 32, 84, 101, 99, 104, 110, 111, 108, 111, 103, 105, 101, 115, 44, 32, 73, 110, 99, 46, 32, 107, 111, 110, 97, 32, 118, 50, 46, 49, 32, 83, 111, 67, 0]
  compatib
... (共 3882 字符，截断)
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/build" && python - <<'EOF' import itertools files=["Image-bimg","Image-bimg2","Image-vhe","Image-probe"] d={f:open(f,'rb').read() for f in files} for a,b in itertools.combinations(files,2): x,
... (共 445 字符，截断)
```
```text
Image-bimg Image-bimg2 diff 4K pages: 3463 same: False
Image-bimg Image-vhe diff 4K pages: 9498 same: False
Image-bimg Image-probe len 48695304 50280960
Image-bimg2 Image-vhe diff 4K pages: 9498 same: False
Image-bimg2 Image-probe len 48695304 50280960
Image-vhe Image-probe len 48695304 50280960
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && python - <<'EOF' import sys, struct sys.path.insert(0,'tools') from dtb_ids import parse_fdt for f in ['build/thyme-min.dtb','build/thyme-v6.dtb']: try: n=parse_fdt(f) except Exception as 
... (共 732 字符，截断)
```
```text
===== build/thyme-min.dtb nodes 929
 root: {'interrupt-parent': b'\x00\x00\x00\x01', '#address-cells': b'\x00\x00\x00\x02', '#size-cells': b'\x00\x00\x00\x02', 'model': b'Qualcomm Technologies, Inc. SM8250 MTP\x00', 'compatible': b'qcom,sm8250-mtp\x00qcom,sm8250\x00', 'chassis-type': b'handset\x00'}
 thyme-ish paths: []
 has /memory reg: b'\x00\x00\x00\x00\x80\x00\x00\x00\x00\x00\x00\x02\x00\x00\x00\x00'
 chosen: {'stdout-path': b'serial0:115200n8\x00'}
===== build/thyme-v6.dtb nodes 873
 root: {'interrupt-parent': b'\x00\x00\x00\x01', '#address-cells': b'\x00\x00\x00\x02', '#size-cells': b'\x00\x00\x00\x02', 'model': b'Xiaomi Mi 10S (thyme)\x00', 'compatible': b'xiaomi,thyme\x00qcom,sm8250\x00', 'chassis-type': b'handset\x00', 'qcom,msm-id': b'\x00\x00\x01d\x00\x02\x00\x01', 'qcom,board-id': b'\x00\x00\x00-\x00\x00\x00\x00'}
 thyme-ish paths: []
 has /memory reg: b'\x00\x00\x00\x00\x80\x00\x00\x00\x00\x00\x00\x02\x00\x00\x00\x00'
 chosen: {'stdout-path': b'serial0:115200n8\x00'}
=== raw first 300 bytes of dts ===
0000000   /   /       S   P   D   X   -   L   i   c   e   n   s   e   
... (共 1908 字符，截断)
```
```sh
$ {"queries": ["sm8250 mainline linux xiaomi mi 10s thyme device tree", "gitlab.com/sm8250-mainline/linux xiaomi umi elish device tree", "postmarketOS xiaomi thyme mi 10s mainline"]}
```
```text
External web content follows.
### sm8250 mainline linux xiaomi mi 10s thyme device tree
Note: bing returned an invalid response (returned 0 results), using exa.
### gitlab.com/sm8250-mainline/linux xiaomi umi elish device tree
Note: bing returned an invalid response (returned 0 results), using exa.
### postmarketOS xiaomi thyme mi 10s mainline
Note: bing returned an invalid response (returned 0 results), using exa.
Sources:
- [yuweiyuan8/linux-xiaomi-thyme-mainline](https://github.com/yuweiyuan8/linux-xiaomi-thyme-mainline) — yuweiyuan8/linux-xiaomi-thyme-mainline Mainline Linux kernel port for Xiaomi Mi 10S (thyme) — SM8250/Adreno 650, based on sunflower2333/linux v7.2-rc5 - Stars: 6
- [arch/arm64/boot/dts/qcom/sm8250-xiaomi-elish-common.dtsi · sm8250/v6.11 · sm8250-mainline / Linux · GitLab](https://gitlab.com/sm8250-mainline/linux/-/blob/sm8250/v6.11/arch/arm64/boot/dts/qcom/sm8250-xiaomi-elish-common.dtsi?ref_type=heads) — arch/arm64/boot/dts/qcom/sm8250-xiaomi-elish-common.dtsi · sm8250/v6.11 · sm8250-mainline / Linux · GitLab # sm8250-xiaomi-elish-common.dtsi arm64: dts: qcom: 
... (共 2963 字符，截断)
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/build" && python - <<'EOF' import struct for f in ["boot-vhe.img","boot-bimg2.img","boot-diag3.img","vendor_boot-v10.img","vendor_boot-min.img"]: d=open(f,'rb').read() print("=====",f,len(d)) 
... (共 929 字符，截断)
```
```text
===== boot-vhe.img 201326592
 magic b'ANDROID!'
 kernel=48695304 ramdisk=665573 header_size=1580 header_version=3
 cmdline= b'console=ttyGS0,115200 panic=10'
 page_size 0
===== boot-bimg2.img 201326592
 magic b'ANDROID!'
 kernel=48695304 ramdisk=665573 header_size=1580 header_version=3
 cmdline= b'console=ttyGS0,115200 panic=10'
 page_size 0
===== boot-diag3.img 201326592
 magic b'ANDROID!'
 kernel=50280960 ramdisk=665012 header_size=1580 header_version=3
 cmdline= b'console=ttyGS0,115200 panic=10 initcall_blacklist=rpmh_driver_init'
 page_size 0
===== vendor_boot-v10.img 100663296
 magic b'VNDRBOOT'
 hv=3 page=4096 vendor_ramdisk_size=2191 hdr_size=2112 dtb_size=1618145
 cmdline= b'console=ttyMSM0,115200n8 androidboot.hardware=qcom androidboot.console=ttyMSM0 androidboot.memcg=1 lpm_levels.sleep_disabled=1 video=vfb:640x400,bpp=32,memsize=3072000 msm_rtb.filter=0x237 service_locator.enable=1 androidboot.usbcontroller=a600000.dwc3 swiotlb=2048 loop.max_part=7 cgroup.memory=nokmem,nosocket reboot=panic_warm buildvariant=user'
===== vendor_boot-min.img 100663296
 magic b'VNDRBOOT'
 hv=
... (共 1544 字符，截断)
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/build" && echo "=== init-diag ===" && cat init-diag && echo "=== initramfs-diag listing ===" && python - <<'EOF' import gzip,io,tarfile try: d=gzip.open('initramfs-diag.cpio.gz','rb').read() p
... (共 803 字符，截断)
```
```text
=== init-diag ===
#!/bin/busybox sh
export PATH=/bin:/sbin:/usr/bin:/usr/sbin
/bin/busybox --install -s /bin 2>/dev/null
mount -t proc proc /proc 2>/dev/null
mount -t sysfs sysfs /sys 2>/dev/null
mount -t devtmpfs devtmpfs /dev 2>/dev/null
[ -c /dev/null ] || mknod -m 666 /dev/null c 1 3 2>/dev/null
echo "DIAG: userspace reached" > /dev/kmsg 2>/dev/null
OLD=$(cat /proc/sys/kernel/printk 2>/dev/null)
echo "DIAG: $(cat /proc/version)" > /dev/kmsg 2>/dev/null
echo "DIAG: udc=[$(ls /sys/class/udc 2>/dev/null | tr '\n' ' ')]" > /dev/kmsg 2>/dev/null
# give the kernel log a moment to drain, then hard reset so ABL returns to fastboot
sleep 3
reboot -f=== initramfs-diag listing ===
gz ok 1117628 b'070701'
 file: . 0
 file: bin 0
 file: bin/busybox 1116400
 file: init 634
 file: TRAILER!!! 0
[exit code: 0]
```
```sh
$ {"url": "https://raw.githubusercontent.com/yuweiyuan8/linux-xiaomi-thyme-mainline/main/README.md"}
```
```text
Error: fs-quality-fetch: could not fetch https://raw.githubusercontent.com/yuweiyuan8/linux-xiaomi-thyme-mainline/main/README.md (direct HTTP 404; browser: short or challenge page (167B))
```
```sh
$ {"queries": ["sunflower2333 linux sm8250 v7.2 xiaomi mainline", "yuweiyuan8 linux-xiaomi-thyme-mainline README boot"]}
```
```text
External web content follows.
### sunflower2333 linux sm8250 v7.2 xiaomi mainline
Note: bing returned an invalid response (returned 0 results), using exa.
### yuweiyuan8 linux-xiaomi-thyme-mainline README boot
Note: bing returned an invalid response (returned 0 results), using exa.
Sources:
- [yuweiyuan8/linux-xiaomi-thyme-mainline](https://github.com/yuweiyuan8/linux-xiaomi-thyme-mainline) — yuweiyuan8/linux-xiaomi-thyme-mainline Mainline Linux kernel port for Xiaomi Mi 10S (thyme) — SM8250/Adreno 650, based on sunflower2333/linux v7.2-rc5 - Stars: 6
- [Releases · sunflower2333/linux · GitHub](https://github.com/sunflower2333/linux/releases) — Releases · sunflower2333/linux · GitHub ## Release 26.39.19.03 Release 26.39.19.03
- [yuweiyuan8/lmi-nightly-builds](https://github.com/yuweiyuan8/lmi-nightly-builds) — yuweiyuan8/lmi-nightly-builds - Stars: 10 - Forks: 4
- [sm8250 · GitHub Topics · GitHub](https://github.com/topics/sm8250) — sm8250 ## Here are 87 public repositories matching this topic... ### Huabin1010 / dagu-mainline-linux
- [Yu weiyuan](https://github.com/yuweiyuan8) — Yu 
... (共 2322 字符，截断)
```
```sh
$ export https_proxy=http://127.0.0.1:63193 http_proxy=http://127.0.0.1:63193; curl -s -m 25 https://api.github.com/repos/yuweiyuan8/linux-xiaomi-thyme-mainline | python -c "import sys,json;d=json.load(sys.stdin);print({k:d.get(k) for k in ['full_name','descript
... (共 347 字符，截断)
```
```text
{'full_name': None, 'description': None, 'default_branch': None, 'size': None, 'pushed_at': None, 'html_url': None, 'fork': None, 'parent': None}
[exit code: 0]
```
```sh
$ export https_proxy=http://127.0.0.1:63193 http_proxy=http://127.0.0.1:63193; curl -s -m 25 -i https://api.github.com/repos/yuweiyuan8/linux-xiaomi-thyme-mainline 2>&1 | head -30
```
```text
HTTP/1.1 200 Connection established
HTTP/1.1 403 rate limit exceeded
Date: Sat, 12 Dec 2026 16:38:35 GMT
Server: Varnish
Strict-Transport-Security: max-age=31536000; includeSubdomains; preload
X-Content-Type-Options: nosniff
X-Frame-Options: deny
X-XSS-Protection: 1; mode=block
Content-Security-Policy: default-src 'none'; style-src 'unsafe-inline'
Access-Control-Allow-Origin: *
Access-Control-Expose-Headers: ETag, Link, Location, Retry-After, X-GitHub-OTP, X-RateLimit-Limit, X-RateLimit-Remaining, X-RateLimit-Reset, X-RateLimit-Used, X-RateLimit-Resource, X-OAuth-Scopes, X-Accepted-OAuth-Scopes, X-Poll-Interval, X-GitHub-Media-Type, Deprecation, Sunset
Content-Type: application/json; charset=utf-8
Referrer-Policy: origin-when-cross-origin, strict-origin-when-cross-origin
X-GitHub-Media-Type: github.v3; format=json
X-RateLimit-Limit: 60
X-RateLimit-Remaining: 0
X-RateLimit-Used: 60
X-RateLimit-Resource: core
X-RateLimit-Reset: 1797095380
Content-Length: 279
X-GitHub-Request-Id: 735C:1B6D79:981D73E:EAAA9E6:6B1D788B
x-github-edge-region: fra
{"message":"API rate limit exceeded for 80.17
... (共 1348 字符，截断)
```
```sh
$ export https_proxy=http://127.0.0.1:63193 http_proxy=http://127.0.0.1:63193 for u in \ "https://raw.githubusercontent.com/yuweiyuan8/linux-xiaomi-thyme-mainline/master/README.md" \ "https://cdn.jsdelivr.net/gh/yuweiyuan8/linux-xiaomi-thyme-mainline@main/README
... (共 417 字符，截断)
```
```text
### https://raw.githubusercontent.com/yuweiyuan8/linux-xiaomi-thyme-mainline/master/README.md
404: Not Found
### https://cdn.jsdelivr.net/gh/yuweiyuan8/linux-xiaomi-thyme-mainline@main/README.md
Couldn't find the requested file /README.md in yuweiyuan8/linux-xiaomi-thyme-mainline.
### https://cdn.jsdelivr.net/gh/yuweiyuan8/linux-xiaomi-thyme-mainline@master/README.md
Couldn't find the requested file /README.md in yuweiyuan8/linux-xiaomi-thyme-mainline.
[exit code: 0]
```
```sh
$ export https_proxy=http://127.0.0.1:63193 http_proxy=http://127.0.0.1:63193 for br in main master; do for f in "arch/arm64/boot/dts/qcom/sm8250-xiaomi-thyme.dts" "arch/arm64/boot/dts/qcom/sm8250-xiaomi-thyme.dtsi" "arch/arm64/boot/dts/qcom/Makefile"; do echo "
... (共 390 字符，截断)
```
```text
### main arch/arm64/boot/dts/qcom/sm8250-xiaomi-thyme.dts
Couldn't find the requested file /arch/arm64/boot/dts/qcom/sm8250-xiaomi-thyme.dts in yuweiyuan8/linux-xiaomi-thyme-mainline.
### main arch/arm64/boot/dts/qcom/sm8250-xiaomi-thyme.dtsi
Couldn't find the requested file /arch/arm64/boot/dts/qcom/sm8250-xiaomi-thyme.dtsi in yuweiyuan8/linux-xiaomi-thyme-mainline.
### main arch/arm64/boot/dts/qcom/Makefile
Couldn't find the requested file /arch/arm64/boot/dts/qcom/Makefile in yuweiyuan8/linux-xiaomi-thyme-mainline.
### master arch/arm64/boot/dts/qcom/sm8250-xiaomi-thyme.dts
// SPDX-License-Identifier: BSD-3-Clause
/*
 * Copyright (c) 2020, The Linux Foundation. All rights reserved.
 */
### master arch/arm64/boot/dts/qcom/sm8250-xiaomi-thyme.dtsi
Couldn't find the requested file /arch/arm64/boot/dts/qcom/sm8250-xiaomi-thyme.dtsi in yuweiyuan8/linux-xiaomi-thyme-mainline.
### master arch/arm64/boot/dts/qcom/Makefile
# SPDX-License-Identifier: GPL-2.0
dtb-$(CONFIG_ARCH_QCOM)	+= apq8016-sbc.dtb
apq8016-sbc-d3-camera-mezzanine-dtbs	:= apq8016-sbc.dtb apq8016-sbc-d3-camera-mezzanine.dtb
... (共 1188 字符，截断)
```
```sh
$ export https_proxy=http://127.0.0.1:63193 http_proxy=http://127.0.0.1:63193 mkdir -p /d/s/thyme-ref && cd /d/s/thyme-ref curl -sL -m 30 "https://cdn.jsdelivr.net/gh/yuweiyuan8/linux-xiaomi-thyme-mainline@master/arch/arm64/boot/dts/qcom/sm8250-xiaomi-thyme.dts"
... (共 531 字符，截断)
```
```text
2030 thyme-ref.dts
// SPDX-License-Identifier: BSD-3-Clause
/*
 * Copyright (c) 2020, The Linux Foundation. All rights reserved.
 */
/dts-v1/;
#include <dt-bindings/regulator/qcom,rpmh-regulator.h>
#include <dt-bindings/sound/qcom,q6afe.h>
#include <dt-bindings/sound/qcom,q6asm.h>
#include <dt-bindings/gpio/gpio.h>
#include <dt-bindings/leds/common.h>
#include <dt-bindings/usb/pd.h>
#include "sm8250.dtsi"
#include "pm8150.dtsi"
#include "pm8150b.dtsi"
#include "pm8150l.dtsi"
#include "pm8009.dtsi"
/delete-node/ &adsp_mem;
/delete-node/ &cdsp_mem;
/delete-node/ &cdsp_secure_heap;
/delete-node/ &gpu_mem;
/delete-node/ &removed_mem;
/delete-node/ &slpi_mem;
/delete-node/ &spss_mem;
/delete-node/ &video_mem;
/delete-node/ &xbl_aop_mem;
/*
 * 下面这些上游 sm8250.dtsi 的保留区在 thyme 上全部落在 ABL 的 removed
 * 区内(0x80b00000-0x8b9fffff,见下面 removed_mem 的注释),而 thyme 把
 * removed_mem 扩到厂商真值 0xaf00000 之后就整个把它们盖住了,内核因此报
 *
 *   OF: reserved mem: OVERLAP DETECTED!
 *   memory@80b00000 (...) overlaps with memory@86200000 (...)
 *
 * (检测只比较排序后相邻两项,所以 7 个重叠只打印第 1 条。)
 *
 * 这几个区在 thyme 上都没有消费者,而且在 sm8250.dtsi 里本身就
... (共 2544 字符，截断)
```
```sh
$ cd /d/s/thyme-ref && grep -nE "model|qcom,msm-id|qcom,board-id|ramoops|pstore|stdout-path|logdump|chosen|removed_mem|memory@|earlycon|bootargs" thyme-ref.dts | head -50
```
```text
24:/delete-node/ &removed_mem;
32: * 区内(0x80b00000-0x8b9fffff,见下面 removed_mem 的注释),而 thyme 把
33: * removed_mem 扩到厂商真值 0xaf00000 之后就整个把它们盖住了,内核因此报
36: *   memory@80b00000 (...) overlaps with memory@86200000 (...)
46: * removed_mem 整块标成 nomap 了。
62:	model = "Xiaomi Mi 10S (thyme)";
67:	qcom,msm-id = <0x164 0x20001>;
68:	qcom,board-id = <0x2d 0>; /* board-id 45 */
74:	chosen {
75:		stdout-path = "serial0:115200n8";
155:	chosen {
159:		// stdout-path = "serial0:115200n8";
160:		// stdout-path = "display0";
161:		bootargs = "root=/dev/sda38 rw rootwait";
448:		xbl_aop_mem: memory@80600000 {
453:		xbl_uefi_log: memory@80880000 {
465:		removed_mem: memory@80b00000 {
476:		gpu_mem: memory@8c41a000 {
483:		 * 继承来的上游地址 0x86e00000 落在 removed_mem 里,而 iris 驱动是
489:		video_mem: memory@8ca00000 {
497:		 * 上游地址 0x87800000 落在 removed_mem (0x80b00000-0x8b9fffff)
519:		cdsp_mem: memory@8d400000 {
524:		slpi_mem: memory@8e800000 {
529:		adsp_mem: memory@91700000 {
542:		spss_mem: memory@93c00000 {
547:		cdsp_secure_heap: memory@93d00000 {
552:		dfps_data_region: memory@9e300000 {
557:		disp_rdump_region
... (共 1619 字符，截断)
```
```sh
$ export https_proxy=http://127.0.0.1:63193 http_proxy=http://127.0.0.1:63193; cd /d/s/thyme-ref && curl -sL -m 30 "https://cdn.jsdelivr.net/gh/yuweiyuan8/linux-xiaomi-thyme-mainline@master/arch/arm64/boot/dts/qcom/sm8250-xiaomi-thyme-logdump.dts" -o logdump.dts
... (共 307 字符，截断)
```
```text
47 logdump.dts
// SPDX-License-Identifier: BSD-3-Clause
/*
 * Rescue / log-dump variant for the Xiaomi Mi 10S (thyme) stage-2 test.
 *
 * Same kernel, display stack fully OFF (alpha-1.0 stage-1 state): the
 * bootloader splash keeps running via simple-framebuffer, fbcon shows
 * the boot log, and the initramfs init dumps the pstore records of the
 * PREVIOUS (crashed) boot to the screen.
 *
 * Use: after a failed display-test boot ends in a watchdog reset, hold
 * vol-down to re-enter fastboot (do NOT let Android boot - it would
 * reuse the ramoops RAM), then `fastboot boot` this image and
 * photograph the log.
 */
#include "sm8250-xiaomi-thyme.dts"
/ {
	model = "Xiaomi Mi 10S (thyme) - logdump";
};
&dispcc		{ status = "disabled"; };
&mdss		{ status = "disabled"; };
&mdss_dsi0	{ status = "disabled"; };
&mdss_dsi0_phy	{ status = "disabled"; };
&apps_smmu	{ status = "disabled"; };
/*
 * The whole point of this image is to show the previous boot's log on the
 * screen, but with the display stack disabled nothing claims the rails the
 * (still running) bootloader scanout needs: panel V
... (共 1898 字符，截断)
```
```sh
$ cd /d/s/thyme-ref && sed -n '60,200p' thyme-ref.dts
```
```text
/ {
	model = "Xiaomi Mi 10S (thyme)";
	compatible = "xiaomi,thyme", "qcom,sm8250";
	chassis-type = "handset";
	/* Required for the bootloader (ABL) to select this DTB. */
	qcom,msm-id = <0x164 0x20001>;
	qcom,board-id = <0x2d 0>; /* board-id 45 */
	aliases {
		serial0 = &uart2;
	};
	chosen {
		stdout-path = "serial0:115200n8";
		#address-cells = <2>;
		#size-cells = <2>;
		ranges;
		/*
		 * Continuous splash framebuffer left by the bootloader
		 * (cont_splash_region@9c000000 in the stock DTB).
		 * 1080x2340 XRGB8888.
		 *
		 * NOTE: if the screen stays black on the device, verify the
		 * framebuffer address/stride and adjust this node, then
		 * rebuild the DTB.
		 */
		framebuffer: framebuffer@9c000000 {
			compatible = "simple-framebuffer";
			reg = <0x0 0x9c000000 0x0 0x2300000>;
			width = <1080>;
			height = <2340>;
			stride = <(1080 * 4)>;
			format = "a8r8g8b8";
		};
	};
	memory {
		ddr_device_type = <0x08>;
		device_type = "memory";
		#address-cells = <2>;
		#size-cells = <2>;
		reg = 	<0x0 0x80000000 0x0 0x3b800000>,
				<0x1 0x80000000 0x1 0x0>,
				<0x0 0xc0000000 0x0 
... (共 3883 字符，截断)
```
```sh
$ cd /d/s/thyme-ref && sed -n '590,660p' thyme-ref.dts
```
```text
};
		cont_splash_mem: memory@9c000000 {
			reg = <0x0 0x9c000000 0x0 0x2300000>;
			no-map;
		};
		ramoops@b0000000 {
			compatible = "ramoops";
			/*
			 * 0xb0000000 is where the stock MIUI and TWRP kernels
			 * actually attach ramoops, via Xiaomi's downstream
			 * "ramoops_memreserve=4M" cmdline mechanism
			 * (msm_reserve_ramoops_memory, console-only layout,
			 * record_size=0). The devicetree node at 0xA9800000 in
			 * the stock DT loses the pstore-backend race and never
			 * takes effect — do not "align" to it. Keeping this
			 * address means a warm reboot into TWRP (preferred, no
			 * log-scrubbing services) or MIUI exposes this kernel's
			 * console log in /sys/fs/pstore. Console zone must stay
			 * at offset 0 (record-size = 0) to match downstream.
			 */
			reg = <0x0 0xb0000000 0x0 0x400000>;
			record-size = <0>;
			console-size = <0x200000>;
			ftrace-size = <0x100000>;
			pmsg-size = <0x100000>;
			ecc-size = <0>;
		};
	};
};
&pm8150b_vbus {
	regulator-min-microamp = <500000>;
	regulator-max-microamp = <3000000>;
	status = "okay";
};
/* SMB5 charger + FG-GEN4 
... (共 2050 字符，截断)
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/build" && for s in simple-framebuffer ramoops pstore gserial ttyGS0 xiaomi,j2-38-0c-0a goodix dwc3 sm8250 "Xiaomi Mi 10S" "qcom,sm8250"; do printf "%-22s : %s\n" "$s" "$(strings -a Image-vhe |
... (共 284 字符，截断)
```
```text
simple-framebuffer     : 1
ramoops                : 39
pstore                 : 35
gserial                : 10
ttyGS0                 : 0
xiaomi,j2-38-0c-0a     : 0
goodix                 : 0
dwc3                   : 476
sm8250                 : 34
Xiaomi Mi 10S          : 0
qcom,sm8250            : 26
[exit code: 0]
```
```sh
$ cd /d/s/thyme-ref && grep -nE "^&(mdss|mdss_dsi0|panel|tlmm|usb_1|ufs|gpu|dispcc)|goodix|touchscreen@|j2-|panel@|xiaomi,j2|status = \"okay\"" thyme-ref.dts | sed -n '1,80p'
```
```text
113:		status = "okay";
425:		status = "okay";
438:		status = "okay";
625:	status = "okay";
631:	status = "okay";
636:	status = "okay";
659:	status = "okay";
663:	status = "okay";
668:	status = "okay";
678:// 	status = "okay";
1009:	status = "okay";
1022:	status = "okay";
1027:	status = "okay";
1030:&gpu {
1031:	status = "okay";
1040:	status = "okay";
1044:		status = "okay";
1060:	status = "okay";
1062:	status = "okay";
1075:	status = "okay";
1080:		status = "okay";
1100:		status = "okay";
1121:	status = "okay";
1136:	status = "okay";
1140:		status = "okay";
1170:&mdss {
1171:	status = "okay";
1174:&mdss_dp {
1175:	status = "okay";
1178:&mdss_dp_out {
1183:&mdss_dsi0_out {
1188:&mdss_dsi0_phy {
1190:	status = "okay";
1193:&mdss_dsi0 {
1195:	status = "okay";
1197:	display_panel: panel@0 {
1199:		/* generated driver: panel-j2-mp-42-02-0b-dsc.c (j2s 42 02 0b) */
1214:		status = "okay";
1233:	status = "okay";
1239:	status = "okay";
1260:	status = "okay";
1268:	status = "okay";
1295:	status = "okay";
1336:	status = "okay";
1347:	status = "okay";
1395:	status = "okay";
1438:	status = "okay"
... (共 1780 字符，截断)
```
```sh
$ cd /d/s/thyme-ref && sed -n '1188,1235p' thyme-ref.dts
```
```text
&mdss_dsi0_phy {
	vdds-supply = <&vreg_l5a_0p875>;
	status = "okay";
};
&mdss_dsi0 {
	vdda-supply = <&vreg_l9a_1p2>;
	status = "okay";
	display_panel: panel@0 {
		reg = <0>;
		/* generated driver: panel-j2-mp-42-02-0b-dsc.c (j2s 42 02 0b) */
		compatible = "mdss,j2s-mp-42-02-0b-dsc";
		/* vendor DSI bit-clock rate (682 MHz); needed to keep the
		 * command-mode DDIC at its selected 60/90 Hz refresh instead
		 * of the generic DSC compression-adjusted rate.
		 */
		qcom,mdss-dsi-panel-clockrate = <0x28a67e80>;
		vddio-supply = <&vreg_l14a_1p8>;
		vci-supply = <&vreg_l2a_3p1>;
		reset-gpios = <&tlmm 12 GPIO_ACTIVE_LOW>;
		disprate-gpios = <&tlmm 50 GPIO_ACTIVE_HIGH>;
		pinctrl-names = "default";
		pinctrl-0 = <&panel_default>, <&te_default>;
		status = "okay";
		ports {
			#address-cells = <1>;
			#size-cells = <0>;
			port@0 {
				reg = <0>;
				panel_in_0: endpoint {
					remote-endpoint = <&mdss_dsi0_out>;
				};
			};
		};
	};
};
&pcie0 {
	status = "okay";
};
[exit code: 0]
```
```sh
$ export https_proxy=http://127.0.0.1:63193 http_proxy=http://127.0.0.1:63193 cd /d/s/thyme-ref for f in "drivers/gpu/drm/panel/panel-xiaomi-j2.c" "drivers/gpu/drm/panel/Kconfig" ; do echo "### $f"; curl -sL -m 25 "https://cdn.jsdelivr.net/gh/yuweiyuan8/linux-xi
... (共 418 字符，截断)
```
```text
### drivers/gpu/drm/panel/panel-xiaomi-j2.c
Couldn't find the requested file /drivers/gpu/drm/panel/panel-xiaomi-j2.c in yuweiyuan8/linux-xiaomi-thyme-mainline.116 panel-xiaomi-j2.c.dl
### drivers/gpu/drm/panel/Kconfig
# SPDX-License-Identifier: GPL-2.0-only
config DRM_PANEL
	bool
45311 Kconfig.dl
	  video mode panel found in Xiaomi Redmi Note 7 smartphones.
	  video mode panel. Mainly found on Xiaomi Poco F1 mobile phone.
	  command mode panel as found in Xiaomi 10.
	  DSI command mode panel as found in Xiaomi Mi 5 Devices.
	  Boe panels used in Xiaomi Mi Pad 5 and 5 Pro tablets.
	  Tianma panels used in a few Xiaomi Poco F1 mobile phones.
	    in the Xiaomi Mi A3 smartphone (xiaomi-laurel).
config DRM_PANEL_XIAOMI_THYME_42020B
	tristate "Xiaomi thyme (Mi 10S) Samsung 42 02 0b DSC cmd-mode panel"
	  found in the Xiaomi Mi 10S (thyme) smartphone.
[exit code: 0]
```
```sh
$ export https_proxy=http://127.0.0.1:63193 http_proxy=http://127.0.0.1:63193 cd /d/s/thyme-ref grep -n -A6 "DRM_PANEL_XIAOMI_THYME_42020B" Kconfig.dl | head -20 curl -sL -m 25 "https://cdn.jsdelivr.net/gh/yuweiyuan8/linux-xiaomi-thyme-mainline@master/drivers/gp
... (共 332 字符，截断)
```
```text
1216:config DRM_PANEL_XIAOMI_THYME_42020B
1217-	tristate "Xiaomi thyme (Mi 10S) Samsung 42 02 0b DSC cmd-mode panel"
1218-	depends on OF
1219-	depends on DRM_MIPI_DSI
1220-	depends on BACKLIGHT_CLASS_DEVICE
1221-	select DRM_DISPLAY_DSC_HELPER
1222-	select DRM_DISPLAY_HELPER
14:obj-$(CONFIG_DRM_PANEL_CSOT_MP42020B) += panel-j2-mp-42-02-0b-dsc.o
126:obj-$(CONFIG_DRM_PANEL_XIAOMI_THYME_42020B) += panel-xiaomi-thyme-42020b.o
[exit code: 0]
```
```sh
$ export https_proxy=http://127.0.0.1:63193 http_proxy=http://127.0.0.1:63193 cd /d/s/thyme-ref for f in drivers/gpu/drm/panel/panel-xiaomi-thyme-42020b.c drivers/gpu/drm/panel/panel-j2-mp-42-02-0b-dsc.c; do n=$(basename $f); curl -sL -m 40 "https://cdn.jsdelivr
... (共 380 字符，截断)
```
```text
### panel-xiaomi-thyme-42020b.c 13522 bytes
// SPDX-License-Identifier: GPL-2.0-only
/*
 * Author: Jesper2333 | https://github.com/Jesper2333 | @Jesper2333 | jesper@hyjon.cn
 *
 * DRM panel driver for the Xiaomi thyme (Mi 10S, SM8250) Samsung
 * "42 02 0b" DSI command-mode panel (J1U series, DSC 1.1).
 *
 * Ported from the stock 4.19 vendor DTSI
 * (dsi-panel-j1u-42-02-0b-dsc-cmd.dtsi):
 *   - 1080x2340, DSI cmd mode, 4 lanes, burst mode
 *   - DSC 1.1: slice 12x540, 2 slices/pkt, 8 bpc, 8 bpp, block-pred
 *   - 60 Hz / 90 Hz modes
### panel-j2-mp-42-02-0b-dsc.c 16576 bytes
// SPDX-License-Identifier: GPL-2.0-only
// Copyright (c) 2026 FIXME
// Generated with linux-mdss-dsi-panel-driver-generator from vendor device tree:
//   Copyright (c) 2013, The Linux Foundation. All rights reserved. (FIXME)
#include <linux/backlight.h>
#include <linux/delay.h>
#include <linux/gpio/consumer.h>
#include <linux/mod_devicetable.h>
#include <linux/module.h>
#include <linux/mutex.h>
#include <linux/regulator/consumer.h>
[exit code: 0]
```
```sh
$ export https_proxy=http://127.0.0.1:63193 http_proxy=http://127.0.0.1:63193 cd /d/s/thyme-ref curl -sL -m 30 "https://cdn.jsdelivr.net/gh/yuweiyuan8/linux-xiaomi-thyme-mainline@master/drivers/input/touchscreen/Kconfig" -o ts-Kconfig.dl grep -in "9889\|9886\|go
... (共 507 字符，截断)
```
```text
395:config TOUCHSCREEN_GOODIX
396:	tristate "Goodix I2C touchscreen"
400:	  Say Y here if you have the Goodix touchscreen (such as one
408:	  module will be called goodix.
410:config TOUCHSCREEN_GOODIX_BERLIN_CORE
413:config TOUCHSCREEN_GOODIX_BERLIN_I2C
414:	tristate "Goodix Berlin I2C touchscreen"
417:	select TOUCHSCREEN_GOODIX_BERLIN_CORE
419:	  Say Y here if you have a Goodix Berlin IC connected to
425:	  module will be called goodix_berlin_i2c.
427:config TOUCHSCREEN_GOODIX_BERLIN_SPI
428:	tristate "Goodix Berlin SPI touchscreen"
431:	select TOUCHSCREEN_GOODIX_BERLIN_CORE
433:	  Say Y here if you have a Goodix Berlin IC connected to
439:	  module will be called goodix_berlin_spi.
=== Makefile touch ===
9:goodix_ts-y := goodix.o goodix_fwupload.o
47:obj-$(CONFIG_TOUCHSCREEN_GOODIX)	+= goodix_ts.o
48:obj-$(CONFIG_TOUCHSCREEN_GOODIX_BERLIN_CORE)	+= goodix_berlin_core.o
49:obj-$(CONFIG_TOUCHSCREEN_GOODIX_BERLIN_I2C)	+= goodix_berlin_i2c.o
50:obj-$(CONFIG_TOUCHSCREEN_GOODIX_BERLIN_SPI)	+= goodix_berlin_spi.o
[exit code: 0]
```
```sh
$ cd /d/s/thyme-ref && grep -n -i -B3 -A18 "touchscreen@\|gt9889\|goodix" thyme-ref.dts | head -60
```
```text
(no output)
[exit code: 0]
```
```sh
$ export https_proxy=http://127.0.0.1:63193 http_proxy=http://127.0.0.1:63193; curl -s -m 20 "https://api.github.com/repos/yuweiyuan8/linux-xiaomi-thyme-mainline/commits?per_page=10" | head -60
```
```text
{"message":"API rate limit exceeded for 80.174.118.78. (But here's the good news: Authenticated requests get a higher rate limit. Check out the documentation for more details.)","documentation_url":"https://docs.github.com/rest/overview/resources-in-the-rest-api#rate-limiting"}
[exit code: 0]
```
```sh
$ powershell -NoProfile -Command "Get-PnpDevice -PresentOnly | Where-Object { \$_.FriendlyName -match 'Android|ADB|Fastboot|Qualcomm|QUSB|Xiaomi|MI ' } | Select-Object Status,Class,FriendlyName,InstanceId | Format-Table -AutoSize | Out-String -Width 200" 2>&1 | 
... (共 268 字符，截断)
```
```text
Status Class                 FriendlyName                            InstanceId                                   
------ -----                 ------------                            ----------                                   
OK     AndroidUsbDeviceClass Android ADB Interface                   USB\VID_18D1&PID_D00D\461C1F3F               
OK     SoftwareComponent     Intel(R) Management Engine WMI Provider SWD\DRIVERENUM\OEM_WMI_COMPONENT&4&2CCF120C&0
[exit code: 0]
```
```sh
$ ls -d /c/Users/<user>/Downloads/*platform* /c/Users/<user>/Downloads/*adb* /c/adb /c/platform-tools /d/s/*platform* /d/s/*adb* /d/s/*fastboot* 2>/dev/null; find /d/s -maxdepth 3 -iname "fastboot.exe" -o -maxdepth 3 -iname "adb.exe" 2>/dev/null | head
```
```text
D:/s/99-adb-proxy.sh
D:/s/adb_probe.ps1
D:/s/platform-tools.zip
D:/s/platform-tools
D:/s/platform-tools/adb.exe
D:/s/platform-tools/fastboot.exe
D:/s/platform-tools/platform-tools/adb.exe
D:/s/platform-tools/platform-tools/fastboot.exe
[exit code: 0]
```
```sh
$ cd /d/s/platform-tools && ./adb.exe kill-server 2>&1; sleep 1; ./adb.exe start-server 2>&1; sleep 2; ./adb.exe devices -l 2>&1; echo "=== fastboot ==="; ./fastboot.exe devices 2>&1
```
```text
* daemon not running; starting now at tcp:5037
* daemon started successfully
List of devices attached
=== fastboot ===
461c1f3f	 fastboot
[still running after 120000ms; moved to background job bash-7559159d34f84faa ("重启 adb 服务再探测")]
Collect output with job_output, or stop the command with job_kill. job_kill terminates the whole process tree, including daemons this command started and left attached to it (an adb server, a dev-server watcher); stop such daemons on their own channel first, or start them detached, so a job kill cannot reach them. Daemon-like or long-lived work belongs in run_in_background from the start.
```
```sh
$ cd /d/s/platform-tools && timeout 40 ./fastboot.exe getvar all 2>&1 | head -70
```
```text
(bootloader) crc:1
(bootloader) DP:0xFF
(bootloader) token:***
(bootloader) cpuid:0x91a65943
(bootloader) parallel-download-flash:yes
(bootloader) anti:1
(bootloader) hw-revision:20001
(bootloader) unlocked:yes
(bootloader) off-mode-charge:0
(bootloader) charger-screen-enabled:0
(bootloader) battery-soc-ok:yes
(bootloader) battery-voltage:4377
(bootloader) version-baseband:
(bootloader) version-bootloader:
(bootloader) erase-block-size: 0x1000
(bootloader) logical-block-size: 0x1000
(bootloader) variant:SM8 UFS
(bootloader) partition-type:mdm1m9kefsc:raw
(bootloader) partition-size:mdm1m9kefsc: 0x100000
(bootloader) partition-type:mdm1m9kefs2:raw
(bootloader) partition-size:mdm1m9kefs2: 0x800000
(bootloader) partition-type:mdm1m9kefs1:raw
(bootloader) partition-size:mdm1m9kefs1: 0x800000
(bootloader) partition-type:mdm1m9kefs3:raw
(bootloader) partition-size:mdm1m9kefs3: 0x800000
(bootloader) partition-type:bk51:raw
(bootloader) partition-size:bk51: 0xC0000
(bootloader) partition-type:fsc:raw
(bootloader) partition-size:fsc: 0x20000
(bootloader) partition-type:fsg:raw
(bootloader) pa
... (共 2804 字符，截断)
```
```sh
$ cd /d/s/platform-tools && timeout 30 ./fastboot.exe getvar current-slot 2>&1; timeout 30 ./fastboot.exe getvar slot-count 2>&1; timeout 30 ./fastboot.exe getvar partition-size:boot_a 2>&1; timeout 30 ./fastboot.exe getvar partition-size:vendor_boot_a 2>&1; tim
... (共 419 字符，截断)
```
```text
current-slot: a
Finished. Total time: 0.003s
slot-count: 2
Finished. Total time: 0.003s
partition-size:boot_a:  0xC000000
Finished. Total time: 0.003s
partition-size:vendor_boot_a:  0x6000000
Finished. Total time: 0.003s
partition-size:dtbo_a:  0x2000000
Finished. Total time: 0.003s
hw-revision: 20001
Finished. Total time: 0.002s
is-userspace: no
Finished. Total time: 0.003s
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && timeout 120 /d/s/platform-tools/fastboot.exe boot build/boot-vhe.img 2>&1 | tail -20; echo "rc=$?"
```
```text
Sending 'boot.img' (196608 KB)                     OKAY [  4.681s]
Booting                                            OKAY [  0.223s]
Finished. Total time: 5.175s
rc=0
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && python - <<'EOF' import sys,struct sys.path.insert(0,'tools') from dtb_ids import parse_fdt n=parse_fdt('build/thyme-v6.dtb') print('root keys',sorted(n.get('/',{}).keys())) print('chosen'
... (共 761 字符，截断)
```
```text
root keys ['#address-cells', '#size-cells', 'chassis-type', 'compatible', 'interrupt-parent', 'model', 'qcom,board-id', 'qcom,msm-id']
chosen {'stdout-path': b'serial0:115200n8\x00'}
has simple-framebuffer node: False
has ramoops: True
reserved-memory children: ['/reserved-memory/memory@80000000', '/reserved-memory/memory@80700000', '/reserved-memory/memory@80860000', '/reserved-memory/memory@80900000', '/reserved-memory/memory@80b00000', '/reserved-memory/memory@86200000', '/reserved-memory/memory@86700000', '/reserved-memory/memory@86800000', '/reserved-memory/memory@86810000', '/reserved-memory/memory@8681a000', '/reserved-memory/memory@86900000', '/reserved-memory/memory@86e00000']
memory nodes: ['/memory@80000000']
mdss status: b'disabled\x00'
=== dtbo-empty ===
0000000 d7 b7 ab 1e 00 00 00 20 00 00 00 20 00 00 00 20
0000016 00 00 00 00 00 00 00 20 00 00 10 00 00 00 00 00
0000032
-rwxrwxrwx 1 <user>s None     4096 Dec 12 21:51 build/dtbo-empty.img
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/build" && for s in fbcon "frame buffer device" "Console: switching" "simpledrm" "simple-framebuffer" "pstore" "EFI" ; do printf "%-24s : %s\n" "$s" "$(strings -a Image-vhe | grep -c -- "$s")";
... (共 371 字符，截断)
```
```text
fbcon                    : 11
frame buffer device      : 1
Console: switching       : 1
simpledrm                : 0
simple-framebuffer       : 1
pstore                   : 35
EFI                      : 6
=== 有没有 CONFIG 痕迹 ===
IKCFG_ST
IKCFG_ED
3%s: enable CONFIG_FB_BIG_ENDIAN to support this framebuffer
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/build" && python - <<'EOF' import zlib,re d=open('Image-vhe','rb').read() i=d.find(b'IKCFG_ST') print('IKCFG_ST at',i) blob=d[i+8:] cfg=zlib.decompress(blob[i and 0:], 16+zlib.MAX_WBITS) open(
... (共 1174 字符，截断)
```
```text
IKCFG_ST at 18324560
[stderr]
Traceback (most recent call last):
  File "<stdin>", line 7, in <module>
FileNotFoundError: [Errno 2] No such file or directory: '/d/s/thyme-ref/config-vhe.txt'
[EXIT_CODE; effects: unknown; retry: after-input-change] Inspect the exit code and output, then correct the command or its inputs before retrying. Prior side effects may remain.
[exit code: 1]
```
*(exit code 1)*
```sh
$ ls -la /d/s/thyme-ref 2>&1 | head; echo "---"; ls -d /d/s/thyme* 2>&1
```
```text
total 467
drwxrwxrwx 1 <user>s None   4096 Dec 13 00:39 .
drwxrwxrwx 1 <user>s None 262144 Dec 13 00:42 ..
-rwxrwxrwx 1 <user>s None  45311 Dec 13 00:39 Kconfig.dl
-rwxrwxrwx 1 <user>s None   9468 Dec 13 00:39 MK.dl
-rwxrwxrwx 1 <user>s None   1874 Dec 13 00:39 logdump.dts
-rwxrwxrwx 1 <user>s None  16576 Dec 13 00:39 panel-j2-mp-42-02-0b-dsc.c
-rwxrwxrwx 1 <user>s None    116 Dec 13 00:39 panel-xiaomi-j2.c.dl
-rwxrwxrwx 1 <user>s None  13522 Dec 13 00:39 panel-xiaomi-thyme-42020b.c
-rwxrwxrwx 1 <user>s None  25987 Dec 13 00:38 qcom-Makefile
---
D:/s/thyme-ref
[exit code: 0]
```
```sh
$ export https_proxy=http://127.0.0.1:63193 http_proxy=http://127.0.0.1:63193 P="C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/ref" mkdir -p "$P" && cd "$P" B="https://cdn.jsdelivr.net/gh/yuweiyuan8/linux-xiaomi-thyme-mainline@master" for f in 
... (共 619 字符，截断)
```
```text
sm8250-xiaomi-thyme.dts 47905
sm8250-xiaomi-thyme-logdump.dts 1874
panel-xiaomi-thyme-42020b.c 13522
panel-j2-mp-42-02-0b-dsc.c 16576
Kconfig 45311
Makefile 9468
total 143
drwxrwxrwx 1 <user>s None  4096 Dec 13 00:43 .
drwxrwxrwx 1 <user>s None  4096 Dec 13 00:43 ..
-rwxrwxrwx 1 <user>s None 45311 Dec 13 00:43 Kconfig
-rwxrwxrwx 1 <user>s None  9468 Dec 13 00:43 Makefile
-rwxrwxrwx 1 <user>s None 16576 Dec 13 00:43 panel-j2-mp-42-02-0b-dsc.c
-rwxrwxrwx 1 <user>s None 13522 Dec 13 00:43 panel-xiaomi-thyme-42020b.c
-rwxrwxrwx 1 <user>s None  1874 Dec 13 00:43 sm8250-xiaomi-thyme-logdump.dts
-rwxrwxrwx 1 <user>s None 47905 Dec 13 00:43 sm8250-xiaomi-thyme.dts
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && python - <<'EOF' import zlib d=open('build/Image-vhe','rb').read() i=d.find(b'IKCFG_ST') cfg=zlib.decompress(d[i+8:], 16+zlib.MAX_WBITS) open('ref/config-vhe.txt','wb').write(cfg) txt=cfg.
... (共 1063 字符，截断)
```
```text
CONFIG_FB_SIMPLE                 # CONFIG_FB_SIMPLE is not set
CONFIG_DRM_SIMPLEDRM             # CONFIG_DRM_SIMPLEDRM is not set
CONFIG_FB                        CONFIG_FB=y
CONFIG_FRAMEBUFFER_CONSOLE       CONFIG_FRAMEBUFFER_CONSOLE=y
CONFIG_PSTORE                    CONFIG_PSTORE=y
CONFIG_PSTORE_RAM                CONFIG_PSTORE_RAM=y
CONFIG_PSTORE_CONSOLE            CONFIG_PSTORE_CONSOLE=y
CONFIG_PSTORE_DEFAULT_KMSG_BYTES CONFIG_PSTORE_DEFAULT_KMSG_BYTES=10240
CONFIG_DRM_PANEL_XIAOMI          <absent>
CONFIG_DRM_MSM                   CONFIG_DRM_MSM=m
CONFIG_DRM                       CONFIG_DRM=m
CONFIG_USB_G_SERIAL              CONFIG_USB_G_SERIAL=y
CONFIG_USB_CONFIGFS              CONFIG_USB_CONFIGFS=y
CONFIG_USB_DWC3                  CONFIG_USB_DWC3=y
CONFIG_PHY_QCOM                  <absent>
CONFIG_ARM64_VHE                 <absent>
CONFIG_SERIAL_MSM_GENI           <absent>
CONFIG_SERIAL_EARLYCON           CONFIG_SERIAL_EARLYCON=y
CONFIG_ARM_SMMU                  CONFIG_ARM_SMMU=y
CONFIG_SCSI_UFSHCD               CONFIG_SCSI_UFSHCD=y
CONFIG_PINCTRL_SM8250            CONFIG_PINC
... (共 1486 字符，截断)
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && python - <<'EOF' txt=open('ref/config-vhe.txt').read() lines=[l for l in txt.splitlines() if l.startswith('CONFIG_') or l.startswith('# CONFIG')] print('config lines',len(lines),'bytes',le
... (共 451 字符，截断)
```
```text
config lines 9507 bytes 311609
-- GENI: ['CONFIG_SERIAL_QCOM_GENI=y', 'CONFIG_SERIAL_QCOM_GENI_CONSOLE=y', 'CONFIG_SERIAL_QCOM_GENI_UART_PORTS=8', 'CONFIG_I2C_QCOM_GENI=m', 'CONFIG_SPI_QCOM_GENI=m', 'CONFIG_QCOM_GENI_SE=y']
-- ARM64_VHE: []
-- BRIDGE: ['CONFIG_BRIDGE_NETFILTER=m', 'CONFIG_NETFILTER_FAMILY_BRIDGE=y', '# CONFIG_NF_CONNTRACK_BRIDGE is not set', '# CONFIG_BRIDGE_NF_EBTABLES is not set', 'CONFIG_BRIDGE=m', 'CONFIG_BRIDGE_IGMP_SNOOPING=y']
-- VT: ['# CONFIG_NET_IPVTI is not set', '# CONFIG_IPV6_VTI is not set', 'CONFIG_DEVTMPFS=y', 'CONFIG_DEVTMPFS_MOUNT=y', '# CONFIG_DEVTMPFS_SAFE is not set', 'CONFIG_MACVTAP=m']
-- DUMMY_CONSOLE: ['CONFIG_DUMMY_CONSOLE=y', 'CONFIG_DUMMY_CONSOLE_COLUMNS=80', 'CONFIG_DUMMY_CONSOLE_ROWS=25']
-- SERIAL_QCOM: ['CONFIG_SERIAL_QCOM_GENI=y', 'CONFIG_SERIAL_QCOM_GENI_CONSOLE=y', 'CONFIG_SERIAL_QCOM_GENI_UART_PORTS=8']
-- MSM_GENI: []
-- RPMH: ['CONFIG_REGULATOR_QCOM_RPMH=y', 'CONFIG_QCOM_CLK_RPMH=y', 'CONFIG_QCOM_RPMH=y', 'CONFIG_QCOM_RPMHPD=y', 'CONFIG_INTERCONNECT_QCOM_RPMH_POSSIBLE=y', 'CONFIG_INTERCONNECT_QCOM_RPMH=y']
-- CLK_QCOM: ['CONFIG_C
... (共 1363 字符，截断)
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && python - <<'EOF' import sys,struct sys.path.insert(0,'tools') from dtb_ids import parse_fdt n=parse_fdt('build/thyme-v6.dtb') for p,v in n.items(): if 'ramoops' in p or 'pstore' in p: prin
... (共 349 字符，截断)
```
```text
/reserved-memory/ramoops@27f000000 {'compatible': '72616d6f6f707300', 'reg': '000000027f0000000000000000100000', 'record-size': '00040000', 'console-size': '00080000', 'ftrace-size': '00000000', 'pmsg-size': '00000000', 'ecc-size': '00000000'}
[exit code: 0]
```
```sh
$ {"files": [{"path": "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/ref/sm8250-xiaomi-thyme.dts", "description": "同机型同 SoC 的完整主线 dts（2030 行，含 cont_splash framebuffer、ramoops、me
```
```text
Presented C:\Users\<user>\Doubao\chats\2026-12-12\new-chat\thyme-mainline\ref\sm8250-xiaomi-thyme.dts
Presented C:\Users\<user>\Doubao\chats\2026-12-12\new-chat\thyme-mainline\ref\sm8250-xiaomi-thyme-logdump.dts
```


## 轮次 2 · 12-13 00:47:28

```sh
$ cd /d/s/platform-tools && timeout 15 ./fastboot.exe devices 2>&1; echo "--- adb ---"; timeout 15 ./adb.exe devices 2>&1 | head -5; echo "--- wsl ---"; wsl.exe -l -q 2>&1 | tr -d '\0' | head -5; echo "--- docker ---"; which docker docker.exe 2>&1; echo "--- cla
... (共 312 字符，截断)
```
```text
461c1f3f	 fastboot
--- adb ---
List of devices attached
--- wsl ---
--- docker ---
--- clang/gcc ---
[EXIT_CODE; effects: unknown; retry: after-input-change] Inspect the exit code and output, then correct the command or its inputs before retrying. Prior side effects may remain.
[exit code: 1]
```
*(exit code 1)*
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && python - <<'EOF' import sys,struct sys.path.insert(0,'tools') from dtb_ids import parse_fdt n=parse_fdt('build/thyme-v6.dtb') def u32(v): return struct.unpack('>%dI'%(len(v)//4), v) region
... (共 918 字符，截断)
```
```text
�������� 19
  0x80000000-0x80600000 nomap /reserved-memory/memory@80000000
  0x80700000-0x80860000 nomap /reserved-memory/memory@80700000
  0x80860000-0x80880000 nomap /reserved-memory/memory@80860000
  0x80900000-0x80B00000 nomap /reserved-memory/memory@80900000
  0x80B00000-0x85E00000 nomap /reserved-memory/memory@80b00000
  0x86200000-0x86700000 nomap /reserved-memory/memory@86200000
  0x86700000-0x86800000 nomap /reserved-memory/memory@86700000
  0x86800000-0x86810000 nomap /reserved-memory/memory@86800000
  0x86810000-0x8681A000 nomap /reserved-memory/memory@86810000
  0x8681A000-0x8681C000 nomap /reserved-memory/memory@8681a000
  0x86900000-0x86E00000 nomap /reserved-memory/memory@86900000
  0x86E00000-0x87300000 nomap /reserved-memory/memory@86e00000
  0x87300000-0x87800000 nomap /reserved-memory/memory@87300000
  0x87800000-0x88C00000 nomap /reserved-memory/memory@87800000
  0x88C00000-0x8A100000 nomap /reserved-memory/memory@88c00000
  0x8A100000-0x8BE00000 nomap /reserved-memory/memory@8a100000
  0x8BE00000-0x8BF00000 nomap /reserved-memory/memory@8be00000
  0x8BF00000-0x90
... (共 1311 字符，截断)
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && sed -n '1,80p' tools/fdt_edit.py
```
```text
#!/usr/bin/env python3
"""Minimal FDT (dtb) parse / edit / re-serialize tool.
Usage:
    python fdt_edit.py dump  <dtb> [path]
    python fdt_edit.py patch_usb <in.dtb> <out.dtb>
"""
import struct
import sys
MAGIC = 0xd00DFEED
class Node:
    __slots__ = ("name", "props", "children")
    def __init__(self, name):
        self.name = name
        self.props = []          # list of [name, value(bytes)]
        self.children = []
    def get(self, n):
        for k, v in self.props:
            if k == n:
                return v
        return None
    def set(self, n, v):
        for kv in self.props:
            if kv[0] == n:
                kv[1] = v
                return
        self.props.append([n, v])
    def delete(self, n):
        self.props = [kv for kv in self.props if kv[0] != n]
    def child(self, name):
        for c in self.children:
            if c.name == name:
                return c
        return None
    def path_child(self, path):
        node = self
        for part in [p for p in path.split("/") if p]:
            node = node.child(part)
            if nod
... (共 2049 字符，截断)
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && python - <<'EOF' import gzip for f in ['build/initramfs-v4.cpio.gz','build/initramfs-diag.cpio.gz']: try: d=gzip.open(f,'rb').read() except Exception as e: print(f,'ERR',e); continue print
... (共 623 字符，截断)
```
```text
=== build/initramfs-v4.cpio.gz 1120768
   . 0
   bin 0
   bin/busybox 1116400
   init 3581
=== build/initramfs-diag.cpio.gz 1117628
   . 0
   bin 0
   bin/busybox 1116400
   init 634
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && python - <<'EOF' import gzip,os os.makedirs('build/x',exist_ok=True) for f in ['build/initramfs-v4.cpio.gz']: d=gzip.open(f,'rb').read() pos=0 while pos<len(d) and d[pos:pos+6] in (b'07070
... (共 804 字符，截断)
```
```text
busybox 1116400 b'\x00\x00\x7fE'
init extracted 3581
=== init-v4 ===
 #!/bin/busybox sh
# Mainline Linux initramfs for Xiaomi Mi 10S (thyme)
#
# Goal: never exit (exiting init panics the kernel), and expose a root shell
# over the USB-C port because this phone has no accessible UART.
# Two paths are supported:
#   1) kernel built-in legacy g_serial (CONFIG_USB_G_SERIAL=y) already owns the
#      UDC and ttyGS0 is registered as a printk console -> we just attach a shell
#   2) fall back to building a configfs ACM gadget ourselves
export PATH=/bin:/sbin:/usr/bin:/usr/sbin
export HOME=/
/bin/busybox --install -s /bin 2>/dev/null
mkdir -p /proc /sys /dev /dev/pts /tmp /run /sys/kernel/config
mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t devtmpfs devtmpfs /dev 2>/dev/null
mount -t configfs none /sys/kernel/config 2>/dev/null
mount -t devpts devpts /dev/pts 2>/dev/null
[ -c /dev/null ] || mknod -m 666 /dev/null c 1 3 2>/dev/null
[ -c /dev/console ] || mknod -m 600 /dev/console c 5 1 2>/dev/null
say() { echo "$*"; echo "$*" > /dev/kmsg 2>/dev/null; }
say "=====================
... (共 3652 字符，截断)
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && date +%H:%M:%S && timeout 120 /d/s/platform-tools/fastboot.exe boot build/boot-vhe.img 2>&1; date +%H:%M:%S
```
```text
00:46:15
Sending 'boot.img' (196608 KB)                     OKAY [  4.701s]
Booting                                            OKAY [  0.221s]
Finished. Total time: 5.039s
00:46:20
[exit code: 0]
```
```sh
$ {"file_path": "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/tools/fix_ramoops.py", "content": "#!/usr/bin/env python3\n\"\"\"Move the ramoops/pstore region to 0xb0000000, whe
```
```text
<path>C:\Users\<user>\Doubao\chats\2026-12-12\new-chat\thyme-mainline\tools\fix_ramoops.py</path>
<type>file</type>
<content>
Created file
</content>
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && python tools/fix_ramoops.py build/thyme-v6.dtb build/thyme-diag.dtb 2>&1 && python - <<'EOF' import sys,struct sys.path.insert(0,'tools') from dtb_ids import parse_fdt n=parse_fdt('build/t
... (共 375 字符，截断)
```
```text
found ramoops@27f000000  reg=000000027f0000000000000000100000
wrote build/thyme-diag.dtb: ramoops -> 0xb0000000+0x400000 (console 0x200000)  119969 -> 119984 bytes
verify: /reserved-memory/ramoops@27f000000 {'compatible': '72616d6f6f707300', 'reg': '00000000b00000000000000000400000', 'record-size': '00000000', 'console-size': '00200000', 'ftrace-size': '00100000', 'pmsg-size': '00100000', 'ecc-size': '00000000'}
[exit code: 0]
```
```sh
$ {"queries": ["TWRP Xiaomi Mi 10S thyme recovery img download M2102J2SC", "小米10S thyme twrp 3.7 recovery 下载"]}
```
```text
External web content follows.
### 小米10S thyme twrp 3.7 recovery 下载
Note: bing returned an invalid response (returned 0 results), using exa.
Sources:
- [Download TWRP for .](https://www.twrp.me/) — 1 天前&ensp;·&ensp;This is the Team Win website and the official home of TWRP! Here you will find the list of officially supported devices and … 阅读更多
- [twrp-3.7.1_12-v9.0_A15-thyme-skkk Download|Xiaomi10S Recovery Collection-Discussion & Details](https://mi.fiime.cn/recovery/4081.html) — twrp-3.7.1_12-v9.0_A15-thyme-skkk Download|Xiaomi10S Recovery Collection-Discussion & Details ## 小米10S 详情及下载 > 机型:小米10S(thyme) 开发者:FiimeROM 安卓版本: 16 15 14 镜像大小:201.3 MB 上架时间:2个月前 资源ID:REC4081 作者:FiimeROM 发布:2026/09/16 (2026-09-16T00:00:00.000Z)
- [Devices - TWRP](https://twrp.me/Devices/) — 2026年12月4日&ensp;·&ensp;This is the Team Win website and the official home of TWRP! Here you will find the list of officially supported … 阅读更多
- [twrp-3.7.0_12-v7.7_A12-thyme-skkk Download|Xiaomi10S Recovery Collection-Discussion & Details](https://mi.fiime.cn/recovery/4084.html) — twrp-3.7.0_12-v7.7_A12-thyme-skkk Downloa
... (共 3020 字符，截断)
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && python tools/vendor_boot_patch.py patch images/vendor_boot.img build/vendor_boot-diag.img --dtb build/thyme-diag.dtb 2>&1 | tail -6; echo "=== 校验 ==="; python - <<'EOF' import struct,sys s
... (共 924 字符，截断)
```
```text
dtb_size        : 1613832 (0x18a008)
dtb_addr        : 0x1f00000
name            : ''
cmdline         : 'console=ttyMSM0,115200n8 androidboot.hardware=qcom androidboot.console=ttyMSM0 androidboot.memcg=1 lpm_levels.sleep_disabled=1 video=vfb:640x400,bpp=32,memsize=3072000 msm_rtb.filter=0x237 service_locator.enable=1 androidboot.usbcontroller=a600000.dwc3 swiotlb=2048 loop.max_part=7 cgroup.memory=nokmem,nosocket reboot=panic_warm buildvariant=user'
layout: header[0:4096] ramdisk[4096:6287] dtb[8192:1622024]
wrote build/vendor_boot-diag.img: 131072 bytes (ramdisk 2191 -> 2191, dtb 1613832 -> 119984)
=== 校验 ===
hv 3 page 4096 vramdisk 2191 dtb_size 119984 dtb_off 8192
root model b'Xiaomi Mi 10S (thyme)\x00'
ramoops reg 00000000b00000000000000000400000
[exit code: 0]
```
```sh
$ cat /d/s/usbwatch2.log 2>/dev/null; echo "=== now ==="; date +%H:%M:%S; cd /d/s/platform-tools && timeout 15 ./fastboot.exe devices 2>&1
```
```text
baseline: 13 usb devices
00:46:21.761 - GONE USB\VID_18D1&PID_D00D\461C1F3F
=== now ===
00:47:22
[exit code: 0]
```
```sh
$ thyme twrp Mi 10S recovery
```
```text
Platform search (github):
<untrusted-web-content>
No results found.
</untrusted-web-content>
```
```sh
$ sleep 75; cat /d/s/usbwatch2.log; echo "=== fastboot ==="; date +%H:%M:%S; cd /d/s/platform-tools && timeout 15 ./fastboot.exe devices 2>&1; timeout 15 ./adb.exe devices 2>&1 | tail -3
```
```text
Error: tool call aborted
```


## 轮次 3 · 12-13 00:56:04

```sh
$ cd /d/s/platform-tools && timeout 12 ./fastboot.exe devices 2>&1; echo "--- usb ---"; powershell -NoProfile -Command "Get-PnpDevice -PresentOnly | Where-Object { \$_.InstanceId -match 'VID_18D1|VID_05C6|VID_1D6B|VID_2717' } | Select-Object Status,Class,Friendl
... (共 392 字符，截断)
```
```text
--- usb ---
Status Class FriendlyName         InstanceId                                   
------ ----- ------------         ----------                                   
OK     Ports USB 串行设备 (COM4)      USB\VID_1D6B&PID_0121&MI_00\7&20B8C240&0&0000
OK     USB   USB Composite Device USB\VID_1D6B&PID_0121\20080411               
--- watch ---
baseline: 13 usb devices
00:46:21.761 - GONE USB\VID_18D1&PID_D00D\461C1F3F
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && python - <<'EOF' import struct d=open('unpack/vendor_boot/dtb','rb').read() print('blob size',len(d)) print('first 16 bytes',d[:16].hex()) # scan for dt_table magic and for FDT magics tbl=
... (共 674 字符，截断)
```
```text
blob size 1613832
first 16 bytes d00dfeed00083e230000003800078cf4
dt_table magic at -1
  FDT #0 at 0 totalsize 540195
  non-FDT data at 540196 0dfeed00083e1f00
total FDTs 1
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && python tools/pack_boot.py --kernel build/Image-vhe --ramdisk build/initramfs-v4.cpio.gz --cmdline "console=ttyGS0,115200 loglevel=8 ignore_loglevel panic=10" --out build/boot-diag2.img 2>&
... (共 601 字符，截断)
```
```text
wrote build/boot-diag2.img: 49369088 bytes (kernel 48695304, ramdisk 665573, page 4096, header v3)
v3 kernel=48695304 ramdisk=665573 cmdline=b'console=ttyGS0,115200 loglevel=8 ignore_loglevel panic=10'
=== 待用文件 ===
-rwxrwxrwx 1 <user>s None 49369088 Dec 13 00:48 build/boot-diag2.img
-rwxrwxrwx 1 <user>s None     4096 Dec 12 21:51 build/dtbo-empty.img
-rwxrwxrwx 1 <user>s None   131072 Dec 13 00:47 build/vendor_boot-diag.img
[exit code: 0]
```
```sh
$ export https_proxy=http://127.0.0.1:63193 http_proxy=http://127.0.0.1:63193; cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && mkdir -p tools-img && curl -sL -m 1200 --retry 3 -o tools-img/twrp-thyme.img "https://sourceforge.net/projects/
... (共 437 字符，截断)
```
```text
started background job bash-c97e99bcfb494a31 ("后台下载 thyme TWRP 备用")
```
```sh
$ cd /d/s/platform-tools && timeout 12 ./fastboot.exe devices 2>&1; echo "---"; powershell -NoProfile -Command "Get-PnpDevice -PresentOnly | Where-Object { \$_.InstanceId -match 'VID_18D1|VID_05C6' } | Select-Object Status,FriendlyName,InstanceId | Format-Table 
... (共 309 字符，截断)
```
```text
---
[exit code: 0]
```
```sh
$ {"content": "# thyme 主线诊断 — 运行手册（2026-12-13 00:50 更新）\n\n本文件记录**当前真实状态、已确认的证据、以及下一步要执行的动作**。所有命令都在\n`C:\\Users\\<user>\\Doubao\\chats\\2026-12-12\\new-chat\\thyme-mainline` 下执行，\nfastboot/adb 在
```
```text
<path>C:\Users\<user>\Doubao\chats\2026-12-12\new-chat\thyme-mainline\RUNBOOK.md</path>
<type>file</type>
<content>
Created file
</content>
```
```sh
$ {"content": "# thyme 主线诊断启动：刷 vendor_boot(主线 dtb) + 空 dtbo，内存启动，全程监视 USB\n$ErrorActionPreference = 'Stop'\n$FB = 'D:\\s\\platform-tools\\fastboot.exe'\n$ROOT = 'C:\\Users\\<user>\\Doubao\\chat
```
```text
<path>C:\Users\<user>\Doubao\chats\2026-12-12\new-chat\thyme-mainline\tools\run_diag_boot.ps1</path>
<type>file</type>
<content>
Created file
</content>
```
```sh
$ {"content": "# 恢复原厂 vendor_boot / dtbo（boot_a 全程未改动）\n$ErrorActionPreference = 'Stop'\n$FB = 'D:\\s\\platform-tools\\fastboot.exe'\n$ROOT = 'C:\\Users\\<user>\\Doubao\\chats\\2026-12-12\\new-c
```
```text
<path>C:\Users\<user>\Doubao\chats\2026-12-12\new-chat\thyme-mainline\tools\restore_stock.ps1</path>
<type>file</type>
<content>
Created file
</content>
```
```sh
$ cd /d/s/platform-tools && timeout 12 ./fastboot.exe devices 2>&1; echo "=== TWRP 下载进度 ==="; ls -l "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/tools-img/" 2>/dev/null
```
```text
=== TWRP 下载进度 ===
total 2500
-rwxrwxrwx 1 <user>s None 0 Dec 13 00:49 twrp-thyme.img
[exit code: 0]
```
```sh
$ export https_proxy=http://127.0.0.1:63193 http_proxy=http://127.0.0.1:63193; cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/tools-img" && rm -f twrp-thyme.img && for u in \ "https://downloads.sourceforge.net/project/recovery-for-xiaomi-dev
... (共 606 字符，截断)
```
```text
[stderr]
rm: cannot remove 'twrp-thyme.img': Device or resource busy
[EXIT_CODE; effects: unknown; retry: after-input-change] Inspect the exit code and output, then correct the command or its inputs before retrying. Prior side effects may remain.
[exit code: 1]
```
*(exit code 1)*
```sh
$ export https_proxy=http://127.0.0.1:63193 http_proxy=http://127.0.0.1:63193; cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/tools-img" && sleep 2 && rm -f twrp-thyme.img t.img; for u in \ "https://master.dl.sourceforge.net/project/recovery
... (共 595 字符，截断)
```
```text
### https://master.dl.sourceforge.net/project/recovery-for-xiaomi-devices/thyme/twrp-3.7.1_12-v9.0_A15-thyme-skkk.img?viasf=1
http=200 bytes=11259795
0000000   A   N   D   R   O   I   D   !
0000010
### https://downloads.sourceforge.net/project/recovery-for-xiaomi-devices/thyme/twrp-3.7.1_12-v9.0_A15-thyme-skkk.img
[still running after 120000ms; moved to background job bash-4566843d300a4487 ("换源重下 TWRP")]
Collect output with job_output, or stop the command with job_kill. job_kill terminates the whole process tree, including daemons this command started and left attached to it (an adb server, a dev-server watcher); stop such daemons on their own channel first, or start them detached, so a job kill cannot reach them. Daemon-like or long-lived work belongs in run_in_background from the start.
```
```sh
$ export https_proxy=http://127.0.0.1:63193 http_proxy=http://127.0.0.1:63193; cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/tools-img" && sleep 2; rm -f t.img; mv -f twrp-thyme.img twrp-part.img 2>/dev/null; curl -sL --retry 5 -C - -o twrp
... (共 460 字符，截断)
```
```text
started background job bash-8888cde6327649fc ("后台完整下载 TWRP")
```
```sh
$ cd /d/s/platform-tools && timeout 12 ./fastboot.exe devices 2>&1; printf "usb:"; powershell -NoProfile -Command "(Get-PnpDevice -PresentOnly | Where-Object { \$_.InstanceId -match 'VID_18D1|VID_05C6' } | Measure-Object).Count" 2>&1 | tr -d '\r'
```
```text
461c1f3f	 fastboot
usb:1
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && powershell -NoProfile -ExecutionPolicy Bypass -File tools\run_diag_boot.ps1 2>&1 | tail -40
```
```text
started background job bash-57d8d6b65e454829 ("刷主线 dtb 并启动，监视 USB")
```
```sh
$ sleep 100; cat "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/build/usb-diff.log" 2>/dev/null; echo "=== job ===";
```
```text
=== job ===
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && powershell -NoProfile -ExecutionPolicy Bypass -File "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/tools/run_diag_boot.ps1" 2>&1 | tail -45
```
```text
started background job bash-e8dcd77fff7345f1 ("用绝对路径重跑诊断启动脚本")
```
```sh
$ sleep 90; cat "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/build/usb-diff.log" 2>/dev/null || echo "(no log yet)"
```
```text
(no log yet)
[exit code: 0]
```
```sh
$ {"content": "# thyme mainline diagnostic boot: flash vendor_boot (mainline dtb) + empty dtbo, boot, watch USB.\n# ASCII-only on purpose: Windows PowerShell 5.1 reads .ps1 as ANSI and mangles UTF-8 CJK
```
```text
<path>C:\Users\<user>\Doubao\chats\2026-12-12\new-chat\thyme-mainline\tools\run_diag_boot.ps1</path>
<type>file</type>
<content>
Updated file
</content>
```
```sh
$ cd /d/s/platform-tools && timeout 12 ./fastboot.exe devices 2>&1; echo "--- 直接执行 ---"; cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && timeout 100 /d/s/platform-tools/fastboot.exe flash dtbo_a build/dtbo-empty.img 2>&1
```
```text
461c1f3f	 fastboot
--- 直接执行 ---
Fetching super (offset=0, size=100000)             FAILED (fetch:super:0x00000000:0x00100000 request failed: remote: 'unknown command')
Failed to fetch first 1048576 bytes of super partition
Sending 'dtbo_a' (4 KB)                            OKAY [  0.009s]
Writing 'dtbo_a'                                   OKAY [  0.001s]
Finished. Total time: 0.045s
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && timeout 60 /d/s/platform-tools/fastboot.exe flash vendor_boot_a build/vendor_boot-diag.img 2>&1
```
```text
Fetching super (offset=0, size=100000)             FAILED (fetch:super:0x00000000:0x00100000 request failed: remote: 'unknown command')
Failed to fetch first 1048576 bytes of super partition
Sending 'vendor_boot_a' (128 KB)                   OKAY [  0.007s]
Writing 'vendor_boot_a'                            OKAY [  0.001s]
Finished. Total time: 0.030s
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && date +%H:%M:%S && timeout 120 /d/s/platform-tools/fastboot.exe boot build/boot-diag2.img 2>&1; date +%H:%M:%S
```
```text
00:55:01
Sending 'boot.img' (48212 KB)                      OKAY [  1.164s]
Booting                                            OKAY [  0.222s]
Finished. Total time: 1.417s
00:55:02
[exit code: 0]
```
```sh
$ powershell -NoProfile -Command "Get-PnpDevice -PresentOnly | Where-Object { \$_.InstanceId -match 'VID_1D6B|VID_18D1|VID_05C6|VID_2717' } | Select-Object Status,Class,FriendlyName,InstanceId | Format-Table -AutoSize | Out-String -Width 150" 2>&1 | head -14; ec
... (共 548 字符，截断)
```
```text
Status Class                 FriendlyName          InstanceId                                   
------ -----                 ------------          ----------                                   
OK     AndroidUsbDeviceClass Android ADB Interface USB\VID_18D1&PID_D00D\461C1F3F               
OK     Ports                 USB 串行设备 (COM4)       USB\VID_1D6B&PID_0121&MI_00\7&20B8C240&0&0000
OK     USB                   USB Composite Device  USB\VID_1D6B&PID_0121\20080411               
=== fastboot ===
461c1f3f	 fastboot
=== com ports ===
Status FriendlyName   
------ ------------   
OK     通信端口 (COM1)    
OK     USB 串行设备 (COM3)
OK     USB 串行设备 (COM4)
[exit code: 0]
```
```sh
$ ls -l "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/tools-img/" 2>/dev/null; echo "=== job ===";
```
```text
total 93492
-rwxrwxrwx 1 <user>s None 0 Dec 13 00:51 twrp-thyme.img
=== job ===
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && timeout 60 /d/s/platform-tools/fastboot.exe flash dtbo_a images/dtbo.img 2>&1 | tail -3 && timeout 120 /d/s/platform-tools/fastboot.exe flash vendor_boot_a images/vendor_boot.img 2>&1 | ta
... (共 265 字符，截断)
```
```text
Sending 'dtbo_a' (32768 KB)                        OKAY [  0.829s]
Writing 'dtbo_a'                                   OKAY [  0.044s]
Finished. Total time: 0.893s
Sending 'vendor_boot_a' (98304 KB)                 OKAY [  2.357s]
Writing 'vendor_boot_a'                            OKAY [  0.118s]
Finished. Total time: 2.496s
[exit code: 0]
```
```sh
$ cd /d/s/platform-tools && timeout 20 ./fastboot.exe reboot 2>&1; echo "rebooted at $(date +%H:%M:%S)"; sleep 75; ./adb.exe devices 2>&1 | head -3; powershell -NoProfile -Command "Get-PnpDevice -PresentOnly | Where-Object { \$_.InstanceId -match 'VID_18D1|VID_2
... (共 387 字符，截断)
```
```text
Error: tool call aborted
```


## 轮次 4 · 12-13 00:56:52

```sh
$ cd /d/s/platform-tools; for i in $(seq 1 20); do out=$(timeout 6 ./fastboot.exe devices 2>&1); if echo "$out" | grep -q 461c1f3f; then echo "FASTBOOT OK at $(date +%H:%M:%S)"; break; fi; sleep 3; done; echo "--- usb vids ---"; powershell -NoProfile -Command "G
... (共 483 字符，截断)
```
```text
Error: tool call aborted
```


## 轮次 6 · 12-13 02:39:56

```sh
$ cd /d/s/platform-tools && timeout 12 ./fastboot.exe devices 2>&1; echo "---"; powershell -NoProfile -Command "Get-PnpDevice -PresentOnly | Where-Object { \$_.InstanceId -match 'VID_18D1|VID_05C6' } | Select-Object Status,FriendlyName,InstanceId | Format-Table 
... (共 309 字符，截断)
```
```text
461c1f3f	 fastboot
---
Status FriendlyName          InstanceId                    
------ ------------          ----------                    
OK     Android ADB Interface USB\VID_18D1&PID_D00D\461C1F3F
[exit code: 0]
```
```sh
$ export https_proxy=http://127.0.0.1:63193 http_proxy=http://127.0.0.1:63193; echo "=== releases ==="; curl -sL -m 30 "https://github.com/yuweiyuan8/linux-xiaomi-thyme-mainline/releases" | grep -oiE "(/yuweiyuan8/[a-z0-9-]+/releases/download/[^\"'<> ]+|No relea
... (共 452 字符，截断)
```
```text
=== releases ===
=== repos ===
href="/yuweiyuan8/KernelSU-Next-Action"
href="/yuweiyuan8/LXC-DOCKER-KernelSU_Action"
href="/yuweiyuan8/Linux-redmi-k30pro-6.19"
href="/yuweiyuan8/Mu-Silicium"
href="/yuweiyuan8/Xiaomi-pad-6s-pro-Linux"
href="/yuweiyuan8/android_kernel_oneplus_sm8150"
href="/yuweiyuan8/android_kernel_xiaomi_sm8250"
href="/yuweiyuan8/armada-sheng"
href="/yuweiyuan8/droidian-oneplus8"
href="/yuweiyuan8/dsu-updater"
href="/yuweiyuan8/firmware-xiaomi-lmi"
href="/yuweiyuan8/gnome-mobile"
href="/yuweiyuan8/grimsteel-pmaports-z00xs"
href="/yuweiyuan8/hotdog-linux-bringup"
href="/yuweiyuan8/ios-guacamole"
href="/yuweiyuan8/kernel_xiaomi_sm8250_mod"
href="/yuweiyuan8/linux-mdss-dsi-panel-driver-generator"
href="/yuweiyuan8/linux-xiaomi-lmi-uefi"
href="/yuweiyuan8/linux-xiaomi-raphael-uboot"
href="/yuweiyuan8/linux-xiaomi-thyme-mainline"
href="/yuweiyuan8/lmi-nightly-builds"
href="/yuweiyuan8/local_manifests"
href="/yuweiyuan8/nightly-builds"
href="/yuweiyuan8/oneplus-seven-halium-10.0"
href="/yuweiyuan8/pmaports"
href="/yuweiyuan8/pmaports-oneplus7tpro"
href="/yuweiyuan8/ubports
... (共 1223 字符，截断)
```
```sh
$ {"url": "https://unixnu.com/devices/thyme"}
```
```text
Fetched https://unixnu.com/devices/thyme (HTTP 200)
External web content follows.
  Xiaomi Mi 10S (thyme) | UniXNU                                                       
[Skip to content](#VPContent)
[![UniXNU](/logo-dark.svg)![UniXNU](/logo-light.svg)UniXNU](/)
SearchK
Main Navigation [Port a device](/porting/)[Build and boot](/building)[Devices](/devices/)[Technical reference](/reference/)
English
[简体中文](/zh/devices/thyme)
[](https://github.com/UniXNU/UniXNU)[](https://x.com/UniXNU_new)[](https://t.me/unixnu)
English
[简体中文](/zh/devices/thyme)
Appearance
[](https://github.com/UniXNU/UniXNU)[](https://x.com/UniXNU_new)[](https://t.me/unixnu)
Menu
Back to top
Sidebar Navigation
## Devices
[
Device list
](/devices/)
[
Xiaomi Pad 6S Pro (sheng) (official)
](/devices/sheng)
[
a04br3
](/devices/models/a04br3)
[
ace6
](/devices/models/ace6)
[
alioth
](/devices/models/alioth)
[
alphaplus
](/devices/models/alphaplus)
[
amethyst
](/devices/models/amethyst)
[
andromeda
](/devices/models/andromeda)
[
apollo
](/devices/models/apollo)
[
asteroids
](/devices/models/asteroids)
[
aston
](/devices/mo
... (共 8730 字符，截断)
```
```sh
$ cd /d/s/platform-tools && for v in current-slot slot-successful:a slot-retry-count:a slot-unbootable:a slot-successful:b slot-retry-count:b; do printf "%-22s " "$v"; timeout 10 ./fastboot.exe getvar $v 2>&1 | head -1; done
```
```text
current-slot           current-slot: b
slot-successful:a      slot-successful:a: yes
slot-retry-count:a     slot-retry-count:a: 6
slot-unbootable:a      slot-unbootable:a: no
slot-successful:b      slot-successful:b: no
slot-retry-count:b     slot-retry-count:b: 6
[exit code: 0]
```
```sh
$ cd /d/s/platform-tools && timeout 20 ./fastboot.exe --set-active=a 2>&1; echo "--- 确认 ---"; timeout 10 ./fastboot.exe getvar current-slot 2>&1 | head -1; timeout 20 ./fastboot.exe reboot 2>&1; echo "rebooted $(date +%H:%M:%S)"
```
```text
Setting current slot to 'a'                        OKAY [  0.035s]
Finished. Total time: 0.038s
--- 确认 ---
current-slot: a
Rebooting                                          OKAY [  0.001s]
Finished. Total time: 0.001s
rebooted 02:32:19
[exit code: 0]
```
```sh
$ export https_proxy=http://127.0.0.1:63193 http_proxy=http://127.0.0.1:63193; cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/tools-img" && rm -f twrp-part.img; ( curl -sL --retry 8 -o twrp-thyme.img "https://master.dl.sourceforge.net/projec
... (共 372 字符，截断)
```
```text
started background job bash-a50d2edbb5d249df ("后台继续下载 TWRP")
```
```sh
$ {"url": "https://unixnu.com/devices/models/thyme"}
```
```text
Fetched https://unixnu.com/devices/models/thyme (HTTP 200)
External web content follows.
  thyme | UniXNU                                                       
[Skip to content](#VPContent)
[![UniXNU](/logo-dark.svg)![UniXNU](/logo-light.svg)UniXNU](/)
SearchK
Main Navigation [Port a device](/porting/)[Build and boot](/building)[Devices](/devices/)[Technical reference](/reference/)
English
[简体中文](/zh/devices/models/thyme)
[](https://github.com/UniXNU/UniXNU)[](https://x.com/UniXNU_new)[](https://t.me/unixnu)
English
[简体中文](/zh/devices/models/thyme)
Appearance
[](https://github.com/UniXNU/UniXNU)[](https://x.com/UniXNU_new)[](https://t.me/unixnu)
Menu
Back to top
Sidebar Navigation
## Devices
[
Device list
](/devices/)
[
Xiaomi Pad 6S Pro (sheng) (official)
](/devices/sheng)
[
a04br3
](/devices/models/a04br3)
[
ace6
](/devices/models/ace6)
[
alioth
](/devices/models/alioth)
[
alphaplus
](/devices/models/alphaplus)
[
amethyst
](/devices/models/amethyst)
[
andromeda
](/devices/models/andromeda)
[
apollo
](/devices/models/apollo)
[
asteroids
](/devices/models/asteroids)
[
aston
](/devic
... (共 7753 字符，截断)
```
```sh
$ cat > /d/s/poll.sh <<'EOF' #!/bin/bash LOG=/d/s/poll.log rm -f $LOG end=$(( $(date +%s) + 200 )) while [ $(date +%s) -lt $end ]; do ts=$(date +%H:%M:%S) vids=$(powershell -NoProfile -Command "(Get-PnpDevice -PresentOnly | Where-Object { \$_.InstanceId -match '
... (共 783 字符，截断)
```
```text
ready
[exit code: 0]
```
```sh
$ cd /d/s/platform-tools && timeout 20 ./adb.exe -s 461c1f3f reboot bootloader 2>&1; sleep 8; timeout 15 ./fastboot.exe devices 2>&1; timeout 10 ./fastboot.exe getvar current-slot 2>&1 | head -1
```
```text
< waiting for any device >
[exit code: 0]
```
```sh
$ sleep 10; cd /d/s/platform-tools && timeout 15 ./fastboot.exe devices 2>&1; echo "---"; tail -4 /d/s/poll.log 2>/dev/null
```
```text
---
02:33:52 | usb=18D1:D00D,1D6B:0121,1D6B:0121 | fb=fastboot | adb=none
02:33:55 | usb=18D1:D00D,1D6B:0121,1D6B:0121 | fb=fastboot | adb=none
02:33:57 | usb=18D1:D00D,1D6B:0121,1D6B:0121 | fb=fastboot | adb=none
02:34:00 | usb=18D1:D00D,1D6B:0121,1D6B:0121 | fb=fastboot | adb=none
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && FB=/d/s/platform-tools/fastboot.exe; timeout 15 $FB devices 2>&1; echo "=== 1/3 dtbo ==="; timeout 40 $FB flash dtbo_a build/dtbo-empty.img 2>&1 | tail -2; echo "=== 2/3 vendor_boot ==="; 
... (共 434 字符，截断)
```
```text
461c1f3f	 fastboot
=== 1/3 dtbo ===
Writing 'dtbo_a'                                   OKAY [  0.002s]
Finished. Total time: 0.032s
=== 2/3 vendor_boot ===
Writing 'vendor_boot_a'                            OKAY [  0.001s]
Finished. Total time: 0.036s
=== 3/3 boot ===
Sending 'boot.img' (48212 KB)                      OKAY [  1.142s]
Booting                                            OKAY [  0.223s]
Finished. Total time: 1.434s
02:34:07
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && FB=/d/s/platform-tools/fastboot.exe; timeout 40 $FB flash dtbo_a images/dtbo.img 2>&1 | tail -2; echo "=== boot ==="; date +%H:%M:%S; timeout 60 $FB boot build/boot-diag2.img 2>&1 | tail -
... (共 352 字符，截断)
```
```text
Writing 'dtbo_a'                                   OKAY [  0.037s]
Finished. Total time: 0.879s
=== boot ===
02:35:02
Booting                                            FAILED (remote: 'Failed to load/authenticate boot image: Load Error')
fastboot: error: Command failed
T+12s:
461c1f3f	 fastboot
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && python - <<'EOF' import sys,struct sys.path.insert(0,'tools') from fdt_edit import parse, serialize data=open('build/thyme-diag.dtb','rb').read() root,rsv=parse(data) def show(n): print(' 
... (共 958 字符，截断)
```
```text
qcom,msm-id = 0000016400020001
  qcom,board-id = 0000002d00000000
wrote thyme-diag-b0.dtb 119984 board-id -> 0000000000000000
Finished. Total time: 0.029s
wrote build/vendor_boot-b0.img: 131072 bytes (ramdisk 2191 -> 2191, dtb 1613832 -> 119984)
Finished. Total time: 0.033s
=== boot ===
02:35:29
Booting                                            FAILED (remote: 'Failed to load/authenticate boot image: Load Error')
fastboot: error: Command failed
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && python - <<'EOF' src='build/boot-diag2.img'; dst='build/boot-diag3.img' d=open(src,'rb').read() TARGET=201326592 assert len(d)<=TARGET open(dst,'wb').write(d+b'\0'*(TARGET-len(d))) print(d
... (共 578 字符，截断)
```
```text
build/boot-diag3.img 49369088 -> 201326592
Finished. Total time: 0.028s
Finished. Total time: 0.036s
=== boot ===
02:35:35
Sending 'boot.img' (196608 KB)                     OKAY [  4.609s]
Booting                                            FAILED (remote: 'Failed to load/authenticate boot image: Load Error')
fastboot: error: Command failed
02:35:40
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && FB=/d/s/platform-tools/fastboot.exe; echo "=== 用当时成功过的 boot-vhe.img 原样重试 ==="; date +%H:%M:%S; timeout 90 $FB boot build/boot-vhe.img 2>&1 | tail -3; echo "=== slot 状态 ==="; for v in curre
... (共 391 字符，截断)
```
```text
=== 用当时成功过的 boot-vhe.img 原样重试 ===
02:35:44
Sending 'boot.img' (196608 KB)                     OKAY [  4.587s]
Booting                                            FAILED (remote: 'Failed to load/authenticate boot image: Load Error')
fastboot: error: Command failed
=== slot 状态 ===
current-slot         current-slot: a
slot-retry-count:a   slot-retry-count:a: 6
slot-unbootable:a    slot-unbootable:a: no
slot-successful:a    slot-successful:a: yes
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && FB=/d/s/platform-tools/fastboot.exe; echo "=== 用原厂 boot.img 试 fastboot boot ==="; timeout 120 $FB boot images/boot.img 2>&1 | tail -3; echo "=== 电池 ==="; timeout 8 $FB getvar battery-volta
... (共 329 字符，截断)
```
```text
=== 用原厂 boot.img 试 fastboot boot ===
Sending 'boot.img' (131072 KB)                     OKAY [  3.120s]
Booting                                            FAILED (remote: 'Failed to load/authenticate boot image: Load Error')
fastboot: error: Command failed
=== 电池 ===
battery-voltage: 4377
battery-soc-ok: yes
[exit code: 0]
```
```sh
$ cd /d/s/platform-tools && timeout 20 ./fastboot.exe reboot 2>&1 | tail -1; echo "reboot $(date +%H:%M:%S)"; sleep 65; ./adb.exe devices 2>&1 | head -3
```
```text
Finished. Total time: 0.001s
reboot 02:36:03
List of devices attached
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && FB=/d/s/platform-tools/fastboot.exe; timeout 15 $FB devices 2>&1; timeout 40 $FB flash dtbo_a images/dtbo.img 2>&1 | tail -1; timeout 60 $FB flash vendor_boot_a images/vendor_boot.img 2>&1
... (共 341 字符，截断)
```
```text
461c1f3f	 fastboot
Finished. Total time: 0.881s
Finished. Total time: 2.592s
Finished. Total time: 0.000s
reboot 02:37:15
[exit code: 0]
```
```sh
$ cd /d/s/platform-tools && timeout 12 ./fastboot.exe devices 2>&1; echo "--- usb ---"; powershell -NoProfile -Command "Get-PnpDevice -PresentOnly | Where-Object { \$_.InstanceId -match 'VID_18D1|VID_05C6|VID_2717' } | Select-Object Status,FriendlyName,InstanceI
... (共 326 字符，截断)
```
```text
461c1f3f	 fastboot
--- usb ---
Status FriendlyName          InstanceId                    
------ ------------          ----------                    
OK     Android ADB Interface USB\VID_18D1&PID_D00D\461C1F3F
[exit code: 0]
```
```sh
$ cd /d/s/platform-tools && for v in current-slot slot-retry-count:a slot-unbootable:a slot-successful:a slot-retry-count:b slot-unbootable:b; do printf "%-20s " $v; timeout 8 ./fastboot.exe getvar $v 2>&1 | head -1; done
```
```text
current-slot         current-slot: a
slot-retry-count:a   slot-retry-count:a: 6
slot-unbootable:a    slot-unbootable:a: yes
slot-successful:a    slot-successful:a: yes
slot-retry-count:b   slot-retry-count:b: 6
slot-unbootable:b    slot-unbootable:b: no
[exit code: 0]
```
```sh
$ cd /d/s/platform-tools && timeout 20 ./fastboot.exe --set-active=a 2>&1 | tail -1; for v in current-slot slot-unbootable:a slot-retry-count:a; do printf "%-20s " $v; timeout 8 ./fastboot.exe getvar $v 2>&1 | head -1; done; timeout 20 ./fastboot.exe reboot 2>&1
... (共 347 字符，截断)
```
```text
Finished. Total time: 0.012s
current-slot         current-slot: a
slot-unbootable:a    slot-unbootable:a: no
slot-retry-count:a   slot-retry-count:a: 7
Finished. Total time: 0.000s
reboot 02:38:35
List of devices attached
461c1f3f	device
192.168.1.9:5555	device
[exit code: 0]
```
```sh
$ cd /d/s/platform-tools && ./adb.exe -s 461c1f3f reboot bootloader 2>&1; sleep 12; FB=./fastboot.exe; timeout 15 $FB devices; T0=$(date +%s); echo "boot at $(date +%H:%M:%S)"; timeout 90 $FB boot "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/
... (共 486 字符，截断)
```
```text
Error: tool call aborted
```


## 轮次 7 · 12-13 02:43:11

```sh
$ df -h /c /d 2>/dev/null; echo "=== hyper-v ==="; powershell -NoProfile -Command "(Get-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V-All).State" 2>&1 | tr -d '\0' | head -3; echo "=== qemu? ==="; ls -d "/c/Program Files/qemu" 2>/dev/null; which 
... (共 474 字符，截断)
```
```text
Filesystem Size Used Avail Use% Mounted on
C:\        466G 282G  185G  61% C:\
D:\        932G 664G  268G  72% D:\
=== hyper-v ===
=== qemu? ===
=== cpu/virt ===
Intel(R) Core(TM) Ultra 7 270K Plus
True
[exit code: 0]
```
```sh
$ export https_proxy=http://127.0.0.1:63193 http_proxy=http://127.0.0.1:63193; B="https://cdn.jsdelivr.net/gh/yuweiyuan8/linux-xiaomi-thyme-mainline@master"; for f in arch/arm64/configs/thyme_defconfig arch/arm64/configs/sm8250_defconfig arch/arm64/configs/defco
... (共 497 字符，截断)
```
```text
arch/arm64/configs/thyme_defconfig -> 404 111
arch/arm64/configs/sm8250_defconfig -> 404 112
arch/arm64/configs/defconfig -> 200 48782
-rwxrwxrwx 1 <user>s None    48782 Dec 13 02:41 D:/s/thyme-ref/defconfig
[exit code: 0]
```
```sh
$ cd /d/s/thyme-ref && grep -nE "DRM_PANEL_XIAOMI|PANEL_CSOT|FB_SIMPLE|DRM_SIMPLEDRM|FRAMEBUFFER_CONSOLE|PSTORE|USB_G_SERIAL|USB_CONFIGFS|SERIAL_QCOM_GENI|DRM_MSM|CONFIG_DRM=|QCOM_RPMH|ARM_SMMU|PINCTRL_SM8250|SCSI_UFSHCD|TOUCHSCREEN_GOODIX|MODULES=" defconfig | 
... (共 386 字符，截断)
```
```text
127:CONFIG_MODULES=y
536:CONFIG_TOUCHSCREEN_GOODIX=m
537:CONFIG_TOUCHSCREEN_GOODIX_BERLIN_SPI=m
583:CONFIG_SERIAL_QCOM_GENI=y
584:CONFIG_SERIAL_QCOM_GENI_CONSOLE=y
703:CONFIG_PINCTRL_SM8250_LPASS_LPI=m
886:CONFIG_REGULATOR_QCOM_RPMH=y
955:CONFIG_DRM=m
1005:CONFIG_DRM_MSM=m
1235:CONFIG_USB_CONFIGFS=m
1236:CONFIG_USB_CONFIGFS_SERIAL=y
1237:CONFIG_USB_CONFIGFS_ACM=y
1238:CONFIG_USB_CONFIGFS_OBEX=y
1239:CONFIG_USB_CONFIGFS_NCM=y
1240:CONFIG_USB_CONFIGFS_ECM=y
1241:CONFIG_USB_CONFIGFS_ECM_SUBSET=y
1242:CONFIG_USB_CONFIGFS_RNDIS=y
1243:CONFIG_USB_CONFIGFS_EEM=y
1244:CONFIG_USB_CONFIGFS_MASS_STORAGE=y
1245:CONFIG_USB_CONFIGFS_F_FS=y
1299:CONFIG_SCSI_UFSHCD=y
1302:CONFIG_SCSI_UFSHCD_PLATFORM=y
1607:CONFIG_ARM_SMMU=y
1608:CONFIG_ARM_SMMU_V3=y
1650:CONFIG_QCOM_RPMH=y
1668:CONFIG_QCOM_RPMHPD=y
1806:CONFIG_ARM_SMMU_V3_PMU=m
1918:CONFIG_PSTORE_RAM=m
=== total lines ===
1971 defconfig
=== sm8250 dtbs in defconfig? ===
1
[exit code: 0]
```
```sh
$ {"content": "#!/usr/bin/env bash\n# thyme mainline build kit — 一次编译出 Image + dtb\n#\n# 用法（Ubuntu 20.04/22.04/24.04，x86_64，有 sudo）：\n# bash run.sh\n# 产物：out/Image、out/sm8250-xiaomi-thyme.dtb、out/sm
```
```text
<path>C:\Users\<user>\Doubao\chats\2026-12-12\new-chat\thyme-mainline\kit\run.sh</path>
<type>file</type>
<content>
Created file
</content>
```
```sh
$ {"content": "#!/usr/bin/env python3\n\"\"\"把 kit 编出来的 Image/dtb 打包成可以刷的镜像。\n\n输入：build/ref-built/Image\n build/ref-built/sm8250-xiaomi-thyme.dtb\n build/ref-built/sm8250-xiaomi-thyme-logdump
```
```text
<path>C:\Users\<user>\Doubao\chats\2026-12-12\new-chat\thyme-mainline\tools\pack_ref.py</path>
<type>file</type>
<content>
Created file
</content>
```
```sh
$ cd /d/s/platform-tools && timeout 12 ./fastboot.exe devices 2>&1; echo "---"; powershell -NoProfile -Command "Get-PnpDevice -PresentOnly | Where-Object { \$_.InstanceId -match 'VID_18D1|VID_05C6' } | Select-Object FriendlyName,InstanceId | Format-Table -AutoSi
... (共 302 字符，截断)
```
```text
461c1f3f	 fastboot
---
FriendlyName          InstanceId                    
------------          ----------                    
Android ADB Interface USB\VID_18D1&PID_D00D\461C1F3F
[exit code: 0]
```
```sh
$ cd /d/s/platform-tools && timeout 20 ./fastboot.exe --set-active=a 2>&1 | tail -1; for v in slot-unbootable:a slot-retry-count:a current-slot; do printf "%-20s " $v; timeout 8 ./fastboot.exe getvar $v 2>&1 | head -1; done; timeout 20 ./fastboot.exe reboot 2>&1
... (共 314 字符，截断)
```
```text
Finished. Total time: 0.022s
slot-unbootable:a    slot-unbootable:a: no
slot-retry-count:a   slot-retry-count:a: 7
current-slot         current-slot: a
Finished. Total time: 0.000s
List of devices attached
461c1f3f	device
192.168.1.9:5555	device
[exit code: 0]
```
```sh
$ {"file_path": "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/RUNBOOK.md", "old_string": "`boot_a` 全程没动过，所以恢复 vendor_boot + dtbo 后 Android 就能正常启动。", "new_string": "`boot_a` 全程没
```
```text
The file C:\Users\<user>\Doubao\chats\2026-12-12\new-chat\thyme-mainline\RUNBOOK.md has been updated successfully.
```


## 轮次 8 · 12-13 03:25:58

```sh
$ cd /d/s && timeout 20 wsl.exe --help >/dev/null 2>&1; echo "wsl.exe rc=$?"; timeout 20 ./platform-tools/adb.exe devices >/dev/null 2>&1; echo "---"; mkdir -p /d/wsl && export https_proxy=http://127.0.0.1:63193 http_proxy=http://127.0.0.1:63193; curl -sL -m 300
... (共 481 字符，截断)
```
```text
wsl.exe rc=-1
---
-rwxrwxrwx 1 <user>s None 29983772 Dec 13 02:44 D:/wsl/ubuntu-base.tar.gz
bin
boot/
dev/
etc/
etc/.pwd.lock
[exit code: 0]
```
```sh
$ wsl.exe -d UbuntuBuild -u root -- bash -lc "unset http_proxy https_proxy for u in \ 'https://codeload.github.com/yuweiyuan8/linux-xiaomi-thyme-mainline/tar.gz/refs/heads/master' \ 'https://ghproxy.net/https://github.com/yuweiyuan8/linux-xiaomi-thyme-mainline/a
... (共 655 字符，截断)
```
```text
bash: line 3: 0: command not found
  <- 
bash: line 3: 0: command not found
  <- 
bash: line 3: 0: command not found
  <- 
bash: line 3: 0: command not found
  <- 
[exit code: 0]
```
```sh
$ {"content": "#!/bin/bash\n# 测几条下载线路的可用性与速度\nunset http_proxy https_proxy\nURLS=(\n\"https://codeload.github.com/yuweiyuan8/linux-xiaomi-thyme-mainline/tar.gz/refs/heads/master\"\n\"https://ghproxy.net
```
```text
<path>D:\wsl\probe.sh</path>
<type>file</type>
<content>
Created file
</content>
```
```sh
$ export https_proxy=http://127.0.0.1:63193 http_proxy=http://127.0.0.1:63193; cd /d/wsl && (curl -L --retry 5 -C - -o linux-thyme.tar.gz "https://codeload.github.com/yuweiyuan8/linux-xiaomi-thyme-mainline/tar.gz/refs/heads/master" 2>/dev/null; ls -l linux-thyme
... (共 273 字符，截断)
```
```text
started background job bash-d8265a50f58746ee ("宿主代理后台下源码包")
```
```sh
$ {"content": "#!/bin/bash\n# WSL 内：解压源码 → 配 config → 编 Image + thyme dtb → 收集到 Windows\nset -euo pipefail\nOUT_WIN=/mnt/c/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/build/ref-b
```
```text
<path>D:\wsl\build.sh</path>
<type>file</type>
<content>
Created file
</content>
```
```sh
$ ls -l /d/wsl/linux-thyme.tar.gz 2>/dev/null; sleep 45; ls -l /d/wsl/linux-thyme.tar.gz 2>/dev/null
```
```text
-rwxrwxrwx 1 <user>s None        0 Dec 13 02:52 D:/wsl/linux-thyme.tar.gz
-rwxrwxrwx 1 <user>s None  3375104 Dec 13 02:52 D:/wsl/linux-thyme.tar.gz
[exit code: 0]
```
```sh
$ {"content": "#!/bin/bash\n# 测国内 GitHub 镜像（WSL 直连，无代理）\necho \"== gitclone.com ==\"\ntimeout 12 curl -sI \"https://gitclone.com/github.com/yuweiyuan8/linux-xiaomi-thyme-mainline\" | head -3 || echo fai
```
```text
<path>D:\wsl\probe4.sh</path>
<type>file</type>
<content>
Created file
</content>
```
```sh
$ wsl.exe -d UbuntuBuild -u root -- bash -lc "cd /mnt/d/wsl && rm -f linux-thyme.tar.gz && aria2c -x16 -s16 -k2M --all-proxy=http://127.0.0.1:63193 --summary-interval=15 --console-log-level=warn -o linux-thyme.tar.gz 'https://codeload.github.com/yuweiyuan8/linux
... (共 338 字符，截断)
```
```text
started background job bash-8047d91e49514df9 ("aria2 16 线程下载源码包")
```
```sh
$ sleep 60; ls -l /d/wsl/linux-thyme.tar.gz 2>/dev/null; echo "--- size after 60s ---"
```
```text
-rwxrwxrwx 1 <user>s None 165875885 Dec 13 02:55 D:/wsl/linux-thyme.tar.gz
--- size after 60s ---
[exit code: 0]
```
```sh
$ sleep 45; ls -l /d/wsl/linux-thyme.tar.gz* 2>/dev/null; echo "--- job ---"
```
```text
-rwxrwxrwx 1 <user>s None 168345600 Dec 13 02:55 D:/wsl/linux-thyme.tar.gz
--- job ---
[exit code: 0]
```
```sh
$ for i in 1 2 3; do sleep 20; printf "%s " "$(date +%H:%M:%S)"; ls -l /d/wsl/linux-thyme.tar.gz 2>/dev/null | awk '{print $5}'; done; ls /d/wsl/*.aria2 2>/dev/null
```
```text
02:56:21 343805957
02:56:41 424407223
02:57:01 424407223
[EXIT_CODE; effects: unknown; retry: after-input-change] Inspect the exit code and output, then correct the command or its inputs before retrying. Prior side effects may remain.
[exit code: 2]
```
*(exit code 2)*
```sh
$ sleep 90; wsl.exe -d UbuntuBuild -u root -- bash -lc "ls -d /root/linux-thyme 2>/dev/null && du -sm /root/linux-thyme | cut -f1 && ls /root/linux-thyme/arch/arm64/boot/Image 2>/dev/null; echo '--- .config? ---'; ls -l /root/linux-thyme/.config 2>/dev/null" 2>&
... (共 285 字符，截断)
```
```text
/root/linux-thyme
1930
--- .config? ---
-rw-r--r-- 1 root root 323305 Dec 13 02:58 /root/linux-thyme/.config
[exit code: 0]
```
```sh
$ sleep 120; wsl.exe -d UbuntuBuild -u root -- bash -lc "cd /root/linux-thyme; echo objs=\$(find . -name '*.o' 2>/dev/null | wc -l); ls -l vmlinux arch/arm64/boot/Image 2>/dev/null; grep -E '^(# )?CONFIG_(FB_SIMPLE|DRM_MSM|PSTORE_RAM|DRM_PANEL_XIAOMI_THYME_42020
... (共 302 字符，截断)
```
```text
(no output)
[still running after 180000ms; moved to background job bash-516bab6a2db946b0 ("看编译进度")]
Collect output with job_output, or stop the command with job_kill. job_kill terminates the whole process tree, including daemons this command started and left attached to it (an adb server, a dev-server watcher); stop such daemons on their own channel first, or start them detached, so a job kill cannot reach them. Daemon-like or long-lived work belongs in run_in_background from the start.
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/build/ref-built" && ls -l; echo "=== simdrm/fb ==="; grep -E "^CONFIG_(FB|FB_SIMPLE|DRM_SIMPLEDRM|DRM|DRM_MSM|FRAMEBUFFER_CONSOLE|DRM_DISPLAY_DSC_HELPER|DRM_DISPLAY_HELPER|BACKLIGHT_CLASS_DEVI
... (共 335 字符，截断)
```
```text
total 51435
-rwxrwxrwx 1 <user>s None 52058624 Dec 13 03:05 Image
-rwxrwxrwx 1 <user>s None   323305 Dec 13 03:05 kernel.config
-rwxrwxrwx 1 <user>s None   143078 Dec 13 03:05 sm8250-xiaomi-thyme-logdump.dtb
-rwxrwxrwx 1 <user>s None   142962 Dec 13 03:05 sm8250-xiaomi-thyme.dtb
=== simdrm/fb ===
CONFIG_DRM=y
CONFIG_DRM_DISPLAY_HELPER=y
CONFIG_DRM_DISPLAY_DSC_HELPER=y
CONFIG_DRM_MSM=m
CONFIG_DRM_SIMPLEDRM=y
CONFIG_FB=y
CONFIG_BACKLIGHT_CLASS_DEVICE=y
CONFIG_FRAMEBUFFER_CONSOLE=y
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && python tools/pack_ref.py 2>&1
```
```text
boot-ref.img                 201326592 bytes (kernel 52058624, ramdisk 665573, padded to 201326592) [normal]
vendor_boot-ref.img          151552 bytes (vendor_ramdisk 2191, dtb 142962)
boot-logdump-ref.img         201326592 bytes (kernel 52058624, ramdisk 665573, padded to 201326592) [logdump]
vendor_boot-logdump-ref.img  151552 bytes (vendor_ramdisk 2191, dtb 143078)
��һ�����ֻ��� fastboot����ǰ�۱����� a��:
  fastboot --set-active=a
  fastboot flash dtbo_a build/dtbo-empty.img
  fastboot flash vendor_boot_a build/vendor_boot-ref.img
  fastboot boot build/boot-ref.img
ˢ��ȷ���ܿ�����־�󣬻ָ�ԭ��:
  fastboot flash dtbo_a images/dtbo.img
  fastboot flash vendor_boot_a images/vendor_boot.img
[exit code: 0]
```
```sh
$ cd /d/s/platform-tools && timeout 12 ./fastboot.exe devices 2>&1; timeout 12 ./adb.exe devices 2>&1 | head -3
```
```text
List of devices attached
[exit code: 0]
```
```sh
$ cd /d/s/platform-tools && ./adb.exe kill-server 2>&1 | tail -1; sleep 2; timeout 15 ./fastboot.exe devices 2>&1; for v in current-slot slot-unbootable:a slot-retry-count:a; do printf "%-20s " $v; timeout 8 ./fastboot.exe getvar $v 2>&1 | head -1; done
```
```text
461c1f3f	 fastboot
current-slot         current-slot: a
slot-unbootable:a    slot-unbootable:a: no
slot-retry-count:a   slot-retry-count:a: 6
[exit code: 0]
```
```sh
$ cat > /d/s/poll2.sh <<'EOF' #!/bin/bash LOG=/d/s/poll2.log rm -f $LOG end=$(( $(date +%s) + 240 )) while [ $(date +%s) -lt $end ]; do ts=$(date +%H:%M:%S) vids=$(powershell -NoProfile -Command "(Get-PnpDevice -PresentOnly | Where-Object { \$_.InstanceId -match
... (共 747 字符，截断)
```
```text
ok
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && FB=/d/s/platform-tools/fastboot.exe; timeout 40 $FB flash dtbo_a build/dtbo-empty.img 2>&1 | tail -1; timeout 40 $FB flash vendor_boot_a build/vendor_boot-ref.img 2>&1 | tail -1; echo "===
... (共 361 字符，截断)
```
```text
Finished. Total time: 0.034s
Finished. Total time: 0.028s
=== BOOT 7.2 ===
03:07:47
Sending 'boot.img' (196608 KB)                     OKAY [  4.523s]
Booting                                            FAILED (remote: 'Failed to load/authenticate boot image: Load Error')
fastboot: error: Command failed
03:07:52
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && python tools/dtb_ids.py build/ref-built/sm8250-xiaomi-thyme.dtb build/ref-built/sm8250-xiaomi-thyme-logdump.dtb 2>&1 | head -20
```
```text
===== build/ref-built/sm8250-xiaomi-thyme.dtb
  qcom,msm-id = 0000016400020001 -> [0, 0, 1, 100, 0, 2, 0, 1]
  qcom,board-id = 0000002d00000000 -> [0, 0, 0, 45, 0, 0, 0, 0]
  model = 5869616f6d69204d692031305320287468796d652900 -> [88, 105, 97, 111, 109, 105, 32, 77, 105, 32, 49, 48, 83, 32, 40, 116, 104, 121, 109, 101, 41, 0]
  compatible = 7869616f6d692c7468796d650071636f6d2c736d3832353000 -> [120, 105, 97, 111, 109, 105, 44, 116, 104, 121, 109, 101, 0, 113, 99, 111, 109, 44, 115, 109, 56, 50, 53, 48, 0]
  root prop names: ['#address-cells', '#size-cells', 'chassis-type', 'compatible', 'interrupt-parent', 'model', 'qcom,board-id', 'qcom,msm-id']
===== build/ref-built/sm8250-xiaomi-thyme-logdump.dtb
  qcom,msm-id = 0000016400020001 -> [0, 0, 1, 100, 0, 2, 0, 1]
  qcom,board-id = 0000002d00000000 -> [0, 0, 0, 45, 0, 0, 0, 0]
  model = 5869616f6d69204d692031305320287468796d6529202d206c6f6764756d7000 -> [88, 105, 97, 111, 109, 105, 32, 77, 105, 32, 49, 48, 83, 32, 40, 116, 104, 121, 109, 101, 41, 32, 45, 32, 108, 111, 103, 100, 117, 109, 112, 0]
  compatible = 7869616f6d692c7468796d650
... (共 1401 字符，截断)
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && FB=/d/s/platform-tools/fastboot.exe; timeout 15 $FB devices 2>&1; echo "=== A: 旧 6.19 内核 (之前 OKAY 过的) ==="; timeout 90 $FB boot build/boot-vhe.img 2>&1 | tail -2; sleep 8; echo "=== 状态 ===
... (共 290 字符，截断)
```
```text
461c1f3f	 fastboot
=== A: 旧 6.19 内核 (之前 OKAY 过的) ===
Booting                                            FAILED (remote: 'Failed to load/authenticate boot image: Load Error')
fastboot: error: Command failed
=== 状态 ===
461c1f3f	 fastboot
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && FB=/d/s/platform-tools/fastboot.exe; echo "=== A: 原厂 vendor_boot + 空 dtbo + 旧内核 ==="; timeout 60 $FB flash vendor_boot_a images/vendor_boot.img 2>&1 | tail -1; timeout 90 $FB boot build/bo
... (共 333 字符，截断)
```
```text
=== A: 原厂 vendor_boot + 空 dtbo + 旧内核 ===
Finished. Total time: 2.438s
Booting                                            FAILED (remote: 'Failed to load/authenticate boot image: Load Error')
fastboot: error: Command failed
461c1f3f	 fastboot
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && python - <<'EOF' import struct d=open('images/dtbo.img','rb').read() magic,total,hsz,esz,cnt,eoff,page,ver = struct.unpack_from('>8I',d,0) print(hex(magic),'total',total,'hdr',hsz,'entry',
... (共 557 字符，截断)
```
```text
0xd7b7ab1e total 13415454 hdr 32 entry 32 count 29 eoff 32 page 4096 ver 0
# 0 size= 485837 off=0x000003c0 id=0x00000000 rev=0x00000000 custom=['0x0', '0x0', '0x0', '0x0']
# 1 size= 491026 off=0x00076d8d id=0x00000000 rev=0x00000000 custom=['0x0', '0x0', '0x0', '0x0']
# 2 size= 444453 off=0x000eeb9f id=0x00000000 rev=0x00000000 custom=['0x0', '0x0', '0x0', '0x0']
# 3 size= 484189 off=0x0015b3c4 id=0x00000000 rev=0x00000000 custom=['0x0', '0x0', '0x0', '0x0']
# 4 size= 487508 off=0x001d1721 id=0x00000000 rev=0x00000000 custom=['0x0', '0x0', '0x0', '0x0']
# 5 size= 484885 off=0x00248775 id=0x00000000 rev=0x00000000 custom=['0x0', '0x0', '0x0', '0x0']
# 6 size= 426452 off=0x002bed8a id=0x00000000 rev=0x00000000 custom=['0x0', '0x0', '0x0', '0x0']
# 7 size= 488405 off=0x00326f5e id=0x00000000 rev=0x00000000 custom=['0x0', '0x0', '0x0', '0x0']
# 8 size= 444710 off=0x0039e333 id=0x00000000 rev=0x00000000 custom=['0x0', '0x0', '0x0', '0x0']
# 9 size= 444582 off=0x0040ac59 id=0x00000000 rev=0x00000000 custom=['0x0', '0x0', '0x0', '0x0']
#10 size= 451415 off=0x004774ff id=0x00000000 rev=0x000
... (共 2902 字符，截断)
```
```sh
$ {"content": "#!/bin/bash\n# 在 WSL 里生成一个\"合法但什么都不改\"的 dtbo：让 ABL 的 overlay 阶段有东西可选可应用\nset -euo pipefail\ncd /root/linux-thyme\nDTC=./scripts/dtc/dtc\n[ -x \"$DTC\" ] || { echo \"dtc 不存在，先编译内核\"; exit
```
```text
<path>D:\wsl\mkdtbo.sh</path>
<type>file</type>
<content>
Created file
</content>
```
```sh
$ wsl.exe -d UbuntuBuild -u root -- bash /mnt/d/wsl/mkdtbo.sh 2>&1 | tr -d '\0' | head -6
```
```text
dtbo-noop.img: 4096 bytes (dtbo 206)
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && FB=/d/s/platform-tools/fastboot.exe; timeout 40 $FB flash dtbo_a build/dtbo-noop.img 2>&1 | tail -1; timeout 40 $FB flash vendor_boot_a build/vendor_boot-ref.img 2>&1 | tail -1; echo "=== 
... (共 409 字符，截断)
```
```text
Finished. Total time: 0.032s
Finished. Total time: 0.043s
=== BOOT 7.2 ===
03:08:47
Booting                                            FAILED (remote: 'Failed to load/authenticate boot image: Load Error')
fastboot: error: Command failed
03:08:52
461c1f3f	 fastboot
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && FB=/d/s/platform-tools/fastboot.exe; echo "=== vbmeta off ==="; timeout 60 $FB --disable-verity --disable-verification flash vbmeta_a images/vbmeta.img 2>&1 | tail -3; echo "=== boot test 
... (共 384 字符，截断)
```
```text
=== vbmeta off ===
Sending 'vbmeta_a' (8 KB)                          OKAY [  0.004s]
Writing 'vbmeta_a'                                 OKAY [  0.001s]
Finished. Total time: 0.030s
=== boot test ===
Booting                                            FAILED (remote: 'Failed to load/authenticate boot image: Load Error')
fastboot: error: Command failed
461c1f3f	 fastboot
03:09:38
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && FB=/d/s/platform-tools/fastboot.exe; timeout 40 $FB flash dtbo_a images/dtbo.img 2>&1 | tail -1; timeout 60 $FB flash vendor_boot_a images/vendor_boot.img 2>&1 | tail -1; echo "=== baselin
... (共 358 字符，截断)
```
```text
Finished. Total time: 0.848s
Finished. Total time: 2.472s
=== baseline boot ===
03:09:44
Booting                                            FAILED (remote: 'Failed to load/authenticate boot image: Load Error')
fastboot: error: Command failed
03:09:49
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && FB=/d/s/platform-tools/fastboot.exe; timeout 40 $FB flash vbmeta_a images/vbmeta.img 2>&1 | tail -1; timeout 40 $FB flash vbmeta_system_a images/vbmeta_system.img 2>&1 | tail -1; echo "===
... (共 411 字符，截断)
```
```text
Finished. Total time: 0.026s
Finished. Total time: 3.636s
=== boot test again ===
Booting                                            FAILED (remote: 'Failed to load/authenticate boot image: Load Error')
fastboot: error: Command failed
=== device-info ===
(bootloader) Verity mode: true
(bootloader) Device unlocked: true
(bootloader) Device critical unlocked: true
(bootloader) Charger screen enabled: false
OKAY [  0.001s]
Finished. Total time: 0.003s
[exit code: 0]
```
```sh
$ cd /d/s/platform-tools && timeout 20 ./fastboot.exe reboot 2>&1 | tail -1; echo "reboot $(date +%H:%M:%S)"; sleep 75; ./adb.exe devices 2>&1 | head -3
```
```text
Finished. Total time: 0.000s
reboot 03:10:13
List of devices attached
461c1f3f	recovery
[exit code: 0]
```
```sh
$ cd /d/s/platform-tools && ./adb.exe -s 461c1f3f reboot bootloader 2>&1 | head -2; sleep 12; timeout 15 ./fastboot.exe devices 2>&1; cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && timeout 60 /d/s/platform-tools/fastboot.exe --disable-ve
... (共 464 字符，截断)
```
```text
461c1f3f	 fastboot
Writing 'vbmeta_a'                                 OKAY [  0.002s]
Finished. Total time: 0.039s
Finished. Total time: 0.000s
List of devices attached
192.168.1.9:5555	offline
[exit code: 0]
```
```sh
$ sleep 60; cd /d/s/platform-tools && ./adb.exe devices 2>&1 | head -4; timeout 12 ./fastboot.exe devices 2>&1; powershell -NoProfile -Command "Get-PnpDevice -PresentOnly | Where-Object { \$_.InstanceId -match 'VID_18D1|VID_2717' } | Select-Object FriendlyName,I
... (共 334 字符，截断)
```
```text
List of devices attached
[exit code: 0]
```
```sh
$ {"content": "# Flash mainline into boot_a (normal flash, not \"fastboot boot\").\n# ASCII only: PowerShell 5.1 reads .ps1 as ANSI.\n$ErrorActionPreference = 'Stop'\n$FB = 'D:\\s\\platform-tools\\fas
```
```text
<path>C:\Users\<user>\Doubao\chats\2026-12-12\new-chat\thyme-mainline\tools\flash_mainline.ps1</path>
<type>file</type>
<content>
Created file
</content>
```
```sh
$ {"content": "# Roll back to stock Android boot chain (slot a).\n# ASCII only.\n$ErrorActionPreference = 'Stop'\n$FB = 'D:\\s\\platform-tools\\fastboot.exe'\n$ROOT = 'C:\\Users\\<user>\\Doubao
```
```text
<path>C:\Users\<user>\Doubao\chats\2026-12-12\new-chat\thyme-mainline\tools\rollback_stock.ps1</path>
<type>file</type>
<content>
Created file
</content>
```
```sh
$ {"file_path": "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/RUNBOOK.md", "new_string": "`kit/run.sh` 的 config 已把 bring-up 必需项从 `=m` 改成 `=y`：\n`DRM_MSM` / `DRM_PANEL_XIAOMI_TH
```
```text
The file C:\Users\<user>\Doubao\chats\2026-12-12\new-chat\thyme-mainline\RUNBOOK.md has been updated successfully.
```
```sh
$ cd /d/s/platform-tools && timeout 12 ./fastboot.exe devices 2>&1; ./adb.exe devices 2>&1 | head -3; powershell -NoProfile -Command "Get-PnpDevice -PresentOnly | Where-Object { \$_.InstanceId -match 'VID_18D1|VID_2717|VID_05C6' } | Select-Object FriendlyName,In
... (共 333 字符，截断)
```
```text
461c1f3f	 fastboot
List of devices attached
FriendlyName          InstanceId                    
------------          ----------                    
Android ADB Interface USB\VID_18D1&PID_D00D\461C1F3F
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && FB=/d/s/platform-tools/fastboot.exe; echo "[1] boot_a"; timeout 90 $FB flash boot_a build/boot-ref.img 2>&1 | tail -2; echo "[2] vendor_boot_a"; timeout 60 $FB flash vendor_boot_a build/ve
... (共 507 字符，截断)
```
```text
[1] boot_a
Writing 'boot_a'                                   OKAY [  0.239s]
Finished. Total time: 4.909s
[2] vendor_boot_a
Finished. Total time: 0.034s
[3] dtbo_a
Finished. Total time: 0.027s
[4] set-active + reboot
Finished. Total time: 0.004s
Finished. Total time: 0.000s
03:14:31
[exit code: 0]
```
```sh
$ cd /d/s/platform-tools && timeout 15 ./fastboot.exe devices 2>&1; for v in slot-successful:a slot-retry-count:a slot-unbootable:a; do printf "%-20s " $v; timeout 8 ./fastboot.exe getvar $v 2>&1 | head -1; done; echo "=== restore stock boot_a ==="; cd "C:/Users
... (共 536 字符，截断)
```
```text
461c1f3f	 fastboot
slot-successful:a    slot-successful:a: no
slot-retry-count:a   slot-retry-count:a: 7
slot-unbootable:a    slot-unbootable:a: yes
=== restore stock boot_a ===
Writing 'boot_a'                                   OKAY [  0.234s]
Finished. Total time: 5.543s
Finished. Total time: 0.000s
List of devices attached
[exit code: 0]
```
```sh
$ cd /d/s/platform-tools && timeout 10 ./fastboot.exe devices 2>&1; timeout 20 ./fastboot.exe --set-active=a 2>&1 | tail -1; for v in slot-unbootable:a slot-retry-count:a; do printf "%-20s " $v; timeout 8 ./fastboot.exe getvar $v 2>&1|head -1; done; timeout 20 .
... (共 335 字符，截断)
```
```text
461c1f3f	 fastboot
Finished. Total time: 0.011s
slot-unbootable:a    slot-unbootable:a: no
slot-retry-count:a   slot-retry-count:a: 7
Finished. Total time: 0.000s
List of devices attached
[exit code: 0]
```
```sh
$ cd /d/s/platform-tools && timeout 12 ./fastboot.exe devices 2>&1; ./adb.exe devices 2>&1|head -3; powershell -NoProfile -Command "Get-PnpDevice -PresentOnly | Where-Object { \$_.InstanceId -match 'VID_18D1|VID_2717|VID_05C6' } | Select-Object FriendlyName,Inst
... (共 399 字符，截断)
```
```text
461c1f3f	 fastboot
List of devices attached
FriendlyName          InstanceId                    
------------          ----------                    
Android ADB Interface USB\VID_18D1&PID_D00D\461C1F3F
=== 40s later ===
List of devices attached
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && FB=/d/s/platform-tools/fastboot.exe; timeout 40 $FB flash dtbo_a images/dtbo.img 2>&1|tail -1; timeout 60 $FB flash vendor_boot_a images/vendor_boot.img 2>&1|tail -1; timeout 20 $FB --set-
... (共 377 字符，截断)
```
```text
Finished. Total time: 0.874s
Finished. Total time: 2.447s
Finished. Total time: 0.010s
Finished. Total time: 0.000s
List of devices attached
461c1f3f	device
192.168.1.9:5555	device
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && python - <<'EOF' import struct # 原厂 vendor_boot 的实际写入大小 vs 分区大小 for f in ['images/vendor_boot.img','build/vendor_boot-ref.img','build/vendor_boot-logdump-ref.img']: d=open(f,'rb').read() h
... (共 513 字符，截断)
```
```text
images/vendor_boot.img                     file= 100663296 hdr=2112 dtb_size=1613832
build/vendor_boot-ref.img                  file=    151552 hdr=2112 dtb_size=142962
build/vendor_boot-logdump-ref.img          file=    151552 hdr=2112 dtb_size=143078
���� vendor_boot_a = 0x6000000 = 100663296
ԭ���ļ� = 100663296 = 100663296 = 96MB һ��
[exit code: 0]
```
```sh
$ cd /d/s/platform-tools && ./adb.exe -s 461c1f3f reboot bootloader 2>&1|head -1; sleep 14; timeout 15 ./fastboot.exe devices 2>&1; echo "=== set-active b ==="; timeout 20 ./fastboot.exe --set-active=b 2>&1|tail -1; timeout 10 ./fastboot.exe getvar current-slot 
... (共 477 字符，截断)
```
```text
461c1f3f	 fastboot
=== set-active b ===
Finished. Total time: 0.037s
current-slot: b
=== fastboot boot on B (stock) ===
03:21:51
Booting                                            OKAY [  0.224s]
Finished. Total time: 5.099s
03:21:56
[exit code: 0]
```
```sh
$ cd /d/s/platform-tools && timeout 12 ./fastboot.exe devices 2>&1; echo "--- usb ---"; powershell -NoProfile -Command "((Get-PnpDevice -PresentOnly | Where-Object { \$_.InstanceId -match 'USB\\\\VID_' } | ForEach-Object { if (\$_.InstanceId -match 'VID_([0-9A-F
... (共 374 字符，截断)
```
```text
--- usb ---
0CF2:7750,1A2C:7680,1A40:0101,1A86:CA21,1D6B:0121,8087:0033
[exit code: 0]
```
```sh
$ sleep 45; cd /d/s/platform-tools; timeout 12 ./fastboot.exe devices 2>&1; ./adb.exe devices 2>&1|head -3; powershell -NoProfile -Command "Get-PnpDevice -PresentOnly | Where-Object { \$_.InstanceId -match 'VID_18D1|VID_2717' } | Select-Object FriendlyName,Insta
... (共 328 字符，截断)
```
```text
List of devices attached
[exit code: 0]
```
```sh
$ {"file_path": "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/RUNBOOK.md", "new_string": "回滚：`.\\tools\\rollback_stock.ps1`。\n\n---\n\n## 8. 2026-12-13 03:22 —— `Load Error` 的真
```
```text
The file C:\Users\<user>\Doubao\chats\2026-12-12\new-chat\thyme-mainline\RUNBOOK.md has been updated successfully.
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && python - <<'EOF' import struct, os VENDOR_PART = 0x6000000 # 96MB for name in ['vendor_boot-ref.img','vendor_boot-logdump-ref.img']: p='build/'+name d=open(p,'rb').read() if len(d) < VENDO
... (共 526 字符，截断)
```
```text
vendor_boot-ref.img: 151552 -> 100663296 (padded to partition size)
vendor_boot-logdump-ref.img: 151552 -> 100663296 (padded to partition size)
-rwxrwxrwx 1 <user>s None 201326592 Dec 13 03:07 build/boot-ref.img
-rwxrwxrwx 1 <user>s None 100663296 Dec 13 03:23 build/vendor_boot-logdump-ref.img
-rwxrwxrwx 1 <user>s None 100663296 Dec 13 03:23 build/vendor_boot-ref.img
[exit code: 0]
```
```sh
$ cd /d/s/platform-tools; for i in $(seq 1 12); do if timeout 6 ./fastboot.exe devices 2>/dev/null | grep -q 461c1f3f; then echo "FASTBOOT at $(date +%H:%M:%S)"; break; fi; if ./adb.exe devices 2>/dev/null | grep -q "461c1f3f.*device"; then echo "ANDROID at $(da
... (共 401 字符，截断)
```
```text
--- final ---
List of devices attached
[exit code: 0]
```
```sh
$ {"content": "# Mainline boot experiments on slot B (slot A's fastboot-boot channel is bricked).\n# Slot A stays stock Android. Slot B is disposable (never booted successfully anyway).\n# ASCII only: P
```
```text
<path>C:\Users\<user>\Doubao\chats\2026-12-12\new-chat\thyme-mainline\tools\boot_b_mainline.ps1</path>
<type>file</type>
<content>
Created file
</content>
```
```sh
$ sleep 30; cd /d/s/platform-tools; ./adb.exe devices 2>&1|head -3; timeout 10 ./fastboot.exe devices 2>&1|head -2; powershell -NoProfile -Command "((Get-PnpDevice -PresentOnly | Where-Object { \$_.InstanceId -match 'USB\\\\VID_' } | ForEach-Object { if (\$_.Ins
... (共 400 字符，截断)
```
```text
List of devices attached
0CF2:7750,1A2C:7680,1A40:0101,1A86:CA21,1D6B:0121,8087:0033
[exit code: 0]
```
```sh
$ {"file_path": "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/tools/pack_ref.py", "new_string": "BOOT_PART = 0xC000000 # 201326592 = 192MB，ABL 要求镜像按分区大小补齐\nVENDOR_BOO
```
```text
The file C:\Users\<user>\Doubao\chats\2026-12-12\new-chat\thyme-mainline\tools\pack_ref.py has been updated successfully.
```
```sh
$ {"file_path": "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/tools/pack_ref.py", "new_string": " out = os.path.join(ROOT, \"build\", out_name)\n img = bytes(header) + pa
```
```text
The file C:\Users\<user>\Doubao\chats\2026-12-12\new-chat\thyme-mainline\tools\pack_ref.py has been updated successfully.
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && python tools/pack_ref.py 2>&1 | head -8; echo "=== verify headers ==="; python - <<'EOF' import struct for f in ['build/boot-ref.img','build/vendor_boot-ref.img']: d=open(f,'rb').read() if
... (共 498 字符，截断)
```
```text
boot-ref.img                 201326592 bytes (kernel 52058624, ramdisk 665573, padded to 201326592) [normal]
vendor_boot-ref.img          100663296 bytes (vendor_ramdisk 2191, dtb 142962, padded to 100663296)
boot-logdump-ref.img         201326592 bytes (kernel 52058624, ramdisk 665573, padded to 201326592) [logdump]
vendor_boot-logdump-ref.img  100663296 bytes (vendor_ramdisk 2191, dtb 143078, padded to 100663296)
��һ�����ֻ��� fastboot����ǰ�۱����� a��:
  fastboot --set-active=a
  fastboot flash dtbo_a build/dtbo-empty.img
=== verify headers ===
build/boot-ref.img 201326592 kernel 52058624 ramdisk 665573 pad_ok True
build/vendor_boot-ref.img 100663296 dtb_size 142962 pad_ok True
[exit code: 0]
```
```sh
$ {"file_path": "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline/tools/pack_ref.py", "new_string": " print(\"\"\"\n下一步（A 槽的 fastboot boot 通道已死，所有实验在 B 槽做，A 槽保留原厂 Android）:\n f
```
```text
The file C:\Users\<user>\Doubao\chats\2026-12-12\new-chat\thyme-mainline\tools\pack_ref.py has been updated successfully.
```
```sh
$ cd /d/s/platform-tools; ./adb.exe devices 2>&1|head -3; timeout 10 ./fastboot.exe devices 2>&1|head -2
```
```text
List of devices attached
461c1f3f	 fastboot
[exit code: 0]
```
```sh
$ cd "C:/Users/<user>/Doubao/chats/2026-12-12/new-chat/thyme-mainline" && FB=/d/s/platform-tools/fastboot.exe; timeout 20 $FB --set-active=b 2>&1|tail -1; timeout 10 $FB getvar current-slot 2>&1|head -1; echo "[dtbo_b]"; timeout 40 $FB flash dtbo_b build/dtbo-no
... (共 483 字符，截断)
```
```text
Finished. Total time: 0.006s
current-slot: b
[dtbo_b]
Finished. Total time: 0.037s
[vendor_boot_b]
Finished. Total time: 2.458s
[boot 7.2]
03:25:47
Booting                                            FAILED (usb_read failed: 连到系统上的设备没有发挥作用。 (31))
fastboot: error: Command failed
03:25:52
[exit code: 0]
```

