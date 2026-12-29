class_name Npc
extends Node3D
## A body for a mind. Reads what Sim decided and carries it out in the world.
var id := ""
var mind: NpcMind
var world: World
var player: Player
var folk: Dictionary
var model: CatModel
var label: Label3D
var bubble: Label3D
var talking := false
var _goal := Vector3.INF
var _last := ""
var _wanted := ""
var _pause := 0.0
var _say := 0.0
var _stuck := 0.0

func setup(npc: String, w: World, p: Player, all: Dictionary, look: Dictionary) -> void:
	id = npc; world = w; player = p; folk = all
	model = CatModel.new(); add_child(model); model.build(look)
	label = _text(26, Color("#f4e9c8"), 1.28 * model.scale.y)
	bubble = _text(24, Color("#ffffff"), 1.58 * model.scale.y)
	bubble.width = 420; bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	refresh()
	Bus.npc_said.connect(func(who, text): if who == id: say(text))

func _text(size: int, c: Color, y: float) -> Label3D:
	var l := Label3D.new()
	l.font_size = size * 2; l.pixel_size = .0032
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = c; l.outline_size = 14; l.outline_modulate = Color(.04, .07, .08, .85)
	l.position.y = y
	add_child(l)
	return l

func refresh() -> void:
	mind = Sim.minds[id]
	visible = mind.present
	label.text = mind.display
	position = spot("home") + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
	_goal = Vector3.INF

func say(text: String) -> void:
	bubble.text = text; _say = 5.0

func spot(kind: String) -> Vector3:
	var p := Vector2(-42, 50)
	match kind:
		"home" when id == "pip" and Game.stage in ["wake", "hunt", "cross"]: p = Vector2(31, 63) # scouting, officially
		"home":
			for d in World.DENS:
				if d[0] == (id if id != "vesper" else "guest"):
					var v := Vector2(d[1], d[2]); p = v + (Vector2(-42, 46) - v).normalized() * 3.0
			if id == "vesper" and not Game.flags.get("vesper_sheltered", false): p = Vector2(-79, -58) if not Game.flags.get("vesper_moonwell", false) else Vector2(99, -49)
		"larder": p = Vector2(-34, 48) + Vector2(cos(id.hash()), sin(id.hash())) * 1.9
		"work": p = {"oriel": Vector2(-44.5, 48), "tamsin": Vector2(-53.8, 41.6), "corrow": Vector2(-36.5, 50), "pip": Vector2(-40, 55)}.get(id, p)
	return world.ground(p.x, p.y)

func _pick_goal() -> void:
	_pause = randf_range(2.0, 6.0)
	if (id == "vesper" and not Game.flags.get("vesper_sheltered", false)) or (id == "pip" and Game.stage in ["wake", "hunt", "cross"]):
		_goal = spot("home")
		return
	if Story.current().get("target", "") == "npc:" + id: # whoever the story needs stays where they can be found
		_goal = spot("work") + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)); _goal.y = 0
		return
	match mind.action:
		"sleep", "shelter": _goal = spot("home")
		"eat": _goal = spot("larder")
		"work": _goal = spot("work") + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
		"socialize":
			var o: Node3D = folk.get(mind.partner)
			_goal = o.position + (position - o.position).normalized() * 1.3 if o else position
			_pause = 1.0
		"approach_player":
			_goal = player.position + (position - player.position).normalized() * 1.8
			_pause = 1.0
		"patrol":
			var a := randf() * TAU; _goal = Vector3(-42 + cos(a) * 18, 0, 46 + sin(a) * 18)
		"hunt":
			_goal = Vector3(-42 + randf_range(-30, 45), 0, 46 + randf_range(-40, 45))
		_: _goal = Vector3(-42 + randf_range(-14, 14), 0, 47 + randf_range(-13, 13))
	_goal.y = 0

func _process(dt: float) -> void:
	if not mind.present: visible = false; return
	var pd := position.distance_to(player.position)
	visible = pd < 90
	Sim.player_near[id] = pd < 12
	_say = maxf(0, _say - dt)
	bubble.visible = _say > 0 and pd < 14
	label.visible = pd < 9 and not talking and player.active
	if talking:
		_turn(player.position, dt); model.speed = 0; model.look_at_point = player.position + Vector3(0, .8, 0)
		if model.pose != "sit": model.pose = "stand"
		return
	model.talk = _say > 2.5
	if mind.action != _last or Story.current().get("target", "") != _wanted:
		_wanted = Story.current().get("target", "")
		_last = mind.action
		_goal = Vector3.INF
	if _goal == Vector3.INF: _pick_goal()
	var to := (_goal - position) * Vector3(1, 0, 1)
	var moving := to.length() > .5
	var speed := 0.0
	if moving:
		speed = 5.2 if mind.action in ["hunt", "shelter"] else (3.4 if id == "pip" else 2.3)
		var dir := world.steer(position, to.normalized())
		var before := position
		position += dir * speed * dt
		_stuck = _stuck + dt if (position - before).dot(to.normalized()) < speed * dt * .25 else 0.0
		if _stuck > 1.2: _goal = Vector3.INF; _stuck = 0
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-dt * 7))
	else:
		_pause -= dt
		if mind.action == "socialize" and folk.has(mind.partner): _turn(folk[mind.partner].position, dt)
		if _pause < 0: _goal = Vector3.INF
	# Give way instead of overlapping other bodies.
	for o in folk.values() + [player]:
		if o == self or not o.visible: continue
		var away: Vector3 = (position - o.position) * Vector3(1, 0, 1)
		if away.length() < .85 and away.length() > .01: position += away.normalized() * dt * 1.6
	position.y = maxf(world.terrain.height(position.x, position.z), world.bridge_height(position))
	model.speed = speed
	model.look_at_point = player.position + Vector3(0, .8, 0) if pd < 6 and mind.action != "sleep" else Vector3.INF
	model.pose = "stand" if moving else {"sleep": "sleep", "eat": "eat", "shelter": "loaf", "work": "groom" if id == "corrow" else "sit", "socialize": "sit", "patrol": "stand", "hunt": "crouch"}.get(mind.action, "sit")

func _turn(at: Vector3, dt: float) -> void:
	var d := at - position
	rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-dt * 6))
