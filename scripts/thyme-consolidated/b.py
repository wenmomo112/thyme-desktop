# ---------------- 投屏（x11vnc + websockify + noVNC） ----------------
CF = "/run/thyme-cast-active"; CPW = "/root/.thyme-cast.pass"; CPIN = "/root/.thyme-cast.pin"; CL = "/tmp/thyme-cast.log"; CSL = "/tmp/thyme-cast-super.log"
def cast_conf():
    if not os.path.exists("/etc/thyme-cast.conf"):
        wr("/etc/thyme-cast.conf", "# thyme 投屏配置\nENABLED=0\nPORT_RFB=5901\nPORT_WEB=6080\n# 仅监听 127.0.0.1；远程访问请走 SSH 本地端口转发\n")
    c = {"ENABLED": "0", "PORT_RFB": "5901", "PORT_WEB": "6080", "VNC_WAIT": "5", "VNC_DEFER": "5", "VNC_SCALE": ""}
    for ln in rd("/etc/thyme-cast.conf").splitlines():
        ln = ln.strip()
        if ln and not ln.startswith("#") and "=" in ln: k, v = ln.split("=", 1); c[k.strip()] = v.strip()
    return c
def cast_up(c):
    return bool(gp("x11vnc -display :0 -rfbport %s" % c["PORT_RFB"])) and bool(gp("websockify.*127[.]0[.]0[.]1:%s.*127[.]0[.]0[.]1:%s" % (c["PORT_WEB"], c["PORT_RFB"])))
def cast_url(c):
    # 不再把 VNC 口令放进 URL：URL/浏览器历史/代理日志都会泄露。
    return "http://127.0.0.1:%s/vnc.html?autoconnect=1&resize=scale&quality=6&compression=2&reconnect=1" % c["PORT_WEB"]
def cast_tunnel_hint(c):
    return "ssh -L %s:127.0.0.1:%s root@<手机IP>" % (c["PORT_WEB"], c["PORT_WEB"])
def cast_ensure_pin():
    # 旧版 VNC 经典认证口令最多 8 个有效字符；用 secrets 替代可枚举的 6 位数字。
    import secrets
    pin = rd(CPIN).strip()
    if len(pin) < 8 or pin.isdigit():
        alphabet = "23456789abcdefghjkmnpqrstuvwxyz"
        pin = "".join(secrets.choice(alphabet) for _ in range(8))
        wr(CPIN, pin + "\n"); os.chmod(CPIN, 0o600)
        R("x11vnc -storepasswd '%s' %s" % (pin, CPW)); os.chmod(CPW, 0o600)
    return pin
def cast_toast(title, body, secs=12):
    try:
        p = S.Popen(["/usr/local/bin/thyme-toast", str(secs)], stdin=S.PIPE, stdout=S.DEVNULL, stderr=S.DEVNULL, start_new_session=True)
        p.stdin.write((title + "\n" + body + "\n").encode("utf-8")); p.stdin.close()
    except Exception: pass
def cast_start(c, force=False):
    if c.get("ENABLED", "0") != "1" and not force:
        msg = "旧版 VNC/noVNC 投屏已禁用；请使用 Sunshine + Moonlight。确需临时开启：thyme-cast start --force，并通过 SSH 隧道访问。"
        print(msg)
        cast_toast("旧投屏已禁用", "推荐使用 Sunshine + Moonlight。\n如需 VNC 兜底，请在 SSH 中执行：\nthyme-cast start --force", 12)
        return False
    cast_ensure_pin()
    wr(CF, "")
    if not gp("thyme-cast-super"): sp(["/usr/local/bin/thyme-cast-super"], CSL); time.sleep(3)
    web = c["PORT_WEB"]
    print("投屏仅监听本机：%s" % cast_url(c))
    print("远程电脑先建 SSH 隧道：%s" % cast_tunnel_hint(c))
    print("VNC 口令不写入 URL；需要时在已登录的 SSH 中执行 thyme-cast pin。")
    cast_toast("投屏已开启（仅本机）", "请通过 SSH 端口转发访问：\n%s\n\n口令不显示在通知和 URL 中。" % cast_tunnel_hint(c), 12)
    return True
def cast_stop(c):
    try: os.unlink(CF)
    except OSError: pass
    K(gp("thyme-cast-super")); K(gp("websockify.*127[.]0[.]0[.]1:%s.*127[.]0[.]0[.]1:%s" % (c["PORT_WEB"], c["PORT_RFB"]))); K(gp("x11vnc -display :0 -rfbport %s" % c["PORT_RFB"]))
    print("投屏已关闭"); cast_toast("投屏已关闭", "投屏服务已停止，已恢复息屏策略。", 6)
def cmd_cast(a):
    c = cast_conf(); act = a[0] if a else ""
    force = "--force" in a
    if act in ("start", "on"): cast_start(c, force=force)
    elif act in ("stop", "off"): cast_stop(c)
    elif act == "restart": cast_stop(c); time.sleep(1); cast_start(c, force=force)
    elif act == "toggle":
        if cast_up(c): cast_stop(c)
        else: cast_start(c, force=force)
    elif act == "status":
        r, w = c["PORT_RFB"], c["PORT_WEB"]
        if cast_up(c): print("投屏运行中（仅 127.0.0.1）：%s" % cast_url(c))
        elif gp("websockify.*%s.*127" % w): print("投屏异常：网页服务在、画面服务(x11vnc)不在 → 请再点一次“投”图标重启")
        elif gp("x11vnc -display :0 -rfbport %s" % r): print("投屏异常：画面服务在、网页服务(websockify)不在 → 请再点一次“投”图标重启")
        else: print("投屏未运行（推荐 Sunshine；VNC 兜底需 thyme-cast start --force）")
    elif act == "pin": print(rd(CPIN))
    elif act == "url": print(cast_url(c))
    elif act == "tunnel": print(cast_tunnel_hint(c))
    else: print("用法: thyme-cast start [--force]|stop|toggle|status|pin|url|tunnel"); return 1
def cmd_cast_super(a=None):
    c = cast_conf(); rfb, web = c["PORT_RFB"], c["PORT_WEB"]
    wt, df, sc = c.get("VNC_WAIT") or "5", c.get("VNC_DEFER") or "5", c.get("VNC_SCALE", "")
    vnc = wb = None; tick = 0; bad = 0
    def vnc_probe():
        # x11vnc 进程活着不等于还能接客：libvncserver 偶发卡死后 listen 队列只堆不接（ss 里 Recv-Q 持续 >0）。
        # 每 10 秒真连一次 127.0.0.1:rfb 读 RFB 问候语，连续两次读不到就判死重启。
        try:
            import socket as _sk
            so = _sk.create_connection(("127.0.0.1", int(rfb)), timeout=1.5)
            so.settimeout(1.5); d = so.recv(12); so.close()
            return d.startswith(b"RFB")
        except Exception:
            return False
    while os.path.exists(CF):
        if not vnc or vnc.poll() is not None:
            av = ["x11vnc", "-display", ":0", "-rfbport", rfb, "-listen", "127.0.0.1", "-noipv6", "-rfbauth", CPW, "-forever", "-shared", "-repeat",
                  "-noxrecord", "-nosel", "-nobell", "-nolookup", "-wait", wt, "-defer", df, "-cursor", "most", "-speeds", "lan"]
            if sc: av += ["-scale", sc]
            vnc = sp(av, CL); L(CSL, "start x11vnc pid=%d wait=%s defer=%s scale=%s" % (vnc.pid, wt, df, sc or "1")); time.sleep(2); bad = 0
        if not wb or wb.poll() is not None:
            wb = sp(["websockify", "--web", "/usr/share/novnc", "127.0.0.1:" + web, "127.0.0.1:" + rfb], CL); L(CSL, "start websockify pid=%d" % wb.pid); time.sleep(1)
        tick += 1
        if tick % 5 == 0 and vnc and vnc.poll() is None:
            if vnc_probe(): bad = 0
            else:
                bad += 1; L(CSL, "x11vnc probe failed(%d) pid=%d" % (bad, vnc.pid))
                if bad >= 2:
                    L(CSL, "x11vnc unresponsive -> restart pid=%d" % vnc.pid)
                    try: vnc.kill()
                    except Exception: pass
                    try: vnc.wait(3)
                    except Exception: pass
                    vnc = None; bad = 0; tick = 0
        try:
            if os.path.getsize(CL) > 8 * 1024 * 1024: open(CL, "w").close()
        except OSError: pass
        time.sleep(2)
    for p in (vnc, wb):
        if p and p.poll() is None:
            try: os.kill(p.pid, signal.SIGTERM)
            except OSError: pass
    L(CSL, "supervisor exit")

# ---------------- 屏幕提示框 ----------------
def cmd_toast(a):
    import gi
    gi.require_version("Gtk", "3.0")
    from gi.repository import Gtk, GLib
    to = float(a[0]) if a else 12.0
    lines = sys.stdin.buffer.read().decode("utf-8", "replace").splitlines() or [""]
    title, body = lines[0].strip() or "提示", "\n".join(lines[1:]).strip()
    CSS = b"window{background-color:#131a22;}#t{color:#e8f0f8;font-size:30px;font-weight:bold;}#b{color:#cfe0ee;font-size:24px;}"
    win = Gtk.Window(); win.set_decorated(False); win.set_keep_above(True); win.set_position(Gtk.WindowPosition.CENTER_ALWAYS)
    win.set_skip_taskbar_hint(True); win.set_default_size(900, -1)
    box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=18); box.set_border_width(36)
    for txt, nm in ((title, "t"), (body, "b")):
        if not txt: continue
        lab = Gtk.Label(label=txt, name=nm); lab.set_line_wrap(True); lab.set_xalign(0); box.pack_start(lab, False, False, 0)
    prov = Gtk.CssProvider(); prov.load_from_data(CSS); win.add(box)
    win.get_style_context().add_provider(prov, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)
    win.show_all(); win.present(); GLib.timeout_add(int(to * 1000), Gtk.main_quit); Gtk.main()

# ---------------- 屏幕旋转 + 触摸矩阵 ----------------
def cmd_orient(a):
    rot = (a[0] if a else "") or rd("/etc/thyme-orient") or "normal"
    if rot not in ("normal", "left", "right", "inverted"): print("用法: thyme-orient normal|left|right|inverted"); return 1
    rc, out = R("xrandr --output DSI-1 --rotate %s 2>&1" % rot, 15)
    if rc: print("旋转失败：%s" % out.strip()); return 1
    M = {"normal": "1 0 0 0 1 0 0 0 1", "left": "0 -1 1 1 0 0 0 0 1", "right": "0 1 0 -1 0 1 0 0 1", "inverted": "-1 0 1 0 -1 1 0 0 1"}[rot]
    for ln in R("xinput list --short", 5)[1].splitlines():
        if "fts" in ln.lower() and "pointer" in ln.lower():
            m = re.search(r"id=(\d+)", ln)
            if m and R("xinput set-prop %s 'Coordinate Transformation Matrix' %s" % (m.group(1), M), 5)[0] == 0: print("touch id=%s matrix=%s" % (m.group(1), M))
    wr("/etc/thyme-orient", rot + "\n")
    print("屏幕方向：正常竖屏" if rot == "normal" else "屏幕方向：%s" % rot)

# ---------------- 字号 / 密度档位 ----------------
SCALES = {"0": (12, 13, 15, 30, 84), "1": (15, 16, 18, 36, 98), "2": (18, 19, 22, 42, 112), "3": (22, 24, 26, 48, 108)}
def cmd_scale(a):
    lv = (a[0] if a else "") or rd("/etc/thyme-scale") or "1"
    if lv not in SCALES: print("用法: thyme-scale 0|1|2|3"); return 1
    FS, TF, BF, KF, PH = SCALES[lv]
    wr("/etc/thyme-scale", lv + "\n"); wr("/etc/thyme-kbd-font", "%d\n" % KF); wr("/etc/thyme-term-font", "DejaVu Sans Mono %d\n" % FS)
    os.makedirs("/root/.config/gtk-3.0", exist_ok=True)
    wr("/root/.config/gtk-3.0/settings.ini", "[Settings]\ngtk-font-name = DejaVu Sans %d\ngtk-icon-theme-name = Adwaita\ngtk-theme-name = Adwaita\n"
       "gtk-application-prefer-dark-theme = true\ngtk-cursor-theme-size = 36\n" % FS)
    if shutil.which("xfconf-query"):
        for c, p, v in (("xsettings", "/Gtk/FontName", "DejaVu Sans %d" % FS), ("xsettings", "/Gtk/MonospaceFontName", "DejaVu Sans Mono %d" % FS),
                        ("xsettings", "/Gtk/TitlebarFontName", "DejaVu Sans Bold %d" % TF), ("xfwm4", "/general/title_font", "DejaVu Sans Bold %d" % TF),
                        ("xfce4-panel", "/panels/panel-1/size", str(PH))):
            R('xfconf-query -c %s -p %s -s "%s"' % (c, p, v), 5)
        for ck in ("/plugins/plugin-17", "/plugins/plugin-2"):
            R('xfconf-query -c xfce4-panel -p %s/digital-time-font -s "DejaVu Sans Bold %d"' % (ck, BF), 5)
            R('xfconf-query -c xfce4-panel -p %s/digital-date-font -s "DejaVu Sans %d"' % (ck, TF), 5)
    if cp("onboard"): cmd_kbd(["toggle"]); time.sleep(1); cmd_kbd(["toggle"])
    print("字号档位 %s：GTK %dpt / 面板高 %dpx / 键盘 %dpx" % (lv, FS, PH, KF))

# ---------------- 屏幕键盘（Onboard Phone 布局） ----------------
KBS = "/run/thyme-kbd.state"; KBW = "/run/thyme-kbd-watch.pid"; KBL = "/tmp/thyme-kbd.log"
KBSKIP = ("xvkbd", "onboard", "xfce4-panel", "xfwm4", "xfdesktop")
KBG = re.compile(r"(\d+)x(\d+)([+-]-?\d+)([+-]-?\d+)\s+([+-]-?\d+)([+-]-?\d+)\s*$")
def kbh(): return int(os.environ.get("THYME_KBD_HEIGHT") or "430")
def kb_ss():
    m = re.search(r"current (\d+) x (\d+)", R("xrandr --current", 4)[1])
    if m: return int(m.group(1)), int(m.group(2))
    m = re.search(r"dimensions:\s*(\d+)x(\d+)", R("xdpyinfo", 4)[1])
    return (int(m.group(1)), int(m.group(2))) if m else (1080, 2340)
def kb_wa():
    m = re.search(r"=\s*(.+)", R("xprop -root _NET_WORKAREA", 4)[1])
    if m:
        n = [int(x) for x in re.findall(r"-?\d+", m.group(1))]
        if len(n) >= 4 and n[2] > 0 and n[3] > 0: return n[0], n[1], n[2], n[3]
    sw, sh = kb_ss(); return 0, 0, sw, sh - 96
def kb_pg(line):
    m = KBG.search(line)
    if not m: return None
    g = [int(x.replace("+-", "-")) for x in m.groups()]; return g[0], g[1], g[4], g[5]
def kb_tree(): return R("xwininfo -root -tree", 5)[1].splitlines()
def kb_frame(win, lines=None):
    lines = lines if lines is not None else kb_tree(); pat = re.compile(r"\s*0x%x\b" % int(win))
    for i, l in enumerate(lines):
        if pat.match(l):
            cg = kb_pg(l)
            if not cg: return None
            cw, ch, cx, cy = cg
            for j in range(i - 1, max(-1, i - 8), -1):
                fg = kb_pg(lines[j])
                if fg:
                    fw, fh, fx, fy = fg
                    if fw >= cw and fh >= ch and fx <= cx and fy <= cy: return (fx, fy, fw, fh), (cx, cy, cw, ch)
            return None
def kb_borders(win):
    fr = kb_frame(win)
    if not fr: return None
    (fx, fy, fw, fh), (cx, cy, cw, ch) = fr
    return (cx - fx, cy - fy, fw - (cx - fx) - cw, fh - (cy - fy) - ch)
def kb_find():
    for i in [int(x) for x in R("xdotool search --onlyvisible --class onboard", 4)[1].split() if x.isdigit()]:
        fr = kb_frame(i)
        if fr and fr[0][2] > 400 and fr[0][3] > 150: return i
    return 0
def kb_act():
    try: return int(R("xdotool getactivewindow", 4)[1].splitlines()[0])
    except Exception: return 0
def kb_app(win):
    if not win or win <= 1: return 0
    cls = R("xprop -id %d WM_CLASS" % win, 4)[1].lower()
    if not cls or "not found" in cls or any(s in cls for s in KBSKIP): return 0
    fr = kb_frame(win)
    return bool(fr and fr[1][2] >= 200 and fr[1][3] >= 120)
def kb_load():
    try: return json.load(open(KBS))
    except Exception: return {}
def kb_save(st):
    try: open(KBS + ".tmp", "w").write(json.dumps(st)); os.replace(KBS + ".tmp", KBS)
    except Exception as e: L(KBL, "save_state failed %s" % e)
def kb_clear():
    try: os.unlink(KBS)
    except OSError: pass
def kb_apply(win, fx, fy, fw, fh):
    b = kb_borders(win)
    if b is None: return 0
    l, t, r, bt = b; cw, ch = fw - l - r, fh - t - bt
    if cw < 100 or ch < 80: return 0
    R("xdotool windowsize %d %d %d" % (win, cw, ch), 4); R("xdotool windowmove %d %d %d" % (win, fx, fy), 4); return 1
def kb_ismax(win): return "_NET_WM_STATE_MAXIMIZED" in R("xprop -id %d _NET_WM_STATE" % win, 4)[1]
def kb_max(win, on):
    if not shutil.which("wmctrl"): return 0
    R("wmctrl -ir %d -b %s,maximized_vert,maximized_horz" % (win, "add" if on else "remove"), 4); time.sleep(0.15); return 1
def kb_fit(win, top):
    was = kb_ismax(win)
    if was: kb_max(win, 0)
    fr = kb_frame(win); b = kb_borders(win)
    if not fr or b is None: return None
    fx, fy, fw, fh = fr[0]; sw, sh = kb_ss(); ny = fy if 0 <= fy <= top - 160 else 0
    if not kb_apply(win, 0, ny, sw, top - ny): return None
    return {"frame": [fx, fy, fw, fh], "borders": list(b), "maximized": was}
def kb_restore(st):
    win, orig = st.get("target"), st.get("orig")
    if not win or not orig: return
    if isinstance(orig, list): fx, fy, fw, fh, l, t, r, b = orig; was = 0
    else: fx, fy, fw, fh = orig["frame"]; l, t, r, b = orig["borders"]; was = orig.get("maximized", 0)
    R("xdotool windowsize %d %d %d" % (win, max(100, fw - l - r), max(80, fh - t - b)), 4); R("xdotool windowmove %d %d %d" % (win, fx, fy), 4)
    if was: kb_max(win, 1)
def kb_hint():
    if R("xfconf-query -c xfwm4 -p /general/focus_hint", 3)[1].strip() == "true": return
    R("xfconf-query -c xfwm4 -p /general/focus_hint -s true", 3); sp(["xfwm4", "--replace"]); time.sleep(1.5); L(KBL, "focus_hint set true; xfwm4 replaced")
def kb_stopw():
    try: os.kill(int(rd(KBW)), 15)
    except Exception: pass
    try: os.unlink(KBW)
    except OSError: pass
def kb_show():
    if kb_find(): return 0
    kb_hint(); senv()
    for k, v in (("org.onboard.keyboard touch-input", "none"), ("org.onboard.keyboard input-event-source", "GTK"), ("org.onboard.keyboard key-synth", "XTest")):
        R("gsettings set %s %s" % (k, v), 5)
    sw, sh = kb_ss(); wx, wy, ww, wh = kb_wa(); tgt = kb_act(); fh = kbh(); fy = wy + wh - fh
    with open("/tmp/onboard-kbd.log", "a") as lf:
        S.Popen(["onboard", "-l", "Phone", "-s", "%dx%d" % (sw, fh), "-x", str(wx), "-y", str(fy)], stdin=S.DEVNULL, stdout=lf, stderr=lf, start_new_session=True)
    kbd = 0
    for _ in range(80):
        time.sleep(0.1); kbd = kb_find()
        if kbd: break
    if not kbd: L(KBL, "show: onboard 未出现"); return 1
    time.sleep(0.3); L(KBL, "show kbd=%s frame=%s target=%s" % (kbd, kb_frame(kbd), tgt))
    st = {"kbd": kbd, "target": None, "orig": None}
    if kb_app(tgt):
        o = kb_fit(tgt, fy)
        if o: st["target"], st["orig"] = tgt, o
    kb_save(st); R("xdotool windowraise %d" % kbd, 4); kb_stopw(); sp([sys.executable, os.path.realpath(__file__), "kbd-watch"]); return 0
def kb_hide():
    kb_stopw(); st = kb_load()
    if st: kb_restore(st)
    kb_clear(); R("pkill -x onboard", 4); L(KBL, "hide restored=%s" % (st.get("target") if st else None)); return 0
def kb_watch():
    wr(KBW, str(os.getpid())); L(KBL, "watch start pid=%d" % os.getpid())
    while 1:
        kbd = kb_find(); st = kb_load()
        if not kbd:
            if st: kb_restore(st); kb_clear()
            break
        R("xdotool windowraise %d" % kbd, 4); aw = kb_act()
        if aw and aw not in (st.get("kbd"), st.get("target")) and kb_app(aw):
            if st: kb_restore(st)
            fr = kb_frame(kbd); wx, wy, ww, wh = kb_wa()
            top = fr[0][1] if fr else wy + wh - kbh()
            o = kb_fit(aw, top); kb_save({"kbd": kbd, "target": aw if o else None, "orig": o}); L(KBL, "watch fit %s kb_top=%s" % (aw, top))
        time.sleep(0.35)
    L(KBL, "watch exit")
def cmd_kbd(a):
    cmd = a[0] if a else "status"
    if cmd == "show": return kb_show()
    if cmd == "hide": return kb_hide()
    if cmd == "toggle": return kb_hide() if kb_find() else kb_show()
    if cmd == "watch": return kb_watch()
    if cmd == "status":
        kbd = kb_find()
        print("onboard: %s" % (kbd or "未运行"))
        if kbd: print("kbd frame: %s" % (kb_frame(kbd),))
        print("workarea: %s screen=%sx%s" % ((kb_wa(),) + kb_ss())); print("state: %s" % json.dumps(kb_load(), ensure_ascii=False))
        try: os.kill(int(rd(KBW)), 0); print("watcher: running")
        except Exception: print("watcher: not running")
        return 0
    print("用法: thyme-kbd show|hide|toggle|watch|status"); return 1