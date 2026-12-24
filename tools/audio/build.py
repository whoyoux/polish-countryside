"""Buduje muzyke i odglosy z tools/audio do assets/music i assets/sounds.

    tools/audio/build.sh                 wszystko
    tools/audio/build.sh menu can_pick   tylko wybrane"""
import sys
from pathlib import Path

import numpy as np

import songs
import sounds
import synth as s

ROOT = Path(__file__).resolve().parents[2]


def main(names):
    for name, (make, level) in songs.SONGS.items():
        if not names or name in names:
            # To samo ziarno daje ten sam plik, niezaleznie od tego, co powstalo wczesniej.
            s.rng = np.random.default_rng(2000)
            s.save(ROOT / "assets/music" / (name + ".ogg"), s.loudness(make(), level))
    for name, (make, variants, peak, folder) in sounds.SOUNDS.items():
        if not names or name in names:
            for i in range(variants):
                s.rng = np.random.default_rng([2000, i])
                x = s.high(np.asarray(make(i)), 35)
                if not name.endswith("_loop"):
                    x = sounds.fade(x)
                # Numer w nazwie jak w plikach Kenneya, bo GameSound sam szuka kolejnych wersji.
                s.save(ROOT / "assets/sounds" / folder / (name + ".ogg" if name.endswith("_loop") else "%s_%03d.ogg" % (name, i)), s.normalize(x, peak))


main(sys.argv[1:])
