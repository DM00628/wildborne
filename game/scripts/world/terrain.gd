class_name Terrain
extends RefCounted
## Whisperwood's shape. One height grid feeds the mesh, the collider and every ground query.
const HALF := 160.0
const N := 200
const CELL := 1.6
const PLACES := {
	"driftwood": {"name": "Driftwood Shore", "at": Vector2(72, 100), "r": 24.0},
	"briarwatch": {"name": "Briarwatch", "at": Vector2(-42, 46), "r": 26.0},
	"old_stair": {"name": "The Old Stair", "at": Vector2(-78, -62), "r": 22.0},
	"hushfall": {"name": "Hushfall", "at": Vector2(26, -108), "r": 22.0},
	"moonwell": {"name": "Moonwell Grove", "at": Vector2(104, -54), "r": 22.0},
	"lantern_oak": {"name": "The Lantern Oak", "at": Vector2(-8, -20), "r": 14.0},
	"sunwort_rise": {"name": "Sunwort Rise", "at": Vector2(-104, 8), "r": 24.0},
	"foxglove": {"name": "Foxglove Thicket", "at": Vector2(104, 22), "r": 26.0},
	"reed_shallows": {"name": "Reed Shallows", "at": Vector2(52, 14), "r": 16.0},
}
const PATHS := [[Vector2(72, 100), Vector2(76, 80), Vector2(66, 62)], [Vector2(36, 62), Vector2(8, 58), Vector2(-20, 48), Vector2(-42, 46)],
	[Vector2(-42, 46), Vector2(-62, 16), Vector2(-66, -20), Vector2(-78, -62)], [Vector2(-42, 46), Vector2(-26, 10), Vector2(-8, -20), Vector2(4, -60), Vector2(10, -88)],
	[Vector2(-62, 16), Vector2(-104, 8)], [Vector2(66, 62), Vector2(90, 44), Vector2(104, 22), Vector2(108, -20), Vector2(104, -54)]]
# x, z, radius, height
const FLATS := [[-42, 46, 25, 3.4], [-78, -62, 17, 5.6], [72, 100, 9, 2.2], [36, 62, 6, 1.8], [66, 62, 6, 1.8], [-8, -20, 9, 6.0], [104, -54, 15, 3.6]]
var grid := PackedFloat32Array()
var _broad := FastNoiseLite.new()
var _fine := FastNoiseLite.new()

func _init() -> void:
	_broad.seed = 7; _broad.frequency = 0.012; _broad.fractal_octaves = 3
	_fine.seed = 21; _fine.frequency = 0.06; _fine.fractal_octaves = 2
	grid.resize((N + 1) * (N + 1))
	for j in N + 1:
		for i in N + 1:
			grid[j * (N + 1) + i] = _shape(i * CELL - HALF, j * CELL - HALF)
	_grade_paths()

## Cuts every trail to a slope a cat can walk, then feathers the cut into the hillside.
func _grade_paths() -> void:
	var near := {} # cell -> [distance, height]
	for line in PATHS:
		var pts: Array = []
		for i in line.size() - 1:
			var n := int(line[i].distance_to(line[i + 1]))
			for k in n: pts.append(line[i].lerp(line[i + 1], float(k) / n))
		pts.append(line[-1])
		var h: Array = pts.map(func(q): return maxf(height(q.x, q.y), 1.0))
		for i in range(1, h.size()): h[i] = clampf(h[i], h[i - 1] - .34, h[i - 1] + .34)
		for i in range(h.size() - 2, -1, -1): h[i] = clampf(h[i], h[i + 1] - .34, h[i + 1] + .34)
		for k in pts.size():
			var ci := int(round((pts[k].x + HALF) / CELL)); var cj := int(round((pts[k].y + HALF) / CELL))
			for j in range(maxi(cj - 6, 0), mini(cj + 7, N + 1)):
				for i in range(maxi(ci - 6, 0), mini(ci + 7, N + 1)):
					var d: float = pts[k].distance_to(Vector2(i * CELL - HALF, j * CELL - HALF))
					var c := j * (N + 1) + i
					if not near.has(c) or d < near[c][0]: near[c] = [d, h[k]]
	for c in near:
		if grid[c] > .3: grid[c] = lerpf(near[c][1], grid[c], smoothstep(2.6, 9.0, near[c][0]))

static func river_x(z: float) -> float: return 38.0 + 16.0 * sin(z * 0.022 + 0.6) + 6.0 * sin(z * 0.055)

func noise(x: float, z: float) -> float: return _broad.get_noise_2d(x * 2.4 + 400.0, z * 2.4)

func _shape(x: float, z: float) -> float:
	var h := 4.4 + _broad.get_noise_2d(x, z) * 7.0 + _fine.get_noise_2d(x, z) * 1.0
	h = maxf(h, 1.7)
	var rim := smoothstep(124.0, 160.0, maxf(absf(x), absf(z)) + _fine.get_noise_2d(x, z) * 6.0)
	h += rim * (30.0 + _broad.get_noise_2d(x * 3.0, z * 3.0) * 22.0)
	h += clampf((-z - 113.0) / 4.0, 0.0, 1.0) * 11.0
	var rx := river_x(z)
	var wide := 4.5 + 6.0 * clampf(1.0 - absf(z + 104.0) / 12.0, 0.0, 1.0) + 3.5 * clampf(1.0 - absf(z - 14.0) / 16.0, 0.0, 1.0)
	if z > -114.0: h = lerpf(-1.9, h, smoothstep(wide * 0.75, wide + 13.0, absf(x - rx)))
	# The hollow behind Hushfall.
	var cave := Vector2(x - river_x(-121.0), z + 121.0).length()
	h = lerpf(0.55, h, smoothstep(5.2, 7.2, cave))
	for f in FLATS:
		var d := Vector2(x - f[0], z - f[1]).length()
		if d < f[2] * 1.4: h = lerpf(f[3] + _fine.get_noise_2d(x, z) * 0.15, h, smoothstep(f[2] * 0.7, f[2] * 1.4, d))
	return h

func height(x: float, z: float) -> float:
	var u := clampf((x + HALF) / CELL, 0.0, N - 0.001)
	var v := clampf((z + HALF) / CELL, 0.0, N - 0.001)
	var i := int(u); var j := int(v)
	u -= i; v -= j
	var k := j * (N + 1) + i
	var b := grid[k + 1]; var c := grid[k + N + 1]
	if u + v <= 1.0:
		var a := grid[k]
		return a + (b - a) * u + (c - a) * v
	var d := grid[k + N + 2]
	return d + (c - d) * (1.0 - u) + (b - d) * (1.0 - v)

func normal(x: float, z: float) -> Vector3:
	return Vector3(height(x - 0.8, z) - height(x + 0.8, z), 1.6, height(x, z - 0.8) - height(x, z + 0.8)).normalized()

static func path_distance(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var best := 999.0
	for line in PATHS:
		for i in line.size() - 1:
			best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])))
	return best

static func place_at(p: Vector3) -> String:
	for k in PLACES:
		if Vector2(p.x, p.z).distance_to(PLACES[k].at) < PLACES[k].r: return k
	return ""

func colour(x: float, z: float, h: float, ny: float) -> Color:
	var g := MeshKit.col("#6f8f52").lerp(MeshKit.col("#a5ad62"), clampf(noise(x, z) * 1.3 + 0.4, 0.0, 1.0))
	g = g.lerp(MeshKit.col("#466a4c"), clampf(noise(z + 90.0, x) * 1.8, 0.0, 0.8))
	var grassy := 1.0
	var path := 1.0 - smoothstep(0.9, 2.6, path_distance(x, z) + _fine.get_noise_2d(x * 2, z * 2) * 1.2)
	var camp := 1.0 - smoothstep(6.0, 15.0, Vector2(x + 42.0, z - 46.0).length())
	var dirt := maxf(path * 0.85, camp * 0.7)
	g = g.lerp(MeshKit.col("#8d6e48"), dirt); grassy -= dirt
	var sand := 1.0 - smoothstep(0.7, 1.7, h)
	g = g.lerp(MeshKit.col("#b09a6c") if h > 0.0 else MeshKit.col("#5c6a55"), sand); grassy -= sand
	var rock := 1.0 - smoothstep(0.66, 0.82, ny)
	g = g.lerp(MeshKit.col("#77766f").lerp(MeshKit.col("#5b6458"), clampf(noise(x * 2, z * 2) + 0.5, 0, 1)), rock); grassy -= rock
	if h > 30.0: g = g.lerp(MeshKit.col("#dfe6e6"), smoothstep(30.0, 38.0, h))
	g.a = clampf(grassy, 0.0, 1.0)
	return g

func build_chunk(ci: int, cj: int, size: int, mat: Material) -> MeshInstance3D:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var idx := PackedInt32Array()
	for j in range(cj * size, (cj + 1) * size + 1):
		for i in range(ci * size, (ci + 1) * size + 1):
			var x := i * CELL - HALF; var z := j * CELL - HALF
			var h := grid[j * (N + 1) + i]
			var nn := normal(x, z)
			v.append(Vector3(x, h, z)); n.append(nn); c.append(colour(x, z, h, nn.y))
	for j in size:
		for i in size:
			var a := j * (size + 1) + i
			idx.append_array([a, a + 1, a + size + 1, a + 1, a + size + 2, a + size + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_COLOR] = c; arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	return mi

func collider() -> StaticBody3D:
	var shape := HeightMapShape3D.new()
	shape.map_width = N + 1; shape.map_depth = N + 1
	var data := PackedFloat32Array()
	data.resize(grid.size())
	for i in grid.size(): data[i] = grid[i] / CELL # the node is scaled uniformly by CELL
	shape.map_data = data
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.scale = Vector3.ONE * CELL
	var body := StaticBody3D.new()
	body.collision_layer = 5
	body.add_child(cs)
	return body

func water_mesh(mat: Material) -> ArrayMesh:
	var kit := MeshKit.new()
	var rows := 130
	var cols := 18
	for j in rows + 1:
		var z := lerpf(-113.0, 158.0, float(j) / rows)
		for i in cols + 1:
			var x := river_x(z) + lerpf(-17.0, 17.0, float(i) / cols)
			kit.vert(Vector3(x, 0.0, z), Vector3.UP, Color.WHITE, Vector2(-height(x, z), z))
	for j in rows:
		for i in cols:
			var a := j * (cols + 1) + i
			if minf(minf(kit.U[a].x, kit.U[a + 1].x), minf(kit.U[a + cols + 1].x, kit.U[a + cols + 2].x)) < -3.0: continue
			kit.I.append_array([a, a + 1, a + cols + 1, a + 1, a + cols + 2, a + cols + 1])
	return kit.mesh(mat)
