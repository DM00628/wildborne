extends Node
## Logic tests that need no graphics. Run: scripts/test.sh
var failed := 0
var passed := 0

func check(ok: bool, what: String) -> void:
	if ok: passed += 1
	else: failed += 1; printerr("FAIL  ", what)

func _ready() -> void:
	Saves.use_slot("unit_test")
	for m in get_method_list():
		if m.name.begins_with("test_"):
			Game.reset(); Sim.reset(); Game.clock_running = false
			call(m.name)
	Saves.erase()
	print("UNIT %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed else 0)

func test_licences_ship() -> void:
	var t := Menus.licences()
	check("Permission is hereby granted" in t and "FreeType" in t, "engine licence text is missing from the credits")

func test_story_graph() -> void:
	var reached := {}
	var queue := ["vow"]
	for npc in Story.openings:
		check(Sim.minds.has(npc), "opening for unknown character " + npc)
		for o in Story.openings[npc]:
			check(Story.nodes.has(o.node), "missing opening node " + o.node)
			Story.met(o.if); queue.append(o.node)
	while queue:
		var id: String = queue.pop_back()
		if reached.has(id): continue
		reached[id] = true
		var n: Dictionary = Story.nodes[id]
		check(n.who == "stone" or Sim.minds.has(n.who), "unknown speaker in " + id)
		check(not (n.has("do") and n.has("choices")), id + " has effects that would be skipped by its choices")
		check(not (n.has("next") and n.has("choices")), id + " has both next and choices")
		var unconditional := not n.has("choices")
		for c in n.get("choices", [n]):
			if not c.has("if"): unconditional = true
			else: Story.met(c.if)
			if c.has("next"):
				check(Story.nodes.has(c.next), "%s leads to missing %s" % [id, c.next])
				queue.append(c.next)
			for e in c.get("do", []):
				var p: PackedStringArray = str(e).split(":")
				if p[0] == "stage": check(Story.stages.has(p[1]), "unknown stage in " + id)
				if p[0] in ["trust", "memory", "present"]: check(Sim.minds.has(p[1]), "unknown character in " + str(e))
				if p[0] == "memory": check(Sim.lines.recall.has(p[2]) and Sim.lines.gossip.has(p[2]), "no lines for memory " + p[2])
				if p[0] in ["take", "give"]: check(Game.ITEMS.has(p[1]), "unknown item in " + str(e))
				if p[0] == "xp": check(p[1] in Game.SKILLS, "unknown skill in " + str(e))
		if id != "oriel_answer": check(unconditional, id + " could leave the player with no choice")
	for id in Story.nodes: check(reached.has(id), "unreachable dialogue node " + id)
	for s in Story.stages: check(Story.stages[s].has_all(["title", "text", "target"]), "incomplete stage " + s)

func test_answer_always_has_a_choice() -> void:
	for plan in ["plan_truth", "plan_secret"]:
		Game.flags = {plan: true}
		check(Story.choices("oriel_answer").size() > 0, "Oriel can be answered after " + plan)

func test_memory_and_gossip() -> void:
	var t: NpcMind = Sim.minds.tamsin; var o: NpcMind = Sim.minds.oriel; var c: NpcMind = Sim.minds.corrow
	var before := t.trust("player")
	t.remember("brought_herbs", "player", 12, 1)
	check(t.trust("player") > before, "a good deed raises trust")
	var co := o.trust("player")
	check(t.gossip_to(o, 1).get("kind") == "brought_herbs", "vivid memories are shared")
	check(o.trust("player") > co and o.trust("player") - co < 12, "hearsay matters less than witnessing")
	check(o.memories[-1].heard_from == "tamsin", "listeners remember the source")
	check(t.gossip_to(o, 1).is_empty(), "nobody repeats old news")
	for i in 60: c.remember("kind_%d" % i, "player", 1 if i else 30, 1)
	check(c.memories.size() <= NpcMind.MAX_MEMORIES, "memory is bounded")
	check(c.knows("kind_0", "player"), "important memories outlive trivial ones")

func test_utility_choices() -> void:
	var m: NpcMind = Sim.minds.corrow
	var ctx := {"hour": 23.0, "weather": "clear", "larder": 6.0, "awake_others": 0, "player_near": false}
	m.needs.rest = .8; check(m.choose(ctx) == "sleep", "tired cats sleep at night")
	ctx.hour = 11.0; m.needs.rest = 0.0; m.needs.hunger = 1.0; m.action_age = 9
	check(m.choose(ctx) == "eat", "hungry cats eat, got " + m.action)
	ctx.larder = 0.0; m.action_age = 9
	check(m.choose(ctx) == "hunt", "an empty larder sends the hunter out, got " + m.action)
	var p: NpcMind = Sim.minds.pip
	ctx.larder = 9.0; ctx.weather = "rain"; p.needs.hunger = 0.0; p.needs.social = 0.0; p.needs.duty = 0.0
	check(p.choose(ctx) == "shelter", "a kit hides from rain, got " + p.action)

func test_world_runs_without_player() -> void:
	seed(4)
	var seen := {}
	var empty := 0
	for d in 6 * 24 * 10:
		Game.hour = fmod(Game.hour + .1, 24.0)
		if Game.hour < .1: Game.day += 1
		Sim.step(.1)
		if Sim.larder < 1.0: empty += 1
		for id in Sim.present_ids(): seen[Sim.minds[id].action] = true
	check(seen.size() >= 6, "characters vary their lives: %s" % [seen.keys()])
	check(empty < 1440 * .35, "shortages happen but do not last: empty %d%% of the time" % (empty / 14.4))
	print("  60 days: larder %.1f, empty %d%%, actions %s" % [Sim.larder, empty / 14.4, seen.keys()])
	for id in Sim.present_ids(): check(Sim.minds[id].needs.hunger < .98, id + " does not starve")
	check(Sim.chronicle.size() > 0, "things happen without the player")

func test_save_round_trip() -> void:
	Game.profile.name = "Bracken"; Game.day = 5; Game.hour = 13.25; Game.stage = "decide"; Game.flags["met_oriel"] = true
	Game.items.sunwort = 4; Game.stones = ["oak"]; Game.position = Vector3(10, 4, -20); Game.skills.hunting = 95.0
	Sim.minds.pip.remember("was_kind", "player", 9, 5); Sim.larder = 3.0; Sim.minds.vesper.present = true
	var trust: float = Sim.minds.pip.trust("player")
	Game.clock_running = true
	check(Saves.save(), "save succeeds")
	Game.clock_running = false; Game.reset(); Sim.reset()
	check(Saves.load_game(), "load succeeds")
	check(Game.profile.name == "Bracken" and Game.day == 5 and is_equal_approx(Game.hour, 13.25) and Game.stage == "decide", "core state survives")
	check(Game.items.sunwort == 4 and Game.stones == ["oak"] and Game.flags.met_oriel == true and Game.level("hunting") == 3, "progress survives")
	check(is_equal_approx(Sim.minds.pip.trust("player"), trust) and Sim.minds.pip.knows("was_kind", "player"), "relationships survive")
	check(Sim.minds.vesper.present and Sim.larder == 3.0, "world state survives")

func test_hostile_saves() -> void:
	for bad in ["", "{", "[]", "null", '{"version":1}', '{"version":99,"game":{}}']:
		var f := FileAccess.open(Saves.PATH, FileAccess.WRITE); f.store_string(bad); f.close()
		check(not Saves.load_game(), "rejects malformed save: " + bad)
	var evil := {"version": 1, "game": {"health": 1e30, "hour": "noon", "items": {"prey": 9999, "x": 3}, "stage": "nope", "position": [1e9, "a", null], "profile": {"name": "x".repeat(500), "base": "red;", "pattern": 77}, "flags": {"a": {"b": 1}}, "skills": [1]}, "sim": {"minds": {"pip": {"memories": [1, {"kind": 1}], "bonds": 5, "needs": {"hunger": "x"}}}, "larder": -4.0}}
	var f := FileAccess.open(Saves.PATH, FileAccess.WRITE); f.store_string(JSON.stringify(evil)); f.close()
	check(Saves.load_game(), "loads a damaged but parseable save")
	check(Game.health <= 100 and Game.items.prey <= 3 and Game.profile.name.length() <= 24 and Game.profile.pattern <= 4 and Game.stage == "free" and Sim.larder >= 0, "clamps everything it loads")

func test_backup() -> void:
	Game.clock_running = true; Game.day = 2; Saves.save(); Game.day = 3; Saves.save(); Game.clock_running = false
	var f := FileAccess.open(Saves.PATH, FileAccess.WRITE); f.store_string("{broken"); f.close()
	check(Saves.load_game() and Game.day == 2, "falls back to the previous save")

func test_needs() -> void:
	Game.advance(5.0)
	check(Game.food < 70 and Game.water < 45, "needs fall with time")
	Game.food = 0; Game.water = 0; Game.health = 50
	for i in 200: Game.advance(.5)
	check(Game.health >= 12, "neglect weakens but never kills")
	check(not Game.eat(), "cannot eat nothing")
	Game.add_item("prey", 1); check(Game.eat() and Game.food > 30, "eating helps")
	check(Game.add_item("prey", 99) == 3, "carrying is limited")

func test_terrain() -> void:
	var t := Terrain.new()
	for s in World.SUNWORT: check(t.height(s[0], s[1]) > .4, "sunwort grows on land at %s: %.1f" % [s, t.height(s[0], s[1])])
	for s in World.STONES: check(t.height(s[1], s[2]) > .2 and t.height(s[1], s[2]) < 25, "stone %s reachable: %.1f" % [s[0], t.height(s[1], s[2])])
	for d in World.DENS: check(absf(t.height(d[1], d[2]) - 3.4) < 1.6, "den %s sits level: %.1f" % [d[0], t.height(d[1], d[2])])
	for z in range(-100, 130, 5): check(t.height(Terrain.river_x(z), z) < -.8, "river runs unbroken at z %d" % z)

func test_paths_are_walkable() -> void:
	var t := Terrain.new()
	for line in Terrain.PATHS:
		for i in line.size() - 1:
			var n := int(line[i].distance_to(line[i + 1]) / 1.5)
			for k in n:
				var a: Vector2 = line[i].lerp(line[i + 1], float(k) / n)
				check(t.normal(a.x, a.y).y > cos(deg_to_rad(44)), "path too steep at %s" % a)
				check(t.height(a.x, a.y) > .2, "path under water at %s" % a)
