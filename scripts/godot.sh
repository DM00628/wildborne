#!/bin/sh
# Runs the project-local Godot, or $GODOT when set (CI).
D="$(cd "$(dirname "$0")/.." && pwd)"
exec "${GODOT:-$D/tools/godot/Godot.app/Contents/MacOS/Godot}" "$@"
