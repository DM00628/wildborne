extends Node
## Runs every mind, the shared larder and small unscripted events.
## Bodies in the world read `mind.action`; they never decide anything themselves.
var minds := {}
var larder := 6.0
var chronicle: Array = [] # short lines about what happened without the player
var player_near := {}
var lines := {}
var _accum := 0.0
var _turn := 0

func _ready() -> void:
	reset()
	Bus.hour_passed.connect(_on_hour)

func reset() -> void:
	minds = {}
	larder = 6.0
	chronicle = []
	player_near = {}
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/characters.json"))
	for c in d.characters: minds[c.id] = NpcMind.new().setup(c)
	lines = d.lines

func _process(dt: float) -> void:
	if not Game.clock_running: return
	_accum += dt
	if _accum < 0.25: return
	step(_accum / Game.HOUR_SECONDS)
	_accum = 0.0

## One slice of simulated time. Needs change for everyone; one mind per step reconsiders its plan.
func step(h: float) -> void:
	var ids := present_ids()
	for id in ids:
		var m: NpcMind = minds[id]
		m.tick(h, m.action == "sleep")
		_perform(m, h)
	if ids.is_empty(): return
	_turn = (_turn + 1) % ids.size()
	think(ids[_turn])

func present_ids() -> Array:
	return minds.keys().filter(func(k): return minds[k].present)

func context(id: String) -> Dictionary:
	var awake := 0
	for o in present_ids():
		if o != id and minds[o].action != "sleep" and minds[o].faction == minds[id].faction: awake += 1
	return {"hour": Game.hour, "weather": Game.weather, "larder": larder, "awake_others": awake, "player_near": player_near.get(id, false)}

func think(id: String) -> void:
	var m: NpcMind = minds[id]
	var before := m.action
	m.choose(context(id))
	if m.action == "socialize" and (before != "socialize" or m.partner == ""):
		m.partner = _pick_partner(m)
		if m.partner == "": m.action = "wander"
	elif m.action != "socialize": m.partner = ""

func _pick_partner(m: NpcMind) -> String:
	var best := ""
	var s := -999.0
	for o in present_ids():
		if o == m.id or minds[o].action == "sleep": continue
		if minds[o].faction != m.faction and not Game.flags.has("vesper_sheltered"): continue
		var v: float = float(m.bond(o).fond) + randf() * 40.0
		if v > s: s = v; best = o
	return best

func _perform(m: NpcMind, h: float) -> void:
	match m.action:
		"eat":
			if larder >= 1.0 and m.action_age > 0.25:
				larder -= 1.0
				m.needs.hunger = maxf(0.0, m.needs.hunger - 0.7)
				m.action_age = 2.0
		"work", "patrol":
			m.needs.duty = maxf(0.0, m.needs.duty - 0.35 * h)
			_goal(m, h * 0.035)
		"hunt":
			m.needs.duty = maxf(0.0, m.needs.duty - 0.25 * h)
			if m.action_age > 1.3:
				m.action_age = 0.0
				if randf() < 0.35 + m.traits.bold * 0.35:
					larder = minf(20.0, larder + 1.0)
					Bus.story_event.emit("npc_hunt")
				_goal(m, 0.05)
		"socialize":
			m.needs.social = maxf(0.0, m.needs.social - 0.4 * h)
			if m.action_age > 0.6 and minds.has(m.partner):
				_converse(m, minds[m.partner])
				m.action_age = 0.0
				m.needs.social = maxf(0.0, m.needs.social - 0.35)

func _converse(a: NpcMind, b: NpcMind) -> void:
	# Alike temperaments warm to one another; opposed ones chafe.
	var gap: float = absf(a.traits.warmth - b.traits.warmth) + absf(a.traits.duty - b.traits.duty)
	var warmth := (0.75 - gap) * 4.0 + randf_range(-2.0, 2.0) + float(a.bond(b.id).fond) * 0.02
	a.shift(b.id, warmth * 0.5, warmth)
	b.shift(a.id, warmth * 0.5, warmth)
	b.needs.social = maxf(0.0, b.needs.social - 0.2)
	var told := a.gossip_to(b, Game.day)
	var text := ""
	if not told.is_empty() and lines.gossip.has(told.kind):
		text = str(lines.gossip[told.kind]).replace("{about}", _name_of(told.about))
	elif warmth < -1.0: text = _pick(lines.quarrel)
	elif larder < 2.0: text = _pick(lines.hungry_talk)
	else: text = _pick(lines.chatter)
	Bus.npc_said.emit(a.id, text)
	if warmth < -2.6: log_event("%s and %s quarrelled." % [a.display, b.display])

func _goal(m: NpcMind, by: float) -> void:
	if m.goal_reached or m.goal == "": return
	m.goal_progress = minf(1.0, m.goal_progress + by)
	if m.goal_progress >= 1.0:
		m.goal_reached = true
		log_event(m.goal_done)
		Bus.toast.emit(m.goal_done, "world")
		for o in present_ids():
			if o != m.id: minds[o].remember("goal_reached", m.id, 6.0, Game.day)

func _on_hour(h: int) -> void:
	if not Game.clock_running: return
	if larder < 1.0 and not Game.flags.get("shortage", false):
		Game.flags["shortage"] = true
		log_event("The larder ran empty.")
		if Game.flags.get("met_oriel", false): Bus.toast.emit("Briarwatch's larder has run empty. Tempers are short.", "world")
	elif larder >= 5.0 and Game.flags.get("shortage", false):
		Game.flags["shortage"] = false
		log_event("The larder is filling again.")
	if h == 6:
		for id in minds: # feelings settle a little each dawn
			for o in minds[id].bonds: minds[id].bonds[o].fond = float(minds[id].bonds[o].fond) * 0.985

func log_event(text: String) -> void:
	chronicle.push_front("Day %d. %s" % [Game.day, text])
	if chronicle.size() > 14: chronicle.pop_back()

func witness(kind: String, value: float, ids: Array) -> void:
	for id in ids:
		if minds.has(id): minds[id].remember(kind, "player", value, Game.day)

func _name_of(id: String) -> String:
	return "the newcomer" if id == "player" else (minds[id].display if minds.has(id) else id)

func _pick(a: Array) -> String: return a[randi() % a.size()]

func mood_word(id: String) -> String:
	var t: float = minds[id].trust("player")
	return "Hostile" if t < -30 else ("Wary" if t < 0 else ("Reserved" if t < 15 else ("Friendly" if t < 40 else ("Trusting" if t < 70 else "Devoted"))))

## Builds an unscripted reply out of memory, trust, needs, weather and hour.
func small_talk(id: String) -> String:
	var m: NpcMind = minds[id]
	var voice: Dictionary = lines.voices[id]
	var out: Array = []
	var t := m.trust("player")
	out.append(_pick(voice.warm if t >= 25 else (voice.cold if t < 0 else voice.plain)))
	var mem := m.strongest("player", Game.day)
	if not mem.is_empty() and lines.recall.has(mem.kind) and randf() < 0.85:
		var line := str(lines.recall[mem.kind])
		if mem.heard_from != "": line = "%s told me something. %s" % [_name_of(mem.heard_from), line]
		out.append(line)
	elif larder < 2.0 and m.faction == "briarwatch": out.append(_pick(lines.hungry_talk))
	elif Game.weather == "rain": out.append(voice.rain)
	elif Game.is_night(): out.append(voice.night)
	elif m.goal_reached: out.append(voice.after)
	else: out.append(voice.goal)
	m.last_talk_day = Game.day
	return " ".join(out)

func to_dict() -> Dictionary:
	var d := {}
	for id in minds: d[id] = minds[id].to_dict()
	return {"minds": d, "larder": larder, "chronicle": chronicle}

func from_dict(d: Dictionary) -> void:
	reset()
	var ms: Variant = d.get("minds")
	if ms is Dictionary:
		for id in minds:
			if ms.get(id) is Dictionary: minds[id].from_dict(ms[id])
	if d.get("larder") is float: larder = clampf(d.larder, 0.0, 20.0)
	if d.get("chronicle") is Array:
		for c in d.chronicle.slice(0, 14):
			if c is String: chronicle.append(c.left(160))
