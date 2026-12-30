"""食堂の場面の音を作る。秒は scripts/diorama/diner_trial.gd と同じ。
使い方: python3 tools/make_diner_sound.py 出力.wav"""
import sys

from end_sound_kit import *
from end_sound_kit import use
from slot_sound_kit import Mix, metal

END = 26.0
SIT, ASK, ORDER, SERVE, TALK_1, TALK_2, TALK_3, TALK_4, ASK_2, PICK_2, TREAT, GLAD, COOK, TOAST, EAT, SHUT = 2.9, 3.35, 4.0, 5.3, 5.9, 8.0, 10.1, 12.4, 14.7, 15.3, 16.0, 16.95, 17.9, 20.3, 21.8, 25.2
mix = Mix(END)
put = use(mix)


def squeeze(m, sec):  # 手風琴。少しふるえる、やわらかい音
    t = t_of(sec)
    s = sum(np.sin(2 * np.pi * note(m) * d * k * t) / k ** 1.3 for d in (1.0, 1.004) for k in (1, 2, 3, 4, 5))
    return s * 0.4 * np.minimum(t / 0.04, 1) * np.minimum((sec - t) / 0.08, 1).clip(0) * (1 + 0.12 * np.sin(2 * np.pi * 5.5 * t))


def clink(at, vol, pan=0.0, m=96):
    put(at, metal(0.3, 3100 + 40 * (m - 96)), vol * 0.7, pan, 0.4)
    put(at, bell(m, 0.5), vol, pan, 0.4)


def chatter(at, end, vol, gap=(0.10, 0.26)):
    while at < end:
        voice(at, tuple(int(x) for x in rng.integers(68, 90, int(rng.integers(2, 5)))), vol, rng.uniform(-0.8, 0.8), 0.11)
        at += rng.uniform(*gap)


def waltz(at, end, beat, vol, tune, bright=False):  # ずん、ちゃ、ちゃ
    chords = ((48, (64, 67, 72)), (45, (64, 69, 72)), (53, (65, 69, 72)), (43, (62, 67, 71)))
    k, t0 = 0, at
    while at < end - 0.05:
        root, ch = chords[(k // 6) % 4]
        if k % 3 == 0:
            put(at, pluck(root, 0.6), 0.20 * vol, -0.1, 0.3)
            if bright:
                put(at, thump(0.15, 125, 55, 26), 0.22 * vol)
        else:
            for m in ch:
                put(at, pluck(m, 0.28), 0.045 * vol, 0.25, 0.3)
            if bright:
                put(at, noise(0.06, 3000, 9000) * np.exp(-t_of(0.06) * 60), 0.06 * vol, 0.2)
        at += beat
        k += 1
    at, i = t0, 0
    while at < end - 0.1:
        m, n = tune[i % len(tune)]
        n = min(n * beat, end - at)
        if m:
            put(at, squeeze(m, n * 0.95), 0.085 * vol, 0.0, 0.45)
            put(at, box(m + 12, 0.8), 0.035 * vol, -0.3, 0.5)
            if bright:
                put(at, brass(m, n * 0.9, 1.0), 0.07 * vol, 0.1, 0.4)
        at += n
        i += 1


CALM = ((76, 2), (79, 1), (84, 2), (83, 1), (81, 2), (79, 1), (76, 3), (77, 2), (81, 1), (84, 2), (81, 1), (79, 3), (74, 3))
GAY = ((84, 1), (83, 1), (84, 1), (88, 2), (84, 1), (81, 1), (83, 1), (84, 1), (81, 3), (77, 1), (79, 1), (81, 1), (84, 2), (81, 1), (79, 1), (83, 1), (86, 1), (84, 3))

# 扉があいて、話し声が広がる
put(0.05, wood(420, 0.14), 0.16)
for m in (88, 93):
    put(0.12, bell(m, 1.0), 0.10, 0.1, 0.5)
waltz(0.2, TREAT, 0.31, 0.95, CALM)
chatter(0.1, SIT, 0.030)
chatter(SIT, TREAT - 0.1, 0.012, (0.35, 0.8))
for i in range(20):                                        # 食器
    clink(rng.uniform(0.3, TREAT - 0.3), 0.020, rng.uniform(-0.7, 0.7), int(rng.integers(92, 104)))
for i in range(14):                                        # 皿洗いの泡
    put(rng.uniform(0.3, TREAT), slide(int(rng.integers(76, 88)), int(rng.integers(90, 98)), 0.06), 0.022, -0.7, 0.3)
voice(0.9, (84, 88, 91, 88), 0.14, 0.05, 0.11)
steps(0.5, SIT, 0.17, 0.10)
put(SIT, slide(64, 76, 0.2), 0.09, 0, 0.3)
put(SIT + 0.32, thump(0.14, 200, 90), 0.24)
for a in (ASK, ASK_2):
    put(a, slide(79, 86, 0.10), 0.08, 0, 0.2)
click(ORDER)
for i in range(3):
    put(ORDER + 0.06 + i * 0.06, bell(93 + i * 2, 0.4), 0.07, 0.6, 0.3)
steps(ORDER + 0.25, SERVE - 0.1, 0.11, 0.10)
clink(SERVE, 0.10, 0.0, 91)
put(SERVE, thump(0.12, 220, 110), 0.20)
voice(SERVE + 0.1, (86, 91), 0.11, 0, 0.10)
for i in range(6):                                         # もぐもぐ
    put(SERVE + 0.55 + i * 0.62, noise(0.05, 300, 1400) * np.exp(-t_of(0.05) * 50), 0.12, -0.2, 0.1)
# 話
voice(TALK_1 + 0.05, (79, 83, 81, 79, 83, 86), 0.13, 0.3, 0.12)
voice(TALK_2 + 0.05, (81, 79, 83, 81, 84, 83, 86), 0.13, 0.3, 0.12)
voice(TALK_2 + 0.4, (91, 95), 0.08, 0.1, 0.10)
voice(TALK_3 + 0.15, (78, 82, 85, 82, 87), 0.13, 0.2, 0.11)
put(TALK_3 + 0.4, slide(70, 88, 0.16), 0.08, -0.2, 0.3)
chatter(TALK_3 + 1.0, TALK_3 + 1.8, 0.035, (0.08, 0.16))
voice(TALK_4 + 0.1, (90, 88, 86, 85, 83), 0.12, 0.1, 0.16)
# 選んで、押す
put(PICK_2, slide(76, 81, 0.07), 0.08)
click(TREAT)
for i in range(12):
    put(TREAT + 0.06 + i * 0.04, bell((91, 93, 95, 96)[i % 4], 0.35), 0.06, 0.6 - 0.05 * i, 0.3)
# しんとする → わっと沸く
clink(TREAT + 0.45, 0.06, -0.5, 88)                        # 誰かがスプーンを落とす
put(GLAD - 0.35, swell(0.35, 300, 4000), 0.16)
put(GLAD, thump(0.5, 150, 50, 12), 0.45, 0, 0.3)
for m in (60, 64, 67, 72, 76):
    put(GLAD, brass(m, 0.7, 1.2), 0.08, 0, 0.5)
cheer(GLAD + 0.02, 0.080, 36)
cheer(GLAD + 0.9, 0.050, 22)
claps(GLAD + 0.3, 2.0, 0.12)
voice(GLAD + 0.7, (84, 88, 93), 0.15, 0.05, 0.11)
waltz(COOK - 0.02, END, 0.20, 1.05, GAY, True)
for i in range(11):                                        # 料理が飛んで、着く
    b = COOK + 0.13 * i
    put(b, slide(66 + i, 84 + i, 0.5), 0.045, -0.4 + 0.08 * i, 0.4)
    put(b, whoosh(0.3, 500, 4500), 0.09, -0.4 + 0.08 * i, 0.3)
    clink(b + 0.72, 0.085, -0.5 + 0.1 * i, 84 + i)
    put(b + 0.72, thump(0.1, 230, 120), 0.14, -0.5 + 0.1 * i)
# 乾杯
voice(TOAST - 0.3, (84, 88, 91, 91), 0.16, 0, 0.12)
for i in range(9):
    clink(TOAST + 0.02 * i, 0.10, -0.8 + 0.2 * i, 88 + (i * 5) % 12)
put(TOAST, thump(0.4, 150, 55, 14), 0.35, 0, 0.3)
cheer(TOAST + 0.08, 0.075, 34)
cheer(TOAST + 1.0, 0.040, 18)
claps(TOAST + 0.3, 1.6, 0.10)
chatter(EAT - 0.3, END, 0.030)
for i in range(22):
    clink(rng.uniform(EAT, END - 0.4), 0.030, rng.uniform(-0.7, 0.7), int(rng.integers(88, 102)))
finish(mix, sys.argv[1], [(0, 0.3), (0.5, 1.0), (TREAT, 1.0), (TREAT + 0.4, 0.8), (GLAD - 0.1, 0.9), (GLAD, 1.0), (SHUT, 0.95), (END - 0.05, 0.0), (END, 0.0)],
       [("入る", 0.5, 2.8), ("話", 6, 14), ("しんとする", 16.3, 16.8), ("沸く", 16.95, 18), ("料理", 18, 20), ("乾杯", 20.3, 21.5), ("食べる", 22, 25)])
