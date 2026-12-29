class_name Fauna
extends Node3D
## Keeps a small, balanced population around the map.
var world: World
var player: Player
var prey: Array[Prey] = []
var fox: Fox
var _meshes := {}
var _respawn := 0.0
const COUNT := 34

func setup(w: World, p: Player) -> void:
	world = w; player = p
	_meshes = {"mouse": _mouse(), "finch": _finch()}
	for i in COUNT: _spawn(i < 5)
	fox = Fox.new(); add_child(fox); fox.setup(self)

func _mouse() -> Mesh:
	var k := MeshKit.new(3)
	k.blob(Vector3(0, .12, .04), Vector3(.10, .10, .16), MeshKit.col("#9a7a5a"), MeshKit.col("#d8c4a6"), .02, 9, 6)
	k.blob(Vector3(0, .13, -.13), Vector3(.065, .062, .09), MeshKit.col("#9a7a5a"), MeshKit.col("#d8c4a6"), 0, 8, 6)
	for s in [-1.0, 1.0]:
		k.blob(Vector3(s * .055, .20, -.10), Vector3(.042, .045, .014), MeshKit.col("#c99a86"), MeshKit.col("#9a7a5a"), 0, 7, 5)
		k.blob(Vector3(s * .045, .15, -.18), Vector3(.013, .013, .013), MeshKit.col("#0c0a09"), MeshKit.col("#0c0a09"), 0, 6, 4)
	k.tube([Vector3(0, .08, .18), Vector3(.05, .05, .30), Vector3(-.02, .06, .44)], [.018, .012, .004], 5, MeshKit.col("#c99a86"), MeshKit.col("#b8877a"))
	return k.mesh(world.foliage)

func _finch() -> Mesh:
	var k := MeshKit.new(4)
	k.blob(Vector3(0, .17, 0), Vector3(.085, .09, .13), MeshKit.col("#4d6f9a"), MeshKit.col("#e8a04c"), 0, 9, 6)
	k.blob(Vector3(0, .27, -.09), Vector3(.062, .06, .062), MeshKit.col("#33507a"), MeshKit.col("#e8a04c"), 0, 8, 6)
	k.tube([Vector3(0, .265, -.14), Vector3(0, .255, -.20)], [.02, .003], 5, MeshKit.col("#d9b03c"), MeshKit.col("#d9b03c"))
	for s in [-1.0, 1.0]:
		k.blob(Vector3(s * .085, .18, .03), Vector3(.022, .065, .12), MeshKit.col("#2d456a"), MeshKit.col("#5c80ab"), 0, 7, 5)
		k.blob(Vector3(s * .045, .285, -.125), Vector3(.012, .012, .012), MeshKit.col("#0c0a09"), MeshKit.col("#0c0a09"), 0, 6, 4)
		k.tube([Vector3(s * .03, .1, 0), Vector3(s * .03, 0, -.01)], [.009, .009], 4, MeshKit.col("#8a5a3c"), MeshKit.col("#8a5a3c"))
	k.tube([Vector3(0, .17, .10), Vector3(0, .16, .27)], [.035, .05], 5, MeshKit.col("#2d456a"), MeshKit.col("#5c80ab"), .3)
	return k.mesh(world.foliage)

func _spawn(near_start := false) -> void:
	for tries in 30:
		var x := randf_range(-125, 125); var z := randf_range(-100, 125)
		if near_start: x = randf_range(76, 98); z = randf_range(68, 92)
		var h := world.terrain.height(x, z)
		if h < 1.0 or h > 16 or world.terrain.normal(x, z).y < .8: continue
		if Vector2(x + 42, z - 46).length() < 24 or Vector2(x, z).distance_to(Vector2(player.position.x, player.position.z)) < (8 if near_start else 22): continue
		var p := Prey.new()
		p.kind = "mouse" if near_start or randf() < .65 else "finch"
		p.fauna = self
		p.body = MeshInstance3D.new(); p.body.mesh = _meshes[p.kind]
		p.body.scale = Vector3.ONE * 1.25
		p.add_child(p.body)
		p.position = Vector3(x, h, z)
		add_child(p); prey.append(p)
		return

func nearest_prey(at: Vector3, r: float) -> Prey:
	var best: Prey = null
	for p in prey:
		var d := p.position.distance_to(at)
		if d < r: r = d; best = p
	return best

func catch_prey(p: Prey) -> void:
	prey.erase(p)
	if p.kind == "finch": Game.add_item("feather", 1)
	p.queue_free()

func fox_near(at: Vector3, r: float) -> Fox:
	return fox if fox and fox.mode in ["chase", "warn"] and fox.position.distance_to(at) < r else null

func _process(dt: float) -> void:
	_respawn += dt
	if _respawn > 9.0:
		_respawn = 0
		if prey.size() < COUNT: _spawn(Game.stage == "hunt" and nearest_prey(Vector3(86, 2, 80), 25) == null)
