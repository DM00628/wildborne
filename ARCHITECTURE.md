# Architecture

Godot 4.8, GDScript, Compatibility renderer (WebGL 2), single-threaded WebAssembly.

## Decisions

| Decision | Why | Cost |
|---|---|---|
| Compatibility renderer | The only renderer Godot exports to the web | No volumetric fog or compute |
| No threads | Works on any static host with no isolation headers | Work must be spread over frames |
| GDScript | C# has no web export in Godot 4 | Slower than native; keep per-frame loops small |
| Meshes, animation and sound made by code | Original by construction, tiny download, no Blender needed | Less detail than sculpted art |
| Story as JSON with small string rules | Writers can change it without code; the tests walk all of it | Rules must stay simple |
| Minds separate from bodies | Testable without graphics; the world lives when unseen | Two representations to keep in step |
| Engine stored as gzip `engine.bin` | 32 MB engine exceeds Cloudflare Pages' 25 MiB file limit; now 9.5 MB | Needs `DecompressionStream` (Safari 16.4+, Firefox 113+) |

## Map

```
game/
  data/            characters.json, story.json
  scripts/core/    autoloads and pure logic
  scripts/world/   terrain, scatter, places, sky
  scripts/actors/  cat model, player, NPC bodies, prey, fox
  scripts/ui/      HUD, dialogue, menus, touch, fishing
  scripts/audio/   music and ambience
  scripts/main.gd  game states; joins the parts
  shaders/  assets/audio/  icons/
  tests/           unit, key events, full playthroughs, screenshots
  web/             page shell, loader, service worker, headers
scripts/           build, test, serve and check commands
```

## Autoloads, in load order
`Bus` (signals) → `Settings` → `Game` (player state and clock) → `Sim` (minds and larder) → `Story` (stages, conditions, effects) → `Saves` → `Audio`.

Systems talk through `Bus`. Nothing in `core/` reaches into the scene.

## Game states
`main.gd`: boot, menu, create, play, talk, paused, fishing, fade. The clock runs only in play.

## Story data
A stage has text, a target, and optionally the event that ends it. A dialogue node has a speaker, text, and choices with `if` conditions and `do` effects. Conditions and effects are listed in `story.gd` (`test` and `run`); an unknown word raises an error, and the unit tests visit every reachable node.

## Saves
JSON in `user://` (IndexedDB on the web): version, `Game.to_dict()`, `Sim.to_dict()`. Written every 45 seconds, at each story step, on pause and on losing focus. The previous good file is kept as a backup. Loading treats the file as untrusted: every field is type-checked, clamped or replaced by a default. When the format changes, raise `VERSION` in `saves.gd` and add a migration; at present other versions are ignored.

## Rendering
Vegetation is grouped into MultiMesh chunks. Quality levels change shadows, render scale, antialiasing, grass density, and on Low the distance at which trees disappear into haze. Phones start on Low.

## Web package
`build_web.sh` exports, then `package_web.mjs` compresses the engine, hashes the content into a version, and writes the service worker's file list. The worker stores one complete version, so old and new files never mix. Updates wait for the player to press Reload.

## Debug bridge
Only with `?debug=1`: `window.wb("command")` and `window.wbState`. Commands are in `debug_command()` in `main.gd`. A player can use it to cheat in their own single-player game and nothing more.
