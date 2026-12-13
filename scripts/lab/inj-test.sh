#!/bin/sh
set -e
# 自测：临时用"可注入"的虚拟设备冒充 thyme-touch，验证 X 是否按绝对坐标定位指针
cat > /tmp/inj.c <<'CEOF'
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
		if (fgets(buf, sizeof(buf), f)) { buf[strcspn(buf,"\n")]=0; if (!strcmp(buf,name)) hit=1; }
		fclose(f);
		if (hit) { snprintf(out, len, "/dev/input/%s", de->d_name); closedir(d); return 0; }
	}
	closedir(d);
	return -1;
}
static void em(int fd,int t,int c,int v){ struct input_event e; memset(&e,0,sizeof e); e.type=t;e.code=c;e.value=v; if(write(fd,&e,sizeof e)){} }

int main(void)
{
	int fd = open("/dev/uinput", O_WRONLY | O_NONBLOCK);
	ioctl(fd, UI_SET_EVBIT, EV_KEY); ioctl(fd, UI_SET_EVBIT, EV_ABS); ioctl(fd, UI_SET_EVBIT, EV_SYN);
	ioctl(fd, UI_SET_KEYBIT, BTN_LEFT); ioctl(fd, UI_SET_KEYBIT, BTN_TOUCH);
	ioctl(fd, UI_SET_ABSBIT, ABS_X); ioctl(fd, UI_SET_ABSBIT, ABS_Y);
	ioctl(fd, UI_SET_PROPBIT, INPUT_PROP_DIRECT);
	struct uinput_user_dev u; memset(&u,0,sizeof u);
	snprintf(u.name, sizeof u.name, "inj-touch");
	u.id.bustype = BUS_VIRTUAL;
	u.absmin[ABS_X]=0; u.absmax[ABS_X]=1079; u.absmin[ABS_Y]=0; u.absmax[ABS_Y]=2339;
	if (write(fd,&u,sizeof u)!=(int)sizeof u) { perror("write"); return 1; }
	if (ioctl(fd, UI_DEV_CREATE)<0) { perror("create"); return 1; }
	char node[128]; int t;
	for (t=0;t<20;t++){ if(!find_event(node,sizeof node,"inj-touch")) break; usleep(100000); }
	if (t<20){ unlink("/dev/input/thyme-touch"); symlink(node,"/dev/input/thyme-touch"); fprintf(stderr,"symlink -> %s\n",node); }
	else { fprintf(stderr,"no node\n"); return 1; }
	FILE *f = fopen("/tmp/inj.fifo","r");
	if (!f) { perror("fifo"); return 1; }
	char line[64]; int x=0,y=0,down=0;
	while (fgets(line,sizeof line,f)) {
		if (sscanf(line,"%d %d %d",&x,&y,&down) >= 2) {
			em(fd,EV_ABS,ABS_X,x); em(fd,EV_ABS,ABS_Y,y);
			em(fd,EV_KEY,BTN_TOUCH,down?1:0); em(fd,EV_KEY,BTN_LEFT,down?1:0);
			em(fd,EV_SYN,SYN_REPORT,0);
			fprintf(stderr,"injected %d,%d down=%d\n",x,y,down);
		}
	}
	return 0;
}
CEOF
gcc -O2 -Wno-unused-result -o /tmp/inj /tmp/inj.c 2>&1 | grep error | head -3

/usr/local/bin/desktop stop >/dev/null 2>&1 || true
sleep 2
pkill -x touchbridge 2>/dev/null || true
mv /usr/local/bin/touchbridge /usr/local/bin/touchbridge.off
rm -f /tmp/inj.fifo; mkfifo /tmp/inj.fifo
setsid /tmp/inj >/tmp/inj.log 2>&1 </dev/null &
exec 9>/tmp/inj.fifo
sleep 2
cat /tmp/inj.log

# 起 X（desktop 找不到桥就会跳过）
/usr/local/bin/desktop start >/dev/null 2>&1
sleep 8
grep -iE "inj-touch|thyme-touch" /tmp/xorg.log | grep -iE "Found|Adding|initialized" | tail -4

echo "== 注入 左上 (30,40) =="; echo "30 40 1" >&9; sleep 1; echo "30 40 0" >&9; sleep 1
echo "pointer: $(DISPLAY=:0 xdotool getmouselocation)"
echo "== 注入 右下 (1000,2250) =="; echo "1000 2250 1" >&9; sleep 1; echo "1000 2250 0" >&9; sleep 1
echo "pointer: $(DISPLAY=:0 xdotool getmouselocation)"
echo "== 注入 正中 (540,1170) =="; echo "540 1170 1" >&9; sleep 1; echo "540 1170 0" >&9; sleep 1
echo "pointer: $(DISPLAY=:0 xdotool getmouselocation)"
echo "--- inj log ---"; tail -6 /tmp/inj.log
