# ---------------- 文件管理器 ----------------
def cmd_files(a=None):
    pc = "/root/.config/pcmanfm/default/pcmanfm.conf"; lc = "/root/.config/libfm/libfm.conf"
    os.makedirs("/root/.config/pcmanfm/default", exist_ok=True)
    if not os.path.exists(pc):
        wr(pc, "[config]\nsingle_click=1\nbm_open_method=0\n[ui]\nview_mode=icon\nside_pane_mode=hidden;places\nsplitter_pos=260\n"
               "show_hidden=0\npathbar_mode_buttons=0\nshow_statusbar=1\ntoolbar=newtab;navigation;home;\n")
    os.makedirs("/root/.config/libfm", exist_ok=True)
    if os.path.exists(lc):
        for k, v in (("single_click", 1), ("big_icon_size", 96), ("small_icon_size", 64), ("pane_icon_size", 64)):
            R("sed -i -E 's/^%s=.*/%s=%s/' %s" % (k, k, v, lc))
    else:
        wr(lc, "[config]\nsingle_click=1\n[ui]\nbig_icon_size=96\nsmall_icon_size=64\npane_icon_size=64\nthumbnail_size=128\n")
    if not cp("pcmanfm"): sp(["pcmanfm", "--no-desktop", "/root"], "/tmp/pcman.log")
    for _ in range(20):
        time.sleep(0.25)
        o = R("xdotool search --onlyvisible --class Pcmanfm 2>/dev/null", 4)[1].strip()
        if o:
            w = o.splitlines()[-1].strip(); R("wmctrl -ir %s -b add,maximized_vert,maximized_horz" % w); R("xdotool windowactivate %s" % w); break

# ---------------- 图形任务管理器 ----------------
def cmd_taskman(a=None):
    K(gp("xfce4-taskmanager")); time.sleep(1); sp(["xfce4-taskmanager"], "/tmp/taskman.log")
    for _ in range(12):
        time.sleep(0.5)
        o = R("xdotool search --class xfce4-taskmanager 2>/dev/null", 4)[1].strip() or R("xdotool search --name 'Task Manager' 2>/dev/null", 4)[1].strip()
        if o:
            w = o.splitlines()[-1].strip(); R("xdotool windowsize %s 1020 1560" % w); R("xdotool windowmove %s 30 300" % w); R("xdotool windowactivate %s" % w); break

# ---------------- 系统信息 ----------------
def cmd_sysinfo(a=None):
    prev = "/run/thyme-cpu-prev"
    f = [int(x) for x in open("/proc/stat").readline().split()[1:8]]; busy, total = sum(f[:3]), sum(f); p = 0
    try:
        d = dict(x.split("=") for x in rd(prev).split()); db, dt = busy - int(d["PB"]), total - int(d["PT"]); p = db * 100 // dt if dt > 0 else 0
    except Exception: pass
    wr(prev, "PB=%d\nPT=%d\n" % (busy, total))
    m = open("/proc/meminfo").read(); mt = int(re.search(r"MemTotal:\s+(\d+)", m).group(1)); ma = int(re.search(r"MemAvailable:\s+(\d+)", m).group(1))
    t = tc(); bat, st = batt(); up = int(float(open("/proc/uptime").read().split()[0]))
    print("内核    %s   架构 %s" % (os.uname().release, R("dpkg --print-architecture")[1]))
    print("运行    %d 天 %d 小时   负载 %s   %d 个进程" % (up // 86400, up % 86400 // 3600, " ".join(open("/proc/loadavg").read().split()[:3]), len([d for d in os.listdir("/proc") if d.isdigit()])))
    print("CPU     %s%%   内存 %d / %d MB (%d%%)" % (p, (mt - ma) // 1024, mt // 1024, (mt - ma) * 100 // mt))
    print("温度    %s C   电池 %s%% %s" % (t if t is not None else 0, "?" if bat is None else bat, st or "未知"))
    print("磁盘    %s\n" % R("df -h /|awk 'NR==2{print $3\" / \"$2\"  (\"$5\")\"}'")[1])
    print("占用最高的进程（按 RSS 排序）：")
    out = R("ps -eo pid,pcpu,rss,comm --sort=-rss 2>/dev/null|head -11")[1].splitlines()
    if out:
        print("%7s %6s %9s  %s" % ("PID", "%CPU", "RSS(KB)", "命令"))
        for l in out[1:]:
            q = l.split()
            if len(q) >= 4: print("%7s %6s %9s  %s" % (q[0], q[1], q[2], q[3]))
    print("\n提示：图形进程管理器 = 面板「进程」按钮（xfce4-taskmanager），可结束进程")

# ---------------- 硬件自检 ----------------
def cmd_hw(a=None):
    def ln(tag, m): print("  [%s] %s" % (tag, m))
    print("========= thyme 硬件支持自检 =========\n内核 %s  设备 thyme / SM8250 (小米 10S)\n" % os.uname().release)
    print("--- 音频 ---")
    try: cards = open("/proc/asound/cards").read()
    except OSError: cards = ""
    if len(re.findall(r"^\s*\d+", cards, re.M)) <= 1 and "loopback" in cards.lower(): ln("不可用", "只有 Loopback 声卡（无可用 codec/machine driver）")
    elif cards.strip(): ln("可用", "声卡：" + " ".join(cards.split()))
    else: ln("不可用", "没有 /proc/asound/cards")
    print("\n--- 振动 ---")
    if os.access("/root/vib", os.X_OK): ln("可用", "用户态工具 /root/vib（AW8697 RTP）")
    elif glob.glob("/sys/class/timed_output/*"): ln("可用", "存在 timed_output 振动器：%s" % " ".join(os.listdir("/sys/class/timed_output")))
    elif glob.glob("/sys/class/input/*/device/ff*"): ln("可用", "输入设备带力反馈(ff)")
    else: ln("不可用", "没有振动器节点，也没有 /root/vib")
    print("\n--- 传感器 ---")
    acc = [rd(d + "/name") for d in glob.glob("/sys/bus/iio/devices/*") if rd(d + "/name") and "adc" not in rd(d + "/name")]
    if acc: ln("可用", "有传感器 IIO 设备：" + " ".join(acc))
    else: ln("不可用", "只有 PMIC 的 ADC（%d 个），没有加速度/光线/磁力计" % len(glob.glob("/sys/bus/iio/devices/*")))
    print("\n--- 摄像头 ---")
    sens = [os.path.basename(os.path.realpath(d)) for d in glob.glob("/sys/bus/i2c/devices/*/driver") if any(k in os.path.basename(os.path.realpath(d)) for k in ("s5khmx", "s5k3t2", "ov13b10"))]
    cams = [rd(v + "/name") for v in glob.glob("/sys/class/video4linux/*") if rd(v + "/name") and not rd(v + "/name").startswith("qcom-iris-")]
    if sens: ln("部分", "sensor 驱动已绑定: %s；但 camss/VFE 起流失败，当前无拍照能力" % " ".join(sens))
    elif cams: ln("部分", "存在视频设备: %s（非 iris），未验证能否出图" % " ".join(cams))
    else: ln("不可用", "没有摄像头（/dev/video0,1 是 Qualcomm Venus 视频编解码器）\n       替代方案：插 USB 摄像头（UVC 免驱）")
    print("\n--- 移动网络 ---")
    ln("可用" if (glob.glob("/sys/class/wwan/*") or os.path.exists("/dev/wwan0")) else "不可用", "有 WWAN 设备" if (glob.glob("/sys/class/wwan/*") or os.path.exists("/dev/wwan0")) else "无 WWAN 设备（modem 固件卡在 SCM/TZ -22）")
    print("\n--- 其他已有 ---")
    ln("可用", "输入设备：" + (" ".join(x for x in (rd(d + "/device/name") for d in sorted(glob.glob("/sys/class/input/event*"))) if x) or "无"))
    ln("可用", "背光 /sys/class/backlight/%s" % (os.path.basename(bld()) or "?"))
    bat = batt()[0]; t = tc()
    if bat is not None: ln("可用", "电池 %d%%  温度 %sC" % (bat, t if t is not None else "?"))
    else: ln("不可用", "没有可用的电池 power_supply 节点"); ln("可用", "温度 %sC" % (t if t is not None else "?"))
    ln("可用", "WiFi %s" % (R(r"iw dev wlan0 link 2>/dev/null|sed -n 's/\tSSID: //p'|head -1")[1] or "未连接"))
    ln("可用", "视频硬件编解码 qcom-iris（可用于 H.264 硬解播放）")
    print("\n提示：音频/相机/传感器/蜂窝都需要内核设备树与驱动层工作。")

# ---------------- 常驻名单 ----------------
def cmd_resident(a):
    CF = "/etc/thyme-resident.conf"
    def load(): return [l.strip() for l in rd(CF).splitlines() if l.strip() and not l.strip().startswith("#")]
    def kept(b, k): return any(fnmatch.fnmatchcase(b, p) for p in k)
    cmd = a[0] if a else ""
    if cmd == "list":
        k = load(); print("%-7s %-3s %s" % ("PID", "常驻", "进程")); rows = []
        for pid, c in procs():
            if not c: continue
            try:
                if "DISPLAY=:0" not in open("/proc/%d/environ" % pid, "rb").read().decode("utf-8", "ignore").split("\0"): continue
            except OSError: continue
            rows.append((pid, c.split()[0].rsplit("/", 1)[-1], c))
        for pid, b, c in sorted(rows): print("%-7d %-3s %s" % (pid, "*" if kept(b, k) else " ", c))
        print("\n常驻名单（%s）：\n%s\n提示：thyme-resident add 名字 → 熄屏后不被清理" % (CF, "\n".join(k) or "  （空）"))
    elif cmd == "add":
        if len(a) < 2: print("用法: thyme-resident add 名字"); return 1
        k = load()
        for n in a[1:]:
            if not kept(n, k): open(CF, "a").write(n + "\n"); k.append(n)
            print("已加入常驻: %s" % n)
    elif cmd == "del":
        if len(a) < 2: print("用法: thyme-resident del 名字"); return 1
        for n in a[1:]:
            k = [x for x in load() if x != n]; wr(CF, "\n".join(k) + ("\n" if k else "")); print("已移出常驻: %s" % n)
    elif cmd == "clear": wr(CF, ""); print("已清空常驻名单")
    elif cmd == "dry": cmd_prune(["--dry"])
    else: print("用法: thyme-resident list|add 名字|del 名字|clear|dry")

# ---------------- 代理开关 ----------------
def cmd_proxy(a):
    act = a[0] if a else ""; P, SOCKS = "http://192.168.1.4:9999", "socks5h://192.168.1.4:9999"
    PF, APT = "/etc/profile.d/thyme-proxy.sh", "/etc/apt/apt.conf.d/99thyme-proxy"
    if act == "on":
        wr(PF, "# thyme-proxy managed env - egress via PC sing-box node\nexport http_proxy=%s\nexport https_proxy=%s\nexport HTTP_PROXY=%s\nexport HTTPS_PROXY=%s\n"
               "export all_proxy=%s\nexport ALL_PROXY=%s\nexport no_proxy=localhost,127.0.0.1,192.168.1.0/24,::1\nexport NO_PROXY=localhost,127.0.0.1,192.168.1.0/24,::1\n" % (P, P, P, P, SOCKS, SOCKS))
        os.chmod(PF, 0o644); wr(APT, 'Acquire::http::Proxy "%s";\nAcquire::https::Proxy "%s";\n' % (P, P)); os.chmod(APT, 0o644); print("thyme-proxy: ON -> %s" % P)
    elif act == "off":
        for f in (PF, APT):
            try: os.unlink(f)
            except OSError: pass
        print("thyme-proxy: OFF")
    elif act == "status": print(("thyme-proxy: ON (%s)" % P) if os.path.exists(PF) else "thyme-proxy: OFF")
    else: print("usage: thyme-proxy on|off|status"); return 1

# ---------------- WiFi（wpa_cli 封装） ----------------
WIFI_HELP = ("用法: wifi <命令>\n  status|st  当前连接状态\n  list|scan  扫描周边，按信号从强到弱\n  connect <SSID> [密码] [--open]\n  disconnect|down  断开当前连接\n"
             "  saved  已保存网络(number/id)\n  forget <number>  删除已保存网络\n  ip|up  重新执行网络配置（DHCP 优先，失败回退静态）\n"
             "  dhcp  切换为 DHCP 并立即获取租约\n  static  切换为静态兜底地址\n  reload  重启 wpa_supplicant\n  raw <args...>  透传 wpa_cli")
def cmd_wifi(a):
    IF, CLI, CTL = "wlan0", "/usr/sbin/wpa_cli", "/run/wpa_supplicant"
    def cli(*args):
        try:
            q = S.run([CLI, "-i", IF] + list(args), capture_output=True, text=True, timeout=15); return (q.stdout or "") + (q.stderr or "")
        except Exception as e: return str(e)
    def ready(): return wf(lambda: os.path.exists(CTL + "/" + IF), 20, 0.5)
    def wpa_quote(s):
        # wpa_cli 的 SSID/PSK 参数需要外层引号；先转义内部反斜杠和引号。
        return '"' + str(s).replace("\\", "\\\\").replace('"', '\\"') + '"'
    def apply_ip():
        if os.access("/usr/local/bin/thyme-net", os.X_OK):
            R("/usr/local/bin/thyme-net up", 60)
            print(R("/usr/local/bin/thyme-net status", 5)[1])
        else:
            R("ip addr replace 192.168.1.91/24 dev %s 2>/dev/null; ip route replace default via 192.168.1.1 dev %s 2>/dev/null" % (IF, IF))
            wr("/etc/resolv.conf", "nameserver 192.168.1.1\nnameserver 8.8.8.8\n")
            print("IPv4: %s" % R("ip -4 -br addr show %s|awk '{print $3}'" % IF)[1])
    def wait_link():
        for _ in range(30):
            o = R("iw dev %s link" % IF, 4)[1]
            if o.startswith("Connected"): print("已连接: %s" % (re.search(r"SSID: (.*)", o) or [0, ""])[1]); return 1
            time.sleep(1)
        print("连接超时（30s）"); return 0
    cmd = a[0] if a else ""; rest = a[1:]
    if cmd in ("status", "st"):
        if not ready(): print("wpa_supplicant 控制接口未就绪"); return 1
        print(cli("status")); print("--- 链路:\n" + "\n".join(R("iw dev %s link" % IF, 4)[1].splitlines()[:6]))
        if os.access("/usr/local/bin/thyme-net", os.X_OK): print("--- 网络:\n" + R("/usr/local/bin/thyme-net status", 5)[1])
    elif cmd in ("list", "scan"):
        if not ready(): print("控制接口未就绪"); return 1
        cli("scan"); time.sleep(5); rows = []
        for l in cli("scan_results").splitlines()[1:]:
            f = l.split("\t")
            if len(f) >= 5 and f[4].strip():
                try: rows.append((int(f[2]), f[4], f[3], f[0]))
                except ValueError: pass
        for dbm, ssid, sig, bssid in sorted(rows, key=lambda r: -r[0])[:20]: print("%-32s %6d dBm  sig=%s  %s" % (ssid, dbm, sig, bssid))
    elif cmd in ("connect", "c"):
        if not rest: print(WIFI_HELP); return 1
        ssid, pw = rest[0], (rest[1] if len(rest) > 1 else "")
        is_open = pw in ("--open", "")
        if not is_open and not (8 <= len(pw) <= 63 or re.fullmatch(r"[0-9a-fA-F]{64}", pw)):
            print("WPA 密码长度应为 8–63 个字符；64 位十六进制将按原始 PSK 处理。"); return 1
        if not ready(): print("控制接口未就绪"); return 1
        nid = cli("add_network").strip().splitlines()[-1].strip(); print("network id = %s" % nid)
        cli("set_network", nid, "ssid", wpa_quote(ssid))
        if is_open:
            cli("set_network", nid, "key_mgmt", "NONE")
        else:
            psk_value = pw if re.fullmatch(r"[0-9a-fA-F]{64}", pw) else wpa_quote(pw)
            cli("set_network", nid, "key_mgmt", "WPA-PSK")
            cli("set_network", nid, "psk", psk_value)
        cli("enable_network", nid); cli("select_network", nid); cli("save_config")
        if wait_link(): apply_ip()
    elif cmd in ("disconnect", "down"):
        if ready(): cli("disconnect")
    elif cmd == "saved":
        if ready(): print(cli("list_networks"))
    elif cmd == "forget":
        if not rest: print(WIFI_HELP); return 1
        if ready(): cli("remove_network", rest[0]); cli("save_config")
    elif cmd in ("ip", "up"): apply_ip()
    elif cmd == "dhcp":
        if os.access("/usr/local/bin/thyme-net", os.X_OK): print(R("/usr/local/bin/thyme-net dhcp", 60)[1])
        else: apply_ip()
    elif cmd == "static":
        if os.access("/usr/local/bin/thyme-net", os.X_OK): print(R("/usr/local/bin/thyme-net static", 15)[1])
        else: apply_ip()
    elif cmd == "reload":
        R("pkill -x wpa_supplicant"); time.sleep(1); os.makedirs(CTL, exist_ok=True)
        R("wpa_supplicant -B -i %s -D nl80211 -c /etc/wpa_supplicant/wpa.conf -f /tmp/wpa.log" % IF)
        if wait_link(): apply_ip()
    elif cmd == "raw":
        if rest: S.run([CLI, "-i", IF] + rest)
    else: print(WIFI_HELP)

# ---------------- 电池信息 ----------------
def cmd_battery(a):
    def card():
        cand = sorted(glob.glob("/sys/class/power_supply/*"))
        d = next((x for x in cand if os.path.exists(x + "/capacity") and re.search(r"battery|BAT|bms", os.path.basename(x), re.I)), None) \
            or next((x for x in cand if os.path.exists(x + "/capacity")), "")
        if not d: return "电池: 未找到 power_supply 节点"
        cap, st = rd(d + "/capacity"), rd(d + "/status"); o = ["电量: %s%%   状态: %s" % (cap, st or "未知") if cap else "电量: 未知"]
        for f, lab, div, u in (("voltage_now", "电压", 1000, "mV"), ("current_now", "电流", 1000, "mA"), ("temp", "温度", 10, "C")):
            v = rd(d + "/" + f)
            if re.fullmatch(r"-?\d+", v): o.append("%s: %d %s" % (lab, int(v) // div, u))
        o.append("节点: %s (%s)" % (os.path.basename(d), d)); return "\n".join(o)
    info = card()
    if a and a[0] == "-t": print(info); return
    if os.environ.get("DISPLAY") and shutil.which("zenity"):
        os.makedirs("/tmp/runtime-root", exist_ok=True)
        try: os.chmod("/tmp/runtime-root", 0o700)
        except OSError: pass
        env = dict(os.environ, XDG_RUNTIME_DIR=os.environ.get("XDG_RUNTIME_DIR") or "/tmp/runtime-root", GTK_A11Y="none")
        if S.run(["zenity", "--info", "--title=电池", "--width=520", "--text=" + info], env=env, capture_output=True).returncode: print(info)
    else: print(info)

# ---------------- 浏览器启动包装 ----------------
def cmd_epiphany(a):
    env = dict(os.environ); env.setdefault("DISPLAY", ":0"); env.setdefault("HOME", "/root")
    if not env.get("DBUS_SESSION_BUS_ADDRESS"):
        for p in cp("fcitx5"):
            try: e = open("/proc/%d/environ" % p, "rb").read().decode("utf-8", "ignore")
            except OSError: continue
            for kv in e.split("\0"):
                if kv.startswith("DBUS_SESSION_BUS_ADDRESS="): env["DBUS_SESSION_BUS_ADDRESS"] = kv.split("=", 1)[1]; break
            if env.get("DBUS_SESSION_BUS_ADDRESS"): break
    env["WEBKIT_DISABLE_SANDBOX_THIS_IS_DANGEROUS"] = "1"; env["WEBKIT_DISABLE_DMABUF_RENDERER"] = "1"
    for k in ("http_proxy", "https_proxy", "HTTP_PROXY", "HTTPS_PROXY"): env.setdefault(k, "http://192.168.1.4:9999")
    os.execve("/usr/bin/epiphany", ["/usr/bin/epiphany"] + list(a), env)

# ---------------- 输入法 / 键盘快捷切换 ----------------
def cmd_ime_toggle(a=None):
    senv(); R("/usr/bin/fcitx5-remote -t")
    st = R("/usr/bin/fcitx5-remote")[1].strip().splitlines(); v = st[-1].strip() if st else ""
    print({"2": "中文", "1": "英文"}.get(v, "输入法关闭"))
def cmd_kbd_toggle(a=None): return cmd_kbd(["toggle"])

# ---------------- 蓝牙（BlueZ / bluetoothctl 封装） ----------------
BTD = "/usr/libexec/bluetooth/bluetoothd"
def bt_ensure():
    if not os.path.exists("/run/dbus/system_bus_socket"):
        os.makedirs("/run/dbus", exist_ok=True); sp(["dbus-daemon", "--system", "--fork"], "/tmp/dbus-system.log"); time.sleep(0.6)
    if os.path.exists("/run/dbus/system_bus_socket") and not cp("bluetoothd"):
        sp([BTD], "/tmp/bluetoothd.log"); time.sleep(1.5)
    return os.path.exists("/run/dbus/system_bus_socket") and bool(cp("bluetoothd"))
def btctl(*a, **kw):
    return R("bluetoothctl " + " ".join(shlex.quote(x) for x in a), kw.get("t", 12))[1]
def bt_show():
    o = btctl("show", t=8); g = lambda p: (re.search(p, o, re.M) or [0, ""])[1].strip()
    return {"present": "Controller" in o, "powered": "Powered: yes" in o, "disc": "Discoverable: yes" in o, "pair": "Pairable: yes" in o,
            "addr": g(r"Controller\s+([0-9A-F:]{17})"), "alias": g(r"^\s*Alias:\s*(.+)$"), "name": g(r"^\s*Name:\s*(.+)$")}
def bt_paired():
    out = btctl("devices", "Paired", t=8); r = []
    for ln in out.splitlines():
        m = re.match(r"Device\s+([0-9A-F:]{17})\s*(.*)", ln.strip())
        if not m: continue
        info = btctl("info", m.group(1), t=6)
        r.append((m.group(1), m.group(2).strip() or m.group(1), "Connected: yes" in info))
    return r
def bt_scan(sec=8):
    out = btctl("--timeout", str(sec), "scan", "on", t=sec + 12); names = {}
    for ln in out.splitlines():
        m = re.search(r"Device\s+([0-9A-F:]{17})\s+(\S.*)$", ln)
        if not m: continue
        mac, nm = m.group(1), m.group(2).strip()
        if not nm or nm.replace("-", ":") == mac: continue
        if ln.strip().startswith("[DEL]"): continue
        names[mac] = nm
    return sorted(names.items(), key=lambda kv: kv[1].lower())
def cmd_bt(a):
    cmd = a[0] if a else "status"
    if cmd in ("status", "st"):
        if not bt_ensure(): print("蓝牙服务未运行"); return 1
        s = bt_show()
        if not s["present"]: print("未找到蓝牙控制器（hci0）"); return 1
        print("蓝牙: %s  (%s, 名称 %s)" % ("已开启" if s["powered"] else "已关闭", s["addr"], s["alias"] or s["name"]))
        print("可发现: %s  可配对: %s" % ("是" if s["disc"] else "否", "是" if s["pair"] else "否"))
        ps = bt_paired(); print("已配对: %d 台" % len(ps))
        for mac, nm, con in ps: print("  %s  %s%s" % (mac, nm, "（已连接）" if con else ""))
    elif cmd == "on":
        if not bt_ensure(): print("蓝牙服务未运行"); return 1
        o = btctl("power", "on", t=25); btctl("pairable", "on", t=8); s = bt_show()
        print("蓝牙已开启 (%s, 名称 %s)" % (s["addr"], s["alias"]) if s["powered"] else "开启失败: %s" % o.strip()[:100])
    elif cmd == "off": bt_ensure(); btctl("power", "off", t=10); print("蓝牙已关闭")
    elif cmd == "scan":
        if not btctl("show", t=6).count("Powered: yes"): print("蓝牙未开启"); return 1
        for mac, nm in bt_scan(int(a[1]) if len(a) > 1 and a[1].isdigit() else 8): print("%s\t%s" % (mac, nm))
    elif cmd == "paired":
        for mac, nm, con in bt_paired(): print("%s\t%s%s" % (mac, nm, "（已连接）" if con else ""))
    elif cmd == "pair" and len(a) > 1 and re.fullmatch(r"[0-9A-Fa-f:]{17}", a[1]):
        btctl("pair", a[1], t=25); btctl("trust", a[1], t=8); r = btctl("connect", a[1], t=25)
        print("已连接 %s" % a[1] if "Connection successful" in r else "连接失败: %s" % r.strip().splitlines()[-1][:80])
    elif cmd == "connect" and len(a) > 1: r = btctl("connect", a[1], t=25); print("已连接" if "Connection successful" in r else r.strip()[:100])
    elif cmd == "disconnect" and len(a) > 1: btctl("disconnect", a[1], t=10); print("已断开")
    elif cmd == "forget" and len(a) > 1: btctl("remove", a[1], t=10); print("已忘记 %s" % a[1])
    elif cmd == "discoverable": btctl("discoverable", a[1] if len(a) > 1 else "on", t=8); print("可发现: %s" % (a[1] if len(a) > 1 else "on"))
    elif cmd == "alias" and len(a) > 1: btctl("system-alias", " ".join(a[1:]), t=8); print("名称已改为 %s" % " ".join(a[1:]))
    elif cmd == "raw": print(btctl(*(a[1:] or ["show"]), t=15))
    else: print("用法: thyme-bt status|on|off|scan [秒]|paired|pair <MAC>|connect <MAC>|disconnect <MAC>|forget <MAC>|discoverable on|off|alias <名字>|raw ...")

# ---------------- 分派 ----------------
SUB = {"boot": cmd_boot, "svc": cmd_svc, "desktop": cmd_desktop, "session": cmd_session, "welcome": cmd_welcome, "guard": cmd_guard,
       "screen": cmd_screen, "prune": cmd_prune, "powersave": cmd_powersave, "power": cmd_power, "powerkey": cmd_powerkey,
       "powermenu": cmd_powermenu, "cast": cmd_cast, "cast-super": cmd_cast_super, "toast": cmd_toast, "orient": cmd_orient,
       "scale": cmd_scale, "kbd": cmd_kbd, "kbd-watch": lambda a: kb_watch(), "settings": cmd_settings, "allsettings": cmd_allsettings,
       "files": cmd_files, "taskman": cmd_taskman, "sysinfo": cmd_sysinfo, "hw": cmd_hw, "resident": cmd_resident,
       "proxy": cmd_proxy, "wifi": cmd_wifi, "battery": cmd_battery, "ime-toggle": cmd_ime_toggle, "kbd-toggle": cmd_kbd_toggle,
       "epiphany": cmd_epiphany, "winfit": cmd_winfit, "bt": cmd_bt, "powercfg": cmd_powercfg}
ALIASES = {"thyme-settings": cmd_settings, "thyme-cast": cmd_cast, "thyme-cast-super": cmd_cast_super, "thyme-allsettings": cmd_allsettings,
           "thyme-files": cmd_files, "thyme-taskman": cmd_taskman, "thyme-orient": cmd_orient, "thyme-scale": cmd_scale, "thyme-kbd": cmd_kbd,
           "thyme-powerkey": cmd_powerkey, "thyme-powersave": cmd_powersave, "thyme-svc": cmd_svc, "thyme-screen": cmd_screen,
           "thyme-power": cmd_power, "thyme-powermenu": cmd_powermenu, "thyme-proxy": cmd_proxy, "thyme-resident": cmd_resident,
           "thyme-sysinfo": cmd_sysinfo, "thyme-hw": cmd_hw, "thyme-battery": cmd_battery, "thyme-toast": cmd_toast, "thyme-boot.sh": cmd_boot,
           "desktop": cmd_desktop, "desktop-session": cmd_session, "desktop-welcome": cmd_welcome, "screen-guard": cmd_guard,
           "ime-toggle": cmd_ime_toggle, "kbd-toggle": cmd_kbd_toggle, "wifi": cmd_wifi, "thyme-prune": cmd_prune,
           "epiphany": cmd_epiphany, "epiphany-browser": cmd_epiphany, "thyme-winfit": cmd_winfit, "thyme-bt": cmd_bt, "bt": cmd_bt, "thyme-powercfg": cmd_powercfg}
def main():
    name = os.path.basename(sys.argv[0]); a = sys.argv[1:]; fn = ALIASES.get(name)
    if fn is None and name == "thyme":
        if not a or a[0] in ("-h", "--help", "help"):
            print("thyme —— 单文件多调用。用法: thyme <子命令>，或 /usr/local/bin 下的命令名（thyme-* / desktop / wifi …）\n子命令: " + " ".join(sorted(SUB)))
            return 0
        fn = SUB.get(a[0]); a = a[1:]
    if fn is None: print("thyme: 未知命令 %s" % name); return 1
    r = fn(a); return r if isinstance(r, int) else 0
if __name__ == "__main__": sys.exit(main())