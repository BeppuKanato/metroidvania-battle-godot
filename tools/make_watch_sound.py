"""観戦シアターの音を作る。秒は scripts/diorama/watch_trial.gd と同じ。
使い方: python3 tools/make_watch_sound.py 出力.wav"""
import sys

from end_sound_kit import *
from end_sound_kit import use
from slot_sound_kit import Mix, metal

END = 26.0
RUN, CLASH, JUMP, RACE, GRAB, FACES, BACK, BIRD, DIVE, CAVE, WAVE, SLASH, HOME = 3.6, 4.2, 6.0, 7.4, 8.2, 8.35, 11.0, 13.0, 14.4, 15.4, 17.4, 19.6, 21.0
mix = Mix(END)
put = use(mix)


def hit(at, big, pan=0.0):
    put(at, whoosh(0.16, 800, 6000), 0.18 * big, pan, 0.3)
    put(at + 0.05, thump(0.35, 160, 55, 22), 0.42 * big, pan, 0.3)
    put(at + 0.05, metal(0.35, 2300), 0.10 * big, pan, 0.4)


def murmur(at, end, vol):  # 客席のざわざわ
    while at < end:
        voice(at, tuple(int(x) for x in rng.integers(68, 90, int(rng.integers(2, 5)))), vol, rng.uniform(-0.8, 0.8), 0.11)
        at += rng.uniform(0.08, 0.2)


def beatline(at, end, step, notes, vol=1.0):
    k = 0
    while at < end - 0.02:
        put(at, pluck(notes[k % len(notes)], 0.35), 0.18 * vol)
        put(at, thump(0.15, 125, 55, 28), 0.20 * vol) if k % 2 == 0 else put(at, wood(950, 0.07), 0.09 * vol, 0.2)
        at += step
        k += 1


# 開演前のにぎわい
murmur(0.1, CLASH - 0.2, 0.030)
beatline(0.2, CLASH, 0.27, (48, 55, 52, 55, 53, 60, 55, 59))
for i, m in enumerate((72, 76, 79, 84, 81, 79, 76, 79, 77, 81, 84, 86)):
    put(0.2 + i * 0.27, brass(m - 12, 0.24, 0.9), 0.10, -0.1, 0.4)
    put(0.2 + i * 0.27, box(m, 0.6), 0.07, 0.2, 0.4)
claps(0.6, 2.4, 0.06)
steps(RUN - 0.6, CLASH - 0.05, 0.1, 0.10)
# ぶつかって、わっと沸く
hit(CLASH - 0.05, 1.1)
cheer(CLASH + 0.12, 0.045, 24)
beatline(CLASH + 0.5, JUMP - 0.3, 0.24, (45, 52, 45, 53))
murmur(CLASH + 0.7, JUMP - 0.4, 0.028)
# とびこえる間は、息をのむ
put(JUMP - 0.4, swell(0.45, 300, 3000), 0.12)
put(JUMP - 0.05, slide(64, 88, 0.55), 0.10, 0, 0.4)
hit(JUMP + 0.1, 0.8)
put(JUMP + 0.65, thump(0.2, 180, 80), 0.25)
cheer(JUMP + 0.35, 0.028, 14)
for i in range(6): # 宝へ。だんだん速く
    put(RACE + 0.8 * (1 - 0.68 ** i) * 1.12, thump(0.14, 110 + 12 * i, 60, 28), 0.28 + 0.03 * i)
put(RACE + 0.1, slide(60, 79, 0.65), 0.08)
# 取った！
put(GRAB, thump(0.6, 140, 46), 0.5, 0, 0.3)
for i, m in enumerate((84, 88, 91, 96, 100)):
    put(GRAB + i * 0.05, bell(m, 1.4), 0.10, 0.2 * i - 0.4, 0.6)
for at, ch, sec in ((0.05, (60, 64, 67, 72), 0.3), (0.38, (62, 65, 69, 74), 0.3), (0.71, (64, 67, 72, 76, 79), 1.5)):
    for m in ch:
        put(GRAB + at, brass(m, sec, 1.1), 0.095, 0, 0.5)
cheer(GRAB + 0.1, 0.070, 34)
cheer(GRAB + 0.9, 0.055, 28)
cheer(GRAB + 1.8, 0.040, 20)
for i, m in enumerate((74, 71, 68)): # 青い側の、がっくり
    voice(GRAB + 0.45 + i * 0.02, (m + 6, m + 3, m), 0.05, -0.7 + 0.1 * i, 0.22)
claps(GRAB + 1.5, 3.0, 0.12)
beatline(GRAB + 0.71, BIRD - 0.1, 0.27, (48, 55, 53, 57, 55, 59, 48, 55))
for i, m in enumerate((79, 84, 83, 79, 81, 84, 86, 84, 88)):
    put(BACK - 0.3 + i * 0.27, brass(m - 12, 0.25, 0.9), 0.10, 0, 0.4)
# 鳥が、穴へ
for i in range(2):
    put(BIRD + 0.05 + i * 0.16, slide(74, 69, 0.13), 0.13, 0.4, 0.4) # ほっほー
for i in range(8):
    put(BIRD + 0.36 + i * 0.13, whoosh(0.12, 250, 1500), 0.17, 0.4 - i * 0.05, 0.2)
murmur(BIRD, DIVE + 0.6, 0.018)
put(DIVE, slide(84, 55, 0.8), 0.09, 0, 0.6)
put(DIVE + 0.1, whoosh(0.7, 300, 2500), 0.18, 0, 0.5)
# ダンジョンの中。自分の番
for i, m in enumerate((45, 52, 57, 52, 43, 50, 55, 50, 45, 52, 57, 52, 48, 55)):
    put(CAVE + 0.1 + i * 0.4, pluck(m, 0.7), 0.15, 0, 0.5)
steps(CAVE + 0.1, WAVE - 0.25, 0.19, 0.12)
k = CAVE
while k < HOME - 0.1: # 後ろで、羽の音
    put(k, whoosh(0.13, 250, 1100), 0.055, -0.4, 0.3)
    k += 0.39
voice(WAVE + 0.15, (84, 88, 91), 0.13, 0.1, 0.11)
for i in range(2):
    put(WAVE + 0.65 + i * 0.17, slide(76, 71, 0.14), 0.11, -0.4, 0.5)
put(WAVE + 1.0, slide(58, 66, 0.14), 0.09, 0.5)
hit(SLASH, 0.9)
hit(SLASH + 0.24, 0.9)
# 街では、それをみんなが見ている
put(HOME - 0.02, swell(0.2, 500, 5000), 0.08)
murmur(HOME, HOME + 0.6, 0.03)
hit(HOME + 0.6, 1.2)
put(HOME + 0.68, slide(76, 98, 0.35), 0.09, 0.4, 0.4)
cheer(HOME + 0.75, 0.070, 34)
cheer(HOME + 1.7, 0.050, 26)
cheer(HOME + 2.9, 0.035, 18)
claps(HOME + 1.2, 3.4, 0.12)
beatline(HOME + 0.7, END - 0.6, 0.27, (48, 55, 53, 57, 55, 59, 48, 55))
for i, (m, d) in enumerate(((79, 2), (84, 1), (88, 1), (86, 2), (84, 1), (83, 1), (84, 4))):
    at = HOME + 0.75 + sum((2, 1, 1, 2, 1, 1, 4)[:i]) * 0.27
    for o, v in ((-12, 0.13), (-8, 0.05), (0, 0.05)):
        put(at, brass(m + o, d * 0.26, 1.0), v, 0, 0.5)
for m in (60, 64, 67, 72):
    put(HOME + 0.75 + 8 * 0.27, brass(m, 1.3, 1.0), 0.07, 0, 0.5)
finish(mix, sys.argv[1], [(0, 0.5), (0.4, 0.95), (CLASH, 1.0), (JUMP, 0.9), (GRAB, 1.0), (BIRD, 0.9), (CAVE, 0.95), (HOME, 1.05), (25.2, 1.0), (END, 0.0)],
       [("開演前", 0.5, 3.5), ("ぶつかる", 4.2, 5.6), ("取った", 8.2, 10.5), ("鳥", 13, 15), ("自分の番", 15.6, 19), ("歓声", 21.7, 25)])
