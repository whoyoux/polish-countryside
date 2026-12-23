#!/usr/bin/env bash
# Buduje modele ze skryptow Blendera (tools/models/<folder>/<nazwa>.py) do assets/models/<folder>/<nazwa>.glb.
# Uzycie: tools/models/build.sh                 wszystkie modele
#         tools/models/build.sh props/bench     tylko wybrane
# Inny Blender: BLENDER=/sciezka/do/blendera tools/models/build.sh
set -euo pipefail
cd "$(dirname "$0")/../.."

BLENDER="${BLENDER:-}"
if [ -z "$BLENDER" ]; then
	if [ -x /Applications/Blender.app/Contents/MacOS/Blender ]; then
		BLENDER=/Applications/Blender.app/Contents/MacOS/Blender
	else
		BLENDER=blender
	fi
fi

log="$(mktemp)"
trap 'rm -f "$log"' EXIT
if ! "$BLENDER" -b --factory-startup --python-exit-code 1 \
	--python tools/models/build.py -- "$@" > "$log" 2>&1; then
	cat "$log"
	exit 1
fi
grep "^MODEL " "$log"
