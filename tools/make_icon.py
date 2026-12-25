#!/usr/bin/env python3
"""Собирает значок приложения из рисунка art/icon.png и упрощённых версий для мелких размеров.

Мелкие версии нарисованы вручную: корона, рога и красные глаза без солнца и доспеха.
Записана левая половина, правая отражается. Точка: фон.
"""
import io
import pathlib
import struct

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent
COLORS = {".": "3f2170", "k": "120c1c", "a": "8a4b1e", "b": "c98a2b", "c": "f2c14e", "d": "fff0a8", "g": "e0523f", "r": "ff8a6b",
          "u": "6d6a85", "v": "aaa6bd", "w": "f5ecd8", "l": "2e1a52", "m": "5b2f8f", "n": "9a5fe0"}

S16 = """
........
.kk.....
kwwk...k
kwwk.k.c
kwwkkckc
kwwwkccc
kkwwwbbb
.kkvvkkk
..kkkkkk
...kkgkk
...kkggk
...kkkkk
...kkkkk
..kkkkuk
.kvvukuk
kvvuukkk
"""

S24 = """
............
..kk........
.kwwk.......
.kwwk......k
kwwwk...k..c
kwwvk..kck.c
kwwvk..kcckc
kwwvvk.kcccc
kwwwvvkkcccg
.kwwwvvkcccg
.kkwwwvkbbbb
..kkwwvkaaaa
...kkkkkkkkk
.....kkkkkkk
.....kkgkkkk
.....kkgggkk
.....kkkggkk
.....kkkkkkk
.....kkkkkkk
....kkkukkuk
..kkvkkukkuk
.kvvvvkukkuk
kvvvvuukkkuk
kvvvuuukkkkk
"""

S32 = """
................
...kk...........
..kwwk..........
..kwwk..........
.kwwvk..........
.kwwvk.........k
kwwwvk.....k...c
kwwvvk....kck..c
kwwvuk....kck.kc
kwwvuuk...kcckcc
kwwwvuk...kccccc
kwwwvvukk.kccccc
.kwwwvvuukkcccgg
.kwwwwvvvukcccgg
..kwwwwvvukccccg
..kkwwwwvukbbbbb
...kkkwwvukaaaaa
.....kkkkkkkkkkk
......kkkkkkkkkk
.......kkkkkkkkk
.......kkggkkkkk
.......kkgrggkkk
.......kkkgggkkk
.......kkkkkkkkk
.......kkkkkkkkk
.......kkkkukkkk
.....kkkkkkukkuk
...kkvvkkkkukkuk
..kvvvvvkkkkkkuk
.kvvvvvuukkkkkuk
.kvvvvuuubkkkkkk
kvvvvuuukmbkkkkk
"""


def draw(half):
    rows = half.split()
    n = len(rows)
    assert all(len(r) == n // 2 for r in rows), [(i, len(r)) for i, r in enumerate(rows) if len(r) != n // 2]
    im = Image.new("RGBA", (n, n))
    for y, row in enumerate(rows):
        for x, c in enumerate(row + row[::-1]):
            im.putpixel((x, y), tuple(bytes.fromhex(COLORS[c])) + (255,))
    for x in (0, n - 1):   # срезанные углы
        for y in (0, n - 1):
            im.putpixel((x, y), (0, 0, 0, 0))
    return im


def big(im, k):
    return im.resize((im.width * k, im.height * k), Image.NEAREST)


def sizes():
    small, mid, large = draw(S16), draw(S24), draw(S32)
    full = Image.open(ROOT / "art/icon.png").convert("RGBA").resize((64, 64), Image.NEAREST)   # рисунок 64x64, увеличенный вчетверо
    return [small, mid, large, big(mid, 2), full, big(full, 2), big(full, 4)]


def ico(images, path):
    """Pillow сам пересчитывает размеры, поэтому файл собираем вручную: каждый размер из своего рисунка."""
    blobs = []
    for im in images:
        buf = io.BytesIO()
        im.save(buf, "PNG", optimize=True)
        blobs.append(buf.getvalue())
    out = struct.pack("<HHH", 0, 1, len(images))
    at = 6 + 16 * len(images)
    for im, blob in zip(images, blobs):
        out += struct.pack("<BBBBHHII", im.width % 256, im.height % 256, 0, 0, 1, 32, len(blob), at)
        at += len(blob)
    path.write_bytes(out + b"".join(blobs))


if __name__ == "__main__":
    all_sizes = sizes()
    ico(all_sizes, ROOT / "art/icon.ico")   # для файла exe: Windows сама берёт подходящий размер
    # Для окна Godot берёт размер 16 и самый крупный, а панель задач сжимает его. Поэтому крупный здесь тоже простой.
    ico([all_sizes[0], all_sizes[3]], ROOT / "art/icon_window.ico")
    all_sizes[2].save(ROOT / "art/icon_small.png", optimize=True)   # вкладка браузера
    print("Готово: art/icon.ico, art/icon_window.ico, art/icon_small.png, размеры", [im.width for im in all_sizes])
