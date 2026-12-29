"""スロットの「とどめの一撃」の音を作る。秒は scripts/diorama/slot_finish.gd と同じ。
使い方: python3 tools/make_slot_sound.py 出力.wav"""
import sys
import wave

import numpy as np

SR = 44100
APART, REEL, MISS, WAKE, LOCK, DASH, CUT, BURST, END = 1.5, 2.0, 5.6, 7.3, 8.2, 8.62, 8.80, 9.6, 14.0
rng = np.random.default_rng(3)
out = np.zeros((int(SR * (END + 0.1)), 2))
wet = np.zeros_like(out)  # 広間の響きに回す分


def t_of(sec):
    return np.arange(int(SR * sec)) / SR


def put(at, sig, vol=1.0, pan=0.0, room=0.25):
    i = int(at * SR)
    sig = sig[: max(0, len(out) - i)]
    lr = np.stack([sig * np.cos((pan + 1) * np.pi / 4), sig * np.sin((pan + 1) * np.pi / 4)], 1) * vol * 1.2
    out[i : i + len(sig)] += lr
    wet[i : i + len(sig)] += lr * room


def band(sig, low, high):
    f = np.fft.rfft(sig)
    hz = np.fft.rfftfreq(len(sig), 1 / SR)
    f *= 1 / (1 + (low / np.maximum(hz, 1)) ** 4) / (1 + (hz / high) ** 4)
    return np.fft.irfft(f, len(sig))


def noise(sec, low, high):
    n = band(rng.standard_normal(int(SR * sec)), low, high)
    return n / np.abs(n).max()


def note(m):
    return 440 * 2 ** ((m - 69) / 12)


def thump(sec=0.5, top=120, low=46, fast=22):
    t = t_of(sec)
    turn = 2 * np.pi * (low * t + (top - low) / fast * (1 - np.exp(-t * fast)))
    body = np.sin(turn) + 0.45 * np.sin(turn * 4) * np.exp(-t * 16) + 0.3 * np.sin(turn * 7) * np.exp(-t * 26)  # 上の2つは、スマホでも聞こえるように
    return body * np.exp(-t * 7) * np.minimum(t / 0.003, 1)


def metal(sec=0.7, base=1700):
    t = t_of(sec)
    s = sum(np.sin(2 * np.pi * base * r * t + r) * np.exp(-t * (6 + 3 * i)) / (1 + i * 0.4) for i, r in enumerate([1, 1.47, 2.09, 2.56, 3.41]))
    return s / 3 + noise(sec, 3000, 12000) * np.exp(-t * 45) * 0.8


def bell(m, sec=1.6, soft=1.0):
    t = t_of(sec)
    f = note(m)
    return (np.sin(2 * np.pi * f * t) * np.exp(-t * 3) + 0.45 * soft * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 7) + 0.25 * soft * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 14)) * np.minimum(t / 0.002, 1)


def brass(m, sec, bright=1.0):
    t = t_of(sec)
    s = np.zeros_like(t)
    for cents in (-7, 0, 6):
        f = note(m) * 2 ** (cents / 1200)
        for k in range(1, 13):
            s += np.sin(2 * np.pi * f * k * t + cents) / k * np.exp(-k * 0.16 / bright) * np.minimum(t / (0.015 + 0.004 * k), 1)
    return s / 3 * np.minimum(1, (sec - t) / 0.09).clip(0) * (0.75 + 0.25 * np.exp(-t * 6))


def swell(sec, low, high, up=2.0):
    t = t_of(sec)
    return noise(sec, low, high) * (t / sec) ** up


# ---- 斬り結ぶ ----
for i in range(6):
    put(i * 0.24, thump(0.3, 110, 52), 0.42 if i % 2 == 0 else 0.26, room=0.3)
for at, base, vol in ((0.1, 1900, 0.42), (0.72, 1650, 0.42), (1.32, 1250, 0.62)):
    put(at, metal(0.9, base), vol, 0.1, 0.5)
    put(max(0, at - 0.1), swell(0.12, 600, 5000), 0.25)
put(1.32, thump(0.7, 150, 40), 0.7, room=0.5)

# ---- 静まりかえる。低いうなりと、鼓動だけ ----
t = t_of(MISS - APART)
put(APART, (np.sin(2 * np.pi * 41 * t) + 0.5 * np.sin(2 * np.pi * 61.7 * t)) * np.minimum(t / 0.8, 1) * (0.5 + 0.5 * t / t[-1]), 0.16, room=0.1)
beat = 2.1
gap = 0.86
while beat < MISS - 0.12:
    loud = 0.42 + 0.42 * (beat - 2) / 3.6
    put(beat, thump(0.3, 78, 44, 30), loud, room=0.15)
    put(beat + min(0.2, gap * 0.33), thump(0.25, 66, 40, 30), loud * 0.6, room=0.15)
    beat += gap
    gap = max(0.34, gap * 0.87)

# 最後の1つ。絵が真ん中を通るたびに、カチッ。遅くなるほど、はっきり
u = np.linspace(REEL, MISS, 40000)
turn = 4 - 16 * (1 - (u - REEL) / (MISS - REEL)) ** 2.8
for k in range(-11, 5):
    at = u[np.searchsorted(turn, k - 0.5)]
    late = (at - REEL) / (MISS - REEL)
    tt = t_of(0.09)
    tick = np.sin(2 * np.pi * (1500 + 60 * (k + 11)) * tt) * np.exp(-tt * 70) + noise(0.09, 1500, 7000) * np.exp(-tt * 120)
    put(at, tick, 0.13 + 0.30 * late, room=0.2 + 0.4 * late)

# 期待が上がる合図。青、緑、赤で、音も1段ずつ高くなる
for at, notes, vol in ((2.35, (69, 76), 0.12), (3.15, (72, 79, 84), 0.17), (4.25, (75, 82, 87, 94), 0.24)):
    for i, m in enumerate(notes):
        put(at + i * 0.05, bell(m, 1.5), vol, (i - 1) * 0.3, 0.6)
sec = MISS - 3.6
t = t_of(sec)
rise = np.sin(2 * np.pi * np.cumsum(110 * 2 ** (1.0 * (t / sec) ** 1.5)) / SR)
rise += 0.6 * np.sin(2 * np.pi * np.cumsum(165 * 2 ** (1.0 * (t / sec) ** 1.5)) / SR)
put(3.6, rise * (t / sec) ** 2, 0.15, room=0.4)
put(3.6, swell(sec, 1500, 8000, 3), 0.10, room=0.4)

# ---- はずれ。重い一打で、全部消える ----
put(MISS, thump(0.5, 95, 38, 14), 0.75, room=0.35)
put(MISS, metal(0.35, 420), 0.32, room=0.2)
put(MISS + 0.38, metal(0.8, 900), 0.45, -0.4, 0.6)
put(MISS + 0.38, thump(0.6, 130, 36), 0.6, -0.4, 0.5)
t = t_of(1.1)
put(MISS + 0.1, np.sin(2 * np.pi * np.cumsum(220 * 2 ** (-1.6 * t)) / SR) * np.exp(-t * 2.6), 0.18, room=0.4)

# ---- もう一度、灯る ----
for at, vol in ((6.85, 0.34), (7.3, 0.55), (7.68, 0.75), (7.95, 0.9)):
    put(at, thump(0.32, 80, 44, 30), vol, room=0.2)
put(WAKE, bell(81, 1.8, 0.5), 0.26, -0.5, 0.8)
sec = LOCK - WAKE - 0.25
t = t_of(sec)
up = sum(np.sin(2 * np.pi * np.cumsum(f * 2 ** (2 * (t / sec) ** 2)) / SR) for f in (147, 220, 294))
put(WAKE + 0.25, up * (t / sec) ** 2, 0.17, room=0.3)
put(WAKE + 0.25, swell(sec, 2000, 11000, 2.5), 0.24, room=0.3)

# そろった。ここが、いちばん気持ちいい音
put(LOCK, thump(0.7, 170, 42), 0.9, room=0.4)
put(LOCK, metal(0.5, 2300), 0.3, room=0.6)
for i, m in enumerate((74, 78, 81, 86, 90, 93, 98)):
    put(LOCK + i * 0.035, bell(m, 1.0), 0.27, (i - 3) * 0.2, 0.6)

# 駆け抜けて、斬る。そのあとは、ほとんど無音
put(DASH - 0.05, swell(0.25, 500, 6000, 1.5), 0.55, -0.5, 0.2)
t = t_of(0.5)
put(CUT, noise(0.5, 2500, 14000) * np.exp(-t * 16), 0.75, 0.3, 0.8)
t = t_of(0.8)
put(CUT + 0.01, np.sin(2 * np.pi * 3950 * t) * np.exp(-t * 6), 0.10, 0.4, 0.9)
quiet = int((CUT + 0.42) * SR)

# ---- 大当たり ----
t = t_of(1.8)
put(BURST, noise(1.8, 30, 900) * np.exp(-t * 3.2), 0.85, room=0.6)
put(BURST, thump(1.1, 160, 34, 9), 1.0, room=0.4)
put(BURST, noise(1.8, 4000, 15000) * np.exp(-t * 2.4), 0.24, room=0.7)
q = 0.2
start = BURST + 0.12
melody = [(0, 74, 1), (1, 74, 0.5), (1.5, 74, 0.5), (2, 81, 2), (4, 79, 0.66), (4.66, 78, 0.67), (5.33, 76, 0.67), (6, 86, 3), (9, 85, 1), (10, 86, 5)]
for b, m, long in melody:
    put(start + b * q, brass(m, long * q + 0.12, 1.3), 0.34, 0.0, 0.35)
    put(start + b * q, brass(m - 12, long * q + 0.12), 0.22, -0.2, 0.3)
for b, chord, long in ((0, (50, 57, 62, 66), 4), (4, (55, 59, 62, 67), 2), (6, (57, 61, 64, 69), 4), (10, (50, 57, 62, 66, 69), 9)):
    for i, m in enumerate(chord):
        put(start + b * q, brass(m, long * q + 0.1, 0.7), 0.15, (i - 1.5) * 0.35, 0.35)
for b in range(0, 18):
    put(start + b * q, thump(0.35, 130, 50), 0.55 if b % 2 == 0 else 0.0, room=0.15)
    tt = t_of(0.18)
    if b % 4 == 2:
        put(start + b * q, noise(0.18, 900, 9000) * np.exp(-tt * 22), 0.34, room=0.35)
    tt = t_of(0.05)
    put(start + b * q, noise(0.05, 7000, 15000) * np.exp(-tt * 80), 0.12, 0.3, 0.1)
for i in range(70):  # 金貨
    at = BURST + 0.55 + i * 0.05 + rng.uniform(0, 0.03)
    put(at, bell(int(rng.choice([98, 102, 105, 110])), 0.25), 0.05 * (1 - i / 95), rng.uniform(-0.8, 0.8), 0.3)
for i, m in enumerate((86, 90, 93, 98)):  # 枚数が止まる
    put(BURST + 2.65 + i * 0.05, bell(m, 1.4), 0.2, room=0.5)

# 稲妻。赤になってから、逆転の直前まで
for at, n in ((4.28, 14), (7.82, 5)):
    for i in range(n):
        tt = t_of(0.09)
        zap = noise(0.09, 1200, 9000) * np.exp(-tt * 40) * np.sign(np.sin(2 * np.pi * rng.uniform(70, 140) * tt))
        put(at + i * 0.085 + rng.uniform(0, 0.03), zap, 0.10 + 0.008 * i, rng.uniform(-0.6, 0.6), 0.3)
# 花火。scripts/diorama/slot_lights.gd の FIREWORKS と同じ秒
for i, (at, pan) in enumerate(((0.35, -0.7), (0.75, 0.7), (1.15, -0.5), (1.5, 0.8), (1.9, -0.8), (2.3, 0.6), (2.75, -0.5), (3.15, 0.8), (3.55, -0.7))):
    tt = t_of(0.7)
    put(BURST + at, noise(0.7, 90, 2200) * np.exp(-tt * 9), 0.34, pan, 0.6)
    for k in range(12):
        tt = t_of(0.06)
        put(BURST + at + 0.15 + k * 0.035 + rng.uniform(0, 0.02), noise(0.06, 4000, 14000) * np.exp(-tt * 70), 0.10 * (1 - k / 14), pan + rng.uniform(-0.3, 0.3), 0.3)

# 広間の響き
t = t_of(1.5)
echo = np.stack([band(rng.standard_normal(len(t)), 200, 6000) * np.exp(-t * 4.2) for _ in range(2)], 1)
echo /= np.sqrt((echo**2).sum(0))
size = len(out) + len(t)
for c in range(2):
    out[:, c] += 0.55 * np.fft.irfft(np.fft.rfft(wet[:, c], size) * np.fft.rfft(echo[:, c], size), size)[: len(out)]
hush = int((BURST - 0.01) * SR)  # 斬った後の静けさ
fade = np.linspace(1, 0.05, hush - quiet)[:, None]
out[quiet:hush] *= fade
tail = int(0.5 * SR)
out[-tail:] *= np.linspace(1, 0, tail)[:, None]
sec = np.arange(len(out)) / SR  # 前半は抑えて、大当たりとの差を作る
out *= np.interp(sec, [0, APART, REEL, 3.6, MISS, WAKE, LOCK - 0.02, LOCK, CUT + 0.4, BURST - 0.01, BURST], [0.7, 0.6, 0.42, 0.5, 0.72, 0.5, 0.62, 1.0, 1.0, 1.0, 1.5])[:, None]
out = np.tanh(out / 1.05) * 0.94
data = (out * 32767).astype(np.int16)
with wave.open(sys.argv[1], "wb") as f:
    f.setnchannels(2)
    f.setsampwidth(2)
    f.setframerate(SR)
    f.writeframes(data.tobytes())
names = [("斬り結ぶ", 0, APART), ("回る前半", 2, 3.8), ("回る後半", 3.8, MISS), ("はずれた後", 6.3, 6.8), ("灯る", WAKE, LOCK), ("そろう", LOCK, DASH), ("斬った後の静けさ", 9.25, BURST - 0.02), ("大当たり", BURST, 12)]
for n, a, b in names:
    part = out[int(a * SR) : int(b * SR)]
    print(f"{n}: {20*np.log10(np.sqrt((part**2).mean())+1e-6):.0f}dB 最大 {np.abs(part).max():.2f}")
