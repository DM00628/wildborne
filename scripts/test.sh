#!/bin/sh
# Runs unit tests, the key-event test and all three story playthroughs side by side. Exits non-zero on any failure.
D="$(cd "$(dirname "$0")/.." && pwd)"; T="$D/test-results"; mkdir -p "$T"; G="$D/scripts/godot.sh"
# Each run is capped (LIMIT seconds, 75 by default) so a broken script can never hang the suite.
run() { n="$1"; shift; perl -e 'alarm shift; exec @ARGV' "${LIMIT:-75}" "$G" --headless --path "$D/game" "$@" > "$T/$n.log" 2>&1; echo $? > "$T/$n.code"; }
"$G" --headless --path "$D/game" --import > "$T/import.log" 2>&1
run unit res://tests/unit.tscn &
run keys --fixed-fps 60 res://tests/keys.tscn &
for r in truth secret exposed; do run "$r" --fixed-fps 60 res://tests/playthrough.tscn -- "$r" & done
wait
bad=0
for n in unit keys truth secret exposed; do
  grep -hE "^UNIT|^KEYS|^PLAYTHROUGH|FAIL|SCRIPT ERROR|Parse Error" "$T/$n.log" | head -20
  [ "$(cat "$T/$n.code")" = 0 ] || { bad=1; echo "  $n exited $(cat "$T/$n.code"); see test-results/$n.log"; }
  grep -q "SCRIPT ERROR" "$T/$n.log" && bad=1
done
exit $bad
