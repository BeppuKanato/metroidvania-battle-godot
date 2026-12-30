"""住民の声の聞き比べを作る。同じ3つのセリフを、4種類の声でしゃべる。
使い方: python3 tools/make_voice_samples.py 出力.wav"""
import sys
import wave

import numpy as np

SR = 44100
rng = np.random.default_rng(3)
# 声の響き。母音ごとの、強く響く高さ（小さな体に合わせて高めにする）
VOWEL = {"a": (850, 1400, 3000), "i": (330, 2700, 3500), "u": (380, 1350, 2700), "e": (560, 2200, 3100), "o": (520, 950, 2800), "n": (300, 1100, 2600)}
# [セリフの音, 元の高さ, 速さ(秒), 声の上がり方]。小さい子 / 大きい船長 / 元気な料理人
LINES = [
    ("so no ta ta ka i ka ta - o shi e te", 430, 0.088, "up"),
    ("so re da ke a re ba - do ko e de mo i ke ru yo", 215, 0.105, "calm"),
    ("ha i - tsu gi", 310, 0.105, "jump")]


def bend(kind, u):
    if kind == "up":
        return 1.0 + 0.10 * np.sin(u * 7.0) + 0.35 * np.clip((u - 0.72) / 0.28, 0, 1)
    if kind == "jump":
        return 1.0 + 0.55 * np.exp(-((u - 0.12) / 0.12) ** 2) + 0.4 * np.clip((u - 0.7) / 0.3, 0, 1)
    return 1.05 - 0.14 * u + 0.05 * np.sin(u * 9.0)


def tone(f, kind):
    ph = 2 * np.pi * np.cumsum(f) / SR
    if kind == "bright":
        return sum(np.sin(k * ph) / k ** 0.9 for k in range(1, 26))
    if kind == "reed":
        return sum(np.sin(k * ph) / k for k in (1, 3, 5, 7, 9)) + 0.25 * np.sin(2 * ph)
    return np.sin(ph) + 0.5 * np.sin(2 * ph) + 0.22 * np.sin(3 * ph)


def shape(x, peaks, wide):  # 決めた高さだけを響かせる
    s = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    g = sum(a * np.exp(-((f - p) / w) ** 2) for p, a, w in zip(peaks, (1.0, 0.6, 0.3), wide))
    return np.fft.irfft(s * (g + 0.015), len(x))


def say(line, style):
    text, base, pace, way = line
    parts = text.split()
    whole = np.zeros(int(SR * (len(parts) * pace * 1.5 + 0.6)))
    at = 0.0
    for i, one in enumerate(parts):
        if one == "-":
            at += pace * 1.1
            continue
        u = i / max(1, len(parts) - 1)
        last = i == len(parts) - 1
        long = pace * (1.9 if last else 1.12)
        n = int(SR * long)
        t = np.arange(n) / SR
        f0 = base * bend(way, u + t / long / len(parts)) * (1 + 0.05 * np.sin(np.pi * t / long))
        fade = np.minimum(t / 0.012, 1) * np.minimum((long - t) / 0.03, 1).clip(0)
        if style == "now":  # 今の声。まるい音が弾む
            x = tone(f0 * 2.0 * (1 + 0.16 * np.sin(np.pi * t / long)), "round") * np.sin(np.pi * t / long) ** 0.7
        elif style == "talk":  # 早口。言葉に聞こえそうで、聞こえない
            x = shape(tone(f0, "bright"), VOWEL[one[-1] if one[-1] in VOWEL else "a"], (170, 260, 380)) * fade
            if one[0] in "sktdhg" and len(one) > 1:
                b = min(n, int(SR * (0.030 if one[0] in "sh" else 0.014)))
                puff = np.diff(rng.standard_normal(b + 1)) * np.hanning(b)
                x[:b] = x[:b] * 0.25 + puff * np.abs(x).max() * (0.30 if one[0] in "sh" else 0.55)
        elif style == "hum":  # 口を閉じて、もごもご
            open_ = 0.5 + 0.5 * np.sin(np.pi * t / long)
            x = shape(tone(f0 * 0.95, "bright"), (320, 760, 1500), (160, 260, 420)) * (0.35 + 0.65 * open_) * fade
        else:  # 笛のおもちゃ
            step = 2 ** (np.round(12 * np.log2(f0 / 220)) / 12) * 220 * 1.5
            step = step * (1 + 0.012 * np.sin(2 * np.pi * 26 * t))
            x = shape(tone(step, "reed"), (900, 1900, 3200), (700, 800, 900)) * fade
        x = x / (np.abs(x).max() + 1e-9) * (0.85 + 0.15 * rng.random())
        a = int(SR * at)
        whole[a:a + n] += x[:len(whole) - a]
        at += pace * (1.0 if style != "hum" else 1.05)
    whole = whole[:int(SR * (at + 0.35))]
    return whole / np.sqrt(np.mean(whole[np.abs(whole) > 0.02] ** 2)) * 0.13


out, marks = [], []
total = 0
for style in ("now", "talk", "hum", "toy"):
    head = np.zeros(int(SR * 0.8))
    chunk = [head]
    for k, line in enumerate(LINES):
        marks.append((style, k, (total + sum(map(len, chunk))) / SR))
        chunk += [say(line, style), np.zeros(int(SR * 0.45))]
    chunk = np.concatenate(chunk)
    total += len(chunk)
    out.append(chunk)
mix = np.concatenate(out)
wet = mix.copy()
for d, g in ((0.031, 0.16), (0.053, 0.10)):
    k = int(SR * d)
    wet[k:] += mix[:-k] * g
wet *= min(1.0, 0.9 / np.abs(wet).max())
with wave.open(sys.argv[1], "wb") as w:
    w.setnchannels(1), w.setsampwidth(2), w.setframerate(SR)
    w.writeframes((wet * 32767).astype(np.int16).tobytes())
for style, k, at in marks:
    seg = wet[int(SR * at):int(SR * (at + 1.0))]
    print(style, k, round(at, 3), "%.0fdB 最大%.2f" % (20 * np.log10(np.sqrt(np.mean(seg ** 2))), np.abs(seg).max()))
print("終わり", len(wet) / SR)
