#!/usr/bin/env python3
"""生成面板用的彩色圆角方图标：深色底 + 白色汉字"""
import os
from PIL import Image, ImageDraw, ImageFont

OUT = "/usr/share/thyme/icons"
os.makedirs(OUT, exist_ok=True)
S = 128
FONT_PATHS = [
    "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc",
    "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
]

def font(size):
    for p in FONT_PATHS:
        if os.path.exists(p):
            try:
                return ImageFont.truetype(p, size)
            except Exception:
                pass
    return ImageFont.load_default()

TILES = {
    "a-term": ("终", (58, 132, 104)),
    "a-kbd":  ("键", (60, 100, 168)),
    "a-file": ("文", (168, 136, 52)),
    "a-set":  ("置", (104, 78, 160)),
    "a-ime":  ("英", (160, 66, 78)),
    "a-cast": ("投", (44, 128, 148)),
    "a-web":  ("网", (160, 100, 48)),
    "a-all":  ("全", (86, 96, 108)),
}

for name, (ch, rgb) in TILES.items():
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([6, 6, S - 6, S - 6], radius=26, fill=rgb + (255,))
    # 顶部高光
    d.rounded_rectangle([10, 10, S - 10, S // 2 - 6], radius=22, fill=(255, 255, 255, 26))
    f = font(76)
    bb = d.textbbox((0, 0), ch, font=f)
    w, h = bb[2] - bb[0], bb[3] - bb[1]
    d.text(((S - w) / 2 - bb[0], (S - h) / 2 - bb[1] - 4), ch, font=f, fill=(250, 252, 255, 255))
    img.save(os.path.join(OUT, name + ".png"))
    print("wrote", name)
