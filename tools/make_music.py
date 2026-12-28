"""BGMを作る。1つのメロディーを、場面ごとに楽器・速さ・伴奏を変えて鳴らす。
使い方: python3 tools/make_music.py 出力先   （mido, fluidsynth, FluidR3_GM.sf2, ffmpeg が要る）
音色は FluidR3 GM（Frank Wen、MITライセンス）。"""
import random, subprocess, sys
from pathlib import Path
import mido

FONT = "/usr/share/sounds/sf2/FluidR3_GM.sf2"
TICKS = 480
NAMES = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "A": 9, "Bb": 10, "B": 11}


def pitch(name):
    return NAMES[name[:-1]] + 12 * (int(name[-1]) + 1)


# メロディー。1行が1小節で「音:拍」。- は休み
TUNE = """
D5:1 A4:.5 D5:.5 F5:1 E5:.5 D5:.5
B4:1 D5:.5 B4:.5 G4:1 A4:.5 B4:.5
D5:1 A4:.5 D5:.5 F5:1 G5:.5 F5:.5
E5:1.5 C5:.5 E5:1 G5:1
A5:1 F5:.5 D5:.5 F5:1 E5:.5 D5:.5
B4:1 D5:.5 G5:.5 F5:.5 E5:.5 D5:.5 B4:.5
C5:.5 B4:.5 A4:.5 C5:.5 E5:1 C#5:1
D5:2 -:2
A5:1.5 G5:.5 F5:1 C5:1
G5:1.5 F5:.5 E5:1 C5:1
F5:1 D5:.5 Bb4:.5 D5:1 G5:1
A5:2 F5:1 D5:1
D5:.5 F5:.5 Bb5:1 A5:.5 G5:.5 F5:1
E5:.5 G5:.5 C6:1 Bb5:.5 A5:.5 G5:1
A5:1 G5:.5 E5:.5 C#5:1 E5:1
A4:.5 B4:.5 C#5:.5 D5:.5 E5:1 G5:1
""".strip().split("\n")

DM, G, C, AM, A, F, GM, BB = (2, 5, 9), (7, 11, 2), (0, 4, 7), (9, 0, 4), (9, 1, 4), (5, 9, 0), (7, 10, 2), (10, 2, 5)
# 半小節ごとの和音
CHORDS = [DM, DM, G, G, DM, DM, C, C, DM, DM, G, G, AM, A, DM, DM,
          F, F, C, C, GM, GM, DM, DM, BB, BB, C, C, A, A, A, A]
KICK, RIM, SNARE, CLAP, HAT, TOM_L, TOM_M, TOM_H, CRASH, OPEN, TAMB, CONGA_H, CONGA_L, SHAKE = 36, 37, 38, 39, 42, 41, 45, 48, 49, 46, 54, 63, 64, 70


class Song:
    def __init__(self, bpm, bars, swing=0.0):
        self.bpm, self.bars, self.swing = bpm, bars, swing
        self.notes, self.sets, self.used = [], [], 0
        self.random = random.Random(7)

    def part(self, program, volume, pan=64, reverb=40):
        channel = self.used + (1 if self.used >= 9 else 0)
        self.used += 1
        self.sets.append((channel, program, volume, pan, reverb))
        return channel

    def drums(self, volume, reverb=30):
        self.sets.append((9, 0, volume, 64, reverb))
        return 9

    def add(self, channel, beat, length, note, loud):
        half = beat * 2 % 2
        if abs(half - 1) < 0.01: # 裏拍を少し遅らせて、はずませる
            beat += self.swing
        beat = max(0, beat + self.random.uniform(-.008, .008))
        loud = int(max(1, min(127, loud + self.random.randint(-6, 6))))
        self.notes.append((beat, length, channel, note, loud))

    def save(self, path):
        midi = mido.MidiFile(ticks_per_beat=TICKS)
        track = mido.MidiTrack()
        midi.tracks.append(track)
        track.append(mido.MetaMessage("set_tempo", tempo=mido.bpm2tempo(self.bpm)))
        for ch, program, volume, pan, reverb in self.sets:
            if ch != 9:
                track.append(mido.Message("program_change", channel=ch, program=program))
            for control, value in ((7, volume), (10, pan), (91, reverb)):
                track.append(mido.Message("control_change", channel=ch, control=control, value=value))
        events = []
        for beat, length, ch, note, loud in self.notes:
            events.append((round(beat * TICKS), 1, mido.Message("note_on", channel=ch, note=note, velocity=loud)))
            events.append((round((beat + length) * TICKS), 0, mido.Message("note_off", channel=ch, note=note)))
        now = 0
        for at, _, message in sorted(events, key=lambda e: (e[0], e[1])):
            track.append(message.copy(time=at - now))
            now = at
        midi.save(path)


def melody(bars):
    for bar in bars:
        beat = 0.0
        for word in TUNE[bar].split():
            name, length = word.split(":")
            if name != "-":
                yield bar * 4 + beat, float(length), pitch(name)
            beat += float(length)


def chord_at(beat):
    return CHORDS[int(beat // 2) % len(CHORDS)]


def near(tone, low):
    """和音の音 tone を、low 以上の一番低い高さに置く"""
    return low + (tone - low) % 12


def under(note, beat):
    """メロディーの下でハモる音（和音の中で、3半音以上下の一番近い音）"""
    chord = chord_at(beat)
    n = note - 3
    while n % 12 not in chord:
        n -= 1
    return n


def market():
    """夜市。のんびり、でもにぎやかな楽隊"""
    s = Song(118, 16, swing=.09)
    lead, clar = s.part(21, 100, 58), s.part(71, 78, 84)
    tuba, guitar, bells, d = s.part(58, 92, 60, 25), s.part(24, 92, 40), s.part(9, 60, 90, 60), s.drums(84)
    for beat, length, note in melody(range(16)):
        s.add(lead, beat, length * .88, note, 92)
        if beat >= 16:
            s.add(clar, beat, length * .85, under(note, beat), 76)
        if 32 <= beat < 48:
            s.add(bells, beat, length, note + 12, 62)
    for half in range(32):
        b, chord = half * 2, CHORDS[half]
        root = near(chord[0], 36)
        s.add(tuba, b, .7, root if half % 2 == 0 else near(chord[2], 34), 92)
        for off in (1,):
            for tone in chord:
                s.add(guitar, b + off, .3, near(tone, 57), 80)
        s.add(guitar, b + 1.5, .2, near(chord[1], 57), 58)
    for bar in range(16):
        b = bar * 4
        for i in range(8):
            s.add(d, b + i / 2, .1, TAMB, 66 if i % 2 else 44)
        for at, note, loud in ((0, CONGA_L, 88), (1, CLAP, 60), (1.5, CONGA_H, 66), (2, CONGA_L, 78), (2.5, CONGA_H, 58), (3, CLAP, 68), (3.5, CONGA_H, 74)):
            s.add(d, b + at, .1, note, loud)
    for i in range(4):
        s.add(d, 62 + i * .5, .1, TOM_M if i < 2 else TOM_H, 76 + i * 6)
    return s


def explore():
    """探索。メロディーは間を空けて控えめに、伴奏が前へ前へと転がる"""
    s = Song(126, 16)
    lead, echo = s.part(73, 88, 56, 80), s.part(11, 62, 92, 90)
    marimba, harp, bass, pad, d = s.part(12, 92, 40, 45), s.part(46, 72, 88, 70), s.part(32, 104, 64, 20), s.part(48, 52, 64, 80), s.drums(74)
    for beat, length, note in melody(list(range(0, 4)) + list(range(8, 12)) + [14, 15]):
        s.add(lead, beat, length * .95, note, 80)
    for beat, length, note in melody(range(4, 8)): # 2回目は、別の楽器が応える
        s.add(echo, beat, length, note, 74)
    shape = [0, 1, 2, 1, 3, 2, 1, 2]
    for half in range(32):
        b, chord = half * 2, CHORDS[half]
        tones = [near(chord[0], 57), near(chord[1], 57), near(chord[2], 57)]
        tones.sort()
        tones.append(tones[0] + 12)
        for i in range(4):
            s.add(marimba, b + i / 2, .4, tones[shape[i + 4 * (half % 2)]], 84 if i % 2 == 0 else 66)
        if half >= 16:
            for i in range(4):
                s.add(harp, b + i / 2 + .25, .4, tones[shape[7 - i]] + 12, 52)
        root = near(chord[0], 33)
        s.add(bass, b, .7, root, 98)
        s.add(bass, b + .75, .2, root, 72)
        s.add(bass, b + 1.5, .4, near(chord[2], 35), 84)
        if half % 2 == 0 or CHORDS[half] != CHORDS[half - 1]:
            for tone in chord:
                s.add(pad, b, 3.9 if half % 2 == 0 and CHORDS[half + 1] == chord else 1.9, near(tone, 55), 58)
    for bar in range(16):
        b = bar * 4
        for i in range(16):
            s.add(d, b + i / 4, .1, SHAKE, 62 if i % 4 == 2 else 34)
        for at, note, loud in ((0, KICK, 78), (1, RIM, 58), (1.75, CONGA_L, 60), (2.5, KICK, 68), (3, RIM, 62), (3.5, CONGA_H, 66)):
            s.add(d, b + at, .1, note, loud)
        if bar % 4 == 3:
            for i in range(4):
                s.add(d, b + 3 + i / 4, .1, CONGA_H if i % 2 else CONGA_L, 64 + i * 6)
    return s


def battle():
    """試合。同じメロディーを金管で、低い弦と太鼓が押す"""
    s = Song(160, 20)
    brass, trumpet = s.part(61, 104, 60, 45), s.part(56, 80, 78, 45)
    cello, high, bass, choir, timp, d = s.part(48, 108, 44, 30), s.part(48, 74, 90, 50), s.part(34, 98, 64, 10), s.part(52, 66, 64, 80), s.part(47, 100, 64, 40), s.drums(104)
    start = 16 # 4小節の前奏
    for beat, length, note in melody(range(16)):
        s.add(brass, start + beat, length * .9, note - 12 if beat < 32 else note, 104)
        if beat < 32:
            s.add(trumpet, start + beat, length * .85, note, 84)
        else:
            s.add(trumpet, start + beat, length * .85, under(note, beat), 88)
    for half in range(-8, 32):
        b = start + half * 2
        chord = CHORDS[half] if half >= 0 else (DM if half < -2 else A)
        root = near(chord[0], 38)
        for i in range(8): # 16分の刻み
            jump = {3: 12, 6: (chord[2] - chord[0]) % 12}.get(i, 0)
            s.add(cello, b + i / 4, .2, root + jump, 104 if i in (0, 3, 6) else 76)
        for i in range(4):
            s.add(bass, b + i / 2, .4, root - 12 if root >= 40 else root, 98 if i == 0 else 82)
        if half >= 16:
            for tone in chord:
                s.add(choir, b, 1.95, near(tone, 57), 72)
        if half >= 0:
            for i in (1, 3):
                for tone in chord:
                    s.add(high, b + i / 2, .25, near(tone, 67), 74)
    for bar in range(20):
        b = bar * 4
        if bar < 4:
            for at in (0, .75, 1.5, 2.5, 3.25):
                s.add(d, b + at, .1, TOM_L, 92 + bar * 5)
            s.add(timp, b, 1, 38, 100)
            if bar == 3:
                for i in range(8):
                    s.add(d, b + 2 + i / 4, .1, SNARE, 60 + i * 7)
            continue
        for at in (0, .75, 2, 2.75):
            s.add(d, b + at, .1, KICK, 110)
        for at in (1, 3):
            s.add(d, b + at, .1, SNARE, 108)
        for i in range(8):
            s.add(d, b + i / 2, .1, HAT if i != 7 else OPEN, 80 if i % 2 == 0 else 60)
        if bar % 4 == 0:
            s.add(d, b, 1, CRASH, 100)
            s.add(timp, b, 1, 38 if bar != 12 else 41, 104)
        if bar % 4 == 3:
            for i, tom in enumerate((TOM_H, TOM_H, TOM_M, TOM_M, TOM_L, TOM_L)):
                s.add(d, b + 2.5 + i / 4, .1, tom, 88 + i * 4)
    return s


SONGS = {"market": market, "explore": explore, "battle": battle}


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    for name, make in SONGS.items():
        song = make()
        mid, raw = out / (name + ".mid"), out / (name + "_raw.wav")
        song.save(mid)
        subprocess.run(["fluidsynth", "-ni", "-g", "0.5", "-r", "44100", "-F", str(raw), FONT, str(mid)], check=True, capture_output=True)
        print(name, "%.2f秒" % (song.bars * 4 * 60 / song.bpm))


if __name__ == "__main__":
    main()
