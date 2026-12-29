extends Node
## Player preferences. Stored apart from the save so a new game keeps them.
const PATH := "user://settings.json"
var master := 0.8
var music := 0.6
var sfx := 0.8
var sensitivity := 1.0
var invert_y := false
var quality := 2 # 0 low, 1 medium, 2 high
var text_scale := 1.0
var reduce_motion := false
var touch_ui := false

func _ready() -> void:
	touch_ui = DisplayServer.is_touchscreen_available() and is_mobile()
	quality = 0 if is_mobile() else 2
	if FileAccess.file_exists(PATH):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if d is Dictionary:
			apply_dict(d)

func is_mobile() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")

func apply_dict(d: Dictionary) -> void:
	master = _num(d, "master", master, 0.0, 1.0)
	music = _num(d, "music", music, 0.0, 1.0)
	sfx = _num(d, "sfx", sfx, 0.0, 1.0)
	sensitivity = _num(d, "sensitivity", sensitivity, 0.2, 3.0)
	quality = int(_num(d, "quality", quality, 0, 2))
	text_scale = _num(d, "text_scale", text_scale, 1.0, 1.5)
	invert_y = bool(d.get("invert_y", false) == true)
	reduce_motion = bool(d.get("reduce_motion", false) == true)

func _num(d: Dictionary, k: String, fallback: float, lo: float, hi: float) -> float:
	var v: Variant = d.get(k, fallback)
	return clampf(float(v), lo, hi) if (v is float or v is int) else fallback

func save() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"master": master, "music": music, "sfx": sfx, "sensitivity": sensitivity,
			"invert_y": invert_y, "quality": quality, "text_scale": text_scale, "reduce_motion": reduce_motion}))
	Bus.settings_changed.emit()
