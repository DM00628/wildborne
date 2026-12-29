class_name Player
extends CharacterBody3D
## The wild cat you play. Movement, camera, hunting, tracking and touching the world.
signal target_changed(thing: Dictionary)
const WALK := 2.6
const RUN := 5.6
const SPRINT := 9.8
const SNEAK := 2.0
const GRAVITY := 22.0
var world: World
var fauna: Fauna
var folk: Dictionary = {}
var model: CatModel
var cam: Camera3D
var yaw := PI * .5
var cam_pitch := -.26
var active := false
var crouching := false
var state := "ground" # ground air pounce climb swim
var target := {}
var touch_move := Vector2.ZERO
var camera_focus: Node3D = null
var scent_time := 0.0
var noise := 0.0
var frame_shift := 0.0
var _dist := 4.6
var _cam_pos := Vector3.ZERO
var _coyote := 0.0
var _swipe := 0.0
var _pose_hold := 0.0
var _hold_pose := ""
var _step := 0.0
var _hurt := 0.0
var _region := ""
var _bound_note := 0.0
var _scan := 0.0
var _fall_from := 0.0
var _cool := 0.0
var _tilt := Basis.IDENTITY
var trail: MultiMeshInstance3D

func setup(w: World) -> void:
	world = w
	collision_layer = 0
	collision_mask = World.L_SOLID
	floor_max_angle = deg_to_rad(52)
	floor_snap_length = .45
	var cs := CollisionShape3D.new()
	var s := SphereShape3D.new(); s.radius = .3
	cs.shape = s; cs.position.y = .3
	add_child(cs)
	model = CatModel.new()
	add_child(model)
	rebuild()
	cam = Camera3D.new()
	cam.fov = 62; cam.near = .1; cam.far = 420
	cam.top_level = true
	add_child(cam)
	trail = world._motes(48, Color("#9fe7ff"), .22)
	trail.material_override.set_shader_parameter("blink", .5)
	trail.visible = false
	Bus.player_hurt.connect(func(): _hurt = 1.0; Audio.play("hurt"))

func rebuild() -> void:
	model.build(Game.profile)

func place(p: Vector3, face := 0.0) -> void:
	position = p + Vector3(0, .1, 0)
	velocity = Vector3.ZERO
	model.rotation.y = face
	yaw = face
	state = "ground"
	_cam_pos = Vector3.ZERO

func look(delta: Vector2) -> void:
	yaw -= delta.x
	cam_pitch = clampf(cam_pitch - delta.y * (-1.0 if Settings.invert_y else 1.0), -1.15, .55)

func _unhandled_input(e: InputEvent) -> void:
	if not active: return
	# Some browsers and embedded views refuse pointer lock; dragging still turns the camera there.
	if e is InputEventMouseMotion and not Settings.touch_ui and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or e.button_mask != 0):
		look(e.relative * .0026 * Settings.sensitivity)
	elif e.is_action_pressed("crouch"): crouching = not crouching
	elif e.is_action_pressed("interact"): interact()
	elif e.is_action_pressed("eat"): try_eat()
	elif e.is_action_pressed("scent"): sniff()
	elif e.is_action_pressed("attack"):
		if e is InputEventMouseButton and (Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or e.device == InputEvent.DEVICE_ID_EMULATION): return
		attack()

func forward() -> Vector3: return Vector3(-sin(model.rotation.y), 0, -cos(model.rotation.y))

func hold_pose(p: String, t: float) -> void:
	_hold_pose = p; _pose_hold = t

func _physics_process(dt: float) -> void:
	if world == null: return
	var v := Vector2.ZERO
	if active:
		v = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if touch_move != Vector2.ZERO: v = touch_move
		look(Input.get_vector("look_left", "look_right", "look_up", "look_down") * dt * 2.6 * Settings.sensitivity)
	if _pose_hold > 0: v = Vector2.ZERO
	var dir := (Vector3(v.x, 0, v.y)).rotated(Vector3.UP, yaw)
	var strength := minf(1.0, dir.length())
	if strength > .01: dir = dir.normalized()
	_cool = maxf(0, _cool - dt); _swipe = maxf(0, _swipe - dt); _pose_hold = maxf(0, _pose_hold - dt)
	var ground_h := world.terrain.height(position.x, position.z)
	Game.in_water = position.y < -.15 and ground_h < -.2
	var tired := Game.energy < 12.0
	var sprinting := active and Input.is_action_pressed("sprint") and strength > .5 and Game.stamina > 1.0 and not crouching and state != "swim"
	var top := SPRINT if sprinting else (SNEAK if crouching else (WALK if Input.is_action_pressed("walk") else RUN * maxf(.35, strength)))
	if tired: top *= .72
	if Game.injury > 0: top *= .8
	top *= 1.0 + .015 * (Game.level("exploration") - 1)
	Game.exerting = sprinting or state == "climb"
	if sprinting: Game.stamina = maxf(0, Game.stamina - 13 * dt)
	elif state != "climb": Game.stamina = minf(100, Game.stamina + (17 if Game.food > 15 else 8) * dt)
	match state:
		"ground", "air": _move_ground(dt, dir, strength, top)
		"pounce":
			velocity.y -= GRAVITY * dt
			_check_pounce()
			if is_on_floor() and velocity.y <= 0: state = "ground"; _cool = .25; Audio.play("land", -8)
		"climb": _move_climb(dt, dir, strength)
		"swim": _move_swim(dt, dir, strength)
	if Game.in_water and state != "swim" and state != "climb":
		state = "swim"; crouching = false; Audio.play("splash")
	move_and_slide()
	_bounds()
	if strength > .1 and state != "pounce" and state != "climb":
		model.rotation.y = lerp_angle(model.rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-dt * 11))
	Game.position = position
	Game.sheltered = world.is_sheltered(position)
	var planar := Vector2(velocity.x, velocity.z).length()
	noise = 0.0 if planar < .3 else (.25 if crouching else (planar / RUN) * (1.0 + (.6 if sprinting else 0.0)))
	_animate(dt, planar)
	_scan -= dt
	if _scan < 0: _scan = .12; _find_target(); _regions()
	_scent(dt)

func _move_ground(dt: float, dir: Vector3, strength: float, top: float) -> void:
	var want := dir * top if strength > .05 else Vector3.ZERO
	var on := is_on_floor()
	var rate := 34.0 if on else 11.0
	var flat := Vector3(velocity.x, 0, velocity.z).move_toward(want, rate * dt)
	velocity.x = flat.x; velocity.z = flat.z
	_coyote = .14 if on else _coyote - dt
	if on:
		if state == "air":
			var drop := _fall_from - position.y
			Audio.play("land", -14 + minf(drop, 6) * 1.5)
			if drop > 7.5:
				Game.injury = maxf(Game.injury, 3.0)
				Game.hurt((drop - 6.0) * 4.0)
				Bus.toast.emit("You landed badly. A sprain will slow you for a while; rest or sunwort helps.", "warn")
			state = "ground"
		_fall_from = position.y
	else:
		velocity.y -= GRAVITY * dt * (1.0 if velocity.y > 0 else 1.25)
		if state == "ground" and _coyote <= 0: state = "air"
		_fall_from = maxf(_fall_from, position.y)
	if active and Input.is_action_just_pressed("jump") and _coyote > 0 and _pose_hold <= 0:
		velocity.y = 8.6; _coyote = 0; state = "air"; crouching = false
		_fall_from = position.y
		Game.stamina = maxf(0, Game.stamina - 4)
		Audio.play("jump", -10)
	if active and Input.is_action_pressed("jump") and strength > .2 and Game.stamina > 4 and _wall(dir).size() > 0:
		state = "climb"; velocity = Vector3.ZERO

func _wall(dir: Vector3, up := .35) -> Dictionary:
	var a := global_position + Vector3(0, up, 0)
	var q := PhysicsRayQueryParameters3D.create(a, a + dir * .85, World.L_CLIMB)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit if not hit.is_empty() and absf(hit.normal.y) < .5 else {}

func _move_climb(dt: float, dir: Vector3, strength: float) -> void:
	var fwd := forward()
	var hit := _wall(fwd)
	Game.stamina = maxf(0, Game.stamina - 9 * dt)
	if hit.is_empty() and _wall(fwd, .05).is_empty():
		velocity = Vector3(0, 5.2, 0) + fwd * 3.6 # haul up over the lip
		state = "air"; _fall_from = position.y
		Game.gain_xp("exploration", 1.0)
		return
	if not Input.is_action_pressed("jump") or Game.stamina <= 0:
		state = "air"; velocity = -fwd * 1.5; _fall_from = position.y
		return
	if not hit.is_empty():
		model.rotation.y = lerp_angle(model.rotation.y, atan2(hit.normal.x, hit.normal.z), 1.0 - exp(-dt * 12))
	var side := Vector3(-fwd.z, 0, fwd.x)
	velocity = Vector3.UP * 3.7 + fwd * 1.0 + side * dir.dot(side) * strength * 1.6

func _move_swim(dt: float, dir: Vector3, strength: float) -> void:
	velocity.x = move_toward(velocity.x, dir.x * 3.0 * strength, 9 * dt)
	velocity.z = move_toward(velocity.z, dir.z * 3.0 * strength + .5, 9 * dt)
	velocity.y = (-.42 - position.y) * 5.0
	if world.terrain.height(position.x, position.z) > -.38:
		state = "ground"; velocity.y = 1.5
	elif active and Input.is_action_just_pressed("jump") and _wall(dir).is_empty(): velocity.y = 3.0

func _bounds() -> void:
	_bound_note -= get_physics_process_delta_time()
	var c := Vector3(clampf(position.x, -146, 146), position.y, clampf(position.z, -140, 146))
	if c != position:
		position = c
		if _bound_note <= 0:
			_bound_note = 20
			Bus.toast.emit("The river runs on toward Reedhaven. That road is for another season." if position.z > 140 else "The high country belongs to Stoneward. You are not ready for that climb.", "info")
	if position.y < -12: place(world.ground(position.x, position.z), yaw)

func _animate(dt: float, planar: float) -> void:
	model.speed = planar
	var p := "stand"
	if _pose_hold > 0: p = _hold_pose
	elif state == "climb": p = "climb"
	elif state == "swim": p = "swim"
	elif state == "pounce": p = "pounce"
	elif state == "air": p = "jump" if velocity.y > 0 else "fall"
	elif _swipe > 0: p = "swipe"
	elif crouching: p = "crouch"
	model.pose = p
	var up := Vector3.UP
	if state == "ground" and is_on_floor(): up = get_floor_normal()
	var local_up := up.rotated(Vector3.UP, -model.rotation.y)
	var want := Basis(Vector3.RIGHT, PI * .44 if state == "climb" else atan2(local_up.z, local_up.y)) * Basis(Vector3.BACK, clampf(-atan2(local_up.x, local_up.y) * .5, -.3, .3))
	_tilt = _tilt.slerp(want, 1.0 - exp(-dt * 10)).orthonormalized()
	model.skeleton.basis = _tilt
	model.skeleton.position = Vector3(0, .1, .25) if state == "climb" else Vector3.ZERO
	_hurt = maxf(0, _hurt - dt * 2.4)
	model.set_hurt(_hurt)
	model.set_pupil(.95 if crouching or Game.is_night() else .38)
	model.look_at_point = target.pos + Vector3(0, .5, 0) if not target.is_empty() else Vector3.INF
	if state == "ground" and planar > .6:
		_step += planar * dt
		if _step > (1.5 if planar > 7 else .85):
			_step = 0
			Audio.play("step", -26 if crouching else -17, randf_range(.85, 1.2))

# --- hunting and fighting -------------------------------------------------

func attack() -> void:
	if _cool > 0 or _pose_hold > 0 or state != "ground": return
	var foe := fauna.fox_near(position, 3.0)
	if foe and not crouching:
		_swipe = .32; _cool = .42
		Audio.play("whoosh", -6)
		model.rotation.y = atan2(position.x - foe.position.x, position.z - foe.position.z)
		foe.struck(1.0 + .25 * (Game.level("combat") - 1), position)
		return
	# Lean toward prey inside a forgiving cone so touch players are not punished.
	var f := forward()
	var prey := fauna.nearest_prey(position, 6.0)
	if prey:
		var d: Vector3 = prey.position - position; d.y = 0
		if d.normalized().dot(f) > .55: f = d.normalized()
	model.rotation.y = atan2(-f.x, -f.z)
	var reach := 8.2 + .3 * (Game.level("hunting") - 1) if crouching else 6.6
	velocity = f * reach + Vector3(0, 4.7, 0)
	state = "pounce"; crouching = false; _cool = .5
	Game.stamina = maxf(0, Game.stamina - 8)
	Audio.play("whoosh", -8, .8)

func _check_pounce() -> void:
	var prey := fauna.nearest_prey(position, 1.15 + .05 * Game.level("hunting"))
	if prey == null: return
	if int(Game.items.prey) >= Game.CARRY.prey:
		Bus.toast.emit("Your jaws are full. Eat, or carry this to a larder.", "info")
		state = "ground"
		return
	fauna.catch_prey(prey)
	velocity *= .2
	state = "ground"
	hold_pose("eat", .5)
	Audio.play("catch")
	Game.add_item("prey", 1)
	Game.gain_xp("hunting", 10)
	Bus.toast.emit("Caught a %s." % prey.kind, "good")
	Bus.story_event.emit("caught")

func try_eat() -> void:
	if Game.eat():
		hold_pose("eat", 1.3)
		Audio.play("eat")

# --- tracking -------------------------------------------------------------

func sniff() -> void:
	if scent_time > 0: return
	scent_time = 7.0
	Audio.play("scent", -6)
	Game.gain_xp("exploration", .5)

func _scent(dt: float) -> void:
	if scent_time <= 0:
		if trail.visible: trail.visible = false
		return
	scent_time -= dt
	trail.visible = true
	var goal := objective_point()
	var prey := fauna.nearest_prey(position, 46.0)
	var pts := [goal, prey.position if prey else Vector3.INF]
	for i in 48:
		var to: Vector3 = pts[1] if i % 3 == 0 and pts[1] != Vector3.INF else pts[0]
		if to == Vector3.INF:
			trail.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * .001), Vector3(0, -50, 0)))
			continue
		var t := fposmod(float(i) / 48.0 + scent_time * -.035, 1.0)
		var span := minf(1.0, 26.0 / maxf(1.0, to.distance_to(position)))
		var p := position.lerp(to, t * span)
		var side := Vector3(-(to.z - position.z), 0, to.x - position.x).normalized()
		p += side * sin(t * 9.0) * 1.1 * sin(t * PI)
		p.y = maxf(world.terrain.height(p.x, p.z), 0) + .45
		trail.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * (.34 if i % 3 else .22) * sin(t * PI)), p))
	trail.material_override.set_shader_parameter("amount", minf(1.0, scent_time))

func objective_point() -> Vector3:
	var t: String = Story.current().get("target", "")
	if t.begins_with("npc:"):
		var n: Variant = folk.get(t.substr(4))
		return n.position if n else Vector3.INF
	if t.begins_with("at:"):
		var p := t.substr(3).split(",")
		return world.ground(float(p[0]), float(p[1]))
	if t == "prey":
		var q := fauna.nearest_prey(position, 90.0)
		return q.position if q else Vector3.INF
	return Vector3.INF

# --- touching the world ---------------------------------------------------

func _find_target() -> void:
	var best := {}
	var s := 99.0
	if active and state in ["ground", "swim"]:
		for id in folk:
			var n: Node3D = folk[id]
			if not n.visible: continue
			var d := n.position.distance_to(position) - .6
			if d < 1.9 and d - 2.0 < s: # someone to talk to always outranks something to touch
				s = d - 2.0; best = {"kind": "talk", "id": id, "pos": n.position, "prompt": "Talk to " + Sim.minds[id].display}
		for t in world.things:
			if not t.on: continue
			var d: float = t.pos.distance_to(position)
			if d < t.r and d < s:
				if t.kind == "larder" and not Story.met(["flag:met_oriel"]): continue
				s = d; best = t
		if best.is_empty() and world.terrain.height(position.x, position.z) < .7:
			var a := position + forward() * 1.2
			if world.terrain.height(a.x, a.z) < .05: best = {"kind": "drink", "id": "river", "pos": a, "prompt": "Drink"}
	if best.get("id", "") != target.get("id", ""):
		target = best
		target_changed.emit(best)
	else: target = best

func interact() -> void:
	if target.is_empty() or _pose_hold > 0: return
	var t := target
	var d: Vector3 = t.pos - position
	if Vector2(d.x, d.z).length() > .2: model.rotation.y = atan2(-d.x, -d.z)
	match t.kind:
		"talk": Bus.dialogue_requested.emit(t.id)
		"drink":
			hold_pose("eat", 1.4); Audio.play("drink")
			Game.water = minf(100, Game.water + 45)
			if t.id == "moonwell": Game.health = minf(100, Game.health + 25); Game.injury = 0; Game.gain_xp("healing", 2)
			Bus.needs_changed.emit(); Bus.story_event.emit("drank")
		"herb":
			if Game.add_item("sunwort", 1) == 0:
				Bus.toast.emit("You cannot carry more sunwort.", "info"); return
			hold_pose("eat", .7); Audio.play("pick")
			t.on = false; t.node.visible = false
			Game.gain_xp("healing", 6)
			Bus.toast.emit("Gathered sunwort (%d)." % Game.items.sunwort, "good")
			if Game.injury > 0 and Game.level("healing") >= 2:
				Game.injury = 0; Bus.toast.emit("You chew a leaf and work the sprain loose.", "good")
			Bus.story_event.emit("herb")
		"whisper":
			var id: String = t.id.substr(6)
			for s in World.STONES:
				if s[0] == id:
					var fresh := not Game.stones.has(id)
					if fresh: Game.stones.append(id); Game.gain_xp("exploration", 18)
					Audio.play("chime")
					Bus.toast.emit("\"%s\"%s" % [s[3], "\nWhisper-stones heard: %d of %d" % [Game.stones.size(), World.STONES.size()] if fresh else ""], "whisper")
		"larder": _give_prey()
		"rest", "fish", "stone_main": Bus.story_event.emit("use_" + t.kind)

func _give_prey() -> void:
	var kind := "prey" if int(Game.items.prey) > 0 else "fish"
	if int(Game.items[kind]) == 0:
		Bus.toast.emit("The larder holds %d. You have nothing to add." % int(Sim.larder), "info")
		return
	Game.add_item(kind, -1)
	Sim.larder = minf(20, Sim.larder + 1)
	Game.flags["shared"] = float(Game.flags.get("shared", 0)) + 1
	Game.add_rep("briarwatch", 2)
	Game.gain_xp("leadership", 5)
	Audio.play("pick")
	var near := []
	for id in folk:
		if folk[id].visible and folk[id].position.distance_to(position) < 16 and Sim.minds[id].action != "sleep": near.append(id)
	Sim.witness("shared_food", 4.0, near)
	Bus.toast.emit("Shared with the larder (%d stored)%s" % [int(Sim.larder), ". Others noticed." if near else "."], "good")
	Bus.story_event.emit("shared")
	if float(Game.flags.shared) >= 2: Bus.story_event.emit("shared_two")

func _regions() -> void:
	var r := Terrain.place_at(position)
	if r == _region: return
	_region = r
	if r == "": return
	Bus.region_entered.emit(r)
	if not Game.discovered.has(r):
		Game.discovered.append(r)
		Game.gain_xp("exploration", 12)

# --- camera ---------------------------------------------------------------

func _process(dt: float) -> void:
	if cam == null or world == null or not cam.current: return
	var at := global_position + Vector3(0, .75, 0)
	var want := 4.4 if not crouching else 3.5
	var y := yaw; var p := cam_pitch
	if camera_focus:
		var mid := (global_position + camera_focus.global_position) * .5 + Vector3(0, .62, 0)
		var across := camera_focus.global_position - global_position
		y = atan2(across.x, across.z) + PI * .5 - .35
		at = mid; p = -.10; want = 3.1
	var dir := Vector3(sin(y) * cos(p), -sin(p), cos(y) * cos(p))
	var q := PhysicsRayQueryParameters3D.create(at, at + dir * (want + .3), World.L_CAMERA)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty(): want = maxf(.9, at.distance_to(hit.position) - .3)
	_dist = lerpf(_dist, want, 1.0 - exp(-dt * (18.0 if want < _dist else 5.0)))
	if _cam_pos == Vector3.ZERO: _cam_pos = at
	_cam_pos = _cam_pos.lerp(at, 1.0 - exp(-dt * (6.0 if camera_focus else 16.0)))
	var pos := _cam_pos + dir * _dist
	pos.y = maxf(pos.y, maxf(world.terrain.height(pos.x, pos.z), 0.0) + .28)
	cam.global_position = cam.global_position.lerp(pos, 1.0 - exp(-dt * 7)) if camera_focus else pos
	# Slide the frame so panels never cover the cats being looked at.
	cam.v_offset = lerpf(cam.v_offset, -.62 if camera_focus else 0.0, 1.0 - exp(-dt * 6))
	cam.h_offset = lerpf(cam.h_offset, frame_shift, 1.0 - exp(-dt * 6))
	cam.look_at(_cam_pos + Vector3(0, .12, 0))
	cam.fov = lerpf(cam.fov, 70.0 if Game.exerting and velocity.length() > 7 and not Settings.reduce_motion else 62.0, 1.0 - exp(-dt * 4))
