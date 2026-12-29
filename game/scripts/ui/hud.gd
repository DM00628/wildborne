class_name Hud
extends Control
## In-play display: needs, objective, compass, prompt, toasts, prey awareness.
var player: Player
var prompt: Label
var title: Label
var objective: Label
var place: Label
var toasts: VBoxContainer
var hint: Label
var _place_t := 0.0
var _needs: Control
var _over: Control
var _box: VBoxContainer

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_over = Control.new(); _over.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _over.mouse_filter = MOUSE_FILTER_IGNORE
	_over.draw.connect(_draw_over); add_child(_over)
	_box = VBoxContainer.new()
	_box.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	_box.offset_left = -372; _box.offset_right = -24; _box.offset_top = 22
	_box.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_box)
	title = Look.shade(Look.label("", 17, Look.EMBER)); title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	objective = Look.shade(Look.label("", 16, Look.MOON, true)); objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_box.add_child(title); _box.add_child(objective)
	place = Look.shade(Look.label("", 38)); place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	place.set_anchors_and_offsets_preset(PRESET_CENTER_TOP); place.offset_left = -400; place.offset_right = 400; place.offset_top = 110
	add_child(place)
	prompt = Look.label("", 19)
	prompt.add_theme_stylebox_override("normal", Look.box(Color(Look.INK, .82), 16, 18))
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM); prompt.grow_horizontal = GROW_DIRECTION_BOTH
	prompt.offset_top = -118; prompt.offset_bottom = -72
	prompt.visible = false
	add_child(prompt)
	hint = Look.shade(Look.label("", 15, Look.MIST)); hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM); hint.grow_horizontal = GROW_DIRECTION_BOTH; hint.offset_top = -46; hint.offset_bottom = -20
	add_child(hint)
	toasts = VBoxContainer.new()
	toasts.set_anchors_and_offsets_preset(PRESET_TOP_LEFT); toasts.position = Vector2(24, 150); toasts.custom_minimum_size.x = 380
	toasts.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(toasts)
	Bus.toast.connect(toast)
	Bus.objective_changed.connect(refresh)
	Bus.region_entered.connect(func(r): place.text = Terrain.PLACES[r].name; _place_t = 4.0)
	refresh()

func refresh() -> void:
	var s := Story.current()
	title.text = s.title; objective.text = s.text
	if Game.stage == "earn": objective.text += "\nLarder %d of 2   Sunwort %s" % [mini(2, int(Game.flags.get("shared", 0))), "delivered" if Game.flags.get("gave_herbs", false) else "%d of 3" % mini(3, int(Game.items.sunwort))]
	elif Game.stage == "decide": objective.text += "\nSunwort %d of 2   Food %d of 1" % [mini(2, int(Game.items.sunwort)), mini(1, int(Game.items.prey) + int(Game.items.fish))]

func toast(text: String, kind := "info") -> void:
	var l := Look.label(text, 17, Look.MOON, true)
	l.custom_minimum_size.x = 380
	var c: Color = {"good": Look.MOSS, "warn": Look.ROSE, "skill": Look.EMBER, "whisper": Color("#8ff0dd"), "world": Color("#b7a9e8")}.get(kind, Look.MIST)
	var b := Look.box(Color(Look.INK, .86), 14, 16)
	b.border_color = c; b.border_width_left = 0; b.border_width_bottom = 2
	l.add_theme_stylebox_override("normal", b)
	toasts.add_child(l)
	while toasts.get_child_count() > 4: toasts.get_child(0).free()
	if kind in ["good", "skill"]: Audio.play("good", -12)
	var t := l.create_tween()
	t.tween_interval(3.6 + text.length() * .045); t.tween_property(l, "modulate:a", 0.0, .5); t.tween_callback(l.queue_free)

func set_prompt(t: Dictionary) -> void:
	if t.is_empty(): prompt.visible = false; return
	prompt.visible = true
	prompt.text = t.prompt if Settings.touch_ui else "E    " + t.prompt

func _process(dt: float) -> void:
	_place_t = maxf(0, _place_t - dt)
	place.modulate.a = clampf(minf(_place_t, 4.0 - _place_t) * 1.6, 0, 1)
	_over.queue_redraw()

func _meter(at: Vector2, v: float, c: Color, icon: int) -> void:
	var o := _over
	var r := 21.0
	var low := v < .22
	var beat := (.5 + .5 * sin(Time.get_ticks_msec() * .006)) if low and not Settings.reduce_motion else 0.0
	o.draw_circle(at, r + 5, Color(Look.INK, .72))
	o.draw_arc(at, r, 0, TAU, 40, Color(1, 1, 1, .13), 4.5, true)
	var cc := Look.ROSE.lerp(c, .25) if low else c
	o.draw_arc(at, r, -PI / 2, -PI / 2 + TAU * maxf(.01, v), 40, cc.lightened(beat * .5), 4.5, true)
	match icon:
		0: # heart
			o.draw_circle(at + Vector2(-4, -3), 5, cc); o.draw_circle(at + Vector2(4, -3), 5, cc)
			o.draw_colored_polygon([at + Vector2(-8.6, -1), at + Vector2(8.6, -1), at + Vector2(0, 9)], cc)
		1: # fish
			o.draw_colored_polygon([at + Vector2(-9, 0), at + Vector2(-2, -5), at + Vector2(5, 0), at + Vector2(-2, 5)], cc)
			o.draw_colored_polygon([at + Vector2(3, 0), at + Vector2(10, -5), at + Vector2(10, 5)], cc)
		2: # drop
			o.draw_circle(at + Vector2(0, 3), 6, cc); o.draw_colored_polygon([at + Vector2(-5.4, 1), at + Vector2(0, -10), at + Vector2(5.4, 1)], cc)
		3: # moon
			o.draw_circle(at, 8, cc); o.draw_circle(at + Vector2(4, -3), 7, Color(Look.INK))
		4: # flame
			o.draw_colored_polygon([at + Vector2(-6, 3), at + Vector2(-3, -3), at + Vector2(0, -10), at + Vector2(4, -2), at + Vector2(6, 3), at + Vector2(0, 9)], cc)

func _draw_over() -> void:
	if player == null: return
	var o := _over
	var vals := [[Game.health / 100, Color("#ef8a76")], [Game.food / 100, Look.EMBER], [Game.water / 100, Color("#79c3e0")], [Game.energy / 100, Color("#c3b5f0")], [Game.warmth / 100, Color("#ffd27a")]]
	for i in 5: _meter(Vector2(48 + i * 58, 50), vals[i][0], vals[i][1], i)
	var font := get_theme_default_font()
	var line := "Day %d   %02d:%02d   %s, %s" % [Game.day, int(Game.hour), int(fposmod(Game.hour, 1.0) * 60), Game.season_name(), {"clear": "clear", "mist": "misty", "cloud": "overcast", "rain": "raining"}[Game.weather]]
	o.draw_string_outline(font, Vector2(26, 102), line, HORIZONTAL_ALIGNMENT_LEFT, -1, int(15 * Settings.text_scale), 7, Color(Look.INK, .72))
	o.draw_string(font, Vector2(26, 102), line, HORIZONTAL_ALIGNMENT_LEFT, -1, int(15 * Settings.text_scale), Look.MOON)
	var carry := []
	for k in ["prey", "fish", "sunwort"]:
		if int(Game.items[k]) > 0: carry.append("%s %d" % [Game.ITEMS[k], Game.items[k]])
	if Game.injury > 0: carry.append("Sprained paw")
	if carry: 
		o.draw_string_outline(font, Vector2(26, 127), "   ".join(carry), HORIZONTAL_ALIGNMENT_LEFT, -1, int(15 * Settings.text_scale), 7, Color(Look.INK, .72))
		o.draw_string(font, Vector2(26, 127), "   ".join(carry), HORIZONTAL_ALIGNMENT_LEFT, -1, int(15 * Settings.text_scale), Look.EMBER)
	_compass(font)
	var cam := player.cam
	if Game.stamina < 99:
		var s := cam.unproject_position(player.position + Vector3(0, .9, 0)) + Vector2(70, 0)
		o.draw_arc(s, 15, -PI / 2, PI * 1.5, 30, Color(0, 0, 0, .35), 6, true)
		o.draw_arc(s, 15, -PI / 2, -PI / 2 + TAU * Game.stamina / 100, 30, Look.MOSS if Game.stamina > 25 else Look.ROSE, 4, true)
	for p in player.fauna.prey:
		if p.visible and p.alert > .08 and p.position.distance_to(player.position) < 16 and not cam.is_position_behind(p.position):
			var s := cam.unproject_position(p.position + Vector3(0, .75, 0))
			var c := Look.MOON.lerp(Look.ROSE, p.alert)
			o.draw_arc(s, 9, PI, TAU, 14, Color(0, 0, 0, .5), 6, true)
			o.draw_arc(s, 9, PI, PI + PI * minf(1, p.alert), 14, c, 4, true)

func _compass(font: Font) -> void:
	var o := _over
	var c := Vector2(size.x * .5, 34)
	o.draw_line(c + Vector2(-150, 12), c + Vector2(150, 12), Color(Look.MOON, .35), 2, true)
	for d in [["N", 0.0], ["E", -PI / 2], ["S", PI], ["W", PI / 2]]:
		var a := angle_difference(player.yaw, d[1])
		if absf(a) < 1.1:
			o.draw_string_outline(font, c + Vector2(-a * 135 - 5, 3), d[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 6, Color(Look.INK, .6 - absf(a) * .4))
			o.draw_string(font, c + Vector2(-a * 135 - 5, 3), d[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(Look.MOON, 1.0 - absf(a) * .7))
	var g := player.objective_point()
	if g != Vector3.INF:
		var to := g - player.position
		var a := clampf(angle_difference(player.yaw, atan2(-to.x, -to.z)), -1.1, 1.1)
		var p := c + Vector2(-a * 135, 12)
		o.draw_colored_polygon([p + Vector2(0, -9), p + Vector2(6, 0), p + Vector2(0, 9), p + Vector2(-6, 0)], Look.EMBER)
		o.draw_string_outline(font, p + Vector2(-18, 28), "%dm" % int(Vector2(to.x, to.z).length()), HORIZONTAL_ALIGNMENT_CENTER, 36, 13, 6, Color(Look.INK, .7))
		o.draw_string(font, p + Vector2(-18, 28), "%dm" % int(Vector2(to.x, to.z).length()), HORIZONTAL_ALIGNMENT_CENTER, 36, 13, Look.MOON)
