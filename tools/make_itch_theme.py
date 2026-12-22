#!/usr/bin/env python3
"""Картинки оформления страницы itch.io: itch/page_bg.png (плитка со звёздами) и itch/embed_bg.png (арт за кнопкой запуска)."""
import os, random
from PIL import Image, ImageEnhance
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
rnd = random.Random(7)
sky = Image.new("RGB", (240, 240), "#120c1c")
for i in range(46):
    c = rnd.choice(["#3a2d55"] * 5 + ["#55447a"] * 3 + ["#aaa6bd", "#c98a2b"])
    sky.putpixel((rnd.randrange(240), rnd.randrange(240)), tuple(int(c[j:j + 2], 16) for j in (1, 3, 5)))
sky.resize((480, 480), 0).save(f"{R}/itch/page_bg.png", optimize=True)
menu = Image.open(f"{R}/art/menu.png").convert("RGB")
print("меню", menu.size)
menu.resize((1280, 720), 0).save(f"{R}/itch/embed_bg.png", optimize=True)
