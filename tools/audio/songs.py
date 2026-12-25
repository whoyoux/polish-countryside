"""Muzyka do gry: melodie, akordy i aranzacje. Wszystkie sa napisane na potrzeby gry, zadna nie cytuje znanej piosenki.

Zapis melodii: "E5/.75 r/1", czyli nuta i czas w uderzeniach, r to pauza, a | tylko oddziela takty.
Uruchamianie: patrz build.py."""
import numpy as np

import synth as s

CHORDS = {"": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "maj7": (0, 4, 7, 11), "m7": (0, 3, 7, 10)}


def parse(text):
    """Melodia -> [(poczatek, dlugosc, nuta albo None)]."""
    out, at = [], 0.0
    for token in text.replace("|", " ").split():
        name, beats = token.split("/")
        out.append((at, float(beats), None if name == "r" else s.midi(name)))
        at += float(beats)
    return out


def length(text):
    return sum(float(token.split("/")[1]) for token in text.replace("|", " ").split())


def chord(name, bottom):
    """Nuty akordu ulozone nad nuta `bottom`, zeby sasiednie akordy lezaly blisko siebie."""
    root = name[:2] if name[1:2] in ("#", "b") else name[:1]
    base = s.midi(root + "2")
    return sorted(bottom + (base + step - bottom) % 12 for step in CHORDS[name[len(root):]])


def bass_of(name, bottom=28):
    root = name[:2] if name[1:2] in ("#", "b") else name[:1]
    return bottom + (s.midi(root + "2") - bottom) % 12


class Song:
    """Sciezki trafiaja na osobne szyny, a kazda szyna ma swoje efekty. Koncowka zawija sie na poczatek petli."""

    def __init__(self, bpm, beats, loop=True, tail=3.0, swing=0.0):
        self.beat = 60.0 / bpm
        self.total = int(beats * self.beat * s.SR)
        self.tail = int(tail * s.SR)
        self.loop = loop
        self.swing = swing
        self.buses = {}

    def add(self, bus, sound, beat, gain=1.0, pan=0.0):
        buffer = self.buses.setdefault(bus, np.zeros((self.total + self.tail, 2)))
        if self.swing and abs(beat % 1.0 - 0.5) < 0.01:
            beat += self.swing
        start = int(beat * self.beat * s.SR)
        sound = s.stereo(sound, pan)[: max(0, len(buffer) - start)]
        buffer[start: start + len(sound)] += sound * gain

    def play(self, bus, instrument, text, at, gain=1.0, pan=0.0, up=0, legato=0.95):
        for start, beats, note in parse(text):
            if note is not None:
                # Drobne roznice w sile, jak pod zywa reka.
                touch = gain * (1.06 if start % 1.0 == 0 else 0.94) * s.rng.uniform(0.95, 1.05)
                self.add(bus, instrument(note + up, beats * self.beat * legato), at + start, touch, pan)

    def hit(self, sound, beats, gain=1.0, pan=0.0):
        for beat in beats:
            self.add("drums", sound, beat, gain * s.rng.uniform(0.92, 1.0), pan)

    def mix(self, effects=None, pump=()):
        out = np.zeros((self.total + self.tail, 2))
        duck = np.ones(len(out))
        for beat in pump:
            start = int(beat * self.beat * s.SR)
            part = s.times(min(0.22, self.beat))[: len(out) - start]
            duck[start: start + len(part)] = np.minimum(duck[start: start + len(part)], 0.55 + 0.45 * part / part[-1])
        for name, buffer in self.buses.items():
            wet = (effects or {}).get(name, lambda x: x)(buffer)[: len(out)]
            out[: len(wet)] += wet * (duck[: len(wet), None] if name not in ("drums", "lead") else 1.0)
        if self.loop:
            out[: self.tail] += out[self.total: self.total + self.tail]
            out = out[: self.total]
        return s.high(out, 30)


# --- 1. Menu: disco polo ------------------------------------------------------------------

HOOK = """E5/.75 E5/.75 D5/.5 C5/.5 D5/.5 E5/1 | F5/.75 F5/.75 E5/.5 D5/.5 C5/.5 A4/1 |
G4/.75 C5/.75 E5/.5 G5/1 E5/1 | D5/.75 D5/.75 E5/.5 D5/.5 C5/.5 B4/1 |
E5/.75 E5/.75 D5/.5 C5/.5 D5/.5 E5/1 | F5/.75 F5/.75 G5/.5 A5/1 F5/1 |
G5/.75 E5/.75 C5/.5 D5/.5 E5/.5 C5/1 | B4/.5 C5/.5 D5/.5 E5/.5 B4/1 G#4/1"""
HOOK_CHORDS = "Am F C G Am F C E".split()
VERSE = """A4/.5 A4/.5 C5/.5 B4/.5 A4/1 E4/1 | A4/.5 A4/.5 C5/.5 D5/.5 E5/2 |
F5/.5 E5/.5 D5/.5 C5/.5 A4/1 C5/1 | A4/.5 C5/.5 D5/.5 C5/.5 A4/2 |
G4/.5 G4/.5 E5/.5 D5/.5 C5/1 G4/1 | C5/.5 D5/.5 E5/.5 D5/.5 C5/2 |
B4/.5 B4/.5 D5/.5 C5/.5 B4/1 G4/1 | G#4/.5 A4/.5 B4/.5 C5/.5 B4/1 r/1"""
VERSE_CHORDS = "Am Am F F C C G E".split()
RISE = "D5/1.5 E5/.5 F5/2 | E5/1.5 D5/.5 C5/2 | F5/1.5 G5/.5 A5/2 | E5/1 D5/1 C5/1 B4/1"
RISE_CHORDS = "Dm Am F E".split()


def disco_polo():
    parts = [("intro", 4, HOOK_CHORDS[:4], 0), ("hook", 8, HOOK_CHORDS, 0), ("verse", 8, VERSE_CHORDS, 0), ("rise", 4, RISE_CHORDS, 0),
        ("hook", 8, HOOK_CHORDS, 0), ("hook+", 8, HOOK_CHORDS, 2), ("break", 4, "Am F G E".split(), 0)]
    song = Song(128, 4 * sum(part[1] for part in parts))
    kick, clap, hat, open_hat, crash = s.kick(), s.clap(), s.hat(), s.hat(True), s.crash()
    pump, bar = [], 0
    for name, bars, chords, up in parts:
        for i, chord_name in enumerate(chords):
            at = (bar + i) * 4.0
            full = name.startswith("hook")
            build = name == "rise" and i >= 2
            if not (name == "break" and i == 3):
                song.hit(kick, [at + b for b in range(4)])
                pump += [at + b for b in range(4)]
            if name != "break":
                song.hit(clap, [at + 1, at + 3], 0.9)
                song.hit(open_hat, [at + b + 0.5 for b in range(4)], 0.8, 0.2)
            song.hit(hat, [at + b * 0.25 for b in range(16) if b % 4 != 2], 0.5, -0.3)
            if build:
                song.hit(s.snare(), [at + b * 0.5 for b in range(8)] if i == 2 else [at + b * 0.25 for b in range(16)], 0.45)
            if i == bars - 1 and name != "rise":
                for k, note in enumerate((50, 50, 45, 45, 41, 41)):
                    song.add("drums", s.tom(note), at + 2.5 + k * 0.25, 0.7, -0.5 + k * 0.2)
            # Bas skacze o oktawe, jak w kazdym klawiszu z autoakompaniamentem.
            low = bass_of(chord_name) + up
            for b in range(8):
                song.add("bass", s.synth_bass(low + (12 if b % 2 else 0), 0.5 * song.beat), at + b * 0.5, 0.95)
            notes = [n + up for n in chord(chord_name, 57)]
            if name != "break":
                for n in notes:
                    song.add("pads", s.strings(n + 12, 4 * song.beat), at, 0.8 if full else 0.55, -0.3 if n == notes[0] else 0.3)
            for b in range(16):
                song.add("arp", s.pluck(notes[(0, 1, 2, 1)[b % 4]] + (12 if b % 8 < 4 else 24), 0.25 * song.beat), at + b * 0.25, 0.3 if full else 0.42, 0.5 if b % 2 else -0.5)
            if full:
                for b in (0.5, 1.5, 2.5, 3.5):
                    for n in notes:
                        song.add("stabs", s.brass(n + 12, 0.22 * song.beat), at + b, 0.5, 0.35)
        at = bar * 4.0
        if name.startswith("hook"):
            song.hit(crash, [at], 0.9)
            song.play("lead", s.lead, HOOK, at, 0.95, 0.0, up)
            song.play("lead", s.accordion, HOOK, at, 0.55, -0.35, up)
        elif name == "verse":
            song.play("lead", s.accordion, VERSE, at, 0.95, 0.1)
        elif name == "rise":
            song.play("lead", s.lead, RISE, at, 0.75)
        elif name == "intro":
            song.hit(crash, [at], 0.7)
            song.play("lead", s.brass, "A4/.5 r/.5 A4/.25 A4/.25 C5/.5 r/2 | A4/.5 r/.5 A4/.25 A4/.25 F4/.5 r/2 | G4/.5 r/.5 G4/.25 G4/.25 C5/.5 r/2 | D5/.5 B4/.5 G4/.5 B4/.5 D5/1 r/1", at, 1.1)
        bar += bars
    return song.mix({
        "lead": lambda x: s.reverb(s.echo(x, song.beat * 0.75, 0.35, 0.22), 1.3, 0.16),
        "pads": lambda x: s.reverb(s.high(x, 250), 1.8, 0.3),
        "arp": lambda x: s.echo(s.high(x, 400), song.beat * 0.75, 0.4, 0.3),
        "stabs": lambda x: s.reverb(x, 0.9, 0.2),
        "drums": lambda x: s.reverb(s.crush(x, 1.3), 0.5, 0.06),
    }, pump)


# --- 2. Radio: polka ----------------------------------------------------------------------

POLKA_A = """F#5/.25 G5/.25 F#5/.25 E5/.25 D5/.5 A4/.5 | D5/.25 E5/.25 F#5/.25 D5/.25 A5/1 | G5/.25 A5/.25 G5/.25 F#5/.25 E5/.5 C#5/.5 | E5/.25 F#5/.25 G5/.25 E5/.25 A5/1 |
A5/.25 B5/.25 A5/.25 G5/.25 E5/.5 C#5/.5 | C#5/.25 D5/.25 E5/.25 F#5/.25 G5/.5 E5/.5 | F#5/.25 E5/.25 D5/.25 C#5/.25 D5/.5 F#5/.5 | D5/.5 F#5/.5 D5/1 |
F#5/.25 G5/.25 F#5/.25 E5/.25 D5/.5 A4/.5 | D5/.25 E5/.25 F#5/.25 D5/.25 A5/1 | B5/.25 A5/.25 G5/.25 F#5/.25 G5/.5 D5/.5 | G5/.25 A5/.25 B5/.25 G5/.25 D6/1 |
C#6/.25 B5/.25 A5/.25 G5/.25 E5/.5 G5/.5 | F#5/.25 E5/.25 D5/.25 C#5/.25 B4/.5 C#5/.5 | D5/.25 F#5/.25 A5/.25 F#5/.25 D5/.5 A4/.5 | D5/1 r/1"""
POLKA_A_CHORDS = "D D A7 A7 A7 A7 D D D D G G A7 A7 D D".split()
POLKA_B = """D5/1 B4/.5 D5/.5 | G5/1.5 F#5/.5 | E5/1 C5/.5 E5/.5 | A5/1.5 G5/.5 | F#5/.5 F#5/.5 E5/.5 D5/.5 | C5/.5 D5/.5 E5/.5 F#5/.5 | G5/1 B4/.5 D5/.5 | G5/2 |
D5/1 B4/.5 D5/.5 | G5/1.5 B5/.5 | A5/1 E5/.5 G5/.5 | E5/1.5 C5/.5 | D5/.5 E5/.5 F#5/.5 A5/.5 | C6/.5 A5/.5 F#5/.5 D5/.5 | G5/.5 D5/.5 B4/.5 D5/.5 | G5/1 r/1"""
POLKA_B_CHORDS = "G G D7 D7 D7 D7 G G G G Am Am D7 D7 G G".split()


def polka():
    parts = [(POLKA_A, POLKA_A_CHORDS, "a"), (POLKA_A, POLKA_A_CHORDS, "a+"), (POLKA_B, POLKA_B_CHORDS, "b"), (POLKA_B, POLKA_B_CHORDS, "b+"), (POLKA_A, POLKA_A_CHORDS, "a+")]
    song = Song(122, 32 * len(parts))
    for p, (tune, chords, name) in enumerate(parts):
        for i, chord_name in enumerate(chords):
            at = p * 32.0 + i * 2.0
            low = bass_of(chord_name, 33)
            for b, note in ((0, low), (1, low - 5 if low >= 38 else low + 7)):
                song.add("bass", s.tuba(note, 0.8 * song.beat), at + b, 1.0)
                for n in chord(chord_name, 57)[:3]:
                    song.add("chords", s.accordion(n, 0.2 * song.beat), at + b + 0.5, 0.42, -0.4)
                song.hit(s.kick(), [at + b], 0.4)
                song.hit(s.snare(), [at + b + 0.5], 0.35, 0.1)
                song.hit(s.hat(), [at + b + 0.25, at + b + 0.75], 0.35, 0.4)
        start = p * 32.0
        song.play("lead", s.accordion if name[0] == "a" else s.clarinet, tune, start, 1.0, 0.1)
        if name.endswith("+"):
            # Drugi glos: tercje nizej, a w trio harmonia pod klarnetem.
            song.play("lead", s.clarinet if name[0] == "a" else s.accordion, tune, start, 0.4, -0.3, -12)
        song.hit(s.crash(), [start], 0.35)
    return song.mix({"lead": lambda x: s.reverb(x, 1.0, 0.2), "chords": lambda x: s.reverb(x, 0.8, 0.15), "drums": lambda x: s.reverb(x, 0.7, 0.12)})


# --- 3. Radio: wolny kawalek ---------------------------------------------------------------

SLOW_A = """A4/1.5 C5/.5 C5/2 | E5/1.5 D5/.5 C5/2 | D5/1 F5/1 D5/1 Bb4/1 | C5/3 r/1 |
A4/1.5 C5/.5 F5/2 | F5/.5 E5/.5 D5/1 A4/2 | Bb4/1 D5/1 F5/1 D5/1 | E5/1 D5/1 C5/2"""
SLOW_A_CHORDS = "F Am Bb C F Dm Bb C".split()
SLOW_B = "D5/1 F5/1 Bb5/2 | G5/1.5 E5/.5 C5/2 | E5/1 G5/1 A5/2 | F5/1.5 E5/.5 D5/2 | D5/1 F5/1 G5/1 F5/1 | E5/1 G5/1 E5/1 C5/1 | F5/4 | r/4"
SLOW_B_CHORDS = "Bb C Am Dm Bb C F C".split()


def slow_dance():
    song = Song(76, 4 * 24)
    parts = [(SLOW_A, SLOW_A_CHORDS, s.sax), (SLOW_B, SLOW_B_CHORDS, s.sax), (SLOW_A, SLOW_A_CHORDS, s.lead)]
    for p, (tune, chords, instrument) in enumerate(parts):
        start = p * 32.0
        for i, chord_name in enumerate(chords):
            at = start + i * 4.0
            notes = chord(chord_name, 53)
            for b, step in enumerate((0, 1, 2, 3, 4, 3, 2, 1)):
                song.add("keys", s.epiano(notes[step % 3] + 12 * (step // 3), 0.9 * song.beat), at + b * 0.5, 0.55, -0.25)
            for n in notes:
                song.add("pads", s.strings(n + 12, 4 * song.beat), at, 0.75, 0.3)
            low = bass_of(chord_name, 29)
            for b, beats, up in ((0, 1.4, 0), (1.5, 0.5, 0), (2, 1.4, 7 if i % 2 else 0), (3.5, 0.5, 12)):
                song.add("bass", s.synth_bass(low + up, beats * song.beat), at + b, 0.7)
            song.hit(s.kick(), [at, at + 1.5, at + 2], 0.6)
            song.hit(s.snare(), [at + 1, at + 3], 0.7)
            song.hit(s.hat(), [at + b * 0.5 for b in range(8)], 0.45, 0.3)
        song.play("lead", instrument, tune, start, 0.9)
        song.hit(s.crash(), [start], 0.5)
    return song.mix({
        "lead": lambda x: s.reverb(s.echo(x, song.beat * 0.75, 0.4, 0.25), 2.2, 0.28),
        "keys": lambda x: s.reverb(x, 1.6, 0.2),
        "pads": lambda x: s.reverb(s.high(x, 220), 2.0, 0.3),
        # Werbel z duzym poglosem, jak w kazdym wolnym kawalku tamtych lat.
        "drums": lambda x: s.reverb(x, 1.3, 0.2),
    })


# --- 4. Poscig ------------------------------------------------------------------------------

CHASE = """E5/.5 D#5/.5 E5/.5 G5/.5 E5/.5 B4/.5 G4/.5 B4/.5 | E5/.5 F#5/.5 G5/.5 F#5/.5 E5/1 B4/1 |
C5/.5 B4/.5 C5/.5 E5/.5 C5/.5 A4/.5 E4/.5 A4/.5 | D#5/.5 C#5/.5 D#5/.5 F#5/.5 B5/1 r/1 |
E5/.5 D#5/.5 E5/.5 G5/.5 B5/.5 G5/.5 E5/.5 G5/.5 | C6/.5 B5/.5 A5/.5 G5/.5 F#5/1 E5/1 |
A5/.5 G5/.5 F#5/.5 E5/.5 D#5/.5 E5/.5 F#5/.5 D#5/.5 | E5/1 B4/.5 E5/.5 E5/1 r/1"""
CHASE_CHORDS = "Em Em Am B7 Em C B7 Em".split()
CHASE_RUN = """B4/.5 C5/.5 C#5/.5 D5/.5 D#5/.5 E5/.5 F5/.5 F#5/.5 | G5/1 r/.5 F#5/.5 G5/1 r/1 | C5/.5 C#5/.5 D5/.5 D#5/.5 E5/.5 F5/.5 F#5/.5 G5/.5 | G#5/1 r/.5 G5/.5 G#5/1 r/1 |
A5/.5 E5/.5 C5/.5 E5/.5 A5/.5 E5/.5 C5/.5 E5/.5 | G5/.5 E5/.5 B4/.5 E5/.5 G5/.5 E5/.5 B4/.5 E5/.5 | F#5/.5 D#5/.5 B4/.5 D#5/.5 A5/.5 F#5/.5 D#5/.5 F#5/.5 | B5/.5 B5/.5 r/.5 B5/.5 B5/1 r/1"""
CHASE_RUN_CHORDS = "Em Em E7 E7 Am Em B7 B7".split()


def chase():
    song = Song(172, 4 * 24)
    for p, (tune, chords, second) in enumerate([(CHASE, CHASE_CHORDS, False), (CHASE_RUN, CHASE_RUN_CHORDS, False), (CHASE, CHASE_CHORDS, True)]):
        start = p * 32.0
        for i, chord_name in enumerate(chords):
            at = start + i * 4.0
            low = bass_of(chord_name, 33)
            for b in range(4):
                song.add("bass", s.tuba(low + (7 if b % 2 and low < 38 else -5 if b % 2 else 0), 0.7 * song.beat), at + b, 1.1)
                for n in chord(chord_name, 57)[:3]:
                    song.add("chords", s.accordion(n, 0.16 * song.beat), at + b + 0.5, 0.4, -0.4)
            song.hit(s.kick(), [at, at + 1, at + 2, at + 3], 0.6)
            song.hit(s.snare(), [at + b + 0.5 for b in range(4)] + [at + 3.75], 0.5)
            song.hit(s.hat(), [at + b * 0.25 for b in range(16)], 0.3, 0.3)
        song.play("lead", s.clarinet, tune, start, 1.0, 0.15, 0, 0.7)
        song.play("lead", s.xylophone, tune, start, 0.6, -0.25, 12, 0.7)
        if second:
            song.play("lead", s.brass, tune, start, 0.7, -0.2, -12, 0.6)
    return song.mix({"lead": lambda x: s.reverb(x, 0.7, 0.14), "drums": lambda x: s.reverb(x, 0.5, 0.1)})


# --- 5. Spacer: kujawiak na gitare i harmonie -----------------------------------------------

WALK = """E5/1 C5/.5 B4/.5 A4/1 | F5/1 D5/.5 C5/.5 A4/1 | G#4/1 B4/.5 D5/.5 C5/.5 B4/.5 | A4/2 r/1 |
G5/1 E5/.5 D5/.5 C5/1 | D5/1 B4/.5 C5/.5 D5/1 | E5/.5 D5/.5 C5/.5 B4/.5 G#4/.5 B4/.5 | A4/2 r/1"""
WALK_CHORDS = "Am Dm E7 Am C G E7 Am".split()
WALK_B = """A4/1 C5/.5 E5/.5 A5/1 | G5/1 F5/.5 E5/.5 D5/1 | G4/1 B4/.5 D5/.5 G5/1 | F5/1 E5/.5 D5/.5 C5/1 |
F5/1 A5/.5 G5/.5 F5/1 | E5/1 C5/.5 A4/.5 E5/1 | D5/.5 C5/.5 B4/.5 A4/.5 G#4/.5 B4/.5 | A4/2 r/1"""
WALK_B_CHORDS = "Am Dm G C F Am E7 Am".split()


def walk():
    song = Song(84, 3 * 40, tail=4.0)
    plan = [(None, WALK_CHORDS, None), (WALK, WALK_CHORDS, s.accordion), (WALK_B, WALK_B_CHORDS, s.clarinet), (None, WALK_B_CHORDS, None), (WALK, WALK_CHORDS, s.accordion)]
    for p, (tune, chords, instrument) in enumerate(plan):
        start = p * 24.0
        for i, chord_name in enumerate(chords):
            at = start + i * 3.0
            notes = chord(chord_name, 52)
            song.add("guitar", s.guitar(bass_of(chord_name, 40), 2.6 * song.beat), at, 0.75, -0.1)
            for b, step in ((1, 0), (1.5, 1), (2, 2), (2.5, 1)):
                song.add("guitar", s.guitar(notes[step % len(notes)] + 12, 0.8 * song.beat), at + b + s.rng.uniform(-0.015, 0.015), 0.5, 0.2)
        if tune:
            song.play("lead", instrument, tune, start, 0.75, 0.1)
        if p == 4:
            song.play("lead", s.clarinet, tune, start, 0.35, -0.3, -12)
    return song.mix({"lead": lambda x: s.reverb(x, 2.4, 0.35, 3800), "guitar": lambda x: s.reverb(x, 1.8, 0.2, 4200)})


# --- 6. Radio: weselny parkiet ----------------------------------------------------------------

DANCE = """B4/.5 E5/.5 E5/.25 F#5/.25 G5/.5 F#5/.5 E5/.5 D5/1 | E5/.5 G5/.5 G5/.25 A5/.25 B5/.5 A5/.5 G5/.5 E5/1 |
D5/.5 G5/.5 G5/.25 A5/.25 B5/.5 D6/.5 B5/.5 G5/1 | A5/.75 A5/.75 G5/.5 F#5/.5 E5/.5 D5/1 |
B4/.5 E5/.5 E5/.25 F#5/.25 G5/.5 F#5/.5 E5/.5 B5/1 | C6/.5 B5/.5 A5/.5 G5/.5 A5/.5 G5/.5 E5/1 |
D5/.5 G5/.5 B5/.5 A5/.5 G5/.5 F#5/.5 D5/1 | E5/1.5 D5/.5 E5/1 r/1"""
DANCE_CHORDS = "Em C G D Em C G Em".split()
DANCE_VERSE = """E4/1 G4/.5 A4/.5 B4/1 B4/1 | C5/1 B4/.5 A4/.5 G4/2 | B4/1 A4/.5 G4/.5 A4/1 D5/1 | B4/3 r/1 |
E4/1 G4/.5 A4/.5 B4/1 E5/1 | D5/1 C5/.5 B4/.5 A4/2 | G4/1 A4/.5 B4/.5 A4/1 F#4/1 | E4/3 r/1"""
DANCE_VERSE_CHORDS = "Em C D G Em Am D Em".split()


def dance():
    parts = [("intro", "Em C G D".split()), ("hook", DANCE_CHORDS), ("verse", DANCE_VERSE_CHORDS), ("rise", "C D Em D".split()), ("hook+", DANCE_CHORDS)]
    song = Song(140, 4 * sum(len(chords) for _, chords in parts))
    pump, bar = [], 0
    for name, chords in parts:
        full = name.startswith("hook")
        for i, chord_name in enumerate(chords):
            at = (bar + i) * 4.0
            if name != "rise" or i < 2:
                song.hit(s.kick(), [at + b for b in range(4)])
                pump += [at + b for b in range(4)]
            else:
                song.hit(s.snare(), [at + b * 0.5 for b in range(8)] if i == 2 else [at + b * 0.25 for b in range(16)], 0.5)
            song.hit(s.hat(True), [at + b + 0.5 for b in range(4)], 0.85, 0.2)
            song.hit(s.hat(), [at + b * 0.25 for b in range(16) if b % 4 != 2], 0.4, -0.3)
            if name != "intro":
                song.hit(s.clap(), [at + 1, at + 3], 0.9)
            low, notes = bass_of(chord_name), chord(chord_name, 57)
            for b in range(4):
                # Bas miedzy stopami, po dwa razy, jak kazaly tamte lata.
                for shift in (0.5, 0.75):
                    song.add("bass", s.synth_bass(low, 0.24 * song.beat), at + b + shift, 1.0)
            for b in (0, 0.75, 1.5, 2.5, 3.25):
                for n in notes:
                    song.add("stabs", s.lead(n + 12, 0.2 * song.beat), at + b, 0.4 if full else 0.24, 0.4 if n == notes[0] else -0.4)
            for n in notes:
                song.add("pads", s.strings(n, 4 * song.beat), at, 0.6)
        at = bar * 4.0
        if full:
            song.hit(s.crash(), [at, at + 16], 0.8)
            song.play("lead", s.lead, DANCE, at, 1.0)
            song.play("lead", s.brass, DANCE, at, 0.5, 0.3, -12)
            if name == "hook+":
                song.play("lead", s.singer("e"), DANCE, at, 0.55, -0.2, -12)
        elif name == "verse":
            song.play("lead", s.singer("a"), DANCE_VERSE, at, 1.2, 0.0)
            song.play("lead", s.singer("o"), DANCE_VERSE, at, 0.6, 0.3, -12)
        elif name == "rise":
            song.play("lead", s.singer("e"), "G4/1 G4/.5 G4/.5 G4/2 | A4/1 A4/.5 A4/.5 A4/2 | B4/1 B4/.5 B4/.5 B4/1 B4/1 | D5/.5 D5/.5 D5/.5 D5/.5 F#5/2", at, 1.1)
        bar += len(chords)
    return song.mix({
        "lead": lambda x: s.reverb(s.echo(x, song.beat * 0.75, 0.35, 0.22), 1.4, 0.18),
        "stabs": lambda x: s.echo(s.high(x, 300), song.beat * 0.75, 0.35, 0.25),
        "pads": lambda x: s.reverb(s.high(x, 250), 1.8, 0.3),
        "drums": lambda x: s.reverb(s.crush(x, 1.4), 0.4, 0.05),
    }, pump)


# --- 7. Radio: rap spod trzepaka ----------------------------------------------------------------

BLOCK_A = """D5/1 F5/.5 E5/.5 D5/1 A4/1 | Bb4/1 D5/.5 C5/.5 Bb4/2 | G4/1 Bb4/.5 D5/.5 C5/.5 Bb4/.5 G4/1 | A4/1.5 C#5/.5 E5/1 r/1"""
BLOCK_B = """A5/.5 F5/.5 D5/1 r/.5 D5/.5 E5/.5 F5/.5 | F5/1 D5/.5 Bb4/1.5 r/1 | G5/.5 F5/.5 D5/1 r/.5 Bb4/.5 D5/.5 G5/.5 | E5/1 C#5/1 A4/1 r/1"""
BLOCK_CHORDS = "Dm Bb Gm A7".split()


def scratch(seconds=0.22):
    """Igla po plycie: do przodu i do tylu."""
    t = s.times(seconds)
    sweep = 500 + 2300 * np.abs(np.sin(np.pi * t / seconds * 1.5))
    return 0.5 * np.sin(2 * np.pi * np.cumsum(sweep) / s.SR) * s.band(s.noise(seconds), 400, 5000) * np.sin(np.pi * t / seconds)


def block():
    bars = 20
    song = Song(88, 4 * bars, swing=0.12)
    for i in range(bars):
        at, chord_name = i * 4.0, BLOCK_CHORDS[i % 4]
        notes, low = chord(chord_name, 57), bass_of(chord_name, 26)
        drums = 2 <= i < 18
        for b, step in enumerate((0, 1, 2, 1, 3, 2, 1, 2)):
            song.add("keys", s.epiano(notes[step % len(notes)] + (12 if step == 3 else 0), 0.7 * song.beat), at + b * 0.5, 0.6, -0.2)
        for n in notes:
            song.add("old", s.strings(n + 12, (1.6 if i % 2 else 3.8) * song.beat), at, 0.7, 0.3)
        if drums:
            song.hit(s.kick(), [at, at + 1.75, at + 2.5] if i % 2 else [at, at + 0.75, at + 2.5], 1.0)
            song.hit(s.snare(), [at + 1, at + 3], 1.0)
            song.hit(s.hat(), [at + b * 0.5 for b in range(8)], 0.55, 0.25)
            for b, beats in ((0, 0.9), (1.75, 0.5), (2.5, 1.2)):
                song.add("bass", s.synth_bass(low, beats * song.beat), at + b, 1.15)
        if i % 4 == 1 and i > 2:
            song.add("drums", scratch(), at + 3.25, 0.8, 0.4)
            song.add("drums", scratch(0.14), at + 3.62, 0.7, 0.4)
    for start, tune, instrument, gain in ((2, BLOCK_A, s.accordion, 0.9), (6, BLOCK_A, s.accordion, 0.9), (10, BLOCK_B, s.singer("o"), 1.1), (14, BLOCK_B, s.singer("a"), 1.2)):
        song.play("old" if instrument is s.accordion else "lead", instrument, tune, start * 4.0, gain, 0.0, 0 if instrument is s.accordion else -12)
    out = song.mix({
        # Harmonia i smyczki brzmia jak wyciete ze starej plyty.
        "old": lambda x: s.reverb(s.band(x, 350, 2600), 1.2, 0.2),
        "keys": lambda x: s.reverb(s.low(x, 2500), 1.0, 0.15),
        "lead": lambda x: s.reverb(s.echo(x, song.beat * 0.5, 0.3, 0.25), 1.2, 0.2),
        "drums": lambda x: s.crush(x, 1.8),
    })
    crackle = s.high((s.rng.uniform(0, 1, len(out)) > 0.99985) * s.rng.uniform(-1, 1, len(out)), 900) * 0.25
    return out + s.stereo(crackle + 0.0025 * s.noise(len(out) / s.SR + 0.001)[: len(out)])


# --- 8. Radio: rock z garazu --------------------------------------------------------------------

ROCK_VERSE = """B4/.5 B4/.5 B4/.5 A4/.5 G4/1 D4/1 | A4/.5 A4/.5 A4/.5 G4/.5 F#4/2 | G4/.5 G4/.5 A4/.5 B4/.5 B4/1 G4/1 | E4/1 G4/1 C5/1 r/1 |
B4/.5 B4/.5 B4/.5 C5/.5 D5/1 B4/1 | A4/.5 B4/.5 A4/.5 G4/.5 A4/2 | B4/.5 A4/.5 G4/.5 E4/.5 G4/1 B4/1 | C5/1 C5/.5 B4/.5 A4/1 D5/1"""
ROCK_VERSE_CHORDS = "G D Em C G D Em C".split()
ROCK_CHORUS = """D5/1.5 D5/.5 E5/.5 D5/.5 B4/1 | D5/1 F#5/.5 E5/.5 D5/2 | E5/1.5 E5/.5 G5/.5 F#5/.5 E5/1 | E5/1 D5/.5 C5/.5 E5/2 |
G5/1.5 G5/.5 F#5/.5 E5/.5 D5/1 | F#5/1 E5/.5 D5/.5 A4/2 | C5/1 D5/.5 E5/.5 G5/1 E5/1 | D5/1.5 C5/.5 B4/1 A4/1"""
ROCK_CHORUS_CHORDS = "G D Em C G D C D".split()


def rock():
    parts = [("riff", "G D Em C".split()), ("verse", ROCK_VERSE_CHORDS), ("chorus", ROCK_CHORUS_CHORDS), ("chorus+", ROCK_CHORUS_CHORDS)]
    song = Song(120, 4 * sum(len(chords) for _, chords in parts))
    bar = 0
    for name, chords in parts:
        loud = name != "verse"
        for i, chord_name in enumerate(chords):
            at = (bar + i) * 4.0
            low = bass_of(chord_name, 28)
            if loud:
                for b, beats in ((0, 1.4), (1.5, 0.9), (2.5, 0.45), (3, 0.45), (3.5, 0.45)):
                    for pan in (-0.7, 0.7):
                        song.add("guitars", s.power(bass_of(chord_name, 40), beats * song.beat), at + b, 0.62, pan)
            else:
                notes = chord(chord_name, 55)
                for b, step in enumerate((0, 1, 2, 1, 0, 1, 2, 1)):
                    song.add("clean", s.guitar(notes[step % 3] + (12 if b in (2, 6) else 0), 0.8 * song.beat), at + b * 0.5, 0.6, -0.35)
            for b in range(8):
                song.add("bass", s.synth_bass(low, 0.45 * song.beat), at + b * 0.5, 0.9 if loud else 0.7)
            song.hit(s.kick(), [at, at + 2, at + 2.5] if i % 2 else [at, at + 1.5, at + 2], 0.95)
            song.hit(s.snare(), [at + 1, at + 3], 1.0)
            song.hit(s.hat(loud), [at + b * (1 if loud else 0.5) for b in range(4 if loud else 8)], 0.55, 0.3)
            if i == len(chords) - 1:
                for k, note in enumerate((50, 50, 45, 41)):
                    song.add("drums", s.tom(note), at + 3 + k * 0.25, 0.8, -0.4 + k * 0.25)
        at = bar * 4.0
        if loud:
            song.hit(s.crash(), [at, at + 16] if len(chords) > 4 else [at], 0.7)
        if name == "riff":
            song.play("lead", s.solo_guitar, "D5/.5 B4/.5 G4/.5 B4/.5 D5/.5 E5/.5 D5/1 | F#5/.5 D5/.5 A4/.5 D5/.5 E5/1 D5/1 | E5/.5 B4/.5 G4/.5 B4/.5 E5/.5 F#5/.5 G5/1 | E5/1 D5/.5 C5/.5 D5/2", at, 0.9, 0.1)
        elif name == "verse":
            song.play("voice", s.singer("o"), ROCK_VERSE, at, 1.3, 0.0, -12)
        else:
            song.play("voice", s.singer("a"), ROCK_CHORUS, at, 1.2, 0.0, -12)
            song.play("voice", s.singer("e"), ROCK_CHORUS, at, 0.5, -0.3)
            if name == "chorus+":
                song.play("lead", s.solo_guitar, ROCK_CHORUS, at, 0.55, 0.35)
        bar += len(chords)
    return song.mix({
        "lead": lambda x: s.reverb(s.echo(x, song.beat * 0.75, 0.35, 0.25), 1.6, 0.2),
        "voice": lambda x: s.reverb(x, 1.3, 0.2),
        "clean": lambda x: s.reverb(s.echo(x, song.beat * 0.5, 0.3, 0.2), 1.5, 0.2),
        "drums": lambda x: s.reverb(s.crush(x, 1.4), 0.9, 0.12),
    })


# --- 9. Radio: biesiada -------------------------------------------------------------------------

FEAST_A = """C5/1 C5/1 D5/1 | E5/2 G5/1 | G5/1 F5/1 E5/1 | D5/3 | D5/1 D5/1 E5/1 | F5/2 A5/1 | A5/1 G5/1 F5/1 | E5/3 |
E5/1 E5/1 F5/1 | G5/2 C6/1 | C6/1 B5/1 A5/1 | A5/3 | F5/1 A5/1 C6/1 | G5/1 E5/1 C5/1 | D5/1 E5/1 D5/1 | C5/2 r/1"""
FEAST_A_CHORDS = "C C C G G Dm G7 C C C7 F F F C G7 C".split()
FEAST_B = """G5/1 E5/1 C5/1 | B4/1 D5/1 G5/1 | F5/1 D5/1 B4/1 | C5/1 E5/1 G5/1 | A5/1 F5/1 C5/1 | G5/1 E5/1 C5/1 | D5/1 F#5/1 A5/1 | G5/3 |
G5/1 E5/1 C5/1 | B4/1 D5/1 G5/1 | F5/1 D5/1 B4/1 | C5/1 E5/1 G5/1 | A5/1 F5/1 C5/1 | G5/1 E5/1 C5/1 | F5/1 D5/1 B4/1 | C5/2 r/1"""
FEAST_B_CHORDS = "C G G7 C F C D7 G C G G7 C F C G7 C".split()


def feast():
    parts = [(FEAST_A, FEAST_A_CHORDS, "a"), (FEAST_A, FEAST_A_CHORDS, "sing"), (FEAST_B, FEAST_B_CHORDS, "b"), (FEAST_A, FEAST_A_CHORDS, "sing")]
    song = Song(186, 48 * len(parts))
    for p, (tune, chords, name) in enumerate(parts):
        start = p * 48.0
        for i, chord_name in enumerate(chords):
            at, low = start + i * 3.0, bass_of(chord_name, 33)
            song.add("bass", s.tuba(low + (7 if i % 2 and low < 38 else 0), 0.9 * song.beat), at, 1.1)
            for b in (1, 2):
                for n in chord(chord_name, 57)[:3]:
                    song.add("chords", s.accordion(n, 0.35 * song.beat), at + b, 0.42, -0.4)
            song.hit(s.kick(), [at], 0.5)
            song.hit(s.snare(), [at + 1, at + 2], 0.25)
            if name == "sing" and i % 4 == 3:
                # Stukaja sie kieliszkami.
                song.add("lead", s.xylophone(96 + s.rng.integers(0, 5), 0.1), at + 1, 0.35, 0.5)
                song.add("lead", s.xylophone(98 + s.rng.integers(0, 5), 0.1), at + 1.12, 0.3, -0.5)
        song.play("lead", s.clarinet if name == "b" else s.accordion, tune, start, 0.85, 0.1)
        if name == "sing":
            for vowel, up, pan, gain in (("a", -12, 0.0, 1.2), ("o", -12, -0.5, 0.7), ("e", 0, 0.5, 0.5)):
                song.play("crowd", s.singer(vowel), tune, start + s.rng.uniform(0, 0.06), gain, pan, up)
    return song.mix({"lead": lambda x: s.reverb(x, 1.0, 0.2), "crowd": lambda x: s.reverb(x, 1.5, 0.3), "chords": lambda x: s.reverb(x, 0.8, 0.15), "drums": lambda x: s.reverb(x, 0.7, 0.12)})


# --- Dzingle ----------------------------------------------------------------------------------

def jingle(bpm, beats, text, chords, instrument, step=1.0, up=0):
    song = Song(bpm, beats, False, 2.5)
    song.play("lead", instrument, text, 0, 1.0, 0.1, up)
    for i, name in enumerate(chords):
        if name == "-":
            continue
        song.add("bass", s.tuba(bass_of(name, 33), step * song.beat), i * step, 1.0)
        for n in chord(name, 57):
            song.add("chords", s.accordion(n, step * 0.8 * song.beat), i * step, 0.35, -0.3)
    return song


def morning():
    song = jingle(132, 8, "G4/.5 C5/.5 E5/.5 G5/.5 A5/.5 G5/.5 E5/1 | F5/.5 D5/.5 B4/.5 D5/.5 C5/2", "C C C C G G C -".split(), s.accordion)
    song.hit(s.crash(), [6], 0.7)
    song.hit(s.snare(), [b * 0.5 for b in range(12)], 0.25)
    return song.mix({"lead": lambda x: s.reverb(x, 1.2, 0.2)})


def dry_morning():
    song = jingle(76, 6, "E5/.75 D#5/.25 D5/.75 C#5/.25 C5/2 r/2", "Am - E - Am -".split(), s.sax)
    return song.mix({"lead": lambda x: s.reverb(x, 1.8, 0.3)})


def game_over():
    song = jingle(66, 8, "A4/1 E5/1 D5/.5 C5/.5 B4/1 | C5/.5 B4/.5 A4/.5 G#4/.5 A4/2", "Am Am Dm E Am E Am -".split(), s.accordion)
    song.hit(s.kick(), [0, 2, 4, 6], 0.7)
    return song.mix({"lead": lambda x: s.reverb(x, 2.4, 0.35), "bass": lambda x: s.reverb(x, 1.5, 0.2)})


def reward():
    song = jingle(144, 4, "C5/.25 E5/.25 G5/.25 C6/.25 r/.25 A5/.25 B5/.5 C6/1.5", "C - G C".split(), s.brass)
    song.hit(s.crash(), [2.0], 0.6)
    return song.mix({"lead": lambda x: s.reverb(x, 1.0, 0.2)})


def radio_ident():
    """Chorek spiewa nazwe stacji."""
    song = Song(132, 7, False, 2.0)
    for vowel, up, pan in (("a", -12, 0.0), ("o", -5, -0.4), ("a", 0, 0.4)):
        song.play("lead", s.singer(vowel), "G4/.5 C5/.5 E5/.5 r/.25 A5/.5 G5/.5 E5/.25 G5/2", 0, 0.8, pan, up)
    for at, name in ((0, "C"), (1.75, "F"), (3, "C")):
        for n in chord(name, 57):
            song.add("pads", s.brass(n + 12, 0.8 * song.beat), at, 0.6, 0.2)
        song.add("bass", s.synth_bass(bass_of(name), 0.8 * song.beat), at, 1.0)
    song.hit(s.kick(), [0, 1.75, 3], 0.8)
    song.hit(s.crash(), [3], 0.6)
    song.play("bells", s.xylophone, "C6/.25 E6/.25 G6/.25 C7/.25", 3.5, 0.5, 0.4)
    return song.mix({"lead": lambda x: s.reverb(s.echo(x, 0.28, 0.4, 0.3), 1.6, 0.3), "bells": lambda x: s.echo(x, 0.2, 0.5, 0.4)})


def radio_bed():
    """Podklad pod reklamy i komunikaty: klawisz sam sobie gra."""
    song = Song(116, 4 * 8, swing=0.08)
    for i, name in enumerate("Cmaj7 Am7 Dm7 G7 Cmaj7 Am7 Dm7 G7".split()):
        at, notes = i * 4.0, chord(name, 57)
        for b in (0, 1.5, 2.5):
            for n in notes:
                song.add("keys", s.epiano(n, 0.6 * song.beat), at + b, 0.35, -0.2)
        for b, up in ((0, 0), (1.5, 7), (2, 0), (3.5, 7)):
            song.add("bass", s.synth_bass(bass_of(name, 31) + up, 0.45 * song.beat), at + b, 0.6)
        song.hit(s.hat(), [at + b * 0.5 for b in range(8)], 0.35, 0.3)
        song.hit(s.kick(), [at, at + 2], 0.4)
        song.hit(s.clap(), [at + 1, at + 3], 0.25)
    song.play("lead", s.xylophone, "E5/.5 G5/.5 B5/1 r/2 | C6/.5 A5/.5 G5/1 r/2 | F5/.5 A5/.5 C6/1 r/2 | B5/.5 A5/.5 G5/1 r/2", 0, 0.5, 0.3)
    return song.mix({"lead": lambda x: s.reverb(x, 1.0, 0.25), "keys": lambda x: s.reverb(x, 1.0, 0.2)})


#: plik -> (funkcja, glosnosc srednia w dB)
BUSK = """E5/1 D5/.5 C5/.5 B4/1 A4/1 | C5/1.5 B4/.5 A4/2 | F4/.5 A4/.5 C5/1 D5/.5 C5/.5 A4/1 | G4/.5 B4/.5 D5/2 r/1 |
E5/1 G5/.5 E5/.5 D5/1 C5/1 | A4/.5 C5/.5 E5/1 D5/.5 C5/.5 B4/1 | F4/1 A4/.5 C5/.5 B4/1 G#4/1 | A4/3 r/1"""
BUSK_CHORDS = "Am C F G C Am E Am".split()


def busking():
    """Jeden zul, jedna gitara, cztery i pol struny. Bicie w dol i w gore, a melodia tylko co druga zwrotke."""
    song = Song(96, 4 * 16, tail=3.0)
    for part in range(2):
        for i, name in enumerate(BUSK_CHORDS):
            at, notes = part * 32.0 + i * 4.0, chord(name, 48)
            song.add("guitar", s.guitar(bass_of(name, 40), 1.6 * song.beat), at, 0.8)
            song.add("guitar", s.guitar(bass_of(name, 40) + 7, 1.2 * song.beat), at + 2, 0.55)
            for b, up in ((1, False), (1.5, True), (2.5, True), (3, False), (3.5, True)):
                for k, note in enumerate(notes[::-1] if up else notes):
                    song.add("guitar", s.guitar(note + 12, 0.45 * song.beat), at + b + k * 0.02, 0.24 if up else 0.32)
        if part != 0:
            song.play("lead", s.guitar, BUSK, part * 32.0, 0.62)
    # Gra z jednego miejsca w swiecie, wiec wystarczy mono.
    return song.mix({"lead": lambda x: s.reverb(x, 1.0, 0.12), "guitar": lambda x: s.reverb(x, 0.9, 0.1)}).mean(axis=1)


SONGS = {
    "busking": (busking, -17.0),
    "menu": (disco_polo, -15.0), "radio_polka": (polka, -16.0), "radio_slow": (slow_dance, -16.0),
    "radio_dance": (dance, -15.0), "radio_block": (block, -16.0), "radio_rock": (rock, -16.0), "radio_feast": (feast, -16.0),
    "radio_ident": (radio_ident, -16.0), "radio_bed": (radio_bed, -24.0),
    "chase": (chase, -16.0), "walk": (walk, -21.0),
    "morning": (morning, -16.0), "dry_morning": (dry_morning, -17.0), "game_over": (game_over, -17.0), "reward": (reward, -16.0),
}
