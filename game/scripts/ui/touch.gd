class_name TouchPad
extends Control
## Virtual stick on the left, camera drag on the right, context buttons under the right thumb.
var player: Player
var stick := -1
var origin := Vector2.ZERO
var at := Vector2.ZERO
var drags := {}
var held := {} # finger -> action
const BTN := { # action: [offset from bottom-right, radius, glyph]
	"jump": [Vector2(-92, -100), 50, "Leap"], "attack": [Vector2(-206, -78), 44, "Pounce"], "interact": [Vector2(-112, -216), 42, "Use"],
	"crouch": [Vector2(-226, -184), 34, "Sneak"], "sprint": [Vector2(-306, -96), 34, "Dash"], "scent": [Vector2(-44, -206), 30, "Scent"], "eat": [Vector2(-318, -184), 28, "Eat"]}
const TOP := {"pause": [Vector2(-40, 150), 24, "II"], "journal": [Vector2(-102, 150), 24, "J"]}

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE

func _where(a: String) -> Vector2:
	return size + BTN[a][0] if BTN.has(a) else Vector2(size.x, 0) + TOP[a][0]

func _hit(p: Vector2) -> String:
	for a in BTN.keys() + TOP.keys():
		var r: float = (BTN[a] if BTN.has(a) else TOP[a])[1]
		if p.distance_to(_where(a)) < r + 9: return a
	return ""

func _send(a: String, down: bool) -> void:
	var e := InputEventAction.new()
	e.action = a; e.pressed = down
	Input.parse_input_event(e)

func _input(e: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if e is InputEventScreenTouch:
		if e.pressed:
			var a := _hit(e.position)
			if a != "":
				held[e.index] = a
				if a == "sprint": # latch, so the thumb stays free
					_send(a, not Input.is_action_pressed(a)); held.erase(e.index)
				else: _send(a, true)
			elif e.position.x < size.x * .45 and stick < 0: stick = e.index; origin = e.position; at = origin
			else: drags[e.index] = true
		else:
			if held.has(e.index): _send(held[e.index], false); held.erase(e.index)
			if e.index == stick: stick = -1; player.touch_move = Vector2.ZERO
			drags.erase(e.index)
		queue_redraw()
	elif e is InputEventScreenDrag:
		if e.index == stick:
			at = e.position
			var d := (at - origin) / 78.0
			player.touch_move = d.limit_length(1.0) if d.length() > .14 else Vector2.ZERO
			queue_redraw()
		elif drags.has(e.index): player.look(e.relative * .0058 * Settings.sensitivity)

func release_all() -> void:
	for k in held: _send(held[k], false)
	if Input.is_action_pressed("sprint"): _send("sprint", false)
	held.clear(); drags.clear(); stick = -1
	if player: player.touch_move = Vector2.ZERO
	queue_redraw()

func _draw() -> void:
	var f := get_theme_default_font()
	var o := origin if stick >= 0 else Vector2(130, size.y - 130)
	draw_circle(o, 78, Color(Look.INK, .28)); draw_arc(o, 78, 0, TAU, 48, Color(Look.MOON, .35), 2, true)
	var k := o + ((at - origin).limit_length(78) if stick >= 0 else Vector2.ZERO)
	draw_circle(k, 32, Color(Look.MOON, .5))
	for a in BTN.keys() + TOP.keys():
		var b: Array = BTN[a] if BTN.has(a) else TOP[a]
		var p := _where(a)
		var on: bool = Input.is_action_pressed(a) or (a == "crouch" and player.crouching) or (a == "interact" and not player.target.is_empty())
		draw_circle(p, b[1], Color(Look.EMBER, .72) if on else Color(Look.INK, .45))
		draw_arc(p, b[1], 0, TAU, 40, Color(Look.MOON, .4), 2, true)
		draw_string(f, p + Vector2(-b[1], 5), b[2], HORIZONTAL_ALIGNMENT_CENTER, b[1] * 2, 15, Look.INK if on else Look.MOON)

func _process(_d: float) -> void:
	if visible and Engine.get_process_frames() % 8 == 0: queue_redraw()
