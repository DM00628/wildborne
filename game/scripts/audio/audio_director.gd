extends Node
## Ambience beds, one-shots and a small generative score. All samples are synthesised by scripts/bake_audio.mjs.
const DIR := "res://assets/audio/"
const LOOPS := ["wind", "river", "falls", "rain", "crickets"]
const CHORDS := { # semitone offsets from C4; the wood is in D dorian by day and A minor by night
	"day": [[2, 9, 14], [-3, 5, 12], [0, 7, 16], [-5, 2, 11]],
	"night": [[-3, 4, 12], [-7, 0, 9], [-10, 2, 7], [-5, -1, 7]],
	"tense": [[2, 5, 9], [1, 5, 10], [2, 5, 9], [-2, 3, 7]]}
const SCALE := {"day": [2, 4, 5, 9, 11, 14, 16, 21], "night": [-3, 0, 2, 4, 7, 9, 12, 16], "tense": [2, 3, 5, 9, 10, 14, 15, 17]}
const MEOWS := {"oriel": ["low_meow", 1.0], "corrow": ["low_meow", .82], "tamsin": ["meow", 1.0], "pip": ["mew_small", 1.15], "vesper": ["mrrp", .9], "stone": ["chime", .7]}
var streams := {}
var beds := {}
var bed_goal := {}
var pool: Array[AudioStreamPlayer] = []
var notes: Array[AudioStreamPlayer] = []
var unlocked := false
var mood := "day"
var music_on := true
var listener_river := 0.0
var listener_falls := 0.0
var _i := 0
var _n := 0
var _beat := 0
var _clock := 0.0
var _bird := 4.0
var _rng := RandomNumberGenerator.new()
var _motif: Array = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in ["Music", "Sfx", "Ambience"]:
		AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	for f in ["wind", "river", "falls", "rain", "crickets", "bird1", "bird2", "bird3", "owl", "squeak", "meow", "mew_small", "mrrp", "low_meow", "hurt", "yelp", "growl", "purr",
		"step", "jump", "land", "whoosh", "catch", "eat", "drink", "splash", "pick", "scent", "tick", "chime", "good", "harp", "pad", "flute"]:
		streams[f] = load(DIR + f + ".wav")
	for l in LOOPS:
		var s: AudioStreamWAV = streams[l].duplicate()
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(s.get_length() * s.mix_rate)
		var p := _player("Ambience"); p.stream = s; p.volume_db = -60
		beds[l] = p; bed_goal[l] = 0.0
	for k in 10: pool.append(_player("Sfx"))
	for k in 12: notes.append(_player("Music"))
	apply()
	Bus.settings_changed.connect(apply)

func _player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p

func apply() -> void:
	for v in [["Master", Settings.master], ["Music", Settings.music], ["Sfx", Settings.sfx], ["Ambience", Settings.sfx]]:
		var i := AudioServer.get_bus_index(v[0])
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(.0001, v[1])))
		AudioServer.set_bus_mute(i, v[1] < .01)

## Browsers refuse sound until the player acts, so the beds start on the first real input.
func unlock() -> void:
	if unlocked: return
	unlocked = true
	for l in beds: beds[l].play()

func _input(e: InputEvent) -> void:
	if not unlocked and (e is InputEventMouseButton or e is InputEventKey or e is InputEventScreenTouch or e is InputEventJoypadButton) and e.is_pressed(): unlock()

func play(id: String, db := 0.0, pitch := 1.0) -> void:
	if not unlocked: return
	_i = (_i + 1) % pool.size()
	var p := pool[_i]
	p.stream = streams[id]; p.volume_db = db; p.pitch_scale = pitch
	p.play()

func voice(id: String) -> void:
	var m: Array = MEOWS.get(id, ["meow", 1.0])
	play(m[0], -9, float(m[1]) * randf_range(.93, 1.08))

func _note(inst: String, semi: int, db: float) -> void:
	_n = (_n + 1) % notes.size()
	var p := notes[_n]
	p.stream = streams[inst]; p.volume_db = db; p.pitch_scale = pow(2.0, semi / 12.0)
	p.play()

func _process(dt: float) -> void:
	if not unlocked: return
	bed_goal.wind = .5
	bed_goal.rain = .8 if Game.weather == "rain" else 0.0
	bed_goal.crickets = .55 if Game.is_night() and Game.weather != "rain" else 0.0
	bed_goal.river = listener_river; bed_goal.falls = listener_falls
	for l in beds:
		var now := db_to_linear(beds[l].volume_db)
		beds[l].volume_db = linear_to_db(maxf(.001, lerpf(now, bed_goal[l], 1.0 - exp(-dt * 1.2))))
	_bird -= dt
	if _bird < 0:
		_bird = randf_range(2.5, 9.0) * (2.4 if Game.is_night() else 1.0)
		if Game.weather != "rain": play("owl" if Game.is_night() else ["bird1", "bird2", "bird3"].pick_random(), randf_range(-24, -14), randf_range(.88, 1.12))
	if music_on and Settings.music > .01: _score(dt)

## Eight-beat bars. A short motif is remembered and varied so the score has a shape, not just notes.
func _score(dt: float) -> void:
	_clock -= dt
	if _clock > 0: return
	var tense := mood == "tense"
	_clock += .30 if tense else .56
	if _clock < -.5: _clock = 0.0
	var m := mood
	if m == "day" and Game.is_night(): m = "night"
	var bar := int(_beat / 8.0)
	var chord: Array = CHORDS[m][int(bar / 2.0) % 4]
	var b := _beat % 8
	var rest := not tense and (bar % 12) >= 9 # leave room for the forest
	if _beat % 16 == 0 and not rest:
		for s in chord: _note("pad", s - (12 if s == chord[0] else 0), -19.0)
	if not rest:
		if b % 2 == 0 or tense: _note("harp", chord[[0, 1, 2, 1][int(b / 2.0)]] - (0 if tense else 12 * int(b == 0)), -13.0 if b else -10.0)
		elif _rng.randf() < .3: _note("harp", chord[_rng.randi() % 3] + 12, -18.0)
		if bar % 4 == 0 and b == 0 and _rng.randf() < .7:
			_motif = []
			var at := _rng.randi_range(2, 5)
			for k in 4:
				_motif.append(at); at = clampi(at + _rng.randi_range(-2, 2), 0, 7)
		if bar % 4 in [1, 2] and b % 2 == 0 and _motif.size() == 4 and _rng.randf() < .85:
			_note("flute", SCALE[m][_motif[int(b / 2.0)]] + (12 if m == "night" and _rng.randf() < .2 else 0), -17.0)
	_beat += 1
