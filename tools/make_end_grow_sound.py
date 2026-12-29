"""「成長」のEDの音を作る。秒は scripts/diorama/end_grow_trial.gd と同じ。
使い方: python3 tools/make_end_grow_sound.py 出力.wav"""
import sys

from end_sound_kit import *
from end_sound_kit import use
from slot_sound_kit import Mix, metal

END = 38.6
STOP, TALK, PICK, SAY, WIPE, NEXT, SHOW, TRY, COPY, HIT, BOSS, READY, DASH, LOAD, CROSS, BREAK, POSE = 2.5, 3.6, 6.3, 7.1, 8.8, 10.0, 11.0, 13.7, 15.6, 17.0, 19.6, 21.0, 22.2, 24.0, 25.4, 26.3, 27.0
WIPE2, NEXT2, RUN2, TALK2, LOOK2, YES2, LEAVE = 29.0, 30.2, 30.9, 31.8, 33.2, 34.4, 35.6
mix = Mix(END)
put = use(mix)


def tavern(at, end, vol=1.0): # ギルドのにぎわい
    tune = (67, 72, 76, 72, 74, 77, 74, 71, 72, 76, 79, 76, 74, 71, 67, 71)
    bass = (48, 53, 48, 55)
    k = 0
    while at < end:
        put(at, box(tune[k % 16], 0.6), 0.09 * vol, 0.1, 0.4)
        if k % 2 == 0:
            put(at, pluck(bass[k // 4 % 4] + (7 if k % 4 else 0), 0.5), 0.15 * vol)
        if k % 3 == 0:
            voice(at + 0.05, tuple(int(x) for x in rng.integers(66, 80, 3)), 0.018 * vol, rng.uniform(-0.8, 0.8), 0.1)
        at += 0.26
        k += 1


def combo(at, vol=1.0, pan=0.0, deep=0):
    for k, d in enumerate((0.03, 0.27, 0.68)):
        put(at + d - 0.04, whoosh(0.18, 700, 5200), 0.22 * vol, pan)
        put(at + d + 0.03, noise(0.12, 900, 6500) * np.exp(-t_of(0.12) * 35), 0.26 * vol, pan, 0.2)
        put(at + d + 0.03, thump(0.25 if k < 2 else 0.45, 170 - 20 * k - deep, 60, 25), (0.32 if k < 2 else 0.6) * vol, pan)
        put(at + d + 0.03, metal(0.22, 2100 + 300 * k), 0.07 * vol, pan, 0.4)


tavern(0.0, WIPE)
steps(0.1, STOP, 0.29, 0.14)
steps(STOP, STOP + 0.85, 0.115, 0.12, -0.4)
voice(TALK + 0.05, (79, 81, 79, 77, 81, 84, 86), 0.13, -0.3, 0.12)
put(PICK, box(86, 0.3), 0.11)
click(SAY)
for i, m in enumerate((76, 79, 84)):
    put(SAY + 0.1 + i * 0.08, box(m, 0.8), 0.14, 0, 0.5)
voice(SAY + 0.3, (84, 88, 91), 0.11, -0.3, 0.09)
put(WIPE + 0.55, bell(60, 2.0), 0.14, 0, 0.8)
# ダンジョン。お手本
for i, m in enumerate((45, 52, 45, 52, 43, 50, 43, 50)):
    put(NEXT + i * 0.42, pluck(m, 0.6), 0.15, 0, 0.5)
combo(SHOW)
put(SHOW + 0.76, slide(76, 96, 0.35), 0.12, 0.5, 0.4)
for i, m in enumerate((72, 76, 79)):
    put(SHOW + 1.0 + i * 0.07, box(m, 0.7), 0.11, 0, 0.5)
claps(SHOW + 1.0, 0.8, 0.10)
# 新人は、からぶり
steps(TRY - 0.35, TRY, 0.1, 0.12, -0.2)
put(TRY + 0.18, whoosh(0.3, 400, 3500), 0.26)
for i in range(4):
    put(TRY + 0.32 + i * 0.2, slide(72 - i, 79 - i, 0.18), 0.10, 0.3 * (-1) ** i)
put(TRY + 1.18, thump(0.3, 170, 62), 0.45)
put(TRY + 1.18, metal(0.4, 1500), 0.08, 0, 0.4)
for i in range(6): # 敵が笑う
    put(TRY + 0.75 + i * 0.13, slide(62, 57, 0.09), 0.09, 0.4)
# 構えを教わる
put(COPY - 0.05, metal(0.4, 2400), 0.09, -0.3, 0.5)
put(COPY + 0.35, metal(0.4, 2700), 0.09, 0.1, 0.5)
chord(COPY - 0.1, (45, 52, 57, 60), 1.6, 0.05)
put(HIT - 0.5, swell(0.5, 400, 4000), 0.10)
combo(HIT, 1.05, 0.1)
put(HIT + 0.76, slide(76, 98, 0.35), 0.13, 0.5, 0.4)
for i, m in enumerate((72, 76, 79, 84, 88)):
    put(HIT + 1.0 + i * 0.07, bell(m, 1.0), 0.10, 0, 0.5)
voice(HIT + 1.25, (84, 88, 91, 96), 0.12, 0.1, 0.09)
claps(HIT + 1.15, 0.8, 0.11)
# 石の巨人
put(BOSS - 0.45, slide(62, 40, 0.42), 0.12)
put(BOSS, thump(1.3, 95, 32, 9), 1.0, 0.3, 0.5)
put(BOSS, noise(0.9, 60, 900) * np.exp(-t_of(0.9) * 5), 0.5, 0.3, 0.5)
for m in (33, 40, 45):
    put(BOSS + 0.35, brass(m, 1.0, 0.8), 0.12, 0, 0.5)
put(READY, metal(0.5, 2300), 0.10, -0.2, 0.5) # 2人の剣が、いっしょに鳴る
put(READY + 0.02, metal(0.5, 2750), 0.10, 0.0, 0.5)
for i, m in enumerate((69, 76)):
    put(READY + 0.6 + i * 0.12, box(m, 0.9), 0.13, 0, 0.6)
# そろって戦う
beat = 0.32
for k in range(13):
    at = DASH + k * beat
    if at > CROSS - 0.2:
        break
    put(at, thump(0.16, 130, 55, 28), 0.26)
    put(at, pluck((45, 45, 57, 45, 48, 48, 60, 48, 50, 50, 52, 52, 52)[k], 0.35), 0.22)
    put(at + beat / 2, noise(0.05, 3000, 9000) * np.exp(-t_of(0.05) * 80), 0.07)
for at, m, sec in ((0, 69, 0.3), (0.32, 72, 0.3), (0.64, 76, 0.9)):
    put(DASH + at, brass(m, sec, 1.1), 0.13, 0, 0.4)
    put(DASH + at, brass(m + 7, sec, 1.0), 0.07, 0, 0.4)
combo(DASH, 0.85, -0.2)
combo(DASH + 0.015, 0.75, 0.2, 10)
put(DASH + 1.1, whoosh(0.6, 400, 3000), 0.20, 0.2)
put(LOAD - 0.1, swell(1.45, 200, 5000), 0.26, 0, 0.3)
put(LOAD, slide(45, 69, 1.38), 0.12)
for k, pan in enumerate((-0.6, 0.6)):
    put(CROSS, whoosh(0.3, 900, 8000), 0.42, pan)
    put(CROSS + 0.06, metal(1.0, 2300 + 500 * k), 0.16, pan, 0.7)
put(CROSS + 0.08, thump(0.5, 160, 50), 0.6)
put(BREAK - 0.4, noise(0.35, 500, 3000) * np.linspace(0, 1, int(SR * 0.35)), 0.08) # ひびが入る
put(BREAK, thump(1.4, 110, 32, 8), 1.0, 0, 0.5)
put(BREAK, noise(1.3, 80, 4500) * np.exp(-t_of(1.3) * 4), 0.55, 0, 0.5)
for i in range(18):
    put(BREAK + 0.5 + rng.uniform(0, 0.9), wood(rng.uniform(250, 700), 0.1), 0.10, rng.uniform(-0.7, 0.7), 0.3)
for at, ch, sec in ((0, (57, 64, 69, 72, 76), 0.3), (0.32, (59, 67, 71, 74, 79), 0.3), (0.64, (60, 67, 72, 76, 84), 1.5)):
    for m in ch:
        put(POSE + at, brass(m, sec, 1.1), 0.095, 0, 0.5)
for i, m in enumerate((84, 88, 91, 96, 100)):
    put(POSE + 0.66 + i * 0.05, bell(m, 1.6), 0.08, 0.2 * i - 0.4, 0.7)
put(POSE + 0.35, metal(0.8, 2500), 0.12, 0, 0.6)
put(WIPE2 + 0.6, bell(60, 2.0), 0.14, 0, 0.8)
# 後日のギルド
tavern(NEXT2, LOOK2 - 0.1, 0.9)
steps(RUN2, RUN2 + 0.8, 0.10, 0.10, -0.5)
voice(TALK2 + 0.05, (84, 86, 84, 82, 86, 89, 91), 0.12, -0.5, 0.115)
put(TALK2 + 0.35, slide(72, 79, 0.12), 0.10)
for i, m in enumerate((72, 74, 76)): # こちらを見る。そっと、うなずく
    put(LOOK2 + 0.1 + i * 0.28, box(m, 1.4), 0.14, 0, 0.7)
voice(YES2 + 0.05, (79, 81, 86), 0.15, -0.1, 0.13)
click(YES2, 0.2)
voice(YES2 + 0.4, (88, 91, 96), 0.10, -0.5, 0.09)
for at, ch, sec in ((0.1, (48, 55, 64, 67), 1.6), (1.5, (53, 60, 65, 69), 1.4), (2.6, (48, 60, 64, 72), 1.9)):
    chord(YES2 + at, ch, sec, 0.075)
    put(YES2 + at, pluck(ch[0], 1.0), 0.2)
for i, m in enumerate((79, 84, 83, 79, 81, 84, 88)):
    put(YES2 + 0.2 + i * 0.44, box(m, 1.6), 0.14, 0, 0.7)
steps(LEAVE, LEAVE + 2.6, 0.29, 0.11)
finish(mix, sys.argv[1], [(0, 0.5), (0.5, 0.9), (TALK, 0.85), (SAY, 0.95), (WIPE, 0.85), (SHOW, 0.9), (BOSS, 0.95), (DASH, 1.0), (POSE, 1.05), (WIPE2, 0.9), (NEXT2, 0.85), (LOOK2, 0.95), (YES2, 1.05), (37.4, 1.0), (END, 0.0)],
       [("ギルド", 0.5, 3.4), ("お手本", 11, 12), ("新人の一撃", 17, 18), ("巨人", 19.6, 20.6), ("2人で", 22.2, 24), ("とどめ", 25.4, 27), ("後日", 30.5, 33), ("最後", 34.5, 37.5)])
