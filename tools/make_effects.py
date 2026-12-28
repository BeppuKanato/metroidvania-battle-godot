"""効果音を作る。曲（make_music.py）と同じ音階にそろえて、重なっても濁らないようにする。
役割は3つ。hit=手応え、tell=知らせ、prize=ごほうび。

聞いただけで意味が伝わるように、決まりを守る。
- 良いことは音が上がり、悪いことは下がる
- 同じ物には、いつも同じ楽器。宝=鐘と鉄琴、時間=木の音、イベント=角笛、危険=半音でぶつかる高い弦
- 重い武器ほど、低くて長い
- 大きな手柄ほど、曲のメロディーが長く続く
使い方: python3 tools/make_effects.py 出力先"""
import subprocess, sys, tempfile, wave
from pathlib import Path
import numpy as np
import make_music as music

RATE = 44100
noise = np.random.default_rng(3)
GLOCK, CELESTA, BOX, BELL, TIMPANI, HARP, TAIKO, WOOD, HORN, TRUMPET, BRASS, STRINGS, PIZZ, MARIMBA, TOM = 9, 8, 10, 14, 47, 46, 116, 115, 60, 56, 61, 48, 45, 12, 117
DRUMS = -1


# ---- 計算で作る音 ----

def time(sec): return np.arange(int(RATE * sec)) / RATE
def sweep(sec, a, b): return np.sin(2 * np.pi * np.cumsum(np.geomspace(a, b, int(RATE * sec))) / RATE)
def fade(x, speed): return x * np.exp(-np.arange(len(x)) / RATE * speed)
def swell(x): return x * np.sin(np.pi * np.linspace(0, 1, len(x))) ** 2


def hiss(sec, low, high):
    """低い方と高い方を削った雑音"""
    n = int(RATE * sec)
    f = np.fft.rfft(noise.uniform(-1, 1, n))
    q = np.fft.rfftfreq(n, 1 / RATE)
    f *= (1 / (1 + (low / np.maximum(q, 1)) ** 4)) * (1 / (1 + (q / high) ** 4))
    x = np.fft.irfft(f, n)
    return x / np.abs(x).max()


def metal(sec, base, speed):
    """刃の鳴り。整数倍でない音を重ねる"""
    t = time(sec)
    return sum(np.sin(2 * np.pi * base * m * t) * v * np.exp(-t * speed * m ** .5) for m, v in ((1, 1), (2.76, .6), (5.4, .35), (8.9, .2)))


def mix(*layers):
    """[(始まる秒, 大きさ, 音)] を重ねる"""
    size = max(int(at * RATE) + len(x) for at, _, x in layers)
    out = np.zeros(size)
    for at, loud, x in layers:
        i = int(at * RATE)
        out[i:i + len(x)] += x * loud
    return out


def play(sec, *notes, reverb=50):
    """楽器の音。[(始まる秒, 長さ, 楽器, "音" か番号, 強さ)]"""
    song = music.Song(120, 1)
    song.random.uniform = lambda a, b: 0.0
    song.random.randint = lambda a, b: 0
    parts = {}
    for at, length, program, note, loud in notes:
        if program not in parts:
            parts[program] = song.drums(110, reverb) if program == DRUMS else song.part(program, 110, 64, reverb)
        song.notes.append((at * 2, length * 2, parts[program], music.pitch(note) if isinstance(note, str) else note, loud))
    with tempfile.TemporaryDirectory() as folder:
        mid, wav = Path(folder) / "a.mid", Path(folder) / "a.wav"
        song.save(mid)
        subprocess.run(["fluidsynth", "-ni", "-g", "0.6", "-r", str(RATE), "-F", str(wav), music.FONT, str(mid)], check=True, capture_output=True)
        with wave.open(str(wav)) as w:
            x = np.frombuffer(w.readframes(-1), "<i2").reshape(-1, 2).mean(1) / 32768
    x = np.pad(x, (0, max(0, int(sec * RATE) - len(x))))[:int(sec * RATE)]
    return x / max(1e-6, np.abs(x).max())


def run(names, gap, program, loud=95, start=0.0, length=.5):
    return [(start + i * gap, length, program, n, loud) for i, n in enumerate(names.split())]


# ---- 手応え。武器の重さが、音の高さと長さで分かる ----

def hit():
    yield "sword", "剣が当たる", .75, mix((0, .5, swell(hiss(.09, 1500, 9000))), (.05, .7, metal(.28, 1480, 22)), (.05, .8, fade(hiss(.1, 400, 5000), 45)))
    yield "sword_big", "剣の3振り目", .9, mix((0, .5, swell(hiss(.16, 700, 6000))), (.1, .8, metal(.5, 880, 12)), (.1, 1.0, fade(sweep(.3, 260, 55), 13)), (.1, .8, fade(hiss(.2, 200, 4000), 25)))
    yield "mallet", "槌が当たる", 1.0, mix((0, 1.0, fade(sweep(.6, 150, 32), 8)), (0, .7, fade(hiss(.35, 60, 1400), 14)), (0, .8, play(.9, (0, .6, TAIKO, "D3", 127), reverb=30)), (.12, .25, fade(hiss(.4, 900, 5000), 11)))
    yield "arrow", "矢が刺さる", .65, mix((0, .5, fade(sweep(.07, 900, 300), 40)), (.02, .45, swell(hiss(.12, 2500, 10000))), (.13, 1.0, fade(sweep(.12, 420, 130), 32)), (.13, .5, fade(hiss(.06, 800, 6000), 70)))
    yield "hurt", "自分が当てられた", .85, mix((0, 1.0, fade(sweep(.28, 190, 62), 12)), (0, .55, fade(hiss(.22, 80, 700), 16)), (.02, .3, play(.5, (0, .2, PIZZ, "D3", 110), (0, .2, PIZZ, "Eb3".replace("Eb", "D#"), 110), reverb=10)))
    yield "beat", "相手を倒した", 1.0, mix((0, .9, fade(sweep(.5, 200, 38), 8)), (0, .5, fade(hiss(.5, 150, 5000), 9)), (.05, .75, play(1.5, (0, .5, BRASS, "D4", 120), (0, .5, BRASS, "A4", 120), (0, .5, BRASS, "D5", 120), (0, .8, TIMPANI, "D2", 120), (.1, .8, GLOCK, "D6", 90))))
    yield "foot", "足音", .22, mix((0, .7, fade(hiss(.06, 200, 1800), 70)), (.21, .55, fade(hiss(.06, 260, 2200), 75)), (.42, .7, fade(hiss(.06, 200, 1800), 70)), (.63, .55, fade(hiss(.06, 260, 2200), 75)))


# ---- 知らせ。画面を見なくても、何が起きたか分かる ----

def tell():
    yield "treasure_on", "宝がどこかに現れた", .7, play(2.4, (0, 1.5, BELL, "D5", 100), (.22, 1.6, BELL, "A5", 90), (.22, 1.4, CELESTA, "D6", 80), reverb=110)
    yield "treasure_near", "宝が近い", .35, play(1.0, *run("A5 D6 E6", .07, BOX, 80), reverb=100)
    yield "treasure_lost", "宝を取られた", .7, play(1.2, *run("A4 F4 D4", .11, MARIMBA, 110, length=.2), (.33, .5, TIMPANI, "D2", 100))
    yield "event", "10秒後にイベント", .8, play(2.2, *[(i * .06, .1, TAIKO, "D3", 50 + i * 8) for i in range(9)], (.56, .9, HORN, "D4", 115), (.56, .9, HORN, "A4", 115), (.86, .8, HORN, "D5", 120))
    yield "low_time", "残り30秒", .75, play(1.9, *[(i * .28, .1, WOOD, "D5" if i % 2 else "A5", 120) for i in range(5)], *[(i * .28, .2, TAIKO, "D3", 90 + i * 8) for i in range(5)])
    ticks = [(i * .4, .1, WOOD, "D5", 95 + i * 4) for i in range(3)]
    yield "count", "残り3、2、1、開始", .7, play(2.3, *ticks, *[(i * .4, .2, PIZZ, "D4", 100) for i in range(3)], (1.2, .8, TRUMPET, "D5", 120), (1.2, .8, TRUMPET, "A5", 110), (1.2, .5, TAIKO, "D3", 127))
    yield "danger", "敵の大技が来る", .7, mix((0, .5, play(.8, (0, .15, STRINGS, "D6", 120), (.09, .4, STRINGS, "D#6", 127), reverb=20)), (0, .45, fade(sweep(.35, 700, 1500), 6)))


# ---- ごほうび。曲のメロディーの頭を使う。大きな手柄ほど、長く続く ----

def prize():
    scale = "D5 F5 G5 A5 C6 D6 F6 G6".split()
    coins = []
    for i, n in enumerate(scale): # 続けて拾うと、音が上がっていく
        coins += [(i * .13, .2, GLOCK, n, 85), (i * .13, .1, PIZZ, n, 60)]
    yield "coin", "コインを続けて拾う（だんだん上がる）", .5, play(1.7, *coins, reverb=30)
    yield "power", "かけらで能力が上がる", .65, play(1.3, *run("D5 A5 D6 F6", .06, CELESTA, 100), *run("D4 A4 D5", .06, HARP, 100), reverb=80)
    first = [(0, .18, "D5"), (.16, .1, "A4"), (.25, .1, "D5"), (.34, .75, "F5")]
    yield "treasure1", "宝を取った（1個目）", .8, play(1.8, *[(a, l, GLOCK, n, 105) for a, l, n in first], *[(a, l, HARP, n, 105) for a, l, n in first], (.34, .8, STRINGS, "D4", 80), (.34, .8, STRINGS, "A4", 80))
    big = first[:3] + [(.34, .16, "F5"), (.5, .14, "G5"), (.64, 1.0, "A5")]
    yield "treasure3", "宝を取った（3個目からは豪華）", .95, play(2.4, *[(a, l, TRUMPET, n, 112) for a, l, n in big], *[(a, l, GLOCK, n, 100) for a, l, n in big], *[(.64, 1.0, BRASS, n, 95) for n in ("D4", "A4", "D5", "F5")], (.64, 1.0, TIMPANI, "D2", 115), (.64, .5, DRUMS, 49, 95))
    grand = big[:5] + [(.64, .3, "A5"), (.94, .15, "G5"), (1.09, .15, "A5"), (1.24, 1.5, "D6")]
    yield "deed", "お題を達成した", 1.0, play(3.6, *[(a, l, TRUMPET, n, 116) for a, l, n in grand], *[(a, l, HORN, n, 105) for a, l, n in grand], *[(1.24, 1.5, BRASS, n, 105) for n in ("D4", "F#4", "A4", "D5")], *[(1.24 + i * .06, 1, CELESTA, n, 90) for i, n in enumerate(("D6", "F#6", "A6", "D7"))], *[(1.0 + i * .06, .1, TIMPANI, "D2", 70 + i * 12) for i in range(4)], (1.24, 1.0, TIMPANI, "D2", 127), (1.24, 1.0, DRUMS, 49, 115))


GROUPS = {"手応え": hit, "知らせ": tell, "ごほうび": prize}


def save(path, x, loud=.85):
    x = x / np.abs(x).max() * loud
    ramp = min(400, len(x) // 4)
    x[-ramp:] *= np.linspace(1, 0, ramp)
    with wave.open(str(path), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes((x * 32767).astype("<i2").tobytes())


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    for title, group in GROUPS.items():
        for name, about, loud, x in group():
            save(out / (name + ".wav"), x, loud)
            print(title, name, about, "%.2f秒" % (len(x) / RATE), sep="\t")


if __name__ == "__main__":
    main()
