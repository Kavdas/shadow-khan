#!/usr/bin/env python3
"""Обложки 630x500 и GIF для itch.io. Запуск: make_promo.py [папка с кадрами f000.png]"""
import glob, os, sys
from PIL import Image
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
menu = Image.open(f"{R}/art/menu.png").convert("RGBA")
for lang in ("ru", "en"):
    im = menu.crop((298, 42, 613, 292)); logo = Image.open(f"{R}/art/logo_{lang}.png").convert("RGBA")
    y0 = 250 - logo.height - 8
    for y in range(y0 - 26, 250):  # тень под логотипом, растровый край
        for x in range(315):
            k = (y - y0 + 26) / 40
            if k > ([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]][y % 4][x % 4] + 0.5) / 16: im.putpixel((x, y), (18, 12, 28, 255))
    # Каждую строку логотипа ставим по центру отдельно.
    alpha = logo.getchannel("A"); cut = min(range(40, 70), key=lambda y: sum(1 for v in alpha.crop((0, y, logo.width, y + 1)).tobytes() if v))
    parts = ((0, cut), (cut, logo.height)) if lang == "en" else ((0, logo.height),)  # в ТЕНЕЙ значок над Й заходит на первую строку
    for top, bottom in parts:
        row = logo.crop((0, top, logo.width, bottom)); box = row.getbbox(); word = row.crop((box[0], 0, box[2], row.height))
        im.paste(word, ((315 - word.width) // 2, y0 + top), word)
    im.convert("RGB").resize((630, 500), 0).save(f"{R}/itch/cover_{lang}.png")
if len(sys.argv) > 1:
    fr = [Image.open(p).convert("RGB") for p in sorted(glob.glob(f"{sys.argv[1]}/f*.png"))]
    strip = Image.new("RGB", (640, 360 * 6))
    for i in range(6): strip.paste(fr[i * (len(fr) - 1) // 5], (0, 360 * i))
    # В палитру GIF подмешиваем цвета игры, иначе яркие оттенки теряются среди тёмной травы.
    import re
    colors = re.findall(r'"\w": "([0-9a-f]{6})"', open(f"{R}/tools/make_art.py").read())
    base = strip.quantize(255 - len(colors)).getpalette()[: (255 - len(colors)) * 3]
    pal = Image.new("P", (1, 1)); pal.putpalette(base + [int(c[i:i + 2], 16) for c in colors for i in (0, 2, 4)])
    # itch.io ждёт GIF до 3 МБ: прореживаем кадры, пока не уложимся, скорость показа та же.
    for step in range(1, 6):
        q = [f.quantize(palette=pal, dither=0) for f in fr[::step]]
        q[0].save(f"{R}/itch/gameplay.gif", save_all=True, append_images=q[1:], duration=67 * step, loop=0, optimize=True)
        if os.path.getsize(f"{R}/itch/gameplay.gif") < 3_000_000: break
    print("кадров", len(q), "размер, КБ", os.path.getsize(f"{R}/itch/gameplay.gif") // 1024)
