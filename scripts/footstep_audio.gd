extends Node

# Physical contacts from the movement solver are the only clock. Keep the
# previous shoe ringing through the next touchdown, including fast sprints.
const BANK := preload("res://assets/shoe-contacts.wav")
const CELL_BYTES := 12800 * 2
const TAKES := 8
const SURFACES := 5
var sounds: Array[AudioStreamWAV] = []
var voices: Array[AudioStreamPlayer] = []
var rng := RandomNumberGenerator.new()
var last := [-1,-1,-1,-1,-1]
var last_landing := [-1,-1,-1,-1,-1]
var cursor := 0

func _ready() -> void:
	var pcm := BANK.data
	assert(BANK.format == AudioStreamWAV.FORMAT_16_BITS and pcm.size() == CELL_BYTES * SURFACES * TAKES)
	for i in SURFACES * TAKES:
		var sound := AudioStreamWAV.new()
		sound.format = AudioStreamWAV.FORMAT_16_BITS
		sound.mix_rate = BANK.mix_rate
		sound.data = pcm.slice(i * CELL_BYTES,(i + 1) * CELL_BYTES)
		sounds.append(sound)
	for i in 4:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)

func contact(surface: int, speed: float, left: bool, landing := 0.0) -> void:
	if speed < 0.12 and landing < 0.2:
		return
	surface = clampi(surface,0,SURFACES - 1)
	var take := rng.randi_range(0,5)
	if take == last[surface]:
		take = (take + rng.randi_range(1,5)) % 6
	var run := smoothstep(1.0,8.0,speed)
	var pitch := lerpf(0.90,1.045,run) + (-0.02 if left else 0.02)
	var level := lerpf(-26.0,-18.5,run)
	if landing > 2.0:
		take = 7 if last_landing[surface] == 6 else 6
		last_landing[surface] = take
		level = lerpf(-19.0,-12.0,smoothstep(2.0,9.0,landing))
		pitch = 0.946
	else:
		last[surface] = take
	var voice := voices[cursor]
	cursor = (cursor + 1) % voices.size()
	voice.stream = sounds[surface * TAKES + take]
	voice.pitch_scale = pitch * rng.randf_range(0.965,1.035)
	voice.volume_db = level + rng.randf_range(-1.4,0.7) - (1.6 if surface == 1 else 0.0)
	voice.play()
