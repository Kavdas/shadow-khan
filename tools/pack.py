#!/usr/bin/env python3
"""Складывает сборки в архивы для площадок и проверяет их лимиты. Вызывается из build.sh."""
import pathlib
import re
import shutil
import sys
import zipfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
BUILD = ROOT / "build"
VERSION = re.search(r'config/version="([^"]+)"', (ROOT / "project.godot").read_text(encoding="utf-8")).group(1)
MB = 1024 * 1024
# Архив, обязательный файл в корне, лимит архива, лимит распакованного и числа файлов.
# Веб: CrazyGames просит первую загрузку до 50 МБ, itch.io до 1000 файлов и до 200 МБ на файл.
PACKS = [
    ("web", "index.html", 50 * MB, 200 * MB, 1000),
    ("windows", "ShadowKhan.exe", 200 * MB, 500 * MB, 1000),
    ("linux", "ShadowKhan.x86_64", 200 * MB, 500 * MB, 1000),
]

# Вкладке браузера нужна упрощённая иконка: полный рисунок в 16 пикселях не разобрать.
shutil.copy(ROOT / "art/icon_small.png", BUILD / "web/index.icon.png")

bad = []
for name, main, packed_max, raw_max, files_max in PACKS:
    folder = BUILD / name
    shutil.copy(BUILD / "LICENSES.txt", folder / "LICENSES.txt")
    out = BUILD / f"shadow-khan-{name}.zip"
    out.unlink(missing_ok=True)
    files = sorted(p for p in folder.rglob("*") if p.is_file())
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for p in files:
            z.write(p, p.relative_to(folder))   # права на запуск у Linux сохраняются
    raw = sum(p.stat().st_size for p in files)
    size = out.stat().st_size
    if not (folder / main).is_file():
        bad.append(f"{name}: нет {main}")
    if size > packed_max or raw > raw_max or len(files) > files_max:
        bad.append(f"{name}: не влезает в лимиты площадок")
    print(f"Готово: build/{out.name}, версия {VERSION}, {size / MB:.1f} МБ (распакованный {raw / MB:.1f} МБ), файлов {len(files)}")
if bad:
    sys.exit("\n".join(bad))
