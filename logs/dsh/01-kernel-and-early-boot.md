# dsh 实录 · 1

- 会话：`session-495ea444-0e4c-4bbe-a4f1-a1f49ed9dacc`
- 工作目录：`D:\s`
- 原始时间跨度：12-12 17:37:00 → 12-13 02:25:56（CST）
- 原始记录 887 条，其中与本项目相关并保留的命令 56 条

> 从 dsh（DeepSeek Harness）会话原始记录 `session.v4.jsonl.zstd` 导出。只保留与 thyme / 小米 10S / 内核 / 串口 / 触控 / 桌面相关的命令与输出；与本项目无关的个人文件列表已剔除。密码、密钥、账号信息已抹除为 `***`，超长输出截断。


## 轮次 6 · 12-12 17:46:21

```sh
$ D=461c1f3f; echo "---su root test---"; platform-tools/adb.exe -s $D shell "su -c id -u" 2>&1; echo "---single ko pull---"; platform-tools/adb.exe -s $D pull /vendor/lib/modules/audio_q6.ko /d/s/phone_backup/drivers/audio_q6.ko 2>&1 | tail -2; echo "---boot via
... (共 416 字符，截断)
```
```text
---su root test---
0
---single ko pull---
adb: error: failed to stat remote object '/vendor/lib/modules/audio_q6.ko': Permission denied
---boot via su dd---
64+0 records in
64+0 records out
262144 bytes (256 K) copied, 0.006070 s, 41 M/s
[exit code: 0]
```
```sh
$ {"file_path": "/d/s/phone_backup.sh", "content": "#!/usr/bin/bash\nD=461c1f3f\nADB=platform-tools/adb.exe\nTMP=/data/local/tmp\nBK=/d/s/phone_backup\n\n# partitions to back up (boot + boot-adjacent)\n
```
```text
<path>D:\d\s\phone_backup.sh</path>
<type>file</type>
<content>
Created file
</content>
```


## 轮次 7 · 12-12 17:51:46

```sh
$ D=461c1f3f; A=platform-tools/adb.exe; T=/data/local/tmp; B=/d/s/phone_backup; mkdir -p $B; PARTS="boot_a boot_b dtbo_a dtbo_b vbmeta_a vbmeta_b vbmeta_system_a vbmeta_system_b vendor_boot_a vendor_boot_b"; for p in $PARTS; do sz=$($A -s $D shell "su -c 'blockd
... (共 661 字符，截断)
```
```text
201326592 bytes (192 M) copied, 0.375892 s, 511 M/s
/data/local/tmp/boot_a: 1 file pulled, 0 skipped. 37.5 MB/s (201326592 bytes in 5.118s)
201326592 bytes (192 M) copied, 0.292273 s, 657 M/s
/data/local/tmp/boot_b: 1 file pulled, 0 skipped. 37.9 MB/s (201326592 bytes in 5.069s)
33554432 bytes (32 M) copied, 0.098865 s, 324 M/s
/data/local/tmp/dtbo_a: 1 file pulled, 0 skipped. 38.4 MB/s (33554432 bytes in 0.834s)
33554432 bytes (32 M) copied, 0.114509 s, 279 M/s
/data/local/tmp/dtbo_b: 1 file pulled, 0 skipped. 38.7 MB/s (33554432 bytes in 0.828s)
0 bytes (0 B) copied, 0.000110 s, 0 B/s
/data/local/tmp/vbmeta_a: 1 file pulled, 0 skipped.
0 bytes (0 B) copied, 0.000144 s, 0 B/s
/data/local/tmp/vbmeta_b: 1 file pulled, 0 skipped.
0 bytes (0 B) copied, 0.000379 s, 0 B/s
/data/local/tmp/vbmeta_system_a: 1 file pulled, 0 skipped.
0 bytes (0 B) copied, 0.000308 s, 0 B/s
/data/local/tmp/vbmeta_system_b: 1 file pulled, 0 skipped.
100663296 bytes (96 M) copied, 0.190379 s, 504 M/s
/data/local/tmp/vendor_boot_a: 1 file pulled, 0 skipped. 37.7 MB/s (100663296 bytes in 2.545s)
100663296 bytes (9
... (共 1471 字符，截断)
```
```sh
$ which tar cpio mkimage 2>/dev/null; echo "---"; ls /d/s/phone_backup; echo "---size---"; du -h /d/s/phone_backup/boot_a /d/s/phone_backup/boot_b /d/s/phone_backup/vendor_boot_a /d/s/phone_backup/drivers 2>/dev/null
```
```text
C:/Windows/system32/tar.exe
C:/Users/<user>/.dsh/dsh-ops/shells/niubash-prepared/e3765d439d5d873f50e910706e380ece9fa29d6349c02cf383cb54aeae4e4701/winuxcmd/usr/bin/cpio.exe
---
boot_a
boot_b
drivers
dtbo_a
dtbo_b
system_modules
vbmeta_a
vbmeta_b
vbmeta_system_a
vbmeta_system_b
vendor_boot_a
vendor_boot_b
---size---
192M	D:/s/phone_backup/boot_a
192M	D:/s/phone_backup/boot_b
96M	D:/s/phone_backup/vendor_boot_a
31M	D:/s/phone_backup/drivers/modules
31M	D:/s/phone_backup/drivers
[exit code: 0]
```
```sh
$ L=/d/s/phone_backup/linux; mkdir -p $L/rootfs/bin $L/rootfs/etc $L/rootfs/proc $L/rootfs/sys $L/initramfs; cat > $L/rootfs/bin/init <<'EOF' #!/bin/sh mount -t proc proc /proc 2>/dev/null mount -t sysfs sys /sys 2>/dev/null echo "linux rootfs boot" > /dev/conso
... (共 600 字符，截断)
```
```text
-rwxrwxrwx 1 <user>s None     4608 Dec 12 17:50 D:\s\phone_backup\linux\linux_rootfs.tar
[stderr]
niu: line 13: /d/s/phone_backup/linux/initramfs: Permission denied
ls: cannot access 'D:\s\phone_backup\linux\linux_initramfs.cpio': No such file or directory
[EXIT_CODE; effects: unknown; retry: after-input-change] Inspect the exit code and output, then correct the command or its inputs before retrying. Prior side effects may remain.
[exit code: 2]
```
*(exit code 2)*
```sh
$ L=/d/s/phone_backup/linux; find $L/initramfs -print | cpio -o -H newc > $L/linux_initramfs.cpio 2>&1 | tail -1; ls -l $L/linux_initramfs.cpio $L/linux_rootfs.tar
```
```text
-rwxrwxrwx 1 <user>s None     1033 Dec 12 17:50 D:\s\phone_backup\linux\linux_initramfs.cpio
-rwxrwxrwx 1 <user>s None     4608 Dec 12 17:50 D:\s\phone_backup\linux\linux_rootfs.tar
[exit code: 0]
```
```sh
$ D=461c1f3f; platform-tools/adb.exe -s $D reboot bootloader 2>&1 | tail -1; sleep 2; platform-tools/fastboot.exe devices 2>&1; echo "---getvar---"; platform-tools/fastboot.exe getvar all 2>&1 | head -20
```
```text
---getvar---
< waiting for any device >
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
(bootloader) battery-voltage:4301
(bootloader) version-baseband:
(bootloader) version-bootloader:
(bootloader) erase-block-size: 0x1000
(bootloader) logical-block-size: 0x1000
(bootloader) variant:SM8 UFS
(bootloader) partition-type:mdm1m9kefsc:raw
(bootloader) partition-size:mdm1m9kefsc: 0x100000
[exit code: 0]
```
```sh
$ phone_backup/boot_a
```
```text
[cwd: resolvedFrom=D:\s; cwdSource=workingDirectory.]
=== FILE: D:\s\phone_backup\boot_a (Hex) ===
[Notice: revision=c2208eda6c9abab7cb4d1b70603762b50bd72c843baebf81e8269fb8c4442d48; bytes=201326592; lineCount=null.]
0 | 41 4e 44 52 4f 49 44 21 10 70 23 03 b0 36 fb 02 84 01 00 1a 2c 06 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 03 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
[Notice: 1 item displayed; complete=false; TruncatedBy: worker-limit; nextOffset=9; omitted=201326464; matched=1; failed=0.]
```
```sh
$ {"file_path": "/d/s/phone_backup/linux/flash_linux.sh", "content": "#!/usr/bin/bash\n# 把备份的 boot + 驱动 + Linux rootfs/initramfs 做成 Linux 系统\n# 目标设备 461c1f3f，bootloader 已 unlocked\nD=461c1f3f\nFB=platfo
```
```text
<path>D:\d\s\phone_backup\linux\flash_linux.sh</path>
<type>file</type>
<content>
Created file
</content>
```
```sh
$ {"files": [{"path": "phone_backup", "description": "备份的 boot/dtbo/vendor_boot/vbmeta 分区与 vendor 驱动模块"}, {"path": "phone_backup/linux/linux_initramfs.cpio", "description": "Linux initramfs cpio 归档"}, {
```
```text
Error: Cannot present phone_backup: not a regular file
```
```sh
$ {"files": [{"path": "phone_backup/linux/linux_initramfs.cpio", "description": "Linux initramfs cpio 归档"}, {"path": "phone_backup/linux/linux_rootfs.tar", "description": "Linux rootfs tar 归档"}, {"path"
```
```text
Error: Cannot present phone_backup/linux/flash_linux.sh: file not found. Check the path, create the file if needed, and retry.
```
```sh
$ cat > /d/s/phone_backup/linux/flash_linux.sh <<'EOF' #!/usr/bin/bash D=461c1f3f; FB=platform-tools/fastboot.exe KERN=/d/s/phone_backup/linux/KERN.placeholder RAMDISK=/d/s/phone_backup/linux/linux_initramfs.cpio ROOTFS=/d/s/phone_backup/linux/linux_rootfs.tar #
... (共 450 字符，截断)
```
```text
-rwxrwxrwx 1 <user>s None      403 Dec 12 17:51 D:/s/phone_backup/linux/flash_linux.sh
[exit code: 0]
```
```sh
$ {"files": [{"path": "phone_backup/linux/linux_initramfs.cpio", "description": "Linux initramfs cpio 归档"}, {"path": "phone_backup/linux/linux_rootfs.tar", "description": "Linux rootfs tar 归档"}, {"path"
```
```text
Presented D:\s\phone_backup\linux\linux_initramfs.cpio
Presented D:\s\phone_backup\linux\linux_rootfs.tar
Presented D:\s\phone_backup\linux\flash_linux.sh
Presented D:\s\phone_backup\boot_a
```


## 轮次 8 · 12-12 17:53:39

```sh
$ {"queries": ["prebuilt arm64 kernel image fastboot boot qcom", "android boot kernel extract mkbootimg", "arm64 kernel Image download github"]}
```
```text
External web content follows.
### prebuilt arm64 kernel image fastboot boot qcom
Note: bing returned an invalid response (returned 0 results), using exa.
### android boot kernel extract mkbootimg
Note: bing returned an invalid response (returned 0 results), using exa.
Sources:
- [GitHub - qualcomm-linux/kmake-image: Docker setup for building the Linux kernel · GitHub](https://github.com/qualcomm-linux/kmake-image/tree/main) — Docker image for building the Linux kernel This project contains the recipe for a Docker image containing necessary tools for building the kernel, packaging boot.img (which contains kernel image along with dtb packed using mkbootimg tool) or efi.bin (which contains kernel image packed using ukify to
- [Handling Android Images](https://sx.ix5.org/info/handling-android-images/) — Unpack boot.img Get `android_bootimg_tools` and extract to `~/.local/bin`: `wget https://storage.googleapis.com/google-code-archive-downloads/v2/code.google.com/android-serialport-api/android_bootimg_tools.tar.gz /tmp/tools.tar.gz` `tar xzvf /tmp/tools.tar.gz -C ~/.local/bin/`
- [ARM64 _百
... (共 3432 字符，截断)
```
```sh
$ {"action": "fetch", "url": "https://storage.googleapis.com/google-code-archive-downloads/v2/code.google.com/android-serialport-api/android_bootimg_tools.tar.gz"}
```
```text
GET https://storage.googleapis.com/google-code-archive-downloads/v2/code.google.com/android-serialport-api/android_bootimg_tools.tar.gz → 200 (14048 bytes, node n35, 1 attempt)
```json
{
  "status": 200,
  "url": "https://storage.googleapis.com/google-code-archive-downloads/v2/code.google.com/android-serialport-api/android_bootimg_tools.tar.gz",
  "contentType": "application/octet-stream",
  "bytes": 14048,
  "node": "n35",
  "attempts": 1,
  "body": "\u001f�\b\u0000W3�N\u0000\u0003�Z}tSǕ\u001fI��\f�\u0016�N�\u0006AD0\u0001;��\u000eN���\u000e8`g�@\u0010��,��\u00135)\u0001��KGu��҄�e����dO҆=��\u0004�f\r\u0006L�$�N��e���=%Y;v\u001b�8�&$�ߝ�'==>���?��>������{�μy3OӲus8�\u0005Z��?�U�k����W̟[n�qUΟ3>���7w�����T�f�\u0015��(r��\t}J_���8\u001c���\u0004����C����.W�2�Œ�Vfc�\u001c�\u0014u\u000erm�(��\u001c,�����$6�c��� 9P�R\u000e�\u0014$\u001bR\u0003pC��R�\b<Q�,2�\u000bu)])f�\u0012�gv!/�����RZ���x��܊�\u0004�\u0012�(�\u0003�4Jڠ�G\u001d?lS�\u0005�5��?м/���\u000b�(*%��i��\u0007��b��_\u000b�ѿ!�\r\u0019�wW0�����4\u0018\b��ʢ�J!�K��Ս2�Bg��[(cG򞢾��\u0006o����:��G��\u0018Y��;ğ u�X9�S�,[�d��.��\u000f\u001a�
... (共 11792 字符，截断)
```
```sh
$ which curl wget 2>/dev/null; echo "---"; curl -sL -o /d/s/android_bootimg_tools.tar.gz "https://storage.googleapis.com/google-code-archive-downloads/v2/code.google.com/android-serialport-api/android_bootimg_tools.tar.gz" 2>&1 | tail -2; ls -l /d/s/android_boot
... (共 344 字符，截断)
```
```text
C:/Windows/system32/curl.exe
---
-rwxrwxrwx 1 <user>s None     7676 Dec 12 17:53 D:/s/android_bootimg_tools.tar.gz
mkbootimg
unpackbootimg
[exit code: 0]
```


## 轮次 12 · 12-13 02:01:22

```sh
$ which gcc aarch64-linux-gnu-gcc 2>/dev/null; echo "---linux source---"; ls /d/s 2>/dev/null | grep -i linux; echo "---boot_a header parse---"; python -c "b=open('D:/s/phone_backup/boot_a','rb').read(64); print('magic',b[:8]); print('field8',b[8:12].hex()); pri
... (共 322 字符，截断)
```
```text
---linux source---
---boot_a header parse---
magic b'ANDROID!'
field8 10702303
field12 b036fb02
field16 8401001a
[exit code: 0]
```
```sh
$ python -c "b=open('D:/s/phone_backup/boot_a','rb').read(64); import struct; ws=struct.unpack('<16i',b[:64]); print('words',ws); print('magic',b[:8]); print('field0',ws[0]); print('field1',ws[1]); print('field2',ws[2]); print('field3',ws[3])"
```
```text
words (1380208193, 558123343, 52654096, 50017968, 436208004, 1580, 0, 0, 0, 0, 3, 0, 0, 0, 0, 0)
magic b'ANDROID!'
field0 1380208193
field1 558123343
field2 52654096
field3 50017968
[exit code: 0]
```
```sh
$ python -c "b=open('D:/s/phone_backup/boot_a','rb').read(); import struct; ws=struct.unpack('<16i',b[:64]); sz=ws[2]; k=b[64:64+sz]; print('extract_size',sz); print('first16',k[:16].hex()); import math; ent=-(sum(f*mf for f,mf in zip([255]*255,[0]*0)))/255 if F
... (共 643 字符，截断)
```
```text
extract_size 52654096
first16 00000000000000000000000000000000
entropy 6.566237046347911
---try extract---
written 52654096
[exit code: 0]
```
```sh
$ python -c "b=open('D:/s/phone_backup/boot_a','rb').read(); import struct; ws=struct.unpack('<16i',b[:64]); sz=ws[2]; hd=ws[5]; print('hd',hd); open('D:/s/phone_backup/linux/KERN.extract2','wb').write(b[hd:hd+sz]); print('first16',b[hd:hd+16].hex())"
```
```text
hd 1580
first16 00000000000000000000000000000000
[exit code: 0]
```
```sh
$ arm64 kernel Image prebuilt download qcom
```
```text
Platform search (github):
<untrusted-web-content>
No results found.
</untrusted-web-content>
```
```sh
$ {"queries": ["prebuilt arm64 kernel Image download fastboot boot qcom", "arm64 kernel Image prebuilt github release", "android boot kernel extract unpackbootimg windows"]}
```
```text
External web content follows.
### prebuilt arm64 kernel Image download fastboot boot qcom
Note: bing returned an invalid response (returned 0 results), using exa.
### arm64 kernel Image prebuilt github release
Note: bing returned an invalid response (returned 0 results), using exa.
### android boot kernel extract unpackbootimg windows
Note: bing returned an invalid response (returned 0 results), using exa.
Sources:
- [Booting the Mainline Linux Kernel on Qualcomm Devices | Blog | Linaro](https://www.linaro.org/blog/let-s-boot-the-mainline-linux-kernel-on-qualcomm-devices/) — Vinod Koul Thursday, October 28, 2021 17 min read The current advanced state of the mainline Linux kernel for Qualcomm Snapdragon platforms is such that it is becoming easier to run an upstream Linux kernel flavor on a Qualcomm based device, such as a Snapdragon based development board or an actua (2021-10-28T00:00:00.000Z)
- [kernel-v6.18.56-full-r2](https://github.com/saiyam1814/kiac/releases/tag/kernel-v6.18.56-full-r2) — kernel-v6.18.56-full-r2 - Tag: kernel-v6.18.56-full-r2 - Repository: saiyam1814/kiac
- [u
... (共 3627 字符，截断)
```
```sh
$ {"action": "fetch", "url": "https://raw.githubusercontent.com/osm0sis/Android-Image-Kitchen/e7058a6e/unpackimg.bat"}
```
```text
GET https://raw.githubusercontent.com/osm0sis/Android-Image-Kitchen/e7058a6e/unpackimg.bat → 200 (13885 bytes, node n35, 1 attempt)
```json
{
  "status": 200,
  "url": "https://raw.githubusercontent.com/osm0sis/Android-Image-Kitchen/e7058a6e/unpackimg.bat",
  "contentType": "text/plain; charset=utf-8",
  "bytes": 13885,
  "node": "n35",
  "attempts": 1,
  "body": "@echo off\nsetlocal\nset CYGWIN=nodosfilewarning\n\nset \"aik=%~dp0\"\nset \"bin=%~dp0\\android_win_tools\"\nset \"cur=%cd%\"\n\nif \"%~1\" == \"--help\" echo usage: unpackimg.bat [--local] ^<file^> & goto end\nif \"%~1\" == \"--local\" (\n  set \"local=--local\"\n  shift\n) else (\n  %~d0\n  cd \"%~p0\"\n)\nif \"[%~1]\" == \"[]\" (\n  for /f \"delims=\" %%a in ('dir /b /o *.elf *.img *.sin 2^>nul') do (\n    if not \"%%a\" == \"aboot.img\" if not \"%%a\" == \"image-new.img\" if not \"%%a\" == \"unlokied-new.img\" if not \"%%a\" == \"unsigned-new.img\" (\n      set \"img=%%a\"\n      goto imgset\n    )\n  )\n) else (\n  set \"img=%~1\"\n)\n:imgset\nif \"[%img%]\" == \"[]\" goto noargs\nif exist \"%cur%\\%img%\" set \"img=%c
... (共 15852 字符，截断)
```
```sh
$ {"action": "fetch", "url": "https://api.github.com/repos/saiyam1814/kiac/releases/tags/kernel-v6.18.56-full-r2"}
```
```text
GET https://api.github.com/repos/saiyam1814/kiac/releases/tags/kernel-v6.18.56-full-r2 → 403 (280 bytes, node n27, 3 attempts)
```json
{
  "status": 403,
  "url": "https://api.github.com/repos/saiyam1814/kiac/releases/tags/kernel-v6.18.56-full-r2",
  "contentType": "application/json; charset=utf-8",
  "bytes": 280,
  "node": "n27",
  "attempts": 3,
  "body": "{\"message\":\"API rate limit exceeded for 80.174.118.148. (But here's the good news: Authenticated requests get a higher rate limit. Check out the documentation for more details.)\",\"documentation_url\":\"https://docs.github.com/rest/overview/resources-in-the-rest-api#rate-limiting\"}\n"
}
```
```
```sh
$ {"url": "https://github.com/saiyam1814/kiac/releases/tag/kernel-v6.18.56-full-r2"}
```
```text
Error: tool call timed out after 30000ms
```
```sh
$ D=461c1f3f; FB=platform-tools/fastboot.exe; $FB -s $D boot D:/s/phone_backup/linux/KERN.extract D:/s/phone_backup/linux/linux_initramfs.cpio 2>&1 | head -20
```
```text
< waiting for 461c1f3f>
[exit code: 0]
```
```sh
$ platform-tools/adb.exe devices; echo "---fastboot---"; platform-tools/fastboot.exe devices; echo "---reboot boot---"; platform-tools/adb.exe -s 461c1f3f reboot bootloader 2>&1 | tail -1; sleep 2; platform-tools/fastboot.exe devices; echo "---boot---"; platform
... (共 394 字符，截断)
```
```text
List of devices attached
192.168.1.9:5555	offline
---fastboot---
461c1f3f	 fastboot
---reboot boot---
error: device '461c1f3f' not found
461c1f3f	 fastboot
---boot---
creating boot image...
creating boot image - 52660224 bytes
Sending 'boot.img' (51426 KB)                      OKAY [  1.231s]
Booting                                            OKAY [  0.223s]
Finished. Total time: 1.531s
[exit code: 0]
```
```sh
$ platform-tools/fastboot.exe devices; echo "---getvar---"; platform-tools/fastboot.exe -s 461c1f3f getvar all 2>&1 | head -8
```
```text
461c1f3f	 fastboot
---getvar---
(bootloader) crc:1
(bootloader) DP:0xFF
(bootloader) token:***
(bootloader) cpuid:0x91a65943
(bootloader) parallel-download-flash:yes
(bootloader) anti:1
(bootloader) hw-revision:20001
(bootloader) unlocked:yes
[exit code: 0]
```
```sh
$ {"action": "fetch", "url": "https://github.com/saiyam1814/kiac/releases/tag/kernel-v6.18.56-full-r2"}
```
```text
GET https://github.com/saiyam1814/kiac/releases/tag/kernel-v6.18.56-full-r2 → 200 (150672 bytes, node n35, 1 attempt)
```json
{
  "status": 200,
  "url": "https://github.com/saiyam1814/kiac/releases/tag/kernel-v6.18.56-full-r2",
  "contentType": "text/html; charset=utf-8",
  "bytes": 150672,
  "node": "n35",
  "attempts": 1,
  "body": "\n\n\n\n\n  \n\n<!DOCTYPE html>\n<html\n  lang=\"en\"\n  \n  data-color-mode=\"auto\" data-light-theme=\"light\" data-dark-theme=\"dark\"\n  data-a11y-animated-images=\"system\" data-a11y-link-underlines=\"true\"\n  data-css-features=\"site_disable_smooth_scrolling\"\n  >\n\n\n\n\n  <head>\n    <meta charset=\"utf-8\">\n  <link rel=\"dns-prefetch\" href=\"https://github.githubassets.com\">\n  <link rel=\"dns-prefetch\" href=\"https://avatars.githubusercontent.com\">\n  <link rel=\"dns-prefetch\" href=\"https://github-cloud.s3.amazonaws.com\">\n  <link rel=\"dns-prefetch\" href=\"https://user-images.githubusercontent.com/\">\n  <link rel=\"preconnect\" href=\"https://github.githubassets.com\" crossorigin>\n  <link rel=\"preconnect\" href=\"https://avata
... (共 49929 字符，截断)
```
```sh
$ {"action": "fetch", "url": "https://github.com/saiyam1814/kiac/releases/expanded_assets/kernel-v6.18.56-full-r2"}
```
```text
GET https://github.com/saiyam1814/kiac/releases/expanded_assets/kernel-v6.18.56-full-r2 → 200 (15260 bytes, node n35, 1 attempt)
```json
{
  "status": 200,
  "url": "https://github.com/saiyam1814/kiac/releases/expanded_assets/kernel-v6.18.56-full-r2",
  "contentType": "text/html; charset=utf-8",
  "bytes": 15260,
  "node": "n35",
  "attempts": 1,
  "body": "<div data-view-component=\"true\" class=\"Box Box--condensed tmp-mt-3\">\n  \n  \n    <ul data-view-component=\"true\">\n        <li data-view-component=\"true\" class=\"Box-row d-flex flex-column flex-md-row\">      <div data-view-component=\"true\" class=\"d-flex flex-justify-start flex-items-center col-12 col-md-6\">\n        <span class=\"d-flex flex-items-start\">\n          <svg style=\"height: 1lh;\" aria-hidden=\"true\" data-component=\"Octicon\" height=\"16\" viewBox=\"0 0 16 16\" version=\"1.1\" width=\"16\" data-view-component=\"true\" class=\"octicon octicon-package color-fg-muted mr-2 tmp-mr-2 flex-shrink-0\">\n    <path d=\"m8.878.392 5.25 3.045c.54.314.872.89.872 1.514v6.098a1.75 1.75 0 0 1-.872 1.514l-5.25 3.045a1.
... (共 16182 字符，截断)
```
```sh
$ curl -sL -o D:/s/phone_backup/linux/KERN.prebuilt "https://github.com/saiyam1814/kiac/releases/download/kernel-v6.18.56-full-r2/kiac-kernel-6.18.56-full" 2>&1 | tail; ls -l D:/s/phone_backup/linux/KERN.prebuilt 2>/dev/null; wc -c D:/s/phone_backup/linux/KERN.p
... (共 358 字符，截断)
```
```text
---sha---
[EXIT_CODE; effects: unknown; retry: after-input-change] Inspect the exit code and output, then correct the command or its inputs before retrying. Prior side effects may remain.
[exit code: 1]
```
*(exit code 1)*
```sh
$ curl -sL --max-time 120 -o D:/s/phone_backup/linux/KERN.prebuilt "https://github.com/saiyam1814/kiac/releases/download/kernel-v6.18.56-full-r2/kiac-kernel-6.18.56-full" 2>&1 | tail -3; ls -l D:/s/phone_backup/linux/KERN.prebuilt 2>/dev/null; wc -c D:/s/phone_b
... (共 297 字符，截断)
```
```text
(no output)
[EXIT_CODE; effects: unknown; retry: after-input-change] Inspect the exit code and output, then correct the command or its inputs before retrying. Prior side effects may remain.
[exit code: 1]
```
*(exit code 1)*
```sh
$ curl -sL --proxy http://127.0.0.1:63193 --max-time 180 -o D:/s/phone_backup/linux/KERN.prebuilt "https://github.com/saiyam1814/kiac/releases/download/kernel-v6.18.56-full-r2/kiac-kernel-6.18.56-full" 2>&1 | tail -3; ls -l D:/s/phone_backup/linux/KERN.prebuilt 
... (共 389 字符，截断)
```
```text
-rwxrwxrwx 1 <user>s None 39885312 Dec 13 01:59 D:/s/phone_backup/linux/KERN.prebuilt
39885312 D:/s/phone_backup/linux/KERN.prebuilt
34a31c1719eb8b120f406dcf23ec3f90f22c5da60be163b572fd42ad4a50e2e1  D:/s/phone_backup/linux/KERN.prebuilt
[exit code: 0]
```
```sh
$ D=461c1f3f; FB=platform-tools/fastboot.exe; $FB -s $D boot D:/s/phone_backup/linux/KERN.prebuilt D:/s/phone_backup/linux/linux_initramfs.cpio 2>&1 | head -20; echo "---post---"; sleep 3; platform-tools/fastboot.exe devices; platform-tools/adb.exe devices
```
```text
creating boot image...
creating boot image - 39890944 bytes
Sending 'boot.img' (38956 KB)                      OKAY [  0.914s]
Booting                                            FAILED (remote: 'Failed to load/authenticate boot image: Load Error')
fastboot: error: Command failed
---post---
461c1f3f	 fastboot
List of devices attached
[exit code: 0]
```
```sh
$ cat D:/s/phone_backup/linux/KERN.prebuilt D:/s/phone_backup/dtbo_a > D:/s/phone_backup/linux/KERN.withdtb 2>&1 | tail; ls -l D:/s/phone_backup/linux/KERN.withdtb; D=461c1f3f; FB=platform-tools/fastboot.exe; $FB -s $D boot D:/s/phone_backup/linux/KERN.withdtb D
... (共 319 字符，截断)
```
```text
-rwxrwxrwx 1 <user>s None 73439744 Dec 13 02:00 D:/s/phone_backup/linux/KERN.withdtb
< waiting for 461c1f3f>
creating boot image...
creating boot image - 73445376 bytes
Sending 'boot.img' (71724 KB)                      OKAY [  1.686s]
Booting                                            OKAY [  0.223s]
Finished. Total time: 2.071s
[exit code: 0]
```
```sh
$ sleep 3; platform-tools/adb.exe devices; echo "---fastboot---"; platform-tools/fastboot.exe devices; echo "---shell---"; platform-tools/adb.exe -s 461c1f3f shell "echo linux; cat /proc/version" 2>&1 | head -5
```
```text
List of devices attached
---fastboot---
461c1f3f	 fastboot
---shell---
adb.exe: device '461c1f3f' not found
[exit code: 0]
```


## 轮次 13 · 12-13 02:07:54

```sh
$ D=461c1f3f; FB=platform-tools/fastboot.exe; $FB -s $D reboot 2>&1 | head -5; sleep 3; platform-tools/adb.exe devices; echo "---pull adbd---"; platform-tools/adb.exe -s 461c1f3f pull /system/bin/adbd D:/s/phone_backup/linux/adbd 2>&1 | tail -2; ls -l D:/s/phone
... (共 290 字符，截断)
```
```text
Rebooting                                          OKAY [  0.000s]
Finished. Total time: 0.001s
List of devices attached
---pull adbd---
adb: error: failed to get feature set: device '461c1f3f' not found
[EXIT_CODE; effects: unknown; retry: after-input-change] Inspect the exit code and output, then correct the command or its inputs before retrying. Prior side effects may remain.
[exit code: 2]
```
*(exit code 2)*
```sh
$ {"queries": ["adbd prebuilt arm64 binary download", "android adbd source build arm64", "adb daemon adbd github raw"]}
```
```text
Error: search timed out after 30s
```
```sh
$ adbd prebuilt arm64 binary download android adb daemon
```
```text
Search (exa):
<untrusted-web-content>
- [adbd 34.0.5-12 - Debian - pkgdex.org](https://pkgdex.org/debian/13/aarch64/main/adbd_34.0.5-12.deb.html) - adbd 34.0.5-12 - Debian - pkgdex.org For copyright reports, email support@pkgdex.org with the listing URL and the disputed material or source. # adbd
- [Index of /ubuntu-ports/ubuntu-ports/pool/universe/a/android-platform-tools/](https://mirror.docker.ru/ubuntu-ports/ubuntu-ports/pool/universe/a/android-platform-tools/) - Index of /ubuntu-ports/ubuntu-ports/pool/universe/a/android-platform-tools/ ``` ../
- [Index of /debian/pool/main/a/android-platform-tools](http://ftp.debian.org/debian/pool/main/a/android-platform-tools/) - Index of /debian/pool/main/a/android-platform-tools # Index of /debian/pool/main/a/android-platform-tools | | Name | Last modified | Size |
- [amirghm/android-sdk-tools-arm64](https://github.com/amirghm/android-sdk-tools-arm64) - Android SDK tools for ARM64, with pinned build scripts, compatibility patches, and ready-to-use binaries for Termux and Linux ARM64. - Created: 2026-10-09T17:11:34Z ## README
- [binary/arm64
... (共 1309 字符，截断)
```


## 轮次 14 · 12-13 02:17:30

```sh
$ platform-tools/adb.exe devices; platform-tools/fastboot.exe devices; echo "---elf deps---"; python - <<'PY' import struct d=open('D:/s/phone_backup/linux/adbd','rb').read() print('class',d[4],'machine',hex(struct.unpack_from('<H',d,18)[0])) # parse ELF64 e_pho
... (共 1329 字符，截断)
```
```text
List of devices attached
461c1f3f	 fastboot
---elf deps---
class 2 machine 0xb7
INTERP /lib/ld-linux-aarch64.so.1
NEEDED ['112basic_stringIcSt11char_traitsIcESaIcEE9_M_mutateEmmPKcm', 'ngIcSt11char_traitsIcESaIcEE9_M_mutateEmmPKcm', 'sIcESaIcEE9_M_mutateEmmPKcm', 'teEmmPKcm', 'ndroid4base11GetPropertyERKNSt7__cxx1112basic_stringIcSt11char_traitsIcESaIcEEES8_', 'tPropertyERKNSt7__cxx1112basic_stringIcSt11char_traitsIcESaIcEEES8_', 'NSt7__cxx1112basic_stringIcSt11char_traitsIcESaIcEEES8_', '2basic_stringIcSt11char_traitsIcESaIcEEES8_', '', '1char_traitsIcESaIcEEES8_', 'roid4base17GetExecutablePathB5cxx11Ev', 'IcESaIcEEES8_', 'xx11Ev', '', 'torINSt7__cxx1112basic_stringIcSt11char_traitsIcESaIcEEESaIS5_EE17_M_realloc_appendIJS5_EEEvDpOT_', 'ic_ostreamIT_T0_ES6_PKS3_l', 'eD1Ev']
ALL tags ['0x1d', '0x1', '0x1', '0x1', '0x1', '0x1', '0x1', '0x1', '0x1', '0x1', '0x1', '0x1', '0x1', '0x1', '0x1', '0x1', '0x1', '0x1', '0x1e', '0x6ffffffb']
[exit code: 0]
```
```sh
$ {"action": "fetch", "url": "https://wiki.postmarketos.org/wiki/Xiaomi_11T_Pro_(xiaomi-thyme)"}
```
```text
GET https://wiki.nura.eco/wiki/Xiaomi_11T_Pro_(xiaomi-thyme) → 404 (25252 bytes, node n35, 1 attempt)
```json
{
  "status": 404,
  "url": "https://wiki.nura.eco/wiki/Xiaomi_11T_Pro_(xiaomi-thyme)",
  "contentType": "text/html; charset=UTF-8",
  "bytes": 25252,
  "node": "n35",
  "attempts": 1,
  "body": "<!DOCTYPE html>\n<html class=\"client-nojs vector-feature-language-in-header-enabled vector-feature-language-in-main-page-header-disabled vector-feature-sticky-header-disabled vector-feature-page-tools-pinned-disabled vector-feature-toc-pinned-clientpref-1 vector-feature-main-menu-pinned-disabled vector-feature-limited-width-clientpref-1 vector-feature-limited-width-content-enabled vector-feature-custom-font-size-clientpref-0 vector-feature-appearance-pinned-clientpref-1 vector-feature-night-mode-disabled skin-theme-clientpref-day vector-toc-not-available\" lang=\"en\" dir=\"ltr\">\n<head>\n<meta charset=\"UTF-8\">\n<title>Xiaomi 11T Pro (xiaomi-thyme) - Nura Wiki</title>\n<script>(function(){var className=\"client-js vector-feature-language-in-header-enabled vector-feature-language-
... (共 27989 字符，截断)
```
```sh
$ cat > D:/s/parse_boot.py <<'PYEOF' import struct,os b=open('D:/s/phone_backup/boot_a','rb').read() print('magic',b[:8]) # header v3: magic8 kernel_size4 ramdisk_size4 os_version4 header_size4 reserved16 header_version4 cmdline1536 ks,rs,osv,hs=struct.unpack_fr
... (共 901 字符，截断)
```
```text
magic b'ANDROID!'
kernel_size 52654096 ramdisk_size 50017968 os_version 0x1a000184 header_size 1580 header_version 3
offset kernel 4096 offset ramdisk 52662272
kernel head 0000a614000000000000080000000000 ramdisk head 1f8b080000000000
wrote 52654096 50017968
[exit code: 0]
```
```sh
$ cd /d/s/phone_backup/linux; python - <<'PY' d=open('KERN.prebuilt','rb').read() for key in [b'CONFIG_USB_CONFIGFS', b'CONFIG_USB_G_SERIAL', b'CONFIG_USB_F_SERIAL', b'CONFIG_USB_CONFIGFS_SERIAL', b'CONFIG_USB_F_FS', b'CONFIG_USB_CONFIGFS_F_FS', b'CONFIG_USB_F_R
... (共 467 字符，截断)
```
```text
CONFIG_USB_CONFIGFS -> NOT FOUND
CONFIG_USB_G_SERIAL -> NOT FOUND
CONFIG_USB_F_SERIAL -> NOT FOUND
CONFIG_USB_CONFIGFS_SERIAL -> NOT FOUND
CONFIG_USB_F_FS -> NOT FOUND
CONFIG_USB_CONFIGFS_F_FS -> NOT FOUND
CONFIG_USB_F_RNDIS -> NOT FOUND
CONFIG_USB_DWC3 -> NOT FOUND
CONFIG_IKCONFIG -> NOT FOUND
CONFIG_VT -> NOT FOUND
CONFIG_SERIAL_8250 -> NOT FOUND
[exit code: 0]
```
```sh
$ platform-tools/fastboot.exe -s 461c1f3f reboot 2>&1 | tail -2; sleep 12; platform-tools/adb.exe devices; echo "---wait more---"; sleep 10; platform-tools/adb.exe devices
```
```text
Rebooting                                          OKAY [  0.001s]
Finished. Total time: 0.003s
List of devices attached
---wait more---
List of devices attached
[exit code: 0]
```


## 轮次 15 · 12-13 02:25:36

```sh
$ platform-tools/fastboot.exe devices; echo "---adb---"; platform-tools/adb.exe devices; echo "---net adb---"; platform-tools/adb.exe connect 192.168.1.9:5555 2>&1 | tail -2
```
```text
---adb---
List of devices attached
461c1f3f	device
192.168.1.9:5555	device
---net adb---
already connected to 192.168.1.9:5555
[exit code: 0]
```
```sh
$ cd /d/s; curl -sL --proxy http://127.0.0.1:63193 --max-time 90 -o busybox.deb "http://ftp.debian.org/debian/pool/main/b/busybox/busybox-static_1.38.0-3+b2_arm64.deb"; ls -l busybox.deb; cat > D:/s/bb.py <<'PY' import lzma,tarfile,io b=open('D:/s/busybox.deb','
... (共 1062 字符，截断)
```
```text
-rwxrwxrwx 1 <user>s None   858068 Dec 13 02:21 busybox.deb
busybox 1980720
-rwxrwxrwx 1 <user>s None  1980720 Dec 13 02:21 D:/s/phone_backup/linux/busybox
kernel head 0000a61400000000 raw?
[exit code: 0]
```
```sh
$ {"action": "fetch", "url": "https://images.linuxcontainers.org/images/debian/bookworm/arm64/default/"}
```
```text
GET https://images.linuxcontainers.org/images/debian/bookworm/arm64/default/ → 200 (575 bytes, node n35, 1 attempt)
```json
{
  "status": 200,
  "url": "https://images.linuxcontainers.org/images/debian/bookworm/arm64/default/",
  "contentType": "text/html",
  "bytes": 575,
  "node": "n35",
  "attempts": 1,
  "body": "<html>\r\n<head><title>Index of /images/debian/bookworm/arm64/default/</title></head>\r\n<body>\r\n<h1>Index of /images/debian/bookworm/arm64/default/</h1><hr><pre><a href=\"../\">../</a>\r\n<a href=\"20261210_05%3A24/\">20261210_05:24/</a>                                    10-Dec-2026 07:09                   -\r\n<a href=\"20261211_05%3A24/\">20261211_05:24/</a>                                    11-Dec-2026 06:56                   -\r\n<a href=\"20261212_05%3A24/\">20261212_05:24/</a>                                    12-Dec-2026 06:59                   -\r\n</pre><hr></body>\r\n</html>\r\n"
}
```
```
```sh
$ {"action": "fetch", "url": "https://images.linuxcontainers.org/images/debian/bookworm/arm64/default/20261212_05:24/"}
```
```text
GET https://images.linuxcontainers.org/images/debian/bookworm/arm64/default/20261212_05:24/ → 200 (2687 bytes, node n35, 1 attempt)
```json
{
  "status": 200,
  "url": "https://images.linuxcontainers.org/images/debian/bookworm/arm64/default/20261212_05:24/",
  "contentType": "text/html",
  "bytes": 2687,
  "node": "n35",
  "attempts": 1,
  "body": "<html>\r\n<head><title>Index of /images/debian/bookworm/arm64/default/20261212_05:24/</title></head>\r\n<body>\r\n<h1>Index of /images/debian/bookworm/arm64/default/20261212_05:24/</h1><hr><pre><a href=\"../\">../</a>\r\n<a href=\"SHA256SUMS\">SHA256SUMS</a>                                         12-Dec-2026 06:59                 743\r\n<a href=\"SHA256SUMS.asc\">SHA256SUMS.asc</a>                                     12-Dec-2026 06:59                 833\r\n<a href=\"build.log\">build.log</a>                                          12-Dec-2026 06:56               97231\r\n<a href=\"build.log.asc\">build.log.asc</a>                                      12-Dec-2026 06:59                 833\r\n<a href=\"delta-20261211_05%3A24.qcow2.vcdiff\
... (共 3139 字符，截断)
```
```sh
$ D=461c1f3f; platform-tools/adb.exe -s $D shell "df -h /data | tail -1; su -c 'id -u'" 2>&1; echo "---download rootfs---"; cd /d/s; time curl -sL --proxy http://127.0.0.1:63193 --max-time 600 -o debian-arm64.tar.xz "https://images.linuxcontainers.org/images/deb
... (共 343 字符，截断)
```
```text
/dev/block/dm-33 225G  17G  208G   8% /data/user/0
/system/bin/sh: su: inaccessible or not found
---download rootfs---
-rwxrwxrwx 1 <user>s None 94933420 Dec 13 02:22 debian-arm64.tar.xz
[stderr]
real	0m38.568s
user	0m0.047s
sys	0m0.203s
[exit code: 0]
```
```sh
$ D=461c1f3f; A=platform-tools/adb.exe; $A -s $D shell "getprop ro.boot.slot_suffix; getprop ro.build.type; getprop ro.debuggable; getprop ro.secure"; echo "---adb root---"; $A -s $D root 2>&1 | head -3; sleep 2; $A -s $D shell "id" 2>&1 | head -2
```
```text
_a
user
0
1
---adb root---
adbd cannot run as root in production builds
uid=2000(shell) gid=2000(shell) groups=2000(shell),1004(input),1007(log),1011(adb),1015(sdcard_rw),1028(sdcard_r),1078(ext_data_rw),1079(ext_obb_rw),3001(net_bt_admin),3002(net_bt),3003(inet),3006(net_bw_stats),3009(readproc),3011(uhid),3012(readtracefs) context=u:r:shell:s0
[exit code: 0]
```
```sh
$ D=461c1f3f; A=platform-tools/adb.exe; $A -s $D shell "pm list packages 2>/dev/null | grep -i -E 'magisk|kernelsu|apatch'" 2>&1; echo "---slot---"; $A -s $D shell "getprop ro.boot.slot_suffix; getprop ro.boot.verifiedbootstate" 2>&1; echo "---sdcard---"; $A -s 
... (共 300 字符，截断)
```
```text
package:com.topjohnwu.magisk
---slot---
_a
green
---sdcard---
Alarms
Android
Audiobooks
DCIM
Documents
OK
[exit code: 0]
```
```sh
$ D=461c1f3f; A=platform-tools/adb.exe; $A -s $D shell "ls -d /data/adb 2>&1; ls /data/adb/modules 2>&1 | head; getprop | grep -i magisk" 2>&1 | head -10; echo "---magisk version---"; $A -s $D shell "dumpsys package com.topjohnwu.magisk | grep -E 'versionName|fi
... (共 291 字符，截断)
```
```text
ls: /data/adb: Permission denied
ls: /data/adb/modules: Permission denied
---magisk version---
    versionName=28.1
      firstInstallTime=2026-12-04 21:45:23
[exit code: 0]
```
```sh
$ cd /d/s/phone_backup/linux; rm -rf irdir; mkdir -p irdir/bin irdir/proc irdir/sys irdir/dev irdir/tmp irdir/sysroot; cp busybox irdir/bin/busybox; chmod 755 irdir/bin/busybox; cat > irdir/init <<'EOF' #!/bin/busybox sh /bin/busybox mount -t proc none /proc /bi
... (共 874 字符，截断)
```
```text
irdir:
total 1
drwxrwxrwx 1 <user>s None   0 Dec 13 02:24 bin
drwxrwxrwx 1 <user>s None   0 Dec 13 02:24 dev
-rwxrwxrwx 1 <user>s None 355 Dec 13 02:24 init
drwxrwxrwx 1 <user>s None   0 Dec 13 02:24 proc
drwxrwxrwx 1 <user>s None   0 Dec 13 02:24 sys
drwxrwxrwx 1 <user>s None   0 Dec 13 02:24 sysroot
drwxrwxrwx 1 <user>s None   0 Dec 13 02:24 tmp
irdir/bin:
total 1935
-rwxrwxrwx 1 <user>s None 1980720 Dec 13 02:24 busybox
---cpio---
CPIO=C:\Users\<user>\.dsh\dsh-ops\shells\niubash-prepared\e3765d439d5d873f50e910706e380ece9fa29d6349c02cf383cb54aeae4e4701\winuxcmd\usr\bin\cpio.exe
-rwxrwxrwx 1 <user>s None  1982464 Dec 13 02:24 initramfs_busybox.cpio
[exit code: 0]
```
```sh
$ D=461c1f3f; FB=platform-tools/fastboot.exe; A=platform-tools/adb.exe; $A -s $D reboot bootloader 2>&1|tail -1; sleep 3; $FB -s $D getvar current-slot 2>&1 | head -3; $FB -s $D getvar slot-count 2>&1 | head -2
```
```text
< waiting for 461c1f3f>
current-slot: a
Finished. Total time: 0.004s
slot-count: 2
Finished. Total time: 0.002s
[exit code: 0]
```
```sh
$ D=461c1f3f; FB=platform-tools/fastboot.exe; echo "--- try slot b ---"; $FB -s $D --set-active=b 2>&1 | tail -2; $FB -s $D reboot 2>&1 | tail -1; sleep 15; platform-tools/adb.exe devices; echo "--- su on b? ---"; platform-tools/adb.exe -s $D shell "getprop ro.b
... (共 304 字符，截断)
```
```text
--- try slot b ---
Setting current slot to 'b'                        OKAY [  0.035s]
Finished. Total time: 0.037s
Finished. Total time: 0.000s
List of devices attached
--- su on b? ---
adb.exe: device '461c1f3f' not found
[exit code: 0]
```
```sh
$ sleep 20; platform-tools/adb.exe devices; platform-tools/fastboot.exe devices; echo "--- net ---"; platform-tools/adb.exe connect 192.168.1.9:5555 2>&1|tail -1; platform-tools/adb.exe devices
```
```text
Error: tool call aborted
```

