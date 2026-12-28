"""Mierzy glosnosc plikow z assets/music i assets/sounds razem z decybelami, ktore ustawia gra.

    tools/audio/levels.sh             wszystko
    tools/audio/levels.sh bark walk   tylko nazwy, ktore zawieraja ktorys napis

Kolumny: M to najglosniejsze 0,4 s (tak ucho ocenia krotki odglos), I to srednia calego pliku (dla muzyki i petli),
obie w LUFS, a szczyt w dBFS. "w grze" to M albo I razem z LEVELS_DB: tyle slychac przy samym uchu, przed suwakami.
Rozrzut to roznica M miedzy wersjami jednego odglosu."""
import re
import sys
from collections import defaultdict
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy.signal import lfilter, resample_poly

ROOT = Path(__file__).resolve().parents[2]
SR = 48000
# Filtr K z ITU-R BS.1770 dla 48 kHz.
SHELF = ([1.53512485958697, -2.69169618940638, 1.19839281085285], [1, -1.69065929318241, 0.73248077421585])
RUMBLE = ([1.0, -2.0, 1.0], [1, -1.99004745483398, 0.99007225036621])


def lufs(power):
    return -0.691 + 10 * np.log10(np.maximum(power, 1e-12))


def measure(path):
    """(M, I, szczyt). Plik mono gra z obu glosnikow, wiec liczy sie podwojnie."""
    x, rate = sf.read(path, always_2d=True)
    peak = 20 * np.log10(max(np.abs(x).max(), 1e-9))
    if rate != SR:
        x = resample_poly(x, SR, rate, axis=0)
    if x.shape[1] == 1:
        x = np.repeat(x, 2, axis=1)
    window = int(SR * 0.4)
    x = np.pad(x, ((window, window), (0, 0)))
    energy = np.concatenate([[0.0], np.cumsum((lfilter(*RUMBLE, lfilter(*SHELF, x, axis=0), axis=0) ** 2).sum(axis=1))])
    starts = np.arange(0, len(x) - window, window // 4)
    blocks = (energy[starts + window] - energy[starts]) / window
    loud = blocks[lufs(blocks) > -70]
    if len(loud) == 0:
        return -70.0, -70.0, peak
    loud = loud[lufs(loud) > lufs(loud.mean()) - 10]
    return lufs(blocks.max()), lufs(loud.mean()), peak


def game_levels():
    """Nazwa odglosu -> [(rodzaj, decybele)] z game_sound.gd i ui_sound.gd."""
    found = defaultdict(list)
    for file, folder in [("scripts/core/game_sound.gd", "game"), ("scripts/ui/ui_sound.gd", "ui")]:
        code = (ROOT / file).read_text()
        files, levels = [re.search(r"const %s := \{(.*?)\n\}" % name, code, re.S).group(1) for name in ("FILES", "LEVELS_DB")]
        levels = dict(re.findall(r"(?:Kind|Cue)\.(\w+): (-?[\d.]+)", levels))
        for kind, name in re.findall(r'(?:Kind|Cue)\.(\w+): "([\w.]+)"', files):
            found[folder, name.removesuffix(".ogg")].append((kind, float(levels[kind])))
    return found


def main(wanted):
    levels = game_levels()
    groups = defaultdict(list)
    for path in sorted((ROOT / "assets").glob("music/*.ogg")) + sorted((ROOT / "assets/sounds").glob("*/*.ogg")):
        name = re.sub(r"_\d{3}$", "", path.stem)
        if not wanted or any(part in name for part in wanted):
            groups[path.parent.name, name].append(measure(path))
    print("%-10s %-20s %3s %7s %7s %7s %7s  %s" % ("folder", "odglos", "ile", "M", "I", "szczyt", "rozrzut", "w grze"))
    for (folder, name), rows in groups.items():
        m, i, peak = np.array(rows).T
        heard = "  ".join("%s %+.0f dB = %.1f" % (kind, db, m.mean() + db) for kind, db in levels.get((folder, name), []))
        print("%-10s %-20s %3d %7.1f %7.1f %7.1f %7.1f  %s" % (folder, name, len(rows), m.mean(), i.mean(), peak.max(), m.max() - m.min(), heard))


main(sys.argv[1:])
