#!/usr/bin/env python3
# thyme —— 手机系统自研组件（单文件多调用；/usr/local/bin 下各命令名均为指向本文件的符号链接）
import fcntl, fnmatch, glob, json, os, random, re, shlex, shutil, signal, struct, subprocess as S, sys, threading as T, time
os.environ.setdefault("DISPLAY", ":0")
os.environ.setdefault("HOME", "/root")

def L(p, m):
    try: open(p, "a").write("%s %s\n" % (time.strftime("%F %T"), m))
    except OSError: pass

def R(c, t=20):
    try:
        q = S.run(c, shell=True, capture_output=True, text=True, timeout=t)
        return q.returncode, ((q.stdout or "") + (q.stderr or "")).strip()
    except S.TimeoutExpired: return 124, "超时"
    except Exception as e: return 1, str(e)

def rd(p, d=""):
    try: return open(p).read().strip()
    except OSError: return d

def wr(p, s):
    try: open(p, "w").write(s); return 1
    except OSError: return 0

def procs():
    for d in glob.glob("/proc/[0-9]*"):
        try: yield int(d[6:]), open(d + "/cmdline", "rb").read().replace(b"\0", b" ").decode("utf-8", "ignore").strip()
        except OSError: pass

def gp(pat):
    r = re.compile(pat); me = os.getpid()
    return [p for p, c in procs() if p != me and r.search(c)]

def cp(n):
    o = []
    for d in glob.glob("/proc/[0-9]*"):
        try:
            if open(d + "/comm").read().strip() == n: o.append(int(d[6:]))
        except OSError: pass
    return o

def K(ps, s=signal.SIGTERM):
    for p in ps:
        try: os.kill(p, s)
        except OSError: pass

def sp(argv, log=None, env=None):
    o = open(log, "a") if log else S.DEVNULL
    return S.Popen(argv, stdin=S.DEVNULL, stdout=o, stderr=o, env=env, start_new_session=True, close_fds=True)

def wf(fn, n, s=1):
    for _ in range(n):
        if fn(): return 1
        time.sleep(s)
    return 0

def senv():
    if os.environ.get("DBUS_SESSION_BUS_ADDRESS"): return
    for p, c in procs():
        if not any(k in c for k in ("fcitx5", "xfwm4", "xfce4-panel")): continue
        try: e = open("/proc/%d/environ" % p, "rb").read().decode("utf-8", "ignore").split("\0")
        except OSError: continue
        for kv in e:
            if kv.startswith("DBUS_SESSION_BUS_ADDRESS="): os.environ["DBUS_SESSION_BUS_ADDRESS"] = kv.split("=", 1)[1]; return

def bld(): return (sorted(glob.glob("/sys/class/backlight/*")) or [""])[0]
def blmax():
    try: return int(open(bld() + "/max_brightness").read())
    except Exception: return 2047
def blcur():
    try: return int(open(bld() + "/brightness").read())
    except Exception: return blmax()
def blw(v):
    try: open(bld() + "/brightness", "w").write(str(int(v))); return 1
    except Exception: return 0
def batt():
    for d in sorted(glob.glob("/sys/class/power_supply/*")):
        v = rd(d + "/capacity")
        if v.isdigit(): return int(v), rd(d + "/status", "未知")
    return None, None
def tc():
    for z in sorted(glob.glob("/sys/class/thermal/thermal_zone*/temp")):
        v = rd(z)
        if re.fullmatch(r"-?\d+", v) and int(v) > 1000: return int(v) // 1000
def dip():
    return R("ip -4 -o addr show|awk '{print $4}'|cut -d/ -f1|grep -v '^127.0.0.1$'|head -1", 4)[1] or R("hostname -I|awk '{print $1}'", 3)[1]

# ---------------- 开机钩子 ----------------
def net_up():
    if os.access("/usr/local/bin/thyme-net", os.X_OK):
        return R("/usr/local/bin/thyme-net up", 60)
    R("ip addr replace 192.168.1.91/24 dev wlan0;ip route replace default via 192.168.1.1 dev wlan0")
    wr("/etc/resolv.conf", "nameserver 192.168.1.1\nnameserver 8.8.8.8\n")

def cmd_boot(a=None):
    # 开机 hook 由 /sbin/init 拉起，环境里没有 HOME（HOME=/），会让 dbus session 里的 xfconfd 把配置写到 /.config 而不是 /root/.config，
    # 结果桌面起来是出厂默认面板/英文/图标全变。这里强制补齐登录环境。
    os.environ["HOME"] = "/root"; os.environ["USER"] = "root"; os.environ["LOGNAME"] = "root"
    os.environ["LANG"] = "zh_CN.UTF-8"; os.environ["LANGUAGE"] = "zh_CN:zh"; os.environ["LC_MESSAGES"] = "zh_CN.UTF-8"
    lg = "/tmp/thyme-boot.log"; L(lg, "boot-hook start")
    R("ip link set lo up;ip addr add 127.0.0.1/8 dev lo;ip -6 addr add ::1/128 dev lo")
    R("ip link set wlan0 up;iw dev wlan0 set power_save off")
    c = "/etc/wpa_supplicant/wpa.conf"
    if not os.path.exists(c): c = "/etc/wpa_supplicant/wpa-24g.conf"
    if os.path.exists(c):
        R("pkill -x wpa_supplicant"); time.sleep(1); os.makedirs("/run/wpa_supplicant", exist_ok=True)
        R("wpa_supplicant -B -i wlan0 -D nl80211 -c %s -f /tmp/wpa.log" % c)
        wf(lambda: R("iw dev wlan0 link", 3)[1].startswith("Connected"), 30)
    net_up()
    R("mkdir -p /run/sshd")
    if not os.path.exists("/etc/ssh/ssh_host_ed25519_key"): R("ssh-keygen -A")
    R("pkill -x sshd"); time.sleep(1); R("/usr/sbin/sshd 2>/tmp/sshd.err")
    L(lg, "boot-hook net/sshd done")
    if os.path.exists("/sys/class/bluetooth"):
        if bt_ensure():
            if wf(lambda: os.path.exists("/sys/class/bluetooth/hci0"), 15): btctl("power", "on", t=25); btctl("pairable", "on", t=8); btctl("system-alias", "thyme", t=8)
            L(lg, "bluetooth: %s" % ("on" if bt_show()["powered"] else "off"))
    if os.access("/usr/local/bin/desktop", os.X_OK): cmd_desktop(["start"])
    if os.access("/usr/local/bin/sunshine-start", os.X_OK) and R("pgrep -x sunshine", 3)[0] != 0:
        time.sleep(5)
        sp(["/usr/local/bin/sunshine-start"], "/tmp/sunshine.log")
    if os.access("/usr/sbin/chronyd", os.X_OK):
        R("pkill -x chronyd"); time.sleep(1); sp(["/usr/sbin/chronyd", "-f", "/etc/chrony/chrony.conf"], "/tmp/chronyd.log")
    if not gp("thyme-svc run"): sp(["/usr/local/bin/thyme-svc", "run"], "/tmp/thyme-svc.log"); time.sleep(2)
    if os.access("/usr/lib/systemd/systemd-udevd", os.X_OK):
        os.makedirs("/run/udev/rules.d", exist_ok=True)
        if not cp("systemd-udevd"): sp(["/usr/lib/systemd/systemd-udevd", "--daemon"], "/tmp/udevd.log"); time.sleep(2)
        R("udevadm trigger --action=add --subsystem-match=input")
    if os.access("/usr/local/bin/thyme-powersave", os.X_OK) and not gp("thyme-powersave run"):
        sp(["/usr/local/bin/thyme-powersave", "run"], "/var/log/thyme-powersave.log")
    if os.access("/usr/local/bin/thyme-powerkey", os.X_OK): cmd_powerkey(["start"])
    if os.access("/usr/local/bin/screen-guard", os.X_OK):
        wf(lambda: R("xprintidle", 2)[0] == 0, 30)
        if not gp("screen-guard"): sp(["/usr/local/bin/screen-guard"], "/var/log/thyme-screen.log")
    L(lg, "boot-hook done")

# ---------------- 服务守护 ----------------
SVC = "/tmp/thyme-svc.log"
def _ewifi():
    if R("iw dev wlan0 link", 4)[1].startswith("Connected"): return
    L(SVC, "wlan0 未连接，尝试重连"); R("ip link set wlan0 up"); os.makedirs("/run/wpa_supplicant", exist_ok=True)
    if not cp("wpa_supplicant"): R("wpa_supplicant -B -i wlan0 -D nl80211 -c /etc/wpa_supplicant/wpa.conf -f /tmp/wpa.log")
    wf(lambda: R("iw dev wlan0 link", 4)[1].startswith("Connected"), 20)
    net_up()
def _esshd():
    if cp("sshd"): return
    L(SVC, "sshd 不在，拉起"); R("mkdir -p /run/sshd")
    if not os.path.exists("/etc/ssh/ssh_host_ed25519_key"): R("ssh-keygen -A")
    R("/usr/sbin/sshd 2>>/tmp/sshd.err")
def _edocker():
    if cp("dockerd"): return 1
    L(SVC, "dockerd 不在，拉起"); sp(["dockerd", "-H", "unix:///var/run/docker.sock"], "/tmp/dockerd.log")
    ok = wf(lambda: R("docker info", 5)[0] == 0, 60); L(SVC, "dockerd 就绪" if ok else "dockerd 启动超时"); return ok
def _ectr(n):
    if R("docker container inspect " + n, 5)[0] or R("docker inspect -f '{{.State.Running}}' " + n, 5)[1] == "true": return
    L(SVC, "容器 %s 未运行，docker start" % n); R("docker start " + n, 30)
def _edesktop():
    if gp("Xorg :0") or not os.access("/usr/local/bin/desktop", os.X_OK): return
    try:
        f = open("/tmp/thyme-desktop.lock", "w"); fcntl.flock(f, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError: return
    f.close()
    if not gp("Xorg :0"): L(SVC, "X 未运行，拉起桌面"); cmd_desktop(["start"])
def _esimple(name, pat=None, argv=None, log=None):
    if gp(pat or name) or not os.access("/usr/local/bin/" + name, os.X_OK): return
    L(SVC, name + " 不在，拉起"); sp(argv or ["/usr/local/bin/" + name], log)
def cmd_svc(a):
    m = a[0] if a else ""
    def once():
        _ewifi(); _esshd()
        if shutil.which("dockerd") and shutil.which("docker") and _edocker(): _ectr("snowluma"); _ectr("astrbot")
        _edesktop()
        if os.path.exists("/sys/class/bluetooth/hci0"):
            try:
                if bt_ensure() and not bt_show()["powered"]: btctl("power", "on", t=25); btctl("pairable", "on", t=8)
            except Exception: pass
        _esimple("screen-guard", log="/var/log/thyme-screen.log")
        if gp("Xorg :0"): _esimple("thyme-winfit", log="/tmp/thyme-winfit.log")
        if not gp("thyme-powerkey"): cmd_powerkey(["start"])
        _esimple("thyme-powersave", "thyme-powersave run", ["/usr/local/bin/thyme-powersave", "run"], "/var/log/thyme-powersave.log")
    if m == "once": once()
    elif m == "run":
        L(SVC, "守护启动 pid=%d" % os.getpid())
        while 1:
            try: once()
            except Exception as e: L(SVC, "svc 异常 %s" % e)
            time.sleep(20)
    else: print("用法: thyme-svc once|run")

# ---------------- 桌面会话控制 ----------------
def x_alive(): return R("xprintidle", 3)[0] == 0
def desktop_start():
    K(gp("Xorg :0")); K(gp("desktop-session")); time.sleep(1); R("chvt 1")
    sp(["Xorg", ":0", "-config", "/etc/X11/xorg.conf", "-logfile", "/tmp/xorg.log", "-noreset"], "/tmp/xorg.out")
    if not wf(x_alive, 40): print("X 未起来，见 /tmp/xorg.log"); return 1
    os.makedirs("/tmp/runtime-root", exist_ok=True); os.chmod("/tmp/runtime-root", 0o700)
    env = dict(os.environ, HOME="/root", USER="root", LOGNAME="root", LANG="zh_CN.UTF-8", LANGUAGE="zh_CN:zh", LC_MESSAGES="zh_CN.UTF-8", XDG_RUNTIME_DIR="/tmp/runtime-root")
    sp(["dbus-run-session", "--", "/usr/local/bin/desktop-session"], "/tmp/desktop.log", env=env); time.sleep(2); print("desktop started")
def desktop_stop():
    K(gp("desktop-session")); [K(cp(n)) for n in ("xfce4-panel", "xfwm4", "xfsettingsd", "fcitx5", "xfconfd")]
    K(gp("thyme-cast-super")); K(gp("x11vnc")); K(gp("websockify")); K(gp("screen-guard")); K(gp("thyme-winfit")); time.sleep(1); K(gp("Xorg :0")); print("desktop stopped")
def cmd_desktop(a):
    act = a[0] if a else "status"
    if act == "status":
        for p in set(sum([gp(x) for x in ("Xorg", "xfce4-panel", "xfwm4", "fcitx5", "thyme-cast|websockify|screen-guard")], [])): print(p)
        return
    lk = open("/tmp/thyme-desktop.lock", "w")
    for _ in range(30):
        try: fcntl.flock(lk, fcntl.LOCK_EX | fcntl.LOCK_NB); break
        except OSError: time.sleep(1)
    else: print("另一个 desktop 操作正在进行"); return 1
    try:
        if act == "start": desktop_start()
        elif act == "stop": desktop_stop()
        elif act == "restart": desktop_stop(); time.sleep(1); desktop_start()
        else: print("用法: desktop start|stop|restart|status")
    finally: lk.close()

# ---------------- 窗口自适应：超出工作区的窗口自动缩回屏幕内 ----------------
def cmd_winfit(a=None):
    seen = {}; bad = 0
    while 1:
        rc, out = R("wmctrl -lG", 4)
        if rc:
            bad += 1
            if bad > 30: return 0
            time.sleep(2); continue
        bad = 0
        wx, wy, ww, wh = kb_wa()
        for ln in out.splitlines():
            f = ln.split(None, 7)
            if len(f) < 6: continue
            try: wid = int(f[0], 16); desk = int(f[1]); x = int(f[2]); y = int(f[3]); w = int(f[4]); h = int(f[5])
            except ValueError: continue
            if desk < 0: continue
            if w <= ww and h <= wh and x >= wx - 2 and y >= wy - 2 and x + w <= wx + ww + 2 and y + h <= wy + wh + 2:
                seen.pop(wid, None); continue
            if time.time() - seen.get(wid, 0) < 3: continue
            cls = R("xprop -id 0x%x WM_CLASS" % wid, 2)[1].lower()
            if any(k in cls for k in ("onboard", "xfce4-panel", "xfdesktop", "thyme-toast")): continue
            nw = min(w, ww - 8); nh = min(h, wh - 8)
            nx = max(wx + 4, min(x, wx + ww - nw - 4)); ny = max(wy + 4, min(y, wy + wh - nh - 4))
            seen[wid] = time.time()
            L("/tmp/thyme-winfit.log", "fit 0x%x %dx%d+%d+%d -> %dx%d+%d+%d" % (wid, w, h, x, y, nw, nh, nx, ny))
            R("wmctrl -ir 0x%x -e 0,%d,%d,%d,%d" % (wid, nx, ny, nw, nh), 4)
        time.sleep(1.5)

# ---------------- 桌面会话本体 ----------------
def cmd_session(a=None):
    env = dict(os.environ, DISPLAY=":0", HOME="/root", XDG_RUNTIME_DIR="/tmp/runtime-root", LANG="zh_CN.UTF-8",
               LANGUAGE="zh_CN:zh", LC_MESSAGES="zh_CN.UTF-8", GTK_IM_MODULE="fcitx", QT_IM_MODULE="fcitx",
               XMODIFIERS="@im=fcitx", XIM="fcitx", XIM_PROGRAM="fcitx5", GTK_THEME="Adwaita:dark", QT_QPA_PLATFORMTHEME="gtk3")
    env.pop("LC_ALL", None)
    for ln in rd("/etc/profile.d/thyme-proxy.sh").splitlines():
        m = re.match(r"\s*export\s+([A-Za-z_]\w*)=(.*)", ln)
        if m: env[m.group(1)] = m.group(2).strip().strip('"').strip("'")
    os.environ.clear(); os.environ.update(env)
    os.makedirs("/tmp/runtime-root", exist_ok=True); os.makedirs("/root/.config/xfce4/xfconf/xfce-perchannel-xml", exist_ok=True)
    for n in ("tint2", "openbox", "xfce4-panel", "xfwm4"): K(cp(n))
    R("xsetroot -solid '#0b0f14'"); sp(["xfwm4"], "/tmp/xfwm4.log"); time.sleep(1)
    if os.path.exists("/usr/share/thyme/wall.png"): sp(["feh", "--bg-fill", "/usr/share/thyme/wall.png"])
    sp(["xfsettingsd"], "/tmp/xfsettingsd.log"); time.sleep(1)
    cmd_orient([])
    sp(["fcitx5", "-d", "--replace"], "/tmp/fcitx5.log"); time.sleep(2); cmd_orient([])
    sp(["xfce4-panel"], "/tmp/xfce4-panel.log"); sp(["xfce4-power-manager"], "/tmp/xfce4-power-manager.log")
    if not gp("thyme-winfit"): sp(["/usr/local/bin/thyme-winfit"], "/tmp/thyme-winfit.log")
    if not gp("screen-guard"): sp(["/usr/local/bin/screen-guard"])
    if os.access("/usr/local/bin/thyme-cast", os.X_OK):
        with open("/tmp/thyme-cast-boot.log", "a") as lf: S.run(["/usr/local/bin/thyme-cast", "start"], stdout=lf, stderr=lf)
    if not gp("desktop-welcome"):
        sp(["xfce4-terminal", "--disable-server", "--maximize", "--font=" + rd("/etc/thyme-term-font", "DejaVu Sans Mono 15"),
            "--hide-menubar", "--command=/usr/local/bin/desktop-welcome"], "/tmp/desktop.log")
    time.sleep(2); R("fcitx5-remote -o"); R("fcitx5-remote -s pinyin")
    while 1: time.sleep(3600)

# ---------------- 欢迎终端 ----------------
def cmd_welcome(a=None):
    R("clear"); cap = batt()[0]; t = tc()
    ssid = R(r"iw dev wlan0 link 2>/dev/null|sed -n 's/\tSSID: //p'|head -1")[1]
    ipw = R("ip -4 -br addr show wlan0 2>/dev/null|awk '{print $3}'")[1]
    mem = R("free -m|awk '/Mem:/{print $2}'")[1]
    root = R("df -h /|awk 'NR==2{print $2\" 已用 \"$3\" 可用 \"$4}'")[1]
    print("=" * 50); print("  thyme · 主线 Linux 手机桌面（XFCE 4.18）"); print("=" * 50)
    print(" 内核   : %s" % os.uname().release); print(" 机器   : %s  内存 %s MB" % (os.uname().machine, mem))
    print(" 根文件 : %s\n" % root)
    print(" 无线   : %s" % ssid); print(" 地址   : %s" % ipw)
    print(" 电量   : %s%%  温度 %sC" % ("?" if cap is None else cap, "?" if t is None else t))
    print(" SSH    : ssh root@%s\n" % ipw.split("/")[0])
    print(" 常用   : thyme-sysinfo（CPU/内存/温度/进程排行）\n          进程 → 面板「进程」按钮（图形任务管理器）")
    print("          wifi list | wifi connect <SSID> <密码> | wifi status\n          thyme-cast status | thyme-cast url（投屏）")
    print("=" * 50); print("")
    os.execvp("sh", ["sh"])

# ---------------- 熄屏 / 亮屏 ----------------
SF = "/run/thyme-screen-off"; SL = "/var/log/thyme-screen.log"
def screen_on():
    v = int(rd("/run/thyme-brightness") or blmax())
    R("xset dpms force on"); blw(v); R("xset s reset")
    try: os.unlink(SF)
    except OSError: pass
    L(SL, "on（背光 %d）" % v)
def screen_off(auto=0):
    blw(0); R("xset dpms force off")
    if not auto: wr(SF, "")
    L(SL, "off%s" % (" (--auto)" if auto else ""))
    if os.path.exists("/run/thyme-cast-active"): L(SL, "投屏中，跳过清理")
    else: cmd_prune([])
def cmd_screen(a):
    act = a[0] if a else ""; auto = len(a) > 1 and a[1] == "--auto"
    if act == "off": screen_off(auto)
    elif act == "on": screen_on()
    elif act == "toggle":
        (screen_on if (os.path.exists(SF) or blcur() == 0) else lambda: screen_off(0))()
    elif act == "status": print("off" if (os.path.exists(SF) or blcur() == 0) else "on")
    else: print("用法: thyme-screen off|on|toggle|status")

# ---------------- 熄屏清理（非常驻任务） ----------------
PB = ("Xorg Xwayland xinit dbus-* xfwm4 xfce4-panel wrapper-2.0 panel-* xfconfd xfsettingsd xfce4-settings* xfce4-notifyd "
      "xfce4-power-manager xfce4-session desktop-session screen-guard fcitx5* xvkbd feh thyme-* x11vnc websockify sshd python3 "
      "sh dash bash sleep grep tr awk sed sort head tail cut wc cat tee printf echo date pgrep pkill ps kill uniq dirname "
      "basename mktemp zenity yad").split()
PN = ("Xorg Xwayland xinit init systemd* dbus-daemon dbus-launch dbus-run-session sshd* thyme-* screen-guard desktop-session "
      "desktop xfwm4 xfce4-panel xfsettingsd xfconfd panel-* wrapper-2.0 sh dash bash python3").split()
def _st(pid):
    try: return int(open("/proc/%d/stat" % pid).read().rsplit(")", 1)[1].split()[19])
    except Exception: return 0
def _mt(base, pats): return any(fnmatch.fnmatchcase(base, p) for p in pats)
def cmd_prune(a):
    dry = bool(a) and a[0] == "--dry"
    keep = [l.strip() for l in rd("/etc/thyme-resident.conf").splitlines() if l.strip() and not l.strip().startswith("#")]
    anc = set(); p = os.getpid()
    while p and p != 1:
        anc.add(p)
        try: p = int(open("/proc/%d/stat" % p).read().rsplit(")", 1)[1].split()[1])
        except Exception: break
    xf = cp("xfwm4"); xb = _st(xf[0]) if xf else 0
    vic = []
    for pid, c in procs():
        if pid in anc or not c: continue
        try:
            if "DISPLAY=:0" not in open("/proc/%d/environ" % pid, "rb").read().decode("utf-8", "ignore").split("\0"): continue
        except OSError: continue
        b = c.split()[0].rsplit("/", 1)[-1]
        if xb and _st(pid) < xb:
            if _mt(b, PN): continue
        elif _mt(b, PB) or _mt(b, keep): continue
        if dry: print("[dry] %d %s" % (pid, c))
        else:
            try: os.kill(pid, signal.SIGTERM); vic.append(pid)
            except OSError: pass
    if not dry:
        if vic:
            time.sleep(3)
            for pid in vic:
                if os.path.isdir("/proc/%d" % pid):
                    try: os.kill(pid, signal.SIGKILL)
                    except OSError: pass
        print("prune: 清理 %d 个任务（常驻名单: %s）" % (len(vic), " ".join(keep) or "空"))

# ---------------- 空闲自动熄屏 ----------------
def cmd_guard(a=None):
    lg = "/tmp/screen-guard.log"; cf = {}
    for ln in rd("/etc/thyme-screen.conf").splitlines():
        if "=" in ln: k, v = ln.split("=", 1); cf[k.strip()] = v.strip()
    TO = int(cf.get("TIMEOUT", 180)); BK = int(cf.get("BLANK_BRIGHTNESS", 0)); mx = blmax()
    def busy():
        if not os.path.exists("/run/thyme-cast-active"): return 0
        o = R("ss -Htn state established 2>/dev/null", 5)[1]; return (":5901 " in o) or (":6080 " in o)
    L(lg, "启动：timeout=%ds backlight=%s" % (TO, bld())); off = 0
    while 1:
        if busy():
            if off == 1:
                R("xset dpms force on"); blw(int(rd("/run/thyme-brightness") or mx)); off = 0; L(lg, "投屏中 → 保持常亮")
            time.sleep(3); continue
        rc, o = R("xprintidle", 4); o = o.strip()
        if rc or not o.isdigit(): time.sleep(2); continue
        idle = int(o); thr = TO * 1000
        if off == 0 and idle >= thr: blw(BK); R("xset dpms force off"); off = 1; L(lg, "息屏（空闲 %dms），背光→%d" % (idle, BK))
        elif off == 1 and idle < thr: screen_on(); off = 0; L(lg, "唤醒")
        time.sleep(1)

# ---------------- 省电（CPU 热插拔） ----------------
def cmd_powersave(a):
    act = a[0] if a else ""; cf = {}
    for ln in rd("/etc/thyme-powersave.conf").splitlines():
        if "=" in ln: k, v = ln.split("=", 1); cf[k.strip()] = v.strip()
    IDLE = int(cf.get("IDLE_PCT", 15)); LIGHT = int(cf.get("LIGHT_PCT", 40)); MID = int(cf.get("MID_PCT", 70))
    SM = int(cf.get("SAMPLE", 3)); DW = int(cf.get("DWELL", 15)); lg = cf.get("LOG", "/var/log/thyme-powersave.log")
    PID = "/run/thyme-powersave.pid"; MODE = "/run/thyme-powersave.mode"
    def rst():
        v = [int(x) for x in open("/proc/stat").readline().split()[1:8]]; return sum(v[:3]), v[3] + v[4] + v[5]
    def busy():
        pb, pi = rst(); time.sleep(SM); b, i = rst(); dt = (b - pb) + (i - pi)
        return 0 if dt <= 0 else (b - pb) * 100 // dt
    def ncpu():
        m = re.match(r"(\d+)(?:-(\d+))?", rd("/sys/devices/system/cpu/online"))
        return 1 if not m else (int(m.group(2)) - int(m.group(1)) + 1 if m.group(2) else 1)
    def setc(n):
        n = max(1, min(8, int(n)))
        for i in range(7, 0, -1):
            p = "/sys/devices/system/cpu/cpu%d/online" % i
            if os.path.exists(p): wr(p, "0" if i >= n else "1")
    if act == "start":
        try: pid = int(rd(PID))
        except ValueError: pid = 0
        if pid and os.path.exists("/proc/%d" % pid): print("已在运行 pid=%d" % pid); return
        p = sp(["/usr/local/bin/thyme-powersave", "run"], lg); wr(PID, str(p.pid)); wr(MODE, "auto\n")
        L(lg, "启动守护 pid=%d idle<%d%% light<%d%% mid<%d%% 采样%ds" % (p.pid, IDLE, LIGHT, MID, SM)); print("省电守护已启动（pid %d）" % p.pid)
    elif act == "run":
        wr(PID, str(os.getpid())); cur = ncpu(); hit = None; last = 0
        while 1:
            m = rd(MODE)
            if m.isdigit() and 1 <= int(m) <= 8:
                if cur != int(m): setc(m); cur = int(m); L(lg, "手动锁定 %s 核" % m)
                time.sleep(SM); continue
            pct = busy(); now = int(time.time())
            if blcur() == 0: t = 1
            elif os.path.exists("/run/thyme-cast-active"): t = 4
            elif pct < IDLE: t = 1
            elif pct < LIGHT: t = 2
            elif pct < MID: t = 4
            else: t = 8
            if t != cur:
                if t == hit:
                    if now - last >= DW: setc(t); L(lg, "负载 %d%% → %d核 改为 %d核" % (pct, cur, t)); cur = t; last = now
                else: hit = t
            else: hit = t
            time.sleep(1)
    elif act == "stop":
        try: K([int(rd(PID))])
        except ValueError: pass
        try: os.unlink(PID)
        except OSError: pass
        wr(MODE, "auto\n"); setc(8); L(lg, "停止守护，恢复 8 核"); print("已停止，恢复全核")
    elif act == "status":
        print("在线核心 : %d/8  （%s）" % (ncpu(), rd("/sys/devices/system/cpu/online")))
        print("平均负载 : %s" % " ".join(open("/proc/loadavg").read().split()[:3]))
        print("当前频率 : %s GHz" % (int(rd("/sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq", "0")) / 1e6))
        try: pid = int(rd(PID))
        except ValueError: pid = 0
        print("守护     : %s" % (("运行中 pid=%d  模式=%s" % (pid, rd(MODE))) if pid and os.path.exists("/proc/%d" % pid) else "未运行"))
        print("屏幕     : %s" % ("已息屏（会降到 1 核）" if blcur() == 0 else "亮屏"))
    elif act == "set":
        v = a[1] if len(a) > 1 else "1"; wr(MODE, v + "\n"); print("锁定 %s 核（守护不在跑就直接改）" % v)
        try: pid = int(rd(PID))
        except ValueError: pid = 0
        if not (pid and os.path.exists("/proc/%d" % pid)): setc(v)
    elif act == "auto": wr(MODE, "auto\n"); print("回到自动模式")
    elif act == "log":
        try: print("".join(open(lg).readlines()[-30:]) or "还没有记录")
        except OSError: print("还没有记录")
    else: print("用法: thyme-powersave start|run|stop|status|set N|auto|log")

# ---------------- 电源（无 systemd，直接走 reboot(2)） ----------------
def cmd_power(a):
    import ctypes
    act = a[0] if a else ""; lp = "/tmp/thyme-power.log"
    def call(cmd, arg=None):
        libc = ctypes.CDLL(None, use_errno=True); ctypes.set_errno(0)
        r = libc.syscall(142, 0xFEE1DEAD, 672274793, cmd, 0 if arg is None else ctypes.c_char_p(arg.encode()))
        return r, ctypes.get_errno()
    def sysrq(ch):
        try: open("/proc/sysrq-trigger", "w").write(ch); return 1
        except Exception as e: L(lp, "sysrq %s failed: %s" % (ch, e)); return 0
    if act == "test": r, e = call(0xDEADBEEF); print("reboot syscall probe: ret=%s errno=%s (期望 -1 / 22 EINVAL)" % (r, e))
    elif act in ("reboot", "poweroff"):
        R("sync"); L(lp, act)
        r, e = call(0x01234567 if act == "reboot" else 0x4321FEDC); L(lp, "%s ret=%s errno=%s" % (act, r, e))
        if r: sysrq("b" if act == "reboot" else "o")
    elif act == "fastboot":
        R("sync"); L(lp, "fastboot")
        for m in ("fastboot", "bootloader"): r, e = call(0xA1B2C3D4, m); L(lp, "fastboot mode=%s ret=%s errno=%s" % (m, r, e)); time.sleep(0.2)
        sysrq("b")
    else: print("用法: thyme-power reboot|poweroff|fastboot|test")

# ---------------- 电源键（evdev） ----------------
PKL = "/var/log/thyme-powerkey.log"; PKP = "/run/thyme-powerkey.pid"
def pk_find():
    try: raw = open("/proc/bus/input/devices").read()
    except OSError: return None
    for b in raw.split("\n\n"):
        if 'Name="' in b and "pwrkey" in b.lower():
            for ln in b.splitlines():
                if ln.startswith("H: Handlers="):
                    for t in ln.split("=", 1)[1].split():
                        if t.startswith("event"): return "/dev/input/" + t
def pk_async(cmd):
    try: S.Popen(cmd, env=dict(os.environ, DISPLAY=":0", HOME="/root", XDG_RUNTIME_DIR="/tmp/runtime-root"), stdout=S.DEVNULL, stderr=S.DEVNULL, start_new_session=True)
    except Exception as e: L(PKL, "执行失败 %s: %s" % (cmd, e))
def pk_loop():
    dev = os.environ.get("THYME_PK_DEV") or pk_find()
    if not dev: L(PKL, "找不到电源键设备"); sys.exit(1)
    L(PKL, "监听 %s" % dev); sz = struct.calcsize("llHHi"); wr(PKP, str(os.getpid()))
    fd = os.open(dev, os.O_RDONLY); t0 = 0.0; down = 0; last = 0.0
    try:
        while 1:
            data = os.read(fd, sz * 64)
            if not data: time.sleep(0.2); continue
            for off in range(0, len(data) - sz + 1, sz):
                _, _, et, code, val = struct.unpack("llHHi", data[off:off + sz])
                if et != 1 or code != 116: continue
                if val == 1:
                    if not down: down = 1; t0 = time.time()
                elif val == 0 and down:
                    down = 0; held = time.time() - t0
                    if time.time() - last < 0.4: continue
                    last = time.time()
                    if held >= 2: L(PKL, "长按 %.1fs → 电源菜单" % held); pk_async(["/usr/local/bin/thyme-powermenu"])
                    else: L(PKL, "短按 %.2fs → 切屏" % held); pk_async(["/usr/local/bin/thyme-screen", "toggle"])
    finally:
        os.close(fd)
        try: os.unlink(PKP)
        except OSError: pass
def cmd_powerkey(a):
    cmd = a[0] if a else "status"
    def ap():
        try: pid = int(rd(PKP)); os.kill(pid, 0); return pid
        except Exception: return 0
    if cmd == "start":
        pid = ap()
        if pid: print("已在运行 (pid %d)" % pid); return
        sp(["/usr/local/bin/thyme-powerkey", "foreground"]); print("started")
    elif cmd == "stop":
        pid = ap()
        if pid: os.kill(pid, signal.SIGTERM); print("stopped (pid %d)" % pid)
        else: print("未运行")
    elif cmd == "foreground": pk_loop()
    elif cmd == "status": print(("运行中 pid %d，设备 %s" % (ap(), pk_find())) if ap() else "未运行")
    elif cmd == "log":
        try: print(open(PKL).read().strip()[-3000:] or "（空）")
        except OSError: print("（无日志）")
    else: print("用法: thyme-powerkey start|stop|status|log")

# ---------------- 长按电源键的电源菜单 ----------------
def cmd_powermenu(a=None):
    env = dict(os.environ, DISPLAY=":0", HOME="/root", XDG_RUNTIME_DIR="/tmp/runtime-root", LANG="C.UTF-8", LC_ALL="C.UTF-8", GTK_A11Y="none")
    os.makedirs("/tmp/runtime-root", exist_ok=True)
    try:
        _, _, ww, wh = kb_wa()
        p = S.run(["zenity", "--list", "--title=Power", "--text=", "--column=item", "--hide-header", "--width=%d" % min(820, ww - 40), "--height=%d" % min(1080, wh - 90),
                   "熄屏 / 亮屏", "重启桌面", "重启手机", "重启到 Fastboot", "关机"], capture_output=True, text=True, env=env)
    except Exception as e: L("/tmp/thyme-powermenu.log", str(e)); return
    c = (p.stdout or "").strip()
    if c == "熄屏 / 亮屏": cmd_screen(["toggle"])
    elif c == "重启桌面": sp(["/usr/local/bin/desktop", "restart"], "/tmp/powermenu-desktop.log")
    elif c == "重启手机": sp(["/usr/local/bin/thyme-power", "reboot"], "/tmp/thyme-power.out")
    elif c == "重启到 Fastboot": sp(["/usr/local/bin/thyme-power", "fastboot"], "/tmp/thyme-power.out")
    elif c == "关机": sp(["/usr/local/bin/thyme-power", "poweroff"], "/tmp/thyme-power.out")