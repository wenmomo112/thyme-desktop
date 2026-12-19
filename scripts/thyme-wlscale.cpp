// thyme-wlscale — LD_PRELOAD input-scale shim for Morph on the thyme (Xiaomi 10S)
// Lomiri/Ubuntu Touch 24.04 port.
//
// Background: on this port Lomiri maximizes Qt Wayland windows with a configure size in
// physical pixels (1080x2277 on a 1080-wide screen, while Qt reports Screen.width=411 and
// dpr=3). See scripts/morph-scaling-fix.sh and docs/MORPH-SCALING-20261220.md.
//
// Two halves work together:
//  1) QML (BrowserWindow.qml / morph-browser.qml): the layout is computed in logical units
//     (window size / dpr = 360x759) so the whole UI fits the 1080-wide physical buffer.
//  2) This shim: the compositor delivers touch events in physical-pixel window coordinates
//     (e.g. x=1005 on a 1080-wide window) because it thinks the surface is 1080 wide.
//     We scale touch point positions back to logical units (divide by dpr) inside
//     QWindowSystemInterface::handleTouchEvent<DefaultDelivery>, the single entry
//     libQt5WaylandClient uses for touch down/move/up (the up event comes with
//     window == nullptr, so the last factor is cached).
//
// Only active when the window really is in the over-maximized state
// (dpr > 1.5 and window width > 1.5 * screen logical width); otherwise it is a no-op.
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
#include <QtGui/5.15.13/QtGui/qpa/qwindowsysteminterface.h>
#include <dlfcn.h>
#include <stdio.h>
#include <stdlib.h>

typedef QWindowSystemInterface QWSI;

static double g_lastFactor = 1.0;   // release events arrive with window == nullptr

static double factor(QWindow *w) {
    if (!w) return g_lastFactor;
    const qreal dpr = w->devicePixelRatio();
    QScreen *s = w->screen() ? w->screen() : QGuiApplication::primaryScreen();
    const qreal sw = s ? s->geometry().width() : 0;
    if (dpr > 1.5 && sw > 0 && w->width() > sw * 1.5) {
        g_lastFactor = 1.0 / dpr;
        return g_lastFactor;
    }
    return 1.0;
}

static int dbg() { static int d = -1; if (d < 0) d = getenv("THYME_SHIM_DEBUG") ? 1 : 0; return d; }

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
    return real(w, ts, dev, out, mods);
}