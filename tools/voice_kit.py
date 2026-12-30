"""住民の声。口を閉じて、もごもご話す（聞き比べで選ばれた声）。
tones は抑揚。昔の高い声の数字のまま渡せるように、中で低くしてから使う。"""
import numpy as np

from slot_sound_kit import SR, note, rng


def _shape(x, peaks, wide, gains=(1.0, 0.6, 0.3)):  # 決めた高さだけを響かせる
    s = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(s * (sum(a * np.exp(-((f - p) / w) ** 2) for p, a, w in zip(peaks, gains, wide)) + 0.015), len(x))


def _buzz(f):
    ph = 2 * np.pi * np.cumsum(f) / SR
    return sum(np.sin(k * ph) / k ** 0.9 for k in range(1, 22))


def pitch(m):  # 72〜100 → だいたい250〜550Hz
    return note(62 + (m - 78) * 0.5)


def make_voice(put, gap0=0.13):
    def voice(at, tones, vol=0.13, pan=0.0, gap=gap0, low=0):
        for i, m in enumerate(tones):
            last = i == len(tones) - 1
            long = gap * (1.8 if last else 1.12)
            t = np.arange(int(SR * long)) / SR
            f = pitch(m - low) * (1 + 0.05 * np.sin(np.pi * t / long) + (0.10 * (t / long) ** 2 if last else 0))
            soft = np.minimum(t / 0.012, 1) * np.minimum((long - t) / 0.03, 1).clip(0) * (0.35 + 0.65 * np.sin(np.pi * t / long))
            x = _shape(_buzz(f), (330, 780, 1550), (160, 270, 430)) * soft
            put(at + i * gap, x / (np.abs(x).max() + 1e-9) * 1.45, vol, pan, 0.3)
    return voice


def make_cheer(put):
    def cheer(at, vol, n=16):  # 「わーい」「きゃー」。小さな子がはしゃぐ高さ
        for k in range(n):
            a, d = at + rng.uniform(0, 0.5), rng.uniform(0.28, 0.6)
            t = np.arange(int(SR * d)) / SR
            u = t / d
            top = rng.uniform(560, 980)
            bend = (0.82 + 0.30 * np.sin(np.pi * u) if k % 3 else 0.78 + 0.42 * u)  # 山なり か、はね上がる
            f = top * bend * (1 + 0.014 * np.sin(2 * np.pi * 7.5 * t))
            x = _shape(_buzz(f), (900, 1650, 3100), (420, 520, 700), (1.0, 0.65, 0.22)) * np.sin(np.pi * u) ** 0.6
            put(a, x / (np.abs(x).max() + 1e-9) * 1.15, vol, rng.uniform(-0.8, 0.8), 0.4)
    return cheer
