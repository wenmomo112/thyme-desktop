// vib —— AW8697 RTP 振动（已验证可用配置）
// 关键：0x04=0x42 进入 RTP 后【不要】写 0x05 GO（写 GO 会让芯片立刻回 standby、不出振），
//       按 8kHz 往 0x06 灌 8-bit 正弦，结束写 0x04=0x43 回 standby。
// 用法: vib [频率Hz=170] [时长ms=400] [幅度0-127=127]
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <fcntl.h>
#include <unistd.h>
#include <sys/ioctl.h>
#include <linux/i2c-dev.h>
#include <math.h>

static int fd;
static int wr(uint8_t r, uint8_t v) {
  uint8_t b[2] = {r, v};
  return write(fd, b, 2) == 2 ? 0 : -1;
}
static uint8_t rd(uint8_t r) {
  uint8_t v = 0xff, p = r;
  if (ioctl(fd, I2C_SLAVE, 0x5a) < 0) return v;
  if (write(fd, &p, 1) != 1) return v;
  if (read(fd, &v, 1) != 1) return v;
  return v;
}

int main(int argc, char **argv) {
  int freq = argc > 1 ? atoi(argv[1]) : 170;
  int ms   = argc > 2 ? atoi(argv[2]) : 400;
  int amp  = argc > 3 ? atoi(argv[3]) : 127;
  if (freq < 20 || freq > 1000) freq = 170;
  if (ms < 5) ms = 5;
  if (amp < 1 || amp > 127) amp = 127;

  fd = open("/dev/i2c-11", O_RDWR);
  if (fd < 0) { perror("open"); return 1; }
  ioctl(fd, I2C_SLAVE, 0x5a);
  if (rd(0x00) != 0x97) { fprintf(stderr, "不是 AW8697 (ID=%02x)\n", rd(0x00)); return 2; }

  wr(0x04, 0x42);                       // RTP + BST，standby=0
  usleep(2000);

  int n = 8000 * ms / 1000;
  double ph = 0, dph = 2 * M_PI * freq / 8000.0;
  for (int i = 0; i < n; i++) {
    int8_t s = (int8_t)(sin(ph) * amp);
    if (wr(0x06, (uint8_t)s) < 0) break;
    ph += dph; if (ph > 2 * M_PI) ph -= 2 * M_PI;
    usleep(100);
  }

  wr(0x04, 0x43);                       // 回 standby
  close(fd);
  return 0;
}
