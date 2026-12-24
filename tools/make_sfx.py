#!/usr/bin/env python3
"""Синтезирует звуки в sounds/*.wav: оружие, удары, гибель врагов, голоса боссов. Запуск: python3 tools/make_sfx.py. Нужен numpy."""
import os, wave
import numpy as np
SR = 22050; TAU = 2 * np.pi
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "sounds"); os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(5)
T = lambda d: np.arange(int(d * SR)) / SR
def band(x, lo, hi):
    f = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / SR); f *= 1 / (1 + (lo / np.maximum(q, 1)) ** 4) / (1 + (q / hi) ** 4); return np.fft.irfft(f, len(x))
def air(d, lo, hi, peak=0.3):
    """Свист воздуха: шум в полосе, нарастает и спадает."""
    t = T(d); x = band(rng.normal(0, 1, len(t)), lo, hi); e = np.where(t < d * peak, t / (d * peak), np.maximum(0, (d - t) / (d * (1 - peak))) ** 2); return x / np.abs(x).max() * e
def tone(d, f0, f1, decay=6.0, bend=12.0): t = T(d); f = f1 + (f0 - f1) * np.exp(-t * bend); return np.sin(TAU * np.cumsum(f) / SR) * np.exp(-t * decay / d)
def string(d, f, damp=0.985):
    N = int(SR / f); b = rng.uniform(-1, 1, N); out = []
    while len(out) * N < d * SR: out.append(b); b = damp * 0.5 * (b + np.roll(b, 1))
    return np.concatenate(out)[:int(d * SR)]
def mix(*parts):
    n = max(len(x) + int(at * SR) for x, _, at in parts); o = np.zeros(n)
    for x, g, at in parts: i = int(at * SR); o[i:i + len(x)] += x * g
    return o
def save(name, x, level):
    x = np.tanh(x / np.abs(x).max() * 1.4) * level; n = min(len(x), 200); x[-n:] *= np.linspace(1, 0, n); x[:30] *= np.linspace(0, 1, 30)
    with wave.open(f"{OUT}/{name}.wav", "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32000).astype("<i2").tobytes())
def voice(d, notes, rough, vowel, breath=0.3):
    """Голос чудовища: гул с двумя гласными полосами, хрипом и дыханием. notes: частоты по ходу звука."""
    t = T(d); f = np.interp(t / d, np.linspace(0, 1, len(notes)), notes) * (1 + rough * 0.03 * band(rng.normal(0, 1, len(t)), 1, 30) / 0.05); ph = np.cumsum(f) / SR; x = np.zeros_like(t)
    for h in range(1, 40):
        fr = f * h; x += np.where(fr < 9000, np.sin(TAU * ph * h), 0) / h ** 0.6 * (0.12 + np.exp(-((fr - vowel[0]) / 160) ** 2) + 0.7 * np.exp(-((fr - vowel[1]) / 260) ** 2))
    x *= 1 - rough * 0.5 * (0.5 + 0.5 * np.sign(np.sin(TAU * np.cumsum(f * 0.5) / SR)))
    n = band(rng.normal(0, 1, len(t)), vowel[0], vowel[1] * 2.5); e = np.minimum(t / 0.07, 1) * np.minimum((d - t) / (d * 0.45), 1) ** 1.3
    return (x / np.abs(x).max() + n / np.abs(n).max() * breath) * e
for i, k in enumerate((1.0, 1.08, 0.93)):
    save(f"w_bow_{i}", mix((string(0.22, 190 * k), 0.9, 0), (air(0.13, 1800, 6000), 0.45, 0.01), (tone(0.06, 500 * k, 160), 0.5, 0)), 0.3)
    save(f"w_knives_{i}", mix((air(0.14, 3000 * k, 8000), 0.8, 0), (tone(0.16, 2700 * k, 2500 * k, 9), 0.22, 0.01), (tone(0.14, 4100 * k, 3900 * k, 9), 0.12, 0.01)), 0.22)
    save(f"w_staff_{i}", mix((air(0.3, 350, 1500, 0.4), 0.7, 0), (tone(0.32, 300 * k, 620 * k, 3, 6) * (1 + 0.4 * np.sin(TAU * 17 * T(0.32))), 0.45, 0)), 0.26)
    save(f"w_mace_{i}", mix((air(0.2, 180, 1100, 0.6), 0.9, 0), (tone(0.22, 150 * k, 52, 6, 20), 1.0, 0.09), (air(0.05, 600, 3000, 0.1), 0.5, 0.09)), 0.48)
    save(f"w_pot_{i}", mix((air(0.18, 400, 1800, 0.5), 0.7, 0), (air(0.26, 3000, 7000, 0.2) * (0.6 + 0.4 * np.sin(TAU * 43 * T(0.26))), 0.3, 0.04)), 0.24)
    save(f"w_claws_{i}", mix((air(0.09, 1400 * k, 5200, 0.3), 0.8, 0), (air(0.1, 1900 * k, 6500, 0.3), 0.7, 0.035), (air(0.08, 2400 * k, 7500, 0.3), 0.5, 0.07)), 0.3)
    save(f"hit_{i}", mix((tone(0.12, 230 * k, 85, 6, 30), 0.9, 0), (air(0.07, 500, 3200, 0.05), 0.8, 0)), 0.38)
    save(f"die_{i}", mix((air(0.24, 500 * k, 2600, 0.08), 0.6, 0), (tone(0.24, 340 * k, 70, 5, 9), 0.7, 0), (tone(0.05, 900 * k, 500), 0.25, 0.05), (tone(0.05, 700 * k, 380), 0.2, 0.1)), 0.3)
    save(f"foe_shot_{i}", mix((air(0.12, 900, 3500, 0.2), 0.6, 0), (tone(0.1, 520 * k, 260, 6), 0.5, 0)), 0.17)
for i, k in enumerate((1.0, 0.86)):
    save(f"rock_{i}", mix((tone(0.25, 130 * k, 45, 6, 25), 1, 0), (air(0.3, 250, 1800, 0.04), 0.8, 0), (air(0.06, 1200, 4000, 0.1), 0.4, 0.1), (air(0.05, 1500, 4500, 0.1), 0.3, 0.17)), 0.42)
VOICES = {"alpha": (1.5, [150, 330, 420, 400, 240], 0.25, (520, 1100), 0.25), "stone": (1.4, [52, 46, 58, 40], 0.9, (260, 620), 0.8), "khan": (1.5, [82, 98, 78, 62], 0.55, (480, 950), 0.35),
    "aidahar": (1.4, [120, 90, 105, 70], 0.8, (900, 3600), 1.6), "albasty": (1.6, [390, 620, 560, 700, 330], 0.15, (850, 2500), 0.3), "dev": (1.3, [70, 92, 66, 54], 0.7, (640, 1080), 0.35),
    "iron": (1.4, [44, 60, 50, 38], 1.0, (380, 2100), 0.5), "shadow": (1.5, [190, 170, 210, 120], 0.35, (300, 2300), 1.3), "kempir": (1.7, [210, 330, 250, 380, 180, 120], 0.6, (720, 1700), 0.5)}
for n, v in VOICES.items():
    x = voice(*v)
    if n in ("khan", "iron", "kempir"): x = mix((x, 1, 0), (voice(v[0], [q * 0.5 for q in v[1]], v[2], v[3], 0.1), 0.6, 0.02))
    if n == "iron": x = mix((x, 1, 0), (tone(1.2, 420, 415, 5), 0.3, 0), (tone(1.0, 1130, 1125, 6), 0.18, 0))
    if n in ("shadow", "albasty"): x = mix((x, 1, 0), (x, 0.45, 0.16), (x, 0.2, 0.33))
    save("voice_" + n, x, 0.6)
save("fall", mix((tone(1.8, 90, 28, 3, 3), 1, 0), (air(1.8, 80, 900, 0.05), 0.9, 0), (tone(1.2, 700, 120, 3, 3), 0.25, 0.1), (air(0.5, 1200, 5000, 0.1), 0.3, 0.05)), 0.7)
# Новое всегда в конце: звуки выше берут тот же ряд случайных чисел и не меняются.
def bowed(d, f, vib=5.5):
    """Смычок по конскому волосу: пилообразная струна с дрожью и шорохом."""
    t = T(d); ph = np.cumsum(f * (1 + 0.012 * np.sin(TAU * vib * t))) / SR; x = sum(np.sin(TAU * ph * h) / h for h in range(1, 14)); return (x / np.abs(x).max() + 0.25 * band(rng.normal(0, 1, len(t)), 900, 4000)) * np.minimum(t / 0.04, 1) * np.minimum((d - t) / (d * 0.6), 1) ** 1.2
for i, f in enumerate((147, 165, 131)): save(f"w_kobyz_{i}", mix((bowed(0.34, f), 0.9, 0), (bowed(0.3, f * 1.5), 0.45, 0.02)), 0.2)
save("call", mix((voice(1.0, [260, 470, 520, 500, 380], 0.05, (520, 1100), 0.12), 1, 0), (voice(0.9, [220, 390, 440, 420, 300], 0.05, (520, 1100), 0.12), 0.6, 0.12)), 0.34)
save("ward", mix((tone(0.9, 392, 390, 4), 0.8, 0), (tone(0.8, 1046, 1040, 6), 0.35, 0), (tone(0.25, 140, 60, 6, 20), 0.8, 0), (air(0.12, 900, 4000, 0.1), 0.3, 0)), 0.4)
for i, k in enumerate((1.0, 1.1, 0.92)): save(f"w_lance_{i}", mix((air(0.16, 900 * k, 4200, 0.5), 0.9, 0), (tone(0.1, 260 * k, 90, 7, 20), 0.7, 0.05), (tone(0.05, 190, 120, 8), 0.5, 0), (tone(0.05, 170, 110, 8), 0.4, 0.09)), 0.32)
save("trap", mix((tone(0.18, 900, 860, 9), 0.5, 0), (air(0.07, 1500, 6000, 0.05), 0.7, 0), (tone(0.12, 220, 120, 7, 10), 0.6, 0.05)), 0.32)
save("snap", mix((air(0.05, 1200, 7000, 0.05), 1, 0), (tone(0.35, 1500, 1460, 7), 0.45, 0), (tone(0.3, 2240, 2200, 8), 0.25, 0), (tone(0.16, 160, 60, 7, 20), 0.8, 0)), 0.36)
save("sand", mix((air(1.5, 250, 1600, 0.4), 1, 0), (air(1.3, 2500, 7000, 0.5), 0.45, 0.1), (tone(1.2, 90, 60, 2, 4), 0.3, 0)), 0.36)
print(len(os.listdir(OUT)), "файлов,", sum(os.path.getsize(f"{OUT}/{f}") for f in os.listdir(OUT)) // 1024, "КБ")
