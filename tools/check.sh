#!/usr/bin/env bash
# Sprawdza gre bez okna, bez dzwieku i bez Steama: importuje projekt, laduje wszystkie skrypty i sceny,
# a potem rownolegle uruchamia testy z tests/game (solo, net, join, lost, life, trouble, quests, theft) i wszystkie skrypty
# tests/*/test_*.gd. Uruchom przed kazdym pushem.
# Uzycie: tools/check.sh [sciezka do Godota]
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

logs="$(mktemp -d)"
trap 'rm -rf "${logs:?}"' EXIT

SECONDS=0
echo "Import..."
# Import bez okna potrafi zwrocic blad mimo poprawnego wyniku, wiec licza sie bledy w logu i plik z klasami.
"$GODOT" --headless --path . --import > "$logs/import.log" 2>&1 || true
if [ ! -f .godot/global_script_class_cache.cfg ] || grep -E "SCRIPT ERROR|Parse Error|Failed loading|Can't load" "$logs/import.log"; then
	tail -30 "$logs/import.log"
	echo "NIEUDANE: import"
	exit 1
fi

tests=(load solo net join lost life trouble quests theft)
pids=()
port=$((24600 + RANDOM % 300 * 16))
for i in "${!tests[@]}"; do
	name="${tests[$i]}"
	"$GODOT" --headless --path . --audio-driver Dummy -- --no-steam --lang=pl --name=sedzia --auto-ready \
		--settings-path="$logs/$name.cfg" --port=$((port + i)) --test="$name" > "$logs/$name.log" 2>&1 &
	pids+=($!)
done

# Pojedyncze skrypty testow: same koncza sie kodem 0 albo 1.
for script in tests/*/test_*.gd; do
	[ -f "$script" ] || continue
	# test_base.gd to wspolna czesc testow z tests/game, a nie test.
	[ "$script" = tests/game/test_base.gd ] && continue
	name="$(basename "$script" .gd)"
	tests+=("$name")
	"$GODOT" --headless --path . --audio-driver Dummy --script "res://$script" -- --no-steam \
		--settings-path="$logs/$name.cfg" > "$logs/$name.log" 2>&1 &
	pids+=($!)
done

# Zawieszony test nie moze blokowac w nieskonczonosc.
( sleep 150; kill "${pids[@]}" ) > /dev/null 2>&1 &
watchdog=$!

failed=0
for i in "${!tests[@]}"; do
	name="${tests[$i]}"
	if wait "${pids[$i]}" && ! grep -q "SCRIPT ERROR" "$logs/$name.log"; then
		echo "OK        $name (${SECONDS} s od startu)"
	else
		failed=1
		echo "NIEUDANY  $name"
		grep -vE "^OK|^Godot Engine|^Steam:|^$" "$logs/$name.log" || true
	fi
done
kill "$watchdog" 2> /dev/null || true
wait "$watchdog" 2> /dev/null || true

[ "$failed" -eq 0 ] && echo "Wszystko dziala." || echo "Sa bledy, nie wypychaj na main."
exit "$failed"
