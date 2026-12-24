"""Maly syntezator: instrumenty, perkusja i efekty. Korzystaja z niego songs.py (muzyka) i sounds.py (odglosy).

Dzwiek to tablica numpy z liczbami od -1 do 1: mono (n,) albo stereo (n, 2). Czas w sekundach."""
import re

import numpy as np
import soundfile as sf
from scipy.signal import butter, fftconvolve, sosfilt

SR = 44100
rng = np.random.default_rng(2000)
STEPS = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def midi(name):
    """"C#5" -> 73."""
    letter, sign, octave = re.fullmatch(r"([A-G])([#b]?)(-?\d)", name).groups()
    return 12 * (int(octave) + 1) + STEPS[letter] + {"#": 1, "b": -1, "": 0}[sign]


def hz(note):
    return 440.0 * 2.0 ** ((note - 69) / 12.0)


def times(seconds):
    return np.arange(int(seconds * SR)) / SR


def envelope(seconds, attack, decay, sustain, release):
    """Glosnosc nuty: narasta, opada do `sustain` i po puszczeniu gasnie jeszcze przez `release`."""
    t = times(seconds + release)
    level = np.where(t < attack, t / max(attack, 1e-4), sustain + (1.0 - sustain) * np.exp(-(t - attack) / max(decay, 1e-4)))
    held = level[min(int(seconds * SR), len(level) - 1)]
    tail = t >= seconds
    level[tail] = held * np.exp(-(t[tail] - seconds) / (release / 5.0))
    level[-64:] *= np.linspace(1.0, 0.0, 64)
    return level


def phase(freq, t, vibrato=0.0, rate=5.5, delay=0.25, slide=0.0):
    """Faza oscylatora. `vibrato` w poltonach zaczyna sie po chwili, `slide` podjezdza z dolu do nuty."""
    bend = vibrato * np.sin(2 * np.pi * rate * t) * np.clip((t - delay) / 0.2, 0, 1) - slide * np.exp(-t / 0.025)
    return 2 * np.pi * np.cumsum(freq * 2.0 ** (bend / 12.0)) / SR


def harmonics(ph, freq, weights):
    """Suma skladowych harmonicznych ponizej granicy slyszalnosci, wiec nic nie piszczy falszywie."""
    out = np.zeros_like(ph)
    for k, weight in enumerate(weights, 1):
        if weight != 0.0 and k * freq < SR * 0.42:
            out += weight * np.sin(k * ph)
    return out


SAW = [1.0 / k for k in range(1, 41)]
SQUARE = [1.0 / k if k % 2 else 0.0 for k in range(1, 40)]
REED = [1.0, 0.75, 0.62, 0.5, 0.45, 0.3, 0.24, 0.18, 0.15, 0.12, 0.09, 0.07, 0.05, 0.04, 0.03, 0.02]


def low(x, cut, order=2):
    return sosfilt(butter(order, min(cut, SR * 0.45), "low", fs=SR, output="sos"), x, axis=0)


def high(x, cut, order=2):
    return sosfilt(butter(order, cut, "high", fs=SR, output="sos"), x, axis=0)


def band(x, bottom, top, order=2):
    return sosfilt(butter(order, [bottom, min(top, SR * 0.45)], "band", fs=SR, output="sos"), x, axis=0)


# --- Instrumenty: (nuta midi, sekundy) -> mono ------------------------------------------

def accordion(note, seconds):
    """Trzy lekko rozstrojone stroiki, stad falowanie."""
    env = envelope(seconds, 0.025, 0.4, 0.85, 0.07)
    t = np.arange(len(env)) / SR
    f = hz(note)
    out = sum(harmonics(phase(f * 2.0 ** (cents / 1200.0), t), f, REED) for cents in (-11, 0, 12))
    breath = 1.0 + 0.05 * np.sin(2 * np.pi * 5.2 * t)
    return 0.13 * out * env * breath


def clarinet(note, seconds):
    env = envelope(seconds, 0.03, 0.3, 0.8, 0.06)
    t = np.arange(len(env)) / SR
    f = hz(note)
    return 0.32 * harmonics(phase(f, t, 0.12, slide=0.3), f, [1.0, 0.05, 0.55, 0.05, 0.3, 0.04, 0.12, 0.02, 0.05]) * env


def lead(note, seconds):
    """Piszczacy klawisz weselny: dwie pily i kwadrat, z podjazdem."""
    env = envelope(seconds, 0.006, 0.25, 0.75, 0.09)
    t = np.arange(len(env)) / SR
    f = hz(note)
    out = sum(harmonics(phase(f * 2.0 ** (cents / 1200.0), t, 0.22, slide=0.8), f, SAW) for cents in (-7, 8))
    out += 0.6 * harmonics(phase(f, t, 0.22, slide=0.8), f, SQUARE)
    return 0.2 * low(out, 6500) * env


def sax(note, seconds):
    env = envelope(seconds, 0.05, 0.5, 0.8, 0.12)
    t = np.arange(len(env)) / SR
    f = hz(note)
    out = harmonics(phase(f, t, 0.3, 5.0, 0.3, slide=1.0), f, [1, 0.8, 0.7, 0.45, 0.4, 0.3, 0.2, 0.15, 0.1, 0.08, 0.06])
    out += 0.05 * band(rng.standard_normal(len(t)), 1500, 5000)
    return 0.22 * low(out, 3200) * env


def brass(note, seconds):
    env = envelope(seconds, 0.02, 0.12, 0.55, 0.06)
    t = np.arange(len(env)) / SR
    f = hz(note)
    out = sum(harmonics(phase(f * 2.0 ** (cents / 1200.0), t, slide=0.4), f, SAW[:18]) for cents in (-6, 6))
    return 0.17 * low(out, 4200) * env


def strings(note, seconds):
    env = envelope(seconds, 0.22, 1.0, 0.9, 0.35)
    t = np.arange(len(env)) / SR
    f = hz(note)
    out = sum(harmonics(phase(f * 2.0 ** (cents / 1200.0), t, 0.08, 4.0 + cents * 0.05), f, SAW[:24]) for cents in (-10, 1, 11))
    return 0.07 * low(out, 3400) * env


def epiano(note, seconds):
    env = envelope(seconds, 0.003, 0.9, 0.12, 0.3)
    t = np.arange(len(env)) / SR
    ph = 2 * np.pi * hz(note) * t
    return 0.42 * np.sin(ph + (1.3 * np.exp(-t / 0.35)) * np.sin(ph) + 0.25 * np.exp(-t / 0.05) * np.sin(14 * ph)) * env


def pluck(note, seconds):
    """Krotki dzwonek klawisza do arpeggio."""
    env = envelope(min(seconds, 0.12), 0.002, 0.09, 0.0, 0.12)
    t = np.arange(len(env)) / SR
    f = hz(note)
    return 0.3 * harmonics(2 * np.pi * f * t, f, SAW[:14]) * env


def guitar(note, seconds):
    """Struna szarpana (Karplus-Strong)."""
    length = int((seconds + 0.9) * SR)
    period = int(round(SR / hz(note)))
    burst = low(rng.uniform(-1, 1, period), 3800, 1)
    blocks = [burst]
    # Kazdy obieg struny to poprzedni, lekko stlumiony.
    for _ in range(length // period + 1):
        last = blocks[-1]
        blocks.append(0.994 * (0.5 * last + 0.5 * np.roll(last, 1)))
    out = np.concatenate(blocks)[:length]
    out[int(seconds * SR):] *= np.exp(-times(1.2)[: length - int(seconds * SR)] / 0.18)
    out[:40] *= np.linspace(0, 1, 40)
    return 0.55 * out


def synth_bass(note, seconds):
    env = envelope(seconds * 0.85, 0.004, 0.16, 0.55, 0.04)
    t = np.arange(len(env)) / SR
    f = hz(note)
    ph = 2 * np.pi * f * t
    out = harmonics(ph, f, SAW[:12]) + 0.7 * np.sin(ph)
    return 0.34 * low(out, 1100) * env


def tuba(note, seconds):
    env = envelope(seconds * 0.7, 0.02, 0.2, 0.6, 0.08)
    t = np.arange(len(env)) / SR
    f = hz(note)
    return 0.42 * harmonics(phase(f, t, slide=0.7), f, [1, 0.7, 0.45, 0.25, 0.14, 0.08, 0.04]) * env


def xylophone(note, seconds):
    env = envelope(0.05, 0.001, 0.07, 0.0, 0.2)
    t = np.arange(len(env)) / SR
    ph = 2 * np.pi * hz(note) * t
    return 0.45 * (np.sin(ph) + 0.35 * np.sin(3.93 * ph) * np.exp(-t / 0.02)) * env


FORMANTS = {"a": (750, 1250, 2600), "o": (480, 880, 2500), "e": (560, 1750, 2500), "i": (300, 2150, 2900)}


def choir(note, seconds, vowel="a"):
    """Kilka gardel spiewa samogloske. Kazde troche inaczej falszuje i spoznia sie z wibrato."""
    env = envelope(seconds, 0.05, 0.6, 0.85, 0.1)
    t = np.arange(len(env)) / SR
    f = hz(note)
    weights = [sum(np.exp(-((k * f - top) / (130 + top * 0.07)) ** 2) * gain for top, gain in zip(FORMANTS[vowel], (1.0, 0.6, 0.25))) + 0.12 / k for k in range(1, 30)]
    out = sum(harmonics(phase(f * 2.0 ** (cents / 1200.0), t, 0.28, 5.0 + cents * 0.02, 0.2, slide=1.2), f, weights) for cents in (-16, 2, 14))
    return 0.2 * out * env * (1 + 0.02 * rng.standard_normal(len(t)))


def singer(vowel):
    return lambda note, seconds: choir(note, seconds, vowel)


def power(note, seconds):
    """Gitara z przesterem: pryma, kwinta i oktawa razem w jeden piecyk."""
    env = envelope(seconds, 0.004, 1.2, 0.7, 0.06)
    t = np.arange(len(env)) / SR
    dry = sum(harmonics(phase(hz(note + step) * 1.0015, t), hz(note + step), SAW[:16]) * gain for step, gain in ((0, 1.0), (7, 0.8), (12, 0.6)))
    return 0.2 * low(high(np.tanh(2.6 * dry * env), 110), 3600, 3) * env ** 0.3


def solo_guitar(note, seconds):
    env = envelope(seconds, 0.01, 0.8, 0.8, 0.08)
    t = np.arange(len(env)) / SR
    return 0.24 * low(np.tanh(3.0 * harmonics(phase(hz(note), t, 0.35, 5.6, 0.2, slide=1.5), hz(note), SAW[:20]) * env), 3800) * env ** 0.4


# --- Perkusja ------------------------------------------------------------------------------

def noise(seconds):
    return rng.standard_normal(int(seconds * SR))


def kick():
    t = times(0.28)
    return 0.95 * np.sin(2 * np.pi * (48 * t + 5.2 * (1 - np.exp(-t / 0.028)))) * np.exp(-t / 0.11) + 0.12 * high(noise(0.28), 2500) * np.exp(-t / 0.004)


def snare():
    t = times(0.22)
    return 0.42 * band(noise(0.22), 900, 9000) * np.exp(-t / 0.055) + 0.4 * np.sin(2 * np.pi * 190 * t) * np.exp(-t / 0.05)


def clap():
    t = times(0.24)
    hits = sum(np.where(t >= d, np.exp(-(t - d) / 0.012), 0) for d in (0.0, 0.011, 0.022)) + np.where(t >= 0.03, np.exp(-(t - 0.03) / 0.07), 0)
    return 0.34 * band(noise(0.24), 900, 4200) * hits


def hat(open_hat=False):
    seconds = 0.26 if open_hat else 0.06
    return 0.2 * high(noise(seconds), 7000) * np.exp(-times(seconds) / (0.08 if open_hat else 0.016))


def tom(note):
    t = times(0.3)
    f = hz(note)
    return 0.6 * np.sin(2 * np.pi * (f * t + f * 0.02 * (1 - np.exp(-t / 0.03)))) * np.exp(-t / 0.11)


def crash():
    return 0.2 * high(noise(1.6), 4000) * np.exp(-times(1.6) / 0.45)


# --- Efekty --------------------------------------------------------------------------------

def stereo(x, pan=0.0):
    """pan: -1 lewo, 1 prawo."""
    if x.ndim == 2:
        return x
    angle = (pan + 1.0) * np.pi / 4.0
    return np.stack([x * np.cos(angle), x * np.sin(angle)], axis=1) * np.sqrt(2.0)


def reverb(x, seconds=1.4, wet=0.25, dark=5000):
    x = stereo(x)
    t = times(seconds)
    room = low(np.stack([noise(seconds), noise(seconds)], axis=1), dark) * np.exp(-6.0 * t / seconds)[:, None]
    room[: int(0.012 * SR)] = 0.0
    room /= np.sqrt((room ** 2).sum(axis=0))
    tail = np.stack([fftconvolve(x[:, i], room[:, i]) for i in (0, 1)], axis=1)
    out = tail * wet
    out[: len(x)] += x
    return out


def echo(x, delay, feedback=0.35, wet=0.3, repeats=4):
    """Echo odbija sie na przemian z lewej i z prawej."""
    x = stereo(x)
    step = int(delay * SR)
    out = np.zeros((len(x) + step * repeats, 2))
    out[: len(x)] += x
    for k in range(1, repeats + 1):
        side = x[:, ::-1] if k % 2 else x
        out[step * k: step * k + len(x)] += side * wet * feedback ** (k - 1)
    return out


def crush(x, amount=1.6):
    """Miekki limiter: podbija ciche, scina glosne."""
    return np.tanh(x * amount) / np.tanh(amount)


def normalize(x, peak=0.89):
    return x * peak / max(np.abs(x).max(), 1e-9)


def loudness(x, rms_db=-16.0, peak=0.93):
    """Wyrownuje glosnosc utworow wzgledem siebie."""
    x = x * 10 ** (rms_db / 20.0) / max(np.sqrt((x ** 2).mean()), 1e-9)
    over = np.abs(x).max() / peak
    return crush(x / over, min(over, 2.5)) * peak if over > 1.0 else x


def save(path, x, quality=0.4):
    """Zapisuje ogg. Kawalkami, bo koder gubi sie na dlugich plikach podanych naraz."""
    path.parent.mkdir(parents=True, exist_ok=True)
    channels = 1 if x.ndim == 1 else 2
    with sf.SoundFile(path, "w", SR, channels, "VORBIS", format="OGG", compression_level=1.0 - quality) as file:
        for start in range(0, len(x), SR):
            file.write(np.clip(x[start: start + SR], -1, 1))
    print("%-44s %5.1f s  %5.0f KB" % (path.name, len(x) / SR, path.stat().st_size / 1024))
