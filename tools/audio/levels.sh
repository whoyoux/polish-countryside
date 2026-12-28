#!/usr/bin/env bash
# Tabela glosnosci wszystkich dzwiekow (levels.py). Uzycie: tools/audio/levels.sh [nazwa...]
set -euo pipefail
cd "$(dirname "$0")"
if [ ! -x .venv/bin/python ]; then
	python3 -m venv .venv
	.venv/bin/pip -q install numpy scipy soundfile
fi
.venv/bin/python levels.py "$@"
