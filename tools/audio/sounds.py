"""Odglosy: puszki, picie, kasa, zwierzeta, dzwon i tlo wsi. Wszystko policzone, nic nagranego.

Kazda funkcja dostaje numer wersji i zwraca mono. Rozne wersje roznia sie losowaniem z synth.rng."""
import numpy as np

import synth as s

rand = lambda a, b: s.rng.uniform(a, b)


def modal(freqs, decays, gains, seconds, wobble=0.0):
    """Cos sztywnego, uderzone: suma gasnacych tonow (puszka, dzwon, szklo)."""
    t = s.times(seconds)
    out = np.zeros(len(t))
    for f, d, g in zip(freqs, decays, gains):
        out += g * np.sin(2 * np.pi * f * (1 + rand(-wobble, wobble)) * t + rand(0, 6)) * np.exp(-t / d)
    return out


def place(total, parts):
    """Sklada [(chwila, dzwiek)] w jeden dzwiek."""
    out = np.zeros(int(total * s.SR))
    for at, x in parts:
        start = int(at * s.SR)
        x = x[: max(0, len(out) - start)]
        out[start: start + len(x)] += x
    return out


def fade(x, start=0.002, end=0.02):
    x = x.copy()
    a, b = max(int(start * s.SR), 1), max(int(end * s.SR), 1)
    x[:a] *= np.linspace(0, 1, a)
    x[-b:] *= np.linspace(1, 0, b)
    return x


def curve(seconds, points):
    """Linia lamana [(0-1, wartosc)] rozciagnieta na caly dzwiek."""
    at, value = zip(*points)
    return np.interp(np.linspace(0, 1, int(seconds * s.SR)), at, value)


def smooth_noise(seconds, rate):
    """Powolne losowe falowanie, okolo -1 do 1."""
    n = int(seconds * s.SR)
    knots = s.rng.uniform(-1, 1, max(int(seconds * rate) + 2, 2))
    return np.interp(np.arange(n) / s.SR * rate, np.arange(len(knots)), knots)


def voice(pitch, formants, breath=0.05, rough=0.0):
    """Glos: impulsy krtani o wysokosci `pitch` (tablica Hz) przez rezonanse gardla [(Hz, szerokosc, sila)]."""
    n = len(pitch)
    # Pol probki zapasu, zeby zaokraglenie nie zgubilo ostatniej.
    seconds = (n + 0.5) / s.SR
    jitter = 1.0 + rough * smooth_noise(seconds, 180)
    ph = np.cumsum(pitch * jitter) / s.SR
    pulse = 1.0 - 2.0 * (ph % 1.0)
    source = pulse * (1.0 + rough * 1.5 * smooth_noise(seconds, 70)) + breath * s.noise(seconds)[:n]
    out = np.zeros(n)
    for freq, width, gain in formants:
        out += gain * s.band(source, max(freq - width, 30), freq + width, 1)
    return out


# --- Puszki, szklo, reklamowka -----------------------------------------------------------------

def crinkle(seconds, count, bottom=1800, top=7000):
    parts = [(rand(0, seconds * 0.8), s.band(s.noise(0.02), bottom, top) * np.exp(-s.times(0.02) / rand(0.002, 0.006)) * rand(0.2, 1.0)) for _ in range(count)]
    return place(seconds, parts)


def can_pick(i):
    base = rand(1500, 2000)
    tink = modal([base, base * 1.62, base * 2.41, base * 3.3], [0.05, 0.035, 0.025, 0.015], [1, 0.8, 0.6, 0.4], 0.22, 0.02)
    return 0.5 * tink + 0.5 * place(0.22, [(0.03, crinkle(0.15, 9))])


def can_drop(i):
    base = rand(1200, 1600)
    hits = [(at, modal([base * f for f in (1, 1.6, 2.5)], [0.06, 0.04, 0.02], [1, 0.7, 0.4], 0.2, 0.05) * g) for at, g in ((0, 1), (0.13, 0.5), (0.21, 0.28), (0.26, 0.15))]
    return place(0.5, hits)


def can_crush(i):
    t = s.times(0.35)
    body = s.band(s.noise(0.35), 500, 5000) * np.abs(smooth_noise(0.35, 90)) * np.exp(-t / 0.13)
    return 0.6 * body + 0.7 * crinkle(0.35, 26, 1200, 6000)


def can_open(i):
    t = s.times(0.75)
    hiss = s.band(s.noise(0.75), 3500, 13000) * np.where(t < 0.02, 0, np.exp(-(t - 0.02) / 0.16)) * 0.5
    click = modal([1900, 3100, 4700], [0.012, 0.01, 0.008], [1, 0.8, 0.5], 0.08)
    crack = modal([900, 1500, 2600], [0.03, 0.02, 0.012], [1, 0.8, 0.6], 0.12)
    return place(0.75, [(0, click * 0.6), (0.05, crack), (0.03, hiss)])


def glass_pick(i):
    base = rand(2100, 2600)
    return modal([base, base * 1.51, base * 2.32, base * 3.17], [0.18, 0.12, 0.07, 0.04], [1, 0.5, 0.35, 0.2], 0.5, 0.01) * 0.6


def bag(i):
    t = s.times(0.4)
    return s.high(s.noise(0.4), 2500) * np.clip(smooth_noise(0.4, 60), 0, 1) ** 2 * np.sin(np.pi * t / 0.4) * 0.8


# --- Picie i jedzenie ---------------------------------------------------------------------------

def gulp(i):
    parts, at = [], 0.0
    for k in range(3):
        d = rand(0.09, 0.13)
        f = curve(d, [(0, rand(260, 320)), (0.5, rand(170, 210)), (1, rand(480, 620))])
        parts.append((at, np.sin(2 * np.pi * np.cumsum(f) / s.SR) * np.sin(np.pi * np.linspace(0, 1, len(f))) ** 0.6))
        parts.append((at + d * 0.7, 0.25 * s.band(s.noise(0.03), 700, 2600) * np.exp(-s.times(0.03) / 0.008)))
        at += rand(0.2, 0.27)
    sigh = s.band(s.noise(0.45), 500, 2200) * np.sin(np.pi * s.times(0.45) / 0.45) ** 2 * 0.22
    return place(1.3, parts + [(at + 0.05, sigh)])


def burp(seconds, i):
    pitch = curve(seconds, [(0, rand(95, 110)), (0.15, rand(120, 140)), (0.6, rand(85, 100)), (1, rand(55, 68))])
    flutter = 1.0 + 0.22 * np.sign(np.sin(2 * np.pi * rand(24, 32) * s.times(seconds)))[: len(pitch)]
    x = voice(pitch, [(430 + 60 * i, 130, 1.0), (900, 180, 0.6), (2300, 300, 0.12)], 0.1, 0.12) * flutter
    return s.crush(x * curve(seconds, [(0, 0), (0.06, 1), (0.7, 0.85), (1, 0)]), 2.0)


def eat(i):
    parts = []
    for k in range(3):
        d = rand(0.1, 0.16)
        chew = s.band(s.noise(d), 350, 3200) * np.clip(smooth_noise(d, 120), 0, 1) * np.sin(np.pi * s.times(d) / d)
        parts.append((k * rand(0.24, 0.3), chew))
    return place(1.0, parts)


def hiccup(i):
    d = 0.16
    pitch = curve(d, [(0, 210), (0.5, rand(420, 500)), (1, 330)])
    return voice(pitch, [(600, 180, 1.0), (1200, 220, 0.6)], 0.08) * curve(d, [(0, 0), (0.1, 1), (0.6, 0.9), (1, 0)])


def snore(i):
    d = 1.5
    pitch = curve(d, [(0, 62), (0.5, 74), (1, 58)])
    rasp = voice(pitch, [(300, 120, 1.0), (750, 200, 0.5)], 0.5, 0.25) * curve(d, [(0, 0), (0.4, 1), (0.8, 0.8), (1, 0)])
    whistle = np.sin(2 * np.pi * np.cumsum(curve(0.8, [(0, 900), (0.6, 620), (1, 560)])) / s.SR) * curve(0.8, [(0, 0), (0.2, 0.2), (1, 0)])
    return place(2.9, [(0, rasp), (1.8, whistle)])


# --- Pieniadze i sklep -----------------------------------------------------------------------------

def coin(i):
    base = rand(3300, 4300)
    return modal([base, base * 1.44, base * 2.1], [0.09, 0.06, 0.03], [1, 0.6, 0.3], 0.3, 0.02)


def coins(i):
    return place(0.9, [(abs(rand(0, 1)) ** 1.3 * 0.5, coin(0) * rand(0.35, 0.9)) for _ in range(9)])


def register(i):
    bell = modal([2093, 2637, 4186, 5274], [0.45, 0.35, 0.2, 0.12], [1, 0.8, 0.35, 0.2], 1.3)
    t = s.times(0.3)
    drawer = s.band(s.noise(0.3), 300, 2400) * np.exp(-t / 0.05) + modal([140, 230], [0.05, 0.04], [1, 0.6], 0.3)
    keys = [(k * 0.07, s.band(s.noise(0.03), 900, 4500) * np.exp(-s.times(0.03) / 0.005) * 0.8) for k in range(3)]
    return place(1.7, keys + [(0.24, bell * 0.55), (0.3, bell * 0.35), (0.28, drawer * 0.9), (0.36, coins(0) * 0.35)])


def shop_bell(i):
    ding = modal([1760, 2790, 4350], [0.5, 0.25, 0.12], [1, 0.4, 0.2], 1.4, 0.004)
    return place(1.6, [(0, ding), (0.13, ding * 0.7), (0.27, ding * 0.45)])


# --- Robota i klopoty ------------------------------------------------------------------------------

def chop(i):
    t = s.times(0.4)
    thunk = modal([110, 190, 320, 510], [0.05, 0.05, 0.035, 0.02], [1, 0.9, 0.6, 0.4], 0.4, 0.05)
    crack = s.band(s.noise(0.4), 900, 6500) * np.exp(-t / 0.018)
    split = [(rand(0.03, 0.12), s.band(s.noise(0.03), 1500, 6000) * np.exp(-s.times(0.03) / 0.004) * rand(0.2, 0.6)) for _ in range(5)]
    return thunk + 0.7 * crack + place(0.4, split)


def whistle(i):
    d = 0.95
    t = s.times(d)
    trill = 1.0 + 0.035 * np.sin(2 * np.pi * 34 * t)
    f = 2850 * trill * curve(d, [(0, 0.93), (0.08, 1.0), (0.85, 1.0), (1, 0.9)])
    ph = 2 * np.pi * np.cumsum(f) / s.SR
    x = np.sin(ph) + 0.25 * np.sin(2 * ph) + 0.16 * s.band(s.noise(d), 2200, 6000)
    return x * (0.72 + 0.28 * np.sin(2 * np.pi * 34 * t)) * curve(d, [(0, 0), (0.03, 1), (0.9, 0.9), (1, 0)])


def hey(i):
    """Gwizd na znajomego przez plot: "fiu-fiu"."""
    top = rand(1750, 2050)
    up = curve(0.17, [(0, top * 0.62), (0.75, top), (1, top * 1.02)])
    down = curve(0.3, [(0, top * 0.72), (0.25, top * 1.06), (1, top * 0.55)])
    parts = []
    for at, f in ((0, up), (0.24, down)):
        d = len(f) / s.SR
        ph = 2 * np.pi * np.cumsum(f * (1 + 0.004 * smooth_noise(d, 60)[: len(f)])) / s.SR
        breath = s.band(s.noise(d), 1500, 5000)[: len(f)] * 0.12
        parts.append((at, (np.sin(ph) + 0.08 * np.sin(2 * ph) + breath) * curve(d, [(0, 0), (0.15, 1), (0.75, 0.8), (1, 0)])))
    return place(0.62, parts)


def clap(i):
    """Dwie szorstkie dlonie: kilka trzasniec tuz po sobie."""
    parts = [(at, s.band(s.noise(0.09), 700, 3400) * np.exp(-s.times(0.09) / rand(0.008, 0.014)) * g) for at, g in ((0, 0.6), (rand(0.006, 0.01), 0.8), (rand(0.016, 0.022), 1.0))]
    return place(0.16, parts)


def clink(i):
    """Dwie pelne puszki: glucho, z blaszanym czubkiem i chlupnieciem."""
    base = rand(780, 960)
    knock = modal([base, base * 1.58, base * 2.7, base * 4.1], [0.05, 0.04, 0.025, 0.02], [1, 0.8, 0.5, 0.3], 0.25, 0.02)
    slosh = s.band(s.noise(0.3), 400, 1500) * np.clip(smooth_noise(0.3, 40), 0, 1) * curve(0.3, [(0, 0), (0.2, 0.3), (1, 0)])
    return place(0.45, [(0, knock), (0.045, knock * 0.35), (0.06, slosh)])


def stamp(i):
    t = s.times(0.35)
    return modal([75, 130, 210], [0.06, 0.05, 0.03], [1, 0.8, 0.4], 0.35) + 0.5 * s.band(s.noise(0.35), 300, 2500) * np.exp(-t / 0.02)


def cell_door(i):
    bars = [rand(180, 220), 437, 689, 1110, 1730, 2480]
    clang = modal(bars, [0.7, 0.55, 0.45, 0.3, 0.2, 0.12], [1, 0.9, 0.8, 0.5, 0.35, 0.2], 1.8, 0.01)
    creak = voice(curve(0.7, [(0, 140), (0.5, 230), (1, 180)]), [(900, 200, 1.0), (1900, 260, 0.7)], 0.02, 0.35) * curve(0.7, [(0, 0), (0.3, 0.35), (1, 0.1)])
    bolt = modal([800, 1300], [0.02, 0.02], [1, 0.7], 0.1)
    return place(2.7, [(0, creak), (0.72, clang), (0.72, stamp(0)), (1.25, bolt)])


def page(i):
    t = s.times(0.42)
    return s.band(s.noise(0.42), 900, 7500) * curve(0.42, [(0, 0), (0.25, 0.5), (0.55, 1), (0.7, 0.3), (1, 0)]) * (0.7 + 0.3 * smooth_noise(0.42, 80)) + 0.4 * place(0.42, [(0.27, s.band(s.noise(0.05), 300, 2500) * np.exp(-s.times(0.05) / 0.01))])


def dice(i):
    knock = lambda g: modal([rand(1100, 1500), rand(2200, 2900), rand(3600, 4300)], [0.012, 0.01, 0.007], [1, 0.7, 0.4], 0.06) * g
    return place(0.8, [(0.75 * (k / 13.0) ** 0.7, knock(rand(0.4, 1.0) * (1 - k / 20.0))) for k in range(13)])


def card(i):
    return s.band(s.noise(0.09), 1500, 9000) * np.exp(-s.times(0.09) / 0.018) + 0.3 * modal([240], [0.02], [1], 0.09)


def whoosh(i):
    d = 0.3
    n = s.noise(d)
    return (s.band(n, 300, 900) * curve(d, [(0, 0), (0.3, 1), (1, 0)]) + s.band(n, 900, 2600) * curve(d, [(0, 0), (0.5, 0.8), (1, 0)])) * 1.4


def pop(i):
    f = curve(0.09, [(0, rand(380, 460)), (1, rand(900, 1100))])
    return np.sin(2 * np.pi * np.cumsum(f) / s.SR) * np.exp(-s.times(0.09)[: len(f)] / 0.03)


def tumble(i):
    hits = [(at, modal([rand(70, 95), rand(130, 170)], [0.06, 0.04], [1, 0.6], 0.2) * g + 0.3 * g * s.band(s.noise(0.2), 200, 1500) * np.exp(-s.times(0.2) / 0.03)) for at, g in ((0, 1), (0.17, 0.7), (0.3, 0.45))]
    return place(0.6, hits)


def heartbeat(i):
    thud = modal([48, 72], [0.07, 0.05], [1, 0.6], 0.3)
    return place(0.6, [(0, thud), (0.2, thud * 0.7)])


def splash(i):
    t = s.times(0.6)
    blobs = [(rand(0.02, 0.35), np.sin(2 * np.pi * np.cumsum(curve(0.05, [(0, rand(500, 800)), (1, rand(1100, 1700))])) / s.SR) * np.exp(-s.times(0.05) / 0.015) * rand(0.15, 0.5)) for _ in range(9)]
    return 0.8 * s.band(s.noise(0.6), 400, 5000) * np.exp(-t / 0.12) + place(0.6, blobs)


# --- Zwierzeta -------------------------------------------------------------------------------------

def bark(i):
    d = rand(0.17, 0.22)
    top = rand(430, 520)
    pitch = curve(d, [(0, top * 0.7), (0.25, top), (1, top * 0.45)])
    x = voice(pitch, [(750, 260, 1.0), (1500, 350, 0.7), (2700, 500, 0.25)], 0.35, 0.2)
    return s.crush(x * curve(d, [(0, 0), (0.08, 1), (0.5, 0.8), (1, 0)]), 2.2)


def cluck(i):
    d = rand(0.09, 0.14)
    pitch = curve(d, [(0, rand(330, 380)), (0.4, rand(520, 640)), (1, rand(300, 360))])
    one = voice(pitch, [(1100, 280, 1.0), (2300, 350, 0.6), (3600, 500, 0.25)], 0.1) * curve(d, [(0, 0), (0.15, 1), (1, 0)])
    return place(0.42, [(0, one), (rand(0.18, 0.24), one * 0.6)][: 1 + i % 2])


def squawk(i):
    d = 0.6
    pitch = curve(d, [(0, 420), (0.2, rand(900, 1050)), (0.7, rand(780, 880)), (1, 450)])
    x = voice(pitch, [(1500, 350, 1.0), (2900, 500, 0.8), (4200, 600, 0.3)], 0.2, 0.18) * curve(d, [(0, 0), (0.06, 1), (0.7, 0.9), (1, 0)])
    flap = [(k * 0.075, s.band(s.noise(0.05), 200, 1400) * np.sin(np.pi * s.times(0.05) / 0.05)) for k in range(9)]
    return place(0.85, [(0, x), (0.1, place(0.7, flap) * 0.6)])


def meow(i):
    d = rand(0.5, 0.75)
    top = rand(620, 760)
    pitch = curve(d, [(0, top * 0.75), (0.25, top), (0.6, top * 0.92), (1, top * 0.6)])
    n = len(pitch)
    # Od "mi" do "au": rezonanse schodza w dol.
    bright = voice(pitch, [(900, 250, 0.5), (2600, 500, 1.0), (3800, 600, 0.5)], 0.08, 0.04)
    dark = voice(pitch, [(900, 300, 1.0), (1400, 350, 0.8), (2900, 500, 0.2)], 0.06, 0.04)
    mix = np.clip(np.linspace(-0.4, 1.5, n), 0, 1)
    return (bright * (1 - mix) + dark * mix) * curve(d, [(0, 0), (0.12, 0.8), (0.4, 1), (1, 0)])


def bleat(i):
    d = rand(0.7, 1.0)
    top = rand(330, 400)
    # Koza trzesie glosem, i to cala.
    shake = np.sin(2 * np.pi * rand(9, 11) * s.times(d))
    pitch = curve(d, [(0, top * 0.8), (0.15, top), (0.7, top * 0.93), (1, top * 0.7)])
    pitch = pitch * (1 + 0.05 * shake[: len(pitch)])
    x = voice(pitch, [(800, 220, 1.0), (1900, 350, 0.9), (3000, 500, 0.4)], 0.14, 0.12)
    n = len(x)
    return s.crush(x * (0.72 + 0.28 * shake[:n]) * curve(d, [(0, 0), (0.08, 1), (0.75, 0.85), (1, 0)])[:n], 1.6)


def clatter(i):
    parts, at, gap = [], 0.05, 0.13
    while at < 2.6:
        parts.append((at, modal([rand(850, 1050), rand(1700, 2100), rand(3000, 3600)], [0.018, 0.012, 0.006], [1, 0.7, 0.4], 0.08) * (0.55 + 0.45 * np.sin(np.pi * at / 2.7))))
        gap = max(gap * 0.93, 0.055)
        at += gap * rand(0.93, 1.07)
    return place(2.9, parts)


def flutter(i):
    parts, at = [], 0.0
    while at < 0.75:
        d = 0.045
        parts.append((at, s.band(s.noise(d), 350, 2600) * np.sin(np.pi * s.times(d) / d) * (1 - at / 0.95) * rand(0.6, 1)))
        at += rand(0.022, 0.05)
    tweets = [(rand(0, 0.4), np.sin(2 * np.pi * np.cumsum(curve(0.06, [(0, 4200), (0.4, 5300), (1, 3700)])) / s.SR) * np.sin(np.pi * np.linspace(0, 1, int(0.06 * s.SR))) * 0.25) for _ in range(4)]
    return place(1.0, parts + tweets)


def purr(i):
    d = 4.0
    t = s.times(d)
    # Wdech i wydech na zmiane, a w srodku 24 uderzenia na sekunde.
    breath = 0.65 + 0.35 * np.sin(2 * np.pi * t / 2.0)
    rattle = np.clip(np.sin(2 * np.pi * 24 * t), 0, 1) ** 0.7
    return seamless((s.band(s.noise(d), 60, 420) + 0.4 * np.sin(2 * np.pi * 48 * t)) * rattle * breath, 0.5)


def rooster(i):
    parts, at = [], 0.0
    for d, points in ((0.2, [(0, 480), (1, 640)]), (0.16, [(0, 640), (1, 700)]), (0.3, [(0, 720), (0.4, 940), (1, 860)]), (0.95, [(0, 880), (0.12, 1000), (0.6, 880), (1, 520)])):
        x = voice(curve(d, points), [(1200, 300, 1.0), (2400, 420, 0.8), (3700, 600, 0.35)], 0.06, 0.05) * curve(d, [(0, 0), (0.1, 1), (0.8, 0.85), (1, 0)])
        parts.append((at, x))
        at += d + 0.05
    return place(2.0, parts)


def frog(i):
    pulses, at = [], 0.0
    for k in range(s.rng.integers(5, 9)):
        pulses.append((at, modal([rand(620, 700), rand(1350, 1500)], [0.014, 0.01], [1, 0.6], 0.05)))
        at += 0.036
    return place(0.5, pulses)


def chirp(i):
    """Kazda wersja to inny ptak: wrobel, sikora, kos, kukulka, skowronek."""
    def note(d, points, shape=1.0):
        f = curve(d, points)
        return np.sin(2 * np.pi * np.cumsum(f) / s.SR) * np.sin(np.pi * np.linspace(0, 1, len(f))) ** shape
    if i == 0:
        return place(0.9, [(k * rand(0.16, 0.2), note(0.07, [(0, 4300), (0.4, 5400), (1, 3700)])) for k in range(4)])
    if i == 1:
        return place(1.3, [(k * 0.21, note(0.1, [(0, 5200 if k % 2 else 4100), (1, 5000 if k % 2 else 4000)])) for k in range(6)])
    if i == 2:
        return place(1.7, [(at, note(d, [(0, a), (0.5, b), (1, c)])) for at, d, a, b, c in ((0, 0.22, 2100, 2500, 2300), (0.27, 0.18, 2800, 2600, 2900), (0.5, 0.3, 2200, 1900, 2400), (0.86, 0.12, 3300, 3700, 3400), (1.02, 0.12, 3500, 3900, 3300))])
    if i == 3:
        return place(1.2, [(0, note(0.17, [(0, 690), (1, 660)], 0.6)), (0.33, note(0.26, [(0, 545), (1, 530)], 0.6))])
    return place(2.2, [(k * 0.075, note(0.06, [(0, 3300 + 900 * rand(0, 1)), (1, 4200 + 900 * rand(-1, 1))]) * (0.4 + 0.6 * np.sin(np.pi * k / 27.0))) for k in range(27)])


# --- Dzwon, silniki, pogoda ------------------------------------------------------------------------

def church_bell(i):
    f = 311.0
    ratios = [0.5, 1.0, 1.19, 1.5, 2.0, 2.52, 3.01, 4.1]
    x = modal([f * r for r in ratios], [3.4, 2.2, 1.6, 1.2, 1.4, 0.7, 0.5, 0.3], [0.7, 1, 0.7, 0.35, 0.8, 0.35, 0.25, 0.15], 6.0, 0.002)
    clank = s.band(s.noise(6.0), 1000, 5000) * np.exp(-s.times(6.0) / 0.012) * 0.5
    return x + clank


def horn(i):
    d = 0.7
    f = np.full(int(d * s.SR), 1.0)
    x = sum(voice(f * p, [(700, 400, 1.0), (1700, 700, 0.6)], 0.0) for p in (311.0, 370.0))
    return x * curve(d, [(0, 0), (0.04, 1), (0.92, 0.95), (1, 0)])


def engine(i):
    """Petla: silnik autobusu na wolnych obrotach."""
    d = 4.0
    t = s.times(d)
    ph = 2 * np.pi * 27.0 * t
    x = sum(np.sin(ph * k + k) / k ** 0.7 for k in range(1, 14)) * (1 + 0.25 * np.sin(ph / 2))
    return seamless(s.low(x, 420) + 0.5 * s.band(s.noise(d), 200, 900) * (0.6 + 0.4 * np.sin(ph)))


def cart_roll(i):
    """Petla: wozek na nierownej drodze, jedno kolko piszczy."""
    d = 3.0
    t = s.times(d)
    rattle = place(d, [(rand(0, d - 0.06), modal([rand(900, 1500), rand(2100, 3200)], [0.012, 0.01], [1, 0.7], 0.05) * rand(0.1, 0.6)) for _ in range(70)])
    squeak = np.sin(2 * np.pi * np.cumsum(1900 + 260 * np.sin(2 * np.pi * 2.0 * t)) / s.SR) * np.clip(np.sin(2 * np.pi * 2.0 * t), 0, 1) ** 4
    return seamless(rattle + 0.18 * squeak + 0.5 * s.band(s.noise(d), 120, 700))


def seamless(x, seconds=0.4):
    """Zakladka: koniec petli przechodzi plynnie w poczatek."""
    n = int(seconds * s.SR)
    ramp = np.sqrt(np.linspace(0, 1, n))
    out = x[:-n].copy()
    out[:n] = out[:n] * ramp + x[-n:] * ramp[::-1]
    return out


def wind(i):
    d = 12.0
    level = 0.55 + 0.45 * smooth_noise(d, 0.6)
    return seamless(s.band(s.noise(d), 130, 480) * level + 0.35 * s.band(s.noise(d), 500, 1300) * level ** 2, 2.0)


def crickets(i):
    d = 8.0
    t = s.times(d)
    out = np.zeros(len(t))
    for _ in range(5):
        f, rate, start = rand(4100, 5000), rand(2.4, 3.4), rand(0, 1)
        song = np.clip(np.sin(2 * np.pi * (rate * t + start)), 0, 1) ** 0.5
        out += np.sin(2 * np.pi * f * t) * np.clip(np.sin(2 * np.pi * rand(38, 46) * t), 0, 1) * song * rand(0.3, 1.0)
    return seamless(out, 1.0)


def rain(i):
    d = 8.0
    drops = place(d, [(rand(0, d - 0.03), s.band(s.noise(0.02), rand(1500, 3000), rand(4000, 9000)) * np.exp(-s.times(0.02) / 0.003) * rand(0.1, 0.7)) for _ in range(700)])
    return seamless(0.35 * s.band(s.noise(d), 700, 9000) + drops, 1.0)


def thunder(i):
    d = 4.5
    t = s.times(d)
    roll = s.low(s.noise(d), 160) * np.abs(smooth_noise(d, 5)) * np.exp(-t / 1.5) * 3
    crack = s.band(s.noise(d), 200, 3000) * np.exp(-t / 0.09)
    return roll + 0.6 * crack


def scratch(i):
    # Moneta po zdrapce: krotkie, szorstkie pociagniecia raz w jedna, raz w druga strone.
    d = 2.4
    strokes = []
    for k in range(int(d / 0.12)):
        long = rand(0.09, 0.12)
        low = 2600 if k % 2 else 1900
        strokes.append((k * 0.12, s.band(s.noise(long), low, low + 5200) * np.sin(np.pi * np.linspace(0, 1, int(long * s.SR))) ** 0.6 * rand(0.7, 1.0)))
    return seamless(place(d, strokes) * (0.75 + 0.25 * smooth_noise(d, 240)), 0.24)


def fridge(i):
    d = 4.0
    t = s.times(d)
    return seamless(sum(np.sin(2 * np.pi * 50 * k * t + k) / k for k in (1, 2, 3, 4, 6)) + 0.2 * s.band(s.noise(d), 100, 600))


# --- Belkot mieszkancow ---------------------------------------------------------------------------

#: Rezonanse gardla dla samoglosek (doroslego mezczyzny).
VOWELS = {"a": (750, 1250, 2500), "o": (480, 880, 2400), "e": (560, 1750, 2500), "u": (330, 740, 2200), "i": (290, 2150, 2950), "y": (380, 1500, 2450)}
#: Sylaby: szeleszczace, bo po polsku.
SYLLABLES = ["sza", "cze", "po", "ni", "rzy", "ko", "wa", "sie", "to", "ma", "dy", "le", "gu", "tra"]


def syllable(i, pitch, size, breath, rough, shake=0.0):
    """Jedna sylaba. `size` skraca gardlo (kobieta 1.17), `rough` to chrypka, a `shake` drzenie starego glosu."""
    text = SYLLABLES[i]
    vowel, head = text[-1], text[:-1]
    d = rand(0.13, 0.17)
    f0 = curve(d, [(0, pitch * rand(0.98, 1.08)), (0.4, pitch * rand(1.0, 1.1)), (1, pitch * rand(0.86, 0.95))])
    if shake:
        f0 = f0 * (1 + shake * np.sin(2 * np.pi * 7.5 * s.times(d) + rand(0, 6)))
    f1, f2, f3 = (f * size for f in VOWELS[vowel])
    body = voice(f0, [(f1, 110, 1.0), (f2, 150, 0.7), (f3, 260, 0.35)], breath, rough)
    if head in ("m", "n"):
        # Najpierw mruczy przez nos.
        hum = voice(f0, [(260 * size, 90, 1.2), (1100, 160, 0.15)], breath, rough)
        mix = curve(d, [(0, 0), (0.28, 0.05), (0.42, 1), (1, 1)])
        body = body * mix + hum * (1 - mix)
    if head in ("w", "l", "tr"):
        body = body * curve(d, [(0, 0.25), (0.3, 0.6), (0.45, 1), (1, 1)])
    if head == "tr":
        body = body * (1 - 0.55 * (np.sin(2 * np.pi * 27 * s.times(d)) > 0) * curve(d, [(0, 1), (0.5, 0.6), (0.6, 0), (1, 0)]))
    body = body * curve(d, [(0, 0), (0.1, 1), (0.65, 0.9), (1, 0)])
    parts = [(0.0, body)]
    hiss = {"sz": (2200, 5200, 0.085), "cz": (2600, 5600, 0.06), "rz": (2000, 4600, 0.06), "si": (4200, 8200, 0.08)}.get(head)
    if hiss:
        low, high, long = hiss
        parts = [(0.0, 0.42 * s.band(s.noise(long), low, high) * np.sin(np.pi * np.linspace(0, 1, int(long * s.SR))) ** 0.5), (long * 0.7, body)]
    elif head in ("p", "k", "t", "d", "g", "tr"):
        low, high = {"p": (300, 1500), "k": (1200, 3200), "g": (700, 2200)}.get(head, (2200, 5200))
        parts = [(0.0, 0.5 * s.band(s.noise(0.02), low, high) * np.exp(-s.times(0.02) / 0.006)), (0.014, body)]
    return place(0.25, parts)


#: plik -> (funkcja, ile wersji, szczyt glosnosci, folder)
SOUNDS = {
    "can_pick": (can_pick, 5, 0.7, "game"), "can_drop": (can_drop, 3, 0.7, "game"), "can_crush": (can_crush, 3, 0.7, "game"), "can_open": (can_open, 2, 0.6, "game"),
    "glass_pick": (glass_pick, 3, 0.6, "game"), "bag": (bag, 3, 0.5, "game"), "gulp": (gulp, 3, 0.8, "game"),
    "burp_small": (lambda i: burp(rand(0.35, 0.5), i), 3, 0.7, "game"), "burp_big": (lambda i: burp(rand(1.1, 1.7), i), 3, 0.9, "game"),
    "eat": (eat, 3, 0.6, "game"), "hiccup": (hiccup, 3, 0.7, "game"), "snore": (snore, 2, 0.7, "game"),
    "coins": (coins, 3, 0.6, "game"), "register": (register, 1, 0.8, "game"), "shop_bell": (shop_bell, 1, 0.6, "game"),
    "chop": (chop, 4, 0.9, "game"), "whistle": (whistle, 1, 0.8, "game"), "stamp": (stamp, 2, 0.9, "game"), "hey": (hey, 3, 0.6, "game"), "clap": (clap, 4, 0.7, "game"), "clink": (clink, 3, 0.8, "game"), "cell_door": (cell_door, 1, 0.9, "game"),
    "page": (page, 2, 0.7, "game"), "dice": (dice, 3, 0.7, "game"), "card": (card, 3, 0.6, "game"), "whoosh": (whoosh, 3, 0.6, "game"), "pop": (pop, 2, 0.6, "game"),
    "tumble": (tumble, 3, 0.9, "game"), "heartbeat": (heartbeat, 1, 0.9, "game"), "splash": (splash, 2, 0.7, "game"),
    "bark": (bark, 4, 0.9, "game"), "cluck": (cluck, 4, 0.7, "game"), "squawk": (squawk, 3, 0.8, "game"), "rooster": (rooster, 1, 0.8, "game"),
    "meow": (meow, 3, 0.7, "game"), "bleat": (bleat, 3, 0.8, "game"), "clatter": (clatter, 1, 0.8, "game"), "flutter": (flutter, 3, 0.7, "game"), "purr_loop": (purr, 1, 0.8, "ambient"),
    "voice_man": (lambda i: syllable(i, 118, 1.0, 0.05, 0.03), 14, 0.7, "voice"), "voice_woman": (lambda i: syllable(i, 205, 1.17, 0.07, 0.02), 14, 0.7, "voice"),
    "voice_gruff": (lambda i: syllable(i, 98, 0.96, 0.16, 0.16), 14, 0.7, "voice"), "voice_granny": (lambda i: syllable(i, 235, 1.12, 0.12, 0.08, 0.05), 14, 0.7, "voice"),
    "frog": (frog, 3, 0.6, "ambient"), "bird": (chirp, 5, 0.5, "ambient"), "church_bell": (church_bell, 1, 0.9, "ambient"),
    "horn": (horn, 1, 0.8, "ambient"), "thunder": (thunder, 2, 0.9, "ambient"),
    "engine_loop": (engine, 1, 0.8, "ambient"), "cart_loop": (cart_roll, 1, 0.7, "ambient"), "wind_loop": (wind, 1, 0.6, "ambient"),
    "crickets_loop": (crickets, 1, 0.5, "ambient"), "rain_loop": (rain, 1, 0.6, "ambient"), "fridge_loop": (fridge, 1, 0.5, "ambient"), "scratch_loop": (scratch, 1, 0.7, "ambient"),
}
