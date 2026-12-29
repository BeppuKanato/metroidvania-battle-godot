"""「破産」のEDの音を作る。秒は scripts/diorama/end_broke_trial.gd と同じ。
使い方: python3 tools/make_end_broke_sound.py 出力.wav"""
import sys

from end_sound_kit import *
from end_sound_kit import use
from slot_sound_kit import Mix, metal

END = 39.0
HAUL, BEAT, RUG, TUG, POP, LEAP, CARRY, BACK, SET, AGAIN, CAP, ALONE = 5.6, 0.84, 9.8, 11.1, 12.9, 13.6, 14.5, 17.0, 18.2, 19.6, 20.8, 21.9
WIPE, NEXT, MORE, RUSH, PAY, RAISE, WOBBLE, CRASH, LAST = 23.6, 25.0, 27.0, 28.2, 31.6, 32.7, 34.3, 35.1, 37.0
mix = Mix(END)
put = use(mix)

# のんびりした朝
for i, m in enumerate((72, 76, 79, 76)):
    put(0.05 + i * 0.24, box(m, 0.9), 0.12, 0, 0.5)
for i in range(3):
    put(1.0 + i * 0.2, wood(620, 0.14), 0.30, 0.4, 0.4)
steps(1.95, 2.55, 0.16, 0.13, 0.4)
voice(2.68, (76, 74, 76, 72, 74, 76, 79, 76), 0.10, 0.3, 0.11)
voice(3.7, (74, 76, 74, 71, 72, 69), 0.10, 0.3, 0.12)
for i, m in enumerate((60, 59, 58)):
    put(4.65 + i * 0.13, pluck(m, 0.4), 0.22)
# 運び出しの曲。小さな行進
def march(at, end, half, vol=1.0, up=0):
    tune = (72, 76, 79, 76, 74, 77, 81, 77, 76, 79, 84, 79, 77, 74, 71, 74)
    bass = (48, 55, 50, 57, 52, 60, 43, 55)
    k = 0
    while at < end - 0.02:
        put(at, wood(1100 if k % 2 else 760, 0.08), 0.12 * vol, 0.3)
        put(at, pluck(tune[k % 16] + up, 0.32), 0.16 * vol, -0.15, 0.25)
        if k % 2 == 0:
            put(at, pluck(bass[k // 2 % 8] + up, 0.45), 0.24 * vol)
            put(at, thump(0.14, 130, 60, 30), 0.20 * vol)
        else:
            for m in (64, 67):
                put(at, box(m + up, 0.18), 0.035 * vol, 0.25)
        at += half
        k += 1


march(HAUL - 0.42, RUG + 0.3, BEAT / 4)
for k in range(5):
    at = HAUL + k * BEAT
    put(at, slide(60 + 2 * k, 72 + 2 * k, 0.16), 0.13, 0, 0.2) # ひょい
    put(at, noise(0.10, 300, 2200) * np.exp(-t_of(0.10) * 40), 0.16)
    steps(at + 0.2, at + 1.0, 0.105, 0.09, 0.4)
put(RUG + 0.35, whoosh(0.4, 700, 6000), 0.30)
put(RUG + 0.42, slide(67, 91, 0.6), 0.12, 0, 0.3)
put(RUG + 1.03, thump(0.3, 160, 60), 0.5)
put(RUG + 1.03, wood(420, 0.16), 0.2)
# ぬいぐるみの引っぱり合い
for i in range(6):
    put(TUG + 0.45 + i * 0.29, slide(55 + (i % 2) * 5, 60 + (i % 2) * 5, 0.24), 0.13, -0.3)
    put(TUG + 0.45 + i * 0.29, noise(0.2, 200, 700) * np.sin(np.pi * t_of(0.2) / 0.2), 0.07, -0.3)
put(POP, slide(50, 86, 0.09), 0.40)
put(POP + 0.45, thump(0.25, 170, 70), 0.4)
steps(LEAP, LEAP + 0.2, 0.1)
put(LEAP + 0.5, noise(0.35, 150, 900) * np.exp(-t_of(0.35) * 12), 0.24, -0.4)
march(CARRY - 0.7, CARRY + 1.7, BEAT / 4, 0.95, 2)
for i in range(4):
    put(CARRY + i * 0.03, slide(58, 66, 0.2), 0.05)
# だれもいない部屋
put(16.35, wood(500, 0.1), 0.08, 0, 0.9)
steps(BACK, SET - 0.2, 0.13, 0.12)
put(SET - 0.02, wood(380, 0.16), 0.24)
for i, m in enumerate((67, 72)):
    put(SET + 0.12 + i * 0.12, box(m, 0.5), 0.10)
steps(SET + 0.7, SET + 1.35, 0.13, 0.09, 0.3)
steps(AGAIN, AGAIN + 0.55, 0.13, 0.12, 0.3)
for i, m in enumerate((72, 76, 79, 84)): # もしかして
    put(AGAIN + 0.45 + i * 0.09, box(m, 0.9), 0.13, 0, 0.5)
put(CAP + 0.08, slide(74, 89, 0.10), 0.26, 0.1)
steps(CAP + 0.4, CAP + 1.1, 0.12, 0.10, 0.4)
for i, m in enumerate((64, 63, 62, 57)): # がっくり
    put(ALONE - 0.35 + i * 0.27, pluck(m, 0.6 if i < 3 else 1.3), 0.24, 0, 0.6)
wind = band(rng.standard_normal(int(SR * 2.6)), 250, 900)
put(ALONE - 0.5, wind / np.abs(wind).max() * np.sin(np.pi * np.arange(len(wind)) / len(wind)), 0.12, 0, 0.6)
put(WIPE + 0.6, bell(60, 2.2), 0.14, 0, 0.8)
# つぎの朝の食堂
for i in range(3):
    put(NEXT + 0.02 + i * 0.13, slide(88 + i * 2, 93 + i * 2, 0.09), 0.05, 0.5, 0.5)
t = NEXT
k = 0
while t < PAY - 0.25:
    fast = t > RUSH
    put(t, noise(0.09, 1500, 5500) * np.sin(np.pi * t_of(0.09) / 0.09), 0.07 if not fast else 0.09, -0.1 + 0.2 * (k % 2))
    if k % (4 if not fast else 2) == 0:
        put(t + 0.05, metal(0.18, 2300 + 200 * (k % 3)), 0.05, 0.4, 0.3)
    t += 0.24 if not fast else 0.12
    k += 1
for i in range(9):
    put(NEXT + 0.2 + i * 0.21, pluck((60, 67, 64, 67, 62, 69, 65, 69, 60)[i], 0.35), 0.11)
steps(MORE - 1.05, MORE - 0.1, 0.17, 0.12, -0.4)
voice(MORE - 0.15, (76, 72, 79), 0.13, -0.4, 0.11)
put(MORE, thump(0.4, 150, 55), 0.55, -0.4)
for i in range(5):
    put(MORE + 0.02 + i * 0.05, metal(0.25, 1700 + 130 * i), 0.10, -0.4, 0.3)
march(RUSH, PAY - 0.3, 0.14, 0.9, 5)
for i in range(24):
    put(RUSH + 0.1 + i * 0.125, box(72 + i, 0.2), 0.035, 0.4)
voice(PAY + 0.12, (74, 76, 74, 72, 76), 0.12, 0.2, 0.12)
put(PAY + 0.3, bell(100, 0.9), 0.20, 0.1, 0.5)
put(PAY + 0.34, bell(105, 0.7), 0.10, 0.1, 0.5)
put(RAISE - 0.45, swell(0.45, 600, 6000), 0.12)
for m in (60, 64, 67, 72, 76, 79): # たった1枚で、このファンファーレ
    put(RAISE + 0.1, brass(m, 1.35, 1.0), 0.085, 0, 0.5)
for i, m in enumerate((84, 88, 91, 96, 100, 103)):
    put(RAISE + 0.12 + i * 0.05, bell(m, 1.6), 0.09, 0.15 * i - 0.4, 0.7)
for i in range(6): # ぐらぐら
    put(WOBBLE + 0.05 + i * 0.125, metal(0.13, 1500 + 160 * (i % 2)), 0.05 + 0.012 * i, 0.5, 0.2)
    put(WOBBLE + 0.05 + i * 0.125, pluck(52 + i, 0.2), 0.10)
for i in range(38): # がっしゃーん
    u = rng.uniform(0, 1) ** 1.8
    put(CRASH + u * 1.0, metal(rng.uniform(0.15, 0.5), rng.uniform(1500, 3600)), 0.17 * (1 - 0.7 * u), rng.uniform(0, 0.8), 0.35)
put(CRASH + 0.02, noise(0.5, 1200, 7500) * np.exp(-t_of(0.5) * 9), 0.30, 0.4, 0.3)
put(CRASH, thump(0.4, 130, 48), 0.45, 0.4)
for i in range(9): # 1枚だけ、くるくる回って止まる
    put(CRASH + 1.0 + 0.55 * (1 - 0.72 ** i), metal(0.12, 2600), 0.07 * (1 - i * 0.07), 0.6, 0.3)
put(CRASH + 1.12, slide(60, 84, 0.13), 0.34, 0, 0.4) # ぽちゃん
put(CRASH + 1.15, noise(0.2, 600, 3000) * np.exp(-t_of(0.2) * 25), 0.14)
voice(LAST + 0.02, (76, 72, 79), 0.15, 0.2, 0.11)
for i, m in enumerate((67, 66, 67, 72)): # ちゃんちゃん
    put(LAST + 0.6 + i * 0.16, pluck(m, 0.5), 0.26)
for m in (48, 60, 64, 67):
    put(LAST + 1.24, pluck(m, 0.7), 0.20)
put(LAST + 1.24, thump(0.2, 140, 60), 0.35)
finish(mix, sys.argv[1], [(0, 0.8), (2, 1.0), (HAUL, 0.95), (RUG, 1.0), (15.8, 1.0), (16.2, 0.8), (20.5, 0.95), (WIPE, 0.8), (NEXT, 0.95), (PAY, 1.0), (RAISE, 1.05), (CRASH, 1.0), (38.6, 1.0), (END, 0.0)],
       [("運び出し", 6, 10), ("引っぱり合い", 11.5, 12.9), ("だれもいない", 16, 17), ("ひとり", 22, 23.4), ("皿洗い", 28.5, 31), ("1枚", 32.7, 34), ("がしゃん", 35, 36)])
