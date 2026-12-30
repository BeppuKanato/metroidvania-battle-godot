"""ダンジョンに潜っている間の画面表示の音を作る。秒は scripts/diorama/explore_trial.gd と同じ。
使い方: python3 tools/make_explore_sound.py 出力.wav"""
import sys

from end_sound_kit import *
from end_sound_kit import use
from slot_sound_kit import Mix, metal

END = 20.0
COMBO, FIRE, SHARD, NOTICE, CUP, MAP_ON, MAP_OFF, HIT, FULL, BURST, WAVE, GRAB, RAIN, CATCH, LAST, FIRE_2, COMBO_2, STEAL, TAKE = 1.2, 2.25, 3.17, 3.0, 4.1, 5.1, 6.25, 10.3, 10.85, 11.15, 11.6, 12.65, 13.0, 14.4, 15.1, 15.75, 16.15, 16.6, 17.2
LATE = 15.6  # ここから残り30秒
HOLD, FLY = 0.42, 0.80
mix = Mix(END)
put = use(mix)


def hit(at, big, pan=0.0):
    put(at - 0.03, whoosh(0.11, 900, 7000), 0.20 * big, pan, 0.2)
    put(at, thump(0.24, 185, 60, 26), 0.42 * big, pan, 0.25)
    put(at, metal(0.25, 2500), 0.09 * big, pan, 0.35)


def pop(at, pan):  # 敵が飛んで、コインが左下へ入る
    put(at, slide(76, 92, 0.13), 0.10, pan, 0.3)
    put(at, thump(0.2, 210, 80, 26), 0.28, pan, 0.3)
    for i in range(5):
        put(at + 0.05 + 0.04 * i + 0.45, bell(93 + (i % 2) * 2, 0.3), 0.05, -0.6, 0.3)


def treasure(at, n, first=False):  # 飛び出す「じゃーん」→ 飛ぶ → 左下で「きらーん」
    up = (0, 2, 4, 5, 7)[n - 2]
    put(at, thump(0.5, 150, 48, 10), 0.50, 0, 0.35)
    put(at, noise(0.5, 3000, 11000) * np.exp(-t_of(0.5) * 9), 0.10, 0, 0.6)
    for i, m in enumerate((60, 64, 67, 72, 76)):
        put(at + 0.012 * i, brass(m + up, 0.42 if not first else 0.62, 1.2), 0.085, 0, 0.5)
    for i, m in enumerate((84, 88, 91, 96, 100, 103)):
        put(at + 0.03 + i * 0.045, bell(m + up, 1.1), 0.085, 0.25 * (i % 3 - 1), 0.6)
    put(at + HOLD, slide(96 + up, 74 + up, FLY - HOLD), 0.06, -0.3, 0.4)
    put(at + HOLD, whoosh(FLY - HOLD, 700, 6000), 0.14, -0.3, 0.3)
    put(at + FLY, thump(0.2, 230, 95), 0.36, -0.5, 0.2)
    for i, m in enumerate((79, 84, 91, 96)):
        put(at + FLY + i * 0.035, bell(m + up, 1.0), 0.10, -0.5, 0.5)
    if first:  # 1位になった
        for i, m in enumerate((72, 72, 76, 79)):
            put(at + FLY + (0, 0.09, 0.18, 0.27)[i], brass(m + up, 0.09 if i < 3 else 0.6, 1.1), 0.09, 0, 0.5)


# 伴奏。1分に160拍で前へ進む。残り30秒で、さらに速く高く
BASS = (45, 45, 57, 45, 43, 43, 55, 43, 41, 41, 53, 41, 43, 43, 55, 59)
TUNE = (81, 0, 84, 83, 0, 79, 76, 0, 77, 0, 81, 79, 0, 74, 76, 79)
at, k = 0.1, 0
while at < END - 0.25:
    late = at >= LATE
    v = 0.4 if MAP_ON - 0.1 < at < MAP_OFF else 1.0
    lift = 2 if late else 0
    put(at, pluck(BASS[k % 16] + lift, 0.26), 0.15 * v, 0, 0.2)
    if k % 4 == 0:
        put(at, thump(0.13, 135, 55, 28), (0.27 if late else 0.21) * v)
    if k % 4 == 2:
        put(at, noise(0.1, 1200, 5000) * np.exp(-t_of(0.1) * 40), 0.13 * v, 0, 0.25)
    put(at, noise(0.04, 6000, 12000) * np.exp(-t_of(0.04) * 90), 0.045 * v, 0.3)
    if TUNE[k % 16]:
        put(at, box(TUNE[k % 16] + lift, 0.5), 0.05 * v, 0.2, 0.4)
    at += 0.1 if late else 0.1172 * 1.1
    k += 1

put(0.1, whoosh(0.35, 400, 3500), 0.10)
for a, b in ((0.55, 1.2), (1.75, 2.45), (2.88, 3.4), (3.85, 4.1), (6.3, 6.55), (7.05, 7.7), (7.98, 8.7), (9.6, 10.1), (12.1, 12.65), (12.8, 13.1), (13.98, 14.2), (16.8, 17.2), (17.75, 18.4), (18.68, 19.8)):
    steps(a, b, 0.09, 0.09)
for j, land in ((2.45, 2.88), (3.4, 3.85), (6.55, 7.05), (8.7, None), (13.1, 13.55), (14.2, None)):
    put(j, slide(62, 80, 0.14), 0.09, 0, 0.3)
    if land:
        put(land, thump(0.1, 200, 90), 0.18)
put(9.0, whoosh(0.5, 300, 2600), 0.20, 0, 0.3)
put(9.5, thump(0.3, 140, 55, 16), 0.42, 0, 0.3)
for d in (7.7, 13.7, 14.8, 18.4):                          # ダッシュ
    put(d, whoosh(0.32, 700, 7500), 0.30, 0, 0.25)
    put(d, slide(58, 77, 0.2), 0.07, 0, 0.3)
for c, big in ((COMBO, 0.85), (COMBO_2, 1.0)):
    for i, d in enumerate((0.05, 0.18, 0.42)):
        hit(c + d, big * (0.75 + 0.2 * i))
for s in (7.83, 13.83, 18.52):
    hit(s, 0.9)
for i, s in enumerate((1.33, 1.56, 2.42, 7.85, 13.85, 18.54)):
    pop(s, 0.2 if i < 4 else -0.2)
for f, land in ((FIRE, 2.42), (FIRE_2, 15.89)):
    put(f, whoosh(0.3, 250, 2600), 0.32, 0, 0.3)
    put(land, thump(0.4, 130, 45, 14), 0.42, 0, 0.4)
    put(land, noise(0.25, 300, 2600) * np.exp(-t_of(0.25) * 12), 0.18, 0, 0.4)
for i, m in enumerate((76, 81, 88)):                       # かけら
    put(SHARD + i * 0.05, box(m, 0.7), 0.11, 0.1, 0.5)
for i in range(2):                                         # 予告の鐘
    for m in (76, 83):
        put(NOTICE + i * 0.24, bell(m, 1.2), 0.09, 0.5, 0.6)
for i, m in enumerate((86, 91)):                           # 技がもどった
    put(FIRE + 7.0 + i * 0.06, box(m, 0.6), 0.13, 0.6, 0.4)
put(MAP_ON, noise(0.14, 1200, 6000) * np.exp(-t_of(0.14) * 20), 0.24)
put(MAP_OFF, noise(0.12, 900, 4500) * np.exp(-t_of(0.12) * 24), 0.20)
put(HIT - 0.1, whoosh(0.16, 300, 2500), 0.28, -0.1)
put(HIT, thump(0.45, 130, 42, 14), 0.58, 0, 0.3)
put(HIT, wood(420, 0.16), 0.22)
voice(HIT + 0.05, (90, 82), 0.12, 0.1, 0.10)
for i, m in enumerate((76, 80, 83, 88)):                   # 必殺技がたまった
    put(FULL + i * 0.045, bell(m, 0.9), 0.11, -0.6, 0.6)
put(BURST, swell(WAVE - BURST, 200, 5000), 0.28, 0, 0.3)
put(BURST, slide(52, 79, WAVE - BURST), 0.12, 0, 0.4)
put(WAVE, thump(1.0, 120, 34, 6), 0.75, 0, 0.5)
put(WAVE, noise(0.6, 200, 4500) * np.exp(-t_of(0.6) * 7), 0.32, 0, 0.6)
for m in (64, 71, 76, 80, 83):
    put(WAVE, brass(m, 0.55, 1.2), 0.075, 0, 0.6)
voice(WAVE + 0.12, (92, 88, 84, 80), 0.09, -0.5, 0.10)
put(STEAL + 0.02, slide(90, 66, 0.45), 0.08, -0.4, 0.5)
voice(STEAL + 0.1, (88, 84, 79), 0.09, -0.5, 0.10)
for i in range(2):                                         # 宝の雨
    put(RAIN + 0.12 * i, slide(100, 76, 0.9), 0.05, -0.4 - 0.2 * i, 0.6)
    put(RAIN + 0.12 * i + 0.95, bell(83 + 5 * i, 0.9), 0.09, -0.3, 0.5)
treasure(CUP, 2)
treasure(GRAB, 3)
treasure(CATCH, 4, True)
treasure(LAST, 5)
treasure(TAKE, 6)
for c, tones in ((CUP, (84, 88, 91)), (CATCH, (86, 91, 95)), (TAKE, (88, 91, 96, 91))):
    voice(c + 0.12, tones, 0.12, 0, 0.09)
put(LATE, bell(76, 1.5), 0.15, 0.5, 0.6)                   # 残り30秒。1秒ごとに刻む
for i in range(5):
    put(LATE + i, wood(1500, 0.08), 0.20, 0.5, 0.2)
finish(mix, sys.argv[1], [(0, 0.8), (0.3, 1.0), (19.4, 1.0), (END, 0.0)],
       [("走る・斬る", 0.6, 3), ("宝", 4.1, 5.0), ("地図", 5.2, 6.2), ("必殺技", 11.15, 12.2), ("1位", 14.4, 15.6), ("残り30秒", 15.6, 19)])
