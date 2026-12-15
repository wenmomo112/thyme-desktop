#!/usr/bin/env python3
"""用一个虚拟电源键（uinput）验证 thyme-powerkey 的短按/长按逻辑。
不碰真实电源键，也不改配置：短按应切屏，长按应弹电源菜单。
"""
import os, struct, time, subprocess, sys

UI_SET_EVBIT = 0x40045564
UI_SET_KEYBIT = 0x40045565
UI_DEV_SETUP = 0x405c5503
UI_DEV_CREATE = 0x5501
EV_SYN, EV_KEY, SYN_REPORT = 0, 1, 0
KEY_POWER = 116


def setup_uinput(name="pm8941_pwrkey"):
    fd = os.open("/dev/uinput", os.O_WRONLY | os.O_NONBLOCK)
    import fcntl
    fcntl.ioctl(fd, UI_SET_EVBIT, EV_KEY)
    fcntl.ioctl(fd, UI_SET_KEYBIT, KEY_POWER)
    # struct uinput_setup: id(bustype,vendor,product,version) + name[80] + ff_effects_max
    setup = struct.pack("4H", 0x19, 1, 1, 1) + name.encode() + b"\0" * (80 - len(name)) + struct.pack("I", 0)
    fcntl.ioctl(fd, UI_DEV_SETUP, setup)
    fcntl.ioctl(fd, UI_DEV_CREATE)
    return fd


def emit(fd, value):
    ev = struct.pack("llHHi", 0, 0, EV_KEY, KEY_POWER, value)
    syn = struct.pack("llHHi", 0, 0, EV_SYN, SYN_REPORT, 0)
    os.write(fd, ev + syn)


def find_event(name):
    """挑编号最大的 event 节点 —— 就是刚创建的虚拟设备。"""
    time.sleep(1.5)
    best = None
    for block in open("/proc/bus/input/devices").read().split("\n\n"):
        if name not in block or "Handlers=" not in block:
            continue
        for tok in block.split("Handlers=")[1].split("\n")[0].split():
            if tok.startswith("event"):
                n = int(tok[5:])
                if best is None or n > best[0]:
                    best = (n, "/dev/input/" + tok)
    return best[1] if best else None


def main():
    fd = setup_uinput()
    dev = find_event("pm8941_pwrkey")
    if not dev:
        print("未找到虚拟设备"); sys.exit(1)
    print("虚拟电源键:", dev)
    # 前台跑一个独立实例，只监听虚拟设备
    env = dict(os.environ, THYME_PK_DEV=dev, DISPLAY=":0")
    p = subprocess.Popen([sys.executable, "/usr/local/bin/thyme-powerkey", "foreground"], env=env)
    time.sleep(1)

    print("→ 短按")
    emit(fd, 1); time.sleep(0.2); emit(fd, 0)
    time.sleep(2)
    st = subprocess.run(["/usr/local/bin/thyme-screen", "status"], capture_output=True, text=True).stdout.strip()
    print("   熄屏状态:", st)

    print("→ 短按再来一次（应亮屏）")
    emit(fd, 1); time.sleep(0.2); emit(fd, 0)
    time.sleep(2)
    st = subprocess.run(["/usr/local/bin/thyme-screen", "status"], capture_output=True, text=True).stdout.strip()
    print("   熄屏状态:", st)

    print("→ 长按 2.5s（应弹电源菜单）")
    emit(fd, 1); time.sleep(2.5); emit(fd, 0)
    time.sleep(2.5)
    out = subprocess.run(["pgrep", "-af", "thyme-powermenu|zenity"], capture_output=True, text=True)
    print("   电源菜单进程:", out.stdout.strip().splitlines()[0] if out.stdout.strip() else "无")

    p.terminate()
    os.close(fd)
    print("---- 日志 ----")
    print(subprocess.run(["/usr/local/bin/thyme-powerkey", "log"], capture_output=True, text=True).stdout[-600:])


main()
