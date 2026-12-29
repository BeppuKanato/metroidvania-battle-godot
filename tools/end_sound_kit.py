"""EDの音の共通の部品。"""
import numpy as np

from slot_sound_kit import SR, band, bell, brass, noise, note, rng, swell, t_of, thump

put = None


def use(mix):
    global put
    put = mix.put
    return mix.put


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


def pluck(m, sec=0.5):  # 指ではじく低い弦
    t = t_of(sec)
    f = note(m)
    return sum(np.sin(2 * np.pi * f * k * t) / k * np.exp(-t * (5 + 3 * k)) for k in range(1, 7)) * np.minimum(t / 0.003, 1)


def wood(top=900, sec=0.12):  # 木をたたく
    t = t_of(sec)
    return (np.sin(2 * np.pi * top * t) + 0.5 * np.sin(2 * np.pi * top * 2.7 * t)) * np.exp(-t * 45)


def whoosh(sec=0.22, low=500, high=4500):
    t = t_of(sec)
    return noise(sec, low, high) * np.sin(np.pi * t / sec) ** 2


def slide(a, b, sec):  # 音がすべる
    t = t_of(sec)
    f = note(a) * (note(b) / note(a)) ** (t / sec)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * np.minimum(t / sec, 1)) ** 0.4


def click(at, vol=0.32):
    s = t_of(0.12)
    put(at - 0.05, np.sin(2 * np.pi * (520 - 1500 * s) * s) * np.exp(-s * 35), vol)


def steps(at, end, gap=0.29, vol=0.13, pan=0.0):
    k = 0
    while at < end:
        put(at, thump(0.09, 250 + 30 * (k % 2), 150, 40), vol, pan, 0.2)
        at += gap
        k += 1


def horn(at, vol, pan=0.0, sec=1.5):  # 汽笛
    t = t_of(sec)
    s = sum(np.sin(2 * np.pi * f * k * t) / k for f in (147, 175) for k in (1, 2, 3))
    put(at, s * np.minimum(t / 0.12, 1) * np.minimum((sec - t) / 0.4, 1).clip(0), vol, pan, 0.9)


def finish(mix, path, curve, parts):
    mix.echo()
    sec = np.arange(len(mix.out)) / SR
    mix.out *= np.interp(sec, [a for a, _ in curve], [b for _, b in curve])[:, None]
    mix.save(path, parts)
