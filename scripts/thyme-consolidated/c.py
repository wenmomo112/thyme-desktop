# ---------------- 设置中心（GTK3 触摸版） ----------------
def cmd_settings(a=None):
    import gi
    gi.require_version("Gtk", "3.0"); gi.require_version("Gdk", "3.0")
    from gi.repository import Gtk as G, Gdk, GLib
    senv()
    CSS = b"""
* { font-family: "DejaVu Sans"; font-size: 30px; }
window, notebook, scrolledwindow, viewport, .page, box { background-color: #0f141b; }
notebook { border-width: 0; }
notebook tab { background-color: #151d27; color: #9fb3c6; border-radius: 16px; margin: 6px 4px; padding: 16px 20px; border: 1px solid #212d3b; min-height: 72px; }
notebook tab:checked { background-color: #2f7fd0; color: #ffffff; border-color: #4f9de8; }
.header { background-color: #141b24; padding: 16px 20px; }
.title { font-size: 48px; font-weight: bold; color: #e8f1fa; }
button { min-height: 128px; border-radius: 18px; background-image: none; background-color: #1b2531; color: #e6eef7; border: 1px solid #2b3849; padding: 16px 20px; }
button:hover { background-color: #24313f; }
button.sel { background-color: #2f7fd0; border-color: #4f9de8; color: #ffffff; }
button.warn { background-color: #3a2028; border-color: #5a2a33; color: #ffd6de; }
button.go { background-color: #1f5c3a; border-color: #2c7a4e; color: #d6ffe6; }
card { background-color: #151d27; border-radius: 20px; padding: 18px; }
label.dim { color: #8fa2b3; font-size: 24px; }
label.big { font-size: 40px; color: #ffffff; }
label.val { color: #7fd1ff; font-size: 30px; }
label.tab { font-size: 34px; padding: 4px 2px; }
entry { min-height: 104px; font-size: 30px; background-color: #1b2531; color: #ffffff; border-radius: 16px; border: 1px solid #2b3849; }
list { background-color: transparent; }
"""
    wc = {"t": 0.0, "v": ("未连接", "点击「扫描」选择网络")}
    sc_ = {"t": 0.0, "rows": None}

    def wifi_summary(force=0):
        if not force and time.time() - wc["t"] < 25: return wc["v"]
        o = R("wifi status", 1.5)[1]
        ss = re.search(r"^ssid=(.*)$", o, re.M); ip = re.search(r"^ip_address=(\S+)", o, re.M); fq = re.search(r"^freq=(\d+)", o, re.M)
        if not ss: res = ("未连接", "点击「扫描」选择网络")
        else:
            p = ([ip.group(1)] if ip else [])
            if fq:
                m = int(fq.group(1)); p.append("%d MHz%s" % (m, " / 5G" if m > 3000 else " / 2.4G"))
            res = (ss.group(1) or "(隐藏网络)", " · ".join(p) or "已连接")
        wc["t"] = time.time(); wc["v"] = res; return res

    def ime_state():
        v = R("fcitx5-remote", 6)[1].strip().splitlines(); v = v[-1].strip() if v else ""
        if v == "0": return "输入法已关闭", "所有按键直接输入英文"
        if v == "1": return "英文（键盘布局）", "拼音未激活，点「中 / 英」可切换"
        nm = R("fcitx5-remote -n", 6)[1].strip()
        return "中文输入法", ("当前引擎：" + nm if nm else "点「中 / 英」可切回英文")

    def uptime_text():
        try: s = int(float(open("/proc/uptime").read().split()[0])); return "%d 小时 %d 分" % (s // 3600, s % 3600 // 60)
        except Exception: return "?"
    def ip_text():
        m = re.search(r"inet (\S+)", R("ip -4 -br addr show wlan0", 6)[1]); return m.group(1) if m else "无 IPv4"
    def disk_text():
        p = R("df -h /|tail -1", 6)[1].split()
        return "已用 %s / 共 %s（剩余 %s）" % (p[2], p[1], p[3]) if len(p) >= 4 else "?"
    def containers_text():
        ls = [l for l in R("docker ps --format '{{.Names}} {{.Status}}' 2>/dev/null", 12)[1].splitlines() if l.strip()]
        return "、".join(l.split()[0] for l in ls) if ls else "无运行中的容器"

    def BOX(v=1, sp=10): return G.Box(orientation=G.Orientation.VERTICAL if v else G.Orientation.HORIZONTAL, spacing=sp)
    def B(t, cb, cls=None, w=None):
        b = G.Button(label=t)
        if cls: b.get_style_context().add_class(cls)
        if w: b.set_size_request(w, -1)
        b.connect("clicked", cb); return b
    def CARD(*ch):
        b = BOX(); b.get_style_context().add_class("card")
        for c in ch: b.pack_start(c, False, False, 0)
        return b
    def VAL():
        v = G.Label(label="", xalign=0); v.get_style_context().add_class("val"); return v
    def ROW(title, val=None, sub=None):
        b = BOX(0, 12); l = BOX(1, 2)
        t = G.Label(label=title, xalign=0); t.get_style_context().add_class("big"); l.pack_start(t, False, False, 0)
        if sub:
            s = G.Label(label=sub, xalign=0); s.get_style_context().add_class("dim"); l.pack_start(s, False, False, 0)
        b.pack_start(l, True, True, 0)
        if val is not None: b.pack_start(val, False, False, 0)
        return b
    def PAGE():
        sc = G.ScrolledWindow(); sc.set_policy(G.PolicyType.NEVER, G.PolicyType.AUTOMATIC)
        b = BOX(1, 14); b.get_style_context().add_class("page"); sc.add(b); return sc, b
    def GRID(btns, cols=2):
        g = G.Grid(row_spacing=10, column_spacing=10)
        for i, b in enumerate(btns): g.attach(b, i % cols, i // cols, 1, 1)
        return g
    def HSC(lo, hi, step, val):
        s = G.Scale.new_with_range(G.Orientation.HORIZONTAL, lo, hi, step); s.set_value(val); s.set_draw_value(False); s.set_size_request(-1, 120); return s

    class S(G.Window):
        def __init__(self):
            super().__init__(); self._ld = 0
            self.set_decorated(False); wx, wy, ww, wh = kb_wa(); self.set_default_size(min(1052, ww - 8), min(2060, wh - 8)); self.move(wx + 4, wy + 4); self.set_title("设置"); self.set_keep_above(True)
            pr = G.CssProvider(); pr.load_from_data(CSS)
            G.StyleContext.add_provider_for_screen(Gdk.Screen.get_default(), pr, G.STYLE_PROVIDER_PRIORITY_APPLICATION)
            root = BOX(1, 0); self.add(root)
            hd = BOX(0, 10); hd.get_style_context().add_class("header")
            t = G.Label(label="设置", xalign=0); t.get_style_context().add_class("title"); hd.pack_start(t, True, True, 0)
            hd.pack_start(B("✕", lambda *_: self.close(), "warn", 140), False, False, 0); root.pack_start(hd, False, False, 0)
            nb = G.Notebook(); self.nb = nb; self.pages = []
            for nm, fn in (("显示", self.pg_display), ("网络", self.pg_network), ("输入法", self.pg_ime), ("系统", self.pg_system), ("蓝牙", self.pg_bt)):
                pg = fn(); lab = G.Label(label=nm); lab.get_style_context().add_class("tab"); nb.append_page(pg, lab); self.pages.append(pg)
            root.pack_start(nb, True, True, 0)
            self.load_state(); GLib.timeout_add_seconds(4, self.tick); self.connect("destroy", G.main_quit)

        # ---------- 显示 ----------
        def pg_display(self):
            wrap, box = PAGE(); self.bl_max = blmax()
            self.bl_val = VAL(); self.sc_bl = HSC(0, self.bl_max, 1, blcur()); self.sc_bl.connect("value-changed", self.on_bl); self.bl_at = 0
            q = BOX(0, 10)
            for pc in (30, 60, 100): q.pack_start(B("%d%%" % pc, lambda b, p=pc: self.sc_bl.set_value(self.bl_max * p // 100)), True, True, 0)
            box.pack_start(CARD(ROW("屏幕亮度", self.bl_val), self.sc_bl, q), False, False, 0)
            self.rr_val = VAL(); self.b90 = B("90 Hz", lambda *_: self.set_mode(90)); self.b60 = B("60 Hz", lambda *_: self.set_mode(60))
            h = BOX(0, 10); h.pack_start(self.b90, True, True, 0); h.pack_start(self.b60, True, True, 0)
            box.pack_start(CARD(ROW("刷新率", self.rr_val, "90Hz 更顺滑，60Hz 更省电"), h), False, False, 0)
            self.ori_val = VAL()
            ob = [B(t, lambda _b, k=k: self.set_orient(k)) for t, k in (("正常", "normal"), ("左转 90°", "left"), ("右转 90°", "right"), ("倒置 180°", "inverted"))]
            box.pack_start(CARD(ROW("屏幕方向", self.ori_val, "旋转会同时校正触摸坐标"), GRID(ob)), False, False, 0)
            self.scale_val = VAL()
            sb = [B(t, lambda _b, l=l: self.set_scale(l)) for l, t in (("0", "小"), ("1", "标准"), ("2", "大"), ("3", "超大"))]
            h = BOX(0, 10)
            for b in sb: h.pack_start(b, True, True, 0)
            box.pack_start(CARD(ROW("界面字号 / 密度", self.scale_val, "改完需要重启桌面会话"), h), False, False, 0)
            box.pack_start(B("应用并重启桌面会话", lambda *_: self.restart_desktop(), "go"), False, False, 0)
            return wrap

        def on_bl(self, s):
            if self._ld: return
            v = int(s.get_value()); self.bl_val.set_text("%d / %d" % (v, self.bl_max))
            if time.time() - self.bl_at < 0.15: return
            self.bl_at = time.time(); blw(v); wr("/run/thyme-brightness", str(v))
        def set_mode(self, hz):
            rot = rd("/etc/thyme-orient") or "normal"
            R("xrandr --output DSI-1 --mode 1080x2340 --rate %d --rotate %s" % (hz, rot)); self.load_state()
        def set_orient(self, k):
            c, o = R("/usr/local/bin/thyme-orient %s" % k, 15)
            if c: self.toast("旋转失败：%s" % o.strip())
            self.load_state()
        def set_scale(self, l):
            R("/usr/local/bin/thyme-scale %s" % l); self.toast("字号已设为 %s，重启桌面后全部生效" % {"0": "小", "1": "标准", "2": "大", "3": "超大"}[l]); self.load_state()

        # ---------- 网络 ----------
        def pg_network(self):
            wrap, box = PAGE(); self.wifi_ssid = G.Label(label="", xalign=0); self.wifi_ssid.get_style_context().add_class("big")
            self.wifi_sub = G.Label(label="", xalign=0); self.wifi_sub.get_style_context().add_class("dim")
            bs = BOX(0, 10); bs.pack_start(B("扫描周边网络", lambda *_: self.scan_wifi(), "go"), True, True, 0)
            bs.pack_start(B("断开", lambda *_: self.wifi_action("disconnect")), True, True, 0); bs.pack_start(B("套用静态 IP", lambda *_: self.wifi_action("ip")), True, True, 0)
            box.pack_start(CARD(self.wifi_ssid, self.wifi_sub, bs), False, False, 0)
            self.net_hint = G.Label(label="点网络名即可连接；需要密码时会自动弹出键盘", xalign=0); self.net_hint.get_style_context().add_class("dim")
            box.pack_start(self.net_hint, False, False, 0)
            self.net_list = G.ListBox(); self.net_list.set_selection_mode(G.SelectionMode.NONE); self.net_list.connect("row-activated", self.on_net_row)
            box.pack_start(self.net_list, False, False, 0)
            st = G.Label(label="已保存网络", xalign=0); st.get_style_context().add_class("big"); self.saved_box = BOX(1, 8)
            box.pack_start(CARD(st, self.saved_box), False, False, 0)
            return wrap

        def scan_wifi(self):
            self.net_hint.set_text("扫描中…（约 6 秒）")
            for c in self.net_list.get_children(): self.net_list.remove(c)
            T.Thread(target=lambda: GLib.idle_add(self.fill_nets, R("wifi list", 25)[1]), daemon=True).start()

        def fill_nets(self, out):
            n = 0
            for ln in out.splitlines():
                m = re.match(r"^(.*?)\s+(-?\d+)\s+dBm\s+sig=(\S*)\s+(\S+)", ln)
                if not m or not m.group(1).strip(): continue
                ssid, dbm, fl = m.group(1).strip(), int(m.group(2)), m.group(3)
                r = G.ListBoxRow(); hb = BOX(0, 12); hb.set_border_width(12)
                lb = G.Label(label="%s\n%s" % (ssid, "加密" if "[WPA" in fl else "开放"), xalign=0); lb.get_style_context().add_class("big")
                sg = G.Label(label="%s %d dBm" % ("▮" * max(1, min(4, (dbm + 100) // 12)), dbm), xalign=1); sg.get_style_context().add_class("val")
                hb.pack_start(lb, True, True, 0); hb.pack_start(sg, False, False, 0); r.add(hb); r.ssid = ssid; r.flags = fl
                self.net_list.add(r); n += 1
            self.net_list.show_all(); self.net_hint.set_text("找到 %d 个网络" % n if n else "没扫到网络，确认 wlan0 已启用后重试")

        def on_net_row(self, _lb, row):
            s = getattr(row, "ssid", None)
            if s: self.ask_password(s) if "[WPA" in getattr(row, "flags", "") else self.connect_wifi(s, "--open")

        def ask_password(self, ssid):
            d = G.Dialog(title="连接 %s" % ssid, transient_for=self, flags=0); d.set_decorated(True); d.set_default_size(1000, 420)
            d.add_button("取消", G.ResponseType.CANCEL); d.add_button("连接", G.ResponseType.OK).get_style_context().add_class("go")
            bx = d.get_content_area(); bx.set_spacing(14); bx.set_border_width(20)
            lb = G.Label(label="输入 Wi-Fi 密码", xalign=0); lb.get_style_context().add_class("big"); bx.pack_start(lb, False, False, 0)
            e = G.Entry(); e.set_visibility(False); e.set_input_purpose(G.InputPurpose.PASSWORD); e.set_placeholder_text("密码")
            e.connect("focus-in-event", lambda *_: self.kbd(1)); bx.pack_start(e, False, False, 0)
            h = G.Label(label="点输入框会弹出屏幕键盘", xalign=0); h.get_style_context().add_class("dim"); bx.pack_start(h, False, False, 0)
            d.show_all(); r = d.run(); pw = e.get_text(); d.destroy(); self.kbd(0)
            if r == G.ResponseType.OK: self.connect_wifi(ssid, pw) if pw else self.toast("密码为空，已取消")

        def connect_wifi(self, ssid, pw):
            self.net_hint.set_text("正在连接 %s…" % ssid)
            def w():
                c, o = R("wifi connect %s %s" % (shlex.quote(ssid), shlex.quote(pw)), 45); GLib.idle_add(self.after_conn, ssid, c, o)
            T.Thread(target=w, daemon=True).start()
        def after_conn(self, ssid, c, o):
            self.net_hint.set_text(("已连接 " + ssid) if "已连接" in o else ("连接失败：%s" % (o.strip().splitlines()[-1][:80] if o.strip() else ""))); self.load_state()
        def wifi_action(self, w):
            o = R("wifi " + w, 20)[1]; self.net_hint.set_text(o.strip().splitlines()[0] if o.strip() else w); self.load_state()
        def fill_saved(self):
            if time.time() - sc_["t"] < 12 and sc_["rows"] is not None: return
            for c in self.saved_box.get_children(): self.saved_box.remove(c)
            rows = [l for l in R("wifi saved", 2)[1].splitlines() if re.match(r"^\d+\t", l)]; sc_["t"] = time.time(); sc_["rows"] = rows
            if not rows:
                l = G.Label(label="还没有保存的网络", xalign=0); l.get_style_context().add_class("dim"); self.saved_box.pack_start(l, False, False, 0)
            for l in rows:
                f = l.split("\t"); f = f + ["?"] * (3 - len(f)); hb = BOX(0, 10)
                hb.pack_start(G.Label(label=f[1], xalign=0), True, True, 0)
                b = B("忘记", lambda _b, n=f[0]: (R("wifi forget %s" % n), self.fill_saved()), "warn", 120); hb.pack_start(b, False, False, 0)
                self.saved_box.pack_start(hb, False, False, 0)
            self.saved_box.show_all()

        # ---------- 蓝牙 ----------
        def pg_bt(self):
            wrap, box = PAGE(); self.bt_big = G.Label(label="…", xalign=0); self.bt_big.get_style_context().add_class("big")
            self.bt_sub = G.Label(label="", xalign=0); self.bt_sub.get_style_context().add_class("dim"); self.bt_sub.set_line_wrap(True)
            bs = BOX(0, 10); self.bt_pb = B("开启蓝牙", lambda *_: self.bt_toggle(), "go"); bs.pack_start(self.bt_pb, True, True, 0)
            bs.pack_start(B("扫描周边设备", lambda *_: self.bt_scan()), True, True, 0)
            box.pack_start(CARD(self.bt_big, self.bt_sub, bs), False, False, 0)
            self.bt_hint = G.Label(label="点设备名即可配对/连接；已配对设备在下面", xalign=0); self.bt_hint.get_style_context().add_class("dim")
            box.pack_start(self.bt_hint, False, False, 0)
            self.bt_list = G.ListBox(); self.bt_list.set_selection_mode(G.SelectionMode.NONE); self.bt_list.connect("row-activated", self.on_bt_row)
            box.pack_start(self.bt_list, False, False, 0)
            st = G.Label(label="已配对设备", xalign=0); st.get_style_context().add_class("big"); self.bt_pbox = BOX(1, 8)
            box.pack_start(CARD(st, self.bt_pbox), False, False, 0)
            self.bt_on = 0; self._bt_t = 0
            return wrap

        def bt_status(self):
            o = R("thyme-bt status", 10)[1]
            if "已开启" in o: self.bt_big.set_text("蓝牙已开启"); self.bt_on = 1
            elif "已关闭" in o: self.bt_big.set_text("蓝牙已关闭"); self.bt_on = 0
            else: self.bt_big.set_text("蓝牙不可用"); self.bt_on = 0
            ls = o.strip().splitlines(); self.bt_sub.set_text("  ".join(ls[:2]) if ls else "")
            self.bt_pb.set_label("关闭蓝牙" if self.bt_on else "开启蓝牙")

        def bt_toggle(self):
            self.bt_hint.set_text("处理中…")
            act = "off" if self.bt_on else "on"
            def w():
                R("thyme-bt " + act, 30); GLib.idle_add(self.bt_after, None)
            T.Thread(target=w, daemon=True).start()

        def bt_after(self, _x):
            self.bt_status(); self._bt_t = time.time(); self.fill_bpaired(); return False

        def bt_scan(self):
            if not getattr(self, "bt_on", 0): self.bt_hint.set_text("请先开启蓝牙"); return
            self.bt_hint.set_text("扫描中…（约 8 秒）")
            for c in self.bt_list.get_children(): self.bt_list.remove(c)
            T.Thread(target=lambda: GLib.idle_add(self.fill_bt, R("thyme-bt scan 8", 28)[1]), daemon=True).start()

        def fill_bt(self, out):
            n = 0
            for ln in out.splitlines():
                f = ln.split("\t")
                if len(f) < 2 or not re.fullmatch(r"[0-9A-Fa-f:]{17}", f[0]): continue
                r = G.ListBoxRow(); hb = BOX(0, 12); hb.set_border_width(12)
                lb = G.Label(label="%s\n%s" % (f[1], f[0]), xalign=0); lb.get_style_context().add_class("big")
                hb.pack_start(lb, True, True, 0); r.add(hb); r.mac = f[0]; r.nm = f[1]; self.bt_list.add(r); n += 1
            self.bt_list.show_all(); self.bt_hint.set_text("找到 %d 台设备，点一下配对连接" % n if n else "没扫到设备（确认目标设备已打开蓝牙并可被发现）")
            return False

        def on_bt_row(self, _lb, row):
            mac, nm = getattr(row, "mac", None), getattr(row, "nm", "?")
            if not mac: return
            self.bt_hint.set_text("正在配对连接 %s…（可能需要对方确认）" % nm)
            def w():
                o = R("thyme-bt pair %s" % mac, 70)[1]; GLib.idle_add(self.bt_after, None)
                GLib.idle_add(lambda: (self.bt_hint.set_text(" ".join(o.strip().split())[:90] if o.strip() else ""), False)[1])
            T.Thread(target=w, daemon=True).start()

        def fill_bpaired(self):
            for c in self.bt_pbox.get_children(): self.bt_pbox.remove(c)
            if not getattr(self, "bt_on", 0):
                l = G.Label(label="蓝牙开启后显示已配对设备", xalign=0); l.get_style_context().add_class("dim"); self.bt_pbox.pack_start(l, False, False, 0); self.bt_pbox.show_all(); return
            rows = [l for l in R("bluetoothctl devices Paired", 6)[1].splitlines() if l.startswith("Device ")]
            if not rows:
                l = G.Label(label="还没有配对过设备", xalign=0); l.get_style_context().add_class("dim"); self.bt_pbox.pack_start(l, False, False, 0)
            for l in rows:
                m = re.match(r"Device\s+([0-9A-F:]{17})\s*(.*)", l); mac, nm = m.group(1), m.group(2).strip() or m.group(1)
                con = "Connected: yes" in R("bluetoothctl info %s" % mac, 6)[1]
                hb = BOX(0, 10); hb.pack_start(G.Label(label="%s%s" % (nm, "（已连接）" if con else ""), xalign=0), True, True, 0)
                hb.pack_start(B("断开" if con else "连接", lambda _b, m=mac, c=con: (R("thyme-bt " + ("disconnect" if c else "connect") + " " + m, 30), self.fill_bpaired()), None if con else "go", 120), False, False, 0)
                hb.pack_start(B("忘记", lambda _b, m=mac: (R("thyme-bt forget " + m), self.fill_bpaired()), "warn", 120), False, False, 0)
                self.bt_pbox.pack_start(hb, False, False, 0)
            self.bt_pbox.show_all()
        # ---------- 输入法 ----------
        def pg_ime(self):
            wrap, box = PAGE()
            self.ime_big = G.Label(label="", xalign=0); self.ime_big.get_style_context().add_class("big")
            self.ime_sub = G.Label(label="", xalign=0); self.ime_sub.get_style_context().add_class("dim")
            tb = B("中 / 英", lambda *_: (R("fcitx5-remote -t"), self.load_state()), "go"); tb.set_size_request(-1, 170)
            g = GRID([B("切到拼音", lambda *_: self.ime_cmd("pinyin")), B("切到英文", lambda *_: self.ime_cmd("english")),
                      B("关闭输入法", lambda *_: self.ime_cmd("off")), B("重载配置", lambda *_: self.ime_cmd("reload"))])
            box.pack_start(CARD(self.ime_big, self.ime_sub, tb, g), False, False, 0)
            tip = G.Label(label="键盘弹出的情况下，面板上的「中/英」图标与这里的按钮效果相同；输入中文时先点「切到拼音」，只想打英文时点「切到英文」或按一下中/英。", xalign=0)
            tip.set_line_wrap(True); tip.get_style_context().add_class("dim"); box.pack_start(CARD(tip), False, False, 0)
            return wrap
        def ime_cmd(self, w):
            c, o = R({"pinyin": "fcitx5-remote -o; fcitx5-remote -s pinyin", "english": "fcitx5-remote -c", "off": "fcitx5-remote -c", "reload": "fcitx5-remote -r"}[w], 10)
            self.load_state()
            if c: self.toast("输入法命令失败：%s" % o.strip()[:80])

        # ---------- 系统 ----------
        def pg_system(self):
            wrap, box = PAGE(); self.sys_lab = {}; rows = []
            for k, t in (("bat", "电量"), ("up", "运行时长"), ("ip", "Wi-Fi 地址"), ("disk", "存储"), ("cpu", "负载 / 容器"), ("ker", "内核")):
                lv = G.Label(label="…", xalign=1); lv.get_style_context().add_class("val"); self.sys_lab[k] = lv; rows.append(ROW(t, lv))
            box.pack_start(CARD(*rows), False, False, 0)
            self.sleep_val = VAL(); self.sc_sleep = HSC(30, 600, 30, 180)
            h = BOX(0, 10); h.pack_start(B("保存并重启守护", lambda *_: self.save_sleep()), True, True, 0); h.pack_start(B("立即息屏测试", lambda *_: self.blank()), True, True, 0)
            box.pack_start(CARD(ROW("息屏超时", self.sleep_val, "只关背光和 DPMS，内存与 CPU 不停"), self.sc_sleep, h), False, False, 0)
            at = G.Label(label="应用", xalign=0); at.get_style_context().add_class("big")
            ag = GRID([B("文件", lambda *_: self.launch("thyme-files")), B("终端", lambda *_: self.launch("xfce4-terminal --disable-server")),
                       B("键盘", lambda *_: self.kbd(2)), B("浏览器", lambda *_: self.launch("netsurf-gtk"))])
            box.pack_start(CARD(at, ag), False, False, 0)
            dt = G.Label(label="桌面会话", xalign=0); dt.get_style_context().add_class("big")
            box.pack_start(CARD(dt, B("重启桌面（保留容器与网络）", lambda *_: self.restart_desktop(), "warn")), False, False, 0)
            return wrap
        def save_sleep(self):
            s = int(self.sc_sleep.get_value()); wr("/etc/thyme-screen.conf", "TIMEOUT=%d\nBLANK_BRIGHTNESS=0\n" % s)
            K(gp("screen-guard")); time.sleep(1); sp(["/usr/local/bin/screen-guard"], "/var/log/thyme-screen.log")
            self.toast("息屏超时设为 %d 秒，守护已重启" % s); self.load_state()
        def blank(self):
            R("xset dpms force off; sleep 3; xset dpms force on"); self.toast("已做一次息屏/唤醒")
        def launch(self, cmd): S.Popen(cmd, shell=True, env=dict(os.environ, DISPLAY=":0"))
        def restart_desktop(self):
            d = G.MessageDialog(transient_for=self, modal=True, text="重启桌面会话？\n容器、SSH、WiFi 不会受影响。", buttons=G.ButtonsType.OK_CANCEL)
            r = d.run(); d.destroy()
            if r == G.ResponseType.OK: R("nohup /usr/local/bin/desktop restart >/tmp/desktop-restart.log 2>&1 &"); GLib.timeout_add_seconds(8, lambda: (self.close(), False)[1])
        def kbd(self, mode):
            on = bool(cp("onboard"))
            if mode == 2 or mode == 1 and not on: R("/usr/local/bin/kbd-toggle")
            elif mode == 0 and on: R("/usr/local/bin/kbd-toggle")
        def toast(self, msg):
            if hasattr(self, "net_hint"): self.net_hint.set_text(msg)
            print(msg)

        # ---------- 状态刷新 ----------
        def load_state(self):
            self._ld = 1; self.sc_bl.set_value(blcur()); self._ld = 0
            self.bl_val.set_text("%d / %d" % (blcur(), self.bl_max))
            o = R("xrandr|grep -A1 'DSI-1 connected'|tail -1", 8)[1]
            cur = "90Hz" if "90.00*" in o else ("60Hz" if "60.00*" in o else "?")
            self.rr_val.set_text(cur)
            for b, hz in ((self.b90, "90"), (self.b60, "60")):
                c = b.get_style_context(); (c.add_class if cur.startswith(hz) else c.remove_class)("sel")
            self.ori_val.set_text({"normal": "正常竖屏", "left": "左转 90°", "right": "右转 90°", "inverted": "倒置 180°"}.get(rd("/etc/thyme-orient") or "normal", rd("/etc/thyme-orient")))
            lv = rd("/etc/thyme-scale") or "1"; self.scale_val.set_text({"0": "小", "1": "标准", "2": "大", "3": "超大"}.get(lv, lv))
            self.wifi_ssid.set_text(wifi_summary()[0]); self.wifi_sub.set_text(wifi_summary()[1])
            a, b = ime_state(); self.ime_big.set_text(a); self.ime_sub.set_text(b)
            cap = batt()[0]; self.sys_lab["bat"].set_text(("%d%%" % cap) if cap is not None else "?"); self.sys_lab["up"].set_text(uptime_text())
            self.sys_lab["ip"].set_text(ip_text()); self.sys_lab["disk"].set_text(disk_text()); self.sys_lab["ker"].set_text(os.uname().release)
            m = re.search(r"TIMEOUT=(\d+)", rd("/etc/thyme-screen.conf")); s = int(m.group(1)) if m else 180
            self.sc_sleep.set_value(s); self.sleep_val.set_text("%d 秒" % s)
            self.bt_status()
        def tick(self):
            idx = self.nb.get_current_page()
            if idx == 1:
                self.fill_saved(); a, b = wifi_summary(); self.wifi_ssid.set_text(a); self.wifi_sub.set_text(b)
            a, b = ime_state(); self.ime_big.set_text(a); self.ime_sub.set_text(b)
            if idx == 3:
                cap = batt()[0]; self.sys_lab["bat"].set_text(("%d%%" % cap) if cap is not None else "?")
                self.sys_lab["disk"].set_text(disk_text()); self.sys_lab["cpu"].set_text(containers_text())
            if idx == 4:
                self.bt_status()
                if time.time() - self._bt_t > 8: self._bt_t = time.time(); self.fill_bpaired()
            return True

    f = open("/run/thyme-settings.lock", "w")
    try: fcntl.flock(f, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:
        R("wmctrl -a 设置 2>/dev/null || xdotool search --class thyme-settings windowactivate 2>/dev/null", 3); print("设置已在运行"); return
    w = S(); w.show_all(); G.main()

# ---------------- 全部设置（XFCE 设置对话框入口） ----------------
ALLSET = [("外观", "主题、图标、字体", "xfce4-appearance-settings"), ("显示", "分辨率、刷新率", "env GDK_DPI_SCALE=0.54 xfce4-display-settings"),
          ("键盘", "快捷键、布局", "xfce4-keyboard-settings"), ("鼠标 / 触摸板", "指针、双击、触控", "xfce4-mouse-settings"),
          ("窗口管理器", "主题、窗口按钮", "env GDK_DPI_SCALE=0.69 xfwm4-settings"), ("窗口管理器微调", "焦点、标题栏、动画", "env GDK_DPI_SCALE=0.61 xfwm4-tweaks-settings"),
          ("电源管理", "屏幕与电源行为", "thyme-powercfg"), ("通知", "通知样式与行为", "env GDK_DPI_SCALE=0.45 xfce4-notifyd-config"),
          ("会话和启动", "自动启动应用", "env GDK_DPI_SCALE=0.72 xfce4-session-settings"), ("辅助功能", "可访问性", "xfce4-accessibility-settings"),
          ("终端", "终端首选项", "env GDK_DPI_SCALE=0.52 xfce4-terminal --preferences")]
def cmd_allsettings(a=None):
    import gi
    gi.require_version("Gtk", "3.0"); gi.require_version("Gdk", "3.0")
    from gi.repository import Gtk as G, Gdk
    CSS = b"""* { font-family: "DejaVu Sans"; font-size: 26px; } label { background-color: transparent; }
window, scrolledwindow, viewport { background-color: #0f141b; } .header { background-color: #141b24; padding: 14px 20px; }
.title { font-size: 46px; font-weight: bold; color: #e8f1fa; }
button { min-height: 150px; border-radius: 18px; background-image: none; background-color: #1b2531; color: #e6eef7; border: 1px solid #2b3849; padding: 14px 18px; margin: 6px; }
button:hover { background-color: #24313f; } button.close { background-color: #3a2028; border-color: #5a2a33; color: #ffd6de; min-height: 110px; }
.name { font-size: 34px; font-weight: bold; color: #ffffff; } .desc { font-size: 22px; color: #8fa2b3; }"""
    def on_item(btn, cmd):
        try: S.Popen(shlex.split(cmd), env=dict(os.environ, DISPLAY=":0", HOME="/root", LANG="zh_CN.UTF-8", LANGUAGE="zh_CN:zh", LC_ALL="zh_CN.UTF-8"), stdin=S.DEVNULL, stdout=S.DEVNULL, stderr=S.DEVNULL, start_new_session=True)
        except Exception as e: print("launch failed %s: %s" % (cmd, e), flush=True)
    w = G.Window(); w.set_decorated(False); wx, wy, ww, wh = kb_wa(); w.set_default_size(min(1052, ww - 8), min(1480, wh - 8)); w.move(wx + 4, wy + 4); w.set_title("全部设置"); w.set_keep_above(True)
    pr = G.CssProvider(); pr.load_from_data(CSS); G.StyleContext.add_provider_for_screen(Gdk.Screen.get_default(), pr, G.STYLE_PROVIDER_PRIORITY_APPLICATION)
    root = G.Box(orientation=G.Orientation.VERTICAL, spacing=0); w.add(root)
    hd = G.Box(orientation=G.Orientation.HORIZONTAL, spacing=10); hd.get_style_context().add_class("header")
    t = G.Label(label="全部设置", xalign=0); t.get_style_context().add_class("title"); hd.pack_start(t, True, True, 0)
    cl = G.Button(label="✕"); cl.get_style_context().add_class("close"); cl.set_size_request(110, 110); cl.connect("clicked", lambda *_: w.close())
    hd.pack_start(cl, False, False, 0); root.pack_start(hd, False, False, 0)
    sc = G.ScrolledWindow(); sc.set_policy(G.PolicyType.NEVER, G.PolicyType.AUTOMATIC)
    g = G.Grid(row_spacing=0, column_spacing=0); g.set_column_homogeneous(True)
    for i, (nm, ds, cmd) in enumerate(ALLSET):
        btn = G.Button(); bx = G.Box(orientation=G.Orientation.VERTICAL, spacing=6); bx.set_halign(G.Align.CENTER); bx.set_valign(G.Align.CENTER)
        n = G.Label(label=nm); n.get_style_context().add_class("name"); d = G.Label(label=ds); d.get_style_context().add_class("desc")
        bx.pack_start(n, False, False, 0); bx.pack_start(d, False, False, 0); btn.add(bx); btn.connect("clicked", lambda _b, c=cmd: on_item(_b, c)); g.attach(btn, i % 2, i // 2, 1, 1)
    sc.add(g); root.pack_start(sc, True, True, 0); w.show_all(); G.main()
# ---------------- 电源管理（中文原生页面） ----------------
def cmd_powercfg(a=None):
    import gi
    gi.require_version("Gtk", "3.0"); gi.require_version("Gdk", "3.0")
    from gi.repository import Gtk as G, Gdk, GLib
    senv()
    CSS = b"""
* { font-family: "DejaVu Sans"; font-size: 30px; }
window, scrolledwindow, viewport, .page, box { background-color: #0f141b; }
.header { background-color: #141b24; padding: 16px 20px; }
.title { font-size: 48px; font-weight: bold; color: #e8f1fa; }
button { min-height: 120px; border-radius: 18px; background-image: none; background-color: #1b2531; color: #e6eef7; border: 1px solid #2b3849; padding: 14px 20px; }
button:hover { background-color: #24313f; }
button.sel { background-color: #2f7fd0; border-color: #4f9de8; color: #ffffff; }
button.warn { background-color: #3a2028; border-color: #5a2a33; color: #ffd6de; }
button.go { background-color: #1f5c3a; border-color: #2c7a4e; color: #d6ffe6; }
card { background-color: #151d27; border-radius: 20px; padding: 18px; }
label.dim { color: #8fa2b3; font-size: 24px; }
label.big { font-size: 40px; color: #ffffff; }
label.val { color: #7fd1ff; font-size: 30px; }
"""
    def BOX(v=1, s=10): return G.Box(orientation=G.Orientation.VERTICAL if v else G.Orientation.HORIZONTAL, spacing=s)
    def CARD(*ch):
        b = BOX(); b.get_style_context().add_class("card")
        for c in ch: b.pack_start(c, False, False, 0)
        return b
    def HSC(lo, hi, step, val):
        s = G.Scale.new_with_range(G.Orientation.HORIZONTAL, lo, hi, step); s.set_value(val); s.set_draw_value(False); s.set_size_request(-1, 110); return s
    def LAB(t="", cls="dim"):
        l = G.Label(label=t, xalign=0); l.get_style_context().add_class(cls); return l
    def BTN(t, cb, cls=None):
        b = G.Button(label=t)
        if cls: b.get_style_context().add_class(cls)
        b.connect("clicked", lambda *_: cb()); return b
    def PAGE():
        sc = G.ScrolledWindow(); sc.set_policy(G.PolicyType.NEVER, G.PolicyType.AUTOMATIC)
        b = BOX(1, 14); b.get_style_context().add_class("page"); sc.add(b); return sc, b

    class PC(G.Window):
        def __init__(self):
            super().__init__(); self._ld = 0; self.set_decorated(False); self.set_title("电源管理")
            wx, wy, ww, wh = kb_wa(); self.set_default_size(min(1052, ww - 8), min(2060, wh - 8)); self.move(wx + 4, wy + 4)
            pr = G.CssProvider(); pr.load_from_data(CSS); G.StyleContext.add_provider_for_screen(Gdk.Screen.get_default(), pr, G.STYLE_PROVIDER_PRIORITY_APPLICATION)
            root = BOX(1, 0); self.add(root)
            hd = BOX(0, 10); hd.get_style_context().add_class("header")
            t = G.Label(label="电源管理", xalign=0); t.get_style_context().add_class("title"); hd.pack_start(t, True, True, 0)
            hd.pack_start(BTN("✕", self.close, "warn"), False, False, 0); root.pack_start(hd, False, False, 0)
            sc, box = PAGE(); root.pack_start(sc, True, True, 0)
            # 屏幕亮度
            self.bl_max = blmax() or 2047
            self.bl_val = LAB("", "val"); self.sc_bl = HSC(0, self.bl_max, 1, blcur()); self.sc_bl.connect("value-changed", self.on_bl)
            q = BOX(0, 10)
            for p in (25, 50, 100): q.pack_start(BTN("%d%%" % p, lambda pp=p: self.sc_bl.set_value(self.bl_max * pp // 100)), True, True, 0)
            box.pack_start(CARD(LAB("屏幕亮度", "big"), self.bl_val, self.sc_bl, q), False, False, 0)
            # 自动息屏
            m = re.search(r"TIMEOUT=(\d+)", rd("/etc/thyme-screen.conf")); s = int(m.group(1)) if m else 180
            self.sc_to = HSC(30, 600, 30, s); self.to_val = LAB("%d 秒" % s, "val"); self.sc_to.connect("value-changed", self.on_to)
            h = BOX(0, 10); h.pack_start(BTN("保存息屏超时", self.save_to, "go"), True, True, 0); h.pack_start(BTN("立即息屏", self.blank), True, True, 0)
            box.pack_start(CARD(LAB("自动息屏", "big"), LAB("无操作超过该时间自动熄灭屏幕；后台任务不受影响"), self.to_val, self.sc_to, h), False, False, 0)
            # 性能与省电
            self.ps_l = LAB("…", "big"); self.ps_s = LAB("", "dim")
            g = BOX(0, 10)
            for t2, act in (("自动", "auto"), ("锁定 1 核", "1"), ("锁定 4 核", "4"), ("锁定 8 核", "8")): g.pack_start(BTN(t2, lambda aa=act: self.ps_set(aa)), True, True, 0)
            box.pack_start(CARD(LAB("性能与省电", "big"), self.ps_l, self.ps_s, g), False, False, 0)
            # 电源操作
            ops = BOX(1, 10)
            r1 = BOX(0, 10); r1.pack_start(BTN("重启桌面", lambda: self.power_op("desktop", "重启桌面会话？\n容器、SSH、WiFi 不受影响。"), "warn"), True, True, 0)
            r1.pack_start(BTN("重启手机", lambda: self.power_op("reboot", "确定重启手机？"), "warn"), True, True, 0)
            r2 = BOX(0, 10); r2.pack_start(BTN("关机", lambda: self.power_op("poweroff", "确定关机？"), "warn"), True, True, 0)
            r2.pack_start(BTN("重启到 Fastboot", lambda: self.power_op("fastboot", "确定重启到 Fastboot？"), "warn"), True, True, 0)
            ops.pack_start(r1, False, False, 0); ops.pack_start(r2, False, False, 0)
            box.pack_start(CARD(LAB("电源操作", "big"), ops), False, False, 0)
            self.load_state(); GLib.timeout_add_seconds(4, self.tick); self.connect("destroy", G.main_quit)

        def load_state(self):
            self._ld = 1; v = blcur(); self.sc_bl.set_value(v); self.bl_val.set_text("%d / %d" % (v, self.bl_max)); self._ld = 0
            self.ps_refresh()

        def on_bl(self, s):
            if self._ld: return
            v = int(s.get_value()); self.bl_val.set_text("%d / %d" % (v, self.bl_max)); blw(v)

        def on_to(self, s):
            if self._ld: return
            self.to_val.set_text("%d 秒" % (max(30, int(s.get_value()) // 30 * 30)))

        def save_to(self):
            v = max(30, int(self.sc_to.get_value()) // 30 * 30); wr("/etc/thyme-screen.conf", "TIMEOUT=%d\nBLANK_BRIGHTNESS=0\n" % v)
            K(gp("screen-guard")); time.sleep(1); sp(["/usr/local/bin/screen-guard"], "/var/log/thyme-screen.log")
            self.to_val.set_text("%d 秒（已保存）" % v)

        def blank(self):
            T.Thread(target=lambda: R("xset dpms force off; sleep 3; xset dpms force on"), daemon=True).start()

        def ps_refresh(self):
            ls = R("thyme-powersave status", 6)[1].strip().splitlines()
            cores = "?"; scr = ""
            for l in ls:
                if "在线核心" in l: cores = l.split(":", 1)[-1].split("（")[0].strip()
                if "屏幕" in l: scr = l.split(":", 1)[-1].strip()
            md = rd("/run/thyme-powersave.mode").strip()
            self.ps_l.set_text("在线核心 %s" % cores)
            self.ps_s.set_text(("手动锁定 %s 核" % md if md.isdigit() else "自动模式：按负载增减核心") + ("  ·  屏幕" + scr if scr else ""))

        def ps_set(self, a):
            R("thyme-powersave " + ("auto" if a == "auto" else ("set " + a)), 10); self.ps_refresh()

        def power_op(self, act, msg):
            d = G.MessageDialog(transient_for=self, modal=True, text=msg, buttons=G.ButtonsType.OK_CANCEL)
            r = d.run(); d.destroy()
            if r != G.ResponseType.OK: return
            if act == "desktop":
                R("nohup /usr/local/bin/desktop restart >/tmp/desktop-restart.log 2>&1 &"); GLib.timeout_add_seconds(8, lambda: (self.close(), False)[1])
            else:
                sp(["/usr/local/bin/thyme-power", act], "/tmp/thyme-power.out")

        def tick(self):
            self.ps_refresh()
            return True

    w = PC(); w.show_all(); G.main()