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
for rows, name, lg in ((AISULU, "aisulu", "xyz"), (BAKSY, "baksy", "56z"), (BATYR, "batyr", "5uv"), (OTSHY, "otshy", "xyz"), (BARYS, "barys", "5BC")):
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

# ---------- Оружие: рисуется остриём вправо ----------
def save(im, n): im.save(f"{OUT}/{n}.png")
save(outline(ascii_img(["...bc.......", ".....zz.....", "......zy....", ".......zy...", "........zy..", "........zz..", "........cb..", "........cb..", "........zz..", "........zy..", ".......zy...", "......zy....", ".....zz.....", "...bc......."])), "bow")
save(outline(ascii_img(["................ww", ".............wwwv.", "..c.......vvwwvv..", "yzcbvvvvvwwwvvu...", "yybcuuvvvvvuu.....", "..c..............."])), "saber")
g = Pen(52, 15); g.line([(0, 7), (36, 7)], "z", 2); g.line([(0, 8), (36, 8)], "y")
for x in (4, 14, 24): g.line([(x, 6), (x, 9)], "c")
g.poly([(34, 7), (38, 2), (46, 1), (51, 6), (44, 9), (36, 10)], "o"); g.poly([(36, 8), (44, 8), (50, 6), (44, 10), (36, 11)], "n"); g.line([(38, 2), (46, 1), (51, 6)], "w"); g.poly([(33, 5), (36, 5), (36, 11), (33, 11)], "b"); g.line([(35, 11), (34, 14)], "g", 2)
save(outline(g.im), "glaive")
save(outline(ascii_img(["............c..", "gw..........cc.", "wgzzzzzzzzzzcdd", "gw..........cc.", "............c.."])), "arrow")
p = Pen(15, 21); p.shade([(1, 2), (7, 0), (13, 2), (14, 12), (7, 20), (0, 12)], "efff", 14, 0); p.line([(1, 2), (7, 0), (13, 2), (14, 12), (7, 20), (0, 12), (1, 2)], "b"); p.line([(7, 2), (7, 18)], "a"); p.line([(2, 9), (12, 9)], "a"); p.ball(7, 9, 3, 3, "abcd")
save(outline(p.im), "shield")
save(outline(ascii_img(["..............vw..", "..............vvw.", "zyzzzzzzzzzzzzcvww", "..............vvw.", "..............vw.."])), "spear")
p = Pen(15, 15); p.ball(7, 7, 7, 7, "yzrr"); p.d.ellipse([0, 0, 14, 14], outline=PAL["a"]); p.line([(7, 3), (7, 11)], "f"); p.line([(3, 7), (11, 7)], "f"); p.dot(7, 7, "c")
save(outline(p.im), "drum")
save(outline(ascii_img(["..bcc...", ".b...c..", "......c.", "......c.", "bcccccd.", "......c.", "......c.", ".b...c..", "..bcc..."])), "hookhead")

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
def icons():
    raw = Image.open(f"{ROOT}/tools/icons_raw.png").convert("RGBA"); ids = open(f"{ROOT}/tools/icons.txt").read().split()
    special = {"hook": "abcd", "wall": "efgc", "push": "hijw", "frost": "l12w", "chain": "lnow", "tornado": "hijw", "drum": "aqgr", "rain": "8900", "idol": "5uvw", "swap": "emow", "mark": "efgw", "dash": "abcd",
        "mirror": "l12w", "hourglass": "abcd", "flint": "efgc", "shard": "h12w", "string": "abcd", "bone": "uvww", "cloak": "hijw", "bell": "abcd", "bowl": "efgr", "fang": "uvww", "staff": "yzrd", "stone": "5uvw",
        "eye": "mnow", "storm": "1gcd", "tengri": "12dw", "samruk": "fgcd", "wolf": "efgw", "crown": "abcd"}
    out = new(26 * len(ids), 26)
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
        out.paste(outline(r), (i * 26, 0))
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

def menu():
    W, H = 640, 360; im = Image.new("RGBA", (W, H)); px = im.load(); cx, cy = 455, 158; rnd = random.Random(11); n = noise(W, H, 40, 21)
    sky = "k5l6m" "ef"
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
                px[x, y] = PAL["f" if v < 0.28 else "g" if v < 0.52 else "b" if v < 0.72 else "c"]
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
    range_(226, 20, 0.021, 0.5, "mll"); range_(258, 11, 0.013, 2.2, "l55")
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
    range_(298, 7, 0.017, 4.0, "5kk")
    for x, y, s in ((58, 291, 1.0), (118, 297, 0.8), (572, 290, 0.9)):  # юрты
        w = int(26 * s); h = int(15 * s); q = Pen(w * 2 + 4, h * 2 + 8)
        q.shade([(1, h * 2 + 4), (1, h + 4), (w + 1, 3), (w * 2 + 1, h + 4), (w * 2 + 1, h * 2 + 4)], "5l67", 0, w * 2); q.line([(1, h + 4), (w * 2 + 1, h + 4)], "f", 2)
        for k in range(2, w * 2, 6): q.dot(k, h + 4, "c")
        q.d.rectangle([w - 3, h + 8, w + 4, h * 2 + 4], fill=PAL["a"]); q.d.rectangle([w - 2, h + 9, w + 3, h * 2 + 4], fill=PAL["c"]); o = outline(q.im); im.paste(o, (x - w, y - h), o)
    idol = Image.open(f"{OUT}/idol.png")
    for x, y, f in ((300, 268, 0), (338, 276, 1), (590, 262, 0)): q = idol.transpose(Image.FLIP_LEFT_RIGHT) if f else idol; im.paste(q, (x, y), q)
    range_(330, 4, 0.03, 1.0, "kkk")
    for x in range(0, W, 3):  # трава на переднем плане
        h = rnd.randrange(3, 13); top = 334 + math.sin(x * 0.03 + 1) * 4; d.line([(x, 345), (x + rnd.randrange(-3, 4), top - h)], fill=PAL[rnd.choice("kkk5")])
    im.save(f"{OUT}/menu.png")
menu()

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
