extends Node
## Everything about the player and the clock that must survive a reload.
const SKILLS := ["hunting", "exploration", "combat", "healing", "leadership"]
const FACTIONS := ["briarwatch", "stoneward", "reedhaven", "duskveil"]
const ITEMS := {"prey": "Fresh prey", "fish": "River trout", "sunwort": "Sunwort", "feather": "Bright feather"}
const CARRY := {"prey": 3, "fish": 3, "sunwort": 9, "feather": 9}
const HOUR_SECONDS := 30.0 # one in-game day lasts twelve real minutes

var profile := {}
var health := 100.0
var food := 70.0
var water := 45.0
var energy := 85.0
var warmth := 80.0
var stamina := 100.0
var skills := {}
var rep := {}
var items := {}
var flags := {}
var stage := "wake"
var day := 1
var hour := 6.6
var weather := "clear"
var weather_hours := 8.0
var discovered: Array = []
var stones: Array = []
var allegiance := "wanderer"
var injury := 0.0 # hours left on a sprain
var position := Vector3.ZERO
var playtime := 0.0
var clock_running := false
var sheltered := false
var in_water := false
var exerting := false

func _init() -> void:
	reset()

func default_profile() -> Dictionary:
	return {"name": "Fen", "base": "#8a6a4c", "second": "#33251c", "eye": "#b9c84a", "pattern": 1,
		"build": 0.5, "legs": 0.5, "tail": 0.5, "ears": 0.5, "muzzle": 0.5, "pale": 0.8, "trait": "gentle"}

func reset() -> void:
	profile = default_profile()
	health = 100.0; food = 70.0; water = 45.0; energy = 85.0; warmth = 80.0; stamina = 100.0
	skills = {}; rep = {}; items = {}
	for s in SKILLS: skills[s] = 0.0
	for f in FACTIONS: rep[f] = 0.0
	for i in ITEMS: items[i] = 0
	flags = {}
	stage = "wake"
	day = 1; hour = 6.6; weather = "clear"; weather_hours = 8.0
	discovered = []; stones = []
	allegiance = "wanderer"; injury = 0.0; playtime = 0.0
	position = Vector3.ZERO

func level(skill: String) -> int:
	# 0, 30, 90, 180, 300 ... each level costs 30 more than the last.
	return int(floor((-1.0 + sqrt(1.0 + 8.0 * float(skills.get(skill, 0.0)) / 30.0)) / 2.0)) + 1

func gain_xp(skill: String, amount: float) -> void:
	if not skills.has(skill): return
	if profile.get("trait", "") == {"hunting": "bold", "exploration": "curious", "healing": "gentle", "leadership": "steady", "combat": "bold"}.get(skill, ""):
		amount *= 1.25
	var before := level(skill)
	skills[skill] = float(skills[skill]) + amount
	if level(skill) > before:
		Bus.toast.emit("%s is now level %d" % [skill.capitalize(), level(skill)], "skill")

func add_item(id: String, n: int) -> int:
	if not items.has(id): return 0
	var room: int = int(CARRY[id]) - int(items[id])
	var add := clampi(n, -int(items[id]), room)
	items[id] = int(items[id]) + add
	Bus.inventory_changed.emit()
	return add

func add_rep(f: String, amount: float) -> void:
	if rep.has(f): rep[f] = clampf(float(rep[f]) + amount, -100.0, 100.0)

func is_night() -> bool:
	return hour >= 20.5 or hour < 5.5

func autumn_amount() -> float:
	# A year is sixteen days: green, turning, gold, returning.
	return clampf(sin((float(day - 1) + hour / 24.0) / 16.0 * TAU - 0.9) * 1.4 - 0.2, 0.0, 1.0)

func season_name() -> String:
	var p := fposmod(float(day - 1), 16.0)
	return "Greening" if p < 4 else ("High Sun" if p < 6 else ("Turning" if p < 12 else "Quiet Season"))

func eat(kind := "") -> bool:
	if kind == "": kind = "prey" if int(items.prey) > 0 else "fish"
	if int(items.get(kind, 0)) <= 0:
		Bus.toast.emit("You have nothing to eat. Stalk some prey, or try the river.", "info")
		return false
	add_item(kind, -1)
	food = minf(100.0, food + 38.0)
	health = minf(100.0, health + 6.0)
	Bus.needs_changed.emit()
	Bus.story_event.emit("ate")
	return true

func hurt(amount: float) -> void:
	health = maxf(0.0, health - amount)
	Bus.player_hurt.emit()
	Bus.needs_changed.emit()
	if health <= 0.0: Bus.player_fainted.emit()

func _process(dt: float) -> void:
	if not clock_running: return
	playtime += dt
	advance(dt / HOUR_SECONDS)

## Advances the clock and the body. `resting` is used when time is skipped by sleeping.
func advance(h: float, resting := false) -> void:
	var before := int(hour)
	hour += h
	if hour >= 24.0:
		hour -= 24.0
		day += 1
	var rate := 0.45 if resting else (1.25 if exerting else 1.0)
	food = maxf(0.0, food - 3.0 * h * rate)
	water = maxf(0.0, water - 3.8 * h * rate)
	energy = minf(100.0, energy + 13.0 * h) if resting else maxf(0.0, energy - 2.6 * h * rate)
	var chill := 0.0
	if weather == "rain" and not sheltered: chill += 16.0
	if is_night() and not sheltered: chill += 5.0
	if in_water: chill += 45.0
	warmth = clampf(warmth + (14.0 if chill == 0.0 else -chill) * h, 0.0, 100.0)
	if not resting and (food <= 0.0 or water <= 0.0 or warmth <= 0.0):
		health = maxf(12.0, health - 6.0 * h) # hardship weakens you but never kills
	elif food > 25.0 and water > 25.0:
		health = minf(100.0, health + (9.0 if resting else 3.0) * h)
	injury = maxf(0.0, injury - h * (2.0 if resting else 1.0))
	weather_hours -= h
	if weather_hours <= 0.0: roll_weather()
	if int(hour) != before: Bus.hour_passed.emit(int(hour))
	Bus.needs_changed.emit()

func roll_weather() -> void:
	var r := randf()
	weather = "clear" if r < 0.48 else ("mist" if r < 0.66 else ("cloud" if r < 0.8 else "rain"))
	weather_hours = randf_range(3.0, 7.0)
	Bus.weather_changed.emit(weather)

func to_dict() -> Dictionary:
	return {"profile": profile, "health": health, "food": food, "water": water, "energy": energy, "warmth": warmth,
		"skills": skills, "rep": rep, "items": items, "flags": flags, "stage": stage, "day": day, "hour": hour,
		"weather": weather, "weather_hours": weather_hours, "discovered": discovered, "stones": stones, "allegiance": allegiance,
		"injury": injury, "playtime": playtime, "position": [position.x, position.y, position.z]}

## Loads untrusted JSON. Anything missing or malformed falls back to a safe default.
func from_dict(d: Dictionary) -> void:
	reset()
	var p: Variant = d.get("profile", {})
	if p is Dictionary:
		for k in profile:
			var v: Variant = p.get(k)
			if profile[k] is String and v is String: profile[k] = v.left(24)
			elif not (profile[k] is String) and (v is float or v is int): profile[k] = clampf(float(v), 0.0, 1.0) if k != "pattern" else clampi(int(v), 0, 4)
	for k in ["base", "second", "eye"]:
		if not Color.html_is_valid(profile[k]): profile[k] = default_profile()[k]
	health = _n(d, "health", 100, 1, 100); food = _n(d, "food", 70, 0, 100); water = _n(d, "water", 60, 0, 100)
	energy = _n(d, "energy", 80, 0, 100); warmth = _n(d, "warmth", 80, 0, 100)
	day = int(_n(d, "day", 1, 1, 99999)); hour = _n(d, "hour", 7, 0, 23.99)
	injury = _n(d, "injury", 0, 0, 48); playtime = _n(d, "playtime", 0, 0, 1e9)
	weather_hours = _n(d, "weather_hours", 5, 0, 24)
	_merge_numbers(skills, d.get("skills"), 0.0, 1e6)
	_merge_numbers(rep, d.get("rep"), -100.0, 100.0)
	var it: Variant = d.get("items")
	if it is Dictionary:
		for k in items:
			if it.get(k) is float or it.get(k) is int: items[k] = clampi(int(it[k]), 0, int(CARRY[k]))
	var fl: Variant = d.get("flags")
	if fl is Dictionary:
		for k in fl:
			if fl[k] is bool or fl[k] is float or fl[k] is int: flags[str(k)] = fl[k]
	if d.get("weather") in ["clear", "mist", "cloud", "rain"]: weather = d.weather
	if d.get("stage") is String: stage = d.stage
	if d.get("allegiance") in ["wanderer", "briarwatch", "duskveil"]: allegiance = d.allegiance
	for key in ["discovered", "stones"]:
		if d.get(key) is Array:
			for v in d[key]:
				if v is String and not get(key).has(v): get(key).append(v)
	var q: Variant = d.get("position")
	if q is Array and q.size() == 3: position = Vector3(clampf(num(q[0]), -150, 150), clampf(num(q[1]), -5, 60), clampf(num(q[2]), -150, 150))

## Reads a number out of untrusted data.
func num(v: Variant, fallback := 0.0) -> float:
	return float(v) if (v is float or v is int) and is_finite(float(v)) else fallback

func _n(d: Dictionary, k: String, f: float, lo: float, hi: float) -> float:
	var v: Variant = d.get(k, f)
	return clampf(float(v), lo, hi) if (v is float or v is int) and is_finite(float(v)) else f

func _merge_numbers(into: Dictionary, from: Variant, lo: float, hi: float) -> void:
	if from is Dictionary:
		for k in into:
			if from.get(k) is float or from.get(k) is int: into[k] = clampf(float(from[k]), lo, hi)
