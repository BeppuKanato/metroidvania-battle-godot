"""「貢献」のEDの音を作る。秒は scripts/diorama/end_give_trial.gd と同じ。
使い方: python3 tools/make_end_give_sound.py 出力.wav"""
import sys

import numpy as np

from slot_sound_kit import SR, Mix, band, bell, brass, noise, note, rng, swell, t_of, thump

STOP, SPARK, LIGHTS, TALK, ASK, PICK, SAY, GIVE, STUN, JOY = 4.0, 5.0, 6.4, 8.6, 10.4, 11.9, 12.8, 14.0, 15.9, 17.1
WIPE, FEAST, TOAST, RISE, END = 19.0, 20.3, 24.6, 27.0, 34.0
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


def chord(at, ch, sec, vol):
    for m in ch:
        put(at, strings(m, sec), vol, 0, 0.6)


def cheer(at, vol, n=16):  # 小さな住民たちの歓声
    for _ in range(n):
        a, d = at + rng.uniform(0, 0.55), rng.uniform(0.2, 0.42)
        t = t_of(d)
        f = note(int(rng.integers(68, 81))) * (1 + 0.16 * np.sin(np.pi * t / d))
        ph = 2 * np.pi * np.cumsum(f) / SR
        put(a, (np.sin(ph) + 0.45 * np.sin(2 * ph) + 0.2 * np.sin(3 * ph)) * np.sin(np.pi * t / d) ** 0.6, vol, rng.uniform(-0.8, 0.8), 0.4)


def claps(at, sec, vol):
    for _ in range(int(sec * 26)):
        u = rng.uniform(0, 1)
        put(at + u * sec, noise(0.05, 900, 3800) * np.exp(-t_of(0.05) * 90), vol * (1 - 0.6 * u), rng.uniform(-0.8, 0.8), 0.25)


t = t_of(END)  # 川の音
river = band(rng.standard_normal(len(t)), 300, 1800)
put(0, river / np.abs(river).max(), 0.035, 0.4, 0.1)
# しずかな帰り道
for k in range(13):
    put(0.15 + k * 0.29, thump(0.09, 250 + 30 * (k % 2), 150, 40), 0.15, -0.5 + k * 0.04, 0.2)
for i, m in enumerate((72, 76, 79, 77)):
    put(0.5 + i * 0.9, box(m), 0.11, 0, 0.7)
chord(0.4, (45, 52), 3.6, 0.04)
put(SPARK - 0.5, bell(88, 1.2), 0.07, 0.5, 0.7)
for i in range(4):
    put(SPARK - 0.5 + i * 0.22, thump(0.07, 300, 190, 45), 0.10, 0.5 - i * 0.1, 0.2)
put(LIGHTS - 0.9, swell(0.9, 500, 5000), 0.10, 0, 0.4)
# 灯りがともる
put(LIGHTS, thump(0.6, 130, 48), 0.5, 0, 0.3)
for i, m in enumerate((72, 76, 79, 84, 88, 91, 96)):
    put(LIGHTS + i * 0.05, bell(m, 1.5), 0.10, -0.6 + i * 0.2, 0.6)
for m in (60, 64, 67, 72):
    put(LIGHTS, brass(m, 1.0, 0.8), 0.09, 0, 0.4)
cheer(LIGHTS + 0.08, 0.055, 22)
claps(LIGHTS + 0.3, 1.5, 0.10)
chord(LIGHTS + 0.9, (53, 60, 65, 69), 2.4, 0.045)
chord(TALK + 0.7, (55, 62, 67, 71), 2.6, 0.04)
voice(TALK + 0.08, (79, 81, 79, 77, 79, 81, 84, 83), 0.11, 0.3)
voice(TALK + 1.25, (81, 83, 84, 88, 91), 0.11, 0.3)
put(PICK, box(86, 0.3), 0.11)
s = t_of(0.12)
put(SAY - 0.05, np.sin(2 * np.pi * (520 - 1500 * s) * s) * np.exp(-s * 35), 0.32)
for i in range(8):  # 顔を見合わせる、ひそひそ
    voice(SAY + 0.25 + i * 0.10, (74 + (i * 5) % 9, 76 + (i * 7) % 8), 0.035, -0.7 + i * 0.2, 0.08)
# 出すよ！ お金が、つぎつぎ集まる
for i, (at, m, pan) in enumerate(((0.0, 84, 0.4), (0.42, 67, -0.4), (0.7, 72, -0.1), (0.95, 79, 0.5), (1.15, 74, -0.6))):
    voice(GIVE + at, (m, m + 4, m + 7), 0.13, pan, 0.11)
for w in range(11):
    put(GIVE + 0.12 * w, box(72 + [0, 2, 4, 5, 7, 9, 11, 12, 14, 16, 19][w], 0.5), 0.10, 0, 0.4)
    for k in range(8):
        put(GIVE + 0.72 + 0.12 * w + 0.035 * k, bell(int(rng.choice([93, 98, 100, 105])), 0.22), 0.055, 0.35, 0.3)
# 目を丸くする間。いったん、しずかに
put(STUN + 0.05, box(91, 0.7), 0.12, 0, 0.7)
for i in (0, 1):
    put(STUN + 0.45 + i * 0.34, thump(0.16, 95, 52, 25), 0.34, 0, 0.1)
put(JOY - 0.35, swell(0.35, 400, 5000), 0.13, 0, 0.3)
put(JOY, thump(0.7, 140, 46), 0.6, 0, 0.3)
for at, ch, sec in ((0, (60, 64, 67, 72, 76), 0.42), (0.46, (65, 69, 72, 77), 0.42), (0.92, (67, 72, 76, 79, 84), 1.3)):
    for m in ch:
        put(JOY + at, brass(m, sec, 1.0), 0.085, 0, 0.4)
cheer(JOY + 0.05, 0.06, 26)
cheer(JOY + 0.9, 0.035, 14)
claps(JOY + 0.2, 2.0, 0.12)
for i, m in enumerate((84, 88, 91, 96, 100)):
    put(JOY + 0.05 * i, bell(m, 1.3), 0.08, 0.2 * i - 0.4, 0.6)
put(WIPE + 0.6, bell(60, 2.2), 0.14, 0, 0.8)
# みんなでごはん。はずむ、あたたかい曲
beat = 0.42
tune = (76, 79, 84, 79, 81, 84, 81, 79, 77, 81, 84, 81, 79, 76, 74, 72)
bass = (48, 48, 53, 53, 50, 55, 48, 48)
for i, m in enumerate(tune):
    at = FEAST + i * beat
    put(at, box(m, 0.9), 0.13, 0.1, 0.4)
    put(at, thump(0.12, 150 if i % 2 == 0 else 220, 80, 30), 0.16)
    if i % 2 == 0:
        chord(at, (bass[i // 2], bass[i // 2] + 12), 0.9, 0.05)
    else:
        for d in (4, 7) if bass[i // 2] != 50 else (3, 7):
            put(at, box(bass[i // 2] + 12 + d, 0.4), 0.05, -0.2, 0.3)
for i in range(24):  # おしゃべり
    voice(FEAST + 0.2 + i * 0.27, tuple(int(x) for x in rng.integers(70, 84, 3)), 0.022, rng.uniform(-0.8, 0.8), 0.1)
for i in range(12):  # 乾杯
    put(TOAST + 0.28 + rng.uniform(0, 0.16), bell(int(rng.choice([96, 100, 103])), 0.5), 0.07, rng.uniform(-0.7, 0.7), 0.5)
cheer(TOAST + 0.1, 0.055, 22)
# 灯りが、空へ上がる
for at, ch, sec in ((0, (48, 55, 64, 67), 2.2), (1.9, (53, 60, 65, 69), 2.2), (3.8, (48, 55, 64, 72), 3.1)):
    chord(RISE + at, ch, sec, 0.075)
for i, m in enumerate((79, 84, 83, 79, 81, 84, 88, 86, 84)):
    put(RISE + 0.3 + i * 0.62, box(m, 2.0), 0.14, 0, 0.8)
for i in range(34):
    put(RISE + 0.11 * i, bell(int(rng.choice([84, 88, 91, 96])), 0.8), 0.018, rng.uniform(-0.8, 0.8), 0.7)
mix.echo()
sec = np.arange(len(mix.out)) / SR
mix.out *= np.interp(sec, [0, 0.4, 5, LIGHTS, TALK, SAY, GIVE, STUN - 0.1, STUN + 0.1, JOY - 0.3, JOY, WIPE, FEAST, RISE, 31, 32.6, END], [0.4, 0.8, 0.8, 1.05, 0.8, 0.85, 1, 1, 0.55, 0.7, 1.15, 0.9, 0.95, 1.05, 1.1, 1.0, 0])[:, None]
mix.save(sys.argv[1], [("帰り道", 0.5, 4), ("ともる", 6.4, 8), ("出すよ", 14, 15.8), ("目を丸く", 16, 16.7), ("喜ぶ", 17.1, 19), ("ごはん", 20.5, 24.5), ("空へ", 27.5, 32)])
