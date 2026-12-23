#!/usr/bin/env bash
# Uruchamia dwie kopie gry na tym komputerze, polaczone po IP (bez Steama):
# lewe okno to host, prawe to klient. Host zaczyna gre, gdy klient zglosi gotowosc.
# Uzycie: tools/run_two.sh [sciezka do Godota]
set -euo pipefail
cd "$(dirname "$0")/.."

GODOT="${1:-${GODOT:-}}"
if [ -z "$GODOT" ]; then
	if [ -x /Applications/Godot.app/Contents/MacOS/Godot ]; then
		GODOT=/Applications/Godot.app/Contents/MacOS/Godot
	else
		GODOT=godot
	fi
fi

# Osobne pliki ustawien, zeby kopie nie nadpisywaly sobie nawzajem.
settings="${TMPDIR:-/tmp}/polish-countryside"
mkdir -p "$settings"

"$GODOT" --path . --resolution 960x540 --position 0,40 -- \
	--no-steam --host --autostart=2 --name=Host --settings-path="$settings/host.cfg" &
host=$!
sleep 2
"$GODOT" --path . --resolution 960x540 --position 980,40 -- \
	--no-steam --join=127.0.0.1 --auto-ready --name=Klient --settings-path="$settings/client.cfg" &
client=$!

trap 'kill $host $client 2>/dev/null' EXIT
wait
