extends Node

# A shared A9 riff ties the jingle, gate chimes and finale together.
# Bake only four short samples during loading. Live cues just change pitch.
const RATE := 22050
const STEP := 1.0 / RATE
const A := 440.0

var _station: AudioStreamPlayer
var _gate: AudioStreamPlayer
var _bean: AudioStreamPlayer
var _finale: AudioStreamPlayer
var _worker := Thread.new()
var _pending: Array[AudioStreamPlayer] = []

func _ready() -> void:
	_station = _voice(-10.0)
	_gate = _voice(-11.5)
	_bean = _voice(-10.0)
	_finale = _voice(-8.5)
	if _worker.start(_bake, Thread.PRIORITY_LOW) != OK:
		_install(_bake())

func _voice(level: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.volume_db = level
	add_child(player)
	return player

# The worker deals only in samples. All audio and scene objects stay on the
# main thread, including an intro requested before the game finishes loading.
func _bake() -> Array:
	return [_pcm(_jingle()), _pcm(_bell()), _pcm(_balloon()), _pcm(_party())]

func _process(_delta: float) -> void:
	if not _worker.is_alive():
		_install(_worker.wait_to_finish())

func _exit_tree() -> void:
	if _worker.is_started():
		_worker.wait_to_finish()

func _install(buffers: Array) -> void:
	set_process(false)
	var voices := [_station, _gate, _bean, _finale]
	for i in voices.size():
		var clip := AudioStreamWAV.new()
		clip.format = AudioStreamWAV.FORMAT_16_BITS
		clip.mix_rate = RATE
		clip.data = buffers[i]
		voices[i].stream = clip
	for player in _pending:
		player.play()
	_pending.clear()

func _pcm(samples: PackedFloat32Array) -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		# Soft saturation keeps overlapping horns and percussion under control.
		bytes.encode_s16(2 * i, roundi(31600.0 * tanh(samples[i] * 1.25)))
	return bytes

func _play(player: AudioStreamPlayer) -> void:
	if player.stream != null:
		player.play()
	elif not _pending.has(player):
		_pending.append(player)

func intro() -> void:
	_play(_station)

func ding(index: int) -> void:
	_gate.pitch_scale = [1.0, 1.25992, 1.49831][clampi(index - 1, 0, 2)]
	_play(_gate)

func pump(index: int) -> void:
	_bean.pitch_scale = [0.84, 1.0, 1.26][clampi(index - 1, 0, 2)]
	_play(_bean)

func pop() -> void:
	_play(_finale)

func _buffer(seconds: float) -> PackedFloat32Array:
	var mix := PackedFloat32Array()
	mix.resize(roundi(seconds * RATE))
	return mix

func _note(mix: PackedFloat32Array, start: float, length: float, pitch: float, gain: float, bass := false) -> void:
	var offset := roundi(start * RATE)
	var count := mini(roundi(length * RATE), mix.size() - offset)
	var angle := 0.0
	var step := TAU * pitch * STEP
	for i in count:
		var t := i * STEP
		var attack := minf(1.0, t * 235.0)
		var release := minf(1.0, (count - 1 - i) * STEP * 32.0)
		var pluck := exp(-t * 26.0)
		angle += step * (1.0 + (0.12 if bass else -0.058) * pluck * pluck)
		var tone := sin(angle + (0.22 + 0.38 * pluck) * sin(2.0 * angle))
		tone += (0.55 if bass else 0.31) * sin(2.0 * angle) + pluck * 0.14 * sin(4.0 * angle)
		mix[i + offset] += gain * tone * attack * release * (0.59 + 0.41 * pluck)

func _stab(mix: PackedFloat32Array, at: float, length: float, root: float) -> void:
	_note(mix, at, length, root, 0.23)
	_note(mix, at + 0.003, length, root * 1.25992, 0.16)
	_note(mix, at + 0.006, length, root * 1.49831, 0.18)
	_note(mix, at + 0.008, length, root * 1.7818, 0.105)

func _jingle() -> PackedFloat32Array:
	var mix := _buffer(1.36)
	# A short syncopated station ID, with a slap bass pickup and a high answer.
	_note(mix, 0.0, 0.18, A / 4.0, 0.55, true)
	_note(mix, 0.21, 0.09, A / 2.0, 0.39, true)
	_note(mix, 0.36, 0.09, 164.81, 0.4, true)
	_note(mix, 0.48, 0.19, 98.0, 0.54, true)
	_note(mix, 0.72, 0.42, A / 4.0, 0.55, true)
	_stab(mix, 0.0, 0.14, A)
	_stab(mix, 0.36, 0.1, 392.0)
	_stab(mix, 0.48, 0.11, A)
	_note(mix, 0.60, 0.12, 659.25, 0.32)
	_stab(mix, 0.72, 0.33, A)
	_note(mix, 0.72, 0.24, A * 2.0, 0.26)
	_note(mix, 0.93, 0.24, A * 2.0, 0.092)
	_note(mix, 1.14, 0.2, A * 2.0, 0.032)
	var rng := RandomNumberGenerator.new()
	rng.seed = 740
	var last := 0.0
	for i in roundi(0.96 * RATE):
		var beat := fmod(i * STEP, 0.24)
		var noise := rng.randf_range(-1.0, 1.0)
		var hat := exp(-fmod(beat, 0.12) * 61.0)
		var snare := exp(-beat * 23.0) if fmod(i * STEP, 0.48) >= 0.24 else 0.0
		mix[i] += (noise - last) * hat * 0.086 + noise * 0.28 * snare
		last = noise
	return mix

func _bell() -> PackedFloat32Array:
	var mix := _buffer(0.44)
	for i in mix.size():
		var t := i * STEP
		var phase := TAU * t * A * 1.49831
		var bounce := TAU * maxf(0.0, t - 0.075) * A * 2.0
		var glass := sin(phase + sin(phase * 2.01) * 1.16 * exp(-t * 24.0))
		var answer := sin(bounce) + 0.28 * sin(bounce * 2.004)
		var fade := 1.0 - smoothstep(0.28, 0.44, t)
		mix[i] = (glass * 0.64 * exp(-t * 16.0) + answer * 0.89 * exp(-t * 6.6)) * fade
	return mix

func _balloon() -> PackedFloat32Array:
	var mix := _buffer(0.54)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1906
	var angle := 0.0
	var air := 0.0
	for i in mix.size():
		var t := i * STEP
		var squeeze := smoothstep(0.014, 0.38, t)
		var wobble := sin(t * 62.0 + sin(t * 33.0)) * 0.06
		var pitch := 185.0 + 490.0 * squeeze - 250.0 * smoothstep(0.415, 0.52, t)
		angle += TAU * pitch * (1.0 + wobble) * STEP
		air = lerpf(air, rng.randf_range(-1.0, 1.0), 0.44)
		var rubber := sin(angle + 0.61 * sin(angle * 1.997)) + 0.26 * sin(angle * 3.0)
		var hiss := (0.89 - squeeze * 0.77) * air
		var seal := smoothstep(0.01, 0.073, t) * (1.0 - smoothstep(0.39, 0.54, t))
		mix[i] = seal * (hiss + rubber * (0.43 + 0.13 * sin(t * 39.0)))
	return mix

func _party() -> PackedFloat32Array:
	var mix := _buffer(1.78)
	_stab(mix, 0.19, 0.12, A)
	_stab(mix, 0.34, 0.13, 493.88)
	_stab(mix, 0.51, 0.34, A)
	_note(mix, 0.51, 0.38, A * 2.0, 0.20)
	_note(mix, 0.51, 0.42, A / 4.0, 0.46, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8809
	var low := 0.0
	var mid := 0.0
	for i in mix.size():
		var t := i * STEP
		var noise := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, noise, 0.077)
		mid = lerpf(mid, noise, 0.41)
		# Sharp rubber crack over a quick downward bass sweep.
		var thump := sin(TAU * (54.0 * t + 3.1 * (1.0 - exp(-t * 58.0))))
		var burst := noise * 1.29 * exp(-t * 46.0) + thump * 1.07 * exp(-t * 20.0)
		var crowd := smoothstep(0.045, 0.26, t) * (1.0 - smoothstep(0.68, 1.76, t))
		mix[i] = mix[i] * 0.72 + burst + crowd * ((mid - low) * 0.45 + 0.49 * low)
	# Each handclap is a tight doublet. Scatter the starts so it isn't a drum roll.
	for clap in 17:
		var start := roundi(rng.randf_range(0.24, 1.48) * RATE)
		var gain := rng.randf_range(0.17, 0.41)
		for i in roundi(0.062 * RATE):
			var t := i * STEP
			var tap := exp(-t * 149.0) + exp(-absf(t - 0.011) * 96.0)
			mix[start + i] += rng.randf_range(-gain, gain) * tap
	# Overlapping, independently sliding whoops and a single shrill whistle.
	for voice in 9:
		var start := rng.randf_range(0.07, 0.67) if voice else 0.69
		var duration := rng.randf_range(0.49, 1.04)
		var pitch := rng.randf_range(260.0, 530.0) if voice else 1050.0
		var angle := 0.0
		for i in roundi(duration * RATE):
			var u := i * STEP / duration
			var arc := sin(PI * pow(u, 0.68))
			angle += TAU * pitch * STEP * (1.0 + arc * 0.59 + 0.029 * sin(u * 41.0))
			var cheer := sin(angle) + 0.27 * sin(angle * 2.0)
			mix[roundi(start * RATE) + i] += cheer * arc * (0.097 if voice else 0.074)
	return mix
