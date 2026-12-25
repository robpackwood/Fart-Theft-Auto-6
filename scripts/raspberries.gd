extends RefCounted

# A local deck for each situation. The voice changes with the action,
# without consuming the random sequence used by traffic and missions.
const Index := preload("res://scripts/raspberry_bank.gd")
const Bank := preload("res://assets/raspberries.wav")
const STREET := [&"apology", &"sousaphone", &"elevator", &"hiccups", &"lovebird", &"molar",
	&"plumbing", &"zipper", &"question", &"chair", &"false_start", &"drain"]
const ENCORE := [&"drumroll", &"deflate", &"snore", &"polka", &"echo", &"cough"]
const LAUNCH := [&"rocket", &"slinky", &"countdown"]
const CABIN := [&"seat", &"vinyl", &"leather"]
const BOOST := [&"backfire", &"clutch", &"v8"]
const EMPTY := [&"last_bean", &"flat"]
const CALL := [&"belch_1", &"belch_2", &"belch_3"]
const REPLY := [&"pip", &"pop", &"answer"]
# Fast, dry takes finish well before the next stride burst. A separate
# shuffle keeps sprinting from advancing the player's on-foot selection.
const SPRINT := [&"pop", &"backfire", &"belch_1", &"belch_2", &"zipper"]
const SETS := {
	&"street": STREET, &"encore": ENCORE, &"jump": LAUNCH,
	&"cabin": CABIN, &"boost": BOOST, &"empty": EMPTY, &"sprint": SPRINT
}

# Preferences live outside career saves. The order below controls the four
# banks of numbered pads. Save stable clip names, so a bank can be reordered.
const SAVE := "user://toot-booth.cfg"
const NAMES := {
	&"apology":"The Apology", &"sousaphone":"Tuba Diving", &"elevator":"Going Up?",
	&"hiccups":"Hiccups", &"lovebird":"Mating Call", &"molar":"Root Canal",
	&"plumbing":"Plumber", &"zipper":"Zip It", &"question":"Come Again?", &"chair":"The Chair",
	&"false_start":"Cold Start", &"drain":"Hot Tub", &"cough":"Ahem", &"deflate":"Balloon",
	&"drumroll":"Drumroll", &"snore":"Nap Time", &"polka":"Oom Pah", &"echo":"Canyon",
	&"last_bean":"Last Bean", &"flat":"Out of Air",
	&"rocket":"Lift Off", &"slinky":"Slinky", &"countdown":"Countdown",
	&"vinyl":"Vinyl", &"seat":"Heated Seat", &"leather":"Fine Leather",
	&"clutch":"Clutch", &"v8":"V8", &"backfire":"Backfire", &"counter":"Uppercut",
	&"belch_1":"The Belch I", &"belch_2":"The Belch II", &"belch_3":"The Belch III",
	&"pip":"Pip", &"pop":"Pop", &"answer":"Big Finish", &"flub":"Too Soon",
	&"tape":"The Evidence", &"low_c":"Low C", &"march":"The March"
}
var signature: StringName = &""
var pattern: Array[StringName] = []
var tempo := 120
var read_only := false

var clips: Dictionary[StringName, AudioStreamWAV] = {}
var rng := RandomNumberGenerator.new()
var remaining: Dictionary = {}
var last: Dictionary = {}
var to_encore := 2
var first := true

func _init() -> void:
	var data := Bank.data
	assert(Bank.mix_rate == 44100 and not Bank.stereo and Bank.format == AudioStreamWAV.FORMAT_16_BITS)
	for id: StringName in Index.CUTS:
		var range_pcm: Vector2i = Index.CUTS[id]
		var clip := AudioStreamWAV.new()
		clip.mix_rate = Bank.mix_rate
		clip.format = Bank.format
		clip.data = data.slice(range_pcm.x * 2, (range_pcm.x + range_pcm.y) * 2)
		clips[id] = clip
	_load_settings()

func _load_settings() -> void:
	var config := ConfigFile.new()
	var err := config.load(SAVE)
	if err == ERR_FILE_NOT_FOUND:
		return
	if err != OK:
		read_only = true
		return
	var pick: Variant = config.get_value("booth", "signature", "")
	if pick is String and clips.has(StringName(pick)):
		signature = StringName(pick)
	var beats: Variant = config.get_value("booth", "pattern", [])
	if beats is Array or beats is PackedStringArray:
		for key in beats:
			if key is String and clips.has(StringName(key)):
				pattern.append(StringName(key))
				if pattern.size() == 8:
					break
	var bpm: Variant = config.get_value("booth", "bpm", 120)
	if bpm is int and bpm in [90, 120, 150]:
		tempo = bpm

func save() -> bool:
	if read_only:
		return false
	var config := ConfigFile.new()
	config.set_value("booth", "signature", String(signature))
	config.set_value("booth", "pattern", PackedStringArray(pattern))
	config.set_value("booth", "bpm", tempo)
	return config.save(SAVE) == OK

func draw(key: StringName) -> StringName:
	if not remaining.has(key) or remaining[key].is_empty():
		remaining[key] = SETS[key].duplicate()
	var bag: Array = remaining[key]
	var at := rng.randi_range(0, bag.size() - 1)
	if key == &"street" and first:
		at = 0
		first = false
	if bag.size()>1 and last.get(key) == bag[at]:
		at = (at + 1 + rng.randi_range(0, bag.size() - 2)) % bag.size()
	var id: StringName = bag.pop_at(at)
	last[key] = id
	return id

func ordinary() -> StringName:
	if to_encore == 0:
		to_encore = rng.randi_range(3, 5)
		return draw(&"encore")
	to_encore -= 1
	return draw(&"street")

func choose(game: Node3D, jump: bool) -> StringName:
	if jump:
		return draw(&"jump")
	if game.current_car:
		var speed := float(game.current_car.get_meta("speed", 0.0))
		if speed > 0.5 or game.pressed(KEY_W) or game.axis(JOY_AXIS_TRIGGER_RIGHT) > 0.15:
			return draw(&"boost")
		return draw(&"cabin")
	if game.boxing.rival:
		return &"counter"
	if game.tax.active and game.tax.stage == 2 and game.tax.duel >= 0.0:
		return REPLY[clampi(game.tax.index, 0, 2)] if game.tax.green else &"flub"
	if signature != &"":
		return signature
	if game.gas < 16.0:
		return draw(&"empty")
	return ordinary()
