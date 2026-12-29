extends Node
## Data-driven quest and dialogue logic. Conditions and effects are short strings in data/story.json.
var stages := {}
var nodes := {}
var openings := {}

func _ready() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/story.json"))
	stages = d.stages; nodes = d.nodes; openings = d.openings
	Bus.story_event.connect(_on_event)

func current() -> Dictionary: return stages.get(Game.stage, stages.free)

func _on_event(kind: String) -> void:
	var s := current()
	if s.get("on", "") == kind: set_stage(s.next)

func set_stage(id: String) -> void:
	if not stages.has(id):
		push_error("Unknown story stage " + id)
		return
	Game.stage = id
	run(stages[id].get("enter", []))
	Bus.objective_changed.emit()
	Saves.soon()

## First opening whose conditions hold, or "" when the character should improvise.
func opening(npc: String) -> String:
	for o in openings.get(npc, []):
		if met(o.get("if", [])): return o.node
	return ""

func met(conds: Array) -> bool:
	for c in conds:
		if not test(str(c)): return false
	return true

func test(c: String) -> bool:
	if c.begins_with("!"): return not test(c.substr(1))
	var p := c.split(":")
	match p[0]:
		"stage": return Game.stage in p[1].split("|")
		"flag": return bool(Game.flags.get(p[1], false))
		"trust": return Sim.minds[p[1]].trust("player") >= float(p[2])
		"item": return int(Game.items.get(p[1], 0)) >= int(p[2])
		"count": return float(Game.flags.get(p[1], 0)) >= float(p[2])
		"skill": return Game.level(p[1]) >= int(p[2])
		"trait": return Game.profile.trait == p[1]
		"rep": return float(Game.rep[p[1]]) >= float(p[2])
		"ally": return Game.allegiance == p[1]
		"night": return Game.is_night()
	push_error("Unknown condition " + c)
	return false

func run(effects: Array) -> void:
	for e in effects:
		var p := str(e).split(":", true, 1 if str(e).begins_with("toast") or str(e).begins_with("log") else 0)
		match p[0]:
			"stage": set_stage(p[1])
			"flag": Game.flags[p[1]] = true
			"trust": Sim.minds[p[1]].shift("player", float(p[2]), float(p[2]) * 0.6)
			"memory": Sim.minds[p[1]].remember(p[2], "player", float(p[3]), Game.day)
			"rep": Game.add_rep(p[1], float(p[2]))
			"give": Game.add_item(p[1], int(p[2]))
			"take": Game.add_item(p[1], -int(p[2]))
			"xp": Game.gain_xp(p[1], float(p[2]))
			"present": Sim.minds[p[1]].present = p[2] == "1"
			"faction": Sim.minds[p[1]].faction = p[2]
			"larder": Sim.larder = clampf(Sim.larder + float(p[1]), 0.0, 20.0)
			"bond": 
				Sim.minds[p[1]].shift(p[2], float(p[3]), float(p[3]))
				Sim.minds[p[2]].shift(p[1], float(p[3]), float(p[3]))
			"ally":
				Game.allegiance = p[1]
				Bus.allegiance_changed.emit()
			"event": Bus.story_event.emit(p[1])
			"toast": Bus.toast.emit(p[1], "story")
			"log": Sim.log_event(p[1])
			_: push_error("Unknown effect " + str(e))

func choices(node_id: String) -> Array:
	return nodes[node_id].get("choices", []).filter(func(c): return met(c.get("if", [])))

func say(text: String) -> String:
	return text.replace("{name}", Game.profile.name)
