"""効果音を計算で作る。使い方: python tools/make_sounds.py（numpyが要る）"""
import wave
from pathlib import Path
import numpy as np

RATE = 44100
OUT = Path(__file__).parent.parent / "sounds"
noise = np.random.default_rng(1)

def time(sec): return np.arange(int(RATE * sec)) / RATE
def sweep(sec, a, b): return np.sin(2 * np.pi * np.cumsum(np.geomspace(a, b, int(RATE * sec))) / RATE)
def hiss(sec, smooth): # 値が大きいほど低くこもった音
    n = noise.uniform(-1, 1, int(RATE * sec) + smooth)
    n = np.convolve(n, np.ones(smooth) / smooth, "valid")[:int(RATE * sec)]
    return n / np.abs(n).max()
def fade(x, speed): return x * np.exp(-time(len(x) / RATE + 1)[:len(x)] * speed)
def bell(sec, hz, speed=3.0): # 鐘のような音
    t = time(sec)
    return sum(np.sin(2 * np.pi * hz * m * t) * v * np.exp(-t * speed * m ** .7) for m, v in [(1, 1), (2, .4), (3, .16), (4.2, .08)])
def notes(sec, items):
    out = np.zeros(int(RATE * sec))
    for at, hz, v in items:
        i = int(at * RATE); s = bell(sec - at, hz)[:len(out) - i]; out[i:i + len(s)] += s * v
    return out
def save(name, x, loud=.8):
    x = x / np.abs(x).max() * loud; ramp = min(200, len(x) // 4); x[-ramp:] *= np.linspace(1, 0, ramp); x[:40] *= np.linspace(0, 1, 40)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE); f.writeframes((x * 32767).astype("<i2").tobytes())

save("jump", fade(sweep(.14, 260, 520), 14), .3)
save("land", fade(hiss(.12, 60), 30), .35)
save("dash", hiss(.22, 12) * np.sin(np.pi * time(.22) / .22), .35)
save("hook", fade(sweep(.16, 1500, 700) + hiss(.16, 4) * .5, 18), .3)
save("swing", hiss(.4, 30) * np.sin(np.pi * time(.4) / .4) ** 3, .4)
save("thud", fade(sweep(.3, 130, 45) + hiss(.3, 40) * .5, 14), .7)
save("break", fade(sweep(.9, 110, 32) * 1.2 + hiss(.9, 25) + hiss(.9, 5) * .35, 5), .95)
save("take", notes(1.4, [(0, 783.99, 1), (.07, 987.77, 1), (.14, 1174.66, 1), (.21, 1567.98, 1.2)]), .6)
save("found", notes(2.6, [(0, 293.66, 1), (.16, 440, .9), (.32, 587.33, .9), (.48, 739.99, .9), (.7, 1174.66, .8)]), .7)
save("secret", notes(3.4, [(0, 220, 1), (.28, 329.63, .9), (.56, 493.88, .9), (.84, 659.26, .8), (1.2, 987.77, .7)]), .7)
