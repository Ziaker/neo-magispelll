#!/bin/bash
# Fotografa o prototipo em 1080 x 1920, uma execucao por vez (a maquina tem pouca memoria).
# Uso: tools/shot.sh <pasta/nome absoluto> <segundos,...> [table=0 scene=1 view=1 ...]
cd "$(dirname "$0")/.."
LOCK=/tmp/mesa-godot.lock
until mkdir "$LOCK" 2>/dev/null; do sleep 1; done
trap 'rmdir "$LOCK"' EXIT
OUT=$1; AT=$2; shift 2
for try in 1 2 3; do
	LOG=$(timeout 120 "/e/Exodus/Godot_v4.7.2-stable_win64_console.exe" --path . --resolution 360x640 --position 6000,200 -- demo=foto "at=$AT" "out=$OUT" "$@" 2>&1)
	echo "$LOG" | grep -E "ERROR|at: |Parse|error|WARNING" | head -20
	ls "$OUT-${AT##*,}.png" 2>/dev/null && exit 0
	echo "tentativa $try sem imagem: $(echo "$LOG" | tail -3)"
	sleep 2
done
exit 1
