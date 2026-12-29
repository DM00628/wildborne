class_name CatModel
extends Node3D
## A skinned quadruped built and animated in code. One mesh, one draw call per animal.
## Faces -Z. Poses are target joint angles in degrees; every joint eases toward its target.
const JOINTS := [ # name, parent, rest position
	["hips", "", Vector3(0, .56, .30)], ["spine", "hips", Vector3(0, .57, .02)], ["chest", "spine", Vector3(0, .57, -.26)],
	["neck", "chest", Vector3(0, .63, -.42)], ["head", "neck", Vector3(0, .77, -.56)], ["jaw", "head", Vector3(0, .765, -.66)],
	["ear_l", "head", Vector3(-.085, .90, -.60)], ["ear_r", "head", Vector3(.085, .90, -.60)], ["lids", "head", Vector3(0, .845, -.68)],
	["fl1", "chest", Vector3(-.10, .50, -.31)], ["fl2", "fl1", Vector3(-.105, .28, -.27)], ["fl3", "fl2", Vector3(-.105, .075, -.30)],
	["fr1", "chest", Vector3(.10, .50, -.31)], ["fr2", "fr1", Vector3(.105, .28, -.27)], ["fr3", "fr2", Vector3(.105, .075, -.30)],
	["hl1", "hips", Vector3(-.10, .52, .32)], ["hl2", "hl1", Vector3(-.115, .30, .22)], ["hl3", "hl2", Vector3(-.11, .17, .41)],
	["hr1", "hips", Vector3(.10, .52, .32)], ["hr2", "hr1", Vector3(.115, .30, .22)], ["hr3", "hr2", Vector3(.11, .17, .41)],
	["t1", "hips", Vector3(0, .62, .46)], ["t2", "t1", Vector3(0, .66, .58)], ["t3", "t2", Vector3(0, .70, .70)], ["t4", "t3", Vector3(0, .74, .82)], ["t5", "t4", Vector3(0, .78, .94)]]
const LEGS := ["hl", "fl", "hr", "fr"]
static var _shader: Shader

var skeleton: Skeleton3D
var material: ShaderMaterial
var pose := "stand" # stand sit loaf sleep crouch jump fall pounce swim climb eat groom swipe
var speed := 0.0
var talk := false
var look_at_point := Vector3.INF
var pitch := 0.0
var lively := 1.0
var _bone := {}
var _rest := {}
var _now := {}
var _want := {}
var _off := Vector3.ZERO
var _want_off := Vector3.ZERO
var _phase := 0.0
var _t := 0.0
var _blink := 2.0
var _look := Vector2.ZERO
var _ear := 0.0
var _part_v := {}

# geometry scratch
var V := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
var B := PackedInt32Array(); var W := PackedFloat32Array(); var I := PackedInt32Array()

func build(p: Dictionary) -> CatModel:
	for c in get_children(): c.free()
	V.clear(); C.clear(); U.clear(); U2.clear(); B.clear(); W.clear(); I.clear()
	_bone = {}; _rest = {}; _now = {}; _want = {}
	skeleton = Skeleton3D.new()
	add_child(skeleton)
	for j in JOINTS:
		var i := skeleton.add_bone(j[0])
		_bone[j[0]] = i
		_rest[j[0]] = j[2]
		_now[j[0]] = Vector3.ZERO; _want[j[0]] = Vector3.ZERO
		if j[1] != "": skeleton.set_bone_parent(i, _bone[j[1]])
		skeleton.set_bone_rest(i, Transform3D(Basis.IDENTITY, j[2] - (_rest[j[1]] if j[1] != "" else Vector3.ZERO)))
	skeleton.reset_bone_poses()
	_geometry(p)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_NORMAL] = _normals(); a[Mesh.ARRAY_COLOR] = C; a[Mesh.ARRAY_TEX_UV] = U
	a[Mesh.ARRAY_TEX_UV2] = U2; a[Mesh.ARRAY_BONES] = B; a[Mesh.ARRAY_WEIGHTS] = W; a[Mesh.ARRAY_INDEX] = I
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	if _shader == null: _shader = load("res://shaders/cat.gdshader")
	material = ShaderMaterial.new()
	material.shader = _shader
	paint(p)
	m.surface_set_material(0, material)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.custom_aabb = AABB(Vector3(-1, -.3, -1.2), Vector3(2, 2, 2.6))
	skeleton.add_child(mi)
	mi.skeleton = NodePath("..")
	mi.skin = skeleton.create_skin_from_rest_transforms()
	var s: float = p.get("size", 1.0)
	scale = Vector3.ONE * s
	_t = randf() * 10.0
	return self

func paint(p: Dictionary) -> void:
	material.set_shader_parameter("base_color", Color(p.get("base", "#8a6a4c")))
	material.set_shader_parameter("second_color", Color(p.get("second", "#33251c")))
	material.set_shader_parameter("eye_color", Color(p.get("eye", "#b9c84a")))
	material.set_shader_parameter("pale_color", Color(p.get("pale_color", "#efe4d0")))
	material.set_shader_parameter("pattern", int(p.get("pattern", 1)))
	material.set_shader_parameter("pale_amount", float(p.get("pale", 0.8)))
	material.set_shader_parameter("point_amount", float(p.get("points", 0.3)))

func set_hurt(v: float) -> void: material.set_shader_parameter("hurt", v)
func set_pupil(v: float) -> void: material.set_shader_parameter("pupil", v)

# --- geometry -------------------------------------------------------------

func _v(p: Vector3, c: Color, part: float, b0: String, b1 := "", w := 0.0, uv := Vector2.INF) -> int:
	V.append(p); C.append(c); U.append(Vector2(p.z, p.y) if uv == Vector2.INF else uv); U2.append(Vector2(p.x, part))
	B.append_array([_bone[b0], _bone[b1] if b1 != "" else 0, 0, 0])
	W.append_array([1.0 - w, w, 0.0, 0.0])
	return V.size() - 1

func _tri(a: int, b: int, c: int, inside: Vector3) -> void:
	var n := (V[b] - V[a]).cross(V[c] - V[a])
	if n.dot((V[a] + V[b] + V[c]) / 3.0 - inside) < 0.0: I.append_array([a, b, c])
	else: I.append_array([a, c, b])

## rings: [centre, rx, ry, bone a, bone b, weight b]. mask(p, dir) returns the paint colour.
func _loft(rings: Array, sides: int, part: float, mask: Callable) -> void:
	var start := V.size()
	var prev := Vector3.ZERO
	for j in rings.size():
		var r: Array = rings[j]
		var t: Vector3 = (rings[mini(j + 1, rings.size() - 1)][0] - rings[maxi(j - 1, 0)][0]).normalized()
		var x := Vector3.RIGHT
		var y := t.cross(x).normalized()
		# Keep neighbouring frames aligned; without this the limb twists shut at a joint.
		if (y.dot(prev) if j > 0 else y.y) < 0: y = -y
		prev = y
		for i in sides:
			var u := TAU * i / sides
			var d := x * cos(u) * float(r[1]) + y * sin(u) * float(r[2])
			var p: Vector3 = r[0] + d
			_v(p, mask.call(p, Vector2(cos(u), sin(u)), j), part, r[3], r[4], r[5])
	for j in rings.size() - 1:
		for i in sides:
			var a := start + j * sides + i
			var b := start + j * sides + (i + 1) % sides
			var mid: Vector3 = (rings[j][0] + rings[j + 1][0]) * 0.5
			_tri(a, b, a + sides, mid); _tri(b, b + sides, a + sides, mid)

func _ball(ctr: Vector3, r: Vector3, part: float, bone: String, mask: Callable, seg := 12, rings := 8) -> void:
	var start := V.size()
	for j in rings + 1:
		var v := PI * j / rings
		for i in seg:
			var u := TAU * i / seg
			var d := Vector3(sin(v) * cos(u), cos(v), sin(v) * sin(u))
			_v(ctr + d * r, mask.call(ctr + d * r, d, j), part, bone)
	for j in rings:
		for i in seg:
			var a := start + j * seg + i
			var b := start + j * seg + (i + 1) % seg
			if j > 0: _tri(a, b, a + seg, ctr)
			if j < rings - 1: _tri(b, b + seg, a + seg, ctr)

func _eye(ctr: Vector3, out: Vector3, r: float) -> void:
	var x := out.cross(Vector3.UP).normalized()
	var y := x.cross(out).normalized()
	var c := Color(0, 0, 1)
	var s := V.size()
	for j in 5:
		var q := float(j) / 4.0
		for i in 14:
			var u := TAU * i / 14.0
			var e := Vector2(cos(u), sin(u)) * q
			_v(ctr + (x * e.x + y * e.y * 0.94) * r + out * r * 0.55 * sqrt(1.0 - q * q * 0.98), c, 3.0, "lids", "", 0.0, e)
	for j in 4:
		for i in 14:
			var a := s + j * 14 + i; var b := s + j * 14 + (i + 1) % 14
			_tri(a, b, a + 14, ctr - out); _tri(b, b + 14, a + 14, ctr - out)

func _ear_shape(side: float, h: float, w: float) -> void:
	var bone := "ear_l" if side < 0 else "ear_r"
	var base := Vector3(side * .088, .885, -.585)
	var tip := base + Vector3(side * .045, h, .005)
	var l := base + Vector3(side * w, -.035, .01); var r := base + Vector3(-side * w * .85, .012, -.01)
	var back := base + Vector3(side * .01, -.005, .06)
	var fur := Color(0, .55, 0); var pink := Color(0, 0, .5)
	for f in [[l, back, tip, fur], [r, back, tip, fur]]:
		var s := V.size()
		for k in 3: _v(f[k], f[3] if k < 2 else Color(0, 1, 0), 3.0, bone)
		_tri(s, s + 1, s + 2, base + Vector3(0, h * .3, 0))
	var s2 := V.size()
	var inn := base + Vector3(side * .012, h * .28, -.004)
	for k in [l, r, tip, l.lerp(inn, .22), r.lerp(inn, .22), tip.lerp(inn, .22)]: _v(k, fur, 3.0, bone)
	for k in [[0, 1, 4], [0, 4, 3], [1, 2, 5], [1, 5, 4], [2, 0, 3], [2, 3, 5]]: _tri(s2 + k[0], s2 + k[1], s2 + k[2], back)
	var s3 := V.size()
	for k in [l.lerp(inn, .22), r.lerp(inn, .22), tip.lerp(inn, .22)]: _v(k, pink, 3.0, bone)
	_tri(s3, s3 + 1, s3 + 2, back)

func _geometry(p: Dictionary) -> void:
	var fat: float = lerpf(.86, 1.22, p.get("build", .5))
	var fox: bool = p.get("species", "cat") == "fox"
	var snout: float = 2.0 if fox else lerpf(.8, 1.25, p.get("muzzle", .5))
	var legw: float = lerpf(.9, 1.15, p.get("build", .5))
	var body := func(q: Vector3, d: Vector2, _j: int) -> Color:
		return Color(smoothstep(-.35, -.85, d.y) * (1.0 if q.z < .2 else .6) if q.z > -.36 else smoothstep(.25, -.35, d.y), 0, 0)
	_loft([[Vector3(0, .57, .50), .02, .02, "hips", "hips", 0], [Vector3(0, .57, .47), .085 * fat, .095, "hips", "hips", 0],
		[Vector3(0, .565, .38), .135 * fat, .15, "hips", "hips", 0], [Vector3(0, .555, .26), .150 * fat, .158, "hips", "spine", .15],
		[Vector3(0, .545, .12), .148 * fat, .148, "hips", "spine", .55], [Vector3(0, .54, -.02), .146 * fat, .148, "spine", "chest", .15],
		[Vector3(0, .54, -.16), .148 * fat, .160, "spine", "chest", .6], [Vector3(0, .555, -.28), .142 * fat, .165, "chest", "neck", .05],
		[Vector3(0, .59, -.38), .125 * fat, .150, "chest", "neck", .35], [Vector3(0, .645, -.455), .108, .125, "neck", "chest", .3],
		[Vector3(0, .71, -.515), .095, .105, "neck", "head", .3], [Vector3(0, .775, -.56), .088, .092, "head", "neck", .3], [Vector3(0, .80, -.575), .03, .03, "head", "head", 0]], 14, 0.0, body)
	# Skull, cheeks and muzzle overlap so the face reads as one soft form.
	var face := func(q: Vector3, d: Vector3, _j: int) -> Color:
		return Color(smoothstep(-.15, -.55, d.y) * smoothstep(.3, -.4, d.z), smoothstep(.1, .5, -d.z) * .35 if fox else 0.0, 0)
	_ball(Vector3(0, .825, -.60), Vector3(.148, .122, .128), 3.0, "head", face, 16, 10)
	for s in [-1.0, 1.0]:
		_ball(Vector3(s * .082, .79, -.605), Vector3(.074, .066, .078), 3.0, "head", face, 10, 7)
		_ball(Vector3(s * .030, .785, -.70 - .02 * snout), Vector3(.042, .036, .042 * snout), 3.0, "head", func(_q, _d, _j): return Color(1, 0, 0), 9, 6)
		_eye(Vector3(s * .068, .845, -.692), Vector3(s * .42, .10, -.9).normalized(), .046 if not fox else .034)
		_ear_shape(s, lerpf(.095, .165, p.get("ears", .5)) * (1.25 if fox else 1.0), .062)
		for k in 3: # whiskers
			var o := Vector3(s * .055, .785 - k * .010, -.725 - .03 * (snout - 1.0))
			var st := V.size()
			for q in [o, o + Vector3(0, .004, 0), o + Vector3(s * .17, .03 - k * .028, .03)]: _v(q, Color(1, 0, 0), 3.0, "head")
			I.append_array([st, st + 1, st + 2, st, st + 2, st + 1])
	_ball(Vector3(0, .815, -.70 - .012 * snout), Vector3(.034, .032, .05 * snout), 3.0, "head", func(_q, _d, _j): return Color(0, 0, 0), 9, 6)
	_ball(Vector3(0, .803, -.735 - .044 * (snout - .6)), Vector3(.019, .013, .013), 3.0, "head", func(_q, _d, _j): return Color(0, 0, .5), 8, 5)
	_ball(Vector3(0, .755, -.685 - .02 * (snout - 1.0)), Vector3(.036, .020, .045 * snout), 3.0, "jaw", func(_q, _d, _j): return Color(1, 0, 0), 9, 6)
	for s in [-1.0, 1.0]:
		var f := "fl" if s < 0 else "fr"
		var h := "hl" if s < 0 else "hr"
		var paint_leg := func(q: Vector3, _d: Vector2, _j: int) -> Color:
			return Color(smoothstep(.13, .07, q.y) * (0.0 if fox else 1.0), smoothstep(.36, .16, q.y), 0)
		_loft([[Vector3(s * .075, .60, -.30), .03, .04, "chest", "chest", 0], [Vector3(s * .092, .54, -.31), .062 * legw, .092, "chest", f + "1", .4],
			[Vector3(s * .102, .42, -.30), .056 * legw, .074, f + "1", f + "1", 0], [Vector3(s * .105, .30, -.275), .045 * legw, .052, f + "1", f + "2", .5],
			[Vector3(s * .105, .19, -.285), .038 * legw, .041, f + "2", f + "2", 0], [Vector3(s * .105, .09, -.30), .035 * legw, .036, f + "2", f + "3", .5],
			[Vector3(s * .105, .04, -.305), .036 * legw, .036, f + "3", f + "3", 0]], 9, 1.0, paint_leg)
		_loft([[Vector3(s * .07, .60, .32), .03, .06, "hips", "hips", 0], [Vector3(s * .095, .53, .31), .070 * legw, .125, "hips", h + "1", .5],
			[Vector3(s * .112, .42, .27), .068 * legw, .108, h + "1", h + "1", 0], [Vector3(s * .115, .32, .25), .050 * legw, .070, h + "1", h + "2", .5],
			[Vector3(s * .113, .24, .32), .037 * legw, .046, h + "2", h + "2", 0], [Vector3(s * .11, .17, .40), .030 * legw, .035, h + "2", h + "3", .5],
			[Vector3(s * .11, .09, .385), .032 * legw, .032, h + "3", h + "3", 0], [Vector3(s * .11, .04, .37), .035 * legw, .034, h + "3", h + "3", 0]], 9, 1.0, paint_leg)
		var paw := func(_q, _d, _j): return Color(0.0 if fox else 1.0, 1, 0)
		_ball(Vector3(s * .105, .034, -.335), Vector3(.046 * legw, .035, .062), 1.0, f + "3", paw, 9, 6)
		_ball(Vector3(s * .11, .034, .345), Vector3(.045 * legw, .035, .066), 1.0, h + "3", paw, 9, 6)
	var tl: float = lerpf(.75, 1.2, p.get("tail", .5))
	var tw: float = 2.1 if fox else lerpf(.85, 1.35, p.get("build", .5))
	var tail := []
	for k in 10:
		var q := float(k) / 9.0
		var bi := q * 4.999
		var lo := int(bi) + 1
		var c := Vector3(0, .60 + .20 * q, .44 + .62 * q * tl)
		var rr := (.040 + .014 * sin(q * PI) * tw) * (tw if k > 0 else 1.0) * (1.0 if k < 9 else .3)
		tail.append([c, rr * .9, rr, "t%d" % lo, "t%d" % mini(5, lo + 1), fposmod(bi, 1.0) * .6 if lo < 5 else 0.0])
	_loft(tail, 9, 2.0, func(q: Vector3, _d: Vector2, j: int) -> Color:
		return Color(1.0 if fox and j > 6 else 0.0, 0.0 if fox else smoothstep(.70, .78, q.y), 0))

func _normals() -> PackedVector3Array:
	var n := PackedVector3Array()
	n.resize(V.size())
	for k in range(0, I.size(), 3):
		var f := (V[I[k + 2]] - V[I[k]]).cross(V[I[k + 1]] - V[I[k]])
		n[I[k]] += f; n[I[k + 1]] += f; n[I[k + 2]] += f
	for k in n.size(): n[k] = n[k].normalized() if n[k].length_squared() > 0 else Vector3.UP
	return n

# --- animation ------------------------------------------------------------

func _set_pose(j: String, x: float, y := 0.0, z := 0.0) -> void: _want[j] = Vector3(x, y, z)

func _process(dt: float) -> void:
	if skeleton == null or not is_visible_in_tree(): return
	dt = minf(dt, 0.05)
	_t += dt * lively
	for k in _want: _want[k] = Vector3.ZERO
	_want_off = Vector3.ZERO
	var breath := sin(_t * 2.1) * 1.2
	_set_pose("spine", breath * .5); _set_pose("chest", -breath * .6)
	for k in range(1, 6): _set_pose("t%d" % k, (14.0 if k > 2 else -20.0), sin(_t * 1.3 - k * .7) * (7.0 + 2.0 * k))
	match pose:
		"sit": _sit()
		"loaf": _loaf(0.0)
		"sleep": _loaf(1.0)
		"eat":
			_gait(dt)
			_set_pose("chest", -14); _set_pose("neck", -52); _set_pose("head", 14 + sin(_t * 11) * 5); _set_pose("jaw", -8 - 8 * sin(_t * 11))
			for s in ["fl", "fr"]: _set_pose(s + "1", 24); _set_pose(s + "2", -26); _set_pose(s + "3", 14)
			_want_off.y = -.05
		"groom":
			_sit()
			_set_pose("head", -34 + sin(_t * 5) * 9, 14); _set_pose("fr1", 62); _set_pose("fr2", 74 + sin(_t * 5) * 8); _set_pose("fr3", -30)
		"swim":
			_phase += dt * 1.9
			_gait_pose(34, 26, 0)
			_set_pose("neck", 16); _set_pose("head", -8)
			for k in range(1, 6): _set_pose("t%d" % k, -4, sin(_t * 4 - k) * 12)
		"climb":
			_phase += dt * 2.0
			_gait_pose(30, 30, 0)
			_set_pose("neck", 22); _set_pose("head", 14)
		"jump", "pounce":
			var b := 1.0 if pose == "pounce" else .7
			for s in ["fl", "fr"]: _set_pose(s + "1", 62 * b); _set_pose(s + "2", 12); _set_pose(s + "3", 18)
			for s in ["hl", "hr"]: _set_pose(s + "1", -48 * b); _set_pose(s + "2", 34); _set_pose(s + "3", -20)
			_set_pose("spine", 5); _set_pose("neck", -10); _set_pose("t1", 12)
		"fall":
			for s in ["fl", "fr"]: _set_pose(s + "1", 26); _set_pose(s + "2", -14); _set_pose(s + "3", 20)
			for s in ["hl", "hr"]: _set_pose(s + "1", 22); _set_pose(s + "2", -16)
			_set_pose("t1", 34); _set_pose("neck", -14)
		"swipe":
			_gait(dt)
			var q := sin(_t * 17)
			_set_pose("chest", 12, q * 9); _set_pose("fr1", 62 + q * 34, -20 * q); _set_pose("fr2", 20 - q * 20); _set_pose("neck", 8, -q * 8)
		"crouch":
			_gait(dt)
			_want_off.y = -.17
			for s in ["fl", "fr"]:
				_want[s + "1"] += Vector3(-46, 0, 0); _want[s + "2"] += Vector3(78, 0, 0); _want[s + "3"] += Vector3(-32, 0, 0)
			for s in ["hl", "hr"]:
				_want[s + "1"] += Vector3(40, 0, 0); _want[s + "2"] += Vector3(-62, 0, 0); _want[s + "3"] += Vector3(22, 0, 0)
			_set_pose("neck", -26); _set_pose("head", 22)
			_set_pose("t1", -30); _set_pose("t5", 10, sin(_t * 6) * 22)
		_: _gait(dt)
	_face(dt)
	var k := 1.0 - exp(-dt * (15.0 if pose in ["pounce", "jump", "swipe"] else 10.0))
	_off = _off.lerp(_want_off, k)
	for j in _want:
		_now[j] = _now[j].lerp(_want[j], k)
		var e: Vector3 = _now[j]
		skeleton.set_bone_pose_rotation(_bone[j], Quaternion.from_euler(e * (PI / 180.0)))
	skeleton.set_bone_pose_position(_bone.hips, _rest.hips + _off)

func _gait(dt: float) -> void:
	var v := speed / maxf(scale.x, .1)
	if v < .15:
		_phase = lerpf(_phase, roundf(_phase), dt * 5.0)
		return
	if v < 7.6:
		var a := clampf(v * 7.0 + 8.0, 0.0, 36.0)
		_phase += dt * (v / (a * .029 + .25) * .52)
		_gait_pose(a, 30 + v * 4.0, 0 if v < 3.2 else 1)
		_want_off.y = -absf(sin(_phase * TAU)) * .022
		_set_pose("chest", sin(_phase * TAU * 2) * 2, sin(_phase * TAU) * 3)
		_set_pose("neck", -4 - v)
	else:
		_phase += dt * 2.9
		_gait_pose(54, 56, 2)
		var f := sin(_phase * TAU)
		_set_pose("spine", f * 15); _set_pose("chest", f * 11); _set_pose("neck", -20 - f * 8); _set_pose("head", 8)
		_want_off.y = maxf(0.0, cos(_phase * TAU)) * .10
		_set_pose("t1", -8 - f * 14); _set_pose("t2", 2)

func _gait_pose(a: float, lift: float, mode: int) -> void:
	var offs: Array = [[0.0, .25, .5, .75], [0.0, .5, .5, 0.0], [0.0, .52, .1, .62]][mode]
	for i in 4:
		var t := (_phase + float(offs[i])) * TAU
		var up := maxf(0.0, -sin(t)) * lift
		var l: String = LEGS[i]
		_set_pose(l + "1", cos(t) * a)
		if l[0] == "f": _set_pose(l + "2", up * .9); _set_pose(l + "3", -up * 1.5)
		else: _set_pose(l + "2", -up * .9 - cos(t) * a * .15); _set_pose(l + "3", up * .7)

func _sit() -> void:
	_want_off = Vector3(0, -.31, -.04)
	_set_pose("hips", 33); _set_pose("spine", 4 + sin(_t * 2.1)); _set_pose("chest", 2)
	_set_pose("neck", -2); _set_pose("head", -30)
	for s in ["fl", "fr"]: _set_pose(s + "1", -38); _set_pose(s + "2", -3); _set_pose(s + "3", 2)
	for s in ["hl", "hr"]:
		var o := -9.0 if s == "hl" else 9.0
		_set_pose(s + "1", 44, 0, o); _set_pose(s + "2", -72, 0, 0); _set_pose(s + "3", 74)
	_set_pose("t1", -50, 30); _set_pose("t2", 4, 26)
	for k in range(3, 6): _set_pose("t%d" % k, -2, 24 + sin(_t * 1.6 - k) * 7)

func _loaf(asleep: float) -> void:
	_want_off = Vector3(0, -.40, 0)
	_set_pose("hips", 0); _set_pose("chest", sin(_t * 1.6) * 2)
	_set_pose("neck", lerpf(6, -46, asleep)); _set_pose("head", lerpf(-4, 30, asleep), 14 * asleep, 8 * asleep)
	for s in ["fl", "fr"]: _set_pose(s + "1", -34); _set_pose(s + "2", 122); _set_pose(s + "3", 2)
	for s in ["hl", "hr"]: _set_pose(s + "1", 72); _set_pose(s + "2", -80); _set_pose(s + "3", 96)
	for k in range(1, 6): _set_pose("t%d" % k, -14 if k == 1 else -2, 30)

func _face(dt: float) -> void:
	_blink -= dt
	var lid := 1.0
	if _blink < .16: lid = absf(_blink - .08) / .08
	if _blink < 0: _blink = randf_range(1.6, 5.5); _ear = randf_range(-26, 26)
	if pose == "sleep": lid = .06
	elif pose == "loaf": lid = minf(lid, .5)
	skeleton.set_bone_pose_scale(_bone.lids, Vector3(1, maxf(lid, .06), 1))
	_ear = lerpf(_ear, 0.0, dt * 2.5)
	var back := -34.0 if pose in ["pounce", "swipe"] else 0.0
	_set_pose("ear_l", back, _ear); _set_pose("ear_r", back, -_ear * .4)
	if talk:
		_set_pose("jaw", -10 - 9 * sin(_t * 13))
		_want.head += Vector3(sin(_t * 3.1) * 4, 0, sin(_t * 1.7) * 5)
	var aim := Vector2.ZERO
	if look_at_point != Vector3.INF and not (pose in ["sleep", "eat", "groom"]):
		var l := to_local(look_at_point) - Vector3(0, .8, -.55)
		var yaw := rad_to_deg(atan2(-l.x, -l.z))
		if absf(yaw) < 110: aim = Vector2(clampf(yaw, -62, 62), clampf(rad_to_deg(atan2(l.y, Vector2(l.x, l.z).length())), -30, 35))
	_look = _look.lerp(aim, 1.0 - exp(-dt * 5))
	_want.neck += Vector3(_look.y * .3, _look.x * .4, 0); _want.head += Vector3(_look.y * .6, _look.x * .55, 0)
