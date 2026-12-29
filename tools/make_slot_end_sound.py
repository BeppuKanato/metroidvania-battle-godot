"""スロットの「進撃」と「街への帰還」の音を作る。秒は scripts/diorama/slot_rush.gd と slot_home.gd と同じ。
使い方: python3 tools/make_slot_end_sound.py 進撃.wav 帰還.wav"""
import sys

import numpy as np

from slot_sound_kit import SR, Mix, band, bell, brass, metal, noise, note, rng, swell, t_of, thump


def pluck(m, sec=0.3):
    t = t_of(sec)
    f = note(m)
    return (np.sin(2 * np.pi * f * t) + 0.4 * np.sin(4 * np.pi * f * t) * np.exp(-t * 8)) * np.exp(-t * 9) * np.minimum(t / 0.003, 1)


def drums(put, at, q, beat, vol=1.0):
    put(at, thump(0.25, 140, 50), 0.48 * vol, 0, 0.1)
    t = t_of(0.15)
    if beat % 2:
        put(at, noise(0.15, 900, 9000) * np.exp(-t * 25), 0.24 * vol, 0, 0.3)
    for h in range(4):
        t = t_of(0.035)
        put(at + h * q / 4, noise(0.035, 6500, 15000) * np.exp(-t * 115), (0.09 if h % 2 == 0 else 0.055) * vol, 0.3, 0.1)


def pop(put, at, big=1.0, pan=0.0):  # 花火
    t = t_of(0.8)
    put(at, noise(0.8, 80, 2200) * np.exp(-t * 8), 0.32 * big, pan, 0.6)
    for k in range(12):
        t = t_of(0.06)
        put(at + 0.15 + k * 0.035 + rng.uniform(0, 0.02), noise(0.06, 4000, 14000) * np.exp(-t * 70), 0.09 * big * (1 - k / 14), pan, 0.3)


# ======== 進撃。速さ168。区切りごとに、1音ずつ高くなる ========
SPINS, STOPS = (1.3, 2.8, 4.3, 5.8, 9.0, 11.4, 14.3), (0.40, 0.65, 0.92)
STAGES, BEASTS, END = (0.0, 8.0, 10.4, 12.8), (9.2, 11.6, 13.25), 17.0
mix = Mix(END)
put = mix.put
put(0, noise(1.0, 60, 3000) * np.exp(-t_of(1.0) * 5), 0.45, 0, 0.5)
for i, m in enumerate((74, 78, 81, 86, 90)):
    put(0.12 + i * 0.05, brass(m - 12, 0.7, 1.4), 0.20, (i - 2) * 0.2, 0.4)
    put(0.12 + i * 0.05, bell(m + 12, 1.0), 0.16, (i - 2) * 0.2, 0.5)
q = 0.357
tune = (74, 74, 78, 81, 83, 81, 78, 81, 86, 86, 85, 83, 81, 83, 85, 86)
chords = ((50, 57, 62, 66), (55, 59, 62, 67), (57, 61, 64, 69), (50, 57, 62, 66))
b = 0
while 0.36 + b * q < END - 0.1:
    at = 0.36 + b * q
    up = sum(2 for s in STAGES[1:] if at >= s)  # 転調
    drums(put, at, q, b)
    root = chords[(b // 4) % 4][0] + up
    for h in range(4):
        put(at + h * q / 4, pluck(root - 12 + (12 if h % 2 else 0), 0.14), 0.20 if h == 0 else 0.13, -0.2, 0.1)
    if at > 1.1:
        put(at, brass(tune[b % 16] + up, q * 0.95, 1.2), 0.19, 0.1, 0.35)
        put(at, pluck(tune[b % 16] + up + 12, 0.4), 0.12, 0.35, 0.4)
        if up:
            put(at, brass(tune[b % 16] + up + 12, q * 0.9, 1.0), 0.09, -0.3, 0.4)
    if b % 2 == 0:
        for i, m in enumerate(chords[(b // 4) % 4][1:]):
            put(at, brass(m + up, q * 0.8, 0.7), 0.07, (i - 1) * 0.5, 0.3)
    b += 1
crowns = [6.72, 9.92, 12.32, 15.22]
for i, s in enumerate(SPINS):
    for r, e in enumerate(STOPS):
        at = s + e
        put(at, thump(0.16, 220, 95, 40), 0.30, (r - 1) * 0.3, 0.1)
        if i in (3, 4, 5, 6) and r == 2:
            continue
        t = t_of(0.16)
        put(at, noise(0.16, 2500, 13000) * np.exp(-t * 26), 0.26, 0.1, 0.35)
        put(at, metal(0.4, 1900 + 250 * r), 0.17, 0.1, 0.4)
        put(at + 0.02, np.sin(2 * np.pi * (500 * t_of(0.2) + 2200 * t_of(0.2) ** 2)) * np.exp(-t_of(0.2) * 16), 0.10, 0.4, 0.3)
        put(at + 0.4, bell(98 + 2 * r, 0.4), 0.10, 0, 0.3)  # メダルが上に届く
for i, at in enumerate(crowns):
    put(at, thump(0.6, 170, 45), 0.75, 0, 0.4)
    for j, m in enumerate((86, 90, 93, 98, 102)):
        put(at + j * 0.045, bell(m + 2 * i, 1.0), 0.20, (j - 2) * 0.3, 0.6)
    for j in range(16):
        put(at + 0.1 + j * 0.035, bell(int(rng.choice([98, 102, 105, 110])), 0.25), 0.08, rng.uniform(-0.7, 0.7), 0.3)
for at in STAGES[1:]:
    put(at - 0.4, swell(0.42, 800, 11000, 2.2), 0.42, 0, 0.3)
    put(at, noise(0.9, 3000, 15000) * np.exp(-t_of(0.9) * 4), 0.26, 0, 0.6)
for at in BEASTS:
    t = t_of(0.9)
    put(at, noise(0.9, 50, 2600) * np.exp(-t * 6), 0.55, 0.2, 0.5)
    put(at, thump(0.7, 180, 38, 12), 0.9, 0.1, 0.4)
    put(at, metal(0.8, 1400), 0.38, 0.1, 0.5)
# ダンジョン制覇
for x, notes, long in ((0, (62, 69, 74, 78, 86), 0.34), (0.36, (62, 69, 74, 78, 86), 0.16), (0.54, (67, 71, 79, 83, 88), 0.34), (0.9, (69, 73, 81, 85, 93), 1.0)):
    for i, m in enumerate(notes):
        put(13.4 + x, brass(m + 6, long, 1.4), 0.19, (i - 2) * 0.3, 0.45)
put(13.4, noise(1.8, 4000, 15000) * np.exp(-t_of(1.8) * 2.4), 0.30, 0, 0.7)
put(13.4, thump(1.0, 170, 36, 10), 0.9, 0, 0.5)
for at, pan in ((0.1, -.7), (0.3, .7), (0.65, -.8), (0.85, .8), (1.15, -.5)):
    pop(put, 13.4 + at, 1.0, pan)
mix.echo()
mix.out *= 0.86
mix.save(sys.argv[1], [("始まり", 0, 1), ("1連勝", 2, 6), ("3連勝", 8.2, 10.2), ("5連勝", 10.6, 12.6), ("制覇", 13.4, 14.8)])

# ======== 街への帰還。ゆったりした行進と、歓声 ========
WALK, TITLE, RAISE, TALLY, DONE, END = 0.0, 4.9, 5.1, 6.3, 7.7, 10.5
mix = Mix(END)
put = mix.put
t = t_of(END)  # 歓声。たくさんの声をざわめきで作る
crowd = sum(band(rng.standard_normal(len(t)), c * 0.8, c * 1.25) * (0.7 + 0.3 * np.sin(2 * np.pi * rng.uniform(0.6, 2.2) * t + rng.uniform(0, 6))) for c in (420, 640, 950, 1400, 2100))
crowd /= np.abs(crowd).max()
loud = np.interp(t, [0, 2, 4.8, 5.3, 6.2, 7.6, 7.8, 9.5, 10.5], [0.3, 0.45, 0.5, 1.0, 0.75, 0.65, 1.0, 0.75, 0.4])
put(0, crowd * loud, 0.36, -0.3, 0.3)
put(0, np.roll(crowd, 9000) * loud, 0.36, 0.3, 0.3)
for i in range(30):  # 口笛と、かけ声
    at = rng.uniform(0.3, 9.6)
    tt = t_of(0.35)
    f = rng.uniform(700, 1500)
    put(at, np.sin(2 * np.pi * np.cumsum(f * (1 + 0.35 * np.sin(np.pi * tt / 0.35))) / SR) * np.sin(np.pi * tt / 0.35), 0.03, rng.uniform(-0.8, 0.8), 0.5)
q = 0.5
march = [(0, 74, 1), (1, 74, .5), (1.5, 76, .5), (2, 78, 1), (3, 81, 1), (4, 79, 1), (5, 78, .5), (5.5, 76, .5), (6, 74, 1.5), (7.5, 76, .5), (8, 78, 1), (9, 79, .6)]
for x, m, long in march:
    put(0.1 + x * q, brass(m, long * q + 0.05, 1.0), 0.20, 0, 0.4)
    put(0.1 + x * q, brass(m - 12, long * q + 0.05, 0.8), 0.13, -0.2, 0.4)
for x in range(0, 10):
    at = 0.1 + x * q
    put(at, thump(0.4, 110, 48), 0.5, 0, 0.3)
    tt = t_of(0.12)
    for h in (0.25, 0.375):
        put(at + h, noise(0.12, 1200, 8000) * np.exp(-tt * 35), 0.13, 0.2, 0.3)
    for i, m in enumerate(((50, 57, 62), (55, 59, 62), (50, 57, 62), (57, 61, 64))[(x // 2) % 4]):
        put(at, brass(m, q * 0.8, 0.6), 0.10, (i - 1) * 0.5, 0.3)
# 剣を掲げる
at = RAISE + 0.25
put(at - 0.3, swell(0.3, 900, 10000, 2), 0.35, 0, 0.3)
put(at, thump(1.0, 160, 38, 10), 0.9, 0, 0.5)
put(at, metal(1.6, 2300), 0.42, 0, 0.8)
put(at, noise(1.8, 4000, 15000) * np.exp(-t_of(1.8) * 2.4), 0.24, 0, 0.7)
for x, notes, long in ((0, (62, 66, 69, 74, 78), 0.9), (0.95, (55, 62, 67, 71, 79), 0.55), (1.5, (57, 64, 69, 73, 81), 0.85), (2.35, (62, 69, 74, 78, 86), 2.6)):
    for i, m in enumerate(notes):
        put(at + x, brass(m, long, 1.2), 0.17, (i - 2) * 0.3, 0.45)
for i in range(26):  # 枚数が増える
    put(TALLY + 0.35 + (DONE - TALLY - 0.35) * i / 26, bell(80 + i * 0.7, 0.2, 0.5), 0.12, 0, 0.3)
for i, m in enumerate((86, 90, 93, 98, 102)):
    put(DONE + i * 0.045, bell(m, 1.8), 0.24, (i - 2) * 0.3, 0.7)
put(DONE, thump(0.8, 170, 42), 0.85, 0, 0.5)
for at, big, pan in ((0.5, .6, -.5), (1.2, .7, .5), (1.9, .6, 0), (2.8, .6, -.6), (3.6, .7, .6), (5.4, 1, -.7), (5.65, 1, .7), (6.2, .8, -.8), (6.7, .8, .8), (7.75, 1.1, -.7), (7.95, 1.1, .7), (8.5, .9, -.8), (8.9, .9, .8), (9.4, .9, -.7), (9.7, .9, .7)):
    pop(put, at, big, pan)
mix.echo()
sec = np.arange(len(mix.out)) / SR
mix.out *= np.interp(sec, [0, 4.8, 5.3, 9.6, END], [0.72, 0.8, 1.0, 0.95, 0.0])[:, None]
mix.save(sys.argv[2], [("行進", 0.5, 4.5), ("剣を掲げる", 5.3, 6.2), ("数える", 6.6, 7.6), ("確定", 7.7, 9)])
