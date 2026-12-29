"""「資産」のEDの音を作る。秒は scripts/diorama/end_voyage_trial.gd と同じ。
使い方: python3 tools/make_end_voyage_sound.py 出力.wav"""
import sys

from end_sound_kit import *
from end_sound_kit import use
from slot_sound_kit import Mix

END = 39.5
STOP, TALK, PICK, YES, BOARD, SAIL, HORN, CAST, STERN, BEAM, NIGHT, DAWN, ISLES = 3.4, 4.0, 7.3, 8.2, 9.3, 11.6, 12.8, 13.4, 17.6, 21.0, 24.6, 28.6, 31.0
mix = Mix(END)
put = use(mix)

t = t_of(END) # 波とかもめ
sea = band(rng.standard_normal(len(t)), 180, 1500)
sea /= np.abs(sea).max()
put(0, sea * (0.45 + 0.55 * np.sin(2 * np.pi * 0.17 * t) ** 2), 0.12, -0.3, 0.1)
put(0, np.roll(sea, 30000) * (0.45 + 0.55 * np.cos(2 * np.pi * 0.14 * t) ** 2), 0.12, 0.3, 0.1)


def gull(at, vol, pan):
    for i in range(3):
        put(at + i * 0.24, slide(93, 86, 0.2), vol * (1 - 0.2 * i), pan, 0.7)


for at, pan in ((0.6, -0.5), (3.0, 0.6), (10.6, 0.3), (DAWN + 1.6, 0.5), (DAWN + 3.6, -0.3), (36.6, 0.4)):
    gull(at, 0.03, pan)
steps(0.1, STOP - 0.1, 0.29, 0.15)
for i in range(11):
    put(0.12 + i * 0.29, bell(int(rng.choice([93, 98])), 0.15), 0.035) # 袋の金貨
for i, m in enumerate((67, 72, 76, 74)):
    put(0.4 + i * 0.75, box(m), 0.12, 0, 0.6)
chord(0.3, (48, 55, 64), 3.2, 0.045)
voice(TALK + 0.08, (62, 64, 62, 60, 64, 65, 67, 64, 62), 0.14, 0.3, 0.13, 5)
voice(TALK + 1.45, (62, 64, 67, 69), 0.14, 0.3, 0.14, 5)
chord(TALK + 0.4, (53, 60, 65), 3.6, 0.035)
put(PICK, box(86, 0.3), 0.11)
click(YES)
for i, m in enumerate((72, 76, 79, 84)):
    put(YES + 0.1 + i * 0.07, box(m, 0.9), 0.14, 0, 0.5)
claps(YES + 0.3, 0.7, 0.10)
steps(BOARD, BOARD + 1.5, 0.15, 0.13, 0.2)
for i in range(16): # 見送りの足音
    steps(YES + 0.8 + i * 0.12, YES + 2.2 + i * 0.12, 0.23, 0.025, -0.6 + i * 0.07)
for i in range(3): # 帆が、ばっとひらく
    put(SAIL + 0.22 * i, noise(0.4, 150, 1500) * np.exp(-t_of(0.4) * 9), 0.32, 0.2, 0.3)
    put(SAIL + 0.22 * i, thump(0.25, 120, 60), 0.3)
horn(HORN, 0.10, 0.2, 1.9)
# 船出の曲
beat = 0.46
tune = [(0, 72, 2), (2, 76, 1), (3, 79, 1), (4, 84, 3), (7, 83, 1), (8, 81, 2), (10, 79, 1), (11, 76, 1), (12, 77, 3), (15, 79, 1), (16, 81, 2), (18, 79, 2), (20, 76, 2), (22, 74, 2), (24, 72, 4)]
for at, m, long in tune:
    put(CAST + at * beat, brass(m, long * beat * 0.95, 0.9), 0.13, -0.1, 0.5)
    put(CAST + at * beat, brass(m - 12, long * beat * 0.95, 0.7), 0.07, 0.2, 0.5)
    put(CAST + at * beat, box(m + 12, 1.0), 0.05, 0.1, 0.6)
for bar, ch in enumerate(((48, 60, 64, 67), (52, 59, 64, 67), (53, 60, 65, 69), (50, 57, 62, 65), (53, 60, 65, 69), (48, 60, 64, 67), (48, 60, 64, 67))):
    at = CAST + bar * 4 * beat
    chord(at, ch, 4 * beat + 0.4, 0.055)
    for k in range(4):
        put(at + k * beat, pluck(ch[0] if k % 2 == 0 else ch[0] + 7, 0.5), 0.17)
        put(at + k * beat, thump(0.16, 120, 55, 28), 0.17)
cheer(CAST + 0.1, 0.05, 26)
cheer(CAST + 1.5, 0.035, 18)
cheer(CAST + 3.0, 0.03, 16)
cheer(STERN + 0.4, 0.018, 16)
claps(CAST + 0.2, 3.2, 0.09)
voice(CAST + 0.55, (79, 81, 84, 81, 79, 76), 0.12, -0.5, 0.12)
voice(CAST + 1.25, (72, 74, 76, 79, 77, 76), 0.12, 0.2, 0.12)
for i in range(7): # 紙テープが切れる
    put(CAST + 3.1 + 0.12 * i, slide(88, 94, 0.05), 0.05, 0.3)
# 灯台の光が、船を見つける
for i, m in enumerate((84, 88, 91, 96)):
    put(BEAM - 0.05 + i * 0.09, bell(m, 2.2), 0.09, 0.2 * i - 0.3, 0.9)
horn(BEAM + 0.6, 0.045, -0.5, 1.4)
for i, m in enumerate((76, 79, 84, 83, 79)): # 街の曲を、小さく
    put(BEAM + 0.9 + i * 0.52, box(m, 1.8), 0.13, -0.2, 0.9)
chord(BEAM + 0.5, (45, 52, 60, 64), 3.0, 0.05)
# 星の海
chord(NIGHT, (41, 53, 60, 64), 2.4, 0.06)
chord(NIGHT + 2.0, (43, 55, 62, 65), 2.6, 0.06)
for i in range(18):
    put(NIGHT + 0.1 + i * 0.22, bell(int(rng.choice([84, 88, 91, 93, 96])), 1.4), 0.026, rng.uniform(-0.8, 0.8), 0.9)
# 朝日
put(DAWN - 0.5, swell(1.3, 300, 4000), 0.10, 0, 0.5)
for at, ch, sec in ((0.5, (48, 55, 64, 72), 2.4), (2.4, (53, 60, 69, 77), 2.5), (4.4, (55, 62, 71, 79), 2.4), (6.3, (48, 60, 67, 76, 84), 4.4)):
    chord(DAWN + at, ch, sec, 0.075)
    put(DAWN + at, pluck(ch[0], 1.2), 0.22)
for i, (m, long) in enumerate(((79, 1.5), (84, 1.5), (83, 0.7), (84, 0.7), (86, 0.7), (88, 1.8), (84, 0.6))):
    at = DAWN + 0.7 + sum((1.5, 1.5, 0.7, 0.7, 0.7, 1.8)[:i]) * 0.86
    put(at, brass(m - 12, long * 0.95, 0.8), 0.10, 0, 0.6)
    put(at, box(m, 1.6), 0.11, 0, 0.7)
for i, m in enumerate((88, 91, 96)):
    put(ISLES + i * 0.1, bell(m, 1.4), 0.08, 0.3, 0.7)
voice(ISLES + 1.05, (62, 64, 67, 64, 65, 67, 71), 0.14, -0.2, 0.14, 5)
for m in (60, 64, 67, 72, 76):
    put(37.2, brass(m, 1.9, 1.0), 0.07, 0, 0.6)
for i, m in enumerate((84, 88, 91, 96, 100)):
    put(37.2 + i * 0.07, bell(m, 2.0), 0.06, 0.2 * i - 0.4, 0.8)
finish(mix, sys.argv[1], [(0, 0.5), (0.6, 0.95), (TALK, 0.8), (YES, 0.95), (CAST, 1.0), (STERN, 0.95), (BEAM, 0.9), (NIGHT, 1.1), (DAWN, 1.05), (37.5, 1.05), (38.2, 1.0), (END, 0.0)],
       [("港", 0.5, 3.4), ("船出", 13.6, 17.4), ("灯台", 21, 24), ("星の海", 25, 28), ("朝日", 30, 36), ("最後", 37.2, 38.5)])
