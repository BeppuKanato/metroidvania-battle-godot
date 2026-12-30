"""起動してから街を歩き始めるまでの音を作る。秒は scripts/diorama/opening_trial.gd と同じ。
使い方: python3 tools/make_opening_sound.py 出力.wav"""
import sys

from end_sound_kit import *
from end_sound_kit import use
from slot_sound_kit import Mix, metal

END = 33.0
PICK, PRESS, LAND, HOP, SHORE, ENTER, MIRROR = 3.6, 4.8, 9.6, 10.0, 11.4, 14.4, 17.8
MAKE, DECIDE, DOOR, WATCH, WON = (18.8, 20.0, 21.2), 22.6, 23.8, 27.6, 28.9
mix = Mix(END)
put = use(mix)

t = t_of(ENTER) # 朝の海
sea = band(rng.standard_normal(len(t)), 180, 1500)
sea /= np.abs(sea).max()
put(0, sea * (0.45 + 0.55 * np.sin(2 * np.pi * 0.17 * t) ** 2) * np.interp(t, [0, 10, ENTER], [1, 1, 0.1]), 0.13, -0.2, 0.1)
for at, pan in ((0.4, -0.5), (3.0, 0.5), (7.4, 0.3), (11.0, -0.4)):
    for i in range(3):
        put(at + i * 0.24, slide(93, 86, 0.2), 0.028 * (1 - 0.2 * i), pan, 0.7)
# 題の曲。ゆっくり始まる、小さなポルカ
for i in range(9):
    put(0.5 + i * 0.055, bell(72 + [0, 2, 4, 5, 7, 9, 11, 12, 14][i], 0.8), 0.06, -0.4 + i * 0.1, 0.6)
h = 0.21  # 半拍
for i, m in enumerate((79, 76, 79, 84, 83, 81, 79, 0, 77, 74, 77, 83, 81, 79, 76, 0, 79, 84)):
    if m:
        put(1.0 + i * h, box(m, 0.8), 0.13, 0.1, 0.4)
        put(1.0 + i * h, pluck(m - 12, 0.3), 0.09, -0.1, 0.3)
for i in range(9):  # ぶん、ちゃ
    lo, hi = ((48, (64, 67)), (48, (64, 67)), (43, (62, 65)), (43, (62, 65)), (43, (62, 65)), (43, (62, 65)), (48, (64, 67)), (48, (64, 67)), (48, (64, 67)))[i]
    put(1.0 + i * 2 * h, pluck(lo if i % 2 == 0 else lo + 7, 0.4), 0.20)
    for m in hi:
        put(1.0 + (i * 2 + 1) * h, pluck(m, 0.18), 0.07, 0.2)
put(PICK, box(86, 0.3), 0.11)
click(PRESS)
for i, m in enumerate((79, 84, 88, 91)):
    put(PRESS + 0.02 + i * 0.06, bell(m, 1.2), 0.10, 0, 0.6)
# 舟で街へ。朝が明けていく
for i, (m, d) in enumerate(((72, 0), (76, 0.5), (79, 1.0), (84, 1.5), (83, 2.5), (79, 3.0), (81, 3.5), (77, 4.0), (79, 4.5))):
    put(5.6 + d, box(m, 1.4), 0.13, 0, 0.5)
    put(5.6 + d, box(m - 12, 1.4), 0.05, 0.2, 0.5)
for at, ch in ((5.6, (48, 55, 64, 67)), (7.6, (53, 60, 65, 69)), (9.1, (55, 59, 62, 67)), (10.8, (48, 55, 60, 64))):
    chord(at, ch, 2.1, 0.055)
    put(at, pluck(ch[0], 0.9), 0.18)
put(LAND - 0.05, wood(260, 0.25), 0.35, 0.1, 0.4)
put(HOP + 0.05, slide(72, 84, 0.2), 0.08)
put(HOP + 0.5, wood(420, 0.16), 0.28)
steps(HOP + 0.65, SHORE - 0.1, 0.2, 0.13)
# 岸を歩く
steps(SHORE + 0.1, ENTER - 0.3, 0.2, 0.13, -0.2)
for i, m in enumerate((76, 79, 84, 79, 77, 81, 84, 81, 79, 76)):
    put(SHORE + 0.15 + i * 0.27, pluck(m, 0.45), 0.14, 0.1)
    if i % 2 == 0:
        put(SHORE + 0.15 + i * 0.27, pluck((48, 55, 53, 57, 55)[i // 2], 0.5), 0.17)
# がらんとした部屋
put(ENTER - 0.1, slide(50, 57, 0.4), 0.05, 0, 0.6)
put(ENTER + 0.25, wood(300, 0.2), 0.25, 0, 0.6)
steps(ENTER + 0.35, ENTER + 2.05, 0.24, 0.15)
for i, m in enumerate((72, 71, 72, 76)):
    put(ENTER + 0.6 + i * 0.55, box(m, 1.4), 0.10, 0, 0.8)
put(MIRROR - 0.45, swell(0.5, 700, 6000), 0.09)
for i, m in enumerate((88, 91, 96)):
    put(MIRROR + i * 0.06, bell(m, 1.3), 0.08, 0, 0.7)
# 鏡の前。選ぶたびに弾む
for i in range(18):
    put(MIRROR + 0.3 + i * 0.3, pluck((60, 67, 64, 67, 57, 64, 60, 64, 53, 60, 57, 60, 55, 62, 59, 62, 55, 62)[i], 0.4), 0.12)
for k, at in enumerate(MAKE):
    put(at, slide(76 + 2 * k, 88 + 2 * k, 0.12), 0.18, -0.3)
    put(at + 0.05, box(84 + 2 * k, 0.7), 0.13, -0.3, 0.4)
click(DECIDE)
for i, m in enumerate((72, 76, 79, 84)):
    put(DECIDE + 0.1 + i * 0.09, brass(m, 0.35 if i < 3 else 0.9, 1.0), 0.11, 0, 0.4)
voice(DECIDE + 0.35, (84, 88, 91), 0.12, -0.3, 0.1)
# 扉が開いて、街の音がひらける
put(DOOR - 0.3, wood(330, 0.2), 0.30)
put(DOOR - 0.35, swell(0.5, 400, 6000), 0.16)
put(DOOR + 0.02, metal(0.9, 2300), 0.06, 0, 0.6)
beat = 0.4
melody = ((79, 0, 1.4), (84, 1.5, 1.4), (83, 3, 0.45), (84, 3.5, 0.45), (86, 4, 1.8), (81, 6, 0.9), (84, 7, 0.9), (79, 8, 1.8))
for m, b, long in melody:
    at = DOOR + 0.1 + b * beat
    put(at, brass(m - 12, long * beat * 1.1, 0.9), 0.15, -0.1, 0.5)
    put(at, brass(m, long * beat * 1.1, 0.7), 0.06, 0.2, 0.5)
    put(at, box(m + 12, 1.2), 0.05, 0.2, 0.6)
bars = ((48, 60, 64, 67), (53, 60, 65, 69), (50, 57, 65, 69), (55, 59, 62, 67), (48, 60, 64, 67), (45, 57, 60, 64), (53, 60, 65, 69), (55, 59, 65, 71), (48, 60, 64, 67), (48, 60, 67, 72), (48, 60, 67, 76))
for i, ch in enumerate(bars):
    at = DOOR + 0.1 + i * 2 * beat
    chord(at, ch, 2 * beat + 0.4, 0.05)
    for k in range(4):
        put(at + k * beat / 2, pluck(ch[0] if k % 2 == 0 else ch[2], 0.35), 0.15)
    put(at, thump(0.16, 120, 55, 28), 0.17)
    put(at + beat, wood(900, 0.07), 0.08)
steps(DOOR + 0.5, DOOR + 1.4, 0.2, 0.11)
for i in range(26): # 街のにぎわい
    voice(DOOR + 0.3 + i * 0.32, tuple(int(x) for x in rng.integers(66, 82, 3)), 0.016, rng.uniform(-0.8, 0.8), 0.1)
# 観戦。幕の中で、宝を取り合っている
for at, big in ((WON - 4.0, 0.25), (WON - 2.1, 0.3)):
    put(at, metal(0.3, 2300), 0.10 * big, 0.3, 0.7)
    put(at, thump(0.3, 150, 55, 22), 0.4 * big, 0.3, 0.6)
    cheer(at + 0.1, 0.05 * big, 14)
for i in range(6):
    put(WON - 0.8 + 0.8 * (1 - 0.68 ** i) * 1.12, thump(0.14, 110 + 12 * i, 60, 28), 0.24 + 0.03 * i)
put(WON, thump(0.6, 140, 46), 0.45, 0, 0.3)
for i, m in enumerate((84, 88, 91, 96, 100)):
    put(WON + i * 0.05, bell(m, 1.4), 0.09, 0.2 * i - 0.4, 0.6)
cheer(WON + 0.1, 0.060, 34)
cheer(WON + 0.9, 0.048, 28)
cheer(WON + 1.9, 0.036, 20)
claps(WON + 0.7, 2.8, 0.12)
for m in (60, 64, 67, 72, 76):
    put(WON + 0.71, brass(m, 1.5, 1.0), 0.08, 0, 0.5)
finish(mix, sys.argv[1], [(0, 0.4), (0.6, 0.9), (PRESS, 0.95), (SHORE, 0.95), (ENTER, 0.85), (MIRROR, 0.9), (DECIDE, 1.0), (DOOR, 1.05), (32.2, 1.05), (END, 0.0)],
       [("題", 0.6, 4.5), ("舟", 6, 9.5), ("部屋", 14.6, 17.5), ("鏡", 18.5, 22), ("街", 24, 27.5), ("観戦", 28.9, 32)])
