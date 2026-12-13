import re, os, glob, shutil

XML = "/root/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml"
MAP = {
    20: "thyme-term.desktop",
    21: "thyme-kbd.desktop",
    22: "thyme-file.desktop",
    23: "thyme-settings.desktop",
    24: "thyme-ime.desktop",
    25: "thyme-cast.desktop",
    26: "thyme-web.desktop",
    27: "thyme-allsettings.desktop",
}
s = open(XML, encoding="utf-8").read()

for pid, name in MAP.items():
    pat = re.compile(
        r'(<property name="plugin-%d" type="string" value="launcher">\s*'
        r'<property name="items" type="array">).*?(</property>)' % pid, re.S)
    repl = r'\1\n        <value type="string" value="%s"/>\n      \2' % name
    s2, n = pat.subn(repl, s)
    if n == 0:
        print("MISS plugin", pid)
    s = s2

open(XML, "w", encoding="utf-8").write(s)
print("xml items:", [m for m in re.findall(r'<value type="string" value="([^"]+\.desktop)"', s)])

# 清掉面板自动生成的数字名 launcher 目录
for d in glob.glob("/root/.config/xfce4/panel/launcher-*"):
    for f in glob.glob(d + "/*.desktop"):
        if re.match(r'\d+\.desktop$', os.path.basename(f)):
            os.remove(f)
            print("rm", f)
