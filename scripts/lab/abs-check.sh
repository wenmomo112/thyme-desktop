#!/bin/sh
set -e
# 合成一个和 thyme-touch 能力一样的设备，验证 evdev 到底按绝对还是相对定位
cat > /tmp/xtest.c <<'CEOF'
#include <stdio.h>
#include <string.h>
#include <fcntl.h>
#include <unistd.h>
#include <linux/input.h>
#include <linux/uinput.h>

int main(void)
{
	int fd = open("/dev/uinput", O_WRONLY | O_NONBLOCK);
	ioctl(fd, UI_SET_EVBIT, EV_KEY); ioctl(fd, UI_SET_EVBIT, EV_ABS); ioctl(fd, UI_SET_EVBIT, EV_SYN);
	ioctl(fd, UI_SET_KEYBIT, BTN_LEFT); ioctl(fd, UI_SET_KEYBIT, BTN_TOUCH);
	ioctl(fd, UI_SET_ABSBIT, ABS_X); ioctl(fd, UI_SET_ABSBIT, ABS_Y);
	ioctl(fd, UI_SET_PROPBIT, INPUT_PROP_DIRECT);
	struct uinput_user_dev u; memset(&u, 0, sizeof u);
	snprintf(u.name, sizeof u.name, "xtest-abs");
	u.id.bustype = BUS_VIRTUAL;
	u.absmin[ABS_X]=0; u.absmax[ABS_X]=1079; u.absmin[ABS_Y]=0; u.absmax[ABS_Y]=2339;
	write(fd, &u, sizeof u); ioctl(fd, UI_DEV_CREATE);
	sleep(1);
	struct input_event e; memset(&e,0,sizeof e);
	e.type=EV_ABS; e.code=ABS_X; e.value=100; write(fd,&e,sizeof e);
	e.code=ABS_Y; e.value=200; write(fd,&e,sizeof e);
	e.type=EV_SYN; e.code=SYN_REPORT; e.value=0; write(fd,&e,sizeof e);
	usleep(300000);
	e.type=EV_KEY; e.code=BTN_TOUCH; e.value=1; write(fd,&e,sizeof e);
	e.code=BTN_LEFT; e.value=1; write(fd,&e,sizeof e);
	e.type=EV_SYN; e.code=SYN_REPORT; e.value=0; write(fd,&e,sizeof e);
	usleep(300000);
	e.type=EV_ABS; e.code=ABS_X; e.value=900; write(fd,&e,sizeof e);
	e.code=ABS_Y; e.value=2100; write(fd,&e,sizeof e);
	e.type=EV_SYN; e.code=SYN_REPORT; e.value=0; write(fd,&e,sizeof e);
	usleep(300000);
	e.type=EV_KEY; e.code=BTN_LEFT; e.value=0; write(fd,&e,sizeof e);
	e.code=BTN_TOUCH; e.value=0; write(fd,&e,sizeof e);
	e.type=EV_SYN; e.code=SYN_REPORT; e.value=0; write(fd,&e,sizeof e);
	sleep(1);
	ioctl(fd, UI_DEV_DESTROY);
	return 0;
}
CEOF
gcc -O2 -Wno-unused-result -o /tmp/xtest /tmp/xtest.c 2>&1 | grep error | head -3
echo "before: $(DISPLAY=:0 xdotool getmouselocation)"
DISPLAY=:0 /tmp/xtest
sleep 1
echo "after : $(DISPLAY=:0 xdotool getmouselocation)"
grep -iE "xtest-abs" /tmp/xorg.log | tail -4
