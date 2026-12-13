#!/bin/sh
set -e
cat > /tmp/touchbridge.c <<'CEOF'
#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <fcntl.h>
#include <unistd.h>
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

static int find_event(char *out, size_t len, const char *name)
{
	DIR *d = opendir("/sys/class/input");
	struct dirent *de;
	if (!d) return -1;
	while ((de = readdir(d))) {
		if (strncmp(de->d_name, "event", 5)) continue;
		char p[320], buf[128];
		snprintf(p, sizeof(p), "/sys/class/input/%s/device/name", de->d_name);
		FILE *f = fopen(p, "r");
		if (!f) continue;
		int hit = 0;
		if (fgets(buf, sizeof(buf), f)) {
			buf[strcspn(buf, "\n")] = 0;
			if (!strcmp(buf, name)) hit = 1;
		}
		fclose(f);
		if (hit) {
			snprintf(out, len, "/dev/input/%s", de->d_name);
			closedir(d);
			return 0;
		}
	}
	closedir(d);
	return -1;
}

static void em(int fd, int type, int code, int val)
{
	struct input_event o;
	memset(&o, 0, sizeof(o));
	o.type = type; o.code = code; o.value = val;
	if (write(fd, &o, sizeof(o)) != sizeof(o)) { }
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
	if (write(ufd, &udev, sizeof(udev)) != sizeof(udev)) { perror("write udev"); return 1; }
	if (ioctl(ufd, UI_DEV_CREATE) < 0) { perror("UI_DEV_CREATE"); return 1; }
	fprintf(stderr, "created thyme-touch\n");

	char node[128];
	int t;
	for (t = 0; t < 20; t++) {
		if (find_event(node, sizeof(node), "thyme-touch") == 0) break;
		usleep(100000);
	}
	if (t < 20) {
		unlink("/dev/input/thyme-touch");
		if (symlink(node, "/dev/input/thyme-touch") == 0)
			fprintf(stderr, "symlink /dev/input/thyme-touch -> %s\n", node);
	}

	int down = 0, was_down = 0, x = 0, y = 0;
	struct input_event ev;
	for (;;) {
		fd_set rf;
		FD_ZERO(&rf); FD_SET(ifd, &rf);
		struct timeval tv = { 0, 20000 };
		if (select(ifd + 1, &rf, NULL, NULL, &tv) <= 0) continue;
		while (read(ifd, &ev, sizeof(ev)) == sizeof(ev)) {
			if (ev.type == EV_ABS) {
				if (ev.code == ABS_MT_POSITION_X || ev.code == ABS_X) {
					if (ev.value != x) { x = ev.value; }
				} else if (ev.code == ABS_MT_POSITION_Y || ev.code == ABS_Y) {
					if (ev.value != y) { y = ev.value; }
				}
			} else if (ev.type == EV_KEY && ev.code == BTN_TOUCH) {
				down = ev.value ? 1 : 0;
			} else if (ev.type == EV_SYN && ev.code == SYN_REPORT) {
				if (down) {
					em(ufd, EV_ABS, ABS_X, x);
					em(ufd, EV_ABS, ABS_Y, y);
					em(ufd, EV_KEY, BTN_TOUCH, 1);
					em(ufd, EV_KEY, BTN_LEFT, 1);
					em(ufd, EV_SYN, SYN_REPORT, 0);
					was_down = 1;
				} else if (was_down) {
					em(ufd, EV_KEY, BTN_LEFT, 0);
					em(ufd, EV_KEY, BTN_TOUCH, 0);
					em(ufd, EV_SYN, SYN_REPORT, 0);
					fprintf(stderr, "release at %d,%d\n", x, y);
					was_down = 0;
				}
			}
		}
	}
	return 0;
}
CEOF
gcc -O2 -Wno-unused-result -o /usr/local/bin/touchbridge.new /tmp/touchbridge.c 2>&1 | grep -E "error" | head -5
mv /usr/local/bin/touchbridge.new /usr/local/bin/touchbridge
echo "compiled v3"
pkill -x touchbridge 2>/dev/null || true
sleep 1
setsid /usr/local/bin/touchbridge /dev/input/event3 >/tmp/touchbridge.log 2>&1 </dev/null &
sleep 2
tail -3 /tmp/touchbridge.log
/usr/local/bin/desktop restart
sleep 8
grep -iE "thyme-touch" /tmp/xorg.log | grep -iE "Found|Configuring|initialized|Adding" | tail -4
echo "--- dev state ---"; DISPLAY=:0 xinput query-state 6 2>&1 | tail -4
echo "--- pointer ---"; DISPLAY=:0 xdotool getmouselocation
