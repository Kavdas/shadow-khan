#!/usr/bin/env python3
"""Собирает пиксельные шрифты игры из DejaVu Sans: каждый пиксель мелкого растра становится квадратом.
game.ttf чёткий при размерах 22, 33, 44; small.ttf при 18 и 27."""
import os, sys
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = "/usr/share/fonts/truetype/dejavu/"
CHARS = sorted(set([chr(c) for c in range(32, 127)] + [chr(c) for c in range(0x410, 0x450)] + list("ЁёӘәҒғҚқҢңӨөҰұҮүҺһІі×«»—–…•©°")))
U = 100

def build(src, px, out, name):
    f = ImageFont.truetype(SRC + src, px); asc, desc = f.getmetrics()
    names, cmap, glyphs, adv = [".notdef"], {}, {".notdef": TTGlyphPen(None).glyph()}, {".notdef": (px * U // 2, 0)}
    for ch in CHARS:
        w = max(1, round(f.getlength(ch))) + (ch == " "); im = Image.new("1", (w + 8, asc + desc + 4)); d = ImageDraw.Draw(im); d.fontmode = "1"
        d.text((4, 0), ch, font=f, fill=1); pen = TTGlyphPen(None); left = None; right = 0
        if ch.isalpha():  # хинтинг поднимает некоторые буквы (б, э) над строкой
            box = im.getbbox(); drop = asc - box[3]
            if drop > 0: print("опущена", px, ch, drop, "высота", box[3] - box[1]); q = Image.new("1", im.size); q.paste(im, (0, drop)); im = q
        for y in range(im.height):
            x = 0
            while x < im.width:
                if im.getpixel((x, y)):
                    x0 = x
                    while x < im.width and im.getpixel((x, y)): x += 1
                    a, b, t = (x0 - 4) * U, (x - 4) * U, (asc - y) * U
                    left = a if left is None else min(left, a); right = max(right, b)
                    pen.moveTo((a, t - U)); pen.lineTo((a, t)); pen.lineTo((b, t)); pen.lineTo((b, t - U)); pen.closePath()
                else: x += 1
        n = f"u{ord(ch):04X}"; names.append(n); cmap[ord(ch)] = n; glyphs[n] = pen.glyph(); adv[n] = (max(w * U, right + U if ch != " " else 0), left or 0)
    fb = FontBuilder(px * U, isTTF=True); fb.setupGlyphOrder(names); fb.setupCharacterMap(cmap); fb.setupGlyf(glyphs); fb.setupHorizontalMetrics(adv)
    fb.setupHorizontalHeader(ascent=asc * U, descent=-desc * U); fb.setupNameTable({"familyName": name, "styleName": "Regular"}); fb.setupOS2(sTypoAscender=asc * U, sTypoDescender=-desc * U, usWinAscent=asc * U, usWinDescent=desc * U); fb.setupPost()
    fb.save(f"{ROOT}/fonts/{out}.ttf")
build("DejaVuSans-Bold.ttf", 11, "game", "Shadow Khan Pixel")
build("DejaVuSans.ttf", 9, "small", "Shadow Khan Pixel Small")
text = open(f"{ROOT}/scripts/loc.gd").read()
print("не хватает букв:", sorted({c for c in text if ord(c) > 32 and c not in CHARS}))
