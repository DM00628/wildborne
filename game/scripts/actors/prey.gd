class_name Prey
extends Node3D
## Small wary animals. Awareness rises with noise, speed and closeness, and falls when you hold still.
var kind := "mouse"
var fauna: Fauna
var alert := 0.0
var fleeing := 0.0
var _dir := Vector3.FORWARD
var _wait := 0.0
var _fly := 0.0
var _t := randf() * 9.0
var body: MeshInstance3D

func _process(dt: float) -> void:
	var pl := fauna.player
	var d := position.distance_to(pl.position)
	visible = d < 70
	if d > 60: return
	_t += dt
	var hearing := (13.0 if kind == "mouse" else 15.0) * (1.0 - .04 * minf(6, Game.level("hunting") - 1))
	if Game.weather == "rain": hearing *= .75 # rain hides a hunter
	if pl.active and d < hearing:
		var close := 1.0 - d / hearing
		alert += (pl.noise * 1.5 * close + (.55 if d < 1.6 else 0.0)) * dt
	alert = clampf(alert - .16 * dt, 0, 1.2)
	if alert >= 1.0 and fleeing <= 0:
		fleeing = 3.2
		_dir = (position - pl.position) * Vector3(1, 0, 1)
		_dir = _dir.normalized().rotated(Vector3.UP, randf_range(-.6, .6))
		if d < 14: Audio.play("squeak" if kind == "mouse" else "bird1", -10, randf_range(1.0, 1.3))
	var speed := 0.0
	if fleeing > 0:
		fleeing -= dt
		speed = 7.4 if kind == "mouse" else 8.0
		if kind == "finch": _fly = minf(5.5, _fly + dt * 5)
		if fleeing <= 0: alert = .3; _wait = 1
	else:
		_fly = maxf(0, _fly - dt * 3)
		_wait -= dt
		if _wait < 0:
			_wait = randf_range(.8, 3.2)
			_dir = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) if randf() < .55 else Vector3.ZERO
		speed = 1.3 if _dir != Vector3.ZERO and alert < .4 else 0.0
	if speed > 0:
		var go := fauna.world.steer(position, _dir, _fly > 1.0)
		var ahead := position + go * .8
		if _fly < 1.0 and fauna.world.terrain.normal(ahead.x, ahead.z).y < .80: # small feet avoid cliffs
			_dir = _dir.rotated(Vector3.UP, 1.9); go = Vector3.ZERO
		position += go * speed * dt
		if go != Vector3.ZERO: body.rotation.y = lerp_angle(body.rotation.y, atan2(-go.x, -go.z), dt * 12)
	position.x = clampf(position.x, -130, 130); position.z = clampf(position.z, -105, 130)
	position.y = maxf(fauna.world.terrain.height(position.x, position.z), 0) + _fly
	body.position.y = absf(sin(_t * (18 if speed > 2 else 9))) * (.10 if speed > 0 else .0)
	body.rotation.z = sin(_t * 26) * .35 if _fly > .3 else 0.0
	body.scale.y = 1.0 + (.18 if alert > .4 else 0.0) # sits up tall when suspicious
