class_name Menus
extends Control
## Title, cat creation, pause, settings and journal screens.
signal new_game
signal start_play
signal continue_game
signal resume
signal quit_to_title
signal preview_changed
const COATS := [["#8a6a4c", "#33251c"], ["#d98f45", "#8a4a1f"], ["#8d8f96", "#43474f"], ["#3a3a44", "#17171d"], ["#e6d8bd", "#8d6a4c"], ["#b9b3a9", "#6b625a"], ["#6b4a38", "#241712"], ["#f1ece2", "#c98a4b"]]
const EYES := ["#b9c84a", "#e0a13a", "#6fbf8a", "#7cc4e8", "#c9793a"]
const PATTERNS := ["Solid", "Tabby", "Spotted", "Patched", "Smoke"]
const TRAITS := [["gentle", "Gentle: healing comes easily, and hurt cats trust you sooner."], ["bold", "Bold: you learn hunting and fighting faster."], ["curious", "Curious: every new place teaches you more."], ["steady", "Steady: others look to you, and leadership grows faster."]]
var _screen: Control
var _back: Callable
var in_play := false

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	process_mode = PROCESS_MODE_ALWAYS
	mouse_filter = MOUSE_FILTER_IGNORE

func clear() -> void:
	if _screen: _screen.queue_free(); _screen = null
	_back = Callable()

func _fresh(dim := 0.0) -> Control:
	clear()
	_screen = Control.new(); _screen.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_screen.theme = Look.theme()
	if dim > 0:
		var c := ColorRect.new(); c.color = Color(Look.INK, dim); c.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _screen.add_child(c)
	else: _screen.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_screen)
	return _screen

func _focus(b: Control) -> void:
	if not Settings.touch_ui: b.grab_focus.call_deferred()

func title() -> void:
	in_play = false
	var s := _fresh()
	var g := TextureRect.new()
	var gr := GradientTexture2D.new(); gr.gradient = Gradient.new()
	gr.gradient.set_color(0, Color(Look.INK, .82)); gr.gradient.set_color(1, Color(Look.INK, 0)); gr.fill_to = Vector2(1, 0)
	g.texture = gr; g.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE); g.anchor_right = .62; g.offset_right = 0; g.stretch_mode = TextureRect.STRETCH_SCALE; g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	g.mouse_filter = MOUSE_FILTER_IGNORE
	s.add_child(g)
	var v := VBoxContainer.new(); v.set_anchors_and_offsets_preset(PRESET_CENTER_LEFT); v.grow_vertical = GROW_DIRECTION_BOTH; v.offset_left = 84
	s.add_child(v)
	var logo := TextureRect.new(); logo.texture = load("res://icons/logo.svg"); logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT; logo.custom_minimum_size = Vector2(520, 116)
	v.add_child(logo)
	v.add_child(Look.shade(Look.label("Whispers of the Forest", 24, Look.MIST)))
	var gap := Control.new(); gap.custom_minimum_size.y = 26; v.add_child(gap)
	var first: Button
	if Saves.exists():
		first = Look.button("Continue   (%s)" % Saves.summary(), func(): continue_game.emit(), 320); v.add_child(first)
		v.add_child(Look.button("New life", _confirm_new, 320))
	else:
		first = Look.button("Begin", func(): new_game.emit(), 320); v.add_child(first)
	v.add_child(Look.button("Settings", settings.bind(title), 320))
	v.add_child(Look.button("How to play", help.bind(title), 320))
	v.add_child(Look.button("Credits", credits.bind(title), 320))
	if not OS.has_feature("web"): v.add_child(Look.button("Quit", func(): get_tree().quit(), 320))
	for c in v.get_children():
		if c is Button: c.size_flags_horizontal = SIZE_SHRINK_BEGIN
	_focus(first)

func _confirm_new() -> void:
	var v := _panel("Begin a new life?", 520, title)
	v.add_child(Look.label("Your current cat's story will be replaced the next time the game saves.", 18, Look.MOON, true))
	v.add_child(Look.button("Begin a new life", func(): new_game.emit()))
	_done(v, title, "Keep my cat")

func _panel(heading: String, w: float, back: Callable) -> VBoxContainer:
	var s := _fresh(.45)
	_back = back
	var p := PanelContainer.new(); p.set_anchors_and_offsets_preset(PRESET_CENTER); p.grow_horizontal = GROW_DIRECTION_BOTH; p.grow_vertical = GROW_DIRECTION_BOTH
	p.custom_minimum_size.x = w
	s.add_child(p)
	var v := VBoxContainer.new(); p.add_child(v)
	v.add_child(Look.label(heading, 28, Look.EMBER))
	return v

func _done(v: Container, back: Callable, text := "Done") -> void:
	var b := Look.button(text, back); v.add_child(b); _focus(b)

## The engine's licence and those of the parts inside it must travel with every copy of the game.
func credits(back: Callable) -> void:
	var v := _panel("Credits", 860, back)
	v.add_child(Look.label("Story, characters, art, music and sound are original to Wildborne. Made with Godot Engine.", 18, Look.MOON, true))
	var t := RichTextLabel.new(); t.custom_minimum_size = Vector2(820, 380); t.bbcode_enabled = false; t.focus_mode = FOCUS_ALL
	t.text = licences()
	v.add_child(t)
	_done(v, back)

static func licences() -> String:
	var out := PackedStringArray(["Godot Engine\n\n", Engine.get_license_text(), "\n\nParts included in the engine\n\n"])
	for c in Engine.get_copyright_info():
		for part in c.parts: out.append("%s: %s (%s)\n" % [c.name, "; ".join(part.copyright), part.license])
	var all := Engine.get_license_info()
	for k in all: out.append("\n\n%s\n\n%s" % [k, all[k]])
	return "".join(out)

func help(back: Callable) -> void:
	var v := _panel("How to play", 760, back)
	var rows := [["Move", "W A S D or arrows", "Left thumb"], ["Look", "Mouse (click the forest first)", "Drag on the right"], ["Leap, or climb while held", "Space", "Leap"], ["Sprint / walk slowly", "Shift / Alt", "Dash"],
		["Sneak", "C", "Sneak"], ["Pounce, or swipe at a foe", "Left click or F", "Pounce"], ["Talk, gather, drink, rest", "E", "Use"], ["Follow scents", "Q", "Scent"], ["Eat what you carry", "R", "Eat"], ["Journal", "J or Tab", "J"], ["Pause", "Esc or P", "II"]]
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 40); g.add_theme_constant_override("v_separation", 5)
	for r in rows:
		g.add_child(Look.label(r[0], 17, Look.MIST)); g.add_child(Look.label(r[2] if Settings.touch_ui else r[1], 17))
	v.add_child(g)
	v.add_child(Look.label("Prey listens. The arc above an animal fills as it notices you: creep, stop when it fills, and pounce from close by. A gamepad works too.", 16, Look.MOON, true))
	_done(v, back)

func _slider(v: Container, name: String, val: float, lo: float, hi: float, cb: Callable) -> HSlider:
	var h := HBoxContainer.new(); v.add_child(h)
	var l := Look.label(name, 17, Look.MIST); l.custom_minimum_size.x = 190; h.add_child(l)
	var s := HSlider.new(); s.min_value = lo; s.max_value = hi; s.step = (hi - lo) / 40.0; s.value = val
	s.custom_minimum_size = Vector2(230, 34); s.size_flags_horizontal = SIZE_EXPAND_FILL; s.value_changed.connect(cb)
	h.add_child(s)
	return s

func _picks(v: Container, name: String, names: Array, sel: int, cb: Callable) -> void:
	var h := HBoxContainer.new(); v.add_child(h)
	var l := Look.label(name, 17, Look.MIST); l.custom_minimum_size.x = 190; h.add_child(l)
	var grp := ButtonGroup.new()
	for i in names.size():
		var b := Button.new(); b.text = names[i]; b.toggle_mode = true; b.button_group = grp; b.button_pressed = i == sel
		b.custom_minimum_size.y = 42
		b.add_theme_font_size_override("font_size", 15)
		b.pressed.connect(func(): Audio.play("tick"); cb.call(i))
		h.add_child(b)

func settings(back: Callable) -> void:
	var v := _panel("Settings", 660, back)
	_slider(v, "Overall volume", Settings.master, 0, 1, func(x): Settings.master = x; Audio.apply())
	_slider(v, "Music", Settings.music, 0, 1, func(x): Settings.music = x; Audio.apply())
	_slider(v, "Sounds", Settings.sfx, 0, 1, func(x): Settings.sfx = x; Audio.apply())
	_slider(v, "Camera speed", Settings.sensitivity, .2, 3, func(x): Settings.sensitivity = x)
	_picks(v, "Detail", ["Low", "Medium", "High"], Settings.quality, func(i): Settings.quality = i; Settings.save())
	_picks(v, "Text size", ["Normal", "Large", "Largest"], int(round((Settings.text_scale - 1) * 4)), func(i): Settings.text_scale = 1 + i * .25; Settings.save(); settings.call_deferred(back))
	_picks(v, "Vertical look", ["Normal", "Inverted"], int(Settings.invert_y), func(i): Settings.invert_y = i == 1)
	_picks(v, "Motion", ["Full", "Reduced"], int(Settings.reduce_motion), func(i): Settings.reduce_motion = i == 1; Settings.save())
	_picks(v, "Touch buttons", ["Off", "On"], int(Settings.touch_ui), func(i): Settings.touch_ui = i == 1; Settings.save())
	_done(v, func(): Settings.save(); back.call())

func create() -> void:
	var s := _fresh()
	_back = title
	var p := PanelContainer.new(); p.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE); p.offset_left = -560; p.offset_top = 18; p.offset_bottom = -18; p.offset_right = -18
	s.add_child(p)
	var col := VBoxContainer.new(); p.add_child(col)
	var sc := ScrollContainer.new(); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.size_flags_vertical = SIZE_EXPAND_FILL; col.add_child(sc)
	var v := VBoxContainer.new(); v.size_flags_horizontal = SIZE_EXPAND_FILL; sc.add_child(v)
	v.add_child(Look.label("Who did the river carry?", 26, Look.EMBER))
	var n := LineEdit.new(); n.text = Game.profile.name; n.max_length = 14; n.placeholder_text = "Name"; n.custom_minimum_size.y = 46
	n.text_changed.connect(func(t): Game.profile.name = t.strip_edges() if t.strip_edges() != "" else "Fen")
	v.add_child(n)
	_swatches(v, "Coat", COATS.map(func(c): return c[0]), func(i): Game.profile.base = COATS[i][0]; Game.profile.second = COATS[i][1])
	_swatches(v, "Eyes", EYES, func(i): Game.profile.eye = EYES[i])
	var g := HFlowContainer.new(); v.add_child(Look.label("Markings", 17, Look.MIST)); v.add_child(g)
	var grp := ButtonGroup.new()
	for i in PATTERNS.size():
		var b := Button.new(); b.text = PATTERNS[i]; b.toggle_mode = true; b.button_group = grp; b.button_pressed = i == int(Game.profile.pattern); b.custom_minimum_size.y = 42
		b.add_theme_font_size_override("font_size", 15)
		b.pressed.connect(func(): Game.profile.pattern = i; Audio.play("tick"); preview_changed.emit())
		g.add_child(b)
	for k in [["White fur", "pale"], ["Build", "build"], ["Leg strength", "legs"], ["Tail", "tail"], ["Ears", "ears"], ["Muzzle", "muzzle"]]:
		if k[1] == "legs": continue
		_slider(v, k[0], Game.profile[k[1]], 0, 1, func(x): Game.profile[k[1]] = x; preview_changed.emit())
	v.add_child(Look.label("Nature", 17, Look.MIST))
	var note := Look.label("", 15, Look.MOON, true)
	var tg := HBoxContainer.new(); v.add_child(tg)
	var grp2 := ButtonGroup.new()
	for t in TRAITS:
		var b := Button.new(); b.text = t[0].capitalize(); b.toggle_mode = true; b.button_group = grp2; b.button_pressed = t[0] == Game.profile.trait; b.custom_minimum_size.y = 42
		b.add_theme_font_size_override("font_size", 15)
		if b.button_pressed: note.text = t[1]
		b.pressed.connect(func(): Game.profile.trait = t[0]; note.text = t[1]; Audio.play("tick"))
		tg.add_child(b)
	v.add_child(note)
	var go := Look.button("Wake up", func(): start_play.emit()); go.size_flags_horizontal = SIZE_EXPAND_FILL
	var foot := HBoxContainer.new(); foot.add_child(go); col.add_child(foot)
	_focus(go)
	foot.add_child(Look.button("Surprise me", func():
		var c: Array = COATS.pick_random()
		Game.profile.base = c[0]; Game.profile.second = c[1]; Game.profile.eye = EYES.pick_random(); Game.profile.pattern = randi() % 5
		for k in ["pale", "build", "tail", "ears", "muzzle"]: Game.profile[k] = randf()
		preview_changed.emit(); create.call_deferred()))
	foot.add_child(Look.button("Back", title))

func _swatches(v: Container, name: String, cols: Array, cb: Callable) -> void:
	v.add_child(Look.label(name, 17, Look.MIST))
	var h := HBoxContainer.new(); v.add_child(h)
	for i in cols.size():
		var b := Button.new(); b.custom_minimum_size = Vector2(48, 44); b.tooltip_text = "%s %d" % [name, i + 1]
		for st in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(st, Look.box(Color(cols[i]).lightened(.12 if st == "hover" else 0.0), 12, 4, Color(1, 1, 1, .25)))
		b.pressed.connect(func(): cb.call(i); Audio.play("tick"); preview_changed.emit())
		h.add_child(b)

func pause() -> void:
	in_play = true
	var v := _panel("Resting a moment", 420, func(): resume.emit())
	var first := Look.button("Back to the forest", func(): resume.emit()); v.add_child(first)
	v.add_child(Look.button("Journal", journal.bind(pause)))
	v.add_child(Look.button("Save now", func(): Bus.toast.emit("Saved." if Saves.save() else "The save could not be written. Check that this browser allows storage.", "info"); resume.emit()))
	v.add_child(Look.button("Settings", settings.bind(pause)))
	v.add_child(Look.button("How to play", help.bind(pause)))
	v.add_child(Look.button("Save and leave to title", func(): quit_to_title.emit()))
	_focus(first)

func journal(back: Callable) -> void:
	var v := _panel("%s's journal" % Game.profile.name, 960, back)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 40); v.add_child(h)
	var a := VBoxContainer.new(); a.custom_minimum_size.x = 430; h.add_child(a)
	var b := VBoxContainer.new(); b.custom_minimum_size.x = 430; h.add_child(b)
	a.add_child(Look.label(Story.current().title, 20, Look.MOSS)); a.add_child(Look.label(Story.current().text, 16, Look.MOON, true))
	a.add_child(Look.label("Bonds", 20, Look.MOSS))
	for id in Sim.minds:
		if (id == "vesper" and not Sim.minds[id].memories.size() > 0) or not (Game.flags.get("met_oriel", false) or id == "pip"): continue
		var m: NpcMind = Sim.minds[id]
		var row := "%s, %s" % [m.display, m.role]
		a.add_child(Look.label("%s: %s%s" % [row, Sim.mood_word(id).to_lower(), "" if m.present else ", gone from here"], 16))
	a.add_child(Look.label("Skills", 20, Look.MOSS))
	var sk := []
	for s in Game.SKILLS: sk.append("%s %d" % [s.capitalize(), Game.level(s)])
	a.add_child(Look.label("   ".join(sk), 16, Look.MOON, true))
	a.add_child(Look.label("Standing", 20, Look.MOSS))
	a.add_child(Look.label("Briarwatch %d   Duskveil %d\nYou are %s." % [Game.rep.briarwatch, Game.rep.duskveil, {"wanderer": "a wanderer", "briarwatch": "of Briarwatch", "duskveil": "of Duskveil"}[Game.allegiance]], 16))
	b.add_child(Look.label("Places: %d of %d" % [Game.discovered.size(), Terrain.PLACES.size()], 20, Look.MOSS))
	b.add_child(Look.label(", ".join(Game.discovered.map(func(k): return Terrain.PLACES[k].name if Terrain.PLACES.has(k) else "")) if Game.discovered else "None yet.", 16, Look.MOON, true))
	b.add_child(Look.label("Whisper-stones: %d of %d" % [Game.stones.size(), World.STONES.size()], 20, Look.MOSS))
	b.add_child(Look.label("What happened while you were elsewhere", 20, Look.MOSS))
	for c in Sim.chronicle.slice(0, 6): b.add_child(Look.label(c, 16, Look.MOON, true))
	if Sim.chronicle.is_empty(): b.add_child(Look.label("Nothing anyone has told you about.", 16))
	_done(v, back, "Close")

func ending(text: String) -> void:
	var v := _panel("The first whisper ends here", 720, func(): resume.emit())
	v.add_child(Look.label(text, 19, Look.MOON, true))
	v.add_child(Look.label("%d min in the wood   Whisper-stones %d of %d   Places %d of %d" % [int(Game.playtime / 60), Game.stones.size(), World.STONES.size(), Game.discovered.size(), Terrain.PLACES.size()], 16, Look.MIST))
	_done(v, func(): resume.emit(), "Keep living here")

func _unhandled_input(e: InputEvent) -> void:
	if _screen and _back.is_valid() and (e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		_back.call()
