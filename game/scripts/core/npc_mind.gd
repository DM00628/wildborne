class_name NpcMind
extends RefCounted
## One character's inner life: traits, needs, relationships, memories and choices.
## Pure data and logic with no scene access, so it can be tested and saved on its own.
const MAX_MEMORIES := 24
const NEEDS := ["hunger", "rest", "social", "duty"]
const ACTIONS := ["sleep", "eat", "work", "hunt", "patrol", "socialize", "shelter", "wander", "approach_player"]

var id := ""
var display := ""
var role := ""
var faction := "briarwatch"
var traits := {"warmth": 0.5, "bold": 0.5, "curious": 0.5, "duty": 0.5}
var needs := {"hunger": 0.2, "rest": 0.1, "social": 0.3, "duty": 0.3}
var bonds := {} # other id -> {"trust": -100..100, "fond": -100..100}
var memories: Array = [] # {kind, about, value, day, heard_from}
var goal := ""
var goal_done := ""
var goal_progress := 0.0
var goal_reached := false
var action := "wander"
var action_age := 0.0
var partner := ""
var present := true
var last_talk_day := -1

func setup(d: Dictionary) -> NpcMind:
	id = d.id; display = d.name; role = d.role; faction = d.get("faction", "briarwatch")
	for k in traits: traits[k] = float(d.traits.get(k, 0.5))
	goal = d.get("goal", ""); goal_done = d.get("goal_done", "")
	present = d.get("present", true)
	for k in d.get("bonds", {}): bonds[k] = {"trust": float(d.bonds[k][0]), "fond": float(d.bonds[k][1])}
	return self

func bond(other: String) -> Dictionary:
	if not bonds.has(other): bonds[other] = {"trust": 0.0, "fond": 0.0}
	return bonds[other]

func trust(other: String) -> float: return float(bond(other).trust)

func shift(other: String, trust_by: float, fond_by := 0.0) -> void:
	var b := bond(other)
	b.trust = clampf(float(b.trust) + trust_by, -100.0, 100.0)
	b.fond = clampf(float(b.fond) + fond_by, -100.0, 100.0)

## Records an event and lets it change how this character feels.
func remember(kind: String, about: String, value: float, day: int, heard_from := "") -> void:
	for m in memories:
		if m.kind == kind and m.about == about and int(m.day) == day:
			m.value = clampf(float(m.value) + value * 0.5, -40.0, 40.0)
			shift(about, value * 0.5, value * 0.25)
			return
	memories.append({"kind": kind, "about": about, "value": value, "day": day, "heard_from": heard_from})
	shift(about, value, value * 0.5)
	if memories.size() > MAX_MEMORIES:
		# Forget whatever matters least now, not simply whatever is oldest.
		var worst := 0
		for i in memories.size():
			if salience(memories[i], day) < salience(memories[worst], day): worst = i
		memories.remove_at(worst)

func salience(m: Dictionary, day: int) -> float:
	return absf(float(m.value)) * pow(0.86, float(maxi(0, day - int(m.day)))) * (0.6 if m.heard_from != "" else 1.0)

func strongest(about: String, day: int) -> Dictionary:
	var best := {}
	var s := 0.0
	for m in memories:
		if m.about == about and salience(m, day) > s:
			s = salience(m, day); best = m
	return best

func knows(kind: String, about: String) -> bool:
	for m in memories:
		if m.kind == kind and m.about == about: return true
	return false

## Shares the most vivid thing this character knows. Listeners weigh it by how far they trust the teller.
func gossip_to(other: NpcMind, day: int) -> Dictionary:
	var pick := {}
	var s := 1.5
	for m in memories:
		if m.about == other.id or m.heard_from == other.id or other.knows(m.kind, m.about): continue
		var v := salience(m, day)
		if v > s: s = v; pick = m
	if pick.is_empty(): return {}
	var weight := clampf(0.35 + other.trust(id) / 200.0, 0.05, 0.75)
	other.remember(pick.kind, pick.about, float(pick.value) * weight, day, id)
	return pick

func tick(h: float, asleep: bool) -> void:
	needs.hunger = clampf(needs.hunger + (0.012 if asleep else 0.032) * h, 0.0, 1.0)
	needs.rest = clampf(needs.rest + (-0.14 if asleep else 0.055) * h, 0.0, 1.0)
	needs.social = clampf(needs.social + (0.0 if asleep else 0.05 + 0.05 * traits.warmth) * h, 0.0, 1.0)
	needs.duty = clampf(needs.duty + (0.0 if asleep else 0.07 + 0.08 * traits.duty) * h, 0.0, 1.0)
	action_age += h

## Utility AI: every option gets a score from needs, personality and circumstances.
func scores(ctx: Dictionary) -> Dictionary:
	var hour: float = ctx.hour
	var late: bool = hour >= 21.0 or hour < 5.5
	if role == "wanderer": late = hour >= 9.0 and hour < 16.0 # Duskveil keep night hours
	var stock: float = ctx.larder
	var s := {}
	s.sleep = needs.rest * 0.9 + (0.75 if late else -0.25)
	s.eat = needs.hunger * needs.hunger * 1.5 if stock >= 1.0 else -1.0
	s.work = needs.duty * (0.55 + 0.5 * traits.duty)
	s.patrol = (needs.duty * 0.7 + traits.bold * 0.25) if role in ["hunter", "warden"] else -1.0
	s.hunt = -1.0
	if role in ["hunter", "young", "wanderer"]:
		s.hunt = 0.2 + traits.bold * 0.25 + clampf((9.0 - stock) / 9.0, 0.0, 1.0) * 0.75
		if role == "young": s.hunt *= 0.55
	s.socialize = needs.social * (0.5 + 0.6 * traits.warmth) if ctx.awake_others > 0 else -1.0
	s.shelter = 0.95 - traits.bold * 0.4 if ctx.weather == "rain" else -1.0
	s.wander = 0.16 + traits.curious * 0.28
	s.approach_player = -1.0
	if ctx.player_near and trust("player") > 5.0:
		s.approach_player = 0.2 + traits.curious * 0.35 + trust("player") * 0.004
	if late and role != "wanderer":
		for k in ["hunt", "patrol", "work", "wander", "socialize"]: s[k] -= 0.45
	return s

func choose(ctx: Dictionary) -> String:
	var s := scores(ctx)
	if s.has(action): s[action] += 0.14 if action_age < 1.2 else -0.05 # finish what you started
	var best := "wander"
	for k in s:
		if s[k] > s[best]: best = k
	if best != action:
		action = best
		action_age = 0.0
	return action

func to_dict() -> Dictionary:
	return {"needs": needs, "bonds": bonds, "memories": memories, "goal_progress": goal_progress,
		"goal_reached": goal_reached, "present": present, "last_talk_day": last_talk_day}

func from_dict(d: Dictionary) -> void:
	var saved: Variant = d.get("needs")
	for k in NEEDS:
		var v: Variant = saved.get(k) if saved is Dictionary else null
		if v is float: needs[k] = clampf(v, 0.0, 1.0)
	var b: Variant = d.get("bonds")
	if b is Dictionary:
		for k in b:
			if b[k] is Dictionary: bonds[str(k)] = {"trust": clampf(Game.num(b[k].get("trust")), -100, 100), "fond": clampf(Game.num(b[k].get("fond")), -100, 100)}
	memories = []
	var ms: Variant = d.get("memories")
	if ms is Array:
		for m in ms.slice(0, MAX_MEMORIES):
			if m is Dictionary and m.has_all(["kind", "about", "value", "day", "heard_from"]):
				memories.append({"kind": str(m.kind), "about": str(m.about), "value": clampf(Game.num(m.value), -40, 40), "day": int(Game.num(m.day)), "heard_from": str(m.heard_from)})
	goal_progress = clampf(Game.num(d.get("goal_progress")), 0.0, 1.0)
	goal_reached = d.get("goal_reached", false) == true
	present = d.get("present", present) == true
	last_talk_day = int(Game.num(d.get("last_talk_day"), -1.0))
