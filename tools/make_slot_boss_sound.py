"""スロットの「ボス戦」の音を作る。秒は scripts/diorama/slot_boss.gd と同じ。
使い方: python3 tools/make_slot_boss_sound.py 出力.wav"""
import sys

import numpy as np

from slot_sound_kit import SR, Mix, bell, brass, metal, noise, note, rng, swell, t_of, thump

TURNS, HALTS = (2.0, 6.5, 10.8), (0.65, 1.05, 1.5)
LANDING, CHAIN, SLAM, QUAKE, BLOWN, WALL = 0.75, (4.25, 4.57, 4.87, 5.17), 5.95, 9.15, 9.42, 9.78
BLOCKS, PARRY, STAB, FINAL = (12.85, 13.10, 13.35), 13.95, 14.70, 15.5
mix = Mix(FINAL)
put = mix.put


def saw(m, sec, bright=0.8):
    t = t_of(sec)
    s = sum(np.sin(2 * np.pi * note(m) * k * t) / k * np.exp(-k * 0.12 / bright) for k in range(1, 12))
    return s * np.exp(-t * 5) * np.minimum(t / 0.004, 1)


def crash(at, big, low=40, pan=0.0):
    t = t_of(1.1)
    put(at, noise(1.1, 50, 2400) * np.exp(-t * 5.5), 0.5 * big, pan, 0.6)
    put(at, thump(0.9, 170, low, 11), 0.85 * big, pan, 0.45)


def cut(at, base, big=1.0, pan=0.0):
    put(max(0, at - 0.09), swell(0.10, 800, 9000), 0.30 * big, pan, 0.2)
    t = t_of(0.22)
    put(at, noise(0.22, 2500, 13000) * np.exp(-t * 24), 0.42 * big, pan, 0.4)
    put(at, metal(0.7, base), 0.32 * big, pan, 0.5)
    put(at, thump(0.25, 200, 75), 0.5 * big, pan, 0.25)


# ---- 曲。1拍0.375秒（速さ160）。技の間は、太鼓が細かくなる ----
q = 0.375
low = (38, 38, 38, 41, 38, 38, 45, 43)
lead = (62, 65, 69, 68, 69, 74, 72, 69, 70, 69, 65, 67, 65, 64, 62, 61)
b = 0
while 1.25 + b * q < FINAL - 0.05:
    at = 1.25 + b * q
    b += 1
    if QUAKE - 0.9 < at < WALL + 0.5 or PARRY - 0.2 < at < STAB - 0.1:
        continue  # 大技と、はじき返す瞬間は、曲を抜いて際立たせる
    for h in range(4):
        put(at + h * q / 4, saw(low[b % 8] + (12 if h == 2 else 0), 0.14), 0.17 if h == 0 else 0.11, -0.1, 0.1)
        t = t_of(0.035)
        put(at + h * q / 4, noise(0.035, 6000, 15000) * np.exp(-t * 120), 0.08, 0.3, 0.1)
    put(at, thump(0.25, 140, 48), 0.48, 0, 0.12)
    t = t_of(0.16)
    if b % 2:
        put(at, noise(0.16, 800, 9000) * np.exp(-t * 24), 0.24, 0, 0.3)
    fight = 3.6 < at < 6.3 or at > 12.5
    if fight or b % 2 == 0:
        put(at, brass(lead[b % 16], q * (0.95 if fight else 1.7), 1.1), 0.16 if fight else 0.10, 0.1, 0.35)
    if fight:
        put(at, brass(lead[b % 16] + 12, q * 0.9, 1.0), 0.08, 0.3, 0.35)

# ---- 登場 ----
t = t_of(0.7)
put(0.05, np.sin(2 * np.pi * np.cumsum(900 * 2 ** (-2.6 * t)) / SR) * (t / 0.7) ** 1.5, 0.16, 0.3, 0.4)
crash(LANDING, 1.15, 32, 0.3)
for m, v in ((38, 0.30), (44, 0.22), (50, 0.2)):
    put(LANDING + 0.18, brass(m, 0.9, 1.3), v, 0, 0.5)

# ---- まわす、止める、ぶつかる ----
for i, s in enumerate(TURNS):
    k = 0
    while 0.04 + k * 0.06 < HALTS[2]:
        t = t_of(0.03)
        put(s + 0.04 + k * 0.06, noise(0.03, 1200, 5000) * np.exp(-t * 180), 0.06, 0, 0.1)
        k += 1
    for r, e in enumerate(HALTS):
        put(s + e, thump(0.18, 220, 95, 40), 0.35, (r - 1) * 0.3, 0.15)
        if r < 2:
            cut(s + e, 1500 + 350 * r, 0.75 + 0.2 * r)
    for j in range(6):  # あと1つの、せり上がる音
        put(s + HALTS[1] + 0.06 + j * 0.065, bell(76 + j * 2, 0.2, 0.5), 0.12, 0, 0.2)
    at = s + HALTS[2]
    for j, m in enumerate(((74, 81, 86, 90), (62, 68, 74, 80), (74, 79, 83, 90))[i]):
        put(at + j * 0.045, bell(m, 1.2), 0.24, (j - 1.5) * 0.3, 0.6)
        put(at + j * 0.045, brass(m - 12, 0.35, 1.2), 0.12, 0, 0.4)
    put(at + 0.16, swell(0.45, 700, 7000, 1.4), 0.24, 0, 0.3)

# ---- 剣。連続斬り、打ち上げ、たたき落とす ----
put(3.66, swell(0.56, 1500, 11000, 2.4), 0.36, -0.3, 0.3)
for i, at in enumerate(CHAIN):
    cut(at, 1500 + 260 * i, 1.0 + 0.08 * i, (0.4, -0.3, 0.4, 0.0)[i])
t = t_of(0.45)
put(5.2, np.sin(2 * np.pi * np.cumsum(300 * 2 ** (2.4 * t / 0.45)) / SR) * np.exp(-t * 3), 0.14, 0, 0.4)
cut(SLAM - 0.02, 1200, 1.2)
crash(SLAM, 1.2, 34, 0.2)

# ---- 骨。敵の大技 ----
t = t_of(0.8)
f = 70 + 40 * (t / 0.8)
roar = sum(np.sin(2 * np.pi * np.cumsum(f * k) / SR) / k**0.6 for k in range(1, 12))
put(8.2, roar * (0.6 + 0.4 * np.sin(2 * np.pi * 29 * t)) * np.sin(np.pi * t / 0.8) ** 0.5, 0.15, 0.2, 0.5)
put(8.2, swell(0.9, 200, 3000, 2.0), 0.4, 0.2, 0.3)
crash(QUAKE, 1.35, 30, 0.1)
for i in range(14):  # とげが走る
    t = t_of(0.12)
    put(QUAKE + 0.02 * i, noise(0.12, 250, 3500) * np.exp(-t * 30), 0.20, 0.3 - i * 0.07, 0.4)
put(BLOWN, thump(0.4, 240, 60), 0.8, -0.3, 0.4)
put(BLOWN, metal(0.5, 700), 0.35, -0.3, 0.4)
crash(WALL, 0.95, 42, -0.7)

# ---- 盾。受けて、はじき返す ----
t = t_of(0.3)
put(12.60, noise(0.3, 300, 4000) * np.sin(np.pi * t / 0.3), 0.3, 0.2, 0.2)
for i, at in enumerate(BLOCKS):
    put(at, metal(0.8, 620 + 70 * i), 0.55, -0.2, 0.55)
    put(at, thump(0.3, 180, 62), 0.6, -0.2, 0.3)
put(PARRY, metal(1.6, 2600), 0.6, 0, 0.8)
put(PARRY, thump(0.9, 200, 38, 12), 0.95, 0, 0.5)
for j, m in enumerate((86, 90, 93, 98)):
    put(PARRY + j * 0.03, bell(m, 1.6), 0.2, (j - 1.5) * 0.3, 0.7)
put(14.25, swell(0.42, 900, 11000, 2.2), 0.42, -0.2, 0.3)
cut(STAB, 1900, 1.4, 0.1)
crash(STAB, 0.7, 46)
put(15.2, swell(0.3, 700, 9000, 1.6), 0.35, 0, 0.2)

mix.echo()
mix.out *= 0.92
mix.save(sys.argv[1], [("登場", 0.7, 1.4), ("つばぜり合い", 2.6, 3.5), ("連続斬り", 4.2, 5.4), ("たたき落とす", 5.95, 6.4), ("大技の前", 8.2, 9.1), ("大技", 9.15, 9.9), ("盾", 12.8, 13.6), ("はじき返す", 13.95, 14.4), ("反撃", 14.7, 15.2)])
