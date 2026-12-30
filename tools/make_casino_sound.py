"""カジノに入って台に座るまでの音を作る。秒は scripts/diorama/casino_trial.gd と同じ。
使い方: python3 tools/make_casino_sound.py 出力.wav スロットの道中.wav（make_slot_walk_sound.py で作ったもの）"""
import sys
import wave

from end_sound_kit import *
from end_sound_kit import use
from slot_sound_kit import SR, Mix, band, metal

END = 23.2
LIGHT, NEAR, STOPS, PART, INSIDE, BIG, MEDAL, GIVE, PRIZE, GO, SIT, DIVE, FULL, SLOT = 0.7, 3.3, (4.3, 4.65, 5.05), 5.75, 6.9, 8.5, 11.6, 12.5, 13.7, 15.7, 17.0, 17.7, 19.3, 18.9

# ---- 中の楽隊。はねる調子で、ずっと鳴っている ----
band_mix = Mix(END)
b = use(band_mix)
STEP = 0.17
CHORDS = ((48, (60, 64, 67, 69)), (45, (60, 64, 67, 69)), (50, (60, 65, 69, 74)), (43, (59, 65, 67, 71)))
TUNE = ((79, 2), (76, 1), (79, 2), (81, 1), (84, 3), (81, 2), (79, 1), (77, 2), (74, 1), (77, 2), (81, 1), (79, 3), (0, 3),
        (84, 2), (83, 1), (84, 2), (86, 1), (88, 3), (84, 2), (81, 1), (79, 2), (77, 1), (76, 2), (74, 1), (72, 4), (0, 2))
for k in range(int(SLOT / STEP)):
    at = k * STEP
    root, ch = CHORDS[(k // 12) % 4]
    if k % 6 == 0:
        b(at, pluck(root, 0.5), 0.26, -0.1)
        b(at, thump(0.16, 120, 52, 26), 0.24)
    if k % 6 == 3:
        b(at, pluck(root + 7, 0.4), 0.22, -0.1)
        b(at, noise(0.11, 1500, 6000) * np.exp(-t_of(0.11) * 34), 0.15, 0.1, 0.2)
        for m in ch:
            b(at, brass(m, 0.11, 0.8), 0.045, 0.3, 0.3)
    if k % 3 != 1: # シンバルの、つっつく、つっつく
        b(at, noise(0.05, 6500, 13000) * np.exp(-t_of(0.05) * 70), 0.05, 0.35)
at, i = 0.0, 0
while at < SLOT:
    m, n = TUNE[i % len(TUNE)]
    if m:
        b(at, brass(m, n * STEP * 0.9, 1.0), 0.13, 0.05, 0.35)
        b(at, box(m + 12, 0.5), 0.035, -0.3, 0.4)
    at += n * STEP
    i += 1

mix = Mix(END)
put = use(mix)
sec = np.arange(len(mix.out)) / SR
far = np.stack([band(band_mix.out[:, c], 70, 420) for c in range(2)], 1)    # 布ごしの、こもった音
near = np.interp(sec, [0, PART, PART + 0.4, INSIDE, INSIDE + 0.25, DIVE, SLOT], [0, 0, 0.28, 0.5, 0.85, 0.7, 0.0])
wall = np.interp(sec, [0, 0.4, NEAR, PART, INSIDE], [0.25, 0.5, 1.1, 1.3, 0.0])
mix.out += far * wall[:, None] + band_mix.out * near[:, None]


def chatter(at, end, vol, gap=(0.12, 0.3)):
    while at < end:
        voice(at, tuple(int(x) for x in rng.integers(70, 90, int(rng.integers(2, 5)))), vol, rng.uniform(-0.8, 0.8), 0.11)
        at += rng.uniform(*gap)


# 外。電球が、上から順に「ぱぱぱぱ」
for i in range(16):
    u = i / 15
    put(LIGHT + 0.08 + u * 1.2, bell(96 - i, 0.5), 0.045 + 0.02 * u, 0.5 * np.sin(i), 0.5)
    put(LIGHT + 0.08 + u * 1.2, wood(1700, 0.05), 0.07, 0.4 * np.sin(i), 0.2)
put(LIGHT + 0.9, swell(0.6, 300, 4000), 0.10)
for m in (72, 76, 79, 84):
    put(LIGHT + 1.45, bell(m, 1.8), 0.06, 0, 0.7)
chatter(1.6, PART, 0.022, (0.3, 0.7))
steps(NEAR, NEAR + 1.4, 0.13, 0.10)
k = 1.0                                                     # 看板の筒が回る
while k < STOPS[2]:
    put(k, wood(760 + 120 * (int(k * 100) % 3), 0.05), 0.05 + 0.03 * (k > NEAR), 0.1, 0.2)
    k += 0.085
for i, s in enumerate(STOPS):
    put(s, thump(0.18, 230, 95, 30), 0.34, 0.2 * (i - 1), 0.2)
    put(s, bell(76 + 4 * i, 0.9), 0.12, 0.2 * (i - 1), 0.4)
for i, m in enumerate((84, 88, 91, 96)):
    put(STOPS[2] + 0.1 + i * 0.06, bell(m, 1.1), 0.09, 0, 0.5)
cheer(STOPS[2] + 0.15, 0.035, 14)
put(PART, noise(0.45, 400, 3500) * np.sin(np.pi * t_of(0.45) / 0.45), 0.20, 0, 0.2)
steps(PART + 0.1, PART + 1.1, 0.13, 0.10)
# 中
put(INSIDE - 0.15, swell(0.3, 500, 6000), 0.12)
steps(INSIDE + 0.1, INSIDE + 1.7, 0.13, 0.08)
chatter(INSIDE, BIG, 0.030)
for i in range(26):                                         # ほかの台の、かちゃかちゃ
    put(rng.uniform(INSIDE, SIT), bell(int(rng.integers(80, 98)), 0.35), 0.018, rng.uniform(-0.8, 0.8), 0.4)
# となりの大当たり
put(BIG, thump(0.7, 140, 45, 9), 0.55, 0.3, 0.4)
for i, (d, ch) in enumerate(((0.0, (60, 64, 67, 72)), (0.17, (60, 64, 67, 72)), (0.34, (62, 65, 69, 74)), (0.51, (64, 67, 72, 76, 79)))):
    for m in ch:
        put(BIG + d, brass(m, 0.14 if i < 3 else 1.3, 1.2), 0.10, 0.2, 0.5)
for i in range(16):
    put(BIG + 0.5 + i * 0.055, bell(84 + (0, 4, 7, 12)[i % 4], 0.6), 0.06, 0.3 * np.sin(i), 0.5)
cheer(BIG + 0.15, 0.080, 36)
cheer(BIG + 1.1, 0.060, 28)
cheer(BIG + 2.1, 0.040, 20)
claps(BIG + 0.6, 2.8, 0.13)
for i in range(120):                                        # じゃらじゃら
    a = BIG + 0.3 + rng.uniform(0, 1) * (PRIZE - BIG - 0.2)
    put(a, bell(int(rng.integers(92, 106)), 0.22), 0.035 * (1.0 if a < MEDAL else 0.45), rng.uniform(0.0, 0.7), 0.25)
# 窓口
steps(MEDAL, MEDAL + 0.6, 0.12, 0.10)
voice(MEDAL + 0.35, (79, 83, 86), 0.13, -0.3, 0.11)
for i in range(12):
    put(GIVE - 0.2 + i * 0.03, bell(int(rng.integers(90, 102)), 0.35), 0.07, -0.1, 0.3)
put(GIVE + 0.05, wood(520, 0.12), 0.20)
voice(GIVE + 0.35, (86, 91), 0.13, 0.1, 0.10)
# 景品
steps(PRIZE, PRIZE + 0.55, 0.12, 0.10)
for i in range(10):
    put(PRIZE + 0.25 + 0.09 * i, bell((79, 83, 86, 88, 91, 95, 98, 100, 103, 107)[i], 1.0), 0.07, 0.3, 0.6)
voice(PRIZE + 0.5, (88, 84, 88, 91), 0.10, -0.4, 0.10)
voice(PRIZE + 1.05, (91, 95), 0.13, 0, 0.12)
# 大きな台へ
steps(GO, SIT, 0.13, 0.10)
put(SIT, slide(64, 79, 0.22), 0.10, 0, 0.3)
put(SIT + 0.35, thump(0.2, 200, 85), 0.32)
for i, m in enumerate((72, 79, 84, 88, 91)):
    put(SIT + 0.45 + i * 0.05, bell(m, 1.2), 0.09, 0, 0.5)
put(DIVE + 0.2, swell(FULL - DIVE - 0.2, 200, 4500), 0.20, 0, 0.4)
put(DIVE + 0.2, slide(55, 79, FULL - DIVE - 0.2), 0.05, 0, 0.5)
# ここから、スロットの音
with wave.open(sys.argv[2]) as f:
    raw = np.frombuffer(f.readframes(f.getnframes()), np.int16).reshape(-1, f.getnchannels()) / 32768.0
    assert f.getframerate() == SR
raw = raw if raw.shape[1] == 2 else np.repeat(raw, 2, 1)
first = int(SLOT * SR)
n = min(len(raw), len(mix.out) - first)
mix.out[first:first + n] += raw[:n] * 0.9 * np.minimum(np.arange(n) / SR / 0.3, 1)[:, None]
finish(mix, sys.argv[1], [(0, 0.5), (0.4, 1.0), (22.6, 1.0), (END, 0.0)],
       [("外", 0.5, 3), ("看板", 4.2, 5.7), ("中へ", 7, 8.4), ("大当たり", 8.5, 11), ("窓口", 11.6, 13.6), ("景品", 13.7, 15.6), ("スロット", 19.5, 22.5)])
