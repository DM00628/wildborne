class_name MeshKit
extends RefCounted
## Builds vertex-coloured storybook geometry in code. COLOR.a = 1 is rigid, 0 is swaying leaf.
var V := PackedVector3Array()
var N := PackedVector3Array()
var C := PackedColorArray()
var U := PackedVector2Array()
var I := PackedInt32Array()
var rng := RandomNumberGenerator.new()

func _init(s := 1) -> void: rng.seed = s

static func col(hex: String, a := 1.0) -> Color:
	var c := Color(hex).srgb_to_linear()
	c.a = a
	return c

func vert(p: Vector3, n: Vector3, c: Color, uv := Vector2.ZERO) -> int:
	V.append(p); N.append(n); C.append(c); U.append(uv)
	return V.size() - 1

## Emits a triangle facing away from `inside`, whatever order the corners arrive in.
func tri(a: int, b: int, c: int, inside: Vector3) -> void:
	var n := (V[b] - V[a]).cross(V[c] - V[a])
	if n.dot((V[a] + V[b] + V[c]) / 3.0 - inside) < 0.0: I.append_array([a, b, c])
	else: I.append_array([a, c, b])

func blob(ctr: Vector3, r: Vector3, top: Color, bottom: Color, rough := 0.12, seg := 9, rings := 6) -> void:
	var start := V.size()
	var ph := rng.randf() * 10.0
	for j in rings + 1:
		var v := PI * j / rings
		for i in seg + 1:
			var u := TAU * (i % seg) / seg
			var d := Vector3(sin(v) * cos(u), cos(v), sin(v) * sin(u))
			var k := 1.0 + rough * (sin(d.x * 5.0 + ph) * cos(d.z * 4.0 + ph * 1.7) + sin(d.y * 6.0 + ph * 2.3) * 0.6)
			vert(ctr + d * r * k, (d / r).normalized(), bottom.lerp(top, d.y * 0.5 + 0.5))
	for j in rings:
		for i in seg:
			var a := start + j * (seg + 1) + i
			var b := a + seg + 1
			if j > 0: tri(a, a + 1, b, ctr)
			if j < rings - 1: tri(a + 1, b + 1, b, ctr)

func tube(pts: Array, radii: Array, sides: int, c0: Color, c1: Color, squash := 1.0) -> void:
	var start := V.size()
	for j in pts.size():
		var t: Vector3 = (pts[mini(j + 1, pts.size() - 1)] - pts[maxi(j - 1, 0)]).normalized()
		var ref := Vector3.RIGHT if absf(t.x) < 0.9 else Vector3.UP
		var x := ref.cross(t).normalized()
		var y := t.cross(x)
		for i in sides + 1:
			var u := TAU * (i % sides) / sides
			var d := x * cos(u) + y * sin(u) * squash
			vert(pts[j] + d * float(radii[j]), d.normalized(), c0.lerp(c1, float(j) / maxf(1.0, pts.size() - 1)))
	for j in pts.size() - 1:
		for i in sides:
			var a := start + j * (sides + 1) + i
			var b := a + sides + 1
			var mid: Vector3 = (pts[j] + pts[j + 1]) * 0.5
			tri(a, a + 1, b, mid); tri(a + 1, b + 1, b, mid)
	for e in [0, pts.size() - 1]:
		if float(radii[e]) > 0.02:
			var n: Vector3 = (pts[e] - pts[1 if e == 0 else e - 1]).normalized()
			var cc := c0 if e == 0 else c1.lightened(0.12)
			cc.a = c0.a
			var m := vert(pts[e], n, cc)
			var s := V.size()
			for i in sides + 1: vert(V[start + e * (sides + 1) + i], n, cc)
			for i in sides: tri(m, s + i, s + i + 1, pts[e] - n)

func block(x: Transform3D, size: Vector3, c: Color, jitter := 0.06) -> void:
	var p := []
	for k in 8:
		p.append(x * (Vector3((k & 1) - 0.5, ((k >> 1) & 1) - 0.5, ((k >> 2) & 1) - 0.5) * size + Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * jitter))
	for f in [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]]:
		var n: Vector3 = ((p[f[1]] - p[f[0]]).cross(p[f[2]] - p[f[0]])).normalized()
		if n.dot((p[f[0]] + p[f[2]]) * 0.5 - x.origin) < 0: n = -n
		var cc := c * (0.9 + 0.2 * rng.randf())
		if n.y > 0.6: cc = cc.lerp(col("#6d8a45"), 0.55) # moss settles on top
		cc.a = c.a
		var s := V.size()
		for q in f: vert(p[q], n, cc)
		tri(s, s + 1, s + 2, x.origin); tri(s, s + 2, s + 3, x.origin)

## A pointed leaf lying roughly along the surface it grows from.
func leaf(p: Vector3, n: Vector3, size: float, c: Color) -> void:
	var a := n.cross(Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))).normalized()
	var t := (a + n * rng.randf_range(0.1, 0.8)).normalized()
	var b := n.cross(a).normalized()
	var s := V.size()
	var cc := c * rng.randf_range(0.82, 1.22)
	cc.a = c.a
	vert(p - t * size * 0.35, n, cc * 0.85); vert(p + b * size * 0.36, n, cc)
	vert(p + t * size * 0.95, n, cc * 1.1); vert(p - b * size * 0.36, n, cc)
	for i in 4: C[s + i].a = c.a
	I.append_array([s, s + 1, s + 2, s, s + 2, s + 3])

func canopy(ctr: Vector3, r: Vector3, top: Color, bottom: Color, leaves: int, size: float) -> void:
	blob(ctr, r * 0.88, top, bottom, 0.10, 8, 5)
	for i in leaves:
		var d := Vector3(rng.randfn(), rng.randfn() * 0.9 + 0.15, rng.randfn()).normalized()
		leaf(ctr + d * r * rng.randf_range(0.84, 1.04), d, size * rng.randf_range(0.7, 1.25), bottom.lerp(top, d.y * 0.5 + 0.5))

func mesh(mat: Material) -> ArrayMesh:
	var m := ArrayMesh.new()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_COLOR] = C; a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_INDEX] = I
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, mat)
	return m
