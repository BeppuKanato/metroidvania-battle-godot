"""スロットの音の部品。鐘、金属、金管、太鼓、広間の響き。make_slot_sound.py と make_slot_walk_sound.py が使う。"""
import wave

import numpy as np

SR = 44100
rng = np.random.default_rng(3)


def t_of(sec):
    return np.arange(int(SR * sec)) / SR


def band(sig, low, high):
    f = np.fft.rfft(sig)
    hz = np.fft.rfftfreq(len(sig), 1 / SR)
    f *= 1 / (1 + (low / np.maximum(hz, 1)) ** 4) / (1 + (hz / high) ** 4)
    return np.fft.irfft(f, len(sig))


def noise(sec, low, high):
    n = band(rng.standard_normal(int(SR * sec)), low, high)
    return n / np.abs(n).max()


def note(m):
    return 440 * 2 ** ((m - 69) / 12)


def thump(sec=0.5, top=120, low=46, fast=22):
    t = t_of(sec)
    turn = 2 * np.pi * (low * t + (top - low) / fast * (1 - np.exp(-t * fast)))
    body = np.sin(turn) + 0.45 * np.sin(turn * 4) * np.exp(-t * 16) + 0.3 * np.sin(turn * 7) * np.exp(-t * 26)  # 上の2つは、スマホでも聞こえるように
    return body * np.exp(-t * 7) * np.minimum(t / 0.003, 1)


def metal(sec=0.7, base=1700):
    t = t_of(sec)
    s = sum(np.sin(2 * np.pi * base * r * t + r) * np.exp(-t * (6 + 3 * i)) / (1 + i * 0.4) for i, r in enumerate([1, 1.47, 2.09, 2.56, 3.41]))
    return s / 3 + noise(sec, 3000, 12000) * np.exp(-t * 45) * 0.8


def bell(m, sec=1.6, soft=1.0):
    t = t_of(sec)
    f = note(m)
    return (np.sin(2 * np.pi * f * t) * np.exp(-t * 3) + 0.45 * soft * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 7) + 0.25 * soft * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 14)) * np.minimum(t / 0.002, 1)


def brass(m, sec, bright=1.0):
    t = t_of(sec)
    s = np.zeros_like(t)
    for cents in (-7, 0, 6):
        f = note(m) * 2 ** (cents / 1200)
        for k in range(1, 13):
            s += np.sin(2 * np.pi * f * k * t + cents) / k * np.exp(-k * 0.16 / bright) * np.minimum(t / (0.015 + 0.004 * k), 1)
    return s / 3 * np.minimum(1, (sec - t) / 0.09).clip(0) * (0.75 + 0.25 * np.exp(-t * 6))


def swell(sec, low, high, up=2.0):
    t = t_of(sec)
    return noise(sec, low, high) * (t / sec) ** up


class Mix:
    """音を秒の位置に置いていく台。最後に響きを足して書き出す"""

    def __init__(self, sec):
        self.out = np.zeros((int(SR * sec), 2))
        self.wet = np.zeros_like(self.out)  # 広間の響きに回す分

    def put(self, at, sig, vol=1.0, pan=0.0, room=0.25):
        i = int(at * SR)
        sig = sig[: max(0, len(self.out) - i)]
        lr = np.stack([sig * np.cos((pan + 1) * np.pi / 4), sig * np.sin((pan + 1) * np.pi / 4)], 1) * vol * 1.2
        self.out[i : i + len(sig)] += lr
        self.wet[i : i + len(sig)] += lr * room

    def echo(self):
        t = t_of(1.5)
        tail = np.stack([band(rng.standard_normal(len(t)), 200, 6000) * np.exp(-t * 4.2) for _ in range(2)], 1)
        tail /= np.sqrt((tail**2).sum(0))
        size = len(self.out) + len(t)
        for c in range(2):
            self.out[:, c] += 0.55 * np.fft.irfft(np.fft.rfft(self.wet[:, c], size) * np.fft.rfft(tail[:, c], size), size)[: len(self.out)]

    def save(self, path, parts):
        out = np.tanh(self.out / 1.05) * 0.94
        with wave.open(path, "wb") as f:
            f.setnchannels(2)
            f.setsampwidth(2)
            f.setframerate(SR)
            f.writeframes((out * 32767).astype(np.int16).tobytes())
        for n, a, b in parts:
            part = out[int(a * SR) : int(b * SR)]
            print(f"{n}: {20*np.log10(np.sqrt((part**2).mean())+1e-6):.0f}dB 最大 {np.abs(part).max():.2f}")
