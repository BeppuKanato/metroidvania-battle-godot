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

# 対戦の音
save("slash", hiss(.13, 5) * np.sin(np.pi * time(.13) / .13) ** 2, .3)
save("hit", fade(sweep(.12, 420, 130) + hiss(.12, 10) * .7, 26), .5)
save("heavy", fade(sweep(.3, 220, 50) * 1.2 + hiss(.3, 14), 13), .75)
save("fire", fade(hiss(.45, 20) + sweep(.45, 300, 120) * .4, 6), .4)
save("ice", fade(bell(.5, 1760, 8) * .5 + hiss(.5, 3) * .2, 6), .35)
save("freeze", notes(.7, [(0, 2093, .8), (.05, 2637, .7), (.1, 3136, .6)]), .35)
save("bow", fade(sweep(.16, 900, 260) + hiss(.16, 5) * .3, 20), .4)
save("throw", hiss(.2, 25) * np.sin(np.pi * time(.2) / .2), .35)
save("boom", fade(sweep(.9, 150, 28) * 1.3 + hiss(.9, 40) + hiss(.9, 8) * .4, 5), .95)
save("guard", fade(sweep(.18, 500, 900), 12), .25)
save("bounce", notes(.5, [(0, 1318, 1), (0, 1975, .6)]), .5)
save("perfect", notes(.9, [(0, 1318, 1), (0, 1975, .8), (.06, 2637, .8)]) + np.pad(fade(hiss(.2, 4), 20), (0, int(RATE * .9) - int(RATE * .2))) * .5, .7)
save("coin", notes(.35, [(0, 1568, .8), (.05, 2093, 1)]), .35)
save("orb", notes(1.0, [(0, 587.33, .8), (.06, 880, .9), (.12, 1174.66, 1)]), .5)
save("unseal", notes(1.8, [(0, 392, 1), (.1, 466.16, .8), (.2, 587.33, .8), (.35, 932.33, .7)]) + fade(hiss(1.8, 12), 4) * .3, .65)
save("unlock", fade(sweep(.12, 300, 180) + hiss(.12, 8), 25)[:int(RATE * .12)], .6)
save("pop", fade(sweep(.15, 500, 160), 16), .4)
save("down", fade(sweep(.8, 440, 60) + hiss(.8, 30) * .5, 5), .7)
save("steal", notes(.8, [(0, 440, 1), (.08, 554.37, 1), (.16, 659.26, 1)]), .5)
save("buy", notes(.6, [(0, 1046.5, .8), (.07, 1568, 1)]), .4)
save("gong", bell(2.2, 146.83, 1.6) + bell(2.2, 220.5, 2) * .5 + fade(hiss(2.2, 20), 12) * .4, .7)
save("over", notes(2.0, [(0, 392, 1), (.15, 523.25, 1), (.3, 659.26, 1), (.45, 783.99, 1.1)]), .6)

# 追加した技の音
save("thunder", fade(hiss(.5, 3) + hiss(.5, 30) * 1.2 + sweep(.5, 900, 60) * .5, 9), .6)
save("gravity", sweep(1.0, 60, 190) * np.sin(np.pi * time(1.0)) + sweep(1.0, 90, 280) * .4 * np.sin(np.pi * time(1.0)), .5)
save("glass", fade(notes(.5, [(0, 2489, .7), (.03, 3322, .6), (.07, 2794, .5)]) + hiss(.5, 3) * .5, 9), .4)
save("set", fade(sweep(.1, 700, 300) + hiss(.1, 6) * .5, 34), .3)
save("snap", fade(hiss(.16, 3) + sweep(.16, 1400, 200), 24), .55)

# 中ボスとかけら
save("stomp", fade(sweep(.35, 80, 34) * 1.3 + hiss(.35, 60) * .6, 11), .7)
save("growl", fade(sweep(.6, 130, 70) * (1 + .6 * np.sin(2 * np.pi * 27 * time(.6))) + hiss(.6, 30) * .4, 4), .5)
save("boss", fade(sweep(1.6, 95, 48) * (1 + .5 * np.sin(2 * np.pi * 19 * time(1.6))) + hiss(1.6, 25) * .5, 2.2) + bell(1.6, 73.4, 1.6) * .8, .9)
save("shard", notes(1.0, [(0, 783.99, .8), (.06, 1174.66, .9), (.12, 1567.98, 1), (.18, 2349.32, .7)]), .5)

# イベントと特別なアイテム
save("alarm", notes(1.1, [(0, 880, .8), (.18, 1108.73, .8), (.36, 880, .8), (.54, 1108.73, .8)]), .4)
save("event", notes(1.8, [(0, 440, 1), (.12, 659.26, 1), (.24, 880, 1), (.42, 1318.5, .9)]) + bell(1.8, 110, 2) * .7, .6)
save("gift", notes(2.2, [(0, 523.25, .9), (.09, 659.26, .9), (.18, 783.99, .9), (.27, 1046.5, 1), (.42, 1567.98, 1)]), .65)
save("grow", fade(sweep(.8, 70, 300) + hiss(.8, 30) * .4, 2.5), .7)

# 夜市と王様の賭場
save("dice", np.pad(sum(np.pad(fade(sweep(.05, 1900 - 180 * i, 900) + hiss(.05, 4), 70), (int(RATE * at), int(RATE * (.55 - at)))) * v for i, (at, v) in enumerate([(0, 1), (.09, .8), (.17, .9), (.3, .6), (.38, .5), (.5, .35)])), (0, 10)), .5)
save("rattle", sum(np.pad(fade(sweep(.03, 1500 + 90 * (i % 3), 1000) + hiss(.03, 3) * .6, 90), (int(RATE * .07 * i), int(RATE * (.07 * (9 - i)) + 1)))[:int(RATE * .63)] for i in range(9)), .35)
save("laugh", np.concatenate([np.pad(fade((sweep(.13, 210 - 12 * i, 150 - 9 * i) * (1 + .6 * np.sin(2 * np.pi * 34 * time(.13))) + hiss(.13, 30) * .35), 12), (0, int(RATE * .05))) for i in range(5)]), .5)
save("cloth", fade(hiss(.3, 9) * np.sin(np.pi * time(.3) / .3), 3), .4)
save("piece", fade(sweep(.12, 160, 90) + hiss(.12, 14), 22)[:int(RATE * .1)], .6)
