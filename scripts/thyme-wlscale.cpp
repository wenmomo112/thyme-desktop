// thyme-wlscale — LD_PRELOAD window-size/touch shim for the thyme (Xiaomi 10S)
// Lomiri/Ubuntu Touch 24.04 port.
//
// Background: on this port Lomiri maximizes Qt Wayland windows with a configure size in
// physical pixels (1080x2277 on a 1080-wide screen). Qt takes those numbers as logical
// pixels, so QML sees a 1080-unit-wide desktop-class window while only 360 logical units
// are visible (dpr=3). Consequences:
//   * Morph: the layout overflows the screen -> patched in QML (BrowserWindow.qml) and
//     touch coordinates are rescaled here (see docs/MORPH-SCALING-20261220.md).
//   * lomiri-system-settings: picks its tablet / two-column layout (width >= units.gu(90))
//     on a 1080-unit-wide window and pushes detail pages into an off-screen second column,
//     so tapping entries appears to do nothing (see docs/SETTINGS-SCALING-20261220.md).
//
// What this shim does (all gated on dpr > 1.5, i.e. only on the hi-dpi phone screen):
//  1) QWindowSystemInterface::handleGeometryChange<DefaultDelivery>: if the requested
//     geometry is wider than 1.5 * screen logical width (that's the bogus 1080x2277
//     maximize), clamp it to physical / dpr = 360x759 so QML gets a phone-sized window.
//     Smaller (already logical, e.g. implicit 315x630) geometries pass through untouched.
//  2) QWindowSystemInterface::handleTouchEvent<DefaultDelivery>: the compositor delivers
//     touch events in physical-pixel window coordinates; divide them by dpr so they match
//     the logical layout (works both for the clamped window and for Morph's QML-patched
//     window). The up event arrives with window == nullptr, so the last factor is cached.
//
// Build on device:
//   I=/usr/include/aarch64-linux-gnu/qt5
//   g++ -shared -fPIC -O2 -o libthymewlscale.so scripts/thyme-wlscale.cpp \
//       -I$I -I$I/QtCore -I$I/QtGui -I$I/QtCore/5.15.13 -I$I/QtCore/5.15.13/QtCore \
//       -I$I/QtGui/5.15.13 -I$I/QtGui/5.15.13/QtGui -lQt5Core -lQt5Gui -ldl
// Enable with: THYME_SHIM_DEBUG=1 for stderr tracing.

#include <QtGui/QWindow>
#include <QtGui/QGuiApplication>
#include <QtGui/QScreen>
#include <QtGui/QTouchEvent>
#include <QtCore/QPointF>
#include <QtCore/QList>
#include <QtCore/QRect>
#include <QtGui/5.15.13/QtGui/qpa/qwindowsysteminterface.h>
#include <dlfcn.h>
#include <stdio.h>
#include <stdlib.h>

typedef QWindowSystemInterface QWSI;

static double g_lastFactor = 1.0;   // release events arrive with window == nullptr

static int dbg() { static int d = -1; if (d < 0) d = getenv("THYME_SHIM_DEBUG") ? 1 : 0; return d; }

static double factor(QWindow *w) {
    if (!w) return g_lastFactor;
    const qreal dpr = w->devicePixelRatio();
    if (dpr > 1.5) {
        g_lastFactor = 1.0 / dpr;
        return g_lastFactor;
    }
    g_lastFactor = 1.0;
    return 1.0;
}

// ---------- 1) window geometry clamp ----------
typedef void (*GeomSig)(QWindow*, const QRect&);

#define GEOM_SYM "_ZN22QWindowSystemInterface20handleGeometryChangeINS_15DefaultDeliveryEEEvP7QWindowRK5QRect"

extern "C" void thyme_geom(QWindow *w, const QRect &r) asm(GEOM_SYM);
extern "C" void thyme_geom(QWindow *w, const QRect &r)
{
    static GeomSig real = nullptr;
    if (!real) {
        real = (GeomSig)dlvsym(RTLD_NEXT, GEOM_SYM, "Qt_5_PRIVATE_API");
        if (!real) real = (GeomSig)dlsym(RTLD_NEXT, GEOM_SYM);
    }
    QRect out = r;
    double dpr = w ? w->devicePixelRatio() : 1.0;
    QScreen *s = (w && w->screen()) ? w->screen() : QGuiApplication::primaryScreen();
    if (w && dpr < 1.5 && s) dpr = s->devicePixelRatio();
    const qreal sw = s ? s->geometry().width() : 0;
    if (w && dpr > 1.5 && sw > 0 && r.width() > sw * 1.5 && r.height() > 0)
        out = QRect(int(r.x() / dpr + 0.5), int(r.y() / dpr + 0.5),
                    int(r.width() / dpr + 0.5), int(r.height() / dpr + 0.5));
    if (dbg()) fprintf(stderr, "[SHIM] geom %dx%d dpr=%.2f -> %dx%d\n",
                       r.width(), r.height(), dpr, out.width(), out.height());
    if (real) real(w, out);
}

// ---------- 2) touch coordinate rescale ----------
typedef bool (*TouchSig)(QWindow*, ulong, QTouchDevice*, const QList<QWSI::TouchPoint>&, Qt::KeyboardModifiers);

#define TOUCH_TS_SYM "_ZN22QWindowSystemInterface16handleTouchEventINS_15DefaultDeliveryEEEbP7QWindowmP12QTouchDeviceRK5QListINS_10TouchPointEE6QFlagsIN2Qt16KeyboardModifierEE"

extern "C" bool thyme_touch(QWindow *w, ulong ts, QTouchDevice *dev,
                            const QList<QWSI::TouchPoint> &pts, Qt::KeyboardModifiers mods) asm(TOUCH_TS_SYM);
extern "C" bool thyme_touch(QWindow *w, ulong ts, QTouchDevice *dev,
                            const QList<QWSI::TouchPoint> &pts, Qt::KeyboardModifiers mods)
{
    static TouchSig real = nullptr;
    if (!real) real = (TouchSig)dlvsym(RTLD_NEXT, TOUCH_TS_SYM, "Qt_5_PRIVATE_API");
    const double f = factor(w);
    if (dbg()) {
        fprintf(stderr, "[SHIM] touch n=%d f=%.3f w=%d\n", pts.size(), f, w ? w->width() : -1);
        for (const auto &q : pts)
            fprintf(stderr, "   pt id=%d st=%d at %f,%f\n", q.id, (int)q.state, q.area.x(), q.area.y());
    }
    if (f == 1.0) return real ? real(w, ts, dev, pts, mods) : false;
    QList<QWSI::TouchPoint> out(pts);
    for (int i = 0; i < out.size(); ++i) {
        auto &p = out[i];
        p.normalPosition *= f;
        p.area.moveTo(p.area.x() * f, p.area.y() * f);
        p.area.setSize(p.area.size() * f);
        p.velocity *= float(f);
        for (int j = 0; j < p.rawPositions.size(); ++j) p.rawPositions[j] *= f;
    }
    return real ? real(w, ts, dev, out, mods) : false;
}