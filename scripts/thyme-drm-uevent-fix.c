/*
 * thyme-drm-uevent-fix.c — LD_PRELOAD 垫片：让 Mesa 在 msm_dpu 内核上重新认出 freedreno GPU
 *
 * 问题（2026-12 实测于 thyme / 小米 10S）：
 *   - 主线内核 6.1x 把高通 DRM 驱动拆成了 msm_dpu / msm_gpu，/sys/dev/char/226:N/device/uevent
 *     里写的是 DRIVER=msm_dpu；而 Ubuntu 24.04 的 Mesa 25.2.8 在做 Wayland EGL 设备选择时
 *     按 uevent 的 DRIVER= 去匹配它的驱动表（只有 "msm"，没有 "msm_dpu"），匹配不到 →
 *     "libEGL warning: MESA-LOADER: failed to retrieve device information" →
 *     Qt/EGL 客户端全部回退到 llvmpipe 软件渲染（每个 QtQuick 应用 8 个 llvmpipe 线程把 8 核吃满，
 *     整机发卡）。Lomiri 合成器走 gbm(drmGetVersion) 不受影响，所以只有应用卡。
 *
 * 做法：拦截 open/open64/openat/openat64/fopen/fopen64，凡是打开
 *     /sys/dev/char/226:N/device/uevent
 *   的请求，改为返回一个内容里把 "DRIVER=msm_dpu" 换成 "DRIVER=msm" 的内存文件。
 *   其它路径原样透传。
 *
 * 编译：gcc -O2 -fPIC -shared -o libthyme-drmfix.so thyme-drm-uevent-fix.c -ldl
 * 安装：install -m755 libthyme-drmfix.so /usr/local/lib/libthyme-drmfix.so
 * 启用：export LD_PRELOAD=/usr/local/lib/libthyme-drmfix.so
 *       （或写进 /etc/environment / ~/.config/environment.d/ 对整机会话生效）
 * 自检：LD_PRELOAD=... qmlscene xxx.qml 时 QSG_INFO=1 应显示 GL_RENDERER: FD650 (freedreno)
 */
#define _GNU_SOURCE
#include <stdarg.h>
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <unistd.h>
#include <fcntl.h>
#include <dlfcn.h>
#include <sys/mman.h>
#include <sys/syscall.h>

static int is_target(const char *path)
{
    if (!path) return 0;
    if (strncmp(path, "/sys/dev/char/226:", 18) != 0) return 0;
    size_t n = strlen(path);
    const char *suf = "/device/uevent";
    size_t m = strlen(suf);
    return n > m && strcmp(path + n - m, suf) == 0;
}

/* 生成改写后的 memfd；失败返回 -1 */
static int make_fixed_fd(const char *path)
{
    int (*real_open)(const char *, int, ...) = dlsym(RTLD_NEXT, "open");
    if (!real_open) return -1;
    int fd = real_open(path, O_RDONLY | O_CLOEXEC);
    if (fd < 0) return -1;
    char buf[4096];
    ssize_t n = read(fd, buf, sizeof(buf) - 1);
    close(fd);
    if (n <= 0) return -1;
    buf[n] = 0;
    char *p = strstr(buf, "DRIVER=msm_dpu");
    if (!p) return -1;
    /* 原地改写（长度不变，15 字节 → 15 字节）：
     * "DRIVER=msm_dpu\n" → "DRIVER=msm\n\n\n\n\n"；解析按行读时后面多出的空行无影响 */
    memcpy(p, "DRIVER=msm\n\n\n\n\n", 15);
    int mfd = (int)syscall(SYS_memfd_create, "thyme-uevent", MFD_CLOEXEC);
    if (mfd < 0) return -1;
    if (write(mfd, buf, (size_t)n) != n) { close(mfd); return -1; }
    lseek(mfd, 0, SEEK_SET);
    return mfd;
}

int open(const char *path, int flags, ...)
{
    static int (*real)(const char *, int, ...) = NULL;
    if (!real) real = dlsym(RTLD_NEXT, "open");
    mode_t mode = 0;
    if (flags & (O_CREAT | O_TMPFILE)) {
        va_list ap; va_start(ap, flags); mode = (mode_t)va_arg(ap, int); va_end(ap);
    }
    if (is_target(path) && !(flags & O_WRONLY)) {
        int fd = make_fixed_fd(path);
        if (fd >= 0) return fd;
    }
    return real(path, flags, mode);
}

int open64(const char *path, int flags, ...)
{
    static int (*real)(const char *, int, ...) = NULL;
    if (!real) real = dlsym(RTLD_NEXT, "open64");
    mode_t mode = 0;
    if (flags & (O_CREAT | O_TMPFILE)) {
        va_list ap; va_start(ap, flags); mode = (mode_t)va_arg(ap, int); va_end(ap);
    }
    if (is_target(path) && !(flags & O_WRONLY)) {
        int fd = make_fixed_fd(path);
        if (fd >= 0) return fd;
    }
    return real(path, flags, mode);
}

int openat(int dirfd, const char *path, int flags, ...)
{
    static int (*real)(int, const char *, int, ...) = NULL;
    if (!real) real = dlsym(RTLD_NEXT, "openat");
    mode_t mode = 0;
    if (flags & (O_CREAT | O_TMPFILE)) {
        va_list ap; va_start(ap, flags); mode = (mode_t)va_arg(ap, int); va_end(ap);
    }
    if (is_target(path) && !(flags & O_WRONLY)) {
        int fd = make_fixed_fd(path);
        if (fd >= 0) return fd;
    }
    return real(dirfd, path, flags, mode);
}

int openat64(int dirfd, const char *path, int flags, ...)
{
    static int (*real)(int, const char *, int, ...) = NULL;
    if (!real) real = dlsym(RTLD_NEXT, "openat64");
    mode_t mode = 0;
    if (flags & (O_CREAT | O_TMPFILE)) {
        va_list ap; va_start(ap, flags); mode = (mode_t)va_arg(ap, int); va_end(ap);
    }
    if (is_target(path) && !(flags & O_WRONLY)) {
        int fd = make_fixed_fd(path);
        if (fd >= 0) return fd;
    }
    return real(dirfd, path, flags, mode);
}

FILE *fopen(const char *path, const char *mode)
{
    static FILE *(*real)(const char *, const char *) = NULL;
    if (!real) real = dlsym(RTLD_NEXT, "fopen");
    if (is_target(path) && mode && mode[0] == 'r') {
        int fd = make_fixed_fd(path);
        if (fd >= 0) return fdopen(fd, mode);
    }
    return real(path, mode);
}

FILE *fopen64(const char *path, const char *mode)
{
    static FILE *(*real)(const char *, const char *) = NULL;
    if (!real) real = dlsym(RTLD_NEXT, "fopen64");
    if (is_target(path) && mode && mode[0] == 'r') {
        int fd = make_fixed_fd(path);
        if (fd >= 0) return fdopen(fd, mode);
    }
    return real(path, mode);
}

/* ---- 第二处：DRM_IOCTL_VERSION 返回的驱动名 ----
 * 该内核里 drm_driver.name 也成了 "msm_dpu"（dmesg 打印的仍是 msm，但 ioctl 返回 msm_dpu），
 * Mesa 的 loader_get_driver_for_fd() 在非 PCI 设备上就是拿这个名字去名字表里查 "msm"，
 * 查不到 → 驱动创建失败 → EGL 初始化失败 → 回退 llvmpipe。
 * 这里拦截 libdrm 的 drmGetVersion，把 "msm_dpu" 原地改成 "msm"。 */
struct thyme_drm_version {
    int major_version;
    int minor_version;
    int patchlevel;
    char *name;
    int name_len;
    char *date;
    int date_len;
    char *desc;
    int desc_len;
};

struct thyme_drm_version *drmGetVersion(int fd)
{
    static struct thyme_drm_version *(*real)(int) = NULL;
    if (!real) real = dlsym(RTLD_NEXT, "drmGetVersion");
    struct thyme_drm_version *v = real ? real(fd) : NULL;
    if (v && v->name && v->name_len >= 7 && strncmp(v->name, "msm_dpu", 7) == 0) {
        memcpy(v->name, "msm\0", 4);
        v->name_len = 3;
    }
    return v;
}