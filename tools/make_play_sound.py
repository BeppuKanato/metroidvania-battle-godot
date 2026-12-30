"""遊べる街（scenes/play.tscn）の曲と効果音を作る。
使い方: python3 tools/make_play_sound.py      曲は music/play_*.ogg、効果音は sounds/play/*.wav"""
import subprocess
import tempfile
import wave
from pathlib import Path

from end_sound_kit import *
from end_sound_kit import use
from slot_sound_kit import SR, Mix, band, metal

ROOT = Path(__file__).parent.parent


def write(path, out):
    with wave.open(str(path), "wb") as f:
        f.setnchannels(out.shape[1])
        f.setsampwidth(2)
        f.setframerate(SR)
        f.writeframes((np.tanh(out / 1.05) * 0.94 * 32767).astype(np.int16).tobytes())


def song(name, long, make, loud=1.0, far=False):
    """同じ曲を2回続けて作り、2回目だけを切り出す。前の回の響きが頭に残るので、つなぎ目が分からない"""
    mix = Mix(long * 2)
    put = use(mix)
    for k in range(2):
        make(put, k * long)
    mix.echo()
    out = mix.out[round(long * SR):round(long * 2 * SR)] * loud
    if far:
        whole = np.concatenate([out] * 3)
        whole = np.stack([band(whole[:, c], 70, 420) for c in range(2)], 1)
        out = whole[len(out):2 * len(out)] * 1.6
    with tempfile.TemporaryDirectory() as d:
        write(Path(d) / "a.wav", out)
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", d + "/a.wav", "-c:a", "libvorbis", "-q:a", "4", str(ROOT / "music" / f"play_{name}.ogg")], check=True)
    print(f"{name}: {long:.2f}秒 {20 * np.log10(np.sqrt((out ** 2).mean())):.0f}dB")


def squeeze(m, sec):
    t = t_of(sec)
    s = sum(np.sin(2 * np.pi * note(m) * d * k * t) / k ** 1.3 for d in (1.0, 1.004) for k in (1, 2, 3, 4, 5))
    return s * 0.4 * np.minimum(t / 0.04, 1) * np.minimum((sec - t) / 0.08, 1).clip(0) * (1 + 0.12 * np.sin(2 * np.pi * 5.5 * t))


def line(put, at, beat, tune, play):
    for m, n in tune:
        if m:
            play(put, at, m, n * beat)
        at += n * beat


# ---- 夜の街。ゆっくりした4拍子 ----
B = 0.46
TOWN = ((76, 3), (79, 1), (77, 2), (74, 2), (72, 3), (76, 1), (74, 4), (77, 3), (81, 1), (79, 2), (76, 2), (74, 3), (71, 1), (72, 4),
        (84, 3), (83, 1), (81, 2), (79, 2), (77, 3), (79, 1), (81, 4), (79, 3), (77, 1), (76, 2), (72, 2), (74, 3), (71, 1), (72, 4))


def town(put, at):
    chords = ((48, 55, 64), (53, 60, 69), (45, 52, 60), (43, 50, 59), (53, 60, 69), (48, 55, 64), (43, 50, 59), (48, 55, 64),
              (45, 52, 60), (53, 60, 69), (50, 57, 65), (43, 50, 59), (53, 60, 69), (48, 55, 64), (43, 50, 59), (48, 55, 64))
    for i, ch in enumerate(chords):
        for k, m in enumerate((ch[0], ch[1], ch[2], ch[1])):
            put(at + (i * 4 + k) * B, pluck(m, 0.8), 0.13, -0.2 + 0.1 * k, 0.5)
        for m in ch[1:]:
            put(at + i * 4 * B, strings(m, 4.3 * B), 0.030, 0.2, 0.6)
    line(put, at, B, TOWN, lambda p, a, m, n: (p(a, box(m, 1.6), 0.095, 0.1, 0.7), p(a, box(m + 12, 1.0), 0.02, -0.4, 0.7)))


# ---- 食堂。ゆっくりした3拍子の手風琴 ----
W = 0.31
CALM = ((76, 2), (79, 1), (84, 2), (83, 1), (81, 2), (79, 1), (76, 3), (77, 2), (81, 1), (84, 2), (81, 1), (79, 2), (74, 1), (76, 3),
        (76, 2), (79, 1), (84, 2), (86, 1), (88, 2), (84, 1), (81, 3), (77, 2), (81, 1), (79, 2), (76, 1), (74, 2), (71, 1), (72, 3))
WALTZ = ((48, (64, 67, 72)), (45, (64, 69, 72)), (53, (65, 69, 72)), (43, (62, 67, 71)), (48, (64, 67, 72)), (45, (64, 69, 72)), (53, (65, 69, 72)), (48, (64, 67, 72)))


def murmur(put, at, long, vol):
    a = 0.0
    while a < long:
        voice(at + a, tuple(int(x) for x in rng.integers(68, 88, int(rng.integers(2, 5)))), vol, rng.uniform(-0.8, 0.8), 0.11)
        a += rng.uniform(0.35, 0.8)


def oompah(put, at, beat, beats, drum):
    for k in range(beats):
        root, ch = WALTZ[(k // 6) % 8]
        a = at + k * beat
        if k % 3 == 0:
            put(a, pluck(root, 0.6), 0.20, -0.1, 0.3)
            if drum:
                put(a, thump(0.15, 125, 55, 26), 0.22)
        else:
            for m in ch:
                put(a, pluck(m, 0.28), 0.045, 0.25, 0.3)
            if drum:
                put(a, noise(0.06, 3000, 9000) * np.exp(-t_of(0.06) * 60), 0.06, 0.2)


def diner(put, at):
    oompah(put, at, W, 48, False)
    line(put, at, W, CALM, lambda p, a, m, n: (p(a, squeeze(m, n * 0.95), 0.085, 0.0, 0.45), p(a, box(m + 12, 0.8), 0.03, -0.3, 0.5)))
    murmur(put, at, W * 48, 0.012)
    for _ in range(9):
        a, m = at + rng.uniform(0, W * 47), int(rng.integers(92, 104))
        put(a, bell(m, 0.5), 0.016, rng.uniform(-0.7, 0.7), 0.4)


# ---- ごちそう。速い3拍子 ----
F = 0.20
GAY = ((84, 1), (83, 1), (84, 1), (88, 2), (84, 1), (81, 1), (83, 1), (84, 1), (81, 3), (77, 1), (79, 1), (81, 1), (84, 2), (81, 1), (79, 1), (83, 1), (86, 1), (84, 3),
       (84, 1), (83, 1), (84, 1), (88, 2), (91, 1), (89, 1), (88, 1), (86, 1), (84, 3), (81, 1), (84, 1), (89, 1), (88, 2), (84, 1), (86, 1), (83, 1), (79, 1), (84, 3))


def feast(put, at):
    oompah(put, at, F, 48, True)
    line(put, at, F, GAY, lambda p, a, m, n: (p(a, squeeze(m, n * 0.95), 0.075, 0, 0.4), p(a, brass(m, n * 0.9, 1.0), 0.075, 0.1, 0.4), p(a, box(m + 12, 0.6), 0.035, -0.3, 0.4)))


# ---- カジノから漏れてくる曲。布ごしに、こもって聞こえる ----
S = 0.17
SWING = ((79, 2), (76, 1), (79, 2), (81, 1), (84, 3), (81, 2), (79, 1), (77, 2), (74, 1), (77, 2), (81, 1), (79, 3), (0, 3),
         (84, 2), (83, 1), (84, 2), (86, 1), (88, 3), (84, 2), (81, 1), (79, 2), (77, 1), (76, 2), (74, 1), (72, 4), (0, 2))


def casino(put, at):
    chords = ((48, (60, 64, 67, 69)), (45, (60, 64, 67, 69)), (50, (60, 65, 69, 74)), (43, (59, 65, 67, 71)))
    for k in range(48):
        root, ch = chords[(k // 12) % 4]
        a = at + k * S
        if k % 6 == 0:
            put(a, pluck(root, 0.5), 0.26)
            put(a, thump(0.16, 120, 52, 26), 0.24)
        if k % 6 == 3:
            put(a, pluck(root + 7, 0.4), 0.22)
            for m in ch:
                put(a, brass(m, 0.11, 0.8), 0.05)
    line(put, at, S, SWING, lambda p, a, m, n: p(a, brass(m, n * 0.9, 1.0), 0.13))


def small(name, long, make):
    mix = Mix(long)
    make(use(mix))
    mix.echo()
    fade = np.minimum((len(mix.out) - np.arange(len(mix.out))) / (0.03 * SR), 1)[:, None]
    out = (mix.out * fade).mean(1, keepdims=True) * 1.5
    write(ROOT / "sounds/play" / f"{name}.wav", out)
    print(f"  {name}: 最大 {np.abs(out).max():.2f}")


def arp(put, at, notes, gap, vol, sec=0.8):
    for i, m in enumerate(notes):
        put(at + i * gap, bell(m, sec), vol, 0, 0.4)


def crowd(put, n, vol):
    cheer(0.05, vol, n)
    claps(0.3, 1.6, 0.12)


def joy(put):
    put(0, thump(0.5, 150, 50, 12), 0.45, 0, 0.3)
    for m in (60, 64, 67, 72, 76):
        put(0, brass(m, 0.7, 1.2), 0.08, 0, 0.5)
    crowd(put, 34, 0.075)


def toast(put):
    for i in range(9):
        put(0.02 * i, metal(0.3, 3100 + 40 * i), 0.07, 0, 0.4)
        put(0.02 * i, bell(88 + (i * 5) % 12, 0.5), 0.09, 0, 0.4)
    put(0, thump(0.4, 150, 55, 14), 0.3)
    crowd(put, 30, 0.07)


def door(put):
    put(0, wood(420, 0.14), 0.30)
    put(0.09, wood(330, 0.16), 0.22)
    arp(put, 0.12, (88, 93), 0.09, 0.14, 1.0)


def coin(put):
    arp(put, 0.03, (93, 96, 100), 0.055, 0.14, 0.45)


def loot(put, n):  # 頭の上で「じゃーん」→ 左下へ飛んで「きらーん」。取るほど高くなる。秒は ExploreHud.HOLD と FLY
    up, hold, fly = (0, 2, 4, 5, 7)[n], 0.42, 0.80
    put(0, thump(0.5, 150, 48, 10), 0.42, 0, 0.35)
    put(0, noise(0.5, 3000, 11000) * np.exp(-t_of(0.5) * 9), 0.08, 0, 0.5)
    for i, m in enumerate((60, 64, 67, 72, 76)):
        put(0.012 * i, brass(m + up, 0.42, 1.2), 0.075, 0, 0.4)
    arp(put, 0.03, [m + up for m in (84, 88, 91, 96, 100)], 0.045, 0.075, 1.0)
    put(hold, slide(96 + up, 74 + up, fly - hold), 0.06, 0, 0.4)
    put(hold, whoosh(fly - hold, 700, 6000), 0.12, 0, 0.3)
    put(fly, thump(0.2, 230, 95), 0.32, 0, 0.2)
    arp(put, fly, [m + up for m in (79, 84, 91, 96)], 0.035, 0.09, 0.9)


def loot_first(put):  # 1位になった
    for i, m in enumerate((72, 72, 76, 79)):
        put(0.8 + (0, 0.09, 0.18, 0.27)[i], brass(m + 5, 0.09 if i < 3 else 0.6, 1.1), 0.34, 0, 0.5)


def rise_up(put):  # 光に包まれて上がる
    put(0, swell(1.3, 300, 5000), 0.20, 0, 0.4)
    for i, m in enumerate((72, 76, 79, 84, 88, 91, 96)):
        put(0.12 * i, bell(m, 0.9), 0.08, 0, 0.6)


def fallin(put):  # 穴へ落ちる
    put(0, whoosh(1.2, 2600, 260), 0.32, 0, 0.4)
    put(0, slide(84, 48, 0.9), 0.10, 0, 0.4)


def guild_bell(put):
    for k in range(3):
        for m, v in ((55, 0.20), (67, 0.10), (74, 0.05)):
            put(0.8 * k, bell(m, 1.8), v, 0, 0.6)
        put(0.8 * k, metal(0.4, 900), 0.05, 0, 0.5)


def clapping(put):
    claps(0.0, 2.8, 0.20)
    cheer(0.05, 0.05, 26)


def fanfare(put):
    for i, (m, n) in enumerate(((67, 0.1), (67, 0.1), (67, 0.1), (72, 0.9))):
        for d in (0, 4, 7):
            put(0.12 * i, brass(m + d, n, 1.2), 0.075, 0, 0.5)
    put(0.36, thump(0.6, 140, 48, 9), 0.4, 0, 0.4)
    arp(put, 0.40, (84, 88, 91, 96, 100), 0.06, 0.07, 1.1)


def pile(put):  # 金貨が積まれる
    for i in range(9):
        put(0.045 * i, bell(90 + (i * 5) % 9, 0.3), 0.07, 0, 0.3)
        put(0.045 * i, metal(0.1, 3400 + 60 * i), 0.05, 0, 0.2)
    put(0, thump(0.15, 220, 100), 0.25)


def roar(put, k):  # 客席が沸く
    put(0, swell(0.35, 500, 3500), 0.10, 0, 0.4)
    cheer(0.08, 0.075, 30 + 6 * k)
    claps(0.3 + 0.1 * k, 1.3, 0.10)


def whistle(put):  # 試合の前の、ラッパの合図
    for i, (m, n) in enumerate(((67, 0.14), (72, 0.14), (76, 0.14), (79, 0.5))):
        put(0.15 * i, brass(m, n, 1.2), 0.13, 0, 0.5)
        put(0.15 * i, brass(m - 12, n, 1.2), 0.07, 0, 0.5)
    put(0.45, thump(0.5, 130, 48, 9), 0.35, 0, 0.4)


if __name__ == "__main__":
    song("town", B * 64, town)
    song("diner", W * 48, diner)
    song("feast", F * 48, feast, 0.95)
    song("casino_far", S * 48, casino, 1.0, True)
    (ROOT / "sounds/play").mkdir(parents=True, exist_ok=True)
    small("step", 0.14, lambda put: put(0, thump(0.10, 260, 150, 40), 0.5))
    small("hop", 0.3, lambda put: put(0, slide(64, 80, 0.16), 0.30))
    small("sit", 0.3, lambda put: put(0, thump(0.16, 200, 90), 0.6))
    small("ok", 0.2, lambda put: click(0.05, 0.6))
    small("move", 0.16, lambda put: put(0, wood(1150, 0.07), 0.4))
    small("no", 0.35, lambda put: (put(0, slide(56, 52, 0.12), 0.35), put(0.14, slide(54, 49, 0.14), 0.35)))
    small("coin", 0.8, coin)
    small("door", 1.3, door)
    small("serve", 0.7, lambda put: (put(0, metal(0.3, 2900), 0.12), put(0, bell(91, 0.5), 0.16), put(0, thump(0.12, 220, 110), 0.4)))
    small("munch", 0.12, lambda put: put(0, noise(0.06, 300, 1400) * np.exp(-t_of(0.06) * 45), 0.6))
    small("clink", 0.6, lambda put: (put(0, metal(0.3, 3000), 0.12), put(0, bell(88, 0.5), 0.18), put(0, thump(0.1, 230, 120), 0.2)))
    small("gasp", 0.5, lambda put: put(0.05, slide(66, 86, 0.2), 0.18))
    small("joy", 2.6, joy)
    small("toast", 2.4, toast)
    for n in range(5):
        small(f"loot{n + 1}", 2.0, lambda put, n=n: loot(put, n))
    small("loot_first", 2.0, loot_first)
    small("rise", 1.9, rise_up)
    small("fallin", 1.4, fallin)
    small("bell", 3.6, guild_bell)
    small("claps", 3.2, clapping)
    small("fanfare", 2.0, fanfare)
    small("pile", 0.8, pile)
    small("roar1", 2.0, lambda put: roar(put, 0))
    small("roar2", 2.0, lambda put: roar(put, 1))
    small("whistle", 1.5, whistle)
    for i, tones in enumerate(((79, 83, 81, 86), (81, 79, 84, 83, 86), (78, 82, 85, 82, 87), (84, 81, 83, 79))):
        small(f"voice{i + 1}", 1.0, lambda put, tones=tones: voice(0.02, tones, 0.30, 0, 0.12))
