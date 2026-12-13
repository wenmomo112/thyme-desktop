#!/bin/sh
cat > /tmp/evdump.py <<'PYEOF'
import struct, time, select, os
path = "/dev/input/event3"
fd = os.open(path, os.O_RDONLY | os.O_NONBLOCK)
CODES = {0:"SYN_REPORT",47:"ABS_MT_SLOT",48:"ABS_MT_TOUCH_MAJOR",49:"ABS_MT_TOUCH_MINOR",
  50:"ABS_MT_WIDTH_MAJOR",51:"ABS_MT_WIDTH_MINOR",52:"ABS_MT_ORIENTATION",
  53:"ABS_MT_POSITION_X",54:"ABS_MT_POSITION_Y",55:"ABS_MT_TOOL_TYPE",
  57:"ABS_MT_TRACKING_ID",58:"ABS_MT_PRESSURE",0x3a:"ABS_MT_DISTANCE"}
KEYS = {0x14a:"BTN_TOUCH",0x145:"BTN_TOOL_FINGER",0x110:"BTN_LEFT"}
t0 = time.time(); deadline = t0 + 120; buf = b""; n = 0
while time.time() < deadline:
    r,_,_ = select.select([fd],[],[],1)
    if not r: continue
    buf += os.read(fd, 24*64)
    while len(buf) >= 24:
        sec,usec,typ,code,val = struct.unpack("<qqHHi", buf[:24]); buf = buf[24:]
        if typ == 3: print("%.2f ABS %s=%d" % (time.time()-t0, CODES.get(code,code), val))
        elif typ == 1: print("%.2f KEY %s=%d" % (time.time()-t0, KEYS.get(code,code), val))
        elif typ == 0 and code == 0: print("%.2f  --- SYN ---" % (time.time()-t0))
        n += 1
print("total events", n)
PYEOF
setsid python3 /tmp/evdump.py > /tmp/ev.log 2>&1 </dev/null &
sleep 1
echo started
