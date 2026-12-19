/*
 * thyme-cam.c — 小米 10S (thyme) 主摄 s5khmx 取景/拍照最小管线 + 3A
 *
 * 功能：
 *   1) 从 /dev/videoN (msm_vfe0_video0) 以 V4L2 mplane + mmap 取流，格式 pgAA / 3008x2256
 *   2) 把 pgAA（10-bit packed Bayer，4 像素 5 字节，**前 4 字节是各像素的高 8 位，
 *      第 5 字节按 2bit/像素 装低 2 位**）解包成 16-bit SGRBG10_1X10 Bayer
 *        pixel_i = (byte_i << 2) | ((byte4 >> (2*i)) & 3)
 *      ⚠ 这与 MIPI RAW10 内存布局（低 8 位在 b0..b3、高 2 位在 b4）不同；
 *        实测 s5khmx 经 camss 吐出的就是这个顺序（黑电平 64 落在 byte_i=16）。
 *   3) 3A：
 *      - AE：V4L2_CID_EXPOSURE（s5khmx 子设备，8..2351 行）+ 软件数字增益（1..16x）
 *      - AWB：灰世界，R/B 相对 G 的增益（限幅 + IIR 平滑），在去马赛克后逐通道乘
 *      - AF：ak7375 VCM 子设备 V4L2_CID_FOCUS_ABSOLUTE（0..1023），绿通道梯度做对比度爬山
 *   4) 双线性去马赛克 -> RGB，2x2 平均缩到半分辨率，写 binary PPM (P6)
 *
 * 编译：gcc -O2 -o thyme-cam thyme-cam.c -lm
 * 用法示例：
 *   thyme-cam --video /dev/video2 --sensor /dev/v4l-subdev26 --vcm /dev/v4l-subdev27 \
 *             --frames 10 --out /tmp/shot.ppm
 *   thyme-cam ... --af --out /tmp/shot.ppm
 *   cat /tmp/shot.ppm | convert ppm:- /tmp/shot.png     (ImageMagick)
 *
 * 注意：
 *   - 跑之前先执行 scripts/cam-prep.sh 配好 media 链路与格式；否则 STREAMON 报 EPIPE，
 *     或起来后拿不到帧（等帧超时会报错退出）。
 *   - 曝光控制改写后下一帧才生效，AE 用上一帧统计量做阻尼调整即可收敛。
 */
#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <math.h>
#include <fcntl.h>
#include <unistd.h>
#include <errno.h>
#include <poll.h>
#include <sys/mman.h>
#include <sys/ioctl.h>
#include <linux/videodev2.h>

#define FOURCC(a, b, c, d) v4l2_fourcc(a, b, c, d)

struct buffer { void *start; size_t length; };

static int xioctl(int fd, unsigned long req, void *arg)
{
    int r;
    do { r = ioctl(fd, req, arg); } while (r == -1 && errno == EINTR);
    return r;
}

static int set_ctrl(int fd, uint32_t id, int val)
{
    struct v4l2_control c = { .id = id, .value = val };
    return xioctl(fd, VIDIOC_S_CTRL, &c);
}

static int get_ctrl(int fd, uint32_t id, int *val)
{
    struct v4l2_control c = { .id = id };
    int r = xioctl(fd, VIDIOC_G_CTRL, &c);
    if (r == 0) *val = c.value;
    return r;
}

/* ---------------- 视频节点 ---------------- */

struct vid {
    int fd;
    int w, h, stride;
    size_t sizeimage;
    struct buffer bufs[4];
    int nbufs;
    int started;
};

static int vid_init(struct vid *v, const char *dev, int w, int h)
{
    memset(v, 0, sizeof(*v));
    v->fd = open(dev, O_RDWR);
    if (v->fd < 0) { perror(dev); return -1; }

    struct v4l2_format f = {0};
    f.type = V4L2_BUF_TYPE_VIDEO_CAPTURE_MPLANE;
    f.fmt.pix_mp.width = w;
    f.fmt.pix_mp.height = h;
    f.fmt.pix_mp.pixelformat = FOURCC('p', 'g', 'A', 'A');
    f.fmt.pix_mp.field = V4L2_FIELD_NONE;
    f.fmt.pix_mp.num_planes = 1;
    if (xioctl(v->fd, VIDIOC_S_FMT, &f) < 0) { perror("VIDIOC_S_FMT"); return -1; }
    v->w = f.fmt.pix_mp.width;
    v->h = f.fmt.pix_mp.height;
    v->stride = f.fmt.pix_mp.plane_fmt[0].bytesperline;
    v->sizeimage = f.fmt.pix_mp.plane_fmt[0].sizeimage;
    fprintf(stderr, "[vid] %s: %dx%d fourcc=%.4s stride=%d sizeimage=%zu\n",
            dev, v->w, v->h, (char *)&f.fmt.pix_mp.pixelformat, v->stride, v->sizeimage);
    if (v->w != w || v->h != h) { fprintf(stderr, "分辨率被改写\n"); return -1; }

    struct v4l2_requestbuffers rb = {0};
    rb.count = 4; rb.type = f.type; rb.memory = V4L2_MEMORY_MMAP;
    if (xioctl(v->fd, VIDIOC_REQBUFS, &rb) < 0) { perror("VIDIOC_REQBUFS"); return -1; }
    v->nbufs = rb.count;

    for (int i = 0; i < v->nbufs; i++) {
        struct v4l2_plane pl[1] = {{0}};
        struct v4l2_buffer b = {0};
        b.type = f.type; b.memory = V4L2_MEMORY_MMAP; b.index = i;
        b.m.planes = pl; b.length = 1;
        if (xioctl(v->fd, VIDIOC_QUERYBUF, &b) < 0) { perror("VIDIOC_QUERYBUF"); return -1; }
        v->bufs[i].length = pl[0].length;
        v->bufs[i].start = mmap(NULL, pl[0].length, PROT_READ | PROT_WRITE,
                                MAP_SHARED, v->fd, pl[0].m.mem_offset);
        if (v->bufs[i].start == MAP_FAILED) { perror("mmap"); return -1; }
        /* QBUF */
        struct v4l2_plane pl2[1] = {{0}};
        struct v4l2_buffer b2 = {0};
        b2.type = f.type; b2.memory = V4L2_MEMORY_MMAP; b2.index = i;
        b2.m.planes = pl2; b2.length = 1;
        if (xioctl(v->fd, VIDIOC_QBUF, &b2) < 0) { perror("VIDIOC_QBUF"); return -1; }
    }
    int type = f.type;
    if (xioctl(v->fd, VIDIOC_STREAMON, &type) < 0) { perror("VIDIOC_STREAMON"); return -1; }
    v->started = 1;
    return 0;
}

/* 取一帧（阻塞，带超时）。返回指向该缓冲区首地址的指针，*idx 为 buffer index，用完调用 vid_requeue */
static void *vid_get_frame(struct vid *v, int *idx, int timeout_ms)
{
    struct pollfd p = { .fd = v->fd, .events = POLLIN };
    int r = poll(&p, 1, timeout_ms);
    if (r <= 0) { fprintf(stderr, "poll 等帧超时 (%d ms)\n", timeout_ms); return NULL; }
    struct v4l2_plane pl[1] = {{0}};
    struct v4l2_buffer b = {0};
    b.type = V4L2_BUF_TYPE_VIDEO_CAPTURE_MPLANE; b.memory = V4L2_MEMORY_MMAP;
    b.m.planes = pl; b.length = 1;
    if (xioctl(v->fd, VIDIOC_DQBUF, &b) < 0) { perror("VIDIOC_DQBUF"); return NULL; }
    *idx = (int)b.index;
    return v->bufs[b.index].start;
}

static void vid_requeue(struct vid *v, int idx)
{
    struct v4l2_plane pl[1] = {{0}};
    struct v4l2_buffer b = {0};
    b.type = V4L2_BUF_TYPE_VIDEO_CAPTURE_MPLANE; b.memory = V4L2_MEMORY_MMAP;
    b.index = idx; b.m.planes = pl; b.length = 1;
    if (xioctl(v->fd, VIDIOC_QBUF, &b) < 0) perror("VIDIOC_QBUF");
}

static void vid_close(struct vid *v)
{
    if (v->fd < 0) return;
    if (v->started) { int t = V4L2_BUF_TYPE_VIDEO_CAPTURE_MPLANE; xioctl(v->fd, VIDIOC_STREAMOFF, &t); }
    for (int i = 0; i < v->nbufs; i++)
        if (v->bufs[i].start && v->bufs[i].start != MAP_FAILED)
            munmap(v->bufs[i].start, v->bufs[i].length);
    close(v->fd);
    v->fd = -1;
}

/* ---------------- pgAA 解包 ---------------- */

/* 10-bit packed Bayer (GRGR/BGBG) 4px/5B，高 8 位在前 4 字节，低 2 位在第 5 字节 */
static void unpack_pgaa(const uint8_t *src, uint16_t *dst, int w, int h, int stride)
{
    for (int y = 0; y < h; y++) {
        const uint8_t *s = src + (size_t)y * stride;
        uint16_t *d = dst + (size_t)y * w;
        int x = 0;
        for (; x + 4 <= w; x += 4, s += 5) {
            uint32_t b0 = s[0], b1 = s[1], b2 = s[2], b3 = s[3], b4 = s[4];
            d[x]     = (uint16_t)((b0 << 2) | (b4 & 3));
            d[x + 1] = (uint16_t)((b1 << 2) | ((b4 >> 2) & 3));
            d[x + 2] = (uint16_t)((b2 << 2) | ((b4 >> 4) & 3));
            d[x + 3] = (uint16_t)((b3 << 2) | ((b4 >> 6) & 3));
        }
        for (; x < w; x++) d[x] = 0;
    }
}

/* ---------------- 统计 ---------------- */

struct stats {
    double gr, r, b, gb;   /* 去黑电平后的通道均值 (10-bit 标度) */
    double luma, rl, bl;   /* luma = (Gr+Gb)/2, 去黑后的 R/B 均值 */
};

static void frame_stats(const uint16_t *b, int w, int h, int black, struct stats *s)
{
    double sg = 0, sr = 0, sb = 0, sgb = 0;
    long ng = 0, nr = 0, nb = 0, ngb = 0;
    /* 跳过四周 32px 边框 */
    for (int y = 32; y < h - 32; y++) {
        const uint16_t *row = b + (size_t)y * w;
        if ((y & 1) == 0) {
            for (int x = 32; x < w - 32; x += 2) { sg  += row[x]; ng++;  sr += row[x + 1]; nr++; }
        } else {
            for (int x = 32; x < w - 32; x += 2) { sb  += row[x]; nb++;  sgb += row[x + 1]; ngb++; }
        }
    }
    s->gr = sg / (ng ? ng : 1) - black;
    s->r  = sr / (nr ? nr : 1) - black;
    s->b  = sb / (nb ? nb : 1) - black;
    s->gb = sgb / (ngb ? ngb : 1) - black;
    s->luma = (s->gr + s->gb) * 0.5;
    s->rl = s->r;
    s->bl = s->b;
}

/* ---------------- 3A 状态 ---------------- */

struct a3 {
    int enable_ae, enable_awb;
    int exp_cur, exp_min, exp_max;
    double dgain;
    double wb_r, wb_b;
    double target;
};

static void ae_awb_update(struct a3 *a, const struct stats *s, int fd_sensor, int verbose)
{
    if (a->enable_ae) {
        double luma = s->luma + 0.5;                    /* 10-bit，去黑电平 */
        double eff = luma * a->dgain;                   /* 当前显示亮度 */
        /* 以 log 空间按阻尼系数 0.4 走：P = exp * dgain 的目标值 */
        double ratio = a->target / (eff > 0.5 ? eff : 0.5);
        if (ratio > 8) ratio = 8;
        if (ratio < 1.0 / 8) ratio = 1.0 / 8;
        double mult = pow(ratio, 0.45);
        double P = a->exp_cur * a->dgain * mult;        /* 期望的 曝光×数字增益 */
        int exp_new; double dg_new;
        if (P <= a->exp_max) {
            double e = P;
            if (e < a->exp_min) e = a->exp_min;
            exp_new = (int)(e + 0.5);
            dg_new = P / exp_new;
            if (dg_new < 1.0) dg_new = 1.0;
        } else {
            exp_new = a->exp_max;
            dg_new = P / a->exp_max;
            if (dg_new > 16.0) dg_new = 16.0;
        }
        if (exp_new != a->exp_cur) {
            if (set_ctrl(fd_sensor, V4L2_CID_EXPOSURE, exp_new) == 0)
                a->exp_cur = exp_new;
            else
                perror("set exposure");
        }
        a->dgain = dg_new;
    }
    if (a->enable_awb) {
        double r = s->rl, g = s->luma, b = s->bl;
        if (g > 4.0 && r > 1.0 && b > 1.0) {
            double wr = g / r, wb = g / b;
            if (wr < 0.33) wr = 0.33;
            if (wr > 3.0) wr = 3.0;
            if (wb < 0.33) wb = 0.33;
            if (wb > 3.0) wb = 3.0;
            a->wb_r = a->wb_r * 0.7 + wr * 0.3;
            a->wb_b = a->wb_b * 0.7 + wb * 0.3;
        }
    }
    if (verbose)
        fprintf(stderr, "[3a] luma_raw=%.1f R=%.1f B=%.1f | exp=%d dgain=%.2f eff=%.1f | wb_r=%.2f wb_b=%.2f\n",
                s->luma, s->rl, s->bl, a->exp_cur, a->dgain, s->luma * a->dgain, a->wb_r, a->wb_b);
}

/* ---------------- 去马赛克 + 增益 + 2x2 缩放 ---------------- */

static inline uint16_t at(const uint16_t *b, int w, int h, int x, int y)
{
    if (x < 0) x = 0;
    if (y < 0) y = 0;
    if (x >= w) x = w - 1;
    if (y >= h) y = h - 1;
    return b[(size_t)y * w + x];
}

/* 输出半分辨率 RGB888 (out_w = w/2, out_h = h/2) */
static void demosaic_render(const uint16_t *b, int w, int h, int black,
                            double dgain, double wb_r, double wb_b,
                            uint8_t *out, int *out_w, int *out_h)
{
    int ow = w / 2, oh = h / 2;
    *out_w = ow; *out_h = oh;
    const double scale = dgain * 255.0 / (1023.0 - 64.0);
    const double kr = wb_r, kb = wb_b;
    /* 每个 2x2 输出块对应输入 2x2 (y,x)：四分之一 Bayer 单元在 (2Y,2X) 起。对块内 4 个像素各算 RGB 再平均 */
    for (int Y = 0; Y < oh; Y++) {
        uint8_t *o = out + (size_t)Y * ow * 3;
        for (int X = 0; X < ow; X++) {
            int x0 = 2 * X, y0 = 2 * Y;
            double ar = 0, ag = 0, ab = 0;
            for (int dy = 0; dy < 2; dy++) {
                for (int dx = 0; dx < 2; dx++) {
                    int x = x0 + dx, y = y0 + dy;
                    int v = at(b, w, h, x, y);
                    int r, g, bl;
                    if (((y & 1) == 0) && ((x & 1) == 0)) {          /* Gr */
                        g = v;
                        r = (at(b, w, h, x - 1, y) + at(b, w, h, x + 1, y)) / 2;
                        bl = (at(b, w, h, x, y - 1) + at(b, w, h, x, y + 1)) / 2;
                    } else if (((y & 1) == 1) && ((x & 1) == 1)) {   /* Gb */
                        g = v;
                        bl = (at(b, w, h, x - 1, y) + at(b, w, h, x + 1, y)) / 2;
                        r = (at(b, w, h, x, y - 1) + at(b, w, h, x, y + 1)) / 2;
                    } else if (((y & 1) == 0) && ((x & 1) == 1)) {   /* R */
                        r = v;
                        g = (at(b, w, h, x - 1, y) + at(b, w, h, x + 1, y) +
                             at(b, w, h, x, y - 1) + at(b, w, h, x, y + 1) + 2) / 4;
                        bl = (at(b, w, h, x - 1, y - 1) + at(b, w, h, x + 1, y - 1) +
                              at(b, w, h, x - 1, y + 1) + at(b, w, h, x + 1, y + 1) + 2) / 4;
                    } else {                                         /* B */
                        bl = v;
                        g = (at(b, w, h, x - 1, y) + at(b, w, h, x + 1, y) +
                             at(b, w, h, x, y - 1) + at(b, w, h, x, y + 1) + 2) / 4;
                        r = (at(b, w, h, x - 1, y - 1) + at(b, w, h, x + 1, y - 1) +
                             at(b, w, h, x - 1, y + 1) + at(b, w, h, x + 1, y + 1) + 2) / 4;
                    }
                    ar += (r  - black) * kr;
                    ag += (g  - black);
                    ab += (bl - black) * kb;
                }
            }
            ar *= 0.25 * scale; ag *= 0.25 * scale; ab *= 0.25 * scale;
            o[0] = ar < 0 ? 0 : (ar > 255 ? 255 : (uint8_t)(ar + 0.5));
            o[1] = ag < 0 ? 0 : (ag > 255 ? 255 : (uint8_t)(ag + 0.5));
            o[2] = ab < 0 ? 0 : (ab > 255 ? 255 : (uint8_t)(ab + 0.5));
            o += 3;
        }
    }
}

static int write_ppm(const char *path, const uint8_t *rgb, int w, int h)
{
    FILE *f = fopen(path, "wb");
    if (!f) { perror(path); return -1; }
    fprintf(f, "P6\n%d %d\n255\n", w, h);
    size_t n = (size_t)w * h * 3;
    if (fwrite(rgb, 1, n, f) != n) { perror("fwrite"); fclose(f); return -1; }
    fclose(f);
    return 0;
}

/* ---------------- AF：对比度爬山 ---------------- */

/* 绿像素网格上的平均绝对梯度（中心 60% 区域），返回归一化清晰度 */
static double sharpness(const uint16_t *b, int w, int h)
{
    int x0 = w * 2 / 10, x1 = w * 8 / 10, y0 = h * 2 / 10, y1 = h * 8 / 10;
    double s = 0; long n = 0;
    for (int y = (y0 & ~1); y < y1 - 2; y += 2) {
        const uint16_t *row = b + (size_t)y * w;
        const uint16_t *row2 = b + (size_t)(y + 2) * w;
        for (int x = (x0 & ~1); x < x1 - 2; x += 2) {
            int v = row[x];
            s += abs((int)row[x + 2] - v) + abs((int)row2[x] - v);
            n += 2;
        }
    }
    return n ? s / n : 0;
}

static int grab_and_sharp(struct vid *v, uint16_t *bayer, int w, int h, int stride, double *sharp)
{
    int idx;
    void *p = vid_get_frame(v, &idx, 3000);
    if (!p) return -1;
    unpack_pgaa(p, bayer, w, h, stride);
    vid_requeue(v, idx);
    *sharp = sharpness(bayer, w, h);
    return 0;
}

/* 返回最佳对焦位置；输出每次测量到 stderr */
static int run_af(struct vid *v, int fd_vcm, uint16_t *bayer, int w, int h, int stride)
{
    struct { int pos; double sh; } coarse[17];
    int best_i = 0;
    fprintf(stderr, "[af] 粗扫 0..1023 step 64\n");
    for (int i = 0; i < 17; i++) {
        int pos = i * 64; if (pos > 1023) pos = 1023;
        set_ctrl(fd_vcm, V4L2_CID_FOCUS_ABSOLUTE, pos);
        usleep(180 * 1000);
        double sh = 0;
        if (grab_and_sharp(v, bayer, w, h, stride, &sh) < 0) return -1;
        coarse[i].pos = pos; coarse[i].sh = sh;
        fprintf(stderr, "[af]   focus=%4d sharp=%.2f\n", pos, sh);
        if (sh > coarse[best_i].sh) best_i = i;
    }
    int best = coarse[best_i].pos;
    double best_sh = coarse[best_i].sh;
    fprintf(stderr, "[af] 粗扫最优 %d (%.2f)，细化 ±64\n", best, best_sh);
    for (int step = 16; step >= 4; step /= 2) {
        for (int dir = -1; dir <= 1; dir += 2) {
            int pos = best + dir * step;
            if (pos < 0) pos = 0;
            if (pos > 1023) pos = 1023;
            set_ctrl(fd_vcm, V4L2_CID_FOCUS_ABSOLUTE, pos);
            usleep(150 * 1000);
            double sh = 0;
            if (grab_and_sharp(v, bayer, w, h, stride, &sh) < 0) return -1;
            fprintf(stderr, "[af]   focus=%4d sharp=%.2f\n", pos, sh);
            if (sh > best_sh) { best_sh = sh; best = pos; }
        }
    }
    set_ctrl(fd_vcm, V4L2_CID_FOCUS_ABSOLUTE, best);
    usleep(150 * 1000);
    fprintf(stderr, "[af] 最终 focus=%d sharp=%.2f\n", best, best_sh);
    return best;
}

/* ---------------- main ---------------- */

static void usage(const char *p)
{
    fprintf(stderr,
        "用法: %s [--video NODE] [--sensor SUBDEV] [--vcm SUBDEV] [选项]\n"
        "  （默认 /dev/video2, /dev/v4l-subdev26, /dev/v4l-subdev27；以 cam-prep.sh 输出为准）\n"
        "  --frames N        处理帧数（默认 10，含 AE/AWB 收敛）\n"
        "  --out FILE        把最后一帧写为 PPM (P6)\n"
        "  --prefix P        每处理一帧写 P000.ppm P001.ppm ...\n"
        "  --target F        AE 目标亮度（10-bit 去黑后，默认 128）\n"
        "  --black N         黑电平（默认 64）\n"
        "  --exposure N      初始曝光行数（默认读当前值）\n"
        "  --no-ae --no-awb  关掉 AE / AWB\n"
        "  --af              拍照前做 VCM 对比度对焦\n"
        "  --white F         固定 R/B 增益（默认 1.0）\n"
        "  --quiet           不打印每帧 3A 状态\n", p);
}

int main(int argc, char **argv)
{
    const char *video = "/dev/video2", *sensor = "/dev/v4l-subdev26", *vcm = "/dev/v4l-subdev27";
    const char *out = NULL, *prefix = NULL;
    int frames = 10, black = 64, do_af = 0, quiet = 0;
    int init_exp = -1;
    double wb_init = 1.0;
    struct a3 a = { .enable_ae = 1, .enable_awb = 1, .exp_min = 8, .exp_max = 2351,
                    .dgain = 1.0, .wb_r = 1.0, .wb_b = 1.0, .target = 128 };

    for (int i = 1; i < argc; i++) {
        const char *s = argv[i];
        #define IS(x) (!strcmp(s, x))
        if (IS("--video") && i + 1 < argc) video = argv[++i];
        else if (IS("--sensor") && i + 1 < argc) sensor = argv[++i];
        else if (IS("--vcm") && i + 1 < argc) vcm = argv[++i];
        else if (IS("--frames") && i + 1 < argc) frames = atoi(argv[++i]);
        else if (IS("--out") && i + 1 < argc) out = argv[++i];
        else if (IS("--prefix") && i + 1 < argc) prefix = argv[++i];
        else if (IS("--target") && i + 1 < argc) a.target = atof(argv[++i]);
        else if (IS("--black") && i + 1 < argc) black = atoi(argv[++i]);
        else if (IS("--exposure") && i + 1 < argc) init_exp = atoi(argv[++i]);
        else if (IS("--no-ae")) a.enable_ae = 0;
        else if (IS("--no-awb")) a.enable_awb = 0;
        else if (IS("--af")) do_af = 1;
        else if (IS("--white") && i + 1 < argc) wb_init = atof(argv[++i]);
        else if (IS("--quiet")) quiet = 1;
        else { usage(argv[0]); return 2; }
        #undef IS
    }
    if (!video || !sensor) { usage(argv[0]); return 2; }
    a.wb_r = wb_init; a.wb_b = wb_init;

    int fd_sensor = open(sensor, O_RDWR);
    if (fd_sensor < 0) { perror(sensor); return 1; }
    int cur_exp = 0;
    if (get_ctrl(fd_sensor, V4L2_CID_EXPOSURE, &cur_exp) == 0) {
        a.exp_cur = cur_exp;
        if (init_exp > 0) { a.exp_cur = init_exp; set_ctrl(fd_sensor, V4L2_CID_EXPOSURE, init_exp); }
    } else a.exp_cur = a.exp_max;
    fprintf(stderr, "[3a] 初始曝光 exposure=%d\n", a.exp_cur);

    int fd_vcm = -1;
    if (vcm) { fd_vcm = open(vcm, O_RDWR); if (fd_vcm < 0) perror(vcm); }

    struct vid v;
    if (vid_init(&v, video, 3008, 2256) < 0) return 1;

    size_t npix = (size_t)v.w * v.h;
    uint16_t *bayer = malloc(npix * sizeof(uint16_t));
    uint8_t *rgb = malloc((size_t)(v.w / 2) * (v.h / 2) * 3);
    if (!bayer || !rgb) { fprintf(stderr, "oom\n"); return 1; }

    /* 丢弃上电后的前几帧（黑帧/坏帧） */
    for (int i = 0; i < 3; i++) {
        int idx; void *p = vid_get_frame(&v, &idx, 3000);
        if (!p) { vid_close(&v); return 1; }
        vid_requeue(&v, idx);
    }

    if (do_af && fd_vcm >= 0) {
        if (run_af(&v, fd_vcm, bayer, v.w, v.h, v.stride) < 0) { vid_close(&v); return 1; }
    } else if (do_af) fprintf(stderr, "[af] 没给 --vcm，跳过\n");

    int ow = 0, oh = 0;
    int ret = 0;
    for (int f = 0; f < frames; f++) {
        int idx;
        void *p = vid_get_frame(&v, &idx, 3000);
        if (!p) { ret = 1; break; }
        unpack_pgaa(p, bayer, v.w, v.h, v.stride);
        vid_requeue(&v, idx);

        struct stats st;
        frame_stats(bayer, v.w, v.h, black, &st);
        ae_awb_update(&a, &st, fd_sensor, quiet ? 0 : 1);

        demosaic_render(bayer, v.w, v.h, black, a.dgain, a.wb_r, a.wb_b, rgb, &ow, &oh);
        if (prefix) {
            char path[512];
            snprintf(path, sizeof(path), "%s%03d.ppm", prefix, f);
            write_ppm(path, rgb, ow, oh);
        }
        if (out && f == frames - 1) write_ppm(out, rgb, ow, oh);
    }
    fprintf(stderr, "[done] frames=%d out=%s (%dx%d, dgain=%.2f wb=%.2f/%.2f)\n",
            frames, out ? out : "-", ow, oh, a.dgain, a.wb_r, a.wb_b);

    if (fd_vcm >= 0) close(fd_vcm);
    close(fd_sensor);
    vid_close(&v);
    free(bayer); free(rgb);
    return ret;
}