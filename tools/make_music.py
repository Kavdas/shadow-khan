#!/usr/bin/env python3
"""Сочиняет и синтезирует музыку игры: music/menu.ogg, battle.ogg, boss.ogg, deep.ogg, abyss.ogg и вторые слои *_more.ogg.
Домбра (струна Карплуса-Стронга), кобыз, горловой гул, барабаны. Хвосты нот заворачиваются в начало, поэтому петля без шва.
Нужны numpy и gst-launch-1.0 (vorbisenc)."""
import os, subprocess, tempfile, wave
import numpy as np

SR = 44100
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
rng = np.random.default_rng(12)
hz = lambda m: 440.0 * 2 ** ((m - 69) / 12)

class Track:
    def __init__(s, bpm, bars):
        s.beat = 60 / bpm; s.n = int(round(bars * 4 * s.beat * SR)); s.buf = np.zeros((s.n, 2)); s.bars = bars
    def add(s, beat, x, gain=1.0, pan=0.0):
        i = (int(beat * s.beat * SR) + np.arange(len(x))) % s.n
        np.add.at(s.buf[:, 0], i, x * gain * np.sqrt((1 - pan) / 2)); np.add.at(s.buf[:, 1], i, x * gain * np.sqrt((1 + pan) / 2))
    def echo(s, beats, amount):
        d = int(beats * s.beat * SR); w = np.roll(s.buf, d, 0)[:, ::-1] * amount + np.roll(s.buf, 2 * d, 0) * amount ** 2; s.buf += w
    def save(s, name, level):
        x = s.buf - s.buf.mean(0); x /= np.sqrt((x ** 2).mean()); x = np.tanh(x * level * 1.1) / 1.1
        x *= min(1, 0.95 / np.abs(x).max())
        with tempfile.NamedTemporaryFile(suffix=".wav") as t:
            with wave.open(t.name, "wb") as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype("<i2").tobytes())
            subprocess.run(["gst-launch-1.0", "-q", "filesrc", f"location={t.name}", "!", "wavparse", "!", "audioconvert", "!", "vorbisenc", "quality=0.3", "!", "oggmux", "!", "filesink", f"location={ROOT}/music/{name}.ogg"], check=True)
        print(name, f"{s.n / SR:.1f} с", os.path.getsize(f"{ROOT}/music/{name}.ogg") // 1024, "КБ, громкость", round(float(20 * np.log10(np.sqrt((x ** 2).mean()))), 1), "дБ")

def pluck(m, dur, bright=0.5, damp=0.996):
    """Щипок струны."""
    p = SR / hz(m); N = int(p); total = int(dur * SR); b = rng.uniform(-1, 1, N)
    for _ in range(int(4 - bright * 4) + 1): b = 0.5 * (b + np.roll(b, 1))
    b -= b.mean(); out = np.empty(total + N); out[:N] = b; i = N
    while i < total:
        b = damp * (0.5 * b + 0.5 * np.roll(b, 1)); k = min(N, total + N - i); out[i:i + k] = b[:k]; i += N
    x = out[:total]; body = np.convolve(x, np.hanning(24) / 12, "same")
    x = x * 0.6 + body * 0.6; x[-400:] *= np.linspace(1, 0, 400); return x / (np.abs(x).max() + 1e-9)

def kobyz(m, dur, vib=5.2):
    """Смычок: пила с плавной атакой, вибрато и носовой окраской."""
    t = np.arange(int(dur * SR)) / SR; f = hz(m) * (1 + 0.007 * np.sin(math_tau * vib * t) * np.clip(t * 3, 0, 1)); ph = np.cumsum(f) / SR; x = np.zeros_like(t)
    for h in range(1, 14):
        fr = hz(m) * h
        if fr < 7000: x += np.sin(math_tau * ph * h) / h * (1 + 1.6 * np.exp(-((fr - 1100) / 500) ** 2))
    x += rng.normal(0, 0.03, len(t)); env = np.clip(t / 0.09, 0, 1) * np.clip((dur - t) / 0.14, 0, 1); return x * env / 2.5
math_tau = 2 * np.pi

def throat(m, dur, sweep=1.0):
    """Горловое пение: гул с ползущим обертоном."""
    t = np.arange(int(dur * SR)) / SR; x = np.zeros_like(t); centre = 1000 + 450 * np.sin(math_tau * t / dur * sweep)
    for h in range(1, 26):
        fr = hz(m) * h; x += np.sin(math_tau * fr * t + h) / h ** 0.8 * (0.35 + 1.5 * np.exp(-((fr - 420) / 220) ** 2) + 1.4 * np.exp(-((fr - centre) / 90) ** 2))
    return x * np.clip(t / 0.5, 0, 1) * np.clip((dur - t) / 0.5, 0, 1) / 5

def drum(f0, f1, dur, noise):
    t = np.arange(int(dur * SR)) / SR; f = f1 + (f0 - f1) * np.exp(-t * 28); x = np.sin(math_tau * np.cumsum(f) / SR) * np.exp(-t * 5 / dur)
    n = np.convolve(rng.normal(0, 1, len(t)), np.ones(9) / 9, "same") * np.exp(-t * 45); return x + n * noise
def shaker(dur=0.06):
    t = np.arange(int(dur * SR)) / SR; return np.diff(rng.normal(0, 1, len(t) + 1)) * np.exp(-t * 70) * 0.5
KICK, TOM, RIM = drum(150, 48, 0.55, 0.8), drum(230, 95, 0.32, 0.9), drum(520, 330, 0.09, 1.2)

D3, F3, G3, A3, C4, D4, E4, F4, G4, A4, C5, D5 = 50, 53, 55, 57, 60, 62, 64, 65, 67, 69, 72, 74

def dombra(tr, b, m, dur, gain, pan=-0.2, low=None, bright=0.6):
    tr.add(b, pluck(m, dur, bright), gain, pan)
    if low: tr.add(b + 0.008 / tr.beat, pluck(low, dur, bright * 0.8), gain * 0.7, pan - 0.1)

def menu():
    tr = Track(76, 16); roots = [D3, D3, 48, 48, 46, 46, 45, 45] * 2
    for bar in range(0, 16, 2): tr.add(bar * 4, throat(roots[bar] - 12, 8 * tr.beat + 0.5), 0.42)
    ARP = [0, 7, 12, 7, 15, 12, 7, 12]
    for bar in range(16):
        r = roots[bar]
        for i, a in enumerate(ARP):
            if bar % 4 == 3 and i > 5: continue
            note = r + (a if not (r in (48, 46) and a == 15) else 16)
            dombra(tr, bar * 4 + i * 0.5, note, 1.6, 0.42 if i % 4 == 0 else 0.28, -0.35 + 0.1 * (i % 3), bright=0.35)
    for b, m, d in [(16, A4, 3), (19, G4, 1), (20, F4, 2), (22, E4, 2), (24, D4, 3), (27, F4, 1), (28, E4, 4), (32, D5, 3), (35, C5, 1), (36, A4, 2), (38, G4, 2), (40, F4, 2), (42, G4, 2), (44, A4, 4), (48, F4, 3), (51, G4, 1), (52, E4, 2), (54, C4, 2), (56, D4, 5)]:
        tr.add(b, kobyz(m, d * tr.beat, 4.6), 0.34, 0.3)
    for bar in range(0, 16, 2): tr.add(bar * 4, KICK, 0.5); tr.add(bar * 4 + 3.5, TOM, 0.18, 0.3)
    tr.echo(0.75, 0.3); tr.save("menu", 0.16)

GALLOP = [(0, 1.0), (0.5, 0.6), (0.75, 0.75)]
def battle():
    tr = Track(134, 24)
    A = [[D4, D4, F4, G4], [A4, G4, F4, D4], [C4, D4, F4, G4], [F4, D4, C4, D4]]
    B = [[A4, A4, C5, A4], [G4, G4, A4, G4], [F4, G4, A4, F4], [G4, F4, D4, D4]]
    C = [[D5, C5, A4, C5], [A4, G4, A4, F4], [G4, A4, G4, F4], [D4, F4, D4, D4]]
    for bar, notes in enumerate(A + A + B + A + C + B):
        low = [D3, D3, 48, D3][bar % 4] if bar < 8 or 12 <= bar < 16 else [D3, 48, 46, D3][bar % 4]
        for q, m in enumerate(notes):
            for o, v in GALLOP: dombra(tr, bar * 4 + q + o, m if o != 0.5 else m - 0, 0.42, 0.5 * v, -0.25, low, 0.75)
        tr.add(bar * 4, pluck(low - 12, 1.5, 0.3), 0.75)
        tr.add(bar * 4 + 2, pluck(low - 12, 1.5, 0.3), 0.6)
        for b, x, v in [(0, KICK, 1), (1.5, KICK, 0.6), (2, KICK, 0.9), (1, TOM, 0.55), (3, TOM, 0.6), (3.5, TOM, 0.4), (3.75, RIM, 0.35)]: tr.add(bar * 4 + b, x, v * 0.75, 0.15 if x is TOM else 0)
        if bar >= 4:
            for k in range(8): tr.add(bar * 4 + k * 0.5, shaker(), 0.2 if k % 2 else 0.11, 0.45)
        if bar % 8 == 7:
            for k in range(4): tr.add(bar * 4 + 3 + k * 0.25, TOM, 0.4 + k * 0.1, -0.4 + k * 0.25)
    for b, m, d in [(32, A4, 3), (35, C5, 1), (36, G4, 4), (40, F4, 3), (43, A4, 1), (44, D4, 4), (64, D5, 3), (67, C5, 1), (68, A4, 4), (72, G4, 2), (74, A4, 2), (76, D4, 4), (80, A4, 4), (84, G4, 4), (88, F4, 4), (92, D4, 4)]: tr.add(b, kobyz(m, d * tr.beat), 0.3, 0.35)
    tr.echo(0.5, 0.14); tr.save("battle", 0.2)

def boss():
    tr = Track(152, 24); Eb4 = 63; Bb4 = 70
    A = [[D4, D4, Eb4, D4], [D4, F4, Eb4, D4], [D4, D4, Eb4, F4], [G4, F4, Eb4, D4]]
    B = [[A4, Bb4, A4, G4], [F4, G4, F4, Eb4], [A4, Bb4, D5, Bb4], [A4, G4, Eb4, D4]]
    for bar, notes in enumerate(A + B + A + B + B + A):
        low = [D3, D3, 51, D3][bar % 4]
        for q, m in enumerate(notes):
            for o, v in GALLOP: dombra(tr, bar * 4 + q + o, m, 0.36, 0.48 * v, -0.25, low, 0.95)
            tr.add(bar * 4 + q, pluck(low - 12, 0.7, 0.45), 0.7)
        for b, x, v in [(0, KICK, 1.1), (0.5, KICK, 0.7), (1, TOM, 0.7), (1.75, KICK, 0.7), (2, KICK, 1), (2.5, TOM, 0.5), (3, TOM, 0.8), (3.5, KICK, 0.6), (3.75, TOM, 0.5)]: tr.add(bar * 4 + b, x, v * 0.8, 0.2 if x is TOM else 0)
        for k in range(8): tr.add(bar * 4 + k * 0.5, shaker(), 0.2, 0.45)
    for bar in range(0, 24, 4): tr.add(bar * 4, throat(D3 - 12, 16 * tr.beat + 0.4, 2), 0.6)
    for b, m, d in [(16, D5, 4), (20, Bb4, 4), (24, A4, 4), (28, Eb4, 2), (30, D4, 2), (48, D5, 3), (51, 75, 1), (52, D5, 4), (56, Bb4, 4), (60, A4, 4), (64, 77, 4), (68, 75, 4), (72, D5, 4), (76, Bb4, 2), (78, A4, 2)]: tr.add(b, kobyz(m, d * tr.beat, 6.4), 0.3, 0.35)
    tr.echo(0.5, 0.12); tr.save("boss", 0.21)

def deep():
    """Нижний мир: медленнее и тяжелее степной скачки, с гулом и низким кобызом."""
    tr = Track(122, 24); Eb4 = 63; Bb3 = 58
    A = [[D4, F4, Eb4, D4], [A3, D4, F4, D4], [Bb3, D4, Eb4, D4], [C4, Bb3, A3, A3]]
    B = [[A4, G4, F4, Eb4], [D4, F4, A4, F4], [G4, F4, Eb4, C4], [D4, Eb4, D4, D4]]
    for bar, notes in enumerate(A + A + B + A + B + B):
        low = [D3, D3, 46, 45][bar % 4]
        for q, m in enumerate(notes):
            for o, v in ((0, 1.0), (0.33, 0.5), (0.67, 0.7)): dombra(tr, bar * 4 + q + o, m, 0.5, 0.42 * v, -0.25, low if o == 0 else None, 0.55)
        for b in (0, 1.67, 2): tr.add(bar * 4 + b, pluck(low - 12, 1.6, 0.3), 0.75)
        for b, x, v in [(0, KICK, 1.1), (1.67, KICK, 0.7), (2, KICK, 0.9), (1, TOM, 0.4), (3, TOM, 0.7), (3.67, TOM, 0.45)]: tr.add(bar * 4 + b, x, v * 0.8, 0.15 if x is TOM else 0)
        if bar >= 4:
            for k in range(12): tr.add(bar * 4 + k / 3, shaker(), 0.18 if k % 3 == 2 else 0.09, 0.45)
        if bar % 8 == 7:
            for k in range(6): tr.add(bar * 4 + 2 + k / 3, TOM, 0.35 + k * 0.08, -0.4 + k * 0.16)
    for bar in range(0, 24, 4): tr.add(bar * 4, throat(D3 - 12, 16 * tr.beat + 0.4, 1.5), 0.5)
    for b, m, d in [(16, D4, 4), (20, F4, 4), (24, Eb4, 4), (28, A3, 4), (32, A4, 6), (38, G4, 2), (40, F4, 4), (44, D4, 4), (64, D5, 4), (68, C5, 2), (70, A4, 2), (72, G4, 4), (76, Eb4, 4), (80, A4, 4), (84, F4, 4), (88, Eb4, 4), (92, D4, 4)]: tr.add(b, kobyz(m, d * tr.beat, 4.8), 0.3, 0.35)
    tr.echo(0.67, 0.18); tr.save("deep", 0.2)
def more(name, bpm, triplet):
    """Второй слой той же длины такта: барабаны и низкая струна. Вступает, когда орда большая."""
    tr = Track(bpm, 8); step = 1 / 3 if triplet else 0.25
    for bar in range(8):
        for i in range(12 if triplet else 16):
            b = bar * 4 + i * step; strong = i % (3 if triplet else 4) == 0
            tr.add(b, RIM if i % 2 else TOM, 0.5 if strong else 0.2, 0.35 if i % 2 else -0.35)
        for q in range(4): tr.add(bar * 4 + q, KICK, 0.9); tr.add(bar * 4 + q, pluck(D3 - 12, 0.5, 0.6), 0.6)
        for q in (1, 3): tr.add(bar * 4 + q, drum(190, 70, 0.4, 1.4), 0.7)
        if bar % 4 == 3:
            for k in range(8): tr.add(bar * 4 + 2 + k * 0.25, TOM, 0.4 + k * 0.07, -0.5 + k * 0.14)
    for bar in (0, 4): tr.add(bar * 4, throat(D3 - 12, 16 * tr.beat, 3), 0.3)
    tr.save(name, 0.13)
def battle_more(): more("battle_more", 134, False)
def deep_more(): more("deep_more", 122, True)
def abyss_more(): more("abyss_more", 142, False)

def abyss():
    """Третий акт, обитель теней: быстрый неровный шаг, полутоны, хор гула и плач кобыза."""
    tr = Track(142, 24); Eb4 = 63; Ab4 = 68; Bb4 = 70; Cs4 = 61
    A = [[D4, Eb4, D4, A3], [D4, Eb4, F4, Eb4], [D4, Eb4, D4, Cs4], [D4, A3, Bb4 - 12, A3]]
    B = [[A4, Ab4, A4, F4], [Eb4, F4, Eb4, D4], [Bb4, A4, Ab4, F4], [Eb4, D4, Cs4, D4]]
    for bar, notes in enumerate(A + B + A + A + B + B):
        low = [D3, D3, 51, 49][bar % 4]
        for q, m in enumerate(notes):
            for o, v in ((0, 1.0), (0.25, 0.45), (0.5, 0.65), (0.75, 0.45)):
                if (q, o) != (3, 0.75): dombra(tr, bar * 4 + q + o, m, 0.3, 0.42 * v, -0.3 + 0.2 * (q % 2), low if o == 0 else None, 0.85)
        for b in (0, 0.75, 1.5, 2.5, 3.25): tr.add(bar * 4 + b, pluck(low - 12, 0.6, 0.5), 0.75)
        for b, x, v in [(0, KICK, 1.1), (0.75, KICK, 0.7), (1.5, KICK, 0.9), (2.5, KICK, 0.8), (1, TOM, 0.6), (3, TOM, 0.8), (3.5, RIM, 0.5)]: tr.add(bar * 4 + b, x, v * 0.8, 0.2 if x is TOM else 0)
        if bar >= 4:
            for k in range(8): tr.add(bar * 4 + k * 0.5, shaker(), 0.17 if k % 2 else 0.1, 0.45)
    for bar in range(0, 24, 4): tr.add(bar * 4, throat(D3 - 12, 16 * tr.beat + 0.4, 2.5), 0.55); tr.add(bar * 4 + 8, throat(A3 - 12, 8 * tr.beat, 1), 0.28, 0.3)
    for b, m, d in [(16, A4, 3), (19, Bb4, 1), (20, Ab4, 4), (24, F4, 3), (27, Eb4, 1), (28, D4, 4), (48, D5, 4), (52, 75, 2), (54, D5, 2), (56, Bb4, 4), (60, A4, 4), (64, 77, 3), (67, 75, 1), (68, D5, 4), (72, Bb4, 2), (74, Ab4, 2), (76, A4, 4), (80, D5, 4), (84, Bb4, 4), (88, Eb4, 4), (92, D4, 4)]: tr.add(b, kobyz(m, d * tr.beat, 6.8), 0.3, 0.3)
    tr.echo(0.75, 0.2); tr.save("abyss", 0.2)
import sys
# Без имён пишет всё, с именами только их: make_music.py deep
for piece in sys.argv[1:] or ["menu", "battle", "boss", "deep", "abyss", "battle_more", "deep_more", "abyss_more"]: globals()[piece]()
