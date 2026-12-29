"""「住民のお願い」（灯台）の音を作る。秒は scripts/diorama/lighthouse_trial.gd と同じ。
使い方: python3 tools/make_lighthouse_sound.py 出力.wav"""
import sys

import numpy as np

from slot_sound_kit import SR, Mix, band, bell, brass, metal, noise, note, rng, swell, t_of, thump

TURN, ASK, PICK, SAY, STUN, DROP, SIT, KNEEL, HANDS = 3.7, 4.1, 6.0, 6.8, 7.4, 8.0, 8.7, 10.0, 11.2
WIPE, NEXT, LIT, FOUND, DOCK, DOWN, EMBRACE, END = 13.4, 14.9, 16.0, 18.3, 22.6, 23.2, 25.0, 28.5
mix = Mix(END)
put = mix.put


def box(m, sec=1.6):
    t = t_of(sec)
    f = note(m)
    return (np.sin(2 * np.pi * f * t) + 0.35 * np.sin(2 * np.pi * f * 3 * t) * np.exp(-t * 9) + 0.12 * np.sin(2 * np.pi * f * 6.1 * t) * np.exp(-t * 20)) * np.exp(-t * 2.8) * np.minimum(t / 0.003, 1)


def strings(m, sec):  # ゆっくりふくらむ弦
    t = t_of(sec)
    s = np.zeros_like(t)
    for cents in (-6, 0, 7):
        f = note(m) * 2 ** (cents / 1200)
        ph = 2 * np.pi * f * t + 0.12 * np.sin(2 * np.pi * 5.2 * t) * np.minimum(t, 1)
        for k in range(1, 7):
            s += np.sin(ph * k) / k * np.exp(-k * 0.45)
    return s / 3 * np.sin(np.pi * np.minimum(t / sec, 1)) ** 0.55


def voice(at, tones, vol=0.13, pan=0.0, gap=0.13, low=0):
    for i, m in enumerate(tones):
        t = t_of(gap * 0.95)
        f = note(m - low) * (1 + 0.04 * np.sin(np.pi * t / t[-1]))
        ph = 2 * np.pi * np.cumsum(f) / SR
        put(at + i * gap, (np.sin(ph) + 0.5 * np.sin(2 * ph) + 0.22 * np.sin(3 * ph)) * np.sin(np.pi * t / t[-1]) ** 0.7, vol, pan, 0.3)


def horn(at, vol, pan):  # 船の汽笛
    t = t_of(1.5)
    s = sum(np.sin(2 * np.pi * f * k * t) / k for f in (147, 175) for k in (1, 2, 3))
    put(at, s * np.minimum(t / 0.12, 1) * np.minimum((1.5 - t) / 0.4, 1).clip(0), vol, pan, 0.9)


t = t_of(END)  # 波
sea = band(rng.standard_normal(len(t)), 180, 1500)
sea /= np.abs(sea).max()
put(0, sea * (0.45 + 0.55 * np.sin(2 * np.pi * 0.17 * t) ** 2), 0.13, -0.3, 0.1)
put(0, np.roll(sea, 30000) * (0.45 + 0.55 * np.cos(2 * np.pi * 0.14 * t) ** 2), 0.13, 0.3, 0.1)
for i, m in enumerate((69, 72, 76, 74, 72, 71, 69)):  # さびしい曲
    put(0.4 + i * 0.85, box(m), 0.16, 0.1, 0.6)
for at, ch in ((0.3, (45, 52, 60)), (2.6, (41, 48, 57)), (4.9, (40, 47, 56))):
    for m in ch:
        put(at, strings(m, 2.5), 0.05, 0, 0.5)
horn(1.7, 0.05, -0.6)  # 遠くで、船が呼んでいる
for k in range(11):
    put(0.15 + k * 0.29, thump(0.09, 250 + 30 * (k % 2), 150, 40), 0.13, -0.5 + k * 0.04, 0.2)
voice(ASK + 0.08, (74, 76, 74, 72, 74, 71), 0.10)
voice(ASK + 1.0, (72, 74, 76, 77, 76, 74, 72, 71, 69), 0.10)
put(PICK, box(86, 0.3), 0.10)
s = t_of(0.12)
put(SAY - 0.05, np.sin(2 * np.pi * (520 - 1500 * s) * s) * np.exp(-s * 35), 0.32)
for i in range(28):
    put(SAY + 0.48 + i * 0.022, bell(int(rng.choice([93, 98, 102])), 0.2), 0.06, -0.1, 0.3)
# 灯りが手から落ちて、転がる
put(DROP + 0.34, metal(0.6, 900), 0.30, 0.2, 0.5)
put(DROP + 0.34, thump(0.2, 210, 95), 0.40, 0.2, 0.3)
put(DROP + 0.62, metal(0.35, 1050), 0.13, 0.25, 0.5)
put(DROP + 0.83, metal(0.25, 1150), 0.07, 0.3, 0.5)
rr = t_of(1.1)
put(DROP + 0.6, band(rng.standard_normal(len(rr)), 200, 900) / 3 * np.exp(-rr * 2.4), 0.06, 0.3, 0.2)
# 声にならない喜び。弦が、少しずつ明るくなる
for i in range(5):
    q = t_of(0.28)
    f = 560 - 25 * i
    put(SIT + 0.75 + i * 0.52 + rng.uniform(0, 0.08), np.sin(2 * np.pi * np.cumsum(f * (1 - 0.18 * q / 0.28)) / SR) * np.sin(np.pi * q / 0.28), 0.045, 0.1, 0.4)
for at, ch, sec in ((SIT + 0.2, (53, 60, 65, 69), 2.4), (SIT + 2.1, (48, 55, 64, 72), 2.4), (SIT + 3.8, (50, 57, 65, 74), 1.6)):
    for m in ch:
        put(at, strings(m, sec), 0.065, 0, 0.6)
for i, m in enumerate((77, 81, 84, 83, 79, 76)):
    put(KNEEL + 0.2 + i * 0.5, box(m), 0.13, 0.1, 0.6)
voice(HANDS + 0.4, (72, 71, 69, 71, 72), 0.05, 0.1, 0.17)
for i in range(2):  # 鐘
    s = t_of(2.4)
    put(WIPE + 0.4 + i * 0.7, sum(np.sin(2 * np.pi * 392 * r * s) * np.exp(-s * (1.5 + k)) / (1 + k) for k, r in enumerate((0.5, 1, 1.19, 2.0, 2.74))), 0.15, 0, 0.8)
# ---- 灯台がともる ----
put(LIT - 0.7, swell(0.72, 300, 5000, 2.0), 0.16, 0.5, 0.5)
put(LIT, thump(0.9, 130, 45, 12), 0.7, 0.4, 0.6)
put(LIT, metal(1.0, 520), 0.16, 0.4, 0.7)
for i, m in enumerate((69, 76, 81, 85, 88)):
    put(LIT + i * 0.05, bell(m, 2.6, 0.5), 0.15, (i - 2) * 0.25, 0.8)
turnt = t_of(DOCK - LIT)  # 光がまわる、低いうなり
put(LIT, np.sin(2 * np.pi * 73.4 * turnt) * (0.6 + 0.4 * np.sin(2 * np.pi * 0.34 * turnt)) * np.minimum(turnt, 1) * np.minimum((turnt[-1] - turnt), 1), 0.06, 0.4, 0.3)
prog = ((LIT, (45, 57, 64, 69, 73), 2.4), (FOUND, (50, 57, 66, 69, 74), 2.3), (FOUND + 2.1, (47, 54, 62, 66, 74), 2.3), (DOCK, (52, 59, 64, 68, 74), 1.7), (DOWN + 0.9, (45, 57, 64, 69, 76), 1.8), (EMBRACE, (50, 57, 62, 69, 78), 2.6), (EMBRACE + 2.0, (45, 57, 64, 73, 81), 1.8))
for at, ch, sec in prog:
    for i, m in enumerate(ch):
        put(at, strings(m, sec), 0.085, (i - 2) * 0.3, 0.6)
tune = ((FOUND, 78, 1.0), (FOUND + 0.9, 81, 0.6), (FOUND + 1.4, 79, 0.6), (FOUND + 1.9, 78, 0.7), (FOUND + 2.5, 76, 0.7), (FOUND + 3.1, 74, 0.7), (FOUND + 3.7, 76, 0.8), (DOCK + 0.1, 80, 1.0), (DOWN + 0.9, 81, 0.8), (DOWN + 1.5, 83, 0.6), (EMBRACE, 86, 1.6), (EMBRACE + 1.1, 85, 0.6), (EMBRACE + 1.5, 81, 0.6), (EMBRACE + 2.0, 81, 1.6))
for at, m, sec in tune:
    put(at, brass(m - 12, sec + 0.1, 0.5), 0.12, 0, 0.5)
    put(at, box(m), 0.18, 0.15, 0.6)
horn(FOUND + 0.5, 0.17, -0.4)  # 船が、光に気づいて答える
horn(DOCK - 1.4, 0.22, 0.0)
put(DOCK, thump(0.35, 130, 60), 0.4, 0.2, 0.4)
put(DOWN + 0.5, thump(0.18, 220, 100), 0.35, 0.2, 0.3)
voice(DOCK - 1.4, (67, 71, 74), 0.09, 0.2, 0.12, 5)
voice(EMBRACE + 0.3, (72, 74, 76), 0.07, 0, 0.16)
voice(EMBRACE + 0.9, (69, 71, 67), 0.07, 0.1, 0.16, 7)
for k in range(12):
    put(LIT + 1.0 + k * 0.24, thump(0.09, 250, 150, 40), 0.10, -0.6 + 0.02 * k, 0.2)
for i in range(30):
    s = t_of(0.05)
    put(EMBRACE + 0.8 + i * 0.075 + rng.uniform(0, 0.03), noise(0.05, 900, 5000) * np.exp(-s * 80), 0.07, rng.uniform(-0.8, 0.0), 0.3)
mix.echo()
sec = np.arange(len(mix.out)) / SR
mix.out *= np.interp(sec, [0, 0.4, SAY, STUN, SIT, SIT + 1.5, WIPE, NEXT, LIT, FOUND, EMBRACE, 27.2, END], [0.3, 0.95, 0.95, 0.6, 0.7, 1.1, 0.95, 0.75, 1.0, 1.05, 1.15, 1.1, 0.0])[:, None]
mix.save(sys.argv[1], [("さびしい", 0.5, 3.6), ("止まる", 7.5, 7.95), ("泣く", 9, 12), ("ともる", 16, 17.5), ("帰る", 18.5, 22), ("抱き合う", 25, 27)])
