extends Node
## Local persistence. On the web, user:// is backed by IndexedDB in the player's own browser.
var PATH := "user://wildborne_save.json"
var BACKUP := "user://wildborne_save.bak"

const VERSION := 1
var _timer := 0.0

## Tests use their own slot so they never touch a real player's save.
func use_slot(slot: String) -> void:
	PATH = "user://%s.json" % slot; BACKUP = "user://%s.bak" % slot

func exists() -> bool: return not _read(PATH).is_empty() or not _read(BACKUP).is_empty()

func save() -> bool:
	if not Game.clock_running: return false
	if FileAccess.file_exists(PATH) and not _read(PATH).is_empty():
		_write(BACKUP, FileAccess.get_file_as_string(PATH))
	_timer = 0.0
	return _write(PATH, JSON.stringify({"version": VERSION, "game": Game.to_dict(), "sim": Sim.to_dict()}))

func load_game() -> bool:
	var d := _read(PATH)
	if d.is_empty(): d = _read(BACKUP)
	if d.is_empty(): return false
	Game.from_dict(d.game)
	if not Story.stages.has(Game.stage): Game.stage = "free"
	Sim.from_dict(d.sim if d.get("sim") is Dictionary else {})
	return true

func summary() -> String:
	var d := _read(PATH)
	if d.is_empty(): d = _read(BACKUP)
	if d.is_empty(): return ""
	var p: Variant = d.game.get("profile")
	return "%s, day %d" % [str(p.get("name", "Fen")).left(16) if p is Dictionary else "Fen", int(d.game.get("day", 1))]

func erase() -> void:
	for p in [PATH, BACKUP]:
		if FileAccess.file_exists(p): DirAccess.remove_absolute(ProjectSettings.globalize_path(p) if not OS.has_feature("web") else p)

func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(path)) != OK: return {}
	var d: Variant = j.data
	if d is Dictionary and int(d.get("version", 0)) == VERSION and d.get("game") is Dictionary: return d
	return {}

func _write(path: String, text: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null: return false
	f.store_string(text)
	f.close()
	return true

## Saves as soon as play resumes; used at story beats so closing the tab never loses one.
func soon() -> void: _timer = 45.0

func _process(dt: float) -> void:
	if not Game.clock_running: return
	_timer += dt
	if _timer > 45.0: save()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED] and is_inside_tree():
		save()
