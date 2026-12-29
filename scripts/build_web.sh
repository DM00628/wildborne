#!/bin/sh
# Exports the game and assembles a complete static site in build/web.
set -e
D="$(cd "$(dirname "$0")/.." && pwd)"; O="$D/build/web"
rm -rf "$O"; mkdir -p "$O"
"$D/scripts/godot.sh" --headless --path "$D/game" --import >/dev/null 2>&1 || true
"$D/scripts/godot.sh" --headless --path "$D/game" --export-release Web "$O/index.html" 2>&1 | grep -E "ERROR|WARN" || true
[ -s "$O/index.wasm" ] && [ -s "$O/index.pck" ] || { echo "Export failed: engine or game data missing"; exit 1; }
node "$D/scripts/package_web.mjs" "$O"
