extends Node
## A bot plays the real game through real input actions, start to ending.
## godot --headless --fixed-fps 60 --path game res://tests/playthrough.tscn -- truth|secret|exposed
var main: Node
var p: Player
var route := "truth"
var log_lines := []

func _ready() -> void:
	route = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() else "truth"
	Saves.use_slot("bot_" + route)
	Saves.erase()
	seed(route.hash())
	_play.call_deferred()

var dead := false
func die(why: String) -> void:
	if dead: return
	dead = true
	printerr("PLAYTHROUGH %s FAILED at stage %s: %s  pos %s vel %s move %s main %s hold %.1f active %s stam %.0f cam %s floor %s" % [route, Game.stage, why, p.position, p.velocity, p.state, main.state, p._pose_hold, p.active, Game.stamina, p.yaw, p.is_on_floor()])
	Saves.erase()
	get_tree().quit(1)
	await get_tree().create_timer(1e6).timeout

func frames(n: int) -> void:
	for i in n: await get_tree().process_frame

func tap(a: String) -> void:
	for down in [true, false]:
		var e := InputEventAction.new(); e.action = a; e.pressed = down
		Input.parse_input_event(e)
		await frames(3)

func hold(a: String, on: bool) -> void:
	if on: Input.action_press(a)
	else: Input.action_release(a)

func walk(to: Vector3, near := 1.6, limit := 70.0, run := true) -> bool:
	var t := 0.0
	var last := p.position; var stuck := 0.0; var dodge := 0.0; var side := 1.0
	hold("move_up", true)
	while Vector2(p.position.x - to.x, p.position.z - to.z).length() > near:
		var d := world_dir(to)
		if dodge > 0: d = d.rotated(Vector3.UP, side * 1.3); dodge -= 1.0 / 60
		p.yaw = atan2(-d.x, -d.z)
		hold("sprint", run and Game.stamina > 30)
		await get_tree().process_frame
		t += 1.0 / 60
		stuck = stuck + 1.0 / 60 if p.position.distance_to(last) < .03 else 0.0
		last = p.position
		if stuck > .5: stuck = 0; dodge = .9; side = -side; await tap("jump")
		if t > limit: hold("move_up", false); hold("sprint", false); return false
		if main.state != main.PLAY: await frames(10)
	hold("move_up", false); hold("sprint", false)
	await frames(8)
	return true

func world_dir(to: Vector3) -> Vector3:
	var d := (to - p.position) * Vector3(1, 0, 1)
	return main.world.steer(p.position, d.normalized(), true)

func cross(west: bool) -> void:
	# The log bridge is a real place the bot has to line up with, exactly as a player would.
	var a := Vector3(69, 0, 62); var b := Vector3(33, 0, 62)
	if not west: var c := a; a = b; b = c
	if not await walk(a, .5): await die("could not reach the bridge")
	if not await walk(b, 1.0, 30, false): await die("could not cross the bridge")

func hunt() -> bool:
	var had := int(Game.items.prey)
	for tries in 14:
		var q: Prey = p.fauna.nearest_prey(p.position, 90)
		if q == null: await frames(600); continue
		await walk(q.position, 11, 40)
		if not is_instance_valid(q): continue
		p.crouching = true
		var t := 0.0
		hold("move_up", true)
		while is_instance_valid(q) and q.position.distance_to(p.position) > 3.3 and t < 14 and q.fleeing <= 0:
			var d := world_dir(q.position); p.yaw = atan2(-d.x, -d.z)
			hold("move_up", q.alert < .72)
			await get_tree().process_frame
			t += 1.0 / 60
		hold("move_up", false)
		if is_instance_valid(q) and q.position.distance_to(p.position) < 5:
			await tap("attack"); await frames(70)
		p.crouching = false
		if int(Game.items.prey) > had: return true
		print("  missed (try %d) at %s, prey %s" % [tries, p.position.round(), ("%.1f away, alert %.1f" % [q.position.distance_to(p.position), q.alert]) if is_instance_valid(q) else "gone"])
	return false

func say(picks: Array) -> bool:
	## Presses interact, then answers with the first option containing any wanted phrase.
	await tap("interact")
	if main.state != main.TALK: return false
	for guard in 30:
		await frames(4)
		if main.state != main.TALK: return true
		var opts: Array = main.talk.list.get_children()
		var hit: Button = opts[0]
		for w in picks:
			for o in opts:
				if o.text.contains(w): hit = o; break
			if hit.text.contains(w): break
		hit.pressed.emit()
	return false

func talk_to(id: String, picks := []) -> void:
	for tries in 12:
		var n: Npc = main.folk[id]
		if not n.visible and not n.mind.present: await die(id + " is not here")
		await walk(n.position, 1.7, 40)
		await frames(12)
		if p.target.get("id", "") == id:
			if await say(picks): print("  spoke with ", id, " -> ", Game.stage); return
		await frames(30)
	die("could not talk to " + id)

func expect(s: String) -> void:
	if Game.stage != s: die("expected stage " + s)

func use(kind: String, at: Vector3, r := 1.5) -> void:
	await walk(at, r)
	await frames(12)
	if p.target.get("kind", "") != kind: await die("no %s here, saw %s" % [kind, p.target])
	await tap("interact"); await frames(95)

func gather(n: int) -> void:
	for t in main.world.things:
		if int(Game.items.sunwort) >= n: return
		if t.kind == "herb" and t.on and t.pos.x < 10 and t.pos.z > -45: await use("herb", t.pos, 1.0)

func _play() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	while main.state == main.BOOT: await get_tree().process_frame
	p = main.player
	p.fauna.fox.home = Vector3(110, 0, 26)
	main._create(); await frames(20)
	Game.profile.name = "Bot"
	main._start_new()
	while main.state != main.PLAY: await get_tree().process_frame
	await frames(240)
	expect("wake")
	await walk(Vector3(54, 0, 98), 2.0, 40)
	hold("move_up", true)
	var guard := 0
	while p.target.get("kind", "") != "drink" and guard < 1500:
		var d := world_dir(Vector3(44, 0, 98)); d = (Vector3(44, 0, 98) - p.position).normalized(); p.yaw = atan2(-d.x, -d.z); guard += 1
		await get_tree().process_frame
	hold("move_up", false)
	await tap("interact"); await frames(100)
	expect("hunt")
	if not await hunt(): await die("never caught anything")
	expect("cross")
	await tap("eat"); await frames(100)
	print("  drank, hunted, ate; food ", int(Game.food))
	if p.position.x > Terrain.river_x(p.position.z): await cross(true)
	await talk_to("pip", ["My name is", "Your secret"]); expect("meet_oriel")
	await walk(Vector3(-20, 0, 48), 2)
	await talk_to("oriel", ["The flood", "kind to me"]); expect("earn")
	await talk_to("tamsin", ["How did you"])
	await gather(3)
	await walk(Vector3(-62, 0, 16), 2.5)
	await talk_to("tamsin", ["Take three"])
	for k in 2:
		if not await hunt(): await die("hunting for the larder failed")
		await use("larder", Vector3(-34, 0, 48), 2.0)
	expect("report")
	await talk_to("oriel", ["I will find"]); expect("ask")
	Game.hour = maxf(Game.hour, 8.0) if Game.hour < 20 else 8.0
	await talk_to("corrow", ["Show me"])
	if Game.stage == "ask": await talk_to("corrow", ["A hurt cat"])
	expect("trail")
	await walk(Vector3(-62, 0, 16), 3); await walk(Vector3(-66, 0, -20), 3); await walk(Vector3(-78, 0, -52), 3)
	await frames(20); expect("confront")
	await talk_to("vesper", ["I came to listen", "I will bring"]); expect("decide")
	if route == "exposed":
		await walk(Vector3(-66, 0, -20), 3); await walk(Vector3(-62, 0, 16), 3)
		await talk_to("corrow", ["Go now"]); expect("exposed")
		if Sim.minds.vesper.present: await die("Vesper should be gone")
		await talk_to("oriel", ["I regret"])
	else:
		await walk(Vector3(-66, 0, -20), 3); await walk(Vector3(-62, 0, 16), 3)
		await gather(2)
		if not await hunt(): await die("hunting for Vesper failed")
		await walk(Vector3(-62, 0, 16), 4); await walk(Vector3(-66, 0, -20), 3); await walk(Vector3(-78, 0, -52), 3)
		await talk_to("vesper", ["Eat first", "The truth" if route == "truth" else "Nothing. Go"]); expect("answer")
		await walk(Vector3(-66, 0, -20), 3); await walk(Vector3(-62, 0, 16), 3)
		await talk_to("oriel", ["Pip fed", "Whoever it was"])
	expect("stone")
	await walk(Vector3(-42, 0, 43), 1.2); await frames(20)
	for tries in 6:
		if p.target.get("kind", "") == "stone_main": break
		await walk(Vector3(-42, 0, 46), 2.2, 6); await frames(40)
	if not await say(["Duskveil." if route == "secret" else "Briarwatch."]): await die("the stone did not open")
	expect("free")
	await frames(150)
	if main.state != main.PAUSED: await die("ending did not appear")
	main.menus.resume.emit(); await frames(5)
	var want: String = {"truth": "briarwatch", "secret": "duskveil", "exposed": "briarwatch"}[route]
	if Game.allegiance != want: await die("allegiance is " + Game.allegiance)
	if route == "truth" and not Sim.minds.vesper.present: await die("Vesper should be sheltered")
	Saves.save()
	var t: float = Sim.minds.pip.trust("player")
	main._to_title(); await frames(5); main._continue()
	while main.state != main.PLAY: await get_tree().process_frame
	if Game.stage != "free" or Game.profile.name != "Bot" or not is_equal_approx(Sim.minds.pip.trust("player"), t): await die("reload lost progress")
	print("PLAYTHROUGH %s OK  game time day %d %.1fh, %d min played, trust oriel %d corrow %d pip %d vesper %d" % [route, Game.day, Game.hour, int(Game.playtime / 60), Sim.minds.oriel.trust("player"), Sim.minds.corrow.trust("player"), t, Sim.minds.vesper.trust("player")])
	Saves.erase()
	get_tree().quit(0)
