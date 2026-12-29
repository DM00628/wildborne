class_name Fishing
extends Control
## Wait for the ripple to close, then strike. One button, generous window, gentler with practice.
signal finished(caught: bool)
var _t := 0.0
var _bite := 0.0
var _window := .8
var _live := false

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	visible = false

func begin() -> void:
	_t = 0.0; _bite = randf_range(1.6, 4.2); _window = .75 + .08 * Game.level("hunting")
	visible = true; _live = true

func _process(dt: float) -> void:
	if not _live: return
	_t += dt
	queue_redraw()
	if _t > _bite + _window: _end(false)

func _input(e: InputEvent) -> void:
	if not _live or _t < .25 or not e.is_pressed() or e.is_echo(): return
	if e is InputEventKey or e is InputEventMouseButton or e is InputEventScreenTouch or e is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
		_end(_t >= _bite)

func _end(ok: bool) -> void:
	_live = false; visible = false
	finished.emit(ok)

func _draw() -> void:
	var c := size * Vector2(.5, .46)
	var now := _t >= _bite
	var r := lerpf(120, 46, clampf(_t / _bite, 0, 1)) + sin(_t * 5) * 3
	draw_arc(c, 46, 0, TAU, 60, Look.EMBER if now else Color(Look.MOON, .5), 5 if now else 2, true)
	if not now: draw_arc(c, r, 0, TAU, 60, Color("#79c3e0"), 3, true)
	else: draw_circle(c, 40, Color(Look.EMBER, .55))
	draw_string(get_theme_default_font(), c + Vector2(-200, 170), "Strike!" if now else "Hold still. Strike when the ripple closes.", HORIZONTAL_ALIGNMENT_CENTER, 400, 22, Look.MOON)
