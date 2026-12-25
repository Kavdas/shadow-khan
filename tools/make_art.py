#!/usr/bin/env python3
"""Рисует всю графику игры в art/*.png. Запуск: python3 tools/make_art.py
Одна палитра, один источник света (слева сверху), тёмный контур в 1 пиксель."""
import math, os, random
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "art")
os.makedirs(OUT, exist_ok=True)
random.seed(7)

def rgb(h): return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,)
PAL = {k: rgb(v) for k, v in {
    "k": "120c1c", "5": "221a33", "6": "3a2d55", "7": "55447a",
    "a": "8a4b1e", "b": "c98a2b", "c": "f2c14e", "d": "fff0a8",
    "e": "5e1a2b", "f": "a32a35", "g": "e0523f",
    "h": "12464f", "i": "1f8a84", "j": "5fd6b8",
    "l": "2e1a52", "m": "5b2f8f", "n": "9a5fe0", "o": "d3b0ff",
    "q": "a8623f", "r": "e8a870",
    "u": "6d6a85", "v": "aaa6bd", "w": "f5ecd8",
    "x": "3a2a2a", "y": "5a3e30", "z": "80583a",
    "1": "3f7fd0", "2": "8fdcff",
    "3": "16262b", "4": "20393a", "8": "2f5145", "9": "4f6f4a", "0": "8f8748",
    "A": "18233a", "B": "263a56", "C": "3f5d7a", "D": "86a9bd", "E": "1d141f", "F": "2b1c28", "G": "42272f",
    "H": "0f2630", "I": "173a42", "J": "24555a", "K": "1c1430", "L": "2a1e42", "M": "3d2d58", "N": "241614", "O": "3b221a", "P": "5a3524",
    "Q": "1a2027", "R": "2a333b", "S": "414d55", "T": "140d22", "U": "221a3c", "V": "38305e", "W": "220d16", "X": "381423", "Y": "541d30",
}.items()}
CLEAR = (0, 0, 0, 0)
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]

def new(w, h): return Image.new("RGBA", (w, h), CLEAR)
def bay(x, y): return (BAYER[y % 4][x % 4] + 0.5) / 16

def ascii_img(rows, w=None):
    w = w or max(map(len, rows)); im = new(w, len(rows))
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c != ".": im.putpixel((x, y), PAL[c])
    return im

def outline(im, c="k", pad=1):
    o = new(im.width + pad * 2, im.height + pad * 2); o.paste(im, (pad, pad)); r = o.copy()
    for y in range(o.height):
        for x in range(o.width):
            if o.getpixel((x, y))[3] == 0 and any(0 <= x + dx < o.width and 0 <= y + dy < o.height and o.getpixel((x + dx, y + dy))[3] for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                r.putpixel((x, y), PAL[c])
    return r

def white(im):
    r = new(*im.size)
    for y in range(im.height):
        for x in range(im.width):
            p = im.getpixel((x, y))
            if p[3]: r.putpixel((x, y), PAL["w"] if p != PAL["k"] else PAL["g"])
    return r

def sheet(frames, name):
    """Верхний ряд: кадры. Нижний: те же кадры для вспышки от удара."""
    w, h = frames[0].size; s = new(w * len(frames), h * 2)
    for i, f in enumerate(frames):
        s.paste(f, (i * w, 0)); s.paste(white(f), (i * w, h))
    s.save(f"{OUT}/{name}.png"); return s

# ---------- Герой и малые враги: рисунок по пикселям ----------
HERO = """
.........cc.........
........jicc........
.......jjii.........
.......jiiih........
......jjiiih........
......jiciih........
.....wwwwwwww.......
....wwvwwvwwwv......
....vwwvvwvvvu......
.....qrrrrrrr.......
.....qrrkrrkr.......
.....qrrrrrrq.......
......qxxxxq........
..y..ehijjih.f......
.yz.eeijcjihiff.....
.yz.efijcjiihff.....
.yzeefijcjiih.f.....
..zeefbbcbbba.......
..zeefijcjiih.......
...eeiijcjiihh......
...efijjcjiiih......
...eebbbbbbbba......""".strip("\n").split("\n")
RAIDER = """
..........g.........
.........eg.........
.........ugg........
........uvv.........
.......uuvvw........
......uuuvvvw.......
......uuuvvvw.......
.....abbbccbbb......
.....uk55k55ku......
.....u5dk5dk5u......
.....uu55555uu......
......uu555uu.......
....yeefggffe.......
...yzeffggffee......
..yzzyefbbfffe......
.yzccyefffgffe......
.yzcczefbbfffe......
.yzzzzexyyyxee......
..yzzyefffgfe.......
...yyeefbbffee......
....eefffgfffe......
....ee.eff.eef......""".strip("\n").split("\n")
ARCHER = """
....................
........mmm.........
.......mmnnm........
......lmnnnmm.......
.....lmmnnnnm.......
.....lmmmmmmmm......
.....lm5555555......
.....lm5d55d5m......
.....lm555555m......
......lm5555m.......
.......bbbbb........
.....lmmnnnmm.......
..g.lmmnnnnmmm......
..yylmmbnnbmmm......
...yylmnbbnmml......
...zylmmnnmmml......
....ylyyccyyyl......
.....lmmnnmmml......
.....lmmnnmmml......
....lmmnnnmmmll.....
....lmmnnnnmmml.....
....lm.lmm.lmml.....""".strip("\n").split("\n")
def legs(c1, c2, c3):
    t = [["....." + "112..112" + ".......", "....." + "112..112" + ".......", "....." + "111..111" + ".......", "....." + "1113.1113" + "......"],
         ["....." + "112..112" + ".......", "...." + "112....112" + "......", "...113.....112......", "............1113...."],
         ["....." + "112..112" + ".......", "......" + "112112" + "........", "......" + "11.111" + "........", "......" + "1131113" + "......."],
         ["....." + "112..112" + ".......", "...." + "112...112" + ".......", "....112....113......", "....1113............"]]
    m = {"1": c1, "2": c2, "3": c3, ".": "."}
    return [["".join(m[c] for c in r) for r in f] for f in t]
def walker(body, name, lg):
    fr = []
    for i, l in enumerate(lg):
        im = new(20, 27); im.paste(ascii_img(body, 20), (0, 0 if i in (1, 3) else 1))
        lim = ascii_img(l, 20); im.paste(lim, (0, 23), lim); fr.append(outline(im))
    return sheet(fr, name)
walker(HERO, "hero", legs("x", "y", "z"))
# Остальные герои: свой силуэт и свой главный цвет.
AISULU = """
.........ww.........
.........cc.........
........gffe........
........gcfe........
.......ggcffe.......
.......gfccfe.......
......bbccccbb......
......wwwwwwww......
.....xqrrrrrrx......
.....xqrkrrkrx......
.....xqrrrrrqx......
.....x.qrrrq.x......
.....xefgfffex.f....
....yxefgcgffxff....
...yz.ffgcffe.ff....
...yzeffgcffe.f.....
...zeefbbcbbe.......
......fgwcwff.......
.....ffgwcwffe......
....effggcgffe......
....wwwwwwwwwww.....
....bbbbbbbbbbb.....""".strip("\n").split("\n")
BAKSY = """
.....w........w.....
.....vw..oo..wv.....
......vwonnowv......
.......nnmmnn.......
......onnmmmnm......
......onccccmm......
.....wwvwvwvwvw.....
.....vuvuvuvuvu.....
.....qrrrrrrr.......
.....qrrkrrkr.......
.....qwwwwwwq.......
......wwwwwwv.......
..c..mnwwwvnm.......
.ccc.nnowvwnmm......
..z.nnmncwnmmm......
..z.mnmnccnmmm......
..zrmmbbccbbml......
..z.onmncnnmml......
..z.onmnonnmml......
..zonmmnonmmmll.....
..zonmnnonnmmml.....
....cbcbcbcbcbc.....""".strip("\n").split("\n")
BATYR = """
.........c..........
.........cc.........
.........vv.........
........wvvu........
.......wvvuuu.......
......wvvvuuuu......
......bbbccbbb......
.....vvbrccrbuu.....
.....uqrrkrkrru.....
.....uqrrrrrrru.....
.....uqxxxxxxqu.....
......uxxxxxxu......
...vvuubcccbuuvv....
..wvvubcbcbcbuvvu...
..vvu.cbcbcbcb.vuu..
..vu.ebcbcbcbce.uu..
..qr.eaaacdaaae.rq..
.....ebcbcbcbce.....
.....ecbcbcbcbe.....
....eefbcbcbcffe....
....effgffffgffe....
....eeeee..eeeee....""".strip("\n").split("\n")
OTSHY = """
.........d..........
........dc..d.......
........cdc.c.......
.......gcdcgc.......
.......gcccgg.......
......ggggfffe......
.....ggffffffe......
.....gfeeeeeefe.....
.....gfekkkkefe.....
.....gfekdkdkfe.....
.....gfekkkkefe.....
......ffexxefe......
...g.xggfccffxe.....
..gcgxxgfccfxxe.....
..cdcxxgfgffxxe.....
...zrxxggcffxxe.....
...z.abbccbbaae.....
...z.xxgfgffxxe.....
...zxxggfcffxxx.....
...zxxggfgfffxx.....
...zgcgcgcgcgcg.....
....ggggggggggg.....""".strip("\n").split("\n")
BARYS = """
....................
.....ww......ww.....
.....wvw....wvw.....
.....wwwwwwwwww.....
....wwuwwuwwuwwv....
....wwwwuwwuwwvv....
....wj5wwwww5jwv....
....wwwwwkkwwwvv....
.....wqrrrrrrqv.....
.....wqrkrrkrqv.....
.....vqrrrrrrqv.....
......vkkkkkkv......
....CCwkkkkkkwCC....
...BCCDkkwwkkDCCB...
...BC.CDCwwCDC.CB...
...BC.CDCCCCDC.CB...
...rq.bbbccbbb.qr...
......CDCCCCDCB.....
.....CCDCuCCDCCB.w..
.....CCDCCCuDCCB.wu.
.....BCDCCCCDCBBwwu.
.....BBBB..BBBBwwu..""".strip("\n").split("\n")
KOBYZ = """
....................
......w......w......
......vw....wv......
......vwwwwwwv......
.....vwwuwwuwwv.....
.....vwcwwwwcwv.....
.....vwkcwwckwv.....
.....uvwwaawwvu.....
.....uvvwaawvvu.....
.....8bbccccbb8.....
.....8qrrrrrrq8.....
.....8qrkrrkrq8.....
.....8qrrrrrrq8.....
.....98qrffrq89.....
....w899qrrq998w....
...w98999cc99989w...
...v8999bccb9998v...
...u899990099998u...
...qr8abbccbba8rq...
....88999009998.....
....w899900999w.....
....vw8w9ww98wv.....""".strip("\n").split("\n")
for rows, name, lg in ((AISULU, "aisulu", "xyz"), (BAKSY, "baksy", "56z"), (BATYR, "batyr", "5uv"), (OTSHY, "otshy", "xyz"), (BARYS, "barys", "5BC"), (KOBYZ, "kobyz", "xyz")):
    assert all(len(r) == 20 for r in rows) and len(rows) == 22, name
    walker(rows, "hero_" + name, legs(*lg))
walker(RAIDER, "raider", legs("5", "6", "u"))
walker(ARCHER, "archer", legs("5", "6", "7"))

# ---------- Крупные фигуры: слои с тремя тонами ----------
class Pen:
    def __init__(s, w, h): s.im = new(w, h); s.d = ImageDraw.Draw(s.im)
    def poly(s, pts, c): s.d.polygon([(round(x), round(y)) for x, y in pts], fill=PAL[c])
    def line(s, pts, c, w=1): s.d.line([(round(x), round(y)) for x, y in pts], fill=PAL[c], width=w)
    def dot(s, x, y, c):
        if 0 <= x < s.im.width and 0 <= y < s.im.height: s.im.putpixel((int(x), int(y)), PAL[c])
    def ball(s, cx, cy, rx, ry, tones):
        for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
            for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
                nx, ny = (x - cx) / rx, (y - cy) / ry
                if nx * nx + ny * ny <= 1:
                    l = (-nx * 0.6 - ny * 0.8) * 0.5 + 0.5 + (bay(x, y) - 0.5) * 0.18
                    s.dot(x, y, tones[max(0, min(len(tones) - 1, int(l * len(tones))))])
    def shade(s, pts, tones, x0, x1):
        """Полигон с тоном по горизонтали: свет слева, растровые переходы."""
        m = Image.new("1", s.im.size); ImageDraw.Draw(m).polygon([(round(x), round(y)) for x, y in pts], fill=1)
        for y in range(s.im.height):
            for x in range(s.im.width):
                if m.getpixel((x, y)):
                    l = 1 - (x - x0) / max(1, x1 - x0) + (bay(x, y) - 0.5) * 0.25
                    s.dot(x, y, tones[max(0, min(len(tones) - 1, int(l * len(tones))))])

# ---------- Всадники: конь в галопе и седок ----------
GALLOP = [((-3, 1), (0, 0), (1, 0), (4, 1)), ((-1, 0), (3, 2), (-2, 2), (2, 0)), ((2, 1), (4, 0), (-4, 0), (-1, 1)), ((0, 2), (-3, 0), (3, 0), (0, 2))]
def horse(p, i, t, mane, gold, y=0):
    """Конь смотрит вправо. t: три тона от тёмного к светлому. Ноги: две задние и две передние, сдвиг копыта и подъём."""
    b = y + [0, -1, 0, 1][i]
    p.poly([(7, 21 + b), (2, 22 + b + i % 2), (0, 28 + b), (2, 31 + b), (4, 27 + b), (8, 25 + b)], mane)
    for n, (x, (dx, up)) in enumerate(zip((9, 13, 22, 26), GALLOP[i])):
        c = t[0] if n in (1, 2) else t[1]; k = (x + dx / 2, 30 + y + (b - y) / 2); p.line([(x, 26 + b), k, (x + dx, 35 + y - up)], c, 2); p.dot(x + dx, 35 + y - up, "k"); p.dot(x + dx - 1, 35 + y - up, "k")
    p.shade([(7, 21 + b), (13, 19 + b), (22, 19 + b), (27, 20 + b), (28, 25 + b), (24, 28 + b), (12, 28 + b), (7, 26 + b)], t, 30, 6)
    p.shade([(22, 20 + b), (26, 12 + b), (30, 10 + b), (32, 13 + b), (30, 19 + b), (28, 25 + b)], t, 34, 21)
    p.poly([(28, 11 + b), (33, 12 + b), (37, 16 + b), (36, 19 + b), (33, 18 + b), (29, 16 + b)], t[2]); p.line([(33, 18 + b), (36, 19 + b)], t[0]); p.line([(29, 10 + b), (30, 7 + b)], t[1], 2)
    p.line([(22, 19 + b), (24, 13 + b), (28, 9 + b)], mane, 2); p.dot(32, 13 + b, "k")
    p.line([(31, 17 + b), (32, 12 + b)], gold); p.line([(31, 17 + b), (22, 18 + b)], gold); p.line([(9, 24 + b), (12, 21 + b)], gold); p.line([(26, 25 + b), (24, 21 + b)], gold)
    return b
def tomiris(i):
    p = Pen(38, 42); b = horse(p, i, "uvw", "u", "b", 5); f = [0, 1, 2, 1][i]
    p.poly([(15, 11 + b), (9, 13 + b), (3, 15 + b - f), (1, 19 + b - f), (6, 19 + b), (10, 21 + b), (16, 19 + b)], "f"); p.line([(14, 11 + b), (8, 13 + b), (3, 15 + b - f)], "g"); p.line([(2, 19 + b - f), (6, 19 + b), (10, 21 + b)], "e")
    p.poly([(12, 19 + b), (24, 19 + b), (23, 23 + b), (13, 23 + b)], "f"); p.line([(13, 23 + b), (23, 23 + b)], "c")
    p.shade([(14, 11 + b), (22, 11 + b), (23, 20 + b), (14, 20 + b)], "abcc", 25, 13)
    for yy in (13, 16, 18): p.line([(15 + yy % 2, yy + b), (22, yy + b)], "a"); p.dot(16, yy + b, "d")
    p.line([(19, 19 + b), (21, 23 + b), (20, 27 + b)], "y", 3); p.line([(19, 27 + b), (22, 27 + b)], "x")
    p.ball(19, 8 + b, 3.6, 3.4, "qrrr"); p.dot(18, 8 + b, "k"); p.dot(21, 8 + b, "k"); p.line([(15, 8 + b), (14, 12 + b), (12, 16 + b)], "x", 2); p.dot(12, 16 + b, "c")
    p.poly([(14, 6 + b), (15, 2 + b), (18, -4 + b), (20, -4 + b), (22, 2 + b), (24, 6 + b)], "f"); p.line([(15, 3 + b), (18, -4 + b)], "g", 1); p.line([(14, 6 + b), (24, 6 + b)], "c", 1); p.dot(19, 3 + b, "c"); p.dot(19, 1 + b, "d"); p.dot(19, -1 + b, "c"); p.line([(17, 4 + b), (21, 4 + b)], "b"); p.dot(19, -5 + b, "d")
    p.line([(22, 13 + b), (25, 16 + b)], "c", 2); p.dot(26, 17 + b, "r")
    return outline(p.im)
sheet([tomiris(i) for i in range(4)], "hero_tomiris")
def horseman(i):
    p = Pen(38, 37); b = horse(p, i, "56C", "m", "n")
    p.poly([(16, 11 + b), (8, 14 + b), (4, 18 + b + i % 2), (9, 19 + b), (14, 21 + b), (18, 20 + b)], "l"); p.line([(15, 11 + b), (8, 14 + b), (4, 18 + b + i % 2)], "m")
    p.shade([(14, 11 + b), (22, 11 + b), (23, 21 + b), (13, 21 + b)], "5667", 25, 13); p.line([(14, 16 + b), (22, 16 + b)], "a"); p.line([(19, 20 + b), (21, 24 + b), (20, 28 + b)], "5", 3)
    p.ball(19, 8 + b, 3.6, 3.6, "5566"); p.dot(18, 8 + b, "g"); p.dot(21, 8 + b, "g"); p.shade([(14, 7 + b), (16, 3 + b), (19, 1 + b), (22, 3 + b), (24, 7 + b)], "6uv", 25, 14); p.line([(19, 1 + b), (19, -2 + b)], "g", 1)
    p.dot(31, 13 + b, "g"); p.dot(32, 13 + b, "g")
    return outline(p.im)
sheet([horseman(i) for i in range(4)], "horseman")
def banner(i):
    """Знаменосец: шлем, кожаный доспех и высокое знамя хана."""
    p = Pen(34, 48); b = [6, 7, 6, 7][i]; s = [0, 2, 0, -2][i]; w = [0, 1, 2, 1][i]
    for x, o in ((12, s), (19, -s)): p.shade([(x, 38), (x + 4, 38), (x + 4 + o, 46 - max(0, o)), (x + o, 46 - max(0, o))], "5xy", x + 5, x - 1); p.line([(x + o, 46 - max(0, o)), (x + 4 + o, 46 - max(0, o))], "5", 2)
    p.shade([(11, 20 + b), (22, 20 + b), (24, 33 + b), (10, 33 + b)], "56uu", 26, 9); p.line([(11, 27 + b), (23, 27 + b)], "b", 2); p.line([(16, 20 + b), (17, 33 + b)], "5"); p.line([(12, 23 + b), (22, 23 + b)], "v")
    for x in (12, 15, 19, 22): p.dot(x, 31 + b, "c")
    p.ball(17, 15 + b, 4.4, 4.2, "qqrr"); p.poly([(12, 14 + b), (13, 11 + b), (17, 9 + b), (21, 11 + b), (22, 14 + b)], "u"); p.line([(13, 11 + b), (17, 9 + b)], "w"); p.line([(12, 14 + b), (22, 14 + b)], "b"); p.dot(16, 16 + b, "k"); p.dot(19, 16 + b, "k"); p.line([(15, 19 + b), (19, 19 + b)], "x", 2)
    p.line([(26, 1), (26, 46)], "x", 2); p.line([(26, 1), (26, 46)], "z")
    p.poly([(26, 2), (14, 1 + w), (4, 3 - w), (0, 1 + w), (3, 6), (0, 12 - w), (6, 11 + w), (15, 13 - w), (26, 12)], "f"); p.line([(26, 2), (14, 1 + w), (4, 3 - w), (0, 1 + w)], "g"); p.line([(0, 12 - w), (6, 11 + w), (15, 13 - w), (26, 12)], "e")
    p.ball(14, 7, 3, 3, "bccd"); p.dot(14, 7, "f"); p.line([(8, 5), (8, 9)], "c"); p.line([(20, 5), (20, 9)], "c"); p.ball(26, 1, 2, 1.6, "cd")
    p.line([(22, 22 + b), (25, 24 + b)], "u", 3); p.dot(25, 24 + b, "r"); p.dot(26, 24 + b, "r")
    return outline(p.im)
sheet([banner(i) for i in range(4)], "banner")

def brute(step):
    p = Pen(46, 44); b = [0, 1, 0, 1][step]; sw = [0, 3, 0, -3][step]
    for sx, off in ((15, sw), (27, -sw)):
        up = max(0, off // 2) if off > 0 else 0
        p.shade([(sx, 32), (sx + 7, 32), (sx + 7 + off / 2, 41 - up), (sx + off / 2, 41 - up)], "5xy", sx, sx + 7)
        p.line([(sx - 1 + off / 2, 41 - up), (sx + 8 + off / 2, 41 - up)], "a", 2)
    p.shade([(9, 17 - b), (37, 17 - b), (38, 30 - b), (32, 36 - b), (14, 36 - b), (8, 30 - b)], "eeff", 8, 38)
    p.shade([(16, 18 - b), (31, 18 - b), (29, 35 - b), (18, 35 - b)], "xyz", 14, 32)
    for y in range(21, 34, 4): p.line([(17, y - b), (30, y - b)], "a"); p.dot(19, y - b, "c"); p.dot(27, y - b, "c")
    p.line([(10, 31 - b), (36, 31 - b)], "x", 3); p.ball(23, 31 - b, 3.4, 3.4, "abcd")
    for cx in (7, 39):
        p.ball(cx, 27 - b, 5, 6, "eff" if cx > 23 else "effg"); p.ball(cx, 32 - b, 4, 3.6, "xyz"); p.line([(cx - 4, 29 - b), (cx + 4, 29 - b)], "b", 1)
        p.ball(cx + (2 if cx < 23 else -2), 19 - b, 7, 5.5, "5uuvw"); p.line([(cx - 4, 22 - b), (cx + 5, 22 - b)], "b")
    p.ball(23, 13 - b, 7, 7, "5xy"); p.shade([(16, 12 - b), (17, 6 - b), (23, 3 - b), (29, 6 - b), (30, 12 - b)], "uuvw", 15, 31)
    p.line([(16, 12 - b), (30, 12 - b)], "b", 1); p.line([(23, 4 - b), (23, 16 - b)], "b", 1)
    for s in (-1, 1):
        h = [(23 + s * 6, 9 - b), (23 + s * 12, 9 - b), (23 + s * 16, 5 - b), (23 + s * 17, 0), (23 + s * 13, 3 - b), (23 + s * 10, 5 - b), (23 + s * 5, 5 - b)]
        p.poly(h, "v"); p.line(h[:4], "u"); p.line([h[3], h[4], h[5]], "w"); p.dot(23 + s * 9, 7 - b, "b"); p.dot(23 + s * 9, 8 - b, "b"); p.dot(23 + s * 9, 6 - b, "b")
    for x in (20, 25): p.line([(x, 14 - b), (x + 2, 14 - b)], "g"); p.dot(x + 1, 14 - b, "d")
    for x in (19, 21, 25, 27): p.dot(x, 18 - b, "w")
    return outline(p.im)
sheet([brute(i) for i in range(4)], "brute")

def khan(step, kneel=0):
    p = Pen(62, 66); b = [0, 1, 0, -1][step] + kneel; w = [0, 2, 3, 1][step]
    # плащ с рваным краем
    hem = [(6, 58), (10 + w, 64), (15, 59), (20 + w, 65), (26, 60), (31, 64), (37 + w, 60), (42, 65), (47 + w, 59), (52, 64), (56, 57)]
    p.shade([(17, 26 + b), (45, 26 + b), (53, 44)] + hem[::-1] + [(9, 44)], "5llm", 6, 56)
    for x in (14, 20, 43, 49): p.line([(23 + (x - 31) * 0.4 + 8, 32 + b), (x, 59)], "5" if x > 31 else "m")
    p.line([(7, 56), (16, 57), (26, 58), (37, 58), (47, 57), (55, 55)], "a")
    # доспех
    p.shade([(22, 26 + b), (40, 26 + b), (42, 52), (20, 52)], "lmmn", 19, 43)
    for y in range(30, 51, 4):
        p.line([(22, y + b), (40, y + b)], "l")
        for x in range(23, 40, 3): p.dot(x, y + 1 + b, "o" if x < 31 else "n")
    p.line([(31, 27 + b), (31, 52)], "b"); p.line([(30, 27 + b), (30, 52)], "c")
    p.line([(20, 42 + b), (42, 42 + b)], "a", 3); p.line([(20, 41 + b), (42, 41 + b)], "c"); p.ball(31, 42 + b, 4, 4, "abcd"); p.dot(31, 42 + b, "f"); p.dot(30, 42 + b, "g")
    # наплечники: головы хищников
    for s in (-1, 1):
        cx = 31 + s * 15
        p.ball(cx, 27 + b, 8, 6.5, "auuvw" if s < 0 else "5uuv")
        p.poly([(cx - s * 2, 21 + b), (cx + s * 9, 13 + b), (cx + s * 7, 24 + b)], "v"); p.line([(cx - s * 2, 21 + b), (cx + s * 9, 13 + b)], "w")
        p.line([(cx - 6, 31 + b), (cx + 6, 31 + b)], "c"); p.dot(cx + s * 2, 26 + b, "g"); p.dot(cx + s * 3, 26 + b, "d")
    # голова, корона, рога
    p.ball(31, 18 + b, 8, 8.5, "k5l"); p.poly([(25, 20 + b), (37, 20 + b), (35, 29 + b), (31, 32 + b), (27, 29 + b)], "5")
    p.line([(28, 23 + b), (29, 29 + b)], "u"); p.line([(34, 23 + b), (33, 29 + b)], "u"); p.line([(31, 24 + b), (31, 31 + b)], "v")
    for s in (-1, 1):
        h = [(31 + s * 7, 15 + b), (31 + s * 15, 16 + b), (31 + s * 22, 11 + b), (31 + s * 25, 3 + b), (31 + s * 22, -1 + b), (31 + s * 20, 6 + b), (31 + s * 14, 10 + b), (31 + s * 6, 9 + b)]
        p.poly(h, "v"); p.line(h[:4], "u", 1); p.line(h[4:], "w", 1)
        for k in (10, 14, 18): p.line([(31 + s * k, 10 + b - max(0, k - 13) // 2), (31 + s * k, 15 + b - max(0, k - 14) // 2)], "u")
        p.line([(31 + s * 8, 10 + b), (31 + s * 8, 15 + b)], "c")
    p.poly([(23, 14 + b), (23, 7 + b), (26, 10 + b), (28, 4 + b), (31, 8 + b), (34, 4 + b), (36, 10 + b), (39, 7 + b), (39, 14 + b)], "b")
    p.line([(23, 14 + b), (39, 14 + b)], "a"); p.line([(23, 12 + b), (36, 12 + b)], "c"); p.dot(28, 5 + b, "d"); p.dot(34, 5 + b, "d"); p.poly([(30, 10 + b), (32, 10 + b), (31, 12 + b)], "g")
    for x in (27, 33): p.line([(x, 19 + b), (x + 2, 18 + b if x > 31 else 20 + b)], "g"); p.dot(x + 1, 19 + b, "d")
    return outline(p.im)
sheet([khan(i) for i in range(4)] + [khan(0, 7)], "khan")

# ---------- Щитоносец, шаман, шайтан, волк ----------
def recolor(rows, **m): return ["".join(m.get("_" + c, c) for c in r) for r in rows]
GUARD = recolor(RAIDER, _e="5", _f="6", _g="7", _y=".", _z=".", _c="b"); GUARD[0] = ".........c.........."; GUARD[1] = ".........cc........."; GUARD[2] = ".........bb........."
walker(GUARD, "guard", legs("x", "y", "u"))
SHAMAN = recolor(ARCHER, _l="3", _m="8", _n="9", _y=".", _z=".")
SHAMAN[0] = "..w..w.......w..w..."; SHAMAN[1] = "..ww.w.......w.ww..."; SHAMAN[2] = "...wvw.888...wvw...."; SHAMAN[3] = "....vv88998.vv......"; SHAMAN[4] = ".....v889998v......."
SHAMAN[7] = ".....38bcccb8......."; SHAMAN[8] = ".....38ckckc8......."; SHAMAN[9] = "......3bcccb8......."
walker(SHAMAN, "shaman", legs("x", "y", "z"))
IMP = """
..w........w..
..vw......wv..
...vff..ffv...
...fgggggff...
..fgccggccgf..
..fgckggkcgf..
..efgggggggf..
..efwkwkwkge..
...effggffe...
....zyyyyz....
...zyzzzyyx...
..fyzzcczyyxf.
..fyzcddczyx..
...yzzcczyyx..
....yyyyyxx...
.....xxxxx....""".strip("\n").split("\n")
def imp(i):
    im = new(16, 20); im.paste(ascii_img(IMP, 16), (1, 0 if i % 2 else 1)); d = ImageDraw.Draw(im); o = [0, 2, 0, -1][i]
    for x, k in ((5, o), (9, -o)): d.line([(x, 16), (x + k, 18)], fill=PAL["f"], width=2)
    im.putpixel((13, 8 - i % 2), PAL["d"]); im.putpixel((12, 9 - i % 2), PAL["g"]); return outline(im)
sheet([imp(i) for i in range(4)], "imp")
def wolf(i):
    p = Pen(38, 25); b = [0, -1, 0, 1][i]; st = [0, 5, 1, -4][i]
    for x, k, c in ((11, -st, "5"), (26, st, "5"), (13, st, "6"), (28, -st, "6")): p.line([(x, 14 + b), (x + k / 2, 19), (x + k, 23)], c, 3)
    p.poly([(8, 9 + b), (2, 5 + b), (0, 8 + b), (3, 12 + b), (9, 14 + b)], "6"); p.line([(1, 7 + b), (6, 9 + b)], "u")
    p.shade([(7, 9 + b), (14, 7 + b), (24, 6 + b), (30, 9 + b), (29, 16 + b), (19, 17 + b), (9, 16 + b)], "56uu", 34, 4)
    p.line([(9, 8 + b), (16, 5 + b), (24, 4 + b), (28, 5 + b)], "v", 2)
    for x in (12, 16, 20, 24): p.dot(x, 4 + b + (x < 15) * 2, "w")
    p.poly([(25, 5 + b), (28, 1 + b), (30, 4 + b), (33, 5 + b), (37, 9 + b), (36, 12 + b), (30, 13 + b), (26, 11 + b)], "u"); p.poly([(27, 0 + b), (30, 4 + b), (27, 5 + b)], "6"); p.line([(31, 11 + b), (36, 11 + b)], "k"); p.dot(33, 12 + b, "w"); p.dot(35, 12 + b, "w"); p.dot(37, 9 + b, "k"); p.dot(32, 7 + b, "c"); p.dot(33, 7 + b, "d")
    return outline(p.im)
sheet([wolf(i) for i in range(4)], "wolf")

# ---------- Толпа: тени и костяные воины ----------
SHADE = """
.....lll......
...llmmmll....
..lmmmmmmml...
..lmmnnmmmml..
.lmmdnnmdmml..
.lmmddnmddml..
.lmmmnnmmmml..
.lmmmkkkmmmll.
.llmmkokmmmml.
lmlmmmmmmmlml.
l.lmmmmmmmml.l
..lmmnmmnmml..""".strip("\n").split("\n")
def shade(i):
    im = new(16, 19); im.paste(ascii_img(SHADE, 14), (1, [1, 0, 1, 2][i])); d = ImageDraw.Draw(im); t = [1, 0, 1, 2][i]
    for x, h in ((3, 4), (6, 6), (9, 5), (11, 3)):
        w = [0, 1, 0, -1][(i + x) % 4]; d.line([(x, 12 + t), (x + w, min(18, 12 + h))], fill=PAL["m"]); d.line([(x + 1, 12 + t), (x + 1 + w, min(17, 11 + h))], fill=PAL["l"])
    return outline(im)
sheet([shade(i) for i in range(4)], "shade")
BONES = """
......vwwww.........
.....vwwwwww........
.....wwwwwwww.......
.....wkkwwkkw.......
.....wkjwwkjw.......
.....vwwkkwwv.......
......wkwkww........
......vwwwwv........
........vu..........
....vuwwwwwwuv......
...vw.uvwvvu.wv.....
...w..wwwwww..w.....
..wv..uvwvvu..vw....
..w...wwwwww...w....
..w....uvvu....w....
.......bbbb.........
......avvvva........
......vv..vv........""".strip("\n").split("\n")
walker([""] * 5 + BONES, "bones", legs("v", "w", "w"))

# ---------- Боссы: Кокжал, матёрый волк, и Страж кургана ----------
def alpha(step, kneel=0):
    p = Pen(80, 54); b = [0, -2, 0, 1][step] + kneel; st = [0, 8, 1, -7][step] if not kneel else 0
    for x, k, tone in ((22, -st, "k5"), (52, st, "k5"), (27, st, "566"), (58, -st, "566")):
        p.shade([(x - 4, 28 + b), (x + 5, 28 + b), (x + 4 + k / 2, 41), (x + 3 + k, 51), (x - 3 + k, 51), (x - 2 + k / 2, 41)], tone, x - 5, x + 6)
        for c in (-2, 1, 4): p.dot(x + k + c, 51, "w")
    p.poly([(16, 20 + b), (6, 14 + b), (0, 19 + b), (2, 27 + b), (9, 31 + b), (18, 29 + b)], "6"); p.poly([(7, 17 + b), (2, 20 + b), (5, 26 + b), (12, 26 + b)], "7"); p.line([(1, 19 + b), (7, 17 + b)], "u")
    p.shade([(13, 20 + b), (25, 15 + b), (44, 11 + b), (60, 16 + b), (62, 29 + b), (50, 35 + b), (30, 33 + b), (17, 33 + b)], "567uu", 10, 70)
    # грива торчит иглами, на холке седая полоса (кок жал)
    for i in range(12):
        x = 22 + i * 3.3; h = 5 + (i * 7) % 4 + (4 if i > 6 else 0); y = 17 - i * 0.5 + b
        p.poly([(x - 3, y + 3), (x + 3, y + 3), (x - 3, y - h)], "u" if i % 2 else "7"); p.line([(x, y + 1), (x - 3, y - h)], "2" if i % 2 else "1")
    for x, y in ((24, 24), (29, 27), (34, 24), (40, 28)): p.line([(x, y + b), (x + 4, y + 2 + b)], "v")
    p.line([(33, 19 + b), (39, 27 + b)], "f"); p.line([(36, 18 + b), (42, 26 + b)], "f")
    # золотой ошейник степных царей
    p.shade([(52, 12 + b), (58, 11 + b), (62, 32 + b), (55, 34 + b)], "abcd", 50, 63)
    for y in (15, 20, 25, 30): p.dot(58 + (y - 15) // 6, y + b, "g")
    p.poly([(55, 11 + b), (57, 0 + b), (63, 8 + b)], "6"); p.poly([(60, 10 + b), (64, -1 + b), (69, 9 + b)], "7"); p.line([(64, 1 + b), (66, 8 + b)], "u")
    p.shade([(56, 11 + b), (66, 7 + b), (72, 11 + b), (79, 17 + b), (78, 21 + b), (66, 23 + b), (58, 26 + b)], "67uv", 54, 82)
    p.poly([(62, 24 + b), (76, 23 + b), (72, 28 + b), (63, 29 + b)], "6"); p.poly([(64, 22 + b), (77, 21 + b), (75, 24 + b), (64, 25 + b)], "e")
    for x in (66, 70, 74, 76): p.line([(x, 21 + b), (x, 23 + b)], "w")
    for x in (67, 71): p.dot(x, 25 + b, "w")
    p.poly([(77, 16 + b), (79, 17 + b), (78, 19 + b)], "k"); p.line([(66, 13 + b), (70, 14 + b)], "k"); p.line([(66, 14 + b), (69, 15 + b)], "2"); p.dot(68, 14 + b, "w"); p.dot(67, 15 + b, "1")
    return outline(p.im)
sheet([alpha(i) for i in range(4)] + [alpha(0, 6)], "alpha")

def stone(step, kneel=0):
    p = Pen(64, 70); b = [0, 1, 0, 1][step] + kneel; w = [0, 3, 0, -3][step] if not kneel else 0
    for x, o in ((18, w), (36, -w)):
        up = max(0, o); p.shade([(x, 52), (x + 11, 52), (x + 12, 66 - up), (x - 1, 66 - up)], "56uv", x - 2, x + 13); p.line([(x, 61 - up), (x + 10, 61 - up)], "5")
    p.shade([(13, 22 + b), (51, 22 + b), (54, 40 + b), (47, 57), (17, 57), (10, 40 + b)], "56uuv", 8, 56)
    for q in ([(20, 28 + b), (25, 34 + b), (23, 41 + b)], [(44, 45 + b), (40, 50 + b), (42, 55)], [(48, 28 + b), (44, 32 + b)]): p.line(q, "5"); p.line([(x + 1, y) for x, y in q], "v")
    # светящиеся руны на груди и пояс
    spiral(p.d, 26, 36 + b, 5, 0, 1, "j"); spiral(p.d, 38, 36 + b, 5, math.pi, -1, "j"); p.line([(32, 28 + b), (32, 46 + b)], "i"); p.dot(32, 36 + b, "w"); p.line([(29, 31 + b), (35, 31 + b)], "j")
    p.line([(15, 49 + b), (49, 49 + b)], "a", 3); p.line([(15, 48 + b), (49, 48 + b)], "c"); p.ball(32, 49 + b, 4, 3.5, "abcd")
    for s in (-1, 1):
        cx = 32 + s * 23; y = 26 + b
        p.ball(cx, y, 8.5, 8, "6uuvw" if s < 0 else "56uv"); p.shade([(cx - 5, y + 5), (cx + 5, y + 5), (cx + 6, y + 19), (cx - 6, y + 19)], "56uv", cx - 7, cx + 8); p.ball(cx, y + 23, 7.5, 6.5, "56uvw" if s < 0 else "56uv")
        for k in (-3, 0, 3): p.line([(cx + k, y + 24), (cx + k, y + 28)], "5")
        p.line([(cx - 5, y - 6), (cx + 2, y - 7)], "9"); p.dot(cx - 3, y - 5, "8"); p.dot(cx + 3, y - 6, "0"); p.dot(cx, y - 7, "0")
    # голова балбала: брови, нос, усы, шлем с бронзой
    p.shade([(20, 7 + b), (24, 2 + b), (40, 2 + b), (44, 7 + b), (45, 22 + b), (39, 29 + b), (25, 29 + b), (19, 22 + b)], "56uuv", 17, 47)
    p.line([(20, 8 + b), (44, 8 + b)], "a", 2); p.line([(20, 7 + b), (42, 7 + b)], "c"); p.ball(32, 5 + b, 3, 3, "abcd")
    p.line([(23, 13 + b), (30, 14 + b)], "5", 2); p.line([(41, 13 + b), (34, 14 + b)], "5", 2)
    for x in (24, 36): p.line([(x, 16 + b), (x + 4, 16 + b)], "j", 2); p.line([(x + 1, 16 + b), (x + 3, 16 + b)], "w")
    p.line([(32, 14 + b), (32, 21 + b)], "v", 2); p.line([(31, 21 + b), (34, 21 + b)], "5"); p.line([(25, 24 + b), (31, 23 + b)], "5"); p.line([(39, 24 + b), (33, 23 + b)], "5"); p.line([(29, 26 + b), (35, 26 + b)], "k")
    p.line([(21, 3 + b), (25, 1 + b)], "9"); p.dot(27, 1 + b, "0"); p.dot(22, 5 + b, "8")
    return outline(p.im)

# ---------- Боссы второго акта: змей Айдахар, Албасты и одноглазый дэв ----------
def tube(p, pts, r0, r1, tones, belly=None):
    """Чешуйчатое тело: шары вдоль ломаной, от толстого к тонкому."""
    n = 60
    for i in range(n + 1):
        k = i / n * (len(pts) - 1); a = min(int(k), len(pts) - 2); f = k - a; f = f * f * (3 - 2 * f)
        x = pts[a][0] + (pts[a + 1][0] - pts[a][0]) * f; y = pts[a][1] + (pts[a + 1][1] - pts[a][1]) * f; r = r0 + (r1 - r0) * i / n
        p.ball(x, y, r, r, tones)
        if belly and i % 3 == 0: p.line([(x - r * 0.1, y + r * 0.45), (x + r * 0.5, y + r * 0.6)], belly)
        if i % 5 == 2: p.dot(x - r * 0.3, y - r * 0.4, tones[-1]); p.dot(x + r * 0.2, y - r * 0.1, tones[0])

def lit(p, pts, tones, a, b): p.shade(pts, tones, min(a, b), max(a, b))

def aidahar(step, kneel=0):
    p = Pen(84, 72); s = [0, 2, 0, -2][step]; b = [0, 1, 0, -1][step] + kneel; h = kneel * 2
    tube(p, [(4, 58 - s), (16, 65), (34, 62 + s / 2), (52, 66), (68, 60 + s / 2), (74, 51)], 2, 8, "hhij", "0")       # хвост и нижнее кольцо
    tube(p, [(74, 51), (62, 43 + s / 2), (40, 46), (22, 50), (16, 40 + s / 2)], 8.5, 9, "hhij", "0")                        # среднее кольцо
    tube(p, [(16, 41), (22, 30 + b), (36, 28 + b), (46, 20 + b + h / 2), (56, 14 + b + h)], 9, 7, "hiij", "9")              # шея
    for i, (x, y) in enumerate([(12, 32), (18, 22), (28, 18), (38, 14), (47, 6)]):                                          # гребень
        y += b + (h / 2 if i > 2 else 0); p.poly([(x - 2, y + 7), (x + 5, y + 6), (x - 3, y - 3)], "b"); p.line([(x - 3, y - 3), (x + 3, y + 5)], "c")
    y = 12 + b + h
    lit(p, [(48, y - 5), (60, y - 9), (70, y - 4), (82, y + 2), (82, y + 5), (68, y + 7), (54, y + 9), (48, y + 5)], "hijj", 84, 44)  # голова
    p.poly([(56, y + 8), (80, y + 6), (76, y + 11), (60, y + 13)], "h"); p.poly([(60, y + 6), (80, y + 5), (77, y + 8), (62, y + 9)], "e")
    for x in (63, 67, 71, 75, 79): p.line([(x, y + 6), (x, y + 8)], "w")
    for x in (66, 73): p.dot(x, y + 9, "w")
    for q in ([(52, y - 4), (44, y - 9), (34, y - 9), (28, y - 13)], [(57, y - 7), (50, y - 14), (42, y - 15), (38, y - 19)]):                    # рога
        p.line(q, "v", 3); p.line([(a, c - 1) for a, c in q], "w")
    p.line([(62, y - 3), (68, y - 1)], "k", 2); p.line([(63, y - 2), (67, y - 1)], "c"); p.dot(66, y - 1, "g"); p.dot(80, y + 1, "k"); p.line([(58, y - 6), (68, y - 4)], "j")
    p.line([(56, y + 12), (52, y + 18 + s), (55, y + 24)], "0"); p.line([(61, y + 13), (60, y + 19), (63, y + 23 + s)], "0")                 # борода
    lit(p, [(26, 21 + b), (31, 20 + b), (36, 37 + b), (30, 38 + b)], "abcd", 38, 24)                                                         # золотое ожерелье
    for k in (24, 29, 34): p.dot(29 + (k - 24) // 4, k + b, "g")
    return outline(p.im)
sheet([aidahar(i) for i in range(4)] + [aidahar(0, 9)], "aidahar")

def albasty(step, kneel=0):
    p = Pen(60, 72); b = [0, 1, 0, -1][step] + kneel; w = [0, 2, 0, -2][step]
    # волосы до земли: медно-золотые пряди
    for i, x in enumerate(range(6, 56, 4)):
        top = 16 + abs(x - 30) // 4 + b; end = 62 + (i * 5) % 8
        p.poly([(24 + (x - 30) * 0.35, top), (32 + (x - 30) * 0.35, top), (x + 4 + w * (i % 2), end), (x - 1 + w * (i % 2), end)], "ab"[i % 2]); p.line([(28 + (x - 30) * 0.35, top + 4), (x + 1 + w * (i % 2), end - 3)], "c" if i % 3 else "b")
    # рваное платье и тёмный пояс
    lit(p, [(21, 30 + b), (39, 30 + b), (42, 48), (46, 66), (40, 63), (36, 69), (30, 64), (25, 69), (20, 63), (14, 66), (18, 48)], "KLMm", 50, 10)
    for x0, x1 in ((24, 19), (30, 30), (36, 41)): p.line([(x0, 46), (x1, 62)], "K")
    p.line([(19, 44 + b / 2), (41, 44 + b / 2)], "a", 2); p.dot(30, 44 + b / 2, "g"); p.dot(26, 44 + b / 2, "c"); p.dot(34, 44 + b / 2, "c")
    # руки с медными когтями
    for s in (-1, 1):
        r = 0 if not kneel else 6
        q = [(30 + s * 9, 32 + b), (30 + s * 17, 38 + b + r), (30 + s * 21, 30 + b + r + w * s)]
        p.line(q, "v", 4); p.line(q, "w", 2); hx, hy = q[2]
        for k in (-4, -1, 2, 5): p.line([(hx + k * 0.5, hy), (hx + s * 2 + k * 0.9, hy - 6)], "a"); p.dot(hx + s * 2 + k * 0.9, hy - 6, "c"); p.dot(hx + s + k * 0.9, hy - 7, "c")
    # лицо в тени волос
    p.ball(30, 20 + b, 8, 9.5, "uvww"); p.poly([(21, 20 + b), (22, 10 + b), (30, 7 + b), (38, 10 + b), (39, 20 + b), (36, 14 + b), (30, 12 + b), (24, 14 + b)], "b")
    p.line([(22, 11 + b), (30, 8 + b), (37, 11 + b)], "d"); p.line([(22, 14 + b), (20, 30 + b)], "c", 2); p.line([(38, 14 + b), (40, 30 + b)], "b", 2)
    for x in (25, 32): p.line([(x, 20 + b), (x + 3, 20 + b)], "k", 2); p.dot(x + 1 + (x > 30), 20 + b, "g")
    p.line([(27, 26 + b), (33, 26 + b)], "e"); p.dot(28, 27 + b, "w"); p.dot(32, 27 + b, "w"); p.dot(30, 23 + b, "u")
    p.line([(23, 12 + b), (37, 12 + b)], "i"); p.dot(30, 13 + b, "j"); p.dot(26, 13 + b, "c"); p.dot(34, 13 + b, "c")
    return outline(p.im)
sheet([albasty(i) for i in range(4)] + [albasty(0, 7)], "albasty")

def dev(step, kneel=0):
    p = Pen(68, 74); b = [0, 1, 0, 1][step] + kneel; w = [0, 3, 0, -3][step] if not kneel else 0
    for x, o in ((20, w), (37, -w)):
        up = max(0, o); lit(p, [(x, 52), (x + 12, 52), (x + 13, 69 - up), (x - 2, 69 - up)], "NOPq", x + 14, x - 4); p.line([(x - 2, 69 - up), (x + 13, 69 - up)], "k", 2); p.line([(x - 1, 62 - up), (x + 12, 62 - up)], "b")
    lit(p, [(12, 24 + b), (56, 24 + b), (59, 42 + b), (50, 58), (18, 58), (9, 42 + b)], "OPqqr", 62, 4)                         # торс
    p.line([(22, 33 + b), (32, 35 + b)], "P"); p.line([(36, 35 + b), (46, 33 + b)], "O"); p.line([(34, 28 + b), (34, 40 + b)], "P")
    lit(p, [(22, 36 + b), (46, 36 + b), (50, 64), (18, 64)], "xyz", 52, 16)                                                      # фартук кузнеца
    p.line([(22, 36 + b), (16, 25 + b)], "y", 2); p.line([(46, 36 + b), (52, 25 + b)], "x", 2); p.line([(17, 48 + b), (51, 48 + b)], "a", 3); p.ball(34, 49 + b, 4.5, 4, "abcd")
    for x, y in ((26, 56), (40, 59), (31, 61)): p.dot(x, y, "g"); p.dot(x + 1, y, "c")
    for s in (-1, 1):
        cx = 34 + s * 24; y = 29 + b
        p.ball(cx, y, 8.5, 8, "OPqr" if s < 0 else "NOPq"); lit(p, [(cx - 5, y + 5), (cx + 5, y + 5), (cx + 6, y + 18), (cx - 6, y + 18)], "NOPq", cx + 8, cx - 7); p.line([(cx - 6, y + 14), (cx + 6, y + 14)], "b", 3); p.line([(cx - 6, y + 13), (cx + 4, y + 13)], "c"); p.ball(cx, y + 23, 7, 6, "OPqr" if s < 0 else "NOPq")
        p.line([(cx - 4, y - 7), (cx + 3, y - 7)], "b"); p.poly([(cx - 2, y - 7), (cx + s * 3, y - 14), (cx + 3, y - 7)], "v")
    lit(p, [(20, 12 + b), (24, 5 + b), (44, 5 + b), (48, 12 + b), (47, 25 + b), (41, 32 + b), (27, 32 + b), (21, 25 + b)], "OPqqr", 52, 14)       # голова
    for s in (-1, 1):
        q = [(34 + s * 11, 9 + b), (34 + s * 19, 7 + b), (34 + s * 21, -1 + b), (34 + s * 16, 3 + b), (34 + s * 9, 4 + b)]; p.poly(q, "v"); p.line(q[:3], "u"); p.line(q[2:], "w"); p.line([(34 + s * 13, 4 + b), (34 + s * 13, 9 + b)], "c")
    p.line([(25, 11 + b), (43, 11 + b)], "O", 3); p.ball(34, 17 + b, 7, 5.5, "vwww"); p.ball(34, 17 + b, 3.6, 4, "fgcc"); p.dot(34, 17 + b, "k"); p.line([(34, 15 + b), (34, 19 + b)], "k"); p.d.arc([26, 10 + b, 42, 24 + b], 180, 360, fill=PAL["N"], width=2)
    p.line([(27, 26 + b), (41, 26 + b)], "k", 2); p.poly([(28, 27 + b), (31, 27 + b), (29, 21 + b)], "w"); p.poly([(37, 27 + b), (40, 27 + b), (39, 21 + b)], "w"); p.line([(31, 23 + b), (37, 23 + b)], "O")
    p.poly([(26, 29 + b), (42, 29 + b), (38, 38 + b), (34, 41 + b), (30, 38 + b)], "x"); p.line([(30, 31 + b), (32, 37 + b)], "y"); p.line([(37, 31 + b), (36, 37 + b)], "y"); p.dot(34, 38 + b, "c")
    return outline(p.im)
sheet([dev(i) for i in range(4)] + [dev(0, 7)], "dev")

# Боссы третьего акта: железноухий Шойынкулак, тень героя и Жалмауыз Кемпир
def iron(step, kneel=0):
    p = Pen(72, 74); b = [0, 1, 0, 1][step] + kneel; w = [0, 3, 0, -3][step] if not kneel else 0
    for x, o in ((22, w), (39, -w)):
        up = max(0, o); lit(p, [(x, 52), (x + 12, 52), (x + 13, 69 - up), (x - 2, 69 - up)], "QRSu", x - 4, x + 14); p.line([(x - 1, 60 - up), (x + 12, 60 - up)], "Q"); p.dot(x + 2, 64 - up, "v"); p.dot(x + 9, 64 - up, "u")
    lit(p, [(14, 25 + b), (58, 25 + b), (60, 42 + b), (52, 58), (20, 58), (12, 42 + b)], "QRSSuv", 8, 64)              # панцирь
    for x in (24, 36, 48): p.line([(x, 27 + b), (x, 56)], "Q"); p.line([(x + 1, 27 + b), (x + 1, 56)], "u")
    for y in (31, 39):
        for x in (18, 30, 42, 54): p.dot(x, y + b, "w"); p.dot(x + 1, y + 1 + b, "Q")
    p.line([(13, 49 + b), (59, 49 + b)], "e", 4); p.line([(13, 47 + b), (59, 47 + b)], "f"); p.ball(36, 49 + b, 4.5, 4, "abcd")
    for q in ([(28, 34 + b), (31, 37 + b), (29, 42 + b)], [(46, 33 + b), (44, 40 + b), (47, 44 + b)]): p.line(q, "g"); p.dot(*q[1], "c")   # трещины с жаром
    for s in (-1, 1):
        cx = 36 + s * 25; y = 30 + b
        p.ball(cx, y, 9, 8, "RSuvw" if s < 0 else "QRSu"); lit(p, [(cx - 5, y + 5), (cx + 5, y + 5), (cx + 6, y + 18), (cx - 6, y + 18)], "QRSu", cx - 7, cx + 8); p.line([(cx - 6, y + 12), (cx + 6, y + 12)], "a", 2); p.ball(cx, y + 23, 7, 6, "RSuv" if s < 0 else "QRSu")
        for k in (-4, 1): p.poly([(cx + k, y - 6), (cx + k + 2, y - 13), (cx + k + 4, y - 6)], "v")
    lit(p, [(25, 10 + b), (29, 5 + b), (43, 5 + b), (47, 10 + b), (46, 26 + b), (41, 32 + b), (31, 32 + b), (26, 26 + b)], "qqryz", 20, 52)  # лицо
    for s in (-1, 1):                                                                                                                     # чугунные уши
        lit(p, [(36 + s * 11, 9 + b), (36 + s * 26, 2 + b), (36 + s * 28, 12 + b), (36 + s * 22, 22 + b), (36 + s * 11, 22 + b)], "QRSu", 6, 66); p.line([(36 + s * 14, 12 + b), (36 + s * 23, 8 + b), (36 + s * 22, 15 + b), (36 + s * 15, 18 + b)], "Q", 2); p.line([(36 + s * 11, 9 + b), (36 + s * 26, 2 + b)], "v"); p.dot(36 + s * 25, 18 + b, "c"); p.dot(36 + s * 25, 20 + b, "b")
    lit(p, [(24, 12 + b), (27, 4 + b), (36, 1 + b), (45, 4 + b), (48, 12 + b)], "RSuv", 20, 50); p.line([(24, 12 + b), (48, 12 + b)], "b", 2); p.poly([(34, 2 + b), (36, -4 + b), (38, 2 + b)], "g")
    for x in (29, 38): p.line([(x, 17 + b), (x + 4, 17 + b)], "k", 2); p.dot(x + 2, 17 + b, "c")
    p.line([(29, 14 + b), (33, 15 + b)], "x"); p.line([(43, 14 + b), (39, 15 + b)], "x"); p.line([(36, 17 + b), (36, 22 + b)], "q", 2)
    p.poly([(29, 24 + b), (43, 24 + b), (42, 34 + b), (36, 39 + b), (30, 34 + b)], "x"); p.line([(33, 25 + b), (39, 25 + b)], "e")
    for x in (32, 36, 40): p.line([(x, 28 + b), (x, 34 + b)], "y")
    return outline(p.im)
sheet([iron(i) for i in range(4)] + [iron(0, 7)], "iron")

def epx(im):
    """Удвоение пикселей со сглаженными ступеньками, без новых цветов."""
    g = lambda x, y: im.getpixel((min(max(x, 0), im.width - 1), min(max(y, 0), im.height - 1))); r = new(im.width * 2, im.height * 2)
    for y in range(im.height):
        for x in range(im.width):
            P, A, B, C, D = g(x, y), g(x, y - 1), g(x + 1, y), g(x - 1, y), g(x, y + 1); q = [P] * 4
            if C == A and C != D and A != B: q[0] = A
            if A == B and A != C and B != D: q[1] = B
            if D == C and D != B and C != A: q[2] = C
            if B == D and B != A and D != C: q[3] = D
            for i in range(4): r.putpixel((x * 2 + i % 2, y * 2 + i // 2), q[i])
    return r
def shadow(src, name):
    """Тень героя: его же фигура вдвое крупнее, из ночи, с горящими глазами и короной теней."""
    ims = []; sh = Image.open(f"{OUT}/{src}.png").convert("RGBA"); w, h = sh.width // 4, sh.height // 2
    for f, drop in ((0, 0), (1, 0), (2, 0), (3, 0), (0, 5)):
        big = epx(sh.crop((f * w, 0, f * w + w, h))); o = new(big.width + 8, big.height + 12); eyes = []
        for y in range(big.height):
            for x in range(big.width):
                p = big.getpixel((x, y))
                if p[3]:
                    l = (p[0] * 0.3 + p[1] * 0.6 + p[2] * 0.1) / 255 + (bay(x, y) - 0.5) * 0.14 - y / big.height * 0.12
                    yy = y + 12 + drop
                    if p == PAL["k"]: o.putpixel((x + 4, min(yy, o.height - 1)), PAL["k"])
                    elif yy < o.height: o.putpixel((x + 4, yy), PAL["T" if l < 0.16 else "l" if l < 0.34 else "V" if l < 0.55 else "m" if l < 0.8 else "n"])
        d = ImageDraw.Draw(o); cx = o.width // 2; top = o.getbbox()[1]; ey = 12 + drop + int(big.height * (0.31 if src != "hero_batyr" else 0.33))
        for x in (cx - 6, cx + 2): d.rectangle([x, ey, x + 3, ey + 1], fill=PAL["g"]); d.point((x + 1, ey), fill=PAL["d"])
        for x, k in ((cx - 9, 6), (cx - 4, 9), (cx + 1, 11), (cx + 6, 9), (cx + 11, 6)): d.polygon([(x - 2, top + 5), (x + 2, top + 5), (x, top + 5 - k)], fill=PAL["n"]); d.point((x, top + 5 - k), fill=PAL["o"])
        o = outline(o, pad=0); rim = o.copy()   # светящийся край, чтобы тень читалась на тёмной земле
        for y in range(o.height):
            for x in range(o.width):
                if not o.getpixel((x, y))[3] and any(0 <= x + a < o.width and 0 <= y + b < o.height and o.getpixel((x + a, y + b))[3] for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))): rim.putpixel((x, y), PAL["o"])
        ims.append(rim)
    sheet(ims, name)
for src, name in (("hero", "bow"), ("hero_aisulu", "knives"), ("hero_baksy", "staff"), ("hero_batyr", "mace"), ("hero_otshy", "pot"), ("hero_barys", "claws"), ("hero_kobyz", "kobyz"), ("hero_tomiris", "lance")): shadow(src, "shadow_" + name)

def kempir(step, kneel=0, heads=7):
    p = Pen(100, 86); b = [0, 1, 0, -1][step] + kneel; w = [0, 1, 0, -1][step]
    hem = [(14, 78), (20 + w, 84), (27, 79), (34 + w, 85), (42, 80), (50, 84), (58 + w, 80), (66, 85), (73 + w, 79), (80, 84), (86, 77)]
    lit(p, [(34, 38 + b), (66, 38 + b), (78, 56)] + hem[::-1] + [(22, 56)], "TWXYe", 90, 8)                                        # лохмотья
    for x0, x1 in ((34, 24), (42, 38), (58, 62), (66, 76)): p.line([(x0, 60), (x1, 78)], "W")
    glow = {7: "efg", 4: "fgbc", 1: "gbcdw"}[heads]                                                                                # солнце в животе
    p.ball(50, 58 + b / 2, 13, 12, glow[::-1]); p.d.ellipse([36, 45 + b / 2, 64, 71 + b / 2], outline=PAL["k"])
    for i in range(12): a = i / 12 * math.tau; p.line([(50 + math.cos(a) * 9, 58 + b / 2 + math.sin(a) * 8), (50 + math.cos(a) * 12, 58 + b / 2 + math.sin(a) * 11)], "a" if heads > 1 else "g")
    for s in (-1, 1):
        for k in range(3): p.line([(50, 46 + k * 8 + b / 2), (50 + s * 9, 47 + k * 8 + b / 2), (50 + s * 14, 52 + k * 8 + b / 2)], "v"); p.dot(50 + s * 9, 46 + k * 8 + b / 2, "w")
        q = [(50 + s * 17, 42 + b), (50 + s * 33, 52 + b), (50 + s * 41, 42 + b + w * s)]; p.line(q, "9", 5); p.line(q, "0", 2); hx, hy = q[2]        # руки
        for k in (-5, -1, 3): p.poly([(hx + k - 1, hy), (hx + k + 2, hy), (hx + k * 1.7 + s * 2, hy - 11)], "v"); p.dot(hx + k * 1.7 + s * 2, hy - 11, "w")
    def head(x, y, r, big=0):
        p.ball(x, y, r, r * 1.1, "8990" if not big else "89900"); p.poly([(x - r, y), (x - r - 1, y - r), (x, y - r * 1.7), (x + r + 1, y - r), (x + r, y), (x + r * 0.5, y - r * 0.7), (x - r * 0.5, y - r * 0.7)], "u"); p.line([(x - r - 1, y - r), (x - r, y + r)], "v"); p.line([(x + r + 1, y - r), (x + r, y + r)], "6"); p.line([(x - 2, y - r * 1.4), (x - r * 0.6, y - r * 0.8)], "v")
        e = 2 if big else 1
        for s in (-1, 1): p.line([(x + s * r * 0.45 - e / 2, y - 1), (x + s * r * 0.45 + e / 2, y - 1)], "c", 1 + big); p.dot(x + s * r * 0.45, y - 1, "g")
        p.line([(x, y), (x + 1, y + r * 0.35)], "8", 1 + big); p.line([(x - r * 0.55, y + r * 0.6), (x + r * 0.55, y + r * 0.6)], "k", 1 + big); p.dot(x - r * 0.3, y + r * 0.6, "w"); p.dot(x + r * 0.4, y + r * 0.6, "w")
    side = [(-1, 14, 30, 5.5), (1, 14, 30, 5.5), (-1, 26, 22, 5), (1, 26, 22, 5), (-1, 38, 32, 4.6), (1, 38, 32, 4.6)]
    for i, (s, dx, y, r) in enumerate(side[::-1]):
        i = 5 - i; x = 50 + s * dx; y += b + (w if i % 2 else -w)
        if i < heads - 1: p.line([(50 + s * 8, 42 + b), (50 + s * dx * 0.7, y + 12), (x, y + 3)], "8", 4); p.line([(50 + s * 8, 41 + b), (50 + s * dx * 0.7 - 1, y + 11), (x - 1, y + 3)], "9"); head(x, y, r)
        else: p.line([(50 + s * 8, 42 + b), (50 + s * dx * 0.55, 38 + b), (50 + s * dx * 0.7, 46 + b)], "8", 4); p.dot(50 + s * dx * 0.7, 47 + b, "g"); p.dot(50 + s * dx * 0.7, 48 + b, "f")                              # погасшая шея
    p.line([(50, 42 + b), (50, 28 + b)], "9", 9); head(50, 20 + b, 10, 1); p.line([(41, 11 + b), (59, 11 + b)], "b", 2)
    for x, k in ((42, 4), (46, 7), (50, 9), (54, 7), (58, 4)): p.line([(x, 10 + b), (x, 10 + b - k)], "c"); p.dot(x, 10 + b - k, "g")
    for x in (40, 45, 50, 55, 60): p.dot(x, 42 + b + abs(x - 50) / -4, "w"); p.dot(x + 2, 43 + b + abs(x - 50) / -4, "v")
    return outline(p.im)
for name, n in (("kempir", 7), ("kempir_2", 4), ("kempir_3", 1)): sheet([kempir(i, 0, n) for i in range(4)] + [kempir(0, 6, n)], name)

IRONCLAD = recolor(RAIDER, _e="Q", _f="S", _g="v", _y=".", _z=".", _c="v", _b="u", _5="Q"); IRONCLAD[0] = "........vvv........."; IRONCLAD[1] = ".......uvvvu........"; IRONCLAD[2] = "......uuvvvvu......."
walker(IRONCLAD, "ironclad", legs("Q", "R", "u"))
def moth(i):
    p = Pen(18, 14); u = [0, 3, 6, 3][i]
    for s in (-1, 1):
        p.poly([(9, 7), (9 + s * 8, 1 + u), (9 + s * 7, 7 + u // 2), (9 + s * 3, 9)], "V"); p.line([(9, 7), (9 + s * 8, 1 + u)], "n"); p.dot(9 + s * 5, 5 + u // 2, "c"); p.poly([(9, 8), (9 + s * 5, 10), (9 + s * 2, 12)], "l")
    p.line([(9, 5), (9, 11)], "v", 2); p.dot(8, 4, "g"); p.dot(10, 4, "g"); p.dot(7, 2, "v"); p.dot(11, 2, "v")
    return outline(p.im)
sheet([moth(i) for i in range(4)], "moth")

# Змея и морок: мелкие враги второго акта
def viper(i):
    p = Pen(26, 24); s = [0, 1, 0, -1][i]
    tube(p, [(2, 19 - s), (8, 21), (15, 19 + s), (21, 21), (22, 17)], 1, 3, "89j", "0"); tube(p, [(22, 17), (14, 15), (9, 13), (12, 8 + s / 2), (17, 5)], 3, 2.6, "89j", "0")
    p.poly([(13, 1), (19, 1), (25, 5), (24, 7), (17, 9), (13, 7)], "9"); p.line([(14, 1), (19, 1), (24, 5)], "j"); p.dot(20, 4, "c"); p.dot(21, 4, "k"); p.poly([(11, 3), (14, 1), (14, 9), (11, 7)], "0"); p.line([(19, 8), (19, 9)], "w"); p.dot(25, 7 + i % 2, "g")
    return outline(p.im)
sheet([viper(i) for i in range(4)], "viper")
def mirage(i):
    p = Pen(24, 28); s = [0, 1, 0, -1][i]
    for x, h in ((5, 24), (9, 27), (13, 25), (17, 27), (20, 23)): p.line([(x, 17), (x + (s if x % 4 == 1 else -s), h)], "K" if x % 2 else "M", 2)
    lit(p, [(7, 11), (17, 11), (21, 21), (12, 24), (3, 21)], "KLMm", 24, 0); p.ball(12, 7, 6, 6.5, "KLMn"); p.ball(12, 8, 4, 4.6, "uvww")
    p.dot(10, 7, "k"); p.dot(14, 7, "k"); p.dot(10, 8, "k"); p.dot(14, 8, "k"); p.line([(11, 11), (13, 11)], "e")
    for q in ([(6, 13), (1, 16 + s), (0, 12 + s)], [(18, 13), (23, 16 - s), (23, 11 - s)]): p.line(q, "v"); p.dot(*q[2], "w")
    return outline(p.im)
sheet([mirage(i) for i in range(4)], "mirage")

# ---------- Оружие: рисуется остриём вправо ----------
def save(im, n): im.save(f"{OUT}/{n}.png")
save(outline(ascii_img(["...bc.......", ".....zz.....", "......zy....", ".......zy...", "........zy..", "........zz..", "........cb..", "........cb..", "........zz..", "........zy..", ".......zy...", "......zy....", ".....zz.....", "...bc......."])), "bow")
save(outline(ascii_img(["................ww", ".............wwwv.", "..c.......vvwwvv..", "yzcbvvvvvwwwvvu...", "yybcuuvvvvvuu.....", "..c..............."])), "saber")
g = Pen(52, 15); g.line([(0, 7), (36, 7)], "z", 2); g.line([(0, 8), (36, 8)], "y")
for x in (4, 14, 24): g.line([(x, 6), (x, 9)], "c")
g.poly([(34, 7), (38, 2), (46, 1), (51, 6), (44, 9), (36, 10)], "o"); g.poly([(36, 8), (44, 8), (50, 6), (44, 10), (36, 11)], "n"); g.line([(38, 2), (46, 1), (51, 6)], "w"); g.poly([(33, 5), (36, 5), (36, 11), (33, 11)], "b"); g.line([(35, 11), (34, 14)], "g", 2)
save(outline(g.im), "glaive")
p = Pen(40, 19); p.line([(0, 9), (28, 9)], "z", 3); p.line([(0, 10), (28, 10)], "x")
for x in (5, 13): p.line([(x, 8), (x, 10)], "c")
p.shade([(25, 1), (38, 0), (39, 18), (25, 17)], "6uuv", 42, 22); p.line([(25, 1), (25, 17)], "a", 2); p.line([(31, 1), (31, 17)], "b"); p.line([(37, 2), (37, 16)], "g"); p.line([(38, 4), (38, 14)], "c")
save(outline(p.im), "hammer")
save(outline(ascii_img(["............c..", "gw..........cc.", "wgzzzzzzzzzzcdd", "gw..........cc.", "............c.."])), "arrow")
p = Pen(15, 21); p.shade([(1, 2), (7, 0), (13, 2), (14, 12), (7, 20), (0, 12)], "efff", 14, 0); p.line([(1, 2), (7, 0), (13, 2), (14, 12), (7, 20), (0, 12), (1, 2)], "b"); p.line([(7, 2), (7, 18)], "a"); p.line([(2, 9), (12, 9)], "a"); p.ball(7, 9, 3, 3, "abcd")
save(outline(p.im), "shield")
save(outline(ascii_img(["..............vw..", "..............vvw.", "zyzzzzzzzzzzzzcvww", "..............vvw.", "..............vw.."])), "spear")
p = Pen(15, 15); p.ball(7, 7, 7, 7, "yzrr"); p.d.ellipse([0, 0, 14, 14], outline=PAL["a"]); p.line([(7, 3), (7, 11)], "f"); p.line([(3, 7), (11, 7)], "f"); p.dot(7, 7, "c")
save(outline(p.im), "drum")
save(outline(ascii_img(["..bcc...", ".b...c..", "......c.", "......c.", "bcccccd.", "......c.", "......c.", ".b...c..", "..bcc..."])), "hookhead")

# ---------- Оружие героев ----------
save(outline(ascii_img(["..cd.......", "...zc......", "....zy.....", ".....zy....", "......zy...", "......qzy..", ".......zy..", ".......cb..", ".......cbf.", ".......cb..", ".......zy..", "......qzy..", "......zy...", ".....zy....", "....zy.....", "...zc......", "..cd......."])), "w_bow")
save(outline(ascii_img(["...c........", "...cvvvww...", "yzzbwwwwwww.", "yyzbuuvvvw..", "...b........"])), "w_knife")
save(outline(ascii_img(["..............oo...", "............bnddo..", "zyzzcyzzzcyzbndddn.", "yyyybyyyybyybnddo..", "...f..f.....bmnn...", "...g..f............"]).crop((0, 0, 19, 6))), "w_staff")
save(outline(ascii_img(["............w.w..", "...........vwwvv.", "..........vwwwwuv", "yzcbzyzzybcwwvvuu", "yycbyyyyybcvvuu5u", "..........uvuu55v", "...........uuu5u.", "............v.v.."])), "w_mace")
save(outline(ascii_img(["...g.d...", "..gdgcg..", "...fcf...", "..bcccb..", ".yrcfcqy.", "zrqffgfqy", "zrrqqqqyy", ".zrqqqyx.", "..zyyyx.."])), "w_pot")
save(outline(ascii_img([".....vvww..", "...vww...w.", "abvv.......", "zzb........", "zzbvvwwww..", "yzc......ww", "yyb........", "yybuvvww...", "abuu....ww.", "...uuv.....", ".....uvvw.."])), "w_claws")

save(outline(ascii_img(["...........vv....w.", "..........vccv..wvw", "zyzzzzzzzzaccazvwu.", "yyvvvvvvvvvccvvvwuu", "zyzzzzzzzzaccazvwu.", "..........vccv..wvw", "...........vv....w."])), "w_kobyz")

save(outline(ascii_img(["...................g......vv....", "..................ggg.....vvvw..", "zyzzzbzzzzzzzzzzbzzzcczzzcwwwwww", "yyyyybyyyyyyyyyybyyyccyyycvvvvuu", "..................fff.....uuuv..", "...................f......uu...."])), "w_lance")

# Капкан: раскрытый и захлопнутый.
def trap(shut):
    p = Pen(26, 16); p.d.ellipse([1, 6, 24, 15], fill=PAL["x"], outline=PAL["u"])
    if shut:
        p.poly([(3, 11), (6, 3), (12, 0), (19, 3), (22, 11), (12, 14)], "u"); p.line([(3, 11), (6, 3), (12, 0), (19, 3), (22, 11)], "w"); p.line([(12, 1), (12, 13)], "k")
        for y in (3, 6, 9): p.line([(9, y), (12, y + 1), (15, y)], "w")
        p.line([(3, 11), (12, 14), (22, 11)], "b")
    else:
        p.d.ellipse([4, 8, 21, 13], fill=PAL["5"], outline=PAL["b"]); p.ball(12.5, 10.5, 3, 1.6, "fgc")
        for x, y in ((2, 9), (6, 6), (11, 5), (16, 5), (20, 7), (23, 10)): p.poly([(x - 1, y), (x + 1, y), (x, y - 5)], "v"); p.dot(x, y - 5, "w")
        for x in (5, 10, 15, 20): p.poly([(x - 1, 15), (x + 1, 15), (x, 11)], "w")
    return outline(p.im)
t = new(56, 18); t.paste(trap(False), (0, 0)); t.paste(trap(True), (28, 0)); save(t, "trap")

# ---------- Призванные духи: один ряд, без кадров вспышки ----------
def ghostly(im, tones):
    r = new(*im.size)
    for y in range(im.height):
        for x in range(im.width):
            q = im.getpixel((x, y))
            if q[3]: l = (q[0] * 0.3 + q[1] * 0.6 + q[2] * 0.1) / 255; r.putpixel((x, y), PAL["A"] if q == PAL["k"] else PAL[tones[min(len(tones) - 1, int(l * 1.25 * len(tones)))]])
    return r
def row(frames, n):
    r = new(frames[0].width * len(frames), frames[0].height)
    for i, q in enumerate(frames): r.paste(q, (i * q.width, 0))
    save(r, n)
row([ghostly(wolf(i), "B1122w") for i in range(4)], "spirit_wolf")
def aruaq(i):
    p = Pen(24, 28); s = [0, 1, 0, -1][i]
    for x, h in ((7, 24), (11, 27), (15, 25)): p.line([(x, 17), (x + s, h)], "i" if x != 11 else "j", 2)
    lit(p, [(6, 12), (17, 12), (19, 20), (12, 24), (4, 20)], "hiij", 22, 2); p.ball(11, 8, 5, 5, "ijjw"); p.poly([(6, 7), (11, 0), (16, 7)], "i"); p.line([(6, 7), (16, 7)], "w"); p.dot(11, 1, "w")
    p.dot(10, 9, "3"); p.dot(13, 9, "3"); p.line([(17, 15), (23, 9 + s)], "j"); p.line([(19, 12 + s), (23, 6 + s)], "w", 2); p.line([(6, 14), (2, 18 - s)], "j", 2)
    return outline(p.im, "h")
row([aruaq(i) for i in range(4)], "spirit_ghost")

# ---------- Огонь: 6 кадров, языки с ядром ----------
def fire(w, h, n=6):
    s = new(w * n, h)
    for f in range(n):
        ph = f / n * math.tau
        for y in range(h):
            v = 1 - y / (h - 1)
            for x in range(w):
                u = (x - w / 2 + 0.5) / (w / 2) + math.sin(v * 5 - ph) * 0.28 * v
                body = (1 - v) ** 0.55 * (0.82 + 0.18 * math.sin(v * 11 - ph * 2)) * min(1, (1 - v) * 0.6 + 0.5 + v * 0.4)
                if v < 0.14: body *= 0.6 + v * 2.8
                k = (body - abs(u)) + (bay(x, y) - 0.5) * 0.10
                c = None
                if k > 0.50 and v < 0.62: c = "d"
                elif k > 0.30: c = "c"
                elif k > 0.13: c = "g"
                elif k > 0.0: c = "f"
                if c: s.putpixel((f * w + x, y), PAL[c])
        sx, sy = f * w + int(w * (0.3 + 0.4 * ((f * 7) % 5) / 4)), (h // 3 - f * h // 18)
        s.putpixel((min(sx, f * w + w - 1), max(0, sy)), PAL["g"])
    return s
save(fire(14, 24), "fire")

# ---------- Орнамент ----------
def spiral(d, cx, cy, r, a0, turn, c, w=1):
    """Завиток бараньего рога (кошкар-муйиз)."""
    pts = []
    for i in range(40):
        k = i / 39; a = a0 + turn * k * math.tau * 1.15; rr = r * (1 - k * 0.82)
        pts.append((round(cx + math.cos(a) * rr), round(cy + math.sin(a) * rr)))
    d.line(pts, fill=PAL[c], width=w)

def noise(w, h, cell, seed):
    rnd = random.Random(seed); s = Image.new("L", (w // cell + 3, h // cell + 3))
    s.putdata([rnd.randrange(256) for _ in range(s.width * s.height)])
    return s.resize((s.width * cell, s.height * cell), Image.BICUBIC).crop((0, 0, w, h)).load()

sheet([stone(i) for i in range(4)] + [stone(0, 7)], "stone")

# ---------- Каменный балбал и факел ----------
p = Pen(30, 42)
p.shade([(5, 41), (3, 24), (6, 11), (11, 3), (18, 2), (24, 9), (27, 24), (25, 41)], "56uuv", 2, 28)
p.line([(8, 14), (13, 12)], "5"); p.line([(17, 12), (22, 14)], "5"); p.line([(15, 13), (15, 19)], "5"); p.line([(14, 19), (17, 19)], "5"); p.line([(10, 16), (12, 16)], "c"); p.line([(18, 16), (20, 16)], "c")
p.line([(11, 23), (19, 23)], "5"); p.line([(7, 28), (13, 32), (17, 32), (24, 28)], "5", 2); p.ball(15, 33, 3, 3.5, "abc"); p.line([(6, 38), (25, 38)], "5")
for x, y in ((6, 20), (23, 34), (9, 36), (21, 7), (22, 22)): p.dot(x, y, "9"); p.dot(x + 1, y, "8")
save(outline(p.im), "idol")
p = Pen(12, 26); p.shade([(4, 8), (7, 8), (7, 25), (4, 25)], "xyz", 4, 8); p.poly([(1, 3), (10, 3), (8, 9), (3, 9)], "a"); p.line([(1, 3), (10, 3)], "c"); p.line([(3, 6), (8, 6)], "b"); p.line([(4, 16), (7, 16)], "c"); save(outline(p.im), "torch")

# ---------- Земля трёх глав: 1440x900, арена 1350x780 ----------
GROUNDS = {  # тона земли, проплешины, трава, цветы, узор диска
    "ground_1": ("348", "xy", "09", [[".f.", "fcf", ".9."], [".o.", "ono", ".9."], [".c.", "cwc", ".9."]], "ay", 3),
    "ground_2": ("ABC", "CD", "Dv", [[".2.", "2w2", ".2."], ["..w", ".wv", "wvu"], [".D.", "DwD", "vDv"]], "Du", 31),
    "ground_4": ("HIJ", "Jh", "80", [[".j.", "jij", ".h."], ["..v", ".vw", "v.."], [".w.", "wow", ".9."]], "hi", 71),
    "ground_5": ("KLM", "43", "n8", [[".g.", "gwg", ".v."], [".j.", "jjj", ".v."], [".o.", "onm", ".m."]], "Mn", 97),
    "ground_6": ("NOP", "xe", "az", [[".c.", "cdb", ".b."], [".g.", "gcg", "eg."], [".q.", "qrq", ".a."]], "ab", 113),
    "ground_7": ("QRS", "Sx", "u6", [[".v.", "vwv", ".u."], ["u.u", ".v.", "u.u"], [".g.", "gcg", ".e."]], "uv", 131),
    "ground_8": ("TUV", "VA", "n2", [[".w.", "w2w", ".w."], [".o.", "ono", ".n."], ["2..", ".w.", "..2"]], "2w", 151),
    "ground_9": ("WXY", "Ye", "fz", [[".v.", "vwv", ".v."], [".g.", "gdg", ".g."], ["w.w", ".v.", "w.w"]], "gc", 173),
    "ground_3": ("EFG", "ex", "yz", [[".g.", "gcg", ".f."], [".f.", "fgf", ".e."], ["k.k", "xkx", ".k."]], "fe", 57),
}
def ground(name):
    soil, bald, grass, flowers, ink, seed = GROUNDS[name]
    W, H, O = 1440, 900, 20; im = Image.new("RGBA", (W, H), PAL["k"]); px = im.load()
    A = (25 + O, 39 + O, 1375 + O, 819 + O)
    n1, n2, n3 = noise(W, H, 46, seed), noise(W, H, 15, seed + 1), noise(W, H, 62, seed + 6)
    for y in range(A[1], A[3]):
        for x in range(A[0], A[2]):
            v = (n1[x, y] * 0.65 + n2[x, y] * 0.35) / 255 + (bay(x, y) - 0.5) * 0.09
            c = soil[0 if v < 0.36 else 1 if v < 0.60 else 2]
            e = n3[x, y] / 255 * 0.75 + n2[x, y] / 255 * 0.25 + (bay(x, y) - 0.5) * 0.08
            if e > 0.66: c = bald[0]
            if e > 0.75: c = bald[1]
            px[x, y] = PAL[c]
    d = ImageDraw.Draw(im); rnd = random.Random(5)
    # солнечные диски: большой в центре и по одному в четвертях карты
    disc = new(W, H); dd = ImageDraw.Draw(disc); mx, my = (A[0] + A[2]) // 2, (A[1] + A[3]) // 2
    for cx, cy in ((mx, my), (mx - 430, my - 220), (mx + 420, my + 230), (mx + 440, my - 210), (mx - 420, my + 240)):
        for r, c, w in ((76, ink[0], 1), (73, ink[1], 2), (50, ink[0], 1), (47, ink[1], 1), (20, ink[0], 1)): dd.ellipse([cx - r, cy - r, cx + r, cy + r], outline=PAL[c], width=w)
        for i in range(24):
            a = i / 24 * math.tau; q = [(cx + math.cos(a + o) * r, cy + math.sin(a + o) * r) for o, r in ((-0.09, 71), (0.09, 71), (0, 61))]; dd.polygon(q, fill=PAL[ink[1]])
        for i in range(8):
            a = i / 8 * math.tau
            for s in (-1, 1): spiral(dd, cx + math.cos(a + s * 0.17) * 37, cy + math.sin(a + s * 0.17) * 37, 6.5, a + math.pi, s, ink[0])
            dd.line([(cx + math.cos(a) * 21, cy + math.sin(a) * 21), (cx + math.cos(a) * 32, cy + math.sin(a) * 32)], fill=PAL[ink[0]], width=1)
        for k in (-7, 0, 7):
            h = int(math.sqrt(19 * 19 - k * k)); dd.line([(cx + k, cy - h), (cx + k, cy + h)], fill=PAL[ink[1]]); dd.line([(cx - h, cy + k), (cx + h, cy + k)], fill=PAL[ink[1]])
    dp = disc.load()
    for y in range(H):
        for x in range(W):
            if dp[x, y][3] and n2[x, y] > 62: px[x, y] = dp[x, y]  # местами стёрт
    def spot(m=9): return rnd.randrange(A[0] + m, A[2] - m), rnd.randrange(A[1] + m, A[3] - m)
    def stamp(rows, x, y):
        s = ascii_img(rows); im.paste(s, (x, y), s)
    T = [[l.replace("0", "t").replace("9", grass[1]).replace("t", grass[0]) for l in t] for t in (["..0..", "0.0.9", "9.9.9", ".999."], [".0...", ".0.0.", "9.99.", ".99.."], ["9...9", ".9.9.", ".999."], ["....0.", ".0.0..", ".9.0.9", "9.999."])]
    for _ in range(1900):
        x, y = spot(); stamp(rnd.choice(T), x, y)
    for _ in range(170): x, y = spot(); stamp(rnd.choice(flowers), x, y)
    for _ in range(200):
        x, y = spot(); r = rnd.choice([2, 2, 3, 4]); q = Pen(r * 2 + 3, r * 2 + 1); q.ball(r + 1, r, r + 0.4, r * 0.75, "56uv"); s = outline(q.im); im.paste(s, (x, y), s)
    for _ in range(30): x, y = spot(20); stamp(["..vww..", ".vwwww.", ".vkwkw.", "..wwv..", "..vkv.."], x, y)
    for _ in range(45): x, y = spot(20); stamp(["w.....w", "vwwwwwv", "v.....u"], x, y)
    for _ in range(24):  # забытые стрелы и мечи
        x, y = spot(20); stamp(["...g", "..z.", ".z..", "z...", "k..."], x, y)
    # тень от стен и сами скалы с петроглифами
    for y in range(A[1], A[3]):
        for x in range(A[0], A[2]):
            m = min(x - A[0], A[2] - 1 - x, y - A[1], A[3] - 1 - y)
            if m < 9 and bay(x, y) > m / 9: px[x, y] = PAL["3"] if m > 2 else PAL["k"]
    def rock(x, y, w, h):
        q = Pen(w + 2, h + 2); t = [(1, h), (1, h * 0.45), (w * 0.25, h * 0.1), (w * 0.6, 1), (w * 0.9, h * 0.3), (w, h)]
        q.shade(t, "556u", 0, w * 1.15); q.line([t[1], t[2], t[3], t[4]], "u"); q.line([(t[2][0], t[2][1] + 1), (t[3][0], t[3][1] + 1)], "v")
        if h > 14 and rnd.random() < 0.35:
            dq = ImageDraw.Draw(q.im); spiral(dq, w * 0.36, h * 0.62, 3, 0, 1, "b"); spiral(dq, w * 0.68, h * 0.62, 3, math.pi, -1, "b")
        s = outline(q.im); im.paste(s, (int(x), int(y)), s)
    for x in range(A[0] - 14, A[2] + 8, 15): h = rnd.randrange(15, 22); rock(x + rnd.randrange(-2, 3), A[1] - h + 3, rnd.randrange(17, 22), h)
    for y in range(A[1] + 6, A[3] + 4, 13):
        for sx in (A[0] - 17, A[2] - 3): rock(sx + rnd.randrange(-2, 2), y - 10, rnd.randrange(16, 20), rnd.randrange(14, 19))
    for x in range(A[0] - 14, A[2] + 8, 15): h = rnd.randrange(13, 18); rock(x + rnd.randrange(-2, 3), A[3] - 4, rnd.randrange(17, 22), h)
    im.convert("RGB").quantize(64, dither=0).save(f"{OUT}/{name}.png", optimize=True)
for g in GROUNDS: ground(g)

# ---------- Значки ----------
RAMP = [("abcd", "c"), ("efgc", "g"), ("hijw", "j"), ("lmno", "n"), ("l12w", "2"), ("5uvw", "v"), ("89 0w".replace(" ", ""), "0"), ("emow", "o")]
def drawn_icons():
    """Значки, нарисованные кодом: сюжет в клетке 24x24."""
    o = {}
    p = Pen(24, 24); p.poly([(2, 9), (4, 2), (8, 6), (13, 5), (18, 9), (23, 13), (22, 17), (15, 18), (13, 22), (5, 21), (3, 15)], "1"); p.poly([(4, 2), (8, 6), (13, 5), (18, 9), (12, 10), (6, 11)], "2"); p.line([(5, 4), (7, 8)], "w"); p.dot(12, 11, "c"); p.dot(13, 11, "d"); p.line([(16, 16), (21, 16)], "k"); p.dot(22, 13, "k"); p.dot(18, 17, "w"); p.dot(20, 17, "w"); p.line([(5, 14), (8, 19)], "B"); p.line([(9, 15), (11, 20)], "B"); o["call"] = p.im
    p = Pen(24, 24); p.ball(12, 12, 11, 11, "abcc"); p.ball(12, 12, 8, 8, "efgg"); p.d.ellipse([4, 4, 20, 20], outline=PAL["d"]); p.line([(12, 6), (12, 18)], "c", 2); p.line([(6, 12), (18, 12)], "c", 2); p.ball(12, 12, 3, 3, "bcdw"); o["ward"] = p.im
    p = Pen(24, 24); p.poly([(1, 8), (7, 3), (9, 10), (13, 14), (19, 15), (23, 12), (22, 18), (15, 21), (8, 18), (4, 13)], "z"); p.line([(7, 4), (9, 10), (13, 14), (19, 15), (22, 13)], "r", 2); p.poly([(1, 8), (7, 3), (8, 7), (4, 11)], "c"); p.line([(1, 8), (7, 3)], "d"); p.line([(13, 14), (14, 20)], "c", 2); p.line([(19, 15), (20, 19)], "c", 2); p.line([(9, 18), (14, 23), (19, 20)], "f"); o["horn"] = p.im
    p = Pen(24, 24); p.shade([(3, 2), (12, 0), (21, 2), (22, 12), (18, 19), (12, 23), (6, 19), (2, 12)], "56uv", 22, 1); p.line([(3, 2), (12, 0), (21, 2), (22, 12), (18, 19), (12, 23), (6, 19), (2, 12), (3, 2)], "b", 2); p.line([(12, 3), (12, 20)], "b"); p.line([(5, 10), (19, 10)], "b"); p.ball(12, 10, 4, 4, "abcd"); p.dot(7, 6, "w"); p.dot(17, 6, "v"); o["buckler"] = p.im
    p = Pen(24, 24); p.ball(12, 15, 9, 8, "xyzq"); p.shade([(9, 3), (15, 3), (16, 9), (8, 9)], "xyz", 16, 8); p.line([(8, 3), (16, 3)], "c", 2); p.line([(8, 9), (16, 9)], "f", 2); p.line([(18, 10), (22, 5), (15, 2)], "a"); p.ball(12, 16, 4, 4, "vwww"); p.dot(8, 13, "r"); o["flask"] = p.im
    p = Pen(24, 24); p.d.arc([1, 3, 15, 19], 40, 320, fill=PAL["u"], width=3); p.d.arc([1, 3, 15, 19], 150, 300, fill=PAL["w"], width=1); p.line([(1, 11), (0, 11)], "v"); p.line([(13, 5), (17, 5)], "b", 2); p.line([(13, 17), (17, 17)], "b", 2); p.im = p.im.transpose(Image.FLIP_LEFT_RIGHT); p.d = ImageDraw.Draw(p.im)
    p.ball(5, 11, 3.4, 3.4, "abcd")
    for q in ((5, 5), (0, 11), (5, 17), (1, 7), (1, 15)): p.line([(5, 11), q], "c")
    p.dot(5, 11, "w"); o["spur"] = p.im
    p = Pen(24, 24); p.line([(5, 0), (5, 23)], "z", 2); p.line([(4, 0), (4, 23)], "r"); p.shade([(7, 2), (22, 3), (18, 8), (22, 13), (7, 14)], "efgg", 24, 5); p.line([(7, 2), (22, 3)], "c"); p.line([(7, 14), (22, 13)], "c"); p.ball(12, 8, 3.5, 3.5, "bcdd"); p.dot(12, 8, "f"); p.ball(5, 1, 2, 2, "cd"); p.line([(7, 16), (12, 19)], "f"); p.line([(7, 18), (10, 22)], "f"); o["clan"] = p.im
    p = Pen(24, 24); p.poly([(7, 23), (8, 14), (11, 8), (16, 3), (18, 0), (19, 4), (22, 9), (23, 13), (20, 15), (16, 12), (15, 17), (18, 23)], "v"); p.poly([(11, 8), (16, 3), (18, 4), (15, 9), (12, 16), (12, 23), (7, 23), (8, 14)], "w"); p.dot(18, 8, "k"); p.dot(22, 12, "k"); p.line([(16, 2), (9, 7), (6, 14), (5, 21)], "c", 2); p.poly([(8, 13), (0, 7), (1, 13), (0, 16), (3, 18), (8, 19)], "2"); p.line([(0, 7), (8, 13)], "w"); p.line([(1, 13), (8, 16)], "1"); o["tulpar"] = p.im
    p = Pen(24, 24); p.d.ellipse([1, 9, 22, 21], fill=PAL["x"], outline=PAL["u"]); p.d.ellipse([4, 12, 19, 19], fill=PAL["5"], outline=PAL["b"]); p.ball(11.5, 15.5, 4, 2.4, "fggc")
    for x, y in ((2, 13), (6, 10), (11, 9), (16, 10), (21, 13)): p.poly([(x - 2, y), (x + 2, y), (x, y - 8)], "v"); p.line([(x - 1, y - 1), (x, y - 8)], "w")
    for x in (4, 9, 14, 19): p.poly([(x - 2, 22), (x + 2, 22), (x, 15)], "w"); p.line([(x + 1, 21), (x, 15)], "u")
    o["trap"] = p.im
    p = Pen(24, 24)
    for y, x0, x1, c in ((3, 5, 21, "z"), (6, 1, 18, "b"), (9, 6, 23, "c"), (12, 2, 20, "r"), (15, 6, 22, "c"), (18, 3, 17, "b"), (21, 8, 19, "z")): p.d.arc([x0, y - 3, x1, y + 3], 10, 200, fill=PAL[c], width=2)
    for x, y in ((2, 3), (21, 5), (12, 2), (3, 15), (21, 19), (6, 21), (13, 11), (17, 13)): p.dot(x, y, "d")
    p.ball(12, 12, 3, 3, "abcd"); o["sand"] = p.im
    p = Pen(24, 24); p.d.ellipse([2, 1, 20, 14], outline=PAL["z"], width=3); p.d.arc([2, 1, 20, 14], 160, 320, fill=PAL["r"], width=1); p.line([(16, 12), (19, 17), (14, 20), (6, 19), (3, 23)], "z", 3); p.line([(16, 12), (19, 17), (14, 20), (6, 19), (3, 23)], "r"); p.ball(16, 12, 2.6, 2.6, "bccd"); o["lasso"] = p.im
    p = Pen(24, 24); p.poly([(3, 6), (9, 2), (17, 3), (21, 8), (18, 13), (9, 14), (4, 11)], "i"); p.poly([(6, 7), (10, 5), (16, 6), (18, 8), (15, 10), (9, 11)], "h"); p.line([(3, 6), (9, 2), (17, 3), (21, 8)], "j", 2); p.poly([(5, 11), (11, 13), (9, 23), (6, 20), (2, 22)], "i"); p.poly([(12, 13), (18, 12), (22, 21), (18, 19), (15, 23)], "h"); p.line([(5, 11), (3, 21)], "j"); p.line([(13, 14), (15, 22)], "i")
    for x, y in ((8, 16), (6, 19), (16, 16), (18, 18), (12, 4)): p.dot(x, y, "c")
    o["scarf"] = p.im
    p = Pen(24, 24); p.d.ellipse([1, 1, 22, 22], fill=PAL["h"], outline=PAL["b"]); p.ball(12, 9, 5, 5, "bccd"); p.poly([(2, 15), (8, 12), (14, 15), (21, 13), (20, 18), (12, 22), (4, 19)], "8"); p.poly([(2, 17), (9, 15), (15, 18), (21, 16), (18, 20), (12, 22), (5, 20)], "9")
    for q in ((12, 1), (4, 4), (20, 4), (2, 9), (22, 9)): p.line([(12, 9), q], "d")
    p.ball(12, 9, 3.4, 3.4, "cddw"); p.line([(7, 19), (9, 16)], "0"); p.line([(14, 20), (16, 17)], "0"); o["steppe"] = p.im
    p = Pen(24, 24); p.ball(12, 16, 8, 6.5, "xyzq")
    for x, y in ((4, 9), (9, 6), (15, 6), (20, 9)): p.ball(x, y, 2.6, 3, "xyzq"); p.poly([(x - 1, y - 2), (x + 1, y - 2), (x, y - 6)], "w")
    p.ball(12, 17, 4, 3, "yqrr"); o["paw"] = p.im
    p = Pen(24, 24); p.d.arc([2, -8, 21, 12], 10, 170, fill=PAL["b"], width=2); p.ball(12, 14, 8, 8, "k5l6"); p.ball(12, 14, 3.4, 3.4, "effg"); p.dot(12, 14, "d"); p.line([(7, 10), (9, 8)], "o"); p.ball(3, 6, 2, 2, "bcd"); p.ball(20, 6, 2, 2, "bcd"); o["bead"] = p.im
    p = Pen(24, 24); p.poly([(20, 1), (22, 7), (18, 14), (11, 19), (6, 19), (6, 12), (12, 5)], "f"); p.poly([(20, 1), (22, 7), (17, 12), (12, 15), (13, 9)], "g"); p.poly([(20, 1), (21, 6), (17, 9), (16, 5)], "c"); p.line([(19, 4), (3, 22)], "d"); p.line([(9, 13), (7, 11)], "k"); p.line([(14, 14), (15, 16)], "k"); o["plume"] = p.im
    p = Pen(24, 24); p.line([(3, 0), (12, 7), (21, 0)], "z", 2); p.shade([(12, 5), (22, 21), (2, 21)], "bccd", 22, 5); p.poly([(12, 10), (18, 19), (6, 19)], "h"); p.ball(12, 16, 2.6, 2.6, "ij2w")
    for x in (5, 12, 19): p.line([(x, 22), (x, 23)], "c")
    o["amulet"] = p.im
    return o
def icons():
    raw = Image.open(f"{ROOT}/tools/icons_raw.png").convert("RGBA"); ids = open(f"{ROOT}/tools/icons.txt").read().split(); mine = drawn_icons()
    special = {"hook": "abcd", "wall": "efgc", "push": "hijw", "frost": "l12w", "chain": "lnow", "tornado": "hijw", "drum": "aqgr", "rain": "8900", "idol": "5uvw", "swap": "emow", "mark": "efgw", "dash": "abcd",
        "mirror": "l12w", "hourglass": "abcd", "flint": "efgc", "shard": "h12w", "string": "abcd", "bone": "uvww", "cloak": "hijw", "bell": "abcd", "bowl": "efgr", "fang": "uvww", "staff": "yzrd", "stone": "5uvw",
        "eye": "mnow", "storm": "1gcd", "tengri": "12dw", "samruk": "fgcd", "wolf": "efgw", "crown": "abcd"}
    # Порядок как в scripts/icons.gd: способности, награды, предметы, легендарные, трофеи.
    order = list(ids)
    for n, before in (("call", "power"), ("ward", "power"), ("horn", "eye"), ("buckler", "eye"), ("flask", "eye"), ("spur", "eye"), ("trap", "power"), ("sand", "power"), ("lasso", "eye"), ("scarf", "eye")): order.insert(order.index(before), n)
    order += ["clan", "tulpar", "steppe", "paw", "bead", "plume", "amulet"]; out = new(26 * len(order), 26)
    for n in mine: out.paste(outline(mine[n]), (order.index(n) * 26, 0))
    for i, n in enumerate(ids):
        im = raw.crop((i * 24, 0, i * 24 + 24, 24)); r = new(24, 24); mean = [0, 0, 0]; k = 0
        for q in list(im.convert("RGBA").tobytes()[j:j + 4] for j in range(0, 24 * 24 * 4, 4)):
            if q[3] > 110: mean = [a + b for a, b in zip(mean, q)]; k += 1
        blue = k and mean[2] > mean[0]
        tones = special.get(n) or ("l12w" if blue else "abcd" if mean[2] < mean[0] * 0.5 else "yzvw")
        for y in range(24):
            for x in range(24):
                if im.getpixel((x, y))[3] > 110:
                    up = y == 0 or im.getpixel((x, y - 1))[3] <= 110; dn = y == 23 or im.getpixel((x, y + 1))[3] <= 110
                    t = 3 if up else 1 if dn else 2
                    if y > 15 and t == 2 and bay(x, y) < (y - 14) / 9: t = 1
                    r.putpixel((x, y), PAL["k" if sum(im.getpixel((x, y))[:3]) < 130 else tones[t]])
        out.paste(outline(r), (order.index(n) * 26, 0))
    out.save(f"{OUT}/icons.png")
icons()

# ---------- Рамки интерфейса (экспорт сразу x2) ----------
def frame(name, fill, edge, hi, corner=True, dither=None):
    n = 32; im = Image.new("RGBA", (n, n), PAL[fill]); d = ImageDraw.Draw(im)
    if dither:
        for y in range(n):
            for x in range(n):
                if (x + y) % 4 == 0 and y % 2 == 0: im.putpixel((x, y), PAL[dither])
    d.rectangle([0, 0, n - 1, n - 1], outline=PAL["k"]); d.rectangle([1, 1, n - 2, n - 2], outline=PAL[edge]); d.line([(1, 1), (n - 2, 1)], fill=PAL[hi]); d.line([(1, 1), (1, n - 2)], fill=PAL[hi]); d.rectangle([2, 2, n - 3, n - 3], outline=PAL["k"])
    if corner:
        c = new(11, 11); cd = ImageDraw.Draw(c); cd.rectangle([0, 0, 10, 10], fill=PAL["k"]); spiral(cd, 5, 5, 4, math.pi * 1.25, 1, hi); cd.rectangle([0, 0, 10, 10], outline=PAL[edge]); cd.line([(0, 0), (10, 0)], fill=PAL[hi]); cd.line([(0, 0), (0, 10)], fill=PAL[hi])
        for fx in (0, 1):
            for fy in (0, 1):
                q = c.transpose(Image.FLIP_LEFT_RIGHT) if fx else c; q = q.transpose(Image.FLIP_TOP_BOTTOM) if fy else q
                im.paste(q, (fx * (n - 11), fy * (n - 11)))
    else:
        for x in (0, n - 1):
            for y in (0, n - 1): im.putpixel((x, y), CLEAR)
    im.resize((n * 2, n * 2), 0).save(f"{OUT}/{name}.png")
frame("ui_panel", "5", "a", "c"); frame("ui_card", "5", "a", "b"); frame("ui_card_hover", "l", "c", "d"); frame("ui_button", "5", "7", "u", False); frame("ui_button_hover", "l", "b", "c", False); frame("ui_button_press", "k", "a", "b", False)
frame("ui_slot", "5", "a", "b", False); frame("ui_slot_off", "k", "6", "7", False)

# ---------- Золотой олень ----------
def stag():
    p = Pen(74, 52); d = p.d
    p.poly([(14, 32), (22, 26), (36, 27), (47, 23), (55, 24), (60, 31), (57, 40), (46, 44), (26, 44), (15, 41)], "b")
    p.poly([(47, 25), (54, 14), (58, 10), (66, 13), (71, 17), (70, 19), (62, 19), (59, 24), (58, 32)], "b"); p.poly([(56, 11), (53, 6), (59, 9)], "b")
    p.line([(24, 43), (36, 48), (50, 47)], "b", 3); p.line([(56, 40), (62, 46), (48, 49)], "b", 3); p.line([(15, 34), (9, 29), (12, 27)], "b", 3)
    for i in range(5): spiral(d, 51 - i * 10, 12 - (i % 2) * 2 + i, 5.6, 0.6, -1, "c", 2)
    p.line([(56, 12), (50, 17), (40, 19), (28, 19), (13, 21)], "c", 2)
    spiral(d, 23, 35, 6.5, 0, 1, "d", 1); spiral(d, 51, 33, 6.5, math.pi, -1, "d", 1); p.line([(31, 30), (42, 29)], "d"); p.line([(32, 41), (43, 41)], "a", 2); p.line([(57, 18), (66, 15)], "d"); p.dot(62, 14, "k"); p.dot(63, 14, "k"); p.line([(17, 40), (27, 43)], "a")
    return outline(p.im)
save(stag(), "stag")

# ---------- Главное меню ----------
def silhouette(base, im, fill, rim, side=-1):
    m = im.load(); px = base.load()
    for y in range(im.height):
        for x in range(im.width):
            if m[x, y][3]:
                edge = not (0 <= x + side < im.width and m[x + side, y][3]) or y == 0 or not m[x, y - 1][3]
                px[x, y] = PAL[rim] if edge and rim else (PAL[fill] if m[x, y] == PAL["k"] else m[x, y])

def menu(dawn=False):
    W, H = 640, 360; im = Image.new("RGBA", (W, H)); px = im.load(); cx, cy = 455, 158; rnd = random.Random(11); n = noise(W, H, 40, 21)
    sky = "66yqqrc" if dawn else "k5l6m" "ef"
    for y in range(H):
        for x in range(W):
            glow = max(0, 1 - math.hypot(x - cx, (y - cy) * 1.1) / 330) ** 1.5
            v = 0.02 + (y / H) ** 1.6 * 0.42 + glow * 0.62 + (n[x, y] / 255 - 0.5) * 0.10 + (bay(x, y) - 0.5) * 0.10
            px[x, y] = PAL[sky[max(0, min(6, int(v * 7)))]]
    d = ImageDraw.Draw(im)
    for _ in range(150):
        x, y = rnd.randrange(W), rnd.randrange(210)
        if math.hypot(x - cx, y - cy) > 125: px[x, y] = PAL[rnd.choice("uvwu7")]
    # солнце-диск с гравировкой
    R = 104
    for y in range(cy - R, cy + R + 1):
        for x in range(cx - R, cx + R + 1):
            r = math.hypot(x - cx, y - cy)
            if r <= R:
                v = 0.92 - (y - cy + R) / (2 * R) * 0.75 + (bay(x, y) - 0.5) * 0.16
                px[x, y] = PAL["b" if v < 0.3 else "c" if v < 0.62 else "d"] if dawn else PAL["f" if v < 0.28 else "g" if v < 0.52 else "b" if v < 0.72 else "c"]
    for r, c in ((101, "a"), (86, "a"), (84, "e")): d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=PAL[c])
    for i in range(36):
        a = i / 36 * math.tau; d.polygon([(cx + math.cos(a + o) * r, cy + math.sin(a + o) * r) for o, r in ((-0.055, 99), (0.055, 99), (0, 89))], fill=PAL["a"])
    for i in range(12):
        a = i / 12 * math.tau + 0.13
        for s in (-1, 1): spiral(d, cx + math.cos(a + s * 0.105) * 72, cy + math.sin(a + s * 0.105) * 72, 7, a + math.pi, s, "a")
    # полосы облаков
    for y0, x0, L in ((118, 330, 90), (196, 505, 100), (222, 340, 80), (92, 500, 70)):
        for k in range(4):
            a, b = x0 + k * 9 + rnd.randrange(6), x0 + L - k * 12 + rnd.randrange(8); d.line([(a, y0 + k * 2 - 3), (b, y0 + k * 2 - 3)], fill=PAL["l" if k % 2 else "m"], width=1)
    def range_(base, amp, f, sh, cols, step=1):
        for x in range(W):
            h = base + math.sin(x * f + sh) * amp + math.sin(x * f * 2.7 + sh * 2) * amp * 0.45 + abs(math.sin(x * f * 5.3 + sh)) * amp * 0.3
            for y in range(int(h), H):
                k = (y - h) / 40 + (bay(x, y) - 0.5) * 0.5; px[x, y] = PAL[cols[max(0, min(len(cols) - 1, int(k * len(cols))))]] if y > h + 1 else PAL[cols[0]]
    range_(226, 20, 0.021, 0.5, "qff" if dawn else "mll"); range_(258, 11, 0.013, 2.2, "yee" if dawn else "l55")
    if dawn:
        # Вместо хана на холме стоят герои.
        for i, n in enumerate(["hero_barys", "hero_aisulu", "hero_batyr", "hero", "hero_baksy", "hero_otshy"]):
            q = epx(Image.open(f"{OUT}/{n}.png").convert("RGBA").crop((0, 0, 22, 29))); q = q.transpose(Image.FLIP_LEFT_RIGHT) if i > 2 else q; o = Image.new("RGBA", q.size, PAL["l"]); o = Image.blend(q, o, 0.18); o.putalpha(q.getchannel("A")); im.paste(o, (326 + i * 43, 250 - 58 + 58 - abs(i * 2 - 5)), o)
    else:
        # хан
        K = Pen(W, H); bx, by = cx, 306
        K.poly([(bx - 24, by - 142), (bx + 24, by - 142), (bx + 44, by - 96), (bx + 58, by - 36), (bx + 74, by), (bx - 96, by), (bx - 84, by - 12), (bx - 72, by - 40), (bx - 46, by - 92)], "k")
        for s in (-1, 1):
            K.poly([(bx + s * 14, by - 146), (bx + s * 34, by - 152), (bx + s * 58, by - 172), (bx + s * 52, by - 138), (bx + s * 40, by - 122)], "k")
            K.poly([(bx + s * 12, by - 172), (bx + s * 30, by - 171), (bx + s * 48, by - 182), (bx + s * 58, by - 202), (bx + s * 56, by - 222), (bx + s * 68, by - 204), (bx + s * 64, by - 180), (bx + s * 48, by - 163), (bx + s * 28, by - 156), (bx + s * 12, by - 159)], "k")
        K.d.ellipse([bx - 17, by - 181, bx + 17, by - 142], fill=PAL["k"]); K.poly([(bx - 16, by - 172), (bx - 16, by - 189), (bx - 9, by - 181), (bx - 5, by - 195), (bx, by - 184), (bx + 5, by - 195), (bx + 9, by - 181), (bx + 16, by - 189), (bx + 16, by - 172)], "k")
        K.line([(bx + 74, by - 210), (bx + 62, by)], "k", 4); K.poly([(bx + 71, by - 206), (bx + 60, by - 222), (bx + 66, by - 244), (bx + 82, by - 258), (bx + 86, by - 236), (bx + 80, by - 206)], "k"); K.poly([(bx + 34, by - 118), (bx + 74, by - 98), (bx + 70, by - 84), (bx + 36, by - 92)], "k")
        silhouette(im, K.im, "k", "c")
        for s in (-1, 1):
            for q in (bx + s * 34, bx + s * 40): d.line([(q, by - 170), (q, by - 164)], fill=PAL["a"])
            d.line([(bx + s * 4, by - 162), (bx + s * 10, by - 165)], fill=PAL["g"], width=2); d.point((bx + s * 7, by - 163), fill=PAL["d"])
            spiral(d, bx + s * 36, by - 142, 6, 0 if s < 0 else math.pi, s, "a")
        d.line([(bx - 15, by - 175), (bx + 15, by - 175)], fill=PAL["b"], width=2); d.rectangle([bx - 1, by - 179, bx + 1, by - 176], fill=PAL["g"])
        for y in range(by - 128, by - 66, 7): d.line([(bx - 17 - (y - by + 128) // 9, y), (bx + 17 + (y - by + 128) // 9, y)], fill=PAL["l"])
        d.line([(bx, by - 130), (bx, by - 12)], fill=PAL["a"], width=2); d.rectangle([bx - 34, by - 72, bx + 38, by - 68], fill=PAL["a"]); d.line([(bx - 34, by - 72), (bx + 38, by - 72)], fill=PAL["b"]); d.ellipse([bx - 7, by - 77, bx + 8, by - 62], fill=PAL["b"], outline=PAL["k"]); spiral(d, bx, by - 70, 5, 0, 1, "d")
        for x0, x1 in ((-26, -58), (-14, -26), (16, 26), (28, 50)): d.line([(bx + x0, by - 60), (bx + x1, by - 4)], fill=PAL["l"])
    # ближний план
    range_(298, 7, 0.017, 4.0, "984" if dawn else "5kk")
    for x, y, s in ((58, 291, 1.0), (118, 297, 0.8), (196 if dawn else 572, 290, 0.9)):  # юрты
        w = int(26 * s); h = int(15 * s); q = Pen(w * 2 + 4, h * 2 + 8)
        q.shade([(1, h * 2 + 4), (1, h + 4), (w + 1, 3), (w * 2 + 1, h + 4), (w * 2 + 1, h * 2 + 4)], "xyzr" if dawn else "5l67", 0, w * 2); q.line([(1, h + 4), (w * 2 + 1, h + 4)], "f", 2)
        for k in range(2, w * 2, 6): q.dot(k, h + 4, "c")
        q.d.rectangle([w - 3, h + 8, w + 4, h * 2 + 4], fill=PAL["a"]); q.d.rectangle([w - 2, h + 9, w + 3, h * 2 + 4], fill=PAL["c"]); o = outline(q.im); im.paste(o, (x - w, y - h), o)
    idol = Image.open(f"{OUT}/idol.png")
    for x, y, f in ((270, 268, 0), (296, 276, 1), (612, 262, 0)) if dawn else ((300, 268, 0), (338, 276, 1), (590, 262, 0)): q = idol.transpose(Image.FLIP_LEFT_RIGHT) if f else idol; im.paste(q, (x, y), q)
    range_(330, 4, 0.03, 1.0, "843" if dawn else "kkk")
    for x in range(0, W, 3):  # трава на переднем плане
        h = rnd.randrange(3, 13); top = 334 + math.sin(x * 0.03 + 1) * 4; d.line([(x, 345), (x + rnd.randrange(-3, 4), top - h)], fill=PAL[rnd.choice("8904" if dawn else "kkk5")])
    im.save(f"{OUT}/{'menu_dawn' if dawn else 'menu'}.png")
menu()
menu(True)

# ---------- Кадры истории: 320x116, в игре увеличены вчетверо ----------
def scene(name, sky, hills, paint, seed, orb=None):
    """sky: тона сверху вниз; hills: (высота, размах, частота, сдвиг, тона); orb: (x, y, радиус, тона диска)."""
    W, H = 320, 116; im = Image.new("RGBA", (W, H)); px = im.load(); n = noise(W, H, 30, seed); rnd = random.Random(seed)
    for y in range(H):
        for x in range(W):
            g = max(0, 1 - math.hypot(x - orb[0], y - orb[1]) / 130) * 0.5 if orb else 0
            v = y / H * 0.75 + g + (n[x, y] / 255 - 0.5) * 0.22 + (bay(x, y) - 0.5) * 0.12
            px[x, y] = PAL[sky[max(0, min(len(sky) - 1, int(v * len(sky))))]]
    for _ in range(60):
        x, y = rnd.randrange(W), rnd.randrange(60); px[x, y] = PAL[rnd.choice("uvw7")]
    d = ImageDraw.Draw(im)
    if orb:
        ox, oy, R, tones = orb
        for y in range(max(0, oy - R), min(H, oy + R + 1)):
            for x in range(ox - R, ox + R + 1):
                if math.hypot(x - ox, y - oy) <= R:
                    v = (y - oy + R) / (2 * R) + (bay(x, y) - 0.5) * 0.18; px[x, y] = PAL[tones[max(0, min(len(tones) - 1, int(v * len(tones))))]]
        d.ellipse([ox - R + 3, oy - R + 3, ox + R - 3, oy + R - 3], outline=PAL["a"])
        for i in range(24):
            a = i / 24 * math.tau; d.polygon([(ox + math.cos(a + o) * r, oy + math.sin(a + o) * r) for o, r in ((-0.08, R - 5), (0.08, R - 5), (0, R - 11))], fill=PAL["a"])
    for base, amp, f, sh, cols in hills:
        for x in range(W):
            h = base + math.sin(x * f + sh) * amp + math.sin(x * f * 2.7 + sh * 2) * amp * 0.45
            for y in range(max(0, int(h)), H):
                k = (y - h) / 26 + (bay(x, y) - 0.5) * 0.5; px[x, y] = PAL[cols[max(0, min(len(cols) - 1, int(k * len(cols))))]] if y > h + 1 else PAL[cols[0]]
    paint(im, d, rnd); im.convert("RGB").quantize(48, dither=0).save(f"{OUT}/{name}.png", optimize=True)

def art(n, frame=0, frames=1, rows=1, flip=False, k=1):
    q = Image.open(f"{OUT}/{n}.png").convert("RGBA"); w, h = q.width // frames, q.height // rows; q = q.crop((frame * w, 0, frame * w + w, h))
    if flip: q = q.transpose(Image.FLIP_LEFT_RIGHT)
    return q.resize((w * k, h * k), 0)
def dim(q, c, a):
    o = Image.new("RGBA", q.size, PAL[c]); r = Image.blend(q, o, a); r.putalpha(q.getchannel("A")); return r
def put(im, q, x, y): im.paste(q, (int(x - q.width / 2), int(y - q.height)), q)
def halo(im, cx, cy, R, tones):
    px = im.load()
    for y in range(max(0, cy - R // 2), min(im.height, cy + R // 2)):
        for x in range(max(0, cx - R), min(im.width, cx + R)):
            v = 1 - math.hypot(x - cx, (y - cy) * 2) / R
            if v > 0 and bay(x, y) < v * 0.8: px[x, y] = PAL[tones[min(len(tones) - 1, int((1 - v) * len(tones)))]]
def blaze(im, x, y, k=1): halo(im, x, y - 2, 34 * k, "baxe"); put(im, art("fire", 1, 6), x, y); q = Pen(20, 5); q.line([(1, 3), (18, 1)], "y", 2); q.line([(1, 1), (18, 3)], "z", 2); put(im, outline(q.im), x, y + 3)
def tent(im, x, y, w, tones="5l67", door="c", band="f"):
    h = w * 5 // 8; q = Pen(w * 2 + 4, h * 2 + 6); q.shade([(1, h * 2 + 3), (1, h + 2), (w + 1, 2), (w * 2 + 1, h + 2), (w * 2 + 1, h * 2 + 3)], tones, 0, w * 2)
    q.line([(1, h + 2), (w * 2 + 1, h + 2)], band, 2)
    if door: q.d.rectangle([w - 3, h + 7, w + 4, h * 2 + 3], fill=PAL["a"]); q.d.rectangle([w - 2, h + 8, w + 3, h * 2 + 3], fill=PAL[door])
    put(im, outline(q.im), x, y)

def s_dark(im, d, rnd):  # погасшее солнце и последний костёр
    tent(im, 60, 92, 24); tent(im, 106, 88, 17, door=None); tent(im, 268, 90, 20, door=None)
    blaze(im, 170, 102, 2); put(im, art("hero", 0, 4, 2), 146, 104); put(im, art("hero_baksy", 0, 4, 2, True), 196, 105); put(im, art("hero_batyr", 0, 4, 2), 122, 106)
    for x in range(8, 320, 26): put(im, dim(art("shade", x % 4, 4, 2), "l", 0.55), x, 74 + (x * 7) % 9) if abs(x - 170) > 90 else None
def s_wolf(im, d, rnd):  # стая на гребне
    for x, y, f in ((52, 80, 0), (92, 84, 0), (30, 92, 0), (274, 82, 1), (240, 86, 1), (300, 94, 1)): put(im, dim(art("wolf", 0, 4, 2, bool(f)), "l", 0.35), x, y)
    put(im, art("alpha", 0, 5, 2), 164, 98)
def s_barrow(im, d, rnd):  # разрытые курганы
    for x, w in ((52, 46), (270, 54)):
        q = Pen(w * 2, 34); q.shade([(0, 33), (w * 0.4, 14), (w, 2), (w * 1.6, 14), (w * 2 - 1, 33)], "ABCD", 0, w * 2); q.poly([(w - 9, 33), (w - 6, 18), (w + 5, 16), (w + 9, 33)], "k"); put(im, outline(q.im), x, 98)
    put(im, art("stone", 0, 5, 2), 160, 104)
    for x, f in ((100, 0), (122, 0), (204, 1), (226, 1), (52, 0), (270, 1)): put(im, art("bones", x % 4, 4, 2, bool(f)), x, 100 + x % 5)
def s_camp(im, d, rnd):  # чёрный шатёр
    tent(im, 160, 92, 44, "k5l5", "g", "e")
    for x in (40, 84, 236, 280): tent(im, x, 90 + x % 5, 16, "k5l5", None, "e")
    blaze(im, 104, 104); blaze(im, 216, 104); put(im, art("khan", 0, 5, 2), 160, 110)
    for x, n, f in ((30, "raider", 0), (58, "guard", 0), (262, "raider", 1), (292, "archer", 1)): put(im, art(n, 0, 4, 2, bool(f)), x, 108)
def s_kaisar(im, d, rnd):  # расколотая корона
    halo(im, 160, 96, 110, "ba7l"); q = art("hero_batyr", 0, 4, 2, False, 2); put(im, dim(q, "7", 0.28), 138, 108)
    for s, x in ((0, 206), (1, 226)):
        q = Pen(18, 15); q.poly([(1, 14), (1, 5), (5, 8), (9, 1), (13, 8), (16, 5), (14, 14)], "b"); q.line([(1, 13), (14, 13)], "a"); q.line([(9, 3), (12, 8)], "d"); q.dot(8, 10, "g"); w = outline(q.im).crop((0, 0, 11, 17) if s == 0 else (9, 0, 20, 17)).rotate(-18 if s == 0 else 26, expand=True); put(im, w, x, 106)
    for i in range(26):  # тень покидает его
        x, y = 70 + rnd.randrange(180), 8 + rnd.randrange(56); d.line([(x, y), (x + rnd.randrange(4, 16), y - rnd.randrange(3))], fill=PAL[rnd.choice("mnl")])
scene("story_dark", "k5l6", [(74, 7, 0.022, 0.5, "l55"), (86, 3, 0.03, 2, "438")], s_dark, 41, (170, 34, 26, "5kk"))
scene("story_wolf", "k56lm", [(72, 8, 0.02, 1.4, "l55"), (84, 4, 0.02, 0.2, "843")], s_wolf, 43, (164, 40, 34, "vu7"))
scene("story_barrow", "kABC", [(72, 9, 0.018, 3, "BAA"), (88, 2, 0.03, 1, "DCB")], s_barrow, 47)
scene("story_camp", "kEFe", [(70, 9, 0.025, 2, "FEE"), (88, 2, 0.03, 0, "GFE")], s_camp, 53)
scene("story_kaisar", "k5l6m", [(80, 6, 0.02, 2, "l55"), (92, 2, 0.03, 0, "GFE")], s_kaisar, 59, (160, 52, 38, "5kk"))
# Второй акт: озеро, лес, кузница и солнце на цепях
def tree(im, x, y, h, flip=1, c="K5"):
    q = Pen(70, h + 4); a = 35
    q.poly([(a - 6, h + 3), (a - 3, h * 0.4), (a - 4, 4), (a + 3, 4), (a + 3, h * 0.4), (a + 7, h + 3)], c[0])
    for y0, dx, dy in ((0.12, 24, -4), (0.22, -28, -10), (0.36, 20, -14), (0.45, -18, -8)):
        q.line([(a, h * y0 + 8), (a + dx * flip * 0.6, h * y0 + dy * 0.3 + 6), (a + dx * flip, max(0, h * y0 + dy + 6))], c[0], 2); q.line([(a + dx * flip * 0.6, h * y0 + dy * 0.3 + 6), (a + dx * flip * 0.9, h * y0 + 10)], c[0])
    q.line([(a - 3, h * 0.45), (a - 4, h)], c[1]); put(im, q.im, x, y)
def s_lake(im, d, rnd):  # чёрная вода, змей поднимается
    for y in range(84, 116):
        for x in range(320):
            if (x * 3 + y * 7 + int(9 * math.sin(x * 0.07 + y))) % 23 < 5 and bay(x, y) > 0.45: im.putpixel((x, y), PAL["J" if y % 3 else "i"])
    put(im, art("aidahar", 0, 5, 2), 172, 98); d.line([(118, 97), (226, 97)], fill=PAL["j"]); d.line([(108, 100), (236, 100)], fill=PAL["h"])
    for x, h in ((14, 22), (20, 30), (27, 18), (296, 26), (304, 34), (311, 20)): d.line([(x, 110), (x + 2, 110 - h)], fill=PAL["8"]); d.line([(x + 2, 110 - h), (x + 2, 104 - h)], fill=PAL["a"], width=2)
    put(im, dim(art("hero_batyr", 0, 4, 2), "7", 0.28), 58, 112)
def s_forest(im, d, rnd):  # лица между стволами
    for x, h in ((20, 100), (66, 92), (258, 96), (304, 104)): tree(im, x, 112, h, 1 if x % 4 else -1)
    for x, y in ((44, 70), (92, 60), (232, 64), (284, 74), (112, 84), (214, 86)): put(im, dim(art("mirage", x % 4, 4, 2), "L", 0.3), x, y + 26)
    halo(im, 162, 104, 70, "MLK"); put(im, art("albasty", 0, 5, 2), 162, 108)
def s_forge(im, d, rnd):  # горн внутри медной горы
    halo(im, 160, 104, 150, "caxeN"); put(im, art("dev", 0, 5, 2), 160, 110)
    q = Pen(34, 18); q.poly([(1, 2), (32, 2), (27, 8), (20, 9), (22, 16), (9, 16), (12, 9), (4, 7)], "6"); q.line([(1, 2), (32, 2)], "v"); q.line([(8, 1), (24, 1)], "g", 2); put(im, outline(q.im), 218, 112); blaze(im, 88, 108, 1); blaze(im, 268, 106, 1)
    for x0, x1 in ((0, 70), (320, 250)):
        for i in range(12):
            k = i / 11; x = x0 + (x1 - x0) * k; y = 6 + math.sin(k * 3) * 22; d.ellipse([x - 3, y - 2, x + 3, y + 2], outline=PAL["b" if i % 2 else "a"])
def s_chain(im, d, rnd):  # разорванная цепь, внизу свет солнца
    halo(im, 160, 100, 150, "dcbaO")
    for x0, y0, x1, y1 in ((0, 14, 118, 74), (320, 10, 204, 72), (60, 0, 132, 58), (262, 0, 190, 58)):
        for i in range(15):
            k = i / 14; x = x0 + (x1 - x0) * k; y = y0 + (y1 - y0) * k + math.sin(k * 3.1) * 9; d.ellipse([x - 5, y - 3, x + 5, y + 3], outline=PAL["k"], width=2); d.ellipse([x - 4, y - 2, x + 4, y + 2], outline=PAL["v" if i % 2 else "u"])
    put(im, dim(art("hero_batyr", 0, 4, 2), "7", 0.2), 112, 110)
scene("story_lake", "kHIJ", [(70, 8, 0.02, 1, "IHH"), (86, 1, 0.05, 1, "IHH")], s_lake, 61, (240, 28, 18, "5kk"))
scene("story_forest", "kKLM", [(78, 5, 0.03, 1, "LKK"), (98, 2, 0.04, 0, "MLK")], s_forest, 67)
scene("story_forge", "kNOP", [(66, 14, 0.03, 1, "ONN"), (98, 2, 0.04, 0, "PON")], s_forge, 71)
scene("story_chain", "kNOa", [(84, 10, 0.02, 1.6, "ONN"), (104, 2, 0.04, 0, "PON")], s_chain, 73, (160, 92, 34, "dcb"))

# Третий акт: ущелье, зеркало, чрево и рассвет
def s_gorge(im, d, rnd):
    for s in (-1, 1):
        for k in range(4):
            x0 = 160 + s * (70 + k * 26); lit(q := Pen(320, 116), [(x0, 116), (x0 + s * 6, 60 - k * 14), (x0 + s * 26, 40 - k * 16), (x0 + s * 90, 20 - k * 16), (x0 + s * 200, 0), (x0 + s * 200, 116)], ["SRQ", "RQQ", "RQk", "Qkk"][3 - k] if s < 0 else ["RQQ", "RQk", "Qkk", "kkk"][3 - k], min(x0, x0 + s * 90), max(x0, x0 + s * 90)); im.paste(q.im, (0, 0), q.im)
    put(im, art("iron", 0, 5, 2), 160, 110)
    for i in range(26): x, y = rnd.randrange(320), rnd.randrange(20, 100); d.line([(x, y), (x + rnd.randrange(8, 26), y - 1)], fill=PAL[rnd.choice("uSv")])
    for x, f in ((74, 0), (100, 0), (222, 1), (248, 1)): put(im, dim(art("ironclad", x % 4, 4, 2, bool(f)), "Q", 0.2), x, 112)
def s_mirror(im, d, rnd):
    d.ellipse([92, -14, 228, 122], fill=PAL["T"], outline=PAL["b"], width=3); d.ellipse([97, -9, 223, 117], outline=PAL["a"])
    for i in range(24): a = i / 24 * math.tau; d.point((160 + math.cos(a) * 65, 54 + math.sin(a) * 65), fill=PAL["c"])
    halo(im, 160, 66, 58, "Vl");
    for q in ([(112, 20), (134, 6)], [(108, 34), (146, 8)], [(196, 104), (214, 84)]): d.line(q, fill=PAL["V"], width=2)
def s_womb(im, d, rnd):
    for s in (-1, 1):
        for k in range(6): x = 160 + s * (34 + k * 24); d.arc([x - 30, -10 + k * 3, x + 30, 140], 180 if s < 0 else 270, 270 if s < 0 else 360, fill=PAL["v" if k < 3 else "u"], width=4 - k // 2)
    halo(im, 160, 90, 130, "gfeX"); put(im, art("kempir", 0, 5, 2), 160, 112)
    for i in range(14): put(im, art("moth", i % 4, 4, 2), 20 + (i * 53) % 284, 24 + (i * 31) % 70) if abs(20 + (i * 53) % 284 - 160) > 56 else None
def s_free(im, d, rnd):  # солнце вырывается наружу
    halo(im, 160, 60, 230, "wdcbgfe"); d.ellipse([124, 24, 196, 96], fill=PAL["d"], outline=PAL["c"], width=3); d.ellipse([132, 32, 188, 88], outline=PAL["b"])
    for i in range(24): a = i / 24 * math.tau; d.polygon([(160 + math.cos(a + o) * r, 60 + math.sin(a + o) * r) for o, r in ((-0.09, 40), (0.09, 40), (0, 56 + i % 2 * 14))], fill=PAL["c" if i % 2 else "d"])
    for i in range(40): x, y = rnd.randrange(320), rnd.randrange(116); s = rnd.choice([2, 3]); d.rectangle([x, y, x + s, y + s], fill=PAL[rnd.choice("TWl")])
def s_dawn(im, d, rnd):  # все у костра, над степью солнце
    names = ["hero_aisulu", "hero_batyr", "hero", "hero_baksy", "hero_otshy", "hero_barys"]
    tent(im, 34, 92, 20, "zyrr", None, "f"); tent(im, 288, 92, 22, "zyrr", None, "f")
    for i, n in enumerate(names): put(im, art(n, 0, 4, 2, i > 2), 92 + i * 27 + (i > 2) * 6, 108 - abs(i - 2.5))
    for x in range(0, 320, 5): h = rnd.randrange(3, 9); d.line([(x, 115), (x + rnd.randrange(-2, 3), 115 - h)], fill=PAL[rnd.choice("890")])
    for x, y in ((60, 24), (70, 20), (80, 25), (236, 18), (246, 22)): d.line([(x - 4, y - 2), (x, y), (x + 4, y - 2)], fill=PAL["y"])
scene("story_gorge", "kQRS", [(96, 3, 0.03, 1, "SRQ")], s_gorge, 79)
scene("story_mirror", "TTUV", [(104, 1, 0.05, 1, "VUT")], s_mirror, 83)
scene("story_womb", "WWXY", [(92, 6, 0.04, 1, "YXW")], s_womb, 89)
scene("story_free", "YefgG", [(108, 3, 0.04, 1, "YXW")], s_free, 97)
scene("story_dawn", "21qrrcd", [(74, 9, 0.02, 1, "qyy"), (92, 3, 0.03, 0, "098")], s_dawn, 101, (160, 62, 30, "ddc"))

# ---------- Логотип ----------
def logo(lines, name):
    f = ImageFont.truetype(f"{ROOT}/tools/PixelifySans.ttf", 66); f.set_variation_by_axes([700])
    m = Image.new("1", (330, 124)); d = ImageDraw.Draw(m); d.fontmode = "1"
    for i, t in enumerate(lines): d.text((6, -6 + i * 54), t, font=f, fill=1)
    im = new(330, 124); mp = m.load(); px = im.load()
    for y in range(124):
        for x in range(330):
            if mp[x, y]:
                v = ((y - 8) % 54) / 48 + (bay(x, y) - 0.5) * 0.14
                c = "d" if v < 0.2 else "c" if v < 0.52 else "b" if v < 0.82 else "a"
                if y and not mp[x, y - 1]: c = "w"
                elif y < 123 and not mp[x, y + 1]: c = "a"
                px[x, y] = PAL[c]
    im = outline(im); sh = new(im.width + 3, im.height + 3)
    for y in range(im.height):
        for x in range(im.width):
            if im.getpixel((x, y))[3]:
                for k in (1, 2, 3): sh.putpixel((x + k, y + k), PAL["e"] if k < 3 else PAL["k"])
    sh.paste(im, (0, 0), im); sh.crop(sh.getbbox()).save(f"{OUT}/{name}.png")
logo(["ХАН", "ТЕНЕЙ"], "logo_ru"); logo(["SHADOW", "KHAN"], "logo_en")

# ---------- Лента орнамента ----------
b = new(48, 13); d = ImageDraw.Draw(b)
for s, x in ((1, 13), (-1, 34)): spiral(d, x, 6, 5.5, math.pi / 2, s, "b")
d.polygon([(23, 1), (28, 6), (23, 11), (18, 6)], fill=PAL["c"]); d.polygon([(23, 4), (25, 6), (23, 8), (21, 6)], fill=PAL["f"]); d.line([(0, 6), (5, 6)], fill=PAL["a"]); d.line([(41, 6), (47, 6)], fill=PAL["a"])
save(b, "ribbon")

# ---------- Добыча: золотые бляшки трёх размеров, сундук, кумыс ----------
save(outline(ascii_img([".c.", "cdb", ".b."])), "gold_1")
save(outline(ascii_img(["..c..", ".cdc.", "cdjdb", ".cib.", "..b.."])), "gold_2")
save(outline(ascii_img(["..ccc..", ".cdddb.", "cdgggdb", "cdgdgcb", "cdgggcb", ".cccbb.", "..bbb.."])), "gold_3")
save(outline(ascii_img(["...yzzzzzzzy...", "..yzcczzzccyy..", ".cccccccccccca.", ".yzzzzdddzzzyx.", ".bccccdgdcccca.", ".yzzzzdddzzzyx.", ".yzczzzczzczyx.", ".yzzzzzzzzzzyx.", ".aaaaaaaaaaaaa."])), "chest")
p = Pen(26, 24); p.ball(12.5, 12, 12, 11, "56uuvw"); p.line([(6, 8), (11, 12), (9, 18)], "5"); p.line([(17, 5), (15, 10)], "5"); p.line([(16, 15), (20, 17)], "5"); save(outline(p.im), "boulder")
save(outline(ascii_img(["..wwwwww..", ".zwwwwwwy.", "czzzzzzzyc", ".zfzfzfzy.", "..zzzzyy..", "...aaaa..."])), "kumis")
# Казы: кружки колбасы с жиром на деревянном блюде.
save(outline(ascii_img(["....fgg.......", "...fgwdf.ggf..", "..efwdwffwdgf.", ".fggfffefdwwf.", "fgwdfefggfffe.", "fwdwfafgwdfeaa", "zeffezafwdwfzz", ".yzzzzzzeffzy.", "...yyyyyyyy..."])), "kazy")

# ---------- Мелочи: малый огонь, переключатели, курсор, иконка игры ----------
save(fire(10, 15), "fire_small")
def big(im, n, k=2): im.resize((im.width * k, im.height * k), 0).save(f"{OUT}/{n}.png")
for on in (0, 1):
    q = Pen(24, 12); q.d.rectangle([0, 0, 23, 11], fill=PAL["i" if on else "5"], outline=PAL["k"]); q.d.rectangle([1, 1, 22, 10], outline=PAL["b" if on else "7"])
    x = 13 if on else 2; q.d.rectangle([x, 2, x + 8, 9], fill=PAL["c" if on else "u"]); q.line([(x, 2), (x + 8, 2)], "d" if on else "v"); q.line([(x, 9), (x + 8, 9)], "a" if on else "6"); big(q.im, "ui_on" if on else "ui_off")
q = Pen(11, 11); q.poly([(5, 0), (10, 5), (5, 10), (0, 5)], "b"); q.poly([(5, 2), (8, 5), (5, 8), (2, 5)], "c"); q.dot(5, 4, "d"); q.dot(4, 5, "d"); big(outline(q.im), "ui_grab")
big(outline(ascii_img(["d.........", "dd........", "dcd.......", "dccd......", "dcccd.....", "dccccd....", "dcccccd...", "dccccccd..", "dcccbbbbb.", "dcbcb.....", "db.bcb....", "b..bcb....", "....bb...."])), "cursor")
k = khan(0).crop((6, 0, 58, 40)); ic = Image.new("RGBA", (64, 64), PAL["l"]); d = ImageDraw.Draw(ic)
d.ellipse([5, 5, 58, 58], fill=PAL["b"], outline=PAL["k"]); d.ellipse([8, 8, 55, 55], fill=PAL["c"], outline=PAL["a"])
for i in range(20):
    a = i / 20 * math.tau; d.polygon([(31.5 + math.cos(a + o) * r, 31.5 + math.sin(a + o) * r) for o, r in ((-0.1, 23), (0.1, 23), (0, 18))], fill=PAL["a"])
ic.paste(k, (6, 24), k); d.rectangle([0, 0, 63, 63], outline=PAL["k"]); d.rectangle([1, 1, 62, 62], outline=PAL["b"]); big(ic, "icon", 4)

# ---------- Руны, места на карте и зверь из логова ----------
def rune(tones, sign):
    p = Pen(18, 24); p.shade([(3, 23), (1, 14), (2, 5), (7, 1), (12, 1), (16, 6), (17, 15), (15, 23)], "k556", 0, 18); p.line([(3, 6), (7, 2), (11, 2)], "v")
    q = ascii_img(sign); o = outline(q, tones[0]); m = new(*o.size)
    for y in range(o.height):
        for x in range(o.width):
            c = o.getpixel((x, y))
            if c[3]: m.putpixel((x, y), PAL[tones[0]] if c == PAL[tones[0]] else PAL[tones[3 if y < o.height // 2 else 2]])
    p.im.paste(m, (9 - m.width // 2, 13 - m.height // 2), m); return outline(p.im)
SIGNS = [("efgg", ["w...w", ".w.w.", "..w..", ".w.w.", "w...w", ".www.", "..w.."]), ("hijw", [".www.", "....w", "wwww.", ".....", "wwwww", "....w", ".www."]),
    ("lmno", ["..w..", ".www.", "ww.ww", "w...w", "ww.ww", ".www.", "..w.."]), ("l12w", ["..w..", "..w..", "w.w.w", ".www.", "w.w.w", "..w..", "..w.."]), ("abcd", [".www.", "w...w", "w.w.w", "w...w", ".www.", "..w..", ".www."])]
rs = [rune(t, s) for t, s in SIGNS]; r = new(rs[0].width * 5, rs[0].height)
for i, q in enumerate(rs): r.paste(q, (i * q.width, 0))
save(r, "rune")

MARK = [["...c...", "..cdc..", "..bcb..", "..bcb..", "..bcb..", ".abbba.", "aaaaaaa"], ["..b.b..", "...z...", "..yzy..", ".yzczy.", "yzcdczy", "yzzczzy", ".yyyyy."],
    [".wwwww.", "wwwwwww", "wgwwwgw", "wwwkwww", ".wwwww.", ".wkwkw.", ".w.w.w."], ["zzzzzzz", "z.jjj.z", "z.jjj.z", "z..j..z", "z.jjj.z", "z.jjj.z", "zzzzzzz"],
    [".z...z.", "zz.z.zz", "zz.z.zz", "...z...", "..zzz..", ".zzzzz.", ".zz.zz."], ["...g...", "..gg...", "..gcg..", ".gcdcg.", ".gcddg.", "..cdc..", "yy.y.yy"]]
r = new(9 * 6, 9)
for i, q in enumerate(MARK): r.paste(outline(ascii_img(q)), (i * 9, 0))
save(r, "marks")

# ---------- Восхождение: печать на камне и значки задач ----------
save(outline(ascii_img(["....vwwv....", "..vwwwwwwv..", ".vwwvccvwwu.", ".vwvcddcvwu.", "vwvcdggdcvwu", "vwcddggddcwu", "vwvcdggdcvwu", ".vwvcddcvuu.", ".vwwvccvwuu.", ".uvwwwwwwu5.", ".uvwbwwbwu5.", ".uvwwbbwwu5.", ".uuvwwwwuu5.", "5uuuvvuuu55.", ".5555555555."])), "seal")
TASK = [
    ["....ccccccc....", "..ccbbbbbbbcc..", ".cb.........bc.", ".cb..jjjjj..bc.", ".cb.jjjwjjj.bc.", ".cb.jjjwjjj.bc.", ".cb.jjwwwjj.bc.", ".cb.jjjwjjj.bc.", ".cb.ijjwjji.bc.", ".cb..ijjji..bc.", ".cb...iji...bc.", "..cb...i...bc..", "...ccb...bcc...", ".....ccbcc.....", ".......c......."],
    ["c......c......c", "cc....ccc....cc", "cdc..cdddc..cdc", "cddccddgddccddc", ".cddddgggddddc.", ".cbbbbbgbbbbbc.", "..wwwwwwwwwww..", ".wwwwwwwwwwwww.", ".wwgggwwwgggww.", ".wwgkgwwwgkgww.", ".wwwwwwkwwwwww.", "..wwwwkkkwwww..", "...wwwwwwwww...", "...wkwkwkwkw...", "....w.w.w.w...."],
    [".......g.......", "......gg.......", "......ggg......", "...g.ggcgg.....", "...gggcccgg.g..", "..ggcccdccggg..", "..gccddddccgg..", "..gcddwwddccg..", "..gcdwwwwddcg..", "...gcdwwwdcg...", "....gccddcg....", ".yy..gccgg..yy.", "..zzyy...yyzz..", "....zzyyyzz....", "..yyzz...zzyy.."],
    ["......vwv......", "....vwwwwwv....", "...vwwcccwwu...", "..vwwcdddcwwu..", "..vwcddgddcwu..", "..vwcdgggdcwu..", "..vwcddgddcwu..", "..vwwcdddcwwu..", "...vwwcccwwu...", "g..uvwwwwwu5..g", "gg..uvvvvu5..gg", ".gg.........gg.", "..gg.g...g.gg..", "...ggg...ggg...", ".....g...g....."],
    ["n..n...........", "nn.nn..........", "ononon....ww...", "mnonon....ww...", "nonono..wwww...", "ononon.w.www...", "nnonon...wwww..", "ononon...ww..w.", "nonono...www...", "mnonon..w..w...", "ononon.ww..ww..", "nonono.w....w..", "mnonom......ww.", "mmnmnm.........", "mmmmmm........."],
    ["b.............b", "bc...ccccc...cb", "bcb.cdddddc.bcb", ".bcbbbbbbbbbcb.", "..bnnnnnnnnnb..", "..nnnnnnnnnnn..", "..nmmmmmmmmmn..", "..ndddmmmdddn..", "..nmddmmmddmn..", "..nmmmmmmmmmn..", "...nmmwwwmmn...", "...nmwmwmwmn...", "....nmmmmmn....", ".....nnnnn.....", "......nnn......"],
    ["b.....b.b.....b", "bc...cb.bc...cb", ".bcccb...bcccb.", ".nnnnn...ggggg.", "nnnnnnn.ggggggg", "nddmddn.gddeddg", "nmdmdmn.gedeedg", "nmmmmmn.geeeeeg", ".nmwmn...geweg.", "..nnn.....ggg..", "....w.....w....", ".....w...w.....", "......w.w......", "....cc.w.cc....", "....c.w.w.c...."]]
r = new(17 * 7, 17)
for i, q in enumerate(TASK): r.paste(outline(ascii_img(q)), (i * 17, 0))
save(r, "tasks")

def slab(p, x, y, w, h, tones="56uuv"): p.shade([(x, y + h), (x + 1, y + 4), (x + w * 0.3, y), (x + w * 0.75, y + 1), (x + w, y + 5), (x + w, y + h)], tones, x - 1, x + w + 1)
def p_shrine():
    p = Pen(70, 58); p.shade([(4, 52), (14, 45), (56, 45), (66, 52), (56, 57), (14, 57)], "56uuv", 0, 74); p.line([(6, 52), (64, 52)], "5")
    slab(p, 8, 22, 12, 28); slab(p, 50, 22, 12, 28); slab(p, 26, 4, 18, 46)
    for x in (14, 56): p.line([(x - 3, 29), (x - 1, 29)], "c"); p.line([(x + 1, 29), (x + 3, 29)], "c"); p.line([(x, 29), (x, 33)], "5"); p.line([(x - 2, 37), (x + 2, 37)], "5")
    p.ball(35, 14, 6, 6, "abcd"); p.ball(35, 14, 3, 3, "efg"); spiral(p.d, 31, 29, 4, 0, 1, "c"); spiral(p.d, 39, 29, 4, math.pi, -1, "c"); p.line([(35, 22), (35, 44)], "b")
    p.shade([(24, 44), (46, 44), (43, 51), (27, 51)], "abcd", 22, 48); p.line([(27, 47), (43, 47)], "f")
    for x, y in ((9, 26), (60, 40), (28, 10), (43, 38)): p.dot(x, y, "9"); p.dot(x + 1, y, "8")
    return outline(p.im)
save(p_shrine(), "place_shrine")
def p_trader():
    p = Pen(76, 56); p.shade([(6, 48), (12, 22), (34, 4), (56, 22), (62, 48)], "5l66", 2, 70); p.poly([(26, 48), (34, 18), (42, 48)], "k"); p.poly([(26, 48), (34, 18), (30, 48)], "e")
    for x in (12, 20, 48, 56): p.line([(34, 5), (x, 47)], "l")
    p.line([(11, 23), (57, 23)], "b", 2); p.line([(6, 48), (62, 48)], "b", 2)
    for x in range(14, 56, 5): p.poly([(x, 25), (x + 4, 25), (x + 2, 29)], "f")
    p.line([(34, 0), (34, 6)], "z", 2); p.poly([(35, 0), (43, 2), (35, 4)], "f")
    p.poly([(38, 55), (44, 45), (74, 45), (72, 55)], "e"); p.line([(40, 54), (71, 54)], "c"); p.line([(45, 46), (73, 46)], "f")
    for x, t in ((48, "abcd"), (57, "hijj"), (66, "abcd")): p.ball(x, 47, 3.6, 4.4, t); p.line([(x - 1, 42), (x + 1, 42)], "d")
    im = ascii_img(BAKSY, 20); im = im.crop((0, 0, 20, 22)); q = recolored(im, {"n": "6", "m": "5", "o": "7"}); p.im.paste(q, (24, 27), q)
    p.line([(66, 20), (66, 43)], "y", 2); p.line([(60, 20), (67, 20)], "y"); p.ball(60, 25, 3, 4, "bcdd"); p.line([(58, 21), (62, 21)], "a"); return outline(p.im)
def recolored(im, m):
    r = im.copy(); t = {PAL[a]: PAL[b] for a, b in m.items()}
    for y in range(r.height):
        for x in range(r.width):
            c = r.getpixel((x, y))
            if c in t: r.putpixel((x, y), t[c])
    return r
save(p_trader(), "place_trader")
def p_barrow():
    p = Pen(78, 50); p.ball(39, 46, 37, 32, "TUVVu"); p.d.rectangle([0, 47, 78, 50], fill=CLEAR)
    for pts in ([(20, 24), (26, 32), (22, 40)], [(58, 26), (52, 34), (58, 42)], [(30, 18), (34, 24)], [(46, 18), (43, 24)]): p.line(pts, "f", 2); p.line(pts, "g")
    p.poly([(29, 46), (31, 30), (39, 25), (47, 30), (49, 46)], "k"); p.line([(29, 46), (31, 30), (39, 25), (47, 30), (49, 46)], "u", 2)
    p.dot(36, 37, "g"); p.dot(37, 37, "g"); p.dot(42, 37, "g"); p.dot(43, 37, "g")
    for x, h in ((9, 16), (69, 18)):
        p.line([(x, 46), (x, 46 - h)], "y", 2); p.ball(x + 0.5, 44 - h, 4.5, 4.2, "uvww"); p.dot(x - 1, 44 - h, "k"); p.dot(x + 2, 44 - h, "k"); p.line([(x - 1, 48 - h), (x + 2, 48 - h)], "v")
        for s in (-1, 1): p.line([(x + s * 4, 42 - h), (x + s * 7, 38 - h)], "v")
    return outline(p.im)
save(p_barrow(), "place_barrow")
def p_captive():
    p = Pen(40, 44); p.shade([(4, 40), (36, 40), (38, 43), (2, 43)], "xyz", 0, 40); q = ascii_img(HERO, 20); q = recolored(q, {"j": "z", "i": "y", "h": "x", "c": "z"}); p.im.paste(q, (10, 17), q)
    for x in range(4, 37, 8): p.line([(x, 8), (x, 41)], "z", 2); p.line([(x + 1, 9), (x + 1, 40)], "y")
    for y in (8, 25): p.line([(3, y), (37, y)], "z", 2); p.line([(3, y + 1), (37, y + 1)], "x")
    for x in (3, 19, 35): p.poly([(x, 8), (x + 2, 1), (x + 4, 8)], "v")
    p.ball(20, 26, 3, 3, "abcd"); p.dot(20, 26, "k"); return outline(p.im)
save(p_captive(), "place_captive")
def p_lair():
    p = Pen(92, 60); p.shade([(2, 56), (6, 34), (18, 16), (36, 6), (56, 4), (74, 18), (86, 36), (90, 56)], "56uuv", 0, 96)
    p.poly([(26, 56), (28, 36), (38, 24), (54, 24), (64, 36), (66, 56)], "k"); p.line([(26, 56), (28, 36), (38, 24), (54, 24), (64, 36), (66, 56)], "5", 3)
    for q in ([(12, 34), (18, 40), (14, 50)], [(74, 26), (70, 34), (78, 42)], [(44, 8), (48, 16)], [(24, 18), (28, 24)]): p.line(q, "5"); p.line([(x + 1, y) for x, y in q], "v")
    for x, y in ((16, 24), (22, 18), (60, 8), (78, 32), (8, 44)): p.line([(x, y), (x + 5, y - 1)], "9"); p.dot(x + 2, y - 2, "0")
    for x, y in ((20, 55), (68, 56), (58, 58)): p.line([(x, y), (x + 8, y - 2)], "w"); p.dot(x, y - 1, "w"); p.dot(x + 8, y - 3, "w")
    p.ball(76, 53, 4, 3.4, "uvww"); p.dot(75, 53, "k"); p.dot(78, 53, "k"); return outline(p.im)
save(p_lair(), "place_lair")
def p_fire(i):
    p = Pen(38, 38)
    for x, y in ((4, 32), (11, 35), (19, 36), (27, 35), (33, 32)): p.ball(x, y - 1, 3.6, 2.8, "56uv")
    p.line([(9, 32), (28, 26)], "y", 3); p.line([(28, 32), (9, 26)], "z", 3); p.dot(28, 26, "r"); p.dot(9, 26, "r")
    f = Image.open(f"{OUT}/fire.png"); w = f.width // 6; q = f.crop((i * w, 0, i * w + w, f.height)); p.im.paste(q, (19 - w // 2, 5), q); o = outline(p.im); return o
fr = [p_fire(i) for i in range(6)]; r = new(fr[0].width * 6, fr[0].height)
for i, q in enumerate(fr): r.paste(q, (i * q.width, 0))
save(r, "place_fire")
def bear(i, sleep=False):
    p = Pen(66, 46); b = [0, -1, 0, 1][i]; st = [0, 5, 1, -4][i]
    if sleep:
        p.ball(32, 33, 27, 12, "xyyzq"); p.ball(24, 28, 14, 9, "xyzq"); p.ball(52, 37, 9, 7, "xyzq"); p.ball(48, 30, 3, 3, "xyz"); p.ball(60, 40, 4, 3, "yzqr"); p.line([(51, 37), (55, 38)], "k"); p.dot(63, 39, "k")
        for x in (12, 20, 28): p.line([(x, 24), (x + 4, 21)], "q")
        p.line([(38, 43), (46, 43)], "x", 2); return outline(p.im)
    for x, k, t in ((14, -st, "5xx"), (44, st, "5xx"), (20, st, "xyz"), (50, -st, "xyz")):
        p.shade([(x - 5, 26 + b), (x + 5, 26 + b), (x + 5 + k, 43), (x - 4 + k, 43)], t, x - 6, x + 7)
        for c in (-3, 0, 3): p.dot(x + k + c + 1, 43, "w")
    p.shade([(5, 20 + b), (12, 10 + b), (26, 8 + b), (36, 4 + b), (48, 8 + b), (53, 20 + b), (48, 32 + b), (28, 34 + b), (9, 31 + b)], "xyyzz", 60, 4)
    p.ball(36, 11 + b, 11, 8, "yyzq"); p.ball(4, 21 + b, 3, 3, "xyz")
    for x, y in ((14, 12), (20, 10), (27, 9), (33, 5), (40, 5)): p.line([(x, y + b), (x + 4, y - 1 + b)], "q")
    for x, y in ((16, 22), (24, 26), (34, 22), (28, 18)): p.line([(x, y + b), (x + 3, y + 3 + b)], "x")
    p.line([(20, 14 + b), (28, 24 + b)], "f"); p.line([(24, 13 + b), (32, 23 + b)], "f")
    p.ball(54, 15 + b, 9, 8, "xyzzq"); p.ball(49, 7 + b, 3, 3, "xyz"); p.ball(57, 7 + b, 3, 3, "yzq"); p.poly([(58, 13 + b), (65, 16 + b), (65, 20 + b), (57, 22 + b)], "q"); p.line([(59, 14 + b), (64, 16 + b)], "r")
    p.poly([(63, 15 + b), (65, 15 + b), (65, 17 + b)], "k"); p.poly([(56, 22 + b), (64, 21 + b), (61, 25 + b)], "e"); p.dot(58, 22 + b, "w"); p.dot(62, 22 + b, "w"); p.line([(55, 12 + b), (58, 13 + b)], "k"); p.dot(56, 13 + b, "g"); p.dot(57, 13 + b, "c")
    return outline(p.im)
sheet([bear(i) for i in range(4)] + [bear(0, True)], "bear")
def boar(i, sleep=False):
    p = Pen(62, 42); b = [0, -1, 0, 1][i]; st = [0, 5, 1, -4][i]
    if sleep:
        p.ball(28, 30, 25, 11, "5xyyz"); p.ball(49, 34, 10, 7, "5xyz")
        for x in range(8, 44, 4): p.line([(x, 22 - (x > 12) * 2), (x - 3, 17 - (x > 12) * 2)], "5", 2)
        p.poly([(57, 31), (61, 33), (61, 38), (56, 39)], "q"); p.line([(54, 38), (57, 33)], "w", 2); p.line([(48, 33), (52, 34)], "k"); p.poly([(42, 28), (46, 24), (49, 30)], "x"); return outline(p.im)
    for x, k, t in ((13, -st, "55x"), (40, st, "55x"), (18, st, "5xy"), (45, -st, "5xy")): p.shade([(x - 4, 25 + b), (x + 4, 25 + b), (x + 3 + k, 40), (x - 2 + k, 40)], t, x - 5, x + 6); p.line([(x - 2 + k, 40), (x + 3 + k, 40)], "u")
    p.shade([(3, 18 + b), (9, 11 + b), (24, 8 + b), (38, 6 + b), (48, 11 + b), (50, 24 + b), (42, 31 + b), (22, 32 + b), (7, 28 + b)], "5xxyz", 56, 2)
    for x in range(8, 46, 4): p.line([(x, 12 + b - (x > 20) * 3), (x - 4, 5 + b - (x > 20) * 3)], "5" if x % 8 else "a", 2)
    p.line([(2, 18 + b), (0, 24 + b)], "y", 2); p.line([(20, 15 + b), (26, 25 + b)], "f"); p.line([(25, 14 + b), (31, 24 + b)], "f")
    p.shade([(42, 10 + b), (51, 11 + b), (60, 22 + b), (59, 28 + b), (49, 30 + b), (41, 25 + b)], "xyyzq", 62, 40); p.poly([(43, 12 + b), (42, 3 + b), (49, 10 + b)], "x"); p.line([(43, 5 + b), (46, 10 + b)], "q")
    p.poly([(57, 20 + b), (61, 21 + b), (61, 28 + b), (57, 28 + b)], "r"); p.dot(60, 23 + b, "k"); p.dot(60, 26 + b, "k"); p.line([(51, 28 + b), (55, 27 + b), (57, 18 + b)], "w", 2); p.line([(54, 28 + b), (57, 22 + b)], "v"); p.line([(48, 15 + b), (52, 17 + b)], "k"); p.dot(50, 17 + b, "g"); p.dot(51, 17 + b, "c")
    return outline(p.im)
sheet([boar(i) for i in range(4)] + [boar(0, True)], "boar")
def eagle(i, sleep=False):
    p = Pen(76, 50)
    if sleep:
        p.shade([(26, 46), (24, 26), (30, 14), (44, 14), (50, 26), (48, 46)], "NOPab", 54, 22); p.ball(38, 14, 8, 7, "abcd"); p.poly([(43, 14), (50, 18), (43, 20)], "c"); p.line([(39, 13), (43, 13)], "k")
        for y in (24, 30, 36): p.line([(30, y), (37, y + 4), (44, y)], "O")
        p.line([(32, 47), (36, 47)], "c", 2); p.line([(40, 47), (44, 47)], "c", 2); return outline(p.im)
    u = [-8, 0, 9, 0][i]
    p.poly([(32, 34), (44, 34), (46, 47), (38, 44), (30, 47)], "O"); p.line([(38, 35), (38, 44)], "w")
    for s in (-1, 1):
        w = [(38 + s * 6, 20), (38 + s * 18, 12 + u), (38 + s * 37, 16 + u * 1.5), (38 + s * 33, 26 + u), (38 + s * 24, 32 + u * 0.6), (38 + s * 8, 34)]; p.shade(w, "NOPab", 38 + s * 38, 38 + s * 4) if s < 0 else p.shade(w, "baPON"[::-1], 80, 40)
        p.line(w[:3], "c", 2)
        for k in range(5): x = 38 + s * (13 + k * 5); p.line([(x, 20 + u * (0.3 + k * 0.2)), (x + s * 2, 31 + u * (0.4 + k * 0.17) - k)], "N")
    p.shade([(32, 16), (44, 16), (46, 32), (38, 38), (30, 32)], "Pabbc", 48, 28)
    for y in (22, 27, 32): p.line([(34, y), (38, y + 3), (42, y)], "O")
    p.ball(39, 11, 7, 7, "bcdw"); p.poly([(44, 9), (52, 12), (50, 17), (44, 15)], "c"); p.line([(50, 14), (50, 17)], "k"); p.dot(42, 9, "k"); p.dot(43, 9, "g"); p.line([(40, 7), (44, 8)], "a")
    p.line([(34, 37), (32, 43)], "c", 2); p.line([(42, 37), (44, 43)], "c", 2)
    return outline(p.im)
sheet([eagle(i) for i in range(4)] + [eagle(0, True)], "eagle")
def giant(i, sleep=False):
    p = Pen(60, 64); b = [0, 1, 0, 1][i]; w = [0, 3, 0, -3][i]
    if sleep:
        lit(p, [(8, 62), (10, 38), (20, 30), (40, 30), (50, 38), (52, 62)], "xyzq", 56, 4); lit(p, [(18, 32), (22, 22), (38, 22), (42, 32), (38, 42), (22, 42)], "Pqqr", 44, 16); p.line([(25, 32), (35, 32)], "k", 2); p.line([(26, 38), (34, 38)], "O"); p.line([(12, 52), (30, 58), (48, 52)], "q", 6); p.poly([(22, 22), (30, 17), (38, 22)], "5"); return outline(p.im)
    for x, o in ((18, w), (33, -w)): up = max(0, o); lit(p, [(x, 46), (x + 10, 46), (x + 11, 62 - up), (x - 2, 62 - up)], "OPq", x + 12, x - 4); p.line([(x - 2, 62 - up), (x + 11, 62 - up)], "x", 2)
    lit(p, [(11, 25 + b), (49, 25 + b), (51, 40 + b), (45, 51), (15, 51), (9, 40 + b)], "OPqqr", 56, 4); lit(p, [(13, 38 + b), (47, 38 + b), (50, 53), (40, 50), (34, 56), (26, 50), (18, 55), (11, 51)], "xyz", 54, 10); p.line([(12, 39 + b), (48, 39 + b)], "a", 2); p.line([(14, 25 + b), (40, 39 + b)], "y", 3)
    p.line([(20, 31 + b), (28, 33 + b)], "P"); p.line([(33, 33 + b), (41, 31 + b)], "O")
    lit(p, [(18, 12 + b), (22, 5 + b), (38, 5 + b), (42, 12 + b), (41, 22 + b), (36, 29 + b), (24, 29 + b), (19, 22 + b)], "OPqqr", 46, 14)
    p.poly([(18, 11 + b), (21, 3 + b), (30, 0 + b), (39, 3 + b), (42, 11 + b), (36, 7 + b), (30, 9 + b), (24, 7 + b)], "5"); p.ball(30, 15 + b, 6, 4.6, "vwww"); p.ball(31, 15 + b, 3, 3.4, "efgc"); p.dot(31, 15 + b, "k"); p.line([(23, 11 + b), (37, 11 + b)], "N", 2)
    p.line([(24, 23 + b), (36, 23 + b)], "k", 2); p.dot(26, 23 + b, "w"); p.dot(30, 24 + b, "w"); p.dot(34, 23 + b, "w")
    lit(p, [(6, 26 + b), (14, 25 + b), (13, 44 + b), (5, 44 + b)], "Pqqr", 16, 2); p.ball(9, 46 + b, 5, 4, "Pqr"); lit(p, [(46, 25 + b), (54, 26 + b), (55, 40 + b), (47, 41 + b)], "OPq", 56, 44); p.ball(51, 42 + b, 5, 4, "OPq")
    lit(p, [(49, 44 + b), (53, 44 + b), (58, 8 + b), (48, 10 + b)], "xyz", 60, 46)
    for x, y in ((49, 14), (57, 18), (50, 22), (56, 27)): p.line([(x, y + b), (x + (3 if x > 53 else -3), y - 2 + b)], "v")
    return outline(p.im)
sheet([giant(i) for i in range(4)] + [giant(0, True)], "giant")
def magpie(i):
    p = Pen(30, 22); u = [-7, -1, 6, -1][i]
    p.poly([(9, 10), (0, 13), (2, 15), (10, 13)], "i"); p.line([(0, 13), (9, 10)], "B", 2); p.ball(14, 11, 6, 4.5, "Bvww"); p.poly([(8, 9), (16, 7), (19, 9), (10, 11)], "A")
    p.poly([(10, 9), (17, 9), (14, 9 + u * 1.3), (7, 10 + u * 1.5)], "B"); p.poly([(12, 9), (16, 9), (13, 9 + u), (10, 9 + u)], "w"); p.line([(17, 9), (14, 9 + u * 1.3)], "i")
    p.ball(21, 7, 4, 3.8, "AABC"); p.poly([(24, 6), (29, 8), (24, 9)], "u"); p.dot(22, 6, "c"); p.dot(23, 6, "k")
    return outline(p.im)
sheet([magpie(i) for i in range(4)], "magpie")
def claw(i):
    p = Pen(34, 32); b = [0, 1, 0, 1][i]; s = [0, 2, 0, -2][i]
    p.line([(14, 25), (13 + s, 31)], "q", 2); p.line([(19, 25), (20 - s, 31)], "q", 2)
    lit(p, [(12, 13 + b), (21, 13 + b), (25, 27), (17, 29), (8, 27)], "efff", 28, 4); p.line([(17, 14 + b), (17, 28)], "b"); p.line([(9, 26), (24, 26)], "c")
    p.poly([(10, 5 + b), (16, 1 + b), (22, 5 + b), (24, 18 + b), (21, 15 + b), (12, 15 + b), (8, 19 + b)], "5"); p.line([(11, 6 + b), (9, 17 + b)], "7"); p.ball(17, 9 + b, 4, 4.6, "qrrr"); p.line([(14, 8 + b), (16, 9 + b)], "k"); p.line([(18, 9 + b), (20, 8 + b)], "k"); p.dot(15, 10 + b, "g"); p.dot(19, 10 + b, "g"); p.line([(15, 12 + b), (19, 12 + b)], "e"); p.line([(13, 4 + b), (21, 4 + b)], "c")
    for q in (-1, 1):
        x = 17 + q * 10; p.line([(17 + q * 4, 15 + b), (x, 17 + b)], "r", 2)
        for k in (-3, 0, 3): p.line([(x, 17 + b), (x + q * 5, 20 + b + k + (s if q > 0 else -s) / 2)], "c"); p.dot(x + q * 5, 20 + b + k, "d")
        p.ball(x, 17 + b, 1.8, 1.8, "abc")
    return outline(p.im)
sheet([claw(i) for i in range(4)], "claw")

# ---------- Облики героев за мастерство и подвиги: другой цвет одежды ----------
LOOKS = {"mergen": [{"h": "B", "i": "1", "j": "2"}, {"h": "a", "i": "b", "j": "c", "c": "w"}, {"h": "e", "i": "f", "j": "g"}], "aisulu": [{"e": "h", "f": "i", "g": "j"}, {"e": "l", "f": "m", "g": "o"}, {"e": "u", "f": "v", "g": "w"}],
    "baksy": [{"m": "8", "n": "9", "o": "0"}, {"m": "e", "n": "f", "o": "r"}, {"m": "B", "n": "1", "o": "2"}], "batyr": [{"u": "a", "v": "b", "w": "c", "b": "v", "c": "w"}, {"u": "5", "v": "6", "w": "7", "e": "h", "f": "i", "g": "j"}, {"u": "l", "v": "m", "w": "o", "e": "b", "f": "c", "g": "d"}],
    "otshy": [{"e": "B", "f": "1", "g": "2"}, {"e": "5", "f": "6", "g": "7", "c": "j", "d": "w"}, {"e": "h", "f": "i", "g": "j"}], "barys": [{"w": "c", "v": "b", "u": "a", "B": "e", "C": "f", "D": "g"}, {"w": "7", "v": "6", "u": "o", "B": "l", "C": "m", "D": "n"}, {"w": "7", "v": "6", "u": "5", "B": "h", "C": "i", "D": "j"}],
    "kobyz": [{"8": "l", "9": "m", "0": "n"}, {"8": "e", "9": "f", "0": "g", "w": "7", "v": "6", "u": "5"}, {"8": "B", "9": "1", "0": "2", "w": "d", "v": "c", "u": "b"}],
    "tomiris": [{"w": "7", "v": "6", "u": "5", "f": "1", "g": "2", "e": "B"}, {"w": "r", "v": "q", "u": "y", "e": "h", "f": "i", "g": "j"}, {"w": "d", "v": "c", "u": "b", "f": "n", "g": "o", "e": "m"}]}
for n, sets in LOOKS.items():
    src = Image.open(f"{OUT}/hero{'' if n == 'mergen' else '_' + n}.png").convert("RGBA"); half = src.height // 2
    for i, m in enumerate(sets):
        r = src.copy(); r.paste(recolored(src.crop((0, 0, src.width, half)), m), (0, 0)); r.save(f"{OUT}/hero_{n}_{i + 2}.png")

# ---------- Камни, деревья и руины девяти земель (scripts/scenery.gd) ----------
def pr_rock(t, cap=None, seed=1):
    p = Pen(38, 30); r = random.Random(seed); j = lambda: r.randint(-1, 1)
    p.shade([(2, 29), (1, 20 + j()), (6, 10 + j()), (14, 4 + j()), (24, 3 + j()), (32, 10 + j()), (36, 20 + j()), (35, 29)], t, 3, 36)
    p.shade([(6, 11), (14, 5), (24, 4), (27, 9), (17, 13)], t[2:] + t[-1], 6, 30); p.shade([(23, 29), (25, 16), (31, 12), (35, 21), (34, 29)], t[:2], 22, 38)
    p.line([(17, 13), (15, 20), (18, 26)], t[0]); p.line([(27, 9), (25, 16)], t[0]); p.line([(7, 20), (11, 23)], t[0])
    if cap:
        p.poly([(5, 12), (14, 4), (24, 3), (31, 9), (26, 9), (22, 7), (18, 10), (13, 8), (9, 12)], cap[0]); p.line([(9, 9), (14, 4), (23, 3)], cap[1])
    return outline(p.im)
def pr_tree(t, leaf=None, seed=1):
    p = Pen(58, 66); r = random.Random(seed)
    if leaf:
        for x, y, a in ((16, 26, 13), (43, 25, 13), (30, 17, 16)): p.ball(x, y + 3, a, a * 0.72, leaf[:2])
    p.shade([(23, 65), (26, 50), (25, 28), (28, 12), (31, 12), (33, 28), (33, 50), (37, 65), (31, 62), (28, 65)], t, 23, 37)
    for a in ([(27, 34), (18, 26), (10, 24)], [(18, 26), (15, 17)], [(31, 30), (40, 21), (49, 19)], [(40, 21), (42, 12)], [(29, 16), (26, 5)], [(30, 18), (35, 7)]): p.line(a, t[1], 2)
    if leaf:
        for x, y, a in ((14, 22, 11), (44, 21, 12), (29, 12, 14), (21, 31, 8), (38, 30, 8)): p.ball(x, y, a, a * 0.7, leaf)
        for _ in range(26):
            x, y = r.randint(5, 53), r.randint(3, 34)
            if p.im.getpixel((x, y))[3]: p.dot(x, y, leaf[-1]); p.dot(x + 1, y, leaf[1])
    return outline(p.im)
def pr_slab(t, sign, snow=None):
    p = Pen(26, 44); p.shade([(3, 43), (4, 9), (8, 3), (17, 1), (22, 6), (23, 43)], t, 3, 24); p.shade([(19, 43), (18, 6), (22, 6), (23, 43)], t[:2], 18, 24)
    p.line([(12, 11), (12, 32)], sign); p.line([(8, 16), (12, 12), (16, 16)], sign); p.line([(8, 23), (16, 23)], sign); p.line([(8, 30), (12, 34), (16, 30)], sign); p.line([(4, 26), (8, 28), (7, 33)], t[0])
    if snow: p.poly([(4, 9), (8, 3), (17, 1), (22, 6), (17, 5), (13, 7), (8, 6)], snow[0]); p.line([(8, 3), (17, 1)], snow[1])
    return outline(p.im)
def pr_totem():
    p = Pen(34, 62); p.shade([(15, 61), (15, 8), (18, 8), (18, 61)], "xyz", 14, 19); p.line([(4, 14), (29, 14)], "y", 2); p.line([(4, 13), (29, 13)], "z")
    for x, n in ((5, 22), (27, 19)):
        for i in range(4): p.line([(x + i - 1, 15), (x + i - 2 + i % 2, 15 + n - i * 2)], "5e6f"[i])
    p.shade([(10, 30), (23, 30), (22, 46), (19, 42), (16, 49), (13, 43), (10, 46)], "eeff", 9, 24); p.line([(13, 35), (16, 39), (20, 35)], "c")
    p.ball(16, 7, 6, 5, "uvw"); p.poly([(13, 10), (20, 10), (18, 14), (15, 14)], "v"); p.dot(14, 7, "k"); p.dot(18, 7, "k"); p.line([(10, 5), (7, 1)], "v"); p.line([(22, 5), (25, 1)], "v")
    p.poly([(9, 61), (12, 56), (22, 56), (25, 61)], "u"); p.line([(12, 56), (22, 56)], "v"); return outline(p.im)
def pr_ore():
    im = pr_rock("NOPq", seed=6); p = Pen(im.width, im.height + 8); p.im.paste(im, (0, 8))
    for x, y, w, h, t in ((11, 10, 6, 15, "abc"), (19, 3, 7, 20, "bcd"), (27, 12, 5, 13, "abc")): p.shade([(x, y + h), (x, y + 4), (x + w / 2, y), (x + w, y + 4), (x + w, y + h)], t, x + w, x); p.line([(x + w // 2, y + 1), (x + w // 2, y + h - 2)], t[2])
    return outline(p.im, pad=1)
def pr_spike():
    p = Pen(36, 46); p.poly([(2, 45), (8, 38), (28, 38), (34, 45)], "Q")
    for x, h, k, t in ((8, 24, -5, "QRu"), (26, 28, 5, "QRS"), (17, 42, 1, "RSv")): p.shade([(x - 5, 45), (x + k, 45 - h), (x + 5, 45)], t, x + 5, x - 5); p.line([(x + k, 45 - h), (x - 2, 43)], t[2])
    p.line([(12, 30), (22, 27)], "a"); p.dot(13, 31, "b"); return outline(p.im)
def pr_mirror():
    p = Pen(30, 54); p.shade([(6, 53), (3, 20), (12, 1), (20, 7), (26, 26), (23, 53)], "TVmno", 25, 4); p.poly([(8, 46), (6, 21), (12, 6), (15, 10), (12, 46)], "o"); p.line([(10, 40), (9, 20), (12, 9)], "w")
    p.line([(20, 7), (17, 28), (23, 53)], "V"); p.line([(17, 28), (12, 46)], "m"); p.poly([(1, 53), (6, 45), (10, 53)], "m"); p.poly([(20, 53), (26, 42), (29, 53)], "n"); return outline(p.im)
def pr_ribs():
    p = Pen(50, 40)
    for i, (x, h) in enumerate(((7, 24), (17, 34), (28, 36), (38, 28))):
        for w, c in ((5, "u"), (3, "v"), (1, "w")): p.line([(x, 39), (x - 3, 39 - h * 0.45), (x, 39 - h * 0.8), (x + 8, 39 - h)], c, w)
    p.shade([(1, 39), (6, 33), (44, 33), (49, 39)], "XYu", 1, 49); p.line([(6, 33), (44, 33)], "v"); return outline(p.im)
def pr_tooth():
    p = Pen(28, 46); p.shade([(4, 45), (6, 26), (12, 10), (22, 0), (20, 14), (23, 30), (24, 45)], "uvww", 24, 4); p.poly([(1, 45), (4, 36), (13, 40), (24, 35), (27, 45)], "f"); p.line([(4, 37), (13, 41), (24, 36)], "g"); p.line([(12, 34), (14, 18)], "u"); return outline(p.im)
def pr_pond(t, seed):
    """Вода лежит на земле, поэтому без контура."""
    w, h = 132, 62; im = new(w, h); f = noise(w, h, 13, seed)
    for y in range(h):
        for x in range(w):
            n = f[x, y] / 255
            d = ((x - w / 2) / (w / 2)) ** 2 + ((y - h / 2) / (h / 2)) ** 2 + (n - 0.5) * 0.5
            if d < 0.86: im.putpixel((x, y), PAL[t[0] if d > 0.78 else t[1] if d + (bay(x, y) - 0.5) * 0.2 > 0.5 else t[2]])
    d = ImageDraw.Draw(im); r = random.Random(seed)
    for _ in range(16):
        x, y = r.randint(26, w - 40), r.randint(12, h - 12)
        d.line([(x, y), (x + r.randint(4, 10), y)], fill=PAL[t[3]])
    return im
for n, im in {
    "rock_1": pr_rock("567uv", "89", 1), "tree_1": pr_tree("xyz", "3489", 1), "rock_2": pr_rock("BCuvv", "vw", 2), "slab_2": pr_slab("6uuv", "2", "vw"), "rock_3": pr_rock("EFGyq", None, 3), "totem_3": pr_totem(),
    "rock_4": pr_rock("HIJuv", "8j", 4), "slab_4": pr_slab("HIJu", "j"), "tree_5": pr_tree("EKx", "lLMm", 5), "rock_5": pr_rock("KLM7u", "8g", 5), "rock_6": pr_rock("NOPyq", None, 9), "ore_6": pr_ore(),
    "rock_7": pr_rock("QRSuv", None, 7), "spike_7": pr_spike(), "rock_8": pr_rock("TUVmn", "no", 8), "mirror_8": pr_mirror(), "ribs_9": pr_ribs(), "tooth_9": pr_tooth(),
    "pond_1": pr_pond("4HIJ", 1), "pond_4": pr_pond("HAHi", 4), "pond_5": pr_pond("KAHJ", 5)}.items(): save(im, "prop_" + n)

# ---------- Кадры замаха и удара: наклон готовых фигур. Держим в самом конце, раньше листы ещё без них ----------
def posed(f, dx, crouch, legs):
    """Сдвигает строки тем сильнее, чем они выше; ноги ниже legs стоят на месте."""
    r = new(*f.size); foot = f.getbbox()[3] if f.getbbox() else f.height; line = foot * legs
    for y in range(f.height):
        k = max(0, 1 - y / line); off = round(dx * k ** 0.8) if y < line else 0; to = y + (crouch if y < line - 1 else 0)
        row = f.crop((0, y, f.width, y + 1)); r.paste(row, (off, to), row)
    return r
def add_poses(name, cols, lean, crouch=1, legs=0.8, every=False):
    s = Image.open(f"{OUT}/{name}.png").convert("RGBA"); w, h = s.width // cols, s.height // 2; pad = lean + 1; W = w + pad * 2; fr = []
    for i in range(cols):
        f = new(W, h); f.paste(s.crop((i * w, 0, i * w + w, h)), (pad, 0)); fr.append(f)
    src = fr[:4] if every else [fr[1]]
    sheet(fr + [posed(f, lean, 0, legs) for f in src] + [posed(f, -lean, crouch, legs) for f in src] if every else fr + [posed(fr[1], -lean, crouch, legs), posed(fr[1], lean, 0, legs)], name)
for n in ("", "_aisulu", "_baksy", "_batyr", "_otshy", "_barys", "_kobyz", "_tomiris"): add_poses("hero" + n, 4, 2, every=True)
for n in LOOKS:
    for i in (2, 3, 4): add_poses(f"hero_{n}_{i}", 4, 2, every=True)
for n in ("shade", "bones", "moth", "raider", "archer", "wolf", "imp", "guard", "shaman", "viper", "mirage", "ironclad", "magpie", "claw", "horseman", "banner"): add_poses(n, 4, 2)
add_poses("brute", 4, 4); add_poses("bear", 5, 4); add_poses("boar", 5, 4); add_poses("eagle", 5, 4); add_poses("giant", 5, 4)
for n in ["alpha", "stone", "khan", "aidahar", "albasty", "dev", "iron", "kempir", "kempir_2", "kempir_3"] + ["shadow_" + a for a in ("bow", "knives", "staff", "mace", "pot", "claws", "kobyz", "lance")]: add_poses(n, 5, 6, 2)
