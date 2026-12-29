class_name DayNight
extends Node3D
## Sun, sky, fog, fireflies and weather, all driven by Game.hour and Game.weather.
const KEYS := [ # hour, sky top, horizon, sun, ambient, sun energy, ambient energy
	[0.0, "#0a1230", "#1d2f4f", "#8fa9e6", "#8296cf", .55, .95],
	[4.8, "#101b40", "#34466b", "#8fa9e6", "#8296cf", .5, .95],
	[6.0, "#4a6a9c", "#f2a873", "#ffb37a", "#b9a9b4", 1.0, .95],
	[7.6, "#5b98c4", "#f0d9b0", "#ffdca6", "#bcc6c4", 1.25, .98],
	[12.0, "#4a92c9", "#cfe4dc", "#fff1d2", "#bccbcc", 1.3, 1.0],
	[16.5, "#5590bd", "#eadcb4", "#ffe0a4", "#c0c2b8", 1.25, .98],
	[19.0, "#5a5a94", "#f58a5c", "#ff9a5e", "#bb9fae", 1.05, .95],
	[20.4, "#1f2752", "#7a4f72", "#a893d0", "#8c90c4", .55, .95],
	[24.0, "#0a1230", "#1d2f4f", "#8fa9e6", "#8296cf", .55, .95]]
var sun: DirectionalLight3D
var env: Environment
var sky: ShaderMaterial
var fireflies: MultiMeshInstance3D
var rain: MultiMeshInstance3D
var focus := Vector3.ZERO
var world: World
var _wet := 0.0
var _mist := 0.0
var _cover := 0.4
var _fly_at := Vector3(9999, 0, 0)

func setup(w: World) -> void:
	world = w
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_bias = .14
	sun.shadow_normal_bias = 3.2
	sun.directional_shadow_split_1 = .22
	add_child(sun)
	env = Environment.new()
	sky = ShaderMaterial.new(); sky.shader = load("res://shaders/sky.gdshader")
	env.sky = Sky.new(); env.sky.sky_material = sky
	env.sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.6
	env.fog_enabled = true
	env.fog_sky_affect = 0.0
	sun.shadow_opacity = .82
	var we := WorldEnvironment.new(); we.environment = env
	add_child(we)
	fireflies = world._motes(110, Color("#ffd66b"), 1.8)
	fireflies.top_level = true
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new(); q.size = Vector2(.018, .62); mm.mesh = q
	mm.instance_count = 900
	for i in 900: mm.set_instance_transform(i, Transform3D(Basis(), Vector3(randf() * 26, randf() * 14, randf() * 26)))
	rain = MultiMeshInstance3D.new(); rain.multimesh = mm
	rain.material_override = world.mat("res://shaders/rain.gdshader")
	rain.custom_aabb = AABB(Vector3(-500, -500, -500), Vector3(1000, 1000, 1000))
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)
	refresh_quality()
	Bus.settings_changed.connect(refresh_quality)

func refresh_quality() -> void:
	var q := Settings.quality
	sun.shadow_enabled = q > 0
	sun.directional_shadow_max_distance = [30.0, 45.0, 75.0][q]
	env.glow_enabled = q == 2
	env.glow_intensity = .55
	env.glow_bloom = .04
	get_viewport().scaling_3d_scale = [.66, .85, 1.0][q]
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if q == 0 else Viewport.MSAA_2X

func _sample() -> Array:
	var h := Game.hour
	for i in KEYS.size() - 1:
		if h <= KEYS[i + 1][0]:
			var a: Array = KEYS[i]; var b: Array = KEYS[i + 1]
			var t := smoothstep(0.0, 1.0, (h - a[0]) / (b[0] - a[0]))
			var out := []
			for k in range(1, 5): out.append(Color(a[k]).lerp(Color(b[k]), t))
			for k in range(5, 7): out.append(lerpf(a[k], b[k], t))
			return out
	return []

func _process(dt: float) -> void:
	if env == null: return
	var c := _sample()
	var ease := 1.0 - exp(-dt * .5)
	_wet = lerpf(_wet, 1.0 if Game.weather == "rain" else 0.0, ease)
	_mist = lerpf(_mist, 1.0 if Game.weather == "mist" else (.45 if Game.weather == "rain" else 0.0), ease)
	_cover = lerpf(_cover, {"clear": .42, "mist": .55, "cloud": .8, "rain": .95}[Game.weather], ease)
	var gloom := clampf((_cover - .5) * 1.5, 0.0, .62)
	var grey := Color("#8b9aa3").lerp(Color("#1c2740"), night())
	var top: Color = c[0].lerp(grey, gloom); var hor: Color = c[1].lerp(grey.lightened(.12), gloom)
	var a := (Game.hour - 6.0) / 12.0 * PI
	var dir := Vector3(cos(a) * .85, sin(a), .42).normalized()
	# At night the same light becomes the moon, so only one shadow pass is ever paid for.
	var lit := dir if dir.y > .02 else Vector3(-dir.x, -dir.y, .42).normalized()
	lit.y = maxf(lit.y, .24)
	sun.look_at_from_position(lit.normalized() * 50.0, Vector3.ZERO)
	sun.light_color = c[2]
	sun.light_energy = c[4] * (1.0 - gloom * .7) * clampf(absf(dir.y) * 8.0, .15, 1.0)
	env.ambient_light_color = c[3]
	env.ambient_light_energy = c[5]
	env.fog_light_color = hor
	env.fog_light_energy = 1.0
	env.fog_density = lerpf(.0042, .019, _mist)
	env.fog_height = 1.5
	env.fog_height_density = lerpf(0.02, .09, maxf(_mist, 1.0 - clampf(absf(Game.hour - 6.3) / 1.8, 0, 1)))
	sky.set_shader_parameter("top", top); sky.set_shader_parameter("horizon", hor)
	sky.set_shader_parameter("sun_col", c[2] * (1.0 - gloom)); sky.set_shader_parameter("sun_dir", dir)
	sky.set_shader_parameter("cloud_col", hor.lerp(Color.WHITE, .45 * (1.0 - night()))); sky.set_shader_parameter("cover", _cover)
	sky.set_shader_parameter("stars", night() * (1.0 - gloom))
	RenderingServer.global_shader_parameter_set("night", night())
	RenderingServer.global_shader_parameter_set("wetness", _wet)
	RenderingServer.global_shader_parameter_set("wind", (.35 if Settings.reduce_motion else .8) + _wet * .9)
	RenderingServer.global_shader_parameter_set("autumn", Game.autumn_amount())
	RenderingServer.global_shader_parameter_set("player_pos", focus)
	world.glow_mat.emission_energy_multiplier = lerpf(.08, .50, night())
	world.waterfall_mat.set_shader_parameter("light_col", Vector3.ONE * lerpf(1.0, .34, night()))
	rain.visible = _wet > .03
	rain.material_override.set_shader_parameter("amount", _wet)
	rain.material_override.set_shader_parameter("center", focus)
	fireflies.visible = night() > .1
	fireflies.material_override.set_shader_parameter("amount", night() * (1.0 - _wet))
	if fireflies.visible and focus.distance_to(_fly_at) > 14.0:
		_fly_at = focus
		for i in 110:
			var p := focus + Vector3(randf_range(-30, 30), 0, randf_range(-30, 30))
			p.y = maxf(world.terrain.height(p.x, p.z), 0) + randf_range(.5, 3.4)
			fireflies.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * randf_range(.16, .30)), p))

func night() -> float:
	return clampf(maxf((Game.hour - 19.3) / 1.6, (6.0 - Game.hour) / 1.3), 0.0, 1.0)
