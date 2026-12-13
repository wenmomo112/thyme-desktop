#!/bin/sh
set -e
cat > /tmp/inj2.c <<'CEOF'
#define _GNU_SOURCE
#include <stdio.h>
#include <string.h>
#include <fcntl.h>
#include <unistd.h>
#include <linux/input.h>
#include <linux/uinput.h>

static void em(int fd, int t, int c, int v) { struct input_event e; memset(&e,0,sizeof e); e.type=t; e.code=c; e.value=v; if (write(fd,&e,sizeof e)) {} }

int main(void)
{
	int fd = open("/dev/uinput", O_WRONLY | O_NONBLOCK);
	if (fd < 0) { perror("uinput"); return 1; }
	ioctl(fd, UI_SET_EVBIT, EV_KEY); ioctl(fd, UI_SET_EVBIT, EV_ABS); ioctl(fd, UI_SET_EVBIT, EV_SYN);
	ioctl(fd, UI_SET_KEYBIT, BTN_TOUCH);
	ioctl(fd, UI_SET_KEYBIT, BTN_TOOL_FINGER);
	ioctl(fd, UI_SET_ABSBIT, ABS_X); ioctl(fd, UI_SET_ABSBIT, ABS_Y);
	ioctl(fd, UI_SET_ABSBIT, ABS_MT_POSITION_X); ioctl(fd, UI_SET_ABSBIT, ABS_MT_POSITION_Y);
	ioctl(fd, UI_SET_ABSBIT, ABS_MT_SLOT); ioctl(fd, UI_SET_ABSBIT, ABS_MT_TRACKING_ID);
	ioctl(fd, UI_SET_PROPBIT, INPUT_PROP_DIRECT);
	struct uinput_user_dev u; memset(&u,0,sizeof u);
	snprintf(u.name, sizeof u.name, "inj2-touch");
	u.id.bustype = BUS_VIRTUAL; u.id.vendor = 0x2222; u.id.product = 0x3333;
	u.absmin[ABS_X]=0; u.absmax[ABS_X]=1079; u.absmin[ABS_Y]=0; u.absmax[ABS_Y]=2339;
	u.absmin[ABS_MT_POSITION_X]=0; u.absmax[ABS_MT_POSITION_X]=1079;
	u.absmin[ABS_MT_POSITION_Y]=0; u.absmax[ABS_MT_POSITION_Y]=2339;
	u.absmax[ABS_MT_SLOT]=9; u.absmax[ABS_MT_TRACKING_ID]=65535;
	if (write(fd,&u,sizeof u) != (int)sizeof u) { perror("write"); return 1; }
	if (ioctl(fd, UI_DEV_CREATE) < 0) { perror("create"); return 1; }
	fprintf(stderr, "inj2 created\n");
	FILE *f = fopen("/tmp/inj.fifo", "r");
	if (!f) { perror("fifo"); return 1; }
	int x, y, down; char line[64];
	while (fgets(line, sizeof line, f)) {
		if (sscanf(line, "%d %d %d", &x, &y, &down) < 3) continue;
		if (down) {
			em(fd, EV_ABS, ABS_MT_SLOT, 0);
			em(fd, EV_ABS, ABS_MT_TRACKING_ID, 1);
			em(fd, EV_ABS, ABS_MT_POSITION_X, x);
			em(fd, EV_ABS, ABS_MT_POSITION_Y, y);
			em(fd, EV_ABS, ABS_X, x);
			em(fd, EV_ABS, ABS_Y, y);
			em(fd, EV_KEY, BTN_TOOL_FINGER, 1);
			em(fd, EV_KEY, BTN_TOUCH, 1);
		} else {
			em(fd, EV_ABS, ABS_MT_TRACKING_ID, -1);
			em(fd, EV_KEY, BTN_TOUCH, 0);
			em(fd, EV_KEY, BTN_TOOL_FINGER, 0);
		}
		em(fd, EV_SYN, SYN_REPORT, 0);
		fprintf(stderr, "inject %d,%d down=%d\n", x, y, down);
	}
	return 0;
}
CEOF
gcc -O2 -Wno-unused-result -o /tmp/inj2 /tmp/inj2.c 2>&1 | grep -E "error" | head -3
echo "compiled"

rm -f /tmp/inj.fifo; mkfifo /tmp/inj.fifo
setsid /tmp/inj2 >/tmp/inj2.log 2>&1 </dev/null &
exec 9>/tmp/inj.fifo
sleep 3
echo "--- 新设备是否出现 ---"
DISPLAY=:0 xinput list --short | grep -i inj || echo "没出现"

pt() { DISPLAY=:0 xdotool getmouselocation --shell | tr '\n' ' '; echo; }
echo "起点: $(pt)"
echo "120 240 1" >&9; sleep 1; echo "120 240 0" >&9; sleep 1; echo "左上(120,240): $(pt)"
echo "980 2200 1" >&9; sleep 1; echo "980 2200 0" >&9; sleep 1; echo "右下(980,2200): $(pt)"
echo "540 1170 1" >&9; sleep 1; echo "540 1170 0" >&9; sleep 1; echo "正中(540,1170): $(pt)"
tail -3 /tmp/inj2.log
pkill -x inj2 2>/dev/null || true
