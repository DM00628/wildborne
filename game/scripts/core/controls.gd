class_name Controls
extends RefCounted
## Every binding in one place. Ctrl is avoided on purpose: Ctrl+W would close the browser tab.
const KEYS := {
	"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN], "move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
	"jump": [KEY_SPACE], "sprint": [KEY_SHIFT], "walk": [KEY_ALT], "crouch": [KEY_C], "attack": [KEY_F], "interact": [KEY_E],
	"scent": [KEY_Q], "eat": [KEY_R], "journal": [KEY_J, KEY_TAB], "pause": [KEY_ESCAPE, KEY_P]}
const PADS := {"jump": JOY_BUTTON_A, "crouch": JOY_BUTTON_B, "attack": JOY_BUTTON_X, "interact": JOY_BUTTON_Y, "sprint": JOY_BUTTON_LEFT_STICK,
	"scent": JOY_BUTTON_LEFT_SHOULDER, "eat": JOY_BUTTON_DPAD_UP, "journal": JOY_BUTTON_BACK, "pause": JOY_BUTTON_START}

static func setup() -> void:
	for a in KEYS:
		if not InputMap.has_action(a): InputMap.add_action(a, .25)
		for k in KEYS[a]:
			var e := InputEventKey.new(); e.physical_keycode = k
			InputMap.action_add_event(a, e)
		if PADS.has(a):
			var b := InputEventJoypadButton.new(); b.button_index = PADS[a]
			InputMap.action_add_event(a, b)
	var click := InputEventMouseButton.new(); click.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("attack", click)
	for d in [["move_left", 0, -1], ["move_right", 0, 1], ["move_up", 1, -1], ["move_down", 1, 1], ["look_left", 2, -1], ["look_right", 2, 1], ["look_up", 3, -1], ["look_down", 3, 1]]:
		if not InputMap.has_action(d[0]): InputMap.add_action(d[0], .2)
		var m := InputEventJoypadMotion.new(); m.axis = d[1]; m.axis_value = d[2]
		InputMap.action_add_event(d[0], m)
