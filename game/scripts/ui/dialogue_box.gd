class_name DialogueBox
extends PanelContainer
## Shows one story node at a time, types it out, and offers whatever choices the story allows.
signal closed
var who: Label
var bond: Label
var text: Label
var list: VBoxContainer
var _npc := ""
var _full := 0.0
var _node := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	grow_horizontal = GROW_DIRECTION_BOTH; grow_vertical = GROW_DIRECTION_BEGIN
	custom_minimum_size = Vector2(820, 0)
	offset_bottom = -26
	var v := VBoxContainer.new(); add_child(v)
	var h := HBoxContainer.new(); v.add_child(h)
	who = Look.label("", 22, Look.EMBER); h.add_child(who)
	bond = Look.label("", 15, Look.MIST); h.add_child(bond)
	text = Look.label("", 20, Look.MOON, true); text.custom_minimum_size = Vector2(760, 62); v.add_child(text)
	list = VBoxContainer.new(); v.add_child(list)
	visible = false

func open(npc: String, node: String) -> void:
	_npc = npc
	visible = true
	if node == "": improvise()
	else: show_node(node)

func improvise() -> void:
	_node = {}
	_present(_npc, Sim.small_talk(_npc))
	var m: NpcMind = Sim.minds[_npc]
	var opts := []
	if not Game.flags.has("chat_%s_%d" % [_npc, Game.day]):
		opts.append(["Ask how they are.", func(): _once(); m.remember("was_kind", "player", 3.0, Game.day); _reply("%s What I want most? %s" % [["Better for being asked.", "I will manage."].pick_random(), m.goal if not m.goal_reached else "I have it already. That is a strange feeling."])])
	if int(Game.items.feather) > 0: opts.append(["Give them a bright feather.", func(): Game.add_item("feather", -1); m.shift("player", 5, 8); _reply(["For me? Truly?", "This is a good one. Look how it holds the light.", "I shall put it where I can see it."].pick_random())])
	if m.trust("player") >= 20: opts.append(["Ask about the others.", func(): _reply(_opinion(m))])
	opts.append(["Leave them be.", close])
	_options(opts)

func _once() -> void: Game.flags["chat_%s_%d" % [_npc, Game.day]] = true

func _opinion(m: NpcMind) -> String:
	var best := ""; var worst := ""
	for o in Sim.present_ids():
		if o == m.id: continue
		if best == "" or m.bond(o).fond > m.bond(best).fond: best = o
		if worst == "" or m.bond(o).fond < m.bond(worst).fond: worst = o
	var w: float = m.bond(worst).fond
	return "%s? I would follow that one into a flood. %s, now... %s" % [Sim.minds[best].display, Sim.minds[worst].display, "we are not speaking today." if w < 0 else ("we get along if neither of us talks." if w < 25 else "also dear to me, in a trying sort of way.")]

func _reply(t: String) -> void:
	_present(_npc, t)
	_options([["Until next time.", close]])

func show_node(id: String) -> void:
	_node = Story.nodes[id]
	_present(_node.who, Story.say(_node.text))
	var opts := []
	for c in Story.choices(id): opts.append([c.text, _choose.bind(c)])
	if opts.is_empty(): opts.append(["Continue" if _node.has("next") else "Farewell", _choose.bind(_node)])
	_options(opts)

func _choose(c: Dictionary) -> void:
	Story.run(c.get("do", []))
	# Effects on a node that also offers choices would be skipped, so data keeps them on one or the other.
	if c.has("next"): show_node(c.next)
	else: close()

func _present(speaker: String, t: String) -> void:
	who.text = "The Listening Stone" if speaker == "stone" else Sim.minds[speaker].display
	bond.text = "" if speaker == "stone" else Sim.mood_word(speaker)
	text.text = t
	text.visible_ratio = 0.0; _full = 0.0
	Audio.voice(speaker)

func _options(opts: Array) -> void:
	for c in list.get_children(): # the pressed button is still emitting, so it cannot be freed yet
		list.remove_child(c); c.queue_free()
	for o in opts:
		var b := Look.button(Story.say(o[0]), o[1])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(760, 44)
		list.add_child(b)
	if not Settings.touch_ui: list.get_child(0).grab_focus()
	reset_size.call_deferred()

func close() -> void:
	visible = false
	closed.emit()

func _process(dt: float) -> void:
	if not visible: return
	_full += dt * 62.0
	text.visible_characters = -1 if _full > text.text.length() else int(_full)
	size.y = 0

func _unhandled_key_input(e: InputEvent) -> void:
	if visible and e.is_pressed() and e is InputEventKey and e.keycode >= KEY_1 and e.keycode <= KEY_9:
		var i: int = e.keycode - KEY_1
		if i < list.get_child_count(): list.get_child(i).pressed.emit()
