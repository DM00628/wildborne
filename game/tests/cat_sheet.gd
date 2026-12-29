extends SceneTree
## Renders a contact sheet of every pose for art review: godot --path game -s tests/cat_sheet.gd -- out.png
var frames := 0
func _initialize() -> void:
	root.size = Vector2i(1600, 1000)
	var w := Node3D.new(); root.add_child(w)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("#8fae9a")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color("#9fb4c4"); env.environment.ambient_light_energy = .6
	w.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-45, 35, 0); sun.light_energy = 1.3; w.add_child(sun)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 5.6; w.add_child(cam); cam.position = Vector3(3.6, 0, 10)
	var poses := [["stand", 0], ["stand", 2.0], ["stand", 5.0], ["stand", 9.5], ["sit", 0], ["loaf", 0], ["sleep", 0], ["crouch", 0], ["crouch", 1.5], ["jump", 0], ["pounce", 0], ["fall", 0], ["eat", 0], ["groom", 0], ["swim", 1], ["swipe", 0]]
	for i in poses.size():
		var c := CatModel.new(); w.add_child(c)
		var species := "fox" if i == 15 else "cat"
		c.build({"pattern": i % 5, "species": species, "base": ["#8a6a4c", "#c98a4b", "#7d858c", "#d8c7a6", "#4a4744"][i % 5]})
		c.pose = poses[i][0]; c.speed = poses[i][1]
		c.position = Vector3((i % 4) * 2.4, 1.35 - (i / 4) * 1.35, 0)
		c.rotation_degrees = Vector3(12, 90 if i % 3 else 140, 0)
func _process(_d: float) -> bool:
	frames += 1
	if frames == 70:
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
		return true
	return false
