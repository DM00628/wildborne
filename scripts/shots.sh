#!/bin/sh
# Capture several game views in parallel. Usage: scripts/shots.sh outdir "name|commands|seconds" ...
D="$(cd "$(dirname "$0")/.." && pwd)"; O="$1"; shift; mkdir -p "$O"
n=0; for s in "$@"; do "$D/scripts/godot.sh" --path "$D/game" -s tests/shots.gd -- "$O" "$s" 2>&1 | grep -E "SCRIPT|ERROR|Parse|   at:" & n=$((n+1)); [ $((n%4)) -eq 0 ] && wait; done; wait
