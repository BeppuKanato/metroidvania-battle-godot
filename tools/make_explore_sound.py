"""ダンジョンに潜っている間の画面表示の音を作る。秒は scripts/diorama/explore_trial.gd と同じ。
使い方: python3 tools/make_explore_sound.py 出力.wav"""
import sys

from end_sound_kit import *
from end_sound_kit import use
from slot_sound_kit import Mix, metal

END = 30.0
COMBO, POP_1, FIRE, POP_2, SHARD, CUP, NOTICE, MAP_ON, MAP_OFF, HIT, FULL, BURST, WAVE, GRAB, RAIN, CATCH, LAST = 2.7, 3.45, 5.2, 5.75, 8.3, 10.2, 12.0, 12.9, 15.2, 17.86, 18.7, 19.4, 20.0, 21.7, 22.0, 25.0, 27.8
FLY = 0.65
mix = Mix(END)
put = use(mix)


def hit(at, big, pan=0.0):
    put(at, whoosh(0.15, 800, 6000), 0.18 * big, pan, 0.3)
    put(at + 0.04, thump(0.3, 170, 58, 22), 0.40 * big, pan, 0.3)
    put(at + 0.04, metal(0.3, 2300), 0.09 * big, pan, 0.4)


def poof(at, pan):
    put(at, slide(80, 60, 0.2), 0.12, pan, 0.3)
    put(at, whoosh(0.3, 400, 3000), 0.18, pan, 0.4)
    for i in range(5): # コインが左下へ入る
        put(at + 0.05 + 0.07 * i + 0.6, bell(93 + (i % 2) * 2, 0.35), 0.055, -0.6, 0.3)


def treasure(at, n):  # 取った → 飛ぶ → 左下に収まる
    put(at, bell(88, 0.8), 0.12, 0, 0.5)
    put(at + 0.05, slide(72, 91, FLY - 0.1), 0.05, -0.2, 0.4)
    for i, m in enumerate((79, 84, 88, 91)[:3 + (n > 2)]):
        put(at + FLY + i * 0.06, bell(m + min(n, 4), 1.1), 0.12, -0.5, 0.5)
    put(at + FLY, thump(0.16, 220, 110), 0.25, -0.5)


# 伴奏。残り30秒（26秒から）で、速く、高くなる
BASS = (45, 52, 57, 52, 43, 50, 55, 50, 41, 48, 53, 48, 43, 50, 55, 59)
at, k = 0.3, 0
while at < END - 0.4:
    late = at >= 26.0
    quiet = 0.45 if MAP_ON - 0.1 < at < MAP_OFF else 1.0
    put(at, pluck(BASS[k % 16] + (2 if late else 0), 0.45), 0.15 * quiet, 0, 0.3)
    if k % 2 == 0:
        put(at, thump(0.13, 120, 55, 28), (0.22 if late else 0.13) * quiet)
    else:
        put(at, wood(1000, 0.06), (0.10 if late else 0.05) * quiet, 0.25)
    if k % 8 in (0, 3, 6):
        put(at, box((69, 72, 76, 79, 77, 72, 74, 71)[(k // 3) % 8] + (2 if late else 0), 0.9), 0.055 * quiet, 0.2, 0.6)
    at += 0.17 if late else 0.25
    k += 1

put(0.2, whoosh(0.4, 400, 3500), 0.10)                     # 表示がすべりこむ
for i, m in enumerate((72, 79)):
    put(0.55 + i * 0.08, box(m, 0.5), 0.08)
for a, b in ((0.7, 2.6), (4.1, 4.95), (6.1, 7.2), (7.9, 8.3), (9.55, 10.2), (13.3, 14.6), (20.9, 21.7), (22.1, 24.2), (26.6, 27.8)):
    steps(a, b, 0.19, 0.09)
for j in (7.25, 8.9, 15.4, 16.1, 24.3):
    put(j, slide(62, 76, 0.18), 0.09, 0, 0.3)
    put(j + 0.6, thump(0.12, 190, 90), 0.16)
for i, d in enumerate((0.0, 0.25, 0.66)):
    hit(COMBO + d, 0.7 + 0.2 * i)
poof(POP_1, 0.1)
put(FIRE - 0.18, swell(0.2, 400, 3000), 0.12)
put(FIRE, whoosh(0.55, 200, 2200), 0.32, 0.2, 0.3)
put(POP_2, thump(0.45, 130, 45, 14), 0.42, 0.4, 0.4)
put(POP_2, noise(0.3, 300, 2600) * np.exp(-t_of(0.3) * 12), 0.20, 0.4, 0.4)
poof(POP_2, 0.4)
for i, m in enumerate((76, 81, 88)):                        # かけら
    put(SHARD + i * 0.07, box(m, 0.8), 0.11, 0.1, 0.5)
put(FIRE + 7.0, box(86, 0.7), 0.13, 0.6, 0.4)               # 技がもどった
put(FIRE + 7.0 + 0.07, box(91, 0.7), 0.10, 0.6, 0.4)
treasure(CUP, 2)
voice(CUP + 0.25, (84, 88, 91), 0.12, 0, 0.11)
for i in range(2):                                          # 予告の鐘
    for m in (76, 83):
        put(NOTICE + i * 0.32, bell(m, 1.4), 0.11, 0.6, 0.7)
put(MAP_ON, noise(0.16, 1200, 6000) * np.exp(-t_of(0.16) * 18), 0.24)  # 紙を開く、閉じる
put(MAP_ON + 0.1, wood(500, 0.1), 0.12)
put(MAP_OFF, noise(0.14, 900, 4500) * np.exp(-t_of(0.14) * 22), 0.20)
voice(16.8, (74, 78, 76), 0.09, 0.5, 0.11)
put(HIT - 0.12, whoosh(0.2, 300, 2500), 0.25, 0.2)
put(HIT, thump(0.45, 130, 42, 14), 0.55, 0, 0.3)
put(HIT, wood(420, 0.16), 0.22)
voice(HIT + 0.06, (90, 82), 0.12, -0.1, 0.12)
for i, m in enumerate((76, 80, 83, 88)):                    # 必殺技がたまった
    put(FULL + i * 0.06, bell(m, 1.0), 0.11, -0.6, 0.6)
put(BURST, swell(WAVE - BURST, 200, 5000), 0.28, 0, 0.3)
put(BURST, slide(52, 76, WAVE - BURST), 0.12, 0, 0.4)
put(WAVE, thump(1.0, 120, 34, 6), 0.72, 0, 0.5)
put(WAVE, noise(0.7, 200, 4000) * np.exp(-t_of(0.7) * 6), 0.30, 0, 0.6)
for m in (64, 71, 76, 80, 83):
    put(WAVE, brass(m, 0.7, 1.2), 0.075, 0, 0.6)
put(WAVE + 0.1, slide(88, 66, 0.7), 0.07, 0.5, 0.5)
voice(WAVE + 0.2, (92, 88, 84, 80), 0.09, 0.6, 0.12)
treasure(GRAB, 3)
for i in range(2):                                          # 宝の雨
    put(RAIN + 0.5 * i, slide(100, 76, 1.05), 0.05, 0.4 + 0.2 * i, 0.6)
    put(RAIN + 0.5 * i + 1.1, bell(83 + 5 * i, 1.0), 0.09, 0.3 + 0.2 * i, 0.5)
    put(RAIN + 0.5 * i + 1.1, thump(0.15, 200, 100), 0.2, 0.3)
for i in range(12):
    put(RAIN + i * 0.1, bell(int(rng.integers(88, 104)), 0.5), 0.025, rng.uniform(-0.7, 0.7), 0.6)
treasure(CATCH, 4)
voice(CATCH + 0.2, (86, 91, 95), 0.12, 0, 0.11)
for i, m in enumerate((72, 76, 79, 84)):                    # 1位になった
    put(CATCH + FLY + 0.12 + i * 0.09, brass(m, 0.16 if i < 3 else 0.7, 1.1), 0.09, 0, 0.5)
put(26.0, bell(76, 1.6), 0.14, 0.5, 0.6)                    # 残り30秒。ここから1秒ごとに刻む
for i in range(4):
    put(26.0 + i, wood(1500, 0.08), 0.20, 0.5, 0.2)
    put(26.5 + i, wood(1100, 0.08), 0.12, 0.5, 0.2)
treasure(LAST, 5)
voice(LAST + 0.2, (88, 91, 96, 91), 0.12, 0, 0.11)
finish(mix, sys.argv[1], [(0, 0.6), (0.4, 1.0), (29.3, 1.0), (END, 0.0)],
       [("斬る", 2.7, 4.0), ("宝", 10.2, 11.6), ("地図", 13.0, 15.0), ("必殺技", 19.4, 21), ("雨", 22, 24.5), ("残り30秒", 26, 29)])
