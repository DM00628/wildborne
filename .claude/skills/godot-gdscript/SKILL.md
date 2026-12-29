---
name: godot-gdscript
description: "Godot 4 and GDScript for Wildborne. Use when writing or changing any .gd, .tscn or project setting."
---

# Godot 4 and GDScript

## Purpose
Write GDScript that is typed, small and safe in a single-threaded web build.

## Workflow
1. Read the neighbouring script and match it.
2. Put pure logic in `core/`, scene work elsewhere; signal through `Bus`.
3. Check engine behaviour in the official 4.8 documentation, not from memory.
4. Run the tests, then look at the game.

## Technical standards
- Type every parameter and return value.
- No threads, no C#, no Forward+ features, no `JavaScriptBridge.eval`.
- Use `set_anchors_and_offsets_preset` for Controls made in code.
- `remove_child` before `queue_free` when freeing inside a signal.

## Validation
- `scripts/test.sh` passes with no SCRIPT ERROR in `test-results/`.
- The web build starts.

## Tools
`scripts/godot.sh`, https://docs.godotengine.org/en/stable/
