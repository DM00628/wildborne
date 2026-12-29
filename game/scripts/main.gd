extends Node
## Wires the world, the cat and the interface together and owns the top-level state.
enum { BOOT, MENU, CREATE, PLAY, TALK, PAUSED, FISH, FADE }
const START := Vector3(70, 0, 101)
var state := BOOT
var world: World
var sky: DayNight
var player: Player
var fauna: Fauna
var folk := {}
var ui: CanvasLayer
var hud: Hud
var menus: Menus
var talk: DialogueBox
var touch: TouchPad
var fishing: Fishing
var veil: ColorRect
var boot: Label
var _orbit := 0.0
var _talking := ""
var _debug: Variant
var _js: Array = []
var _dbg_t := 0.0
var _was_locked := false

func _ready() -> void:
	Controls.setup()
	ui = CanvasLayer.new(); add_child(ui)
	veil = ColorRect.new(); veil.color = Color("#0e181a"); veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boot = Look.label("Waking the forest", 22, Look.MIST)
	boot.set_anchors_and_offsets_preset(Control.PRESET_CENTER); boot.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ui.add_child(veil); ui.add_child(boot)
	await get_tree().process_frame
	world = World.new(); add_child(world)
	world.progress.connect(func(f, t): boot.text = "%s   %d%%" % [t, int(f * 100)])
	await world.build()
	sky = DayNight.new(); add_child(sky); sky.setup(world)
	player = Player.new(); add_child(player); player.setup(world)
	fauna = Fauna.new(); add_child(fauna); player.fauna = fauna; fauna.setup(world, player)
	player.folk = folk
	var looks: Dictionary = {}
	for c in JSON.parse_string(FileAccess.get_file_as_string("res://data/characters.json")).characters: looks[c.id] = c.look
	for id in Sim.minds:
		var n := Npc.new(); add_child(n); folk[id] = n; n.setup(id, world, player, folk, looks[id])
	hud = Hud.new(); hud.player = player; hud.theme = Look.theme(); ui.add_child(hud)
	touch = TouchPad.new(); touch.player = player; ui.add_child(touch)
	fishing = Fishing.new(); ui.add_child(fishing); fishing.finished.connect(_fished)
	talk = DialogueBox.new(); talk.theme = Look.theme(); ui.add_child(talk); talk.closed.connect(_talk_done)
	menus = Menus.new(); ui.add_child(menus)
	ui.move_child(veil, -1); ui.move_child(boot, -1)
	menus.new_game.connect(_create); menus.start_play.connect(_start_new); menus.continue_game.connect(_continue)
	menus.resume.connect(_resume); menus.quit_to_title.connect(func(): Saves.save(); _to_title())
	menus.preview_changed.connect(player.rebuild)
	player.target_changed.connect(hud.set_prompt)
	Bus.dialogue_requested.connect(_talk)
	Bus.story_event.connect(_event)
	Bus.inventory_changed.connect(hud.refresh)
	Bus.player_fainted.connect(_faint)
	Bus.hour_passed.connect(_hour)
	Bus.settings_changed.connect(func(): hud.theme = Look.theme(); talk.theme = Look.theme(); _show_play_ui(state == PLAY))
	player.cam.make_current()
	_to_title()
	boot.queue_free()
	_fade(0.0, 1.2)
	_debug_setup()
	if OS.has_feature("web"):
		var w: Variant = JavaScriptBridge.get_interface("window") # not eval(), which the site's security policy forbids
		if w: w.wildborneReady()

func _fade(a: float, t: float) -> Tween:
	var w := create_tween(); w.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	w.tween_property(veil, "color:a", a, t)
	return w

func _show_play_ui(on: bool) -> void:
	hud.visible = on
	touch.visible = on and Settings.touch_ui
	if not on: touch.release_all()

# --- states ---------------------------------------------------------------

func _set_state(s: int) -> void:
	state = s
	player.frame_shift = 1.25 if s == CREATE else 0.0
	var live := s == PLAY
	player.active = live
	Game.clock_running = s in [PLAY, FISH]
	get_tree().paused = s == PAUSED
	_show_play_ui(live)
	if s == FISH: hud.visible = true
	if live and not Settings.touch_ui: _capture()
	elif Input.mouse_mode != Input.MOUSE_MODE_VISIBLE: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_was_locked = false

func _capture() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _to_title() -> void:
	_set_state(MENU)
	Game.reset(); Sim.reset(); _bind_minds()
	Game.hour = 18.7
	player.place(world.ground(-34, 38), 2.4)
	player.rebuild()
	player.crouching = false
	player.hold_pose("sit", 9999)
	sky.focus = player.position
	menus.title()

func _bind_minds() -> void:
	for id in folk: folk[id].refresh()

func _create() -> void:
	Game.reset(); Sim.reset(); _bind_minds()
	Game.hour = 8.0
	player.place(world.ground(START.x, START.z), .6)
	player.rebuild()
	player.hold_pose("stand", 9999)
	_set_state(CREATE)
	menus.create()

func _start_new() -> void:
	menus.clear()
	state = FADE
	await _fade(1.0, .7).finished
	Game.hour = 6.6
	player.place(world.ground(START.x, START.z), 1.2)
	player.hold_pose("sleep", 3.2)
	_set_state(PLAY)
	hud.refresh()
	_fade(0.0, 2.6)
	await get_tree().create_timer(2.4).timeout
	Bus.toast.emit("You remember rain, then roots tearing loose, then the river. Now, birdsong.", "story")
	await get_tree().create_timer(3.0).timeout
	Bus.toast.emit("Left thumb moves, right side looks around." if Settings.touch_ui else "W A S D to move. Click the forest to look around with the mouse.", "info")
	Saves.save()

func _continue() -> void:
	menus.clear()
	state = FADE
	await _fade(1.0, .5).finished
	if not Saves.load_game():
		Bus.toast.emit("That save could not be read.", "warn")
		_fade(0, .5); _to_title()
		return
	_bind_minds()
	var p := Game.position
	player.rebuild()
	player.place(p if p != Vector3.ZERO else world.ground(START.x, START.z), 0.0)
	if world.terrain.height(p.x, p.z) > p.y + .3: player.place(world.ground(p.x, p.z), 0.0)
	player.hold_pose("sit", .6)
	_set_state(PLAY)
	hud.refresh()
	_fade(0.0, 1.0)

func _resume() -> void:
	menus.clear()
	_set_state(PLAY)

func _unhandled_input(e: InputEvent) -> void:
	if state != PLAY: return
	if e.is_action_pressed("pause"):
		get_viewport().set_input_as_handled(); _pause()
	elif e.is_action_pressed("journal"):
		get_viewport().set_input_as_handled()
		_set_state(PAUSED); menus.journal(_resume)
	elif e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not Settings.touch_ui: _capture()

func _input(e: InputEvent) -> void:
	if _debug != null and e is InputEventKey: _debug.wbKey = "%s phys %d key %d pressed %s interact %s" % [e.as_text(), e.physical_keycode, e.keycode, e.pressed, e.is_action("interact")]
	if e is InputEventScreenTouch and not Settings.touch_ui and state != BOOT:
		Settings.touch_ui = true
		_show_play_ui(state == PLAY)

func _pause() -> void:
	_set_state(PAUSED); menus.pause()

# --- conversations and events ---------------------------------------------

func _talk(id: String) -> void:
	if state != PLAY: return
	_talking = id
	folk[id].talking = true
	var d: Vector3 = folk[id].position - player.position
	player.model.rotation.y = atan2(-d.x, -d.z)
	player.camera_focus = folk[id]
	player.hold_pose("sit", 9999)
	_set_state(TALK)
	talk.open(id, Story.opening(id))

func _talk_done() -> void:
	if folk.has(_talking): folk[_talking].talking = false
	_talking = ""
	player.camera_focus = null
	player.hold_pose("stand", 0)
	if state != TALK: return
	_set_state(PLAY)
	hud.refresh()
	_check_earned()
	Saves.save()

func _check_earned() -> void:
	if Game.stage == "earn" and Game.flags.get("gave_herbs", false) and float(Game.flags.get("shared", 0)) >= 2: Story.set_stage("report")
	if Game.stage == "trail" and player.position.distance_to(world.ground(-78, -58)) < 22: Story.set_stage("confront")

func _event(kind: String) -> void:
	match kind:
		"use_rest": _rest()
		"use_fish":
			if int(Game.items.fish) >= Game.CARRY.fish: Bus.toast.emit("You cannot carry any more fish.", "info"); return
			player.hold_pose("crouch", 9999); _set_state(FISH); fishing.begin()
		"use_stone_main":
			if Game.stage in ["stone", "vow", "free"]:
				player.hold_pose("sit", 9999); _talking = ""
				_set_state(TALK); talk.open("oriel", "vow")
			else:
				Audio.play("chime", -4, .7)
				Bus.toast.emit("The stone hums, too low to be sure of. It does not know you yet.", "whisper")
		"shared", "shared_two", "earned", "herb": _check_earned(); hud.refresh()
		"folk_moved": _bind_minds()
		"ending":
			if not Game.flags.get("ended", false): Game.flags["ended"] = true; _ending.call_deferred()

func _ending() -> void:
	await get_tree().create_timer(1.4).timeout
	if state != PLAY: return
	var t := "Corrow came back at moonrise and slept badly. The larder is full. Somewhere past the ridge a lame cat is walking, and a small orange one has stopped asking about the stars."
	if Game.flags.get("vesper_sheltered", false): t = "That night someone climbs the great oak and sets a lantern in its crown, for the first time in longer than anyone will admit. Vesper pretends not to see it. Pip points it out to her eleven times."
	elif Game.flags.get("vesper_moonwell", false): t = "The larder stops emptying, and nobody can quite say why. Across the river, where the caps glow, a dark cat is learning to run again. You carry that with you. It is lighter than she said it would be."
	Audio.play("chime")
	_set_state(PAUSED)
	menus.ending(t)
	Game.clock_running = true; Saves.save(); Game.clock_running = false

func _hour(h: int) -> void:
	if h == 6: world.regrow()

func _fished(ok: bool) -> void:
	player.hold_pose("stand", 0)
	_set_state(PLAY)
	if ok:
		Game.add_item("fish", 1); Game.gain_xp("hunting", 9); Audio.play("splash", -4)
		Bus.toast.emit("A river trout, cold and furious.", "good")
	else: Audio.play("splash", -12, 1.3); Bus.toast.emit("It slid away between your claws.", "info")

func _rest() -> void:
	if state != PLAY: return
	state = FADE; player.active = false
	player.hold_pose("sleep", 9999)
	await _fade(1.0, 1.1).finished
	var h := fposmod(6.5 - Game.hour, 24.0) if Game.hour > 17 or Game.hour < 5 else 5.0
	Game.sheltered = true
	pass_time(h)
	player.hold_pose("stand", .2)
	_bind_minds()
	_set_state(PLAY)
	Bus.toast.emit("You slept %d hours. It is %s." % [int(round(h)), "morning" if Game.hour < 11 else ("afternoon" if Game.hour < 17 else "evening")], "good")
	_fade(0.0, 1.2)
	Saves.save()

## Skips time while still letting the whole wood live through it.
func pass_time(h: float) -> void:
	while h > 0:
		var s := minf(.05, h)
		Game.advance(s, true)
		Sim.step(s)
		h -= s

func _faint() -> void:
	if state != PLAY: return
	state = FADE; player.active = false
	player.hold_pose("sleep", 9999)
	await _fade(1.0, .9).finished
	pass_time(3.0)
	Game.health = 55; Game.food = maxf(Game.food, 25); Game.water = maxf(Game.water, 30); Game.warmth = 70; Game.injury = maxf(Game.injury, 2)
	var home: bool = Game.flags.get("met_oriel", false)
	player.place(world.ground(-28.5, 35.5) if home else world.ground(START.x, START.z), 0.0)
	player.hold_pose("sit", .4)
	_set_state(PLAY)
	Bus.toast.emit("You wake in the guest den, smelling of sunwort. Someone carried you here." if home else "You wake on the shore. The wood let you off lightly.", "story")
	_fade(0.0, 1.4)

func _process(dt: float) -> void:
	if state == BOOT or player == null or sky == null: return
	sky.focus = player.position
	var p := player.position
	Audio.listener_river = clampf(1.0 - absf(p.x - Terrain.river_x(p.z)) / 34.0, 0, 1) * .55
	Audio.listener_falls = clampf(1.0 - Vector2(p.x - 26, p.z + 113).length() / 46.0, 0, 1) * .9
	Audio.mood = "tense" if fauna.fox and fauna.fox.mode in ["chase", "warn"] and state == PLAY else "day"
	if state == MENU:
		_orbit += dt * (.0 if Settings.reduce_motion else .045)
		player.yaw = 2.62 + sin(_orbit) * .35; player.cam_pitch = -.12
	elif state == CREATE:
		player.yaw = player.model.rotation.y + PI - .55 + sin(Time.get_ticks_msec() * .0004) * .25; player.cam_pitch = -.12
	elif state == PLAY:
		if Game.stage in ["trail", "ask"]: _check_earned()
		# Losing pointer lock (Esc in a browser) should pause, because the key itself never reaches the game.
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: _was_locked = true
		elif _was_locked: _pause()
	_debug_tick(dt)

# --- test bridge, only with ?debug=1 --------------------------------------

func _debug_setup() -> void:
	if not OS.has_feature("web"): return
	var w: Variant = JavaScriptBridge.get_interface("window")
	if w == null or not str(w.location.search).contains("debug=1"): return
	_debug = w
	var cb := JavaScriptBridge.create_callback(func(a): debug_command(str(a[0])))
	_js.append(cb)
	_debug.wb = cb

func debug_command(c: String) -> void:
	var p := c.split(" ")
	match p[0]:
		"new": Game.reset(); Sim.reset(); _bind_minds(); player.rebuild(); _start_new()
		"continue": _continue()
		"go": player.place(world.ground(float(p[1]), float(p[2])), float(p[3]) if p.size() > 3 else player.yaw)
		"hour": Game.hour = float(p[1])
		"day": Game.day = int(p[1])
		"weather": Game.weather = p[1]; Game.weather_hours = 9
		"stage": Story.set_stage(p[1])
		"flag": Game.flags[p[1]] = true
		"give": Game.add_item(p[1], int(p[2]))
		"quality": Settings.quality = int(p[1]); Settings.save()
		"near":
			var n: Node3D = folk[p[1]]
			player.place(n.position + Vector3(1.5, 0, 0), 0)
		"yaw": player.yaw = float(p[1])
		"title": _to_title()

func snapshot() -> Dictionary:
	return {"state": state, "stage": Game.stage, "hour": Game.hour, "day": Game.day, "fps": Engine.get_frames_per_second(), "x": player.position.x, "y": player.position.y, "z": player.position.z,
		"items": Game.items, "target": player.target.get("id", ""), "move": player.state, "allegiance": Game.allegiance, "quality": Settings.quality, "touch": Settings.touch_ui,
		"draws": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), "tris": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		"minds": Sim.minds.keys().map(func(k): return [k, Sim.minds[k].action]), "larder": Sim.larder}

func _debug_tick(dt: float) -> void:
	if _debug == null: return
	_dbg_t -= dt
	if _dbg_t < 0:
		_dbg_t = .25
		_debug.wbState = JSON.stringify(snapshot())
