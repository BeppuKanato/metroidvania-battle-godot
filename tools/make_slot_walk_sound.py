"""スロットの「ふだん」と「扉の前」の音を作る。秒は scripts/diorama/slot_walk.gd と同じ。
使い方: python3 tools/make_slot_walk_sound.py 出力.wav"""
import sys

import numpy as np

from slot_sound_kit import SR, Mix, bell, brass, metal, noise, note, rng, swell, t_of, thump

SPINS, STOPS, FLY = (0.8, 4.4, 8.0, 11.6), (1.0, 1.5, 2.0), 0.55
FULL, HUSH, CIRCLE, PUSH, OPEN, GAZE, END = 14.15, 15.1, 16.0, (18.0, 19.2, 20.5), 21.9, 22.7, 24.2
mix = Mix(END)
put = mix.put


def pluck(m, sec=0.5):
    t = t_of(sec)
    f = note(m)
    return (np.sin(2 * np.pi * f * t) + 0.4 * np.sin(4 * np.pi * f * t) * np.exp(-t * 8) + 0.15 * np.sin(8 * np.pi * f * t) * np.exp(-t * 16)) * np.exp(-t * 7) * np.minimum(t / 0.003, 1)


# ---- 道中。走りながら戦う、勢いのある曲（1回まわす3.6秒で、ちょうど8拍） ----
HITS = ((1.8, 0), (2.3, 0), (5.4, 0), (5.9, 0), (9.0, 0), (9.25, 0), (9.5, 0), (10.26, 1))
BOULDER = 13.6
q = 0.45
tune = (74, 74, 81, 79, 78, 74, 76, 78, 79, 79, 83, 81, 78, 76, 74, 69)
bass = (50, 50, 55, 55, 57, 57, 52, 57)
b = 0
while 0.35 + b * q < FULL - 0.1:
    at = 0.35 + b * q
    put(at, brass(tune[b % 16], 0.24, 0.9), 0.10, 0.1, 0.3)
    put(at, pluck(tune[b % 16] + 12), 0.09, 0.3, 0.3)
    for h in range(4):  # 走る低音と、小さな太鼓
        put(at + h * q / 4, pluck(bass[b % 8] - 12 + (12 if h % 2 else 0), 0.16), 0.19 if h == 0 else 0.12, -0.2, 0.1)
        tt = t_of(0.04)
        put(at + h * q / 4, noise(0.04, 6000, 14000) * np.exp(-tt * 110), 0.07 if h % 2 == 0 else 0.04, 0.3, 0.1)
    put(at, thump(0.22, 130, 52), 0.34, 0, 0.1)
    if b % 2:
        tt = t_of(0.14)
        put(at, noise(0.14, 900, 8000) * np.exp(-tt * 28), 0.15, 0, 0.25)
    b += 1
for i, (at, big) in enumerate(HITS):  # 斬る
    put(at - 0.08, swell(0.09, 900, 8000), 0.24, 0, 0.2)
    put(at, thump(0.4 if big else 0.2, 220, 70 if big else 110), 0.75 if big else 0.42, 0.1, 0.35)
    put(at, metal(0.35, 2100 + 160 * (i % 3)), 0.22, 0.1, 0.4)
    tt = t_of(0.3)
    put(at + 0.02, np.sin(2 * np.pi * (460 * tt + (900 if big else 1700) * tt**2)) * np.exp(-tt * 13), 0.16, 0.3, 0.3)
tt = t_of(BOULDER - SPINS[3] - 0.1)  # 岩が迫る
put(SPINS[3] + 0.1, noise(len(tt) / SR, 40, 320)[: len(tt)] * (0.6 + 0.4 * np.sin(2 * np.pi * 9 * tt)) * (tt / tt[-1]), 0.55, -0.5, 0.3)
tt = t_of(1.0)
put(BOULDER, noise(1.0, 60, 2600) * np.exp(-tt * 5), 0.65, -0.2, 0.6)
put(BOULDER, thump(0.8, 170, 40), 0.9, -0.1, 0.5)
put(BOULDER, metal(0.7, 1500), 0.35, 0, 0.6)
for i, s in enumerate(SPINS):
    tt = t_of(0.12)
    put(s, np.sin(2 * np.pi * (420 - 1400 * tt) * tt) * np.exp(-tt * 40) + 0.4 * noise(0.12, 900, 5000) * np.exp(-tt * 90), 0.42, 0.5, 0.1)
    k = 0
    while s + 0.08 + k * 0.075 < s + STOPS[2]:  # 回る音は、列が止まるごとに減る
        now = 0.08 + k * 0.075
        left = sum(now < e for e in STOPS)
        tt = t_of(0.03)
        put(s + now, noise(0.03, 1200, 5000) * np.exp(-tt * 180), 0.035 * left, 0, 0.1)
        k += 1
    for r, e in enumerate(STOPS):
        put(s + e, thump(0.2, 210, 95, 40), 0.40, (r - 1) * 0.4, 0.15)
        put(s + e, metal(0.12, 800) * np.exp(-t_of(0.12) * 40), 0.16, (r - 1) * 0.4, 0.1)
    for k in range(9):  # 足音
        tt = t_of(0.05)
        put(s + 0.2 + k * 0.2, noise(0.05, 300, 2200) * np.exp(-tt * 90), 0.09, -0.1, 0.35)
# 灯り。1つ増えるたびに、1音ずつ高い
for i, at in enumerate((SPINS[0] + STOPS[0], SPINS[2] + STOPS[1], SPINS[3] + STOPS[2])):
    put(at + 0.05, bell(74 + i * 2, 0.6, 0.5), 0.18, 0, 0.4)
    for j, m in enumerate((81, 88)):
        put(at + FLY + j * 0.07, bell(m + (0, 2, 5)[i], 1.4), 0.26, 0.3, 0.6)
# 冠が3つ。宝箱が爆発する
at = SPINS[1] + STOPS[2] + 0.1
put(at + 0.08, thump(0.7, 170, 42), 0.8, 0, 0.5)
tt = t_of(1.0)
put(at + 0.08, noise(1.0, 3000, 14000) * np.exp(-tt * 4), 0.20, 0, 0.6)
for i, m in enumerate((74, 78, 81, 86, 81, 86)):
    put(at + i * 0.09, brass(m, 0.16 if i < 5 else 0.5), 0.17, 0, 0.3)
for i in range(16):
    put(at + 0.15 + i * 0.05, bell(int(rng.choice([98, 102, 105])), 0.25), 0.09, rng.uniform(-0.6, 0.6), 0.3)
# 10個そろう
for i, m in enumerate((74, 78, 81, 86, 90, 93, 98, 102)):
    put(FULL + i * 0.07, bell(m, 1.6), 0.24, (i - 4) * 0.18, 0.7)
put(FULL, thump(0.6, 160, 45), 0.6, 0, 0.4)

# ---- 扉の前。曲が消えて、うなりだけ ----
t = t_of(0.8)
put(HUSH, np.sin(2 * np.pi * np.cumsum(300 * 2 ** (-2.6 * t)) / SR) * np.exp(-t * 3), 0.24, 0, 0.5)
put(HUSH + 0.35, thump(0.6, 90, 40), 0.5, 0, 0.5)
t = t_of(OPEN - HUSH - 0.3)
put(HUSH + 0.3, (np.sin(2 * np.pi * 41 * t) + 0.5 * np.sin(2 * np.pi * 61.7 * t) + 0.25 * np.sin(2 * np.pi * 123 * t)) * np.minimum(t / 1.5, 1) * (0.4 + 0.6 * t / t[-1]), 0.15, 0, 0.2)
for i, m in enumerate((62, 65, 69, 70, 74, 77, 81, 82, 86, 89)):  # 灯りが、扉のまわりに1つずつ
    put(CIRCLE + 0.35 + i * 0.12, bell(m, 1.5, 0.6), 0.17, (i - 4.5) * 0.17, 0.8)
for i, (at, notes) in enumerate(zip(PUSH, ((69, 76), (72, 79, 84), (75, 82, 87, 94)))):  # 期待の合図は、とどめの一撃と同じ音
    much = 0.6 + 0.2 * i
    put(at, thump(0.9, 120, 34, 12), much, 0, 0.6)
    tt = t_of(0.5)
    put(at, noise(0.5, 80, 900) * np.exp(-tt * 9), much * 0.6, 0, 0.6)
    put(at, metal(0.6, 330 + 60 * i), 0.25 + 0.05 * i, 0, 0.6)
    for j, m in enumerate(notes):
        put(at + 0.06 + j * 0.05, bell(m, 1.5), 0.14 + 0.05 * i, (j - 1) * 0.3, 0.6)
    for k in range(6):  # 石のかけら
        tt = t_of(0.04)
        put(at + 0.4 + k * 0.07 + rng.uniform(0, 0.04), noise(0.04, 1500, 6000) * np.exp(-tt * 120), 0.10, rng.uniform(-0.6, 0.6), 0.4)
for at, vol in ((18.65, 0.4), (19.0, 0.3), (19.75, 0.5), (20.05, 0.35), (21.0, 0.6), (21.25, 0.42)):  # 鼓動
    put(at, thump(0.3, 80, 44, 30), vol, 0, 0.15)
sec = OPEN - PUSH[2] - 0.2
put(PUSH[2] + 0.15, swell(sec, 1200, 9000, 2.5), 0.22, 0, 0.3)
# 開く。重い石の音と、低い金管
t = t_of(1.4)
put(OPEN, noise(1.4, 40, 700) * np.exp(-t * 2.2) * (0.7 + 0.3 * np.sin(2 * np.pi * 17 * t)), 0.75, 0, 0.5)
put(OPEN, thump(1.0, 130, 32, 10), 0.9, 0, 0.5)
for m, v in ((38, 0.34), (45, 0.26), (50, 0.24), (53, 0.20)):
    put(OPEN + 0.05, brass(m, 2.2, 1.2), v, 0, 0.4)
# 敵の目。うなり声
t = t_of(1.2)
f = 72 + 26 * np.sin(np.pi * np.minimum(t / 0.9, 1))
roar = sum(np.sin(2 * np.pi * np.cumsum(f * k * (1 + 0.012 * rng.standard_normal() )) / SR) / k**0.6 for k in range(1, 12))
put(GAZE, roar * (0.6 + 0.4 * np.sin(2 * np.pi * 31 * t)) * np.sin(np.pi * np.minimum(t / 1.2, 1)) ** 0.6, 0.13, 0, 0.6)
put(GAZE, metal(0.9, 2100), 0.30, 0, 0.7)
put(END - 0.9, swell(0.9, 700, 11000, 2.2), 0.45, 0, 0.2)

mix.echo()
sec = np.arange(len(mix.out)) / SR
mix.out *= np.interp(sec, [0, FULL - 0.1, FULL, HUSH, CIRCLE, PUSH[0], PUSH[2], OPEN - 0.02, OPEN], [0.72, 0.72, 0.95, 0.7, 0.6, 0.72, 0.95, 0.95, 1.15])[:, None]
mix.save(sys.argv[1], [("ふだん", 1, 14), ("10個そろう", FULL, HUSH), ("しずか", 17.6, 18), ("青", 18, 18.6), ("緑", 19.2, 19.7), ("赤", 20.5, 21), ("開く", OPEN, 23.5)])
