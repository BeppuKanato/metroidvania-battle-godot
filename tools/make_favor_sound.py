"""「住民のお願い」（橋）の音を作る。秒は scripts/diorama/favor_trial.gd と同じ。
使い方: python3 tools/make_favor_sound.py 出力.wav"""
import sys

import numpy as np

from slot_sound_kit import SR, Mix, band, bell, brass, noise, note, rng, swell, t_of, thump

ARRIVE, TURN, ASK, PICK, SAY, STUN, JOY, HUG, SHOUT, WIPE, NEXT, MEET, END = 2.7, 2.9, 3.3, 5.3, 6.1, 6.6, 7.7, 9.0, 10.2, 12.0, 13.5, 14.9, 18.6
mix = Mix(END)
put = mix.put


def box(m, sec=1.2):  # オルゴール
    t = t_of(sec)
    f = note(m)
    return (np.sin(2 * np.pi * f * t) + 0.35 * np.sin(2 * np.pi * f * 3 * t) * np.exp(-t * 9) + 0.12 * np.sin(2 * np.pi * f * 6.1 * t) * np.exp(-t * 20)) * np.exp(-t * 3.6) * np.minimum(t / 0.003, 1)


def pad(m, sec):  # やわらかい和音
    t = t_of(sec)
    return (np.sin(2 * np.pi * note(m) * t) + 0.3 * np.sin(4 * np.pi * note(m) * t)) * np.sin(np.pi * np.minimum(t / sec, 1)) ** 0.6


def voice(at, tones, vol=0.13, pan=0.0, gap=0.105):  # 言葉ではない、小さな声
    for i, m in enumerate(tones):
        t = t_of(0.1)
        f = note(m) * (1 + 0.05 * np.sin(np.pi * t / 0.1))
        ph = 2 * np.pi * np.cumsum(f) / SR
        s = (np.sin(ph) + 0.5 * np.sin(2 * ph) + 0.25 * np.sin(3 * ph)) * np.sin(np.pi * t / 0.1) ** 0.7
        put(at + i * gap, s, vol, pan, 0.25)


t = t_of(END)  # 川の音
river = band(rng.standard_normal(len(t)), 500, 2600)
river /= np.abs(river).max()
put(0, river * (0.8 + 0.2 * np.sin(2 * np.pi * 0.23 * t)), 0.055, 0.3, 0.1)
q = 0.42
for i, m in enumerate((74, 78, 81, 78, 76, 0, 73, 76, 71, 74, 78, 74, 73, 0)):  # 夜の静かな曲。「出すよ」の前で止まる
    if m:
        put(0.2 + i * q, box(m), 0.17, 0.1, 0.5)
for i, ch in enumerate(((50, 57, 66), (57, 61, 64), (47, 54, 62), (54, 57, 61))):
    for m in ch:
        if 0.2 + i * 1.47 < 5.6:
            put(0.2 + i * 1.47, pad(m, 1.7), 0.045, 0, 0.4)
for i in range(4):  # 2人が呼び合う
    voice(0.35 + i * 0.72, (86, 90) if i % 2 == 0 else (88, 86), 0.08, -0.1)
    voice(0.67 + i * 0.72, (91, 88) if i % 2 == 0 else (90, 93), 0.05, 0.6)
for k in range(9):  # 足音
    s = t_of(0.05)
    put(0.15 + k * 0.29, noise(0.05, 300, 2200) * np.exp(-s * 90), 0.09, -0.5 + k * 0.04, 0.2)
voice(ASK + 0.08, (84, 83, 81, 83, 84, 79), 0.11)
voice(ASK + 0.95, (81, 83, 84, 86, 84, 83, 81, 84, 88), 0.11)
put(PICK, box(86, 0.3), 0.10)
s = t_of(0.12)
put(SAY - 0.05, np.sin(2 * np.pi * (520 - 1500 * s) * s) * np.exp(-s * 35), 0.32)
for i in range(16):  # お金をわたす
    put(SAY + 0.45 + i * 0.022, bell(int(rng.choice([93, 98, 102])), 0.2), 0.06, -0.1, 0.3)
for at, vol in ((STUN + 0.28, 0.42), (STUN + 0.66, 0.55)):  # 静まりかえって、小さな胸の音だけ
    put(at, thump(0.25, 84, 48, 30), vol, 0, 0.1)
    put(at + 0.14, thump(0.2, 72, 44, 30), vol * 0.55, 0, 0.1)
put(STUN, box(98, 0.6), 0.07, 0, 0.6)

# ---- 大喜び。曲が、明るく戻る ----
def cheer(start, vol=1.0, long=4.0):
    tune = ((0, 86, 1), (1, 81, 0.5), (1.5, 83, 0.5), (2, 85, 1), (3, 86, 1), (4, 90, 1.5), (5.5, 88, 0.5), (6, 86, 1), (7, 88, 1), (8, 86, 1.5), (9.5, 83, 0.5), (10, 81, 1), (11, 86, 2))
    h = 0.32
    for b, m, d in tune:
        if b * h < long:
            put(start + b * h, box(m, 1.0), 0.22 * vol, 0.1, 0.5)
            put(start + b * h, brass(m - 12, d * h + 0.05, 0.55), 0.10 * vol, -0.1, 0.4)
    for i, ch in enumerate(((50, 57, 62, 66), (55, 59, 62, 67), (57, 61, 64, 69), (50, 57, 62, 66))):
        if i * 4 * h * 0.75 < long:
            for m in ch:
                put(start + i * 3 * h, pad(m, 1.3), 0.075 * vol, 0, 0.4)
            for k in range(3):
                put(start + (i * 3 + k) * h, thump(0.18, 130, 62), 0.24 * vol, 0, 0.15)


put(JOY - 0.12, swell(0.14, 1500, 9000), 0.10)
for i, m in enumerate((86, 90, 93, 98)):
    put(JOY + i * 0.04, bell(m, 1.4, 0.6), 0.15, (i - 1.5) * 0.3, 0.6)
voice(JOY + 0.05, (90, 93, 95, 98), 0.18, 0, 0.09)
cheer(JOY + 0.05, 1.0, 4.0)
for i in range(3):
    voice(JOY + 0.6 + i * 0.42, (95, 98), 0.09, 0, 0.08)
put(HUG, thump(0.2, 150, 80), 0.35)
for i in range(3):  # 集まる足音と、拍手
    for k in range(6):
        s = t_of(0.05)
        put(JOY + 0.6 + i * 0.2 + k * 0.2, noise(0.05, 300, 2200) * np.exp(-s * 90), 0.08, -0.6 + 0.2 * i, 0.2)
for start, n in ((JOY + 2.2, 22), (MEET + 1.35, 26)):
    for i in range(n):
        s = t_of(0.05)
        put(start + i * 0.07 + rng.uniform(0, 0.03), noise(0.05, 900, 5000) * np.exp(-s * 80), 0.10, rng.uniform(-0.7, 0.1), 0.3)
voice(SHOUT + 0.4, (88, 91, 0 + 90, 93, 95, 98), 0.15, 0)
voice(SHOUT + 0.95, (98, 100, 98, 102), 0.10, 0.6)
voice(SHOUT + 1.35, (95, 98), 0.09, 0.6)
# ---- つぎの夜 ----
for i in range(2):  # 夜がめぐる。遠くの鐘
    s = t_of(2.2)
    put(WIPE + 0.4 + i * 0.6, sum(np.sin(2 * np.pi * 392 * r * s) * np.exp(-s * (1.6 + k)) / (1 + k) for k, r in enumerate((0.5, 1, 1.19, 2.0, 2.74))), 0.15, 0, 0.8)
for i, m in enumerate((74, 76, 78, 81)):
    put(NEXT + 0.05 + i * 0.3, box(m, 0.8), 0.16, 0.1, 0.5)
for k in range(10):  # 木の橋を走る音
    put(NEXT + 0.35 + k * 0.11, thump(0.09, 330 + 40 * (k % 2), 190, 40), 0.18, -0.4 + 0.04 * k, 0.2)
    put(NEXT + 0.4 + k * 0.11, thump(0.09, 360 + 40 * (k % 2), 200, 40), 0.14, 0.4 - 0.04 * k, 0.2)
for i, m in enumerate((86, 90, 93, 98)):
    put(MEET + i * 0.04, bell(m, 1.6, 0.6), 0.14, (i - 1.5) * 0.3, 0.6)
voice(MEET + 0.02, (95, 98), 0.13, -0.15)
voice(MEET + 0.08, (98, 102), 0.12, 0.15)
cheer(MEET + 0.05, 0.9, 3.4)
for i in range(4):
    voice(MEET + 0.7 + i * 0.5, (98, 95) if i % 2 else (95, 100), 0.07, 0.15 * (-1) ** i, 0.08)

mix.echo()
sec = np.arange(len(mix.out)) / SR
mix.out *= np.interp(sec, [0, 0.3, SAY, STUN, JOY - 0.03, JOY, WIPE - 0.2, WIPE + 0.4, NEXT, 17.5, END], [0.4, 0.9, 0.9, 0.55, 0.6, 1.25, 1.1, 0.8, 1.0, 1.1, 0.0])[:, None]
mix.save(sys.argv[1], [("歩く", 0.5, 2.7), ("話す", 3.4, 5), ("止まる", 6.9, 7.5), ("大喜び", 7.7, 9.5), ("知らせる", 10.3, 11.6), ("橋で会う", 14.9, 17)])
