class_name Fox
extends Node3D
## The Foxglove vixen. She guards her thicket and backs down when it stops being worth it.
var fauna: Fauna
var model: CatModel
var mode := "prowl"
var nerve := 5.0
var _t := 0.0
var _goal := Vector3.ZERO
var _bite := 0.0
var _flash := 0.0
var home := Vector3(110, 0, 26)

func setup(f: Fauna) -> void:
	fauna = f
	model = CatModel.new(); add_child(model)
	model.build({"species": "fox", "base": "#b8622c", "second": "#33211a", "pale_color": "#f1e7d6", "eye": "#d99a2b", "pattern": 0, "points": 1.0, "pale": 1.0, "ears": .8, "tail": 1.0, "legs": .6, "build": .5, "size": 1.42})
	position = fauna.world.ground(home.x, home.z)

func struck(power: float, from: Vector3) -> void:
	nerve -= power
	_flash = 1.0
	Audio.play("yelp", -4)
	position += (position - from).normalized() * Vector3(1, 0, 1) * .8
	Game.gain_xp("combat", 4)
	if nerve <= 0 and mode != "flee":
		mode = "flee"; _t = 14.0
		Game.gain_xp("combat", 18)
		Game.flags["fox_driven"] = true
		Bus.toast.emit("The vixen breaks off. She will think twice about you now.", "good")

func _process(dt: float) -> void:
	var p := fauna.player
	var d := position.distance_to(p.position)
	visible = d < 110
	if d > 100: return
	_t -= dt; _bite -= dt
	_flash = maxf(0, _flash - dt * 3); model.set_hurt(_flash)
	var from_home := Vector2(p.position.x - home.x, p.position.z - home.z).length()
	var night := 1.25 if Game.is_night() else 1.0
	var speed := 0.0
	match mode:
		"prowl":
			speed = 1.9
			if _t < 0 or position.distance_to(_goal) < 1.5:
				_t = randf_range(4, 9)
				_goal = fauna.world.ground(home.x + randf_range(-20, 20), home.z + randf_range(-18, 18))
			if p.active and from_home < 27 * night and d < (7 if p.crouching else 14) * night and not Game.sheltered:
				mode = "warn"; _t = 1.7
				Audio.play("growl")
				Bus.toast.emit("A growl from the foxgloves. This ground is taken.", "warn")
		"warn":
			_goal = p.position
			if d > 20: mode = "prowl"
			elif _t < 0: mode = "chase"; nerve = 5.0
		"chase":
			_goal = p.position
			speed = 7.2 if d > 1.7 else 0.0
			if from_home > 40 or d > 30 or p.state == "climb" or p.position.y > position.y + 3.0 or Game.in_water or not p.active: mode = "prowl"; _t = 6; _goal = home
			elif d < 1.9 and _bite < 0:
				_bite = 1.35
				model.pose = "pounce"
				Game.hurt(13.0); Audio.play("growl", -4, 1.3)
				if randf() < .25: Game.injury = maxf(Game.injury, 4.0)
		"flee":
			_goal = home + (position - p.position).normalized() * 30
			speed = 8.5
			if _t < 0: mode = "prowl"; nerve = 5.0
	if speed > 0:
		var dir := (_goal - position) * Vector3(1, 0, 1)
		if dir.length() > .1:
			dir = fauna.world.steer(position, dir.normalized())
			position += dir * speed * dt
			rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), dt * 8)
	else:
		var f := p.position - position
		rotation.y = lerp_angle(rotation.y, atan2(-f.x, -f.z), dt * 6)
	position.y = fauna.world.terrain.height(position.x, position.z)
	model.speed = speed
	model.look_at_point = p.position + Vector3(0, .6, 0) if d < 18 else Vector3.INF
	model.pose = "pounce" if _bite > 1.05 else ("crouch" if mode == "warn" else "stand")
