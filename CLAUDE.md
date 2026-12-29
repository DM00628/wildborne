# Wildborne: working rules

Original 3D cat RPG. Godot 4.8, GDScript, Compatibility renderer, single-threaded web export.

## Commands (run from the repository root)
- `scripts/test.sh` unit, key-event and three full story playthroughs, about 20 seconds
- `scripts/build_web.sh` writes `build/web`; `node scripts/serve.mjs` serves it at localhost:8060 with production headers
- `scripts/shots.sh <dir> "name|command;command|seconds"` captures real game screenshots
- `scripts/browser_test.js`, `mobile_test.js`, `perf_test.js` are Playwright snippets; the local server must be running
- `node scripts/check_site.mjs <url>` compares a deployed site with `build/web`
- `scripts/godot.sh` runs `tools/godot`, or `$GODOT` if set

## Rules
1. Everything is original. Read the originality rule in WORLD_LORE.md before naming anything. Record any outside asset in ASSET_LICENSES.md first.
2. A feature is done when it has been seen working in the running game, not when the code looks right. Update TEST_PLAN.md with what was really checked.
3. No accounts, tracking, network calls or outside AI services in the game.
4. Ask the owner before downloading tools, creating accounts, spending money or publishing.
5. Content goes in `game/data`, not in code. `core/` never touches the scene.
6. Treat save files as untrusted input.
7. Never use `JavaScriptBridge.eval`; the page policy forbids it.
8. Never bind Ctrl; Ctrl+W closes the browser tab.
9. After changing shaders or vegetation, run `perf_test.js` against the budgets in ART_DIRECTION.md.
10. Run browser tests alone, not beside a build, and in a hidden browser so stray typing cannot reach them.

## Traps
- A Control added by code needs `set_anchors_and_offsets_preset`, or it collapses to zero size.
- Free a button only after `remove_child`, never while its signal is running.
- A background tab gets no frames, so the game freezes there. That is the browser, not a bug.
- Godot returns success after a failed export; the build script checks for the files.

Skills for each discipline are in `.claude/skills/`. Update CHANGELOG.md and TASKS.md with every milestone.
