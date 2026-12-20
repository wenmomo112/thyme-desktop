/*
 * gst-thymecamsrc.c — GStreamer 源插件 "thymecamsrc"（小米 10S / thyme 主摄 s5khmx）
 *
 * 背景：主线上没有 Android HAL / libcamera pipeline，QtMultimedia 的 GStreamer
 * 后端默认的 v4l2src 既不会配 media 链路，也不认 s5khmx 吐出的 pgAA(10-bit packed Bayer)。
 * 本插件把 scripts/thyme-cam.c 的取流 + pgAA 解包 + 3A(AE/AWB) + 去马赛克/缩放
 * 做成标准 GstBaseSrc，输出 video/x-raw(RGB/RGBA/BGRx/xRGB)。
 *
 * Qt 的 gstreamer 相机后端可用环境变量把它换进来（见 qtmultimedia camerabinsession.cpp）：
 *     QT_GSTREAMER_CAMERABIN_VIDEOSRC=thymecamsrc lomiri-camera-app
 * 这样 lomiri-camera-app 的 VideoOutput 取景、拍照（camerabin imagebin -> jpegenc 落盘）都走本元素。
 *
 * 注意：本元素的视频节点属性叫 "video-device" 而不是 "device"——Qt 的 buildCameraSource()
 * 会把 QCamera 枚举到的设备（这里会被错认成 /dev/video10）g_object_set 到名为 "device"
 * 的属性上，导致 STREAMON EPIPE。
 *
 * 管线配置：start() 时调用 /usr/local/bin/thyme-cam-prep（幂等：开 csiphy→csid→vfe link、
 * 设 SGRBG10_1X10/3008x2256、video 节点设 pgAA 3008x2256）。运行用户需在 video 组。
 *
 * 性能：单帧 = pgAA 解包(6.8Mpx) + 统计 + 2x2 合并去马赛克 + 整数可分离双线性缩放，
 * 三段都按行多线程（默认 4 线程）；输出节拍固定 ~15fps（不跟着下游 negotiated framerate=1 走，
 * 也不无节制地空转，否则会把 CPU 跑满让整机发卡）。
 *
 * 编译（手机上直接编，需 libgstreamer1.0-dev + libgstreamer-plugins-base1.0-dev）：
 *   gcc -O3 -fPIC -shared $(pkg-config --cflags gstreamer-1.0 gstreamer-base-1.0 gstreamer-video-1.0) \
 *       -o libgstthymecam.so gst-thymecamsrc.c \
 *       $(pkg-config --libs gstreamer-1.0 gstreamer-base-1.0 gstreamer-video-1.0) -lm -lpthread
 *   install -m644 libgstthymecam.so /usr/lib/aarch64-linux-gnu/gstreamer-1.0/
 * 自测：
 *   GST_DEBUG=thymecamsrc:4 gst-launch-1.0 thymecamsrc num-buffers=5 ! videoconvert ! jpegenc ! multifilesink location=/tmp/cam%02d.jpg
 */
#define _GNU_SOURCE
#ifndef PACKAGE
#define PACKAGE "thymecam"
#endif
#ifndef VERSION
#define VERSION "1.0"
#endif
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <math.h>
#include <fcntl.h>
#include <unistd.h>
#include <errno.h>
#include <poll.h>
#include <pthread.h>
#include <sys/mman.h>
#include <sys/ioctl.h>
#include <sys/stat.h>
#include <linux/videodev2.h>

#include <gst/gst.h>
#include <gst/base/gstbasesrc.h>
#include <gst/video/video.h>

#define FOURCC(a, b, c, d) v4l2_fourcc(a, b, c, d)
#define DEFAULT_PREP "/usr/local/bin/thyme-cam-prep"
#define SENSOR_W 3008
#define SENSOR_H 2256
#define HALF_W (SENSOR_W / 2)
#define HALF_H (SENSOR_H / 2)
#define NTHREADS 4
#define TARGET_FPS 12

GST_DEBUG_CATEGORY_STATIC(gst_thyme_cam_src_debug);
#define GST_CAT_DEFAULT gst_thyme_cam_src_debug

/* ======================= 按行并行的小工具 ======================= */
typedef void (*row_fn)(void *ctx, int y0, int y1);

/* 把 [0, nrows) 均分给 nthreads 个线程执行 fn(ctx, y0, y1) */
struct par_slot { row_fn fn; void *ctx; int y0, y1; };
static void *par_slot_worker(void *arg)
{
    struct par_slot *s = arg;
    if (s->y1 > s->y0) s->fn(s->ctx, s->y0, s->y1);
    return NULL;
}
static void parallel_rows(int nrows, row_fn fn, void *ctx)
{
    int nt = NTHREADS;
    if (nrows < 64) nt = 1;
    if (nt > nrows) nt = nrows;
    if (nt <= 1) { fn(ctx, 0, nrows); return; }
    pthread_t th[NTHREADS];
    struct par_slot slots[NTHREADS];
    for (int i = 0; i < nt; i++) {
        slots[i].fn = fn; slots[i].ctx = ctx;
        slots[i].y0 = (int)((long)nrows * i / nt);
        slots[i].y1 = (int)((long)nrows * (i + 1) / nt);
        pthread_create(&th[i], NULL, par_slot_worker, &slots[i]);
    }
    for (int i = 0; i < nt; i++) pthread_join(th[i], NULL);
}

/* ======================= V4L2 取流（来自 thyme-cam.c） ======================= */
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

struct vid {
    int fd;
    int w, h, stride;
    size_t sizeimage;
    struct buffer bufs[4];
    int nbufs;
    int started;
};

static int vid_init(struct vid *v, const char *dev)
{
    memset(v, 0, sizeof(*v));
    v->fd = open(dev, O_RDWR);
    if (v->fd < 0) { perror(dev); return -1; }

    struct v4l2_format f = {0};
    f.type = V4L2_BUF_TYPE_VIDEO_CAPTURE_MPLANE;
    f.fmt.pix_mp.width = SENSOR_W;
    f.fmt.pix_mp.height = SENSOR_H;
    f.fmt.pix_mp.pixelformat = FOURCC('p', 'g', 'A', 'A');
    f.fmt.pix_mp.field = V4L2_FIELD_NONE;
    f.fmt.pix_mp.num_planes = 1;
    if (xioctl(v->fd, VIDIOC_S_FMT, &f) < 0) { perror("VIDIOC_S_FMT"); close(v->fd); v->fd = -1; return -1; }
    v->w = f.fmt.pix_mp.width;
    v->h = f.fmt.pix_mp.height;
    v->stride = f.fmt.pix_mp.plane_fmt[0].bytesperline;
    v->sizeimage = f.fmt.pix_mp.plane_fmt[0].sizeimage;
    GST_INFO("vid %s: %dx%d fourcc=%.4s stride=%d sizeimage=%zu",
             dev, v->w, v->h, (char *)&f.fmt.pix_mp.pixelformat, v->stride, v->sizeimage);
    if (v->w != SENSOR_W || v->h != SENSOR_H) {
        GST_ERROR("分辨率被改写为 %dx%d", v->w, v->h);
        close(v->fd); v->fd = -1; return -1;
    }

    struct v4l2_requestbuffers rb = {0};
    rb.count = 4; rb.type = f.type; rb.memory = V4L2_MEMORY_MMAP;
    if (xioctl(v->fd, VIDIOC_REQBUFS, &rb) < 0) { perror("VIDIOC_REQBUFS"); close(v->fd); v->fd = -1; return -1; }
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
        struct v4l2_plane pl2[1] = {{0}};
        struct v4l2_buffer b2 = {0};
        b2.type = f.type; b2.memory = V4L2_MEMORY_MMAP; b2.index = i;
        b2.m.planes = pl2; b2.length = 1;
        if (xioctl(v->fd, VIDIOC_QBUF, &b2) < 0) { perror("VIDIOC_QBUF"); return -1; }
    }
    int type = f.type;
    GST_INFO("vid_init: 准备 STREAMON (%s)", dev);
    if (xioctl(v->fd, VIDIOC_STREAMON, &type) < 0) {
        GST_ERROR("VIDIOC_STREAMON 失败: %s (errno=%d)", strerror(errno), errno);
        perror("VIDIOC_STREAMON"); close(v->fd); v->fd = -1; return -1;
    }
    GST_INFO("vid_init: STREAMON ok");
    v->started = 1;
    return 0;
}

static void *vid_get_frame(struct vid *v, int *idx, int timeout_ms)
{
    struct pollfd p = { .fd = v->fd, .events = POLLIN };
    int r = poll(&p, 1, timeout_ms);
    if (r <= 0) { GST_WARNING("等帧超时 (%d ms)", timeout_ms); return NULL; }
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

/* ======================= pgAA 解包 ======================= */
/* pgAA：前 4 字节 = 4 个像素的高 8 位，第 5 字节按 2bit/像素 装低 2 位（见 thyme-cam.c 注释） */
struct unpack_ctx { const uint8_t *src; uint16_t *dst; int w, stride; };
static void unpack_rows(void *p, int y0, int y1)
{
    struct unpack_ctx *c = p;
    const int w = c->w;
    for (int y = y0; y < y1; y++) {
        const uint8_t *s = c->src + (size_t)y * c->stride;
        uint16_t *d = c->dst + (size_t)y * w;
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

/* ======================= 统计 + 3A ======================= */
struct stats { double gr, r, b, gb, luma, rl, bl; };

static void frame_stats(const uint16_t *b, int w, int h, int black, struct stats *s)
{
    double sg = 0, sr = 0, sb = 0, sgb = 0;
    long ng = 0, nr = 0, nb = 0, ngb = 0;
    /* 每 4 行采样 2 行（GR 行 + GB 行），x 步长 4：样本 ~0.8M，够 3A 使用，省 CPU */
    for (int y = 32; y < h - 32; y += 4) {
        const uint16_t *r0 = b + (size_t)y * w;
        const uint16_t *r1 = r0 + w;
        for (int x = 32; x < w - 32; x += 4) {
            sg += r0[x]; ng++; sr += r0[x + 1]; nr++;
            sb += r1[x]; nb++; sgb += r1[x + 1]; ngb++;
        }
    }
    s->gr = sg / (ng ? ng : 1) - black;
    s->r  = sr / (nr ? nr : 1) - black;
    s->b  = sb / (nb ? nb : 1) - black;
    s->gb = sgb / (ngb ? ngb : 1) - black;
    s->luma = (s->gr + s->gb) * 0.5;
    s->rl = s->r; s->bl = s->b;
}

struct a3 {
    int enable_ae, enable_awb;
    int exp_cur, exp_min, exp_max;
    double dgain, wb_r, wb_b, target;
};

static void ae_awb_update(struct a3 *a, const struct stats *s, int fd_sensor)
{
    if (a->enable_ae && fd_sensor >= 0) {
        double luma = s->luma + 0.5;
        double eff = luma * a->dgain;
        double ratio = a->target / (eff > 0.5 ? eff : 0.5);
        if (ratio > 8) ratio = 8;
        if (ratio < 1.0 / 8) ratio = 1.0 / 8;
        double mult = pow(ratio, 0.45);
        double P = a->exp_cur * a->dgain * mult;
        int exp_new; double dg_new;
        if (P <= a->exp_max) {
            double e = P; if (e < a->exp_min) e = a->exp_min;
            exp_new = (int)(e + 0.5);
            dg_new = P / exp_new; if (dg_new < 1.0) dg_new = 1.0;
        } else {
            exp_new = a->exp_max;
            dg_new = P / a->exp_max; if (dg_new > 16.0) dg_new = 16.0;
        }
        if (exp_new != a->exp_cur) {
            if (set_ctrl(fd_sensor, V4L2_CID_EXPOSURE, exp_new) == 0) a->exp_cur = exp_new;
        }
        a->dgain = dg_new;
    }
    if (a->enable_awb) {
        double r = s->rl, g = s->luma, b = s->bl;
        if (g > 4.0 && r > 1.0 && b > 1.0) {
            double wr = g / r, wb = g / b;
            if (wr < 0.33) wr = 0.33;
            if (wr > 2.5) wr = 2.5;
            if (wb < 0.33) wb = 0.33;
            if (wb > 2.5) wb = 2.5;
            a->wb_r = a->wb_r * 0.7 + wr * 0.3;
            a->wb_b = a->wb_b * 0.7 + wb * 0.3;
        }
    }
}

/* ======================= 2x2 合并去马赛克（GRBG） ======================= */
/* 每个 2x2 Bayer 单元直接算一个 RGB 超级像素 -> HALF_W×HALF_H RGB24。
 * R/B 用同相位邻点做 1/2 + 1/8 平滑，G 取两绿均值；与 thyme-cam.c 的逐像素双线性+2x2 平均同源等价。 */
struct demo_ctx {
    const uint16_t *b;
    int w, h, black;
    double kr, kg, kb;
    uint8_t *out;
};
static void demo_rows(void *p, int Y0, int Y1)
{
    struct demo_ctx *c = p;
    const uint16_t *b = c->b;
    const int w = c->w, h = c->h, black = c->black;
    const double kr = c->kr, kg = c->kg, kb = c->kb;
    const int ow = w / 2;
    for (int Y = Y0; Y < Y1; Y++) {
        const int y = 2 * Y;
        const uint16_t *r0 = b + (size_t)y * w;       /* 偶行: G R G R ... */
        const uint16_t *r1 = r0 + w;                  /* 奇行: B G B G ... */
        uint8_t *o = c->out + (size_t)Y * ow * 3;
        for (int X = 0; X < ow; X++) {
            const int x = 2 * X;
            /* 2x2 单元: G1=(x,y)  R=(x+1,y)  B=(x,y+1)  G2=(x+1,y+1) */
            double G1 = r0[x], R = r0[x + 1], B = r1[x], G2 = r1[x + 1];
            double Rl = (x >= 2)     ? r0[x - 1] : R;
            double Rr = (x + 3 < w)  ? r0[x + 3] : R;
            double Ru = (y >= 2)     ? b[(size_t)(y - 2) * w + x + 1] : R;
            double Rd = (y + 3 < h)  ? b[(size_t)(y + 2) * w + x + 1] : R;
            double Bl = (x >= 2)     ? r1[x - 2] : B;
            double Br = (x + 2 < w)  ? r1[x + 2] : B;
            double Bu = (y >= 1)     ? b[(size_t)(y - 1) * w + x] : B;
            double Bd = (y + 3 < h)  ? b[(size_t)(y + 3) * w + x] : B;
            double r_avg = 0.5 * R + 0.125 * (Rl + Rr + Ru + Rd);
            double b_avg = 0.5 * B + 0.125 * (Bl + Br + Bu + Bd);
            double g_avg = 0.5 * (G1 + G2);
            double rr = (r_avg - black) * kr;
            double gg = (g_avg - black) * kg;
            double bb = (b_avg - black) * kb;
            o[0] = rr < 0 ? 0 : (rr > 255 ? 255 : (uint8_t)(rr + 0.5));
            o[1] = gg < 0 ? 0 : (gg > 255 ? 255 : (uint8_t)(gg + 0.5));
            o[2] = bb < 0 ? 0 : (bb > 255 ? 255 : (uint8_t)(bb + 0.5));
            o += 3;
        }
    }
}

/* ======================= 整数可分离双线性缩放 ======================= */
/* 第一阶段：水平 1504 -> dw，RGB24 -> RGB24（inter: sh × dw），第二阶段：垂直 sh -> dh 并转目标像素格式。
 * 坐标用 8.8 定点：fx = (2x+1)*sw*128/dw - 128（clamp 到 0..(sw-1)<<8）。 */
struct hscale_ctx { const uint8_t *src; int sw, dw; uint8_t *dst; int *x0tab, *wxtab; int nrows; };
static void hscale_rows(void *p, int y0, int y1)
{
    struct hscale_ctx *c = p;
    for (int y = y0; y < y1; y++) {
        const uint8_t *s = c->src + (size_t)y * c->sw * 3;
        uint8_t *d = c->dst + (size_t)y * c->dw * 3;
        for (int x = 0; x < c->dw; x++) {
            int x0 = c->x0tab[x], wx = c->wxtab[x];
            const uint8_t *p0 = s + x0 * 3;
            const uint8_t *p1 = p0 + ((x0 + 1 < c->sw) ? 3 : 0);
            int iw = 256 - wx;
            d[0] = (uint8_t)((p0[0] * iw + p1[0] * wx + 128) >> 8);
            d[1] = (uint8_t)((p0[1] * iw + p1[1] * wx + 128) >> 8);
            d[2] = (uint8_t)((p0[2] * iw + p1[2] * wx + 128) >> 8);
            d += 3;
        }
    }
}
struct vscale_ctx { const uint8_t *inter; int sw, dw, dh, fmt; uint8_t *dst; int *y0tab, *wytab; };
static void vscale_rows(void *p, int y0, int y1)
{
    struct vscale_ctx *c = p;
    const int bpp = (c->fmt == 0) ? 3 : 4;
    for (int y = y0; y < y1; y++) {
        int sy0 = c->y0tab[y], wy = c->wytab[y];
        const uint8_t *s0 = c->inter + (size_t)sy0 * c->dw * 3;
        const uint8_t *s1 = s0 + ((sy0 + 1 < c->sw) ? (size_t)c->dw * 3 : 0);
        uint8_t *d = c->dst + (size_t)y * c->dw * bpp;
        int iw = 256 - wy;
        for (int x = 0; x < c->dw; x++) {
            int r = (s0[0] * iw + s1[0] * wy + 128) >> 8;
            int g = (s0[1] * iw + s1[1] * wy + 128) >> 8;
            int bl = (s0[2] * iw + s1[2] * wy + 128) >> 8;
            if (c->fmt == 0) { d[0] = r; d[1] = g; d[2] = bl; d += 3; }
            else if (c->fmt == 1) { d[0] = r; d[1] = g; d[2] = bl; d[3] = 255; d += 4; }
            else if (c->fmt == 2) { d[0] = bl; d[1] = g; d[2] = r; d[3] = 255; d += 4; }
            else { d[0] = 255; d[1] = r; d[2] = g; d[3] = bl; d += 4; }
            s0 += 3; s1 += 3;
        }
    }
}
static void build_scale_tab(int sn, int dn, int **tab0, int **tabw)
{
    if (*tab0) g_free(*tab0);
    if (*tabw) g_free(*tabw);
    *tab0 = g_new(int, dn); *tabw = g_new(int, dn);
    const int maxf = (sn - 1) << 8;
    for (int i = 0; i < dn; i++) {
        long f = ((long)(1 + 2 * i) * sn * 128) / dn - 128;
        if (f < 0) f = 0;
        if (f > maxf) f = maxf;
        (*tab0)[i] = (int)(f >> 8);
        (*tabw)[i] = (int)(f & 255);
    }
}

/* ======================= GstBaseSrc 子类 ======================= */
typedef struct _GstThymeCamSrc GstThymeCamSrc;
typedef struct _GstThymeCamSrcClass GstThymeCamSrcClass;

struct _GstThymeCamSrcClass { GstBaseSrcClass parent_class; };

struct _GstThymeCamSrc {
    GstBaseSrc parent;

    gchar *prep_script;
    gchar *video_dev, *sensor_dev;

    int fd_sensor;
    struct vid v;
    uint16_t *bayer;      /* SENSOR_W*SENSOR_H */
    uint8_t *half;        /* HALF_W*HALF_H*3 */
    uint8_t *inter;       /* 缩放中间图 dw×HALF_H×3（仅缩放时需要） */
    int *hx0, *hwx, *vy0, *vyw;
    struct a3 a;
    int black;

    int out_w, out_h, out_fmt;   /* fmt: 0 RGB 1 RGBA 2 BGRx 3 xRGB */
    gboolean have_caps;

    guint64 nframes;
    gint64 t_start_us;    /* 第一帧的 monotonic 时间，用来定节拍/算 PTS */
    gint64 t_last_us;
};

GType gst_thyme_cam_src_get_type(void);
#define GST_TYPE_THYME_CAM_SRC (gst_thyme_cam_src_get_type())
#define GST_THYME_CAM_SRC(obj) (G_TYPE_CHECK_INSTANCE_CAST((obj), GST_TYPE_THYME_CAM_SRC, GstThymeCamSrc))
static void gst_thyme_cam_src_class_init(GstThymeCamSrcClass *klass);
static void gst_thyme_cam_src_init(GstThymeCamSrc *s);
G_DEFINE_TYPE(GstThymeCamSrc, gst_thyme_cam_src, GST_TYPE_BASE_SRC)

enum { PROP_0, PROP_PREP_SCRIPT, PROP_VIDEO_DEVICE, PROP_SENSOR_DEVICE, PROP_TARGET, PROP_AE, PROP_AWB };

static void gst_thyme_cam_src_set_property(GObject *o, guint id, const GValue *val, GParamSpec *ps)
{
    GstThymeCamSrc *s = GST_THYME_CAM_SRC(o);
    switch (id) {
    case PROP_PREP_SCRIPT: g_free(s->prep_script); s->prep_script = g_value_dup_string(val); break;
    case PROP_VIDEO_DEVICE: g_free(s->video_dev); s->video_dev = g_value_dup_string(val); break;
    case PROP_SENSOR_DEVICE: g_free(s->sensor_dev); s->sensor_dev = g_value_dup_string(val); break;
    case PROP_TARGET: s->a.target = g_value_get_double(val); break;
    case PROP_AE: s->a.enable_ae = g_value_get_boolean(val); break;
    case PROP_AWB: s->a.enable_awb = g_value_get_boolean(val); break;
    default: G_OBJECT_WARN_INVALID_PROPERTY_ID(o, id, ps);
    }
}

static void gst_thyme_cam_src_get_property(GObject *o, guint id, GValue *val, GParamSpec *ps)
{
    GstThymeCamSrc *s = GST_THYME_CAM_SRC(o);
    switch (id) {
    case PROP_PREP_SCRIPT: g_value_set_string(val, s->prep_script); break;
    case PROP_VIDEO_DEVICE: g_value_set_string(val, s->video_dev); break;
    case PROP_SENSOR_DEVICE: g_value_set_string(val, s->sensor_dev); break;
    case PROP_TARGET: g_value_set_double(val, s->a.target); break;
    case PROP_AE: g_value_set_boolean(val, s->a.enable_ae); break;
    case PROP_AWB: g_value_set_boolean(val, s->a.enable_awb); break;
    default: G_OBJECT_WARN_INVALID_PROPERTY_ID(o, id, ps);
    }
}

static void gst_thyme_cam_src_finalize(GObject *o)
{
    GstThymeCamSrc *s = GST_THYME_CAM_SRC(o);
    g_free(s->prep_script); g_free(s->video_dev); g_free(s->sensor_dev);
    g_free(s->bayer); g_free(s->half); g_free(s->inter);
    g_free(s->hx0); g_free(s->hwx); g_free(s->vy0); g_free(s->vyw);
    G_OBJECT_CLASS(gst_thyme_cam_src_parent_class)->finalize(o);
}

static gboolean gst_thyme_cam_src_start(GstBaseSrc *base)
{
    GstThymeCamSrc *s = GST_THYME_CAM_SRC(base);
    gchar *logpath = g_strdup_printf("/tmp/thyme-cam-prep-%u.log", (unsigned)geteuid());
    gchar *cmd = g_strdup_printf("%s > %s 2>&1", s->prep_script, logpath);
    int rc = system(cmd);
    g_free(cmd);
    gchar *prepout = NULL;
    if (g_file_get_contents(logpath, &prepout, NULL, NULL)) {
        g_strstrip(prepout);
        GST_INFO("cam-prep rc=%d out=[%s]", rc, prepout ? prepout : "");
        g_free(prepout);
    } else {
        GST_INFO("cam-prep rc=%d (无输出文件)", rc);
    }
    g_free(logpath);
    if (rc != 0 && rc != (2 << 8)) GST_ERROR("cam-prep 失败 rc=%d", rc);

    if (!s->bayer) s->bayer = g_malloc((size_t)SENSOR_W * SENSOR_H * 2);
    if (!s->half) s->half = g_malloc((size_t)HALF_W * HALF_H * 3);
    if (!s->bayer || !s->half) return FALSE;

    s->fd_sensor = open(s->sensor_dev, O_RDWR);
    if (s->fd_sensor >= 0) {
        int cur = 0;
        if (get_ctrl(s->fd_sensor, V4L2_CID_EXPOSURE, &cur) == 0) s->a.exp_cur = cur;
        else s->a.exp_cur = s->a.exp_max;
    } else {
        GST_WARNING("open %s: %s（AE 关闭）", s->sensor_dev, strerror(errno));
        s->a.exp_cur = s->a.exp_max;
    }
    GST_INFO("初始 exposure=%d", s->a.exp_cur);

    if (vid_init(&s->v, s->video_dev) < 0) {
        GST_ERROR("vid_init(%s) 失败", s->video_dev);
        if (s->fd_sensor >= 0) { close(s->fd_sensor); s->fd_sensor = -1; }
        return FALSE;
    }
    /* 丢弃上电后的前 3 帧（黑帧/坏帧） */
    for (int i = 0; i < 3; i++) {
        int idx; void *p = vid_get_frame(&s->v, &idx, 3000);
        if (!p) break;
        vid_requeue(&s->v, idx);
    }
    s->nframes = 0;
    s->t_start_us = 0;
    s->t_last_us = 0;
    GST_INFO("started: %s sensor=%s", s->video_dev, s->sensor_dev);
    return TRUE;
}

static gboolean gst_thyme_cam_src_stop(GstBaseSrc *base)
{
    GstThymeCamSrc *s = GST_THYME_CAM_SRC(base);
    vid_close(&s->v);
    if (s->fd_sensor >= 0) { close(s->fd_sensor); s->fd_sensor = -1; }
    GST_INFO("stopped after %" G_GUINT64_FORMAT " frames", s->nframes);
    return TRUE;
}

static gboolean gst_thyme_cam_src_set_caps(GstBaseSrc *base, GstCaps *caps)
{
    GstThymeCamSrc *s = GST_THYME_CAM_SRC(base);
    GstVideoInfo info;
    if (!gst_video_info_from_caps(&info, caps)) {
        GST_ERROR("bad caps %" GST_PTR_FORMAT, caps);
        return FALSE;
    }
    s->out_w = GST_VIDEO_INFO_WIDTH(&info);
    s->out_h = GST_VIDEO_INFO_HEIGHT(&info);
    switch (GST_VIDEO_INFO_FORMAT(&info)) {
    case GST_VIDEO_FORMAT_RGB:  s->out_fmt = 0; break;
    case GST_VIDEO_FORMAT_RGBA: s->out_fmt = 1; break;
    case GST_VIDEO_FORMAT_BGRx: s->out_fmt = 2; break;
    case GST_VIDEO_FORMAT_xRGB: s->out_fmt = 3; break;
    default:
        GST_ERROR("不支持的输出格式 %d", GST_VIDEO_INFO_FORMAT(&info));
        return FALSE;
    }
    build_scale_tab(HALF_W, s->out_w, &s->hx0, &s->hwx);
    build_scale_tab(HALF_H, s->out_h, &s->vy0, &s->vyw);
    g_free(s->inter);
    s->inter = g_malloc((size_t)s->out_w * HALF_H * 3);
    if (!s->inter) return FALSE;
    s->have_caps = TRUE;
    GST_INFO("caps: %dx%d fmt=%d (节拍固定 %d fps)", s->out_w, s->out_h, s->out_fmt, TARGET_FPS);
    return TRUE;
}

static GstFlowReturn gst_thyme_cam_src_create(GstBaseSrc *base, guint64 offset, guint size, GstBuffer **outbuf)
{
    GstThymeCamSrc *s = GST_THYME_CAM_SRC(base);
    (void)offset; (void)size;
    if (!s->have_caps) return GST_FLOW_NOT_NEGOTIATED;

    const gint64 period_us = G_USEC_PER_SEC / TARGET_FPS;
    if (s->t_start_us == 0) s->t_start_us = g_get_monotonic_time();
    /* 节拍：上一帧开始后至少隔 period_us 再取下一帧，避免空转烧 CPU */
    if (s->t_last_us > 0) {
        gint64 wait_us = s->t_last_us + period_us - g_get_monotonic_time();
        if (wait_us > 0) g_usleep((gulong)wait_us);
    }

    int idx;
    void *p = vid_get_frame(&s->v, &idx, 1000);
    if (!p) return GST_FLOW_ERROR;

    gint64 t_frame = g_get_monotonic_time();
    s->t_last_us = t_frame;

    struct unpack_ctx uc = { .src = p, .dst = s->bayer, .w = SENSOR_W, .stride = s->v.stride };
    parallel_rows(SENSOR_H, unpack_rows, &uc);
    vid_requeue(&s->v, idx);

    struct stats st;
    frame_stats(s->bayer, SENSOR_W, SENSOR_H, s->black, &st);
    ae_awb_update(&s->a, &st, s->fd_sensor);

    const double sc = s->a.dgain * 255.0 / (1023.0 - 64.0);
    struct demo_ctx dc = { .b = s->bayer, .w = SENSOR_W, .h = SENSOR_H, .black = s->black,
                           .kr = s->a.wb_r * sc, .kg = sc, .kb = s->a.wb_b * sc, .out = s->half };
    parallel_rows(HALF_H, demo_rows, &dc);

    int bpp = (s->out_fmt == 0) ? 3 : 4;
    gsize osize = (gsize)s->out_w * s->out_h * bpp;
    GstBuffer *buf = gst_buffer_new_allocate(NULL, osize, NULL);
    GstMapInfo map;
    if (!gst_buffer_map(buf, &map, GST_MAP_WRITE)) { gst_buffer_unref(buf); return GST_FLOW_ERROR; }
    if (s->out_w == HALF_W && s->out_h == HALF_H && s->out_fmt == 0) {
        memcpy(map.data, s->half, osize);
    } else {
        struct hscale_ctx hc = { .src = s->half, .sw = HALF_W, .dw = s->out_w, .dst = s->inter,
                                 .x0tab = s->hx0, .wxtab = s->hwx, .nrows = HALF_H };
        parallel_rows(HALF_H, hscale_rows, &hc);
        struct vscale_ctx vc = { .inter = s->inter, .sw = HALF_H, .dw = s->out_w, .dh = s->out_h,
                                 .fmt = s->out_fmt, .dst = map.data, .y0tab = s->vy0, .wytab = s->vyw };
        parallel_rows(s->out_h, vscale_rows, &vc);
    }
    gst_buffer_unmap(buf, &map);

    GstClockTime pts = (GstClockTime)(s->nframes * period_us) * GST_USECOND;
    GST_BUFFER_PTS(buf) = pts;
    GST_BUFFER_DTS(buf) = GST_CLOCK_TIME_NONE;
    GST_BUFFER_DURATION(buf) = (GstClockTime)period_us * GST_USECOND;
    s->nframes++;
    if (s->nframes <= 3 || (s->nframes % 30) == 0)
        GST_INFO("frame %" G_GUINT64_FORMAT ": luma=%.1f exp=%d dgain=%.2f wb=%.2f/%.2f 耗时约%.0fms(t_start 起 %.0fms)",
                 s->nframes, st.luma, s->a.exp_cur, s->a.dgain, s->a.wb_r, s->a.wb_b,
                 (g_get_monotonic_time() - t_frame) / 1000.0,
                 (g_get_monotonic_time() - s->t_start_us) / 1000.0);

    *outbuf = buf;
    return GST_FLOW_OK;
}

static void gst_thyme_cam_src_class_init(GstThymeCamSrcClass *klass)
{
    GObjectClass *gobject_class = G_OBJECT_CLASS(klass);
    GstBaseSrcClass *src_class = GST_BASE_SRC_CLASS(klass);
    GstElementClass *element_class = GST_ELEMENT_CLASS(klass);

    gobject_class->set_property = gst_thyme_cam_src_set_property;
    gobject_class->get_property = gst_thyme_cam_src_get_property;
    gobject_class->finalize = gst_thyme_cam_src_finalize;

    g_object_class_install_property(gobject_class, PROP_PREP_SCRIPT,
        g_param_spec_string("prep-script", "prep-script", "cam-prep shell script", DEFAULT_PREP, G_PARAM_READWRITE | G_PARAM_STATIC_STRINGS));
    g_object_class_install_property(gobject_class, PROP_VIDEO_DEVICE,
        g_param_spec_string("video-device", "video-device", "V4L2 video capture node (不叫 device：Qt 会用 QCamera 枚举到的 /dev/videoN 覆盖 device)", "/dev/video2", G_PARAM_READWRITE | G_PARAM_STATIC_STRINGS));
    g_object_class_install_property(gobject_class, PROP_SENSOR_DEVICE,
        g_param_spec_string("sensor-device", "sensor-device", "s5khmx subdev (exposure control)", "/dev/v4l-subdev26", G_PARAM_READWRITE | G_PARAM_STATIC_STRINGS));
    g_object_class_install_property(gobject_class, PROP_TARGET,
        g_param_spec_double("target", "target", "AE target luma (10-bit, black removed)", 8, 900, 128, G_PARAM_READWRITE | G_PARAM_STATIC_STRINGS));
    g_object_class_install_property(gobject_class, PROP_AE,
        g_param_spec_boolean("ae", "ae", "enable auto exposure", TRUE, G_PARAM_READWRITE | G_PARAM_STATIC_STRINGS));
    g_object_class_install_property(gobject_class, PROP_AWB,
        g_param_spec_boolean("awb", "awb", "enable auto white balance", TRUE, G_PARAM_READWRITE | G_PARAM_STATIC_STRINGS));

    gst_element_class_set_static_metadata(element_class,
        "Thyme camera source", "Source/Video",
        "s5khmx pgAA capture + 3A + demosaic for Xiaomi 10S (thyme) on mainline Linux",
        "thyme-desktop-project");

    static GstStaticPadTemplate srctemplate = GST_STATIC_PAD_TEMPLATE("src", GST_PAD_SRC, GST_PAD_ALWAYS,
        GST_STATIC_CAPS("video/x-raw, "
            "format = (string) { RGB, RGBA, BGRx, xRGB }, "
            "width = (int) [ 16, 3008 ], "
            "height = (int) [ 16, 2256 ], "
            "framerate = (fraction) [ 1/1, 30/1 ]"));
    gst_element_class_add_static_pad_template(element_class, &srctemplate);

    src_class->start = gst_thyme_cam_src_start;
    src_class->stop = gst_thyme_cam_src_stop;
    src_class->set_caps = gst_thyme_cam_src_set_caps;
    src_class->create = gst_thyme_cam_src_create;
}

static void gst_thyme_cam_src_init(GstThymeCamSrc *s)
{
    s->prep_script = g_strdup(DEFAULT_PREP);
    s->video_dev = g_strdup("/dev/video2");
    s->sensor_dev = g_strdup("/dev/v4l-subdev26");
    s->fd_sensor = -1;
    s->v.fd = -1;
    s->a.enable_ae = 1; s->a.enable_awb = 1;
    s->a.exp_min = 8; s->a.exp_max = 2351; s->a.exp_cur = 2351;
    s->a.dgain = 1.0; s->a.wb_r = 1.0; s->a.wb_b = 1.0; s->a.target = 128;
    s->black = 64;
    gst_base_src_set_format(GST_BASE_SRC(s), GST_FORMAT_TIME);
    gst_base_src_set_live(GST_BASE_SRC(s), TRUE);
}

static gboolean plugin_init(GstPlugin *plugin)
{
    GST_DEBUG_CATEGORY_INIT(gst_thyme_cam_src_debug, "thymecamsrc", 0, "Thyme camera source");
    return gst_element_register(plugin, "thymecamsrc", GST_RANK_NONE, gst_thyme_cam_src_get_type());
}

GST_PLUGIN_DEFINE(GST_VERSION_MAJOR, GST_VERSION_MINOR, thymecam,
                  "Thyme (Xiaomi 10S) s5khmx pgAA camera source with 3A",
                  plugin_init, "1.0", "LGPL", "thymecam", "https://github.com/wenmomo112/thyme-desktop")