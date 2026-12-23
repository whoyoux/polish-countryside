#!/usr/bin/env bash
# Zrzut modelu z kilku stron, a postaci w pozach z gry, w swietle takim jak w grze. Na chwile otwiera okno.
# Uzycie: tools/models/preview.sh props/bench plik.png
set -euo pipefail
if [ $# -ne 2 ]; then
	echo "Uzycie: tools/models/preview.sh <folder/nazwa> <plik.png>"
	exit 1
fi
shot="$(cd "$(dirname "$2")" && pwd)/$(basename "$2")"
cd "$(dirname "$0")/../.."

GODOT="${GODOT:-}"
if [ -z "$GODOT" ]; then
	if [ -x /Applications/Godot.app/Contents/MacOS/Godot ]; then
		GODOT=/Applications/Godot.app/Contents/MacOS/Godot
	else
		GODOT=godot
	fi
fi

if [ ! -f "assets/models/$1.glb" ]; then
	echo "Nie ma modelu $1. Zbuduj go: tools/models/build.sh $1"
	exit 1
fi
rm -f "$shot"
log="$(mktemp)"
trap 'rm -f "$log"' EXIT
"$GODOT" --headless --path . --import > /dev/null 2>&1 || true
"$GODOT" --path . --audio-driver Dummy --resolution 320x240 --script res://tools/models/preview.gd -- "$1" "$shot" > "$log" 2>&1 || true
if [ ! -f "$shot" ]; then
	cat "$log"
	exit 1
fi
grep -E "SCRIPT ERROR|^ERROR" "$log" || true
echo "Zapisany: $shot"
