#!/usr/bin/env bash
# Buduje muzyke i odglosy ze skryptow Pythona. Potrzebne biblioteki instaluje do tools/audio/.venv (poza gitem).
# Uzycie: tools/audio/build.sh                 wszystko
#         tools/audio/build.sh menu can_pick   tylko wybrane
set -euo pipefail
cd "$(dirname "$0")"

if [ ! -x .venv/bin/python ]; then
	python3 -m venv .venv
	.venv/bin/pip -q install numpy scipy soundfile
fi
.venv/bin/python build.py "$@"
