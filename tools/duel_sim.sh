#!/usr/bin/env bash
# PvP balance lab: run bot-vs-bot duels in parallel, then build the report.
#   tools/duel_sim.sh [processes=20] [duels_per_process=250] [out_dir=build/duels]
# Each process plays its own duels (scripts/tests/duel_sim.gd) with its own seed.
# The report lands in <out_dir>/report.md.
set -e
cd "$(dirname "$0")/.."
PROCS=${1:-20}
EACH=${2:-250}
OUT=${3:-build/duels}
mkdir -p "$OUT"
rm -f "$OUT"/duels_*.jsonl
echo "running $PROCS x $EACH duels..."
for i in $(seq 1 "$PROCS"); do
	godot --headless --path . --fixed-fps 60 -- --duelsim --duels="$EACH" --seed="$i" --out="$PWD/$OUT/duels_$i.jsonl" \
		> "$OUT/log_$i.txt" 2>&1 &
done
wait
python3 tools/duel_report.py "$OUT" > "$OUT/report.md"
echo "report: $OUT/report.md"
