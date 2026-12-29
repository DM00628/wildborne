extends SceneTree
## Runs the real game and captures views: godot --path game -s tests/shots.gd -- outdir "name|cmd;cmd|seconds" ...
var main: Node
func _initialize() -> void:
	root.size = Vector2i(1280, 720)
	_run.call_deferred()
func _run() -> void:
	var a := OS.get_cmdline_user_args()
	root.get_node("Saves").use_slot("shots_%d" % OS.get_process_id())
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var t0 := Time.get_ticks_msec()
	while main.state == 0: await process_frame
	print("boot ms ", Time.get_ticks_msec() - t0)
	for s in a.slice(1):
		var p: PackedStringArray = s.split("|")
		for c in p[1].split(";", false):
			if c == "create": main._create()
			elif c == "title": main._to_title()
			elif c.begins_with("press "): Input.action_press(c.substr(6))
			elif c.begins_with("release "): Input.action_release(c.substr(8))
			elif c.begins_with("tap "):
				var e := InputEventAction.new(); e.action = c.substr(4); e.pressed = true; Input.parse_input_event(e)
				await process_frame
				var u := InputEventAction.new(); u.action = c.substr(4); u.pressed = false; Input.parse_input_event(u)
			elif c.begins_with("wait "): await create_timer(float(c.substr(5)), true).timeout
			elif c.begins_with("pitch "): main.player.cam_pitch = float(c.substr(6))
			else: main.debug_command(c)
		await create_timer(float(p[2]), true).timeout
		root.get_texture().get_image().save_png("%s/%s.png" % [a[0], p[0]])
		print(p[0], " ", JSON.stringify(main.snapshot()).left(420))
	root.get_node("Saves").erase()
	quit()
