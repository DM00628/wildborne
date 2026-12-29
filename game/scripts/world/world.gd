class_name World
extends Node3D
## Assembles Whisperwood and owns everything a cat can touch in it.
signal progress(fraction: float, label: String)
const L_SOLID := 1
const L_CLIMB := 2
const L_CAMERA := 4
const STONES := [
	["driftwood", 88, 108, "The river took their voices first. So the cats who stayed learned to speak to the stones."],
	["stair", -84, -70, "Four sisters climbed the stair. One loved the wood, one the mountain, one the water, one the dark."],
	["fall", 24, -122, "Behind the falling water, nothing you say is heard by anyone but the falling water."],
	["oak", -8.6, -20.4, "From here Briarwatch once lit a lantern every dusk, so that the fourth sister could find her way home."],
	["moon", 110, -60, "She never came. They let the lantern go out. That is the part nobody tells the young."],
	["rise", -116, 18, "Sunwort grows where a promise was kept. Dig here and you will find only roots, and more roots."],
	["fox", 116, 34, "The fox was here before the four. It remembers being asked, politely, to share."],
	["south", -20, 112, "A forest is a very long conversation. Try to leave it kinder than you found it."]]
const SUNWORT := [[-104, 8], [-98, 2], [-110, 0], [-96, 16], [-112, 14], [-101, 22], [-88, 6], [-70, 24], [-30, -30], [12, -50], [-60, -40], [0, 84], [88, 66], [-120, -20]]
const DENS := [["oriel", -58, 58], ["corrow", -30, 62], ["tamsin", -60, 38], ["pip", -46, 66], ["guest", -26, 32]]

var terrain: Terrain
var forest: Array = [] # tree chunks, thinned with distance on phones
var things: Array = [] # interactables: {id, kind, pos, r, prompt, node, on}
var obstacles := {} # Vector2i cell -> Array[Vector3(x, z, radius)]
var shelters: Array = [Vector3(27, 0, -121)]
var foliage: ShaderMaterial
var pine_mat: ShaderMaterial
var glow_mat: StandardMaterial3D
var solids: StaticBody3D
var waterfall_mat: ShaderMaterial
var grass_root: Node3D
var _rng := RandomNumberGenerator.new()

func mat(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	return m

func build() -> void:
	_rng.seed = 90210
	progress.emit(0.05, "Raising the hills"); await get_tree().process_frame
	terrain = Terrain.new()
	foliage = mat("res://shaders/foliage.gdshader")
	pine_mat = mat("res://shaders/foliage.gdshader")
	pine_mat.set_shader_parameter("evergreen", 1.0)
	glow_mat = StandardMaterial3D.new()
	glow_mat.vertex_color_use_as_albedo = true
	glow_mat.emission_enabled = true
	glow_mat.emission = Color("#4fd6c8")
	glow_mat.emission_energy_multiplier = 0.5
	solids = StaticBody3D.new()
	add_child(solids)
	add_child(terrain.collider())
	var tm := mat("res://shaders/terrain.gdshader")
	for j in 5:
		progress.emit(0.15 + j * 0.05, "Raising the hills"); await get_tree().process_frame
		for i in 5: add_child(terrain.build_chunk(i, j, Terrain.N / 5, tm))
	progress.emit(0.4, "Letting the river in"); await get_tree().process_frame
	var water := MeshInstance3D.new()
	water.mesh = terrain.water_mesh(mat("res://shaders/water.gdshader"))
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	_hushfall()
	progress.emit(0.5, "Growing old trees"); await get_tree().process_frame
	_trees()
	progress.emit(0.62, "Scattering stones and fern"); await get_tree().process_frame
	_undergrowth()
	progress.emit(0.7, "Weaving the dens"); await get_tree().process_frame
	_briarwatch(); _old_stair(); _lantern_oak(); _moonwell(); _bridge()
	_stones(); _herbs()
	for k in [["reeds_a", 44, 20], ["reeds_b", 62, 8], ["pool", 28, -98]]:
		add_thing(k[0], "fish", Vector3(k[1], 0, k[2]), 5.0, "Watch the water for fish", null)
	await _grass()
	refresh_quality()
	Bus.settings_changed.connect(refresh_quality)
	progress.emit(1.0, "Listening")

func ground(x: float, z: float) -> Vector3: return Vector3(x, terrain.height(x, z), z)

func add_thing(id: String, kind: String, pos: Vector3, r: float, prompt: String, node: Node3D) -> Dictionary:
	var t := {"id": id, "kind": kind, "pos": pos, "r": r, "prompt": prompt, "node": node, "on": true}
	things.append(t)
	return t

# --- helpers --------------------------------------------------------------

func _solid(shape: Shape3D, xf: Transform3D, layer: int) -> void:
	var b := solids
	if layer != L_SOLID:
		b = get_node_or_null("Solid%d" % layer)
		if b == null:
			b = StaticBody3D.new(); b.name = "Solid%d" % layer; b.collision_layer = layer
			add_child(b)
	var o := b.create_shape_owner(b)
	b.shape_owner_set_transform(o, xf)
	b.shape_owner_add_shape(o, shape)

func _block_at(x: float, z: float, r: float) -> void:
	var c := Vector2i(floori(x / 8.0), floori(z / 8.0))
	if not obstacles.has(c): obstacles[c] = []
	obstacles[c].append(Vector3(x, z, r))

## Bends a walking direction around trunks, rocks and deep water.
func steer(p: Vector3, dir: Vector3, allow_water := false) -> Vector3:
	var out := dir
	var c := Vector2i(floori(p.x / 8.0), floori(p.z / 8.0))
	for i in range(-1, 2):
		for j in range(-1, 2):
			for o in obstacles.get(c + Vector2i(i, j), []):
				var d := Vector3(p.x - o.x, 0, p.z - o.y)
				var gap: float = d.length() - o.z - 0.35
				if gap < 1.6 and d.dot(dir) < 0.3:
					var side := Vector3(-d.z, 0, d.x).normalized()
					if side.dot(dir) < 0: side = -side
					out += (d.normalized() * 0.7 + side) * (1.6 - gap) * 0.9
	if not allow_water:
		var a := p + out.normalized() * 1.6
		if terrain.height(a.x, a.z) < 0.15 and not (absf(a.z - 62.0) < 1.0 and a.x > 34 and a.x < 68): out -= dir * 1.4
	out.y = 0
	return out.normalized() if out.length() > 0.05 else dir

func _multi(mesh: Mesh, xfs: Array, tints: Array, range_end := 0.0, shadows := true, parent: Node3D = null) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	var ctr := Vector3.ZERO
	for x in xfs: ctr += x.origin
	ctr /= maxf(1.0, xfs.size())
	for k in xfs.size():
		mm.set_instance_transform(k, Transform3D(xfs[k].basis, xfs[k].origin - ctr))
		mm.set_instance_color(k, tints[k])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.position = ctr
	if range_end > 0.0: mi.visibility_range_end = range_end
	if not shadows: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent else self).add_child(mi)
	return mi

func _show(mesh: Mesh, pos: Vector3, yaw := 0.0, s := 1.0, range_end := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation.y = yaw
	mi.scale = Vector3.ONE * s
	if range_end > 0.0: mi.visibility_range_end = range_end
	add_child(mi)
	return mi

func _clear_of_places(x: float, z: float, pad: float) -> bool:
	for f in Terrain.FLATS:
		if Vector2(x - f[0], z - f[1]).length() < f[2] * 0.95 + pad: return false
	return Terrain.path_distance(x, z) > 2.4 + pad

# --- plants ---------------------------------------------------------------

func _oak(s: int) -> Mesh:
	var k := MeshKit.new(s)
	var bark := MeshKit.col("#5d4433"); var bark2 := MeshKit.col("#80634a")
	var lean := Vector3(k.rng.randf_range(-.7, .7), 0, k.rng.randf_range(-.7, .7))
	k.tube([Vector3.ZERO, Vector3(0, .7, 0) + lean * .1, Vector3(0, 2.6, 0) + lean * .4, Vector3(0, 5.2, 0) + lean], [1.15, .68, .52, .40], 8, bark, bark2)
	for i in 5:
		var a := TAU * i / 5.0 + k.rng.randf()
		k.tube([Vector3(cos(a) * .4, .55, sin(a) * .4), Vector3(cos(a) * 1.2, .12, sin(a) * 1.2), Vector3(cos(a) * 1.9, -.25, sin(a) * 1.9)], [.30, .2, .05], 5, bark, bark)
	var top := MeshKit.col("#86a54a", 0); var low := MeshKit.col("#2f5a38", 0)
	for i in 5:
		var a := TAU * i / 5.0 + k.rng.randf() * .7
		var c := Vector3(cos(a) * 2.5, 5.6 + k.rng.randf() * 1.5, sin(a) * 2.5) + lean
		k.tube([Vector3(0, 4.0, 0) + lean * .8, c.lerp(Vector3(0, 5, 0) + lean, .4), c], [.24, .16, .06], 5, bark, bark2)
		k.canopy(c, Vector3(2.1, 1.35, 2.1) * k.rng.randf_range(.85, 1.15), top, low, 64, .48)
	k.canopy(Vector3(0, 8.1, 0) + lean, Vector3(2.5, 1.7, 2.5), top.lightened(.06) * Color(1, 1, 1, 0), low, 84, .5)
	return k.mesh(foliage)

func _pine(s: int) -> Mesh:
	var k := MeshKit.new(s)
	k.tube([Vector3.ZERO, Vector3(0, .8, 0), Vector3(0, 12.0, 0)], [.62, .38, .06], 7, MeshKit.col("#4e3a2f"), MeshKit.col("#6d5545"))
	var top := MeshKit.col("#5f8f63", 0); var low := MeshKit.col("#1f4438", 0)
	for t in 7:
		var y := 2.6 + t * 1.45
		var r := 2.9 * (1.0 - t / 8.0) + .25
		var n := 11 - t
		for i in n: # drooping boughs, each a ridge of two quads
			var a := TAU * (i + .5 * (t % 2)) / n + k.rng.randf() * .25
			var d := Vector3(cos(a), 0, sin(a)); var sd := Vector3(-d.z, 0, d.x) * r * .30
			var q := k.V.size()
			var rr := r * k.rng.randf_range(.85, 1.15)
			var nn := (d + Vector3(0, 1.1, 0)).normalized()
			k.vert(Vector3(0, y + 1.25, 0), nn, low); k.vert(d * rr * .55 + sd + Vector3(0, y + .15, 0), nn, top.lerp(low, .4)); k.vert(d * rr + Vector3(0, y - .55, 0), nn, top); k.vert(d * rr * .55 - sd + Vector3(0, y + .15, 0), nn, top.lerp(low, .4))
			k.vert(d * rr * .55 + Vector3(0, y + .55, 0), nn, top)
			k.I.append_array([q, q + 1, q + 4, q + 1, q + 2, q + 4, q + 2, q + 3, q + 4, q + 3, q, q + 4])
	return k.mesh(pine_mat)

func _birch(s: int) -> Mesh:
	var k := MeshKit.new(s)
	var pts := [Vector3.ZERO, Vector3(.1, 2.5, 0), Vector3(.35, 5.5, .1), Vector3(.3, 8.4, .3)]
	k.tube(pts, [.34, .24, .19, .08], 7, MeshKit.col("#c9c2b2"), MeshKit.col("#e6e0d0"))
	for i in 9:
		var y := k.rng.randf_range(.4, 6.0); var a := k.rng.randf() * TAU
		k.blob(Vector3(y * .06 + cos(a) * .16, y, sin(a) * .16), Vector3(.13, .035, .13), MeshKit.col("#3a332e"), MeshKit.col("#3a332e"), 0, 5, 3)
	for i in 6:
		var a := i * 2.4
		k.canopy(Vector3(.3 + cos(a) * 1.15, 5.0 + i * .75, sin(a) * 1.15), Vector3(1.25, .95, 1.25), MeshKit.col("#b8c65a", 0), MeshKit.col("#5e8a45", 0), 30, .42)
	return k.mesh(foliage)

func _trees() -> void:
	var kinds := [_oak(1), _oak(2), _oak(3), _pine(4), _pine(5), _birch(6)]
	var trunk := [.75, .75, .75, .5, .5, .32]
	var chunks := {}
	var cyl := CylinderShape3D.new(); cyl.radius = 1.0; cyl.height = 8.0
	var step := 6.6
	var n := int(320 / step)
	for j in n:
		for i in n:
			var x := -158.0 + (i + _rng.randf() * .85) * step; var z := -158.0 + (j + _rng.randf() * .85) * step
			var roll := _rng.randf(); var pick := _rng.randf(); var yaw := _rng.randf() * TAU; var sz := _rng.randf_range(.8, 1.45)
			var h := terrain.height(x, z)
			var dens := .34 + terrain.noise(x, z) * 1.1
			if maxf(absf(x), absf(z)) > 128: dens = .62
			if roll > dens or h < 1.3 or h > 34 or not _clear_of_places(x, z, 1.6): continue
			if terrain.normal(x, z).y < .72: continue
			var high := clampf((h - 6.0) / 8.0, 0, 1)
			var k := int(pick * 3) if pick * 3 < 3 and _rng.randf() > .25 + high * .7 else (3 + _rng.randi() % 2)
			if h < 4.0 and _rng.randf() < .3: k = 5
			var key := Vector3i(floori((x + 160) / 64), floori((z + 160) / 64), k)
			if not chunks.has(key): chunks[key] = [[], []]
			chunks[key][0].append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(sz, sz * _rng.randf_range(.92, 1.15), sz)), Vector3(x, h - .12, z)))
			var t := _rng.randf_range(.84, 1.14)
			chunks[key][1].append(Color(t * _rng.randf_range(.94, 1.1), t, t * _rng.randf_range(.85, 1.05), 1))
			var r: float = trunk[k] * sz
			if maxf(absf(x), absf(z)) < 152:
				_solid(cyl, Transform3D(Basis().scaled(Vector3(r, 1, r)), Vector3(x, h + 3.8, z)), L_SOLID)
				_block_at(x, z, r)
	for key in chunks: forest.append(_multi(kinds[key.z], chunks[key][0], chunks[key][1]))

func _rock(s: int, tall := .62) -> Mesh:
	var k := MeshKit.new(s)
	k.blob(Vector3(0, .15, 0), Vector3(1, tall, .9), MeshKit.col("#8f9486"), MeshKit.col("#4f564f"), .2, 8, 6)
	k.blob(Vector3(.1, tall * .74, 0), Vector3(.62, tall * .28, .55), MeshKit.col("#7d9a4e"), MeshKit.col("#587341"), .15, 8, 4)
	return k.mesh(foliage)

func _undergrowth() -> void:
	var fern := MeshKit.new(11)
	for i in 9:
		var a := TAU * i / 9.0 + fern.rng.randf() * .4
		var d := Vector3(cos(a), 0, sin(a)); var sd := Vector3(-d.z, 0, d.x)
		var last := Vector3.ZERO
		for q in range(1, 7):
			var t := q / 6.0
			var p := d * t * 1.25 + Vector3(0, sin(t * 2.3) * .85, 0)
			var w := .24 * sin(t * PI * .9 + .25)
			for side in [-1.0, 1.0]:
				var s := fern.V.size()
				var c := MeshKit.col("#3f7440", 0).lerp(MeshKit.col("#93b552", 0), t)
				fern.vert(last, Vector3.UP, c * .8); fern.vert(p, Vector3.UP, c); fern.vert(p + sd * side * w - Vector3(0, .06, 0), Vector3.UP, c)
				for e in 3: fern.C[s + e].a = 0
				fern.I.append_array([s, s + 1, s + 2])
			last = p
	var bush := MeshKit.new(12)
	for i in 4: bush.canopy(Vector3(cos(i * 1.7) * .55, .5 + .14 * (i % 2), sin(i * 1.7) * .55), Vector3(.8, .62, .8), MeshKit.col("#6f9a4c", 0), MeshKit.col("#294f35", 0), 26, .3)
	var mush := MeshKit.new(13)
	for q in [[0, 0, 1.0], [.55, .3, .6], [-.35, .5, .45]]:
		var s: float = q[2]
		mush.tube([Vector3(q[0], -.1, q[1]), Vector3(q[0], .8 * s, q[1])], [.14 * s, .09 * s], 7, MeshKit.col("#d9cbb0"), MeshKit.col("#efe6d2"))
		mush.blob(Vector3(q[0], .82 * s, q[1]), Vector3(.46, .26, .46) * s, MeshKit.col("#b4482f"), MeshKit.col("#e3c9a4"), .03, 10, 6)
	var bloom := MeshKit.new(14)
	for i in 6:
		var p := Vector3(bloom.rng.randf_range(-.5, .5), bloom.rng.randf_range(.55, 1.0), bloom.rng.randf_range(-.5, .5))
		bloom.tube([Vector3(p.x * .6, 0, p.z * .6), p], [.022, .014], 4, MeshKit.col("#4d7a3e"), MeshKit.col("#6d9a4a"))
		for q in 5: bloom.leaf(p + Vector3(cos(q * 1.257) * .07, 0, sin(q * 1.257) * .07), Vector3(cos(q * 1.257) * .5, 1, sin(q * 1.257) * .5).normalized(), .17, MeshKit.col("#e9e2f2") )
	var reed := MeshKit.new(15)
	for i in 12:
		var p := Vector3(reed.rng.randf_range(-.6, .6), 0, reed.rng.randf_range(-.6, .6)); var h := reed.rng.randf_range(1.5, 2.6)
		reed.tube([p, p + Vector3(.05, h * .6, 0), p + Vector3(.16, h, .06)], [.035, .028, .008], 4, MeshKit.col("#4e7040"), MeshKit.col("#a9b05c"))
		if i % 3 == 0: reed.tube([p + Vector3(.05, h * .72, 0), p + Vector3(.09, h * .92, 0)], [.07, .06], 6, MeshKit.col("#6b4528"), MeshKit.col("#7d5432"))
	var set := [[_rock(21), 230, 0], [_rock(22, .95), 130, 0], [fern.mesh(foliage), 900, 1], [bush.mesh(foliage), 260, 2], [mush.mesh(foliage), 170, 3], [bloom.mesh(foliage), 560, 4], [reed.mesh(foliage), 420, 5]]
	var sphere := SphereShape3D.new()
	for d in set:
		var chunks := {}
		for q in int(d[1]):
			var x := _rng.randf_range(-138, 138); var z := _rng.randf_range(-138, 138)
			if d[2] == 5:
				z = _rng.randf_range(-100, 135)
				x = Terrain.river_x(z) + (1.0 if _rng.randf() > .5 else -1.0) * _rng.randf_range(6.0, 12.0)
			var h := terrain.height(x, z)
			var s := _rng.randf_range(.7, 1.35)
			if d[2] == 5:
				if h > .5 or h < -.9 or absf(z - 62) < 4: continue
			elif h < .9 or h > 24 or not _clear_of_places(x, z, .4): continue
			if d[2] == 0:
				s = _rng.randf_range(.45, 1.9)
				_solid(sphere, Transform3D(Basis().scaled(Vector3.ONE * s * 1.55), Vector3(x, h, z)), L_SOLID)
				_block_at(x, z, s * .9)
			var key := Vector2i(floori((x + 160) / 40), floori((z + 160) / 40))
			if not chunks.has(key): chunks[key] = [[], []]
			var up := Vector3.UP.lerp(terrain.normal(x, z), .6).normalized()
			var b := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, _rng.randf() * TAU)
			chunks[key][0].append(Transform3D(b.scaled(Vector3.ONE * s), Vector3(x, h, z)))
			var t := _rng.randf_range(.85, 1.15)
			var tint := Color(t, t, t, 1)
			if d[2] == 4: tint = [Color(1, .92, .55), Color(.72, .55, 1), Color(1, 1, 1), Color(1, .6, .62)][_rng.randi() % 4]
			chunks[key][1].append(tint)
		for key in chunks: _multi(d[0], chunks[key][0], chunks[key][1], 0.0 if d[2] == 0 else 95.0, d[2] in [0, 2])

func _grass() -> void:
	grass_root = Node3D.new()
	add_child(grass_root)
	var k := MeshKit.new(31)
	for i in 7:
		var a := k.rng.randf() * TAU; var p := Vector3(k.rng.randf_range(-.34, .34), 0, k.rng.randf_range(-.34, .34))
		var w := Vector3(cos(a), 0, sin(a)) * .035; var h := k.rng.randf_range(.26, .56); var l := Vector3(-w.z, 0, w.x) * k.rng.randf_range(-3, 3)
		var s := k.V.size()
		k.vert(p - w, Vector3.UP, Color.WHITE, Vector2(0, 0)); k.vert(p + w, Vector3.UP, Color.WHITE, Vector2(1, 0))
		k.vert(p + l * .4 + w * .7 + Vector3(0, h * .6, 0), Vector3.UP, Color.WHITE, Vector2(1, .6)); k.vert(p + l * .4 - w * .7 + Vector3(0, h * .6, 0), Vector3.UP, Color.WHITE, Vector2(0, .6))
		k.vert(p + l + Vector3(0, h, 0), Vector3.UP, Color.WHITE, Vector2(.5, 1))
		k.I.append_array([s, s + 1, s + 2, s, s + 2, s + 3, s + 3, s + 2, s + 4])
	var mesh := k.mesh(mat("res://shaders/grass.gdshader"))
	const G := 20
	var per := 330
	for cj in range(1, 15):
		if cj % 2 == 0:
			progress.emit(.75 + cj * .016, "Combing the grass"); await get_tree().process_frame
		for ci in range(1, 15):
			var buf := PackedFloat32Array()
			var ox := ci * G - 160.0 + G * .5; var oz := cj * G - 160.0 + G * .5
			var n := 0
			for q in per:
				var x := ox + _rng.randf_range(-G * .5, G * .5); var z := oz + _rng.randf_range(-G * .5, G * .5)
				var h := terrain.height(x, z)
				if h < .95 or h > 22: continue
				var c := terrain.colour(x, z, h, terrain.normal(x, z).y)
				if c.a < .45: continue
				var a := _rng.randf() * TAU; var s := _rng.randf_range(.75, 1.4) * (.6 + c.a * .5)
				var cs := cos(a) * s; var sn := sin(a) * s
				buf.append_array([cs, 0, sn, x - ox, 0, s, 0, h - .03, -sn, 0, cs, z - oz, c.r * 1.15, c.g * 1.15, c.b * 1.1, 1])
				n += 1
			if n == 0: continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = mesh
			mm.instance_count = n
			mm.buffer = buf
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.position = Vector3(ox, 0, oz)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			grass_root.add_child(mi)

func refresh_quality() -> void:
	var q := Settings.quality
	for t in forest: t.visibility_range_end = [115.0, 0.0, 0.0][q]
	for g in grass_root.get_children():
		g.visibility_range_end = [30.0, 48.0, 72.0][q]
		g.multimesh.visible_instance_count = int(g.multimesh.instance_count * [.4, .7, 1.0][q])

# --- places ---------------------------------------------------------------

func _hushfall() -> void:
	waterfall_mat = mat("res://shaders/waterfall.gdshader")
	var k := MeshKit.new()
	var cx := Terrain.river_x(-114.0)
	for j in 9:
		var t := j / 8.0
		for i in 9:
			var u := i / 8.0
			k.vert(Vector3(cx + (u - .5) * 8.0 * (1.0 + t * .15), 13.6 - t * 14.0, -115.5 + 3.4 * sqrt(t) + cos(u * PI) * .2), Vector3.BACK, Color.WHITE, Vector2(u, t * 2.4))
	for j in 8:
		for i in 8:
			var a := j * 9 + i
			k.I.append_array([a, a + 1, a + 9, a + 1, a + 10, a + 9])
	var f := _show(k.mesh(waterfall_mat), Vector3.ZERO)
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Boulders bridge the hollow so it reads as a cave.
	var roof := MeshKit.new(5)
	var c := Vector3(Terrain.river_x(-121.0), 0, -121.0)
	for q in [[0, 6.6, 0, 6.8, 2.0, 6.4], [-5, 5.0, 3, 3.0, 3.4, 3], [5, 5.0, 3, 3.0, 3.4, 3], [0, 8.0, -4, 6, 3, 4]]:
		roof.blob(c + Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]), MeshKit.col("#6f7a62"), MeshKit.col("#3b423f"), .12, 12, 8)
	_show(roof.mesh(foliage), Vector3.ZERO)
	shelters[0] = c
	var foam := _motes(40, Color("#e8f6f4"), .55)
	for i in 40: foam.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * _rng.randf_range(.7, 1.8)), Vector3(cx + _rng.randf_range(-5, 5), _rng.randf_range(.1, 1.4), -112.0 + _rng.randf_range(-1.5, 2.5))))
	foam.material_override.set_shader_parameter("amount", .22)
	foam.material_override.set_shader_parameter("blink", .4)

func _motes(n: int, tint: Color, wander: float) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new(); q.size = Vector2.ONE
	mm.mesh = q
	mm.instance_count = n
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat("res://shaders/motes.gdshader")
	mi.material_override.set_shader_parameter("tint", tint)
	mi.material_override.set_shader_parameter("wander", wander)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-200, -20, -200), Vector3(400, 80, 400))
	add_child(mi)
	return mi

func _den(s: int) -> Mesh:
	var k := MeshKit.new(s)
	k.blob(Vector3(0, .1, 0), Vector3(2.0, 1.55, 1.9), MeshKit.col("#6d7a45"), MeshKit.col("#4a3a2a"), .08, 14, 8)
	k.blob(Vector3(0, .42, -1.72), Vector3(.62, .72, .34), MeshKit.col("#15100d"), MeshKit.col("#0d0a08"), 0, 12, 8)
	for i in 34: # bent willow ribs and stray twigs
		var a := k.rng.randf() * TAU
		if absf(angle_difference(a, -PI / 2)) < .42: continue
		var b := a + k.rng.randf_range(-1.2, 1.2)
		var p := Vector3(cos(a) * 2.1, -.1, sin(a) * 2.0); var t := Vector3(cos(b) * .5, 1.72 + k.rng.randf() * .2, sin(b) * .5)
		k.tube([p, (p + t) * .5 + Vector3(p.x * .28, .5, p.z * .28), t, t + (t - p) * .12], [.07, .06, .045, .02], 4, MeshKit.col("#5e4530"), MeshKit.col("#8a6b49"))
	for i in 9: # woven arch over the doorway
		var a := PI * i / 8.0
		var a2 := PI * (i + 1) / 8.0
		if i < 8: k.tube([Vector3(cos(a) * .72, sin(a) * 1.05, -1.95), Vector3(cos(a2) * .72, sin(a2) * 1.05, -1.95)], [.10, .10], 5, MeshKit.col("#7b5d3f"), MeshKit.col("#94744f"))
	for i in 60:
		var d := Vector3(k.rng.randfn(), absf(k.rng.randfn()) + .3, k.rng.randfn()).normalized()
		if d.z < -.7 and d.y < .6: continue
		k.leaf(d * Vector3(2.05, 1.65, 1.95), d, .34, MeshKit.col("#7c9a45", 0))
	return k.mesh(foliage)

func _briarwatch() -> void:
	var c := Vector3(-42, 0, 46)
	var den_shape := SphereShape3D.new(); den_shape.radius = 1.9
	for i in DENS.size():
		var d: Array = DENS[i]
		var p := ground(d[1], d[2])
		var yaw := atan2(p.x - c.x, p.z - c.z)
		_show(_den(40 + i), p, yaw)
		for l in [L_SOLID, L_CAMERA]: _solid(den_shape, Transform3D(Basis(), p + Vector3(0, -.15, 0)), l)
		_block_at(p.x, p.z, 2.1)
		shelters.append(p)
	var gp := ground(-26, 32)
	add_thing("den_rest", "rest", gp + (c - gp).normalized() * Vector3(1, 0, 1) * 2.7, 1.8, "Curl up and rest", null)
	add_thing("cave_rest", "rest", ground(Terrain.river_x(-121.0) + 2.0, -123), 2.0, "Curl up behind the falls", null)
	# Bramble ring with two gaps.
	var br := MeshKit.new(50)
	for i in 46:
		var a := TAU * i / 46.0
		var p := c + Vector3(cos(a), 0, sin(a)) * (22.5 + sin(a * 5) * 1.2)
		if Terrain.path_distance(p.x, p.z) < 3.4: continue
		p.y = terrain.height(p.x, p.z)
		br.canopy(p + Vector3(0, .7, 0), Vector3(1.9, 1.25, 1.9), MeshKit.col("#5d7f45", 0), MeshKit.col("#2c4734", 0), 20, .34)
		for q in 2:
			var b := a + br.rng.randf_range(-.12, .12)
			var e := c + Vector3(cos(b), 0, sin(b)) * 23.0; e.y = p.y
			br.tube([p, (p + e) * .5 + Vector3(0, br.rng.randf_range(1.6, 2.6), 0), e + Vector3(.4, .3, .2)], [.09, .07, .03], 4, MeshKit.col("#6a3f3a"), MeshKit.col("#8a5648"))
		var s := SphereShape3D.new(); s.radius = 1.75
		_solid(s, Transform3D(Basis(), p + Vector3(0, .5, 0)), L_SOLID)
		_block_at(p.x, p.z, 1.7)
	_show(br.mesh(foliage), Vector3.ZERO)
	# The Listening Stone.
	var st := MeshKit.new(51)
	st.tube([Vector3(0, -.4, 0), Vector3(.1, 1.1, 0), Vector3(.3, 2.6, .1), Vector3(.5, 3.5, .1)], [1.25, 1.05, .72, .18], 7, MeshKit.col("#6d746c"), MeshKit.col("#9aa294"), .72)
	st.blob(Vector3(0, .05, 0), Vector3(1.9, .4, 1.6), MeshKit.col("#7f9a50"), MeshKit.col("#5d6a56"), .12, 10, 5)
	var sp := ground(-42, 46)
	_show(st.mesh(foliage), sp, .4)
	var rune := MeshKit.new(52)
	for i in 14:
		var a := i * .55; var r := .06 + i * .024
		var a2 := (i + 1) * .55
		rune.tube([Vector3(cos(a) * r, 1.55 + sin(a) * r, 0), Vector3(cos(a2) * (r + .024), 1.55 + sin(a2) * (r + .024), 0)], [.028, .028], 4, MeshKit.col("#8ff0dd"), MeshKit.col("#8ff0dd"))
	_show(rune.mesh(glow_mat), sp + Vector3(.1, 0, 0) + Vector3(sin(.4), 0, cos(.4)) * .98, .4)
	var cy := CylinderShape3D.new(); cy.radius = 1.1; cy.height = 4
	for l in [L_SOLID, L_CAMERA]: _solid(cy, Transform3D(Basis(), sp + Vector3(0, 1.4, 0)), l)
	_block_at(-42, 46, 1.3)
	add_thing("listening_stone", "stone_main", sp, 2.8, "Listen to the stone", null)
	# Larder: a hollow stump with a leaf lid. Mending shelf: flat rock with herbs.
	var la := MeshKit.new(53)
	la.tube([Vector3(0, -.3, 0), Vector3(0, .35, 0), Vector3(0, .75, 0)], [1.35, 1.05, 1.0], 10, MeshKit.col("#5b4231"), MeshKit.col("#8d6c4b"))
	la.blob(Vector3(0, .77, 0), Vector3(.78, .06, .78), MeshKit.col("#2b2019"), MeshKit.col("#2b2019"), 0, 10, 4)
	for i in 14: la.leaf(Vector3(cos(i * .45) * .85, .82, sin(i * .45) * .85), Vector3.UP, .5, MeshKit.col("#86a04c", 0))
	var lp := ground(-34, 48)
	_show(la.mesh(foliage), lp)
	var ls := CylinderShape3D.new(); ls.radius = 1.05; ls.height = 1.5
	_solid(ls, Transform3D(Basis(), lp), L_SOLID)
	_block_at(-34, 48, 1.1)
	add_thing("larder", "larder", lp, 2.4, "Share prey with the larder", null)
	var sh := MeshKit.new(54)
	sh.blob(Vector3(0, .2, 0), Vector3(1.4, .34, .8), MeshKit.col("#8c9184"), MeshKit.col("#565e58"), .1, 10, 6)
	for i in 5: sh.leaf(Vector3(-.8 + i * .4, .56, 0), Vector3.UP, .42, [MeshKit.col("#e3b83c"), MeshKit.col("#8fae52"), MeshKit.col("#b884c4")][i % 3])
	_show(sh.mesh(foliage), ground(-55.5, 40.5), .8)
	_block_at(-55.5, 40.5, 1.2)

func _old_stair() -> void:
	var k := MeshKit.new(60)
	var o := ground(-78, -62)
	var grey := MeshKit.col("#8d8f86")
	for i in 9:
		var size := Vector3(6.4 - i * .12, .62, 1.7)
		var p := o + Vector3(0, .12 + i * .56, -2.0 - i * 1.25)
		if i in [4]: size.x = 3.6; p.x -= 1.3
		k.block(Transform3D(Basis(Vector3.UP, k.rng.randf_range(-.04, .04)), p), size, grey)
		var b := BoxShape3D.new(); b.size = size
		_solid(b, Transform3D(Basis(), p), L_CLIMB)
		_solid(b, Transform3D(Basis(), p), L_SOLID)
	for q in [[-5, 2, 5.4], [5, 2, 3.0], [-5, -7, 6.2], [5, -7, 6.2], [-9, 5, 1.7], [9, 4, 2.2]]:
		var p := o + Vector3(q[0], 0, q[1]); p.y = terrain.height(p.x, p.z)
		var y := 0.0
		while y < q[2]:
			k.block(Transform3D(Basis(Vector3.UP, k.rng.randf_range(-.2, .2)), p + Vector3(k.rng.randf_range(-.06, .06), y + .45, 0)), Vector3(1.5, 1.0, 1.5), grey)
			y += 1.0
		var b := BoxShape3D.new(); b.size = Vector3(1.5, y, 1.5)
		for l in [L_SOLID, L_CLIMB, L_CAMERA]: _solid(b, Transform3D(Basis(), p + Vector3(0, y * .5, 0)), l)
		_block_at(p.x, p.z, 1.2)
	k.block(Transform3D(Basis(Vector3.BACK, .05), o + Vector3(0, 7.2, -7)), Vector3(12.5, .9, 1.6), grey)
	for i in 26: # ivy
		var c := Vector3(k.rng.randf_range(-6, 6), 7.0 - k.rng.randf() * 2.4, -6.1)
		k.leaf(o + c, Vector3(0, .3, 1).normalized(), .5, MeshKit.col("#5f8a45", 0))
	for i in 8:
		var a := k.rng.randf() * TAU; var p := o + Vector3(cos(a), 0, sin(a)) * k.rng.randf_range(7, 13)
		p.y = terrain.height(p.x, p.z)
		k.block(Transform3D(Basis.from_euler(Vector3(k.rng.randf(), a, k.rng.randf())), p), Vector3(1.2, .7, .9), grey)
		_block_at(p.x, p.z, .8)
	_show(k.mesh(foliage), Vector3.ZERO)
	shelters.append(o + Vector3(0, 0, -5))

func _lantern_oak() -> void:
	var k := MeshKit.new(70)
	var o := ground(-8, -20)
	var bark := MeshKit.col("#5a4334"); var bark2 := MeshKit.col("#8a6d50")
	k.tube([Vector3(0, -.5, 0), Vector3(0, 1.0, 0), Vector3(0, 4.5, 0), Vector3(0, 8.0, 0)], [4.0, 2.7, 2.35, 2.5], 14, bark, bark2)
	for i in 8:
		var a := TAU * i / 8.0
		k.tube([Vector3(cos(a) * 2, 1.2, sin(a) * 2), Vector3(cos(a) * 4.4, .3, sin(a) * 4.4), Vector3(cos(a) * 6.6, -.6, sin(a) * 6.6)], [.9, .55, .12], 6, bark, bark)
	for i in 7:
		var a := TAU * i / 7.0 + .3
		var tip := Vector3(cos(a) * 7.0, 13.2 + sin(i * 2.1) * 1.2, sin(a) * 7.0)
		k.tube([Vector3(cos(a) * 1.9, 7.4, sin(a) * 1.9), Vector3(cos(a) * 3.8, 9.6, sin(a) * 3.8), tip], [.75, .5, .2], 7, bark2, bark)
		k.canopy(tip + Vector3(0, .9, 0), Vector3(4.0, 2.1, 4.0), MeshKit.col("#9ab04c", 0), MeshKit.col("#365f38", 0), 110, .85)
	k.canopy(Vector3(0, 16.5, 0), Vector3(5.5, 2.4, 5.5), MeshKit.col("#a8bb55", 0), MeshKit.col("#3c6639", 0), 120, .9)
	for i in 5: # claw marks invite a climb
		k.tube([Vector3(-.3 + i * .15, 1.1, 2.62), Vector3(-.25 + i * .15, 2.0, 2.52)], [.03, .02], 4, MeshKit.col("#d8b888"), MeshKit.col("#d8b888"))
	_show(k.mesh(foliage), o)
	var c := CylinderShape3D.new(); c.radius = 2.42; c.height = 8.6
	for l in [L_SOLID, L_CLIMB, L_CAMERA]: _solid(c, Transform3D(Basis(), o + Vector3(0, 3.7, 0)), l)
	_block_at(-8, -20, 2.8)

func _moonwell() -> void:
	var c := ground(104, -54)
	var stems := MeshKit.new(80); var caps := MeshKit.new(81)
	for i in 17:
		var a := i * 2.399; var r := 5.0 + sqrt(float(i)) * 2.1
		var p := ground(c.x + cos(a) * r, c.z + sin(a) * r)
		var s := stems.rng.randf_range(.8, 3.4)
		stems.tube([p - Vector3(0, .2, 0), p + Vector3(.1, s * .5, 0), p + Vector3(0, s, .1)], [.20 * s, .13 * s, .11 * s], 8, MeshKit.col("#8fa3a0"), MeshKit.col("#cfe0d6"))
		caps.blob(p + Vector3(0, s, .1), Vector3(.62, .30, .62) * s, MeshKit.col("#3f9d9a"), MeshKit.col("#b8f5e4"), .03, 12, 7)
		var cs := CylinderShape3D.new(); cs.radius = .16 * s + .1; cs.height = s
		_solid(cs, Transform3D(Basis(), p + Vector3(0, s * .5, 0)), L_SOLID)
		_block_at(p.x, p.z, .4 * s)
	_show(stems.mesh(foliage), Vector3.ZERO); _show(caps.mesh(glow_mat), Vector3.ZERO)
	var pool := MeshKit.new()
	var m0 := pool.vert(Vector3.ZERO, Vector3.UP, Color.WHITE, Vector2(1.4, 0))
	for i in 29:
		var a := TAU * i / 28.0
		pool.vert(Vector3(cos(a), 0, sin(a)) * (3.0 + sin(a * 3) * .25), Vector3.UP, Color.WHITE, Vector2(.02, 0))
		if i > 0: pool.I.append_array([m0, m0 + i, m0 + i + 1])
	_show(pool.mesh(mat("res://shaders/water.gdshader")), c + Vector3(0, .28, 0))
	add_thing("moonwell", "drink", c, 3.6, "Drink from the Moonwell", null)
	var l := OmniLight3D.new(); l.light_color = Color("#6fe0d2"); l.light_energy = 1.6; l.omni_range = 17; l.position = c + Vector3(0, 3, 0)
	add_child(l)
	var m := _motes(36, Color("#7ff0dc"), 1.2)
	for i in 36: m.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * .28), c + Vector3(_rng.randf_range(-11, 11), _rng.randf_range(.5, 4), _rng.randf_range(-11, 11))))

func _bridge() -> void:
	var k := MeshKit.new(90)
	k.tube([Vector3(34.5, .75, 62), Vector3(44, .98, 62.1), Vector3(58, .98, 61.9), Vector3(67.5, .85, 62)], [.95, .85, .82, .95], 10, MeshKit.col("#5b4635"), MeshKit.col("#7d644a"))
	for i in 9: k.blob(Vector3(38 + i * 3.3, 1.74, 62 + sin(i * 2.0) * .3), Vector3(1.1, .12, .45), MeshKit.col("#86a24e"), MeshKit.col("#5f7d42"), .1, 8, 4)
	_show(k.mesh(foliage), Vector3.ZERO)
	var b := BoxShape3D.new(); b.size = Vector3(32.5, .6, 1.5)
	_solid(b, Transform3D(Basis(), Vector3(51, 1.47, 62)), L_SOLID)

func bridge_height(p: Vector3) -> float:
	return 1.78 if absf(p.z - 62) < .85 and p.x > 34.6 and p.x < 67.4 else -99.0

func _stones() -> void:
	var k := MeshKit.new(95)
	k.tube([Vector3(0, -.1, 0), Vector3(.02, .3, 0), Vector3(.05, .62, 0)], [.24, .2, .05], 6, MeshKit.col("#5fbfb2"), MeshKit.col("#b6fff0"), .7)
	var m := k.mesh(glow_mat)
	for s in STONES:
		var p := ground(s[1], s[2])
		if s[0] == "oak": p.y = terrain.height(-8, -20) + 8.0
		var n := _show(m, p, s[1], 1.0, 80)
		add_thing("stone_" + s[0], "whisper", p, 2.0, "Listen to the whisper-stone", n)

func _herbs() -> void:
	var k := MeshKit.new(96)
	for i in 5:
		var a := i * 1.257; var p := Vector3(cos(a) * .22, .55 + .12 * (i % 2), sin(a) * .22)
		k.tube([Vector3.ZERO, p * .6, p], [.025, .02, .014], 4, MeshKit.col("#5f8a45"), MeshKit.col("#8aa84e"))
		for q in 8: k.leaf(p + Vector3(cos(q * .785), .1, sin(q * .785)) * .06, Vector3(cos(q * .785), .9, sin(q * .785)).normalized(), .17, MeshKit.col("#f2b92e"))
		k.leaf(Vector3(cos(a) * .15, .08, sin(a) * .15), Vector3.UP, .4, MeshKit.col("#6f9a4a", 0))
	var m := k.mesh(foliage)
	for i in SUNWORT.size():
		var p := ground(SUNWORT[i][0], SUNWORT[i][1])
		add_thing("herb_%d" % i, "herb", p, 1.7, "Gather sunwort", _show(m, p, i, 1.25, 70))

func regrow() -> void:
	for t in things:
		if t.kind == "herb":
			t.on = true
			t.node.visible = true

func is_sheltered(p: Vector3) -> bool:
	for s in shelters:
		if Vector2(p.x - s.x, p.z - s.z).length() < 4.6: return true
	return Vector2(p.x + 8, p.z + 20).length() < 7.0
