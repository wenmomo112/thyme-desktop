#!/bin/sh
# 修复触控：内核 fts 只上报 ABS_MT_*，xf86-evdev 会当成"相对轴鼠标"从而完全不动。
# 方案：写一个 uinput 桥，把 MT 事件翻译成 单点绝对坐标 + BTN_LEFT，X 就能正常用。
set -e

echo "== 0. 环境 =="
ls -l /dev/uinput 2>/dev/null || echo "no /dev/uinput"
modprobe uinput 2>/dev/null || true
ls -l /dev/uinput 2>/dev/null || echo "still no uinput"
which gcc cc 2>/dev/null || echo "no gcc"

echo "== 1. 写源码 =="
cat > /tmp/touchbridge.c <<'CEOF'
#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <fcntl.h>
#include <unistd.h>
#include <errno.h>
#include <dirent.h>
#include <sys/ioctl.h>
#include <linux/input.h>
#include <linux/uinput.h>

static int absmax(int fd, unsigned code, int def)
{
	struct input_absinfo ai;
	if (ioctl(fd, EVIOCGABS(code), &ai) == 0 && ai.maximum > 0)
		return ai.maximum;
	return def;
}

/* 在 /sys/class/input 里找名字为 name 的 event 节点 */
static int find_event(char *out, size_t len, const char *name)
{
	DIR *d = opendir("/sys/class/input");
	struct dirent *de;
	int found = 0;
	if (!d) return -1;
	while ((de = readdir(d))) {
		if (strncmp(de->d_name, "event", 5)) continue;
		char p[256], buf[128];
		snprintf(p, sizeof(p), "/sys/class/input/%s/device/name", de->d_name);
		FILE *f = fopen(p, "r");
		if (!f) continue;
		if (fgets(buf, sizeof(buf), f)) {
			buf[strcspn(buf, "\n")] = 0;
			if (!strcmp(buf, name)) {
				snprintf(out, len, "/dev/input/%s", de->d_name);
				found = 1;
				fclose(f);
				break;
			}
		}
		fclose(f);
	}
	closedir(d);
	return found ? 0 : -1;
}

int main(int argc, char **argv)
{
	const char *src = argc > 1 ? argv[1] : "/dev/input/event3";
	int ifd = open(src, O_RDONLY | O_NONBLOCK);
	if (ifd < 0) { perror("open src"); return 1; }

	int maxx = absmax(ifd, ABS_MT_POSITION_X, 1080);
	int maxy = absmax(ifd, ABS_MT_POSITION_Y, 2340);
	fprintf(stderr, "src=%s max=%d,%d\n", src, maxx, maxy);

	int ufd = open("/dev/uinput", O_WRONLY | O_NONBLOCK);
	if (ufd < 0) { perror("open uinput"); return 1; }

	ioctl(ufd, UI_SET_EVBIT, EV_KEY);
	ioctl(ufd, UI_SET_EVBIT, EV_ABS);
	ioctl(ufd, UI_SET_EVBIT, EV_SYN);
	ioctl(ufd, UI_SET_KEYBIT, BTN_LEFT);
	ioctl(ufd, UI_SET_KEYBIT, BTN_TOUCH);
	ioctl(ufd, UI_SET_KEYBIT, BTN_TOOL_FINGER);
	ioctl(ufd, UI_SET_ABSBIT, ABS_X);
	ioctl(ufd, UI_SET_ABSBIT, ABS_Y);
#ifdef UI_SET_PROPBIT
	ioctl(ufd, UI_SET_PROPBIT, INPUT_PROP_DIRECT);
#endif

	struct uinput_user_dev udev;
	memset(&udev, 0, sizeof(udev));
	snprintf(udev.name, sizeof(udev.name), "thyme-touch");
	udev.id.bustype = BUS_VIRTUAL;
	udev.id.vendor = 0x1234;
	udev.id.product = 0x5678;
	udev.absmin[ABS_X] = 0;  udev.absmax[ABS_X] = maxx;
	udev.absmin[ABS_Y] = 0;  udev.absmax[ABS_Y] = maxy;
	udev.absfuzz[ABS_X] = 0; udev.absfuzz[ABS_Y] = 0;
	udev.absflat[ABS_X] = 0;  udev.absflat[ABS_Y] = 0;
	if (write(ufd, &udev, sizeof(udev)) != sizeof(udev)) { perror("write udev"); return 1; }
	if (ioctl(ufd, UI_DEV_CREATE) < 0) { perror("UI_DEV_CREATE"); return 1; }
	fprintf(stderr, "created thyme-touch\n");

	/* 建一个稳定软链，xorg.conf 用它 */
	char node[128];
	int tries;
	for (tries = 0; tries < 20; tries++) {
		if (find_event(node, sizeof(node), "thyme-touch") == 0) break;
		usleep(100000);
	}
	if (tries < 20) {
		unlink("/dev/input/thyme-touch");
		if (symlink(node, "/dev/input/thyme-touch") == 0)
			fprintf(stderr, "symlink /dev/input/thyme-touch -> %s\n", node);
	} else {
		fprintf(stderr, "warn: event node not found for thyme-touch\n");
	}

	int down = 0, x = maxx / 2, y = maxy / 2;
	struct input_event ev;
	for (;;) {
		fd_set rf;
		FD_ZERO(&rf); FD_SET(ifd, &rf);
		struct timeval tv = { 0, 20000 };
		if (select(ifd + 1, &rf, NULL, NULL, &tv) <= 0) continue;
		while (read(ifd, &ev, sizeof(ev)) == sizeof(ev)) {
			if (ev.type == EV_ABS) {
				if (ev.code == ABS_MT_POSITION_X || ev.code == ABS_X) x = ev.value;
				else if (ev.code == ABS_MT_POSITION_Y || ev.code == ABS_Y) y = ev.value;
			} else if (ev.type == EV_KEY) {
				if (ev.code == BTN_TOUCH) down = ev.value ? 1 : 0;
			} else if (ev.type == EV_SYN && ev.code == SYN_REPORT) {
				struct input_event o;
				memset(&o, 0, sizeof(o));
				o.type = EV_ABS;
				o.code = ABS_X; o.value = x;
				write(ufd, &o, sizeof(o));
				o.code = ABS_Y; o.value = y;
				write(ufd, &o, sizeof(o));
				o.type = EV_KEY; o.code = BTN_TOOL_FINGER; o.value = down;
				write(ufd, &o, sizeof(o));
				o.code = BTN_TOUCH; o.value = down;
				write(ufd, &o, sizeof(o));
				o.code = BTN_LEFT; o.value = down;
				write(ufd, &o, sizeof(o));
				o.type = EV_SYN; o.code = SYN_REPORT; o.value = 0;
				write(ufd, &o, sizeof(o));
			}
		}
	}
	return 0;
}
CEOF
wc -l /tmp/touchbridge.c

if ! which gcc >/dev/null 2>&1; then
	echo "== 2. 装 gcc =="
	apt-get install -y --no-install-recommends gcc libc6-dev >/tmp/apt-gcc.log 2>&1 || tail -5 /tmp/apt-gcc.log
fi
gcc -O2 -o /usr/local/bin/touchbridge /tmp/touchbridge.c && echo "compiled ok"
ls -l /usr/local/bin/touchbridge

echo "== 3. 启动桥 =="
pkill -x touchbridge 2>/dev/null || true
sleep 1
setsid /usr/local/bin/touchbridge /dev/input/event3 >/tmp/touchbridge.log 2>&1 < /dev/null &
sleep 2
tail -5 /tmp/touchbridge.log
ls -l /dev/input/thyme-touch 2>&1
grep -E "^(N|H):" /proc/bus/input/devices | tail -6
