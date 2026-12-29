extends Node
## Real key events, as opposed to abstract actions, must reach the game.
func _ready() -> void:
	Saves.use_slot("keys_test"); Saves.erase()
	_go.call_deferred()
func key(k: int, down: bool) -> void:
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down; Input.parse_input_event(e)
func _go() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); get_tree().root.add_child(m)
	while m.state == 0: await get_tree().process_frame
	m.debug_command("new")
	while m.state != 3: await get_tree().process_frame
	for i in 300: await get_tree().process_frame
	var bad := 0
	var x: Vector3 = m.player.position
	key(KEY_W, true); for i in 60: await get_tree().process_frame
	key(KEY_W, false)
	print("W moved ", snappedf(m.player.position.distance_to(x), .1)); if m.player.position.distance_to(x) < 1: bad += 1
	m.debug_command("stage meet_oriel"); m.debug_command("near oriel")
	for i in 30: await get_tree().process_frame
	print("target ", m.player.target.get("id"), " mouse ", Input.mouse_mode)
	key(KEY_E, true); key(KEY_E, false)
	for i in 10: await get_tree().process_frame
	print("E opened talk: ", m.state == 4); if m.state != 4: bad += 1
	key(KEY_1, true); key(KEY_1, false)
	for i in 10: await get_tree().process_frame
	print("1 chose a reply: ", m.talk.text.text.begins_with("Hm. Straight")); if not m.talk.text.text.begins_with("Hm. Straight"): bad += 1
	m.talk.close()
	for i in 10: await get_tree().process_frame
	key(KEY_ESCAPE, true); key(KEY_ESCAPE, false)
	for i in 5: await get_tree().process_frame
	print("Esc paused: ", m.state == 5); if m.state != 5: bad += 1
	Saves.erase()
	print("KEYS %s" % ("OK" if bad == 0 else "FAILED")); get_tree().quit(bad)
