extends Node

var rain_player: AudioStreamPlayer
var roof_rain: AudioStreamPlayer
var tire_spray: AudioStreamPlayer
var thunder_player: AudioStreamPlayer
var rain_bus: AudioEffectLowPassFilter
var rain_bus_name := StringName()
var voices:=preload("res://scripts/station_voices.gd").new()
var events:=preload("res://scripts/event_audio.gd").new()
var street := preload("res://scripts/street_audio.gd").new()
var motor := preload("res://scripts/motor_audio.gd").new()
var effects: AudioStreamPlayer
var fare_warning: AudioStreamPlayer
var collisions := preload("res://scripts/collision_audio.gd").new()
var wind_player: AudioStreamPlayer
var second_wind: AudioStreamPlayer
var opponent: AudioStreamPlayer
var raspberries := preload("res://scripts/raspberries.gd").new()
var last_riff: StringName
var fart_caption := ""
var _pitch_rng := RandomNumberGenerator.new()

func _ready() -> void:
	thunder_player = AudioStreamPlayer.new()
	add_child(thunder_player)
	add_child(street)
	add_child(events)
	add_child(voices)
	motor.setup(street)
	effects = AudioStreamPlayer.new()
	add_child(effects)
	wind_player = AudioStreamPlayer.new()
	add_child(wind_player)
	second_wind = AudioStreamPlayer.new()
	add_child(second_wind)
	opponent = AudioStreamPlayer.new()
	add_child(opponent)
	fare_warning = AudioStreamPlayer.new()
	fare_warning.stream = _checkpoint
	fare_warning.pitch_scale = 0.72
	fare_warning.volume_db = -18.0
	add_child(fare_warning)
	add_child(collisions)
	rain_player = AudioStreamPlayer.new()
	rain_player.volume_db = -25.0
	add_child(rain_player)
	roof_rain = AudioStreamPlayer.new()
	roof_rain.volume_db = -27.0
	add_child(roof_rain)
	tire_spray = AudioStreamPlayer.new()
	add_child(tire_spray)
	AudioServer.add_bus()
	var bus := AudioServer.bus_count - 1
	rain_bus_name = StringName("Rain-%d" % get_instance_id())
	AudioServer.set_bus_name(bus, rain_bus_name)
	rain_bus = AudioEffectLowPassFilter.new()
	AudioServer.add_bus_effect(bus, rain_bus)
	rain_player.bus = rain_bus_name

func suspend() -> void:
	street.suspend()
	tire_spray.stop()

func mix_for(game: Node3D, delta: float) -> void:
	if game.wedding.active and game.mission==4:
		# Keep the memory challenge's horn and toot pitches unmasked.
		suspend()
		return
	if not game.current_car:
		tire_spray.stop()
	var solo: bool = game.radio.enabled and game.radio.station==0 and game.radio.debut_note>=0 and game.current_car!=null
	street.trim = 0.30 if solo else (0.56 if wind_player.playing or second_wind.playing or opponent.playing else 1.0)
	street.trim*=lerpf(1.,.52,voices.presence)
	street.mix_for(game,delta)
	events.mix(game,delta)
	motor.mix_for(game,delta)

func refill() -> void:
	street.cue(&"refill",-15.0)

func launch() -> void:
	street.cue(&"launch",-17.0,_pitch_rng.randf_range(0.94,1.06))

func token(count: int) -> void:
	street.cue(&"token",-15.5,pow(2.0,float(count-1)/12.0))

func wet_tires(speed: float, sliding: bool, sheltered: bool, delta: float) -> void:
	if speed < 0.6:
		tire_spray.stop()
		return
	var amount := clampf((speed - 0.6) / 22.0, 0.0, 1.0)
	if not tire_spray.playing:
		if tire_spray.stream == null:
			tire_spray.stream = _tire_wave()
		tire_spray.volume_db = -50.0
		tire_spray.play()
	var target := lerpf(-46.0, -21.0, sqrt(amount))
	target += 4.0 if sliding else 0.0
	target -= 5.0 if sheltered else 0.0
	tire_spray.volume_db = lerpf(tire_spray.volume_db, target, 1.0 - exp(-delta * 12.0))
	tire_spray.pitch_scale = lerpf(0.75, 1.26, amount)

func thunder(sheltered: bool,delay:=1.65) -> void:
	if thunder_player.stream == null:
		thunder_player.stream = _thunder_wave()
	thunder_player.volume_db = (-23.0 if sheltered else -15.0)-clampf((delay-1.65)*2.6,-1.,8.)
	thunder_player.pitch_scale=clampf(1.149-.082*delay,.815,1.08)
	thunder_player.play()

func _thunder_wave() -> AudioStreamWAV:
	const RATE := 16000
	var pcm := PackedByteArray()
	pcm.resize(RATE * 6)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1502
	var rumble := 0.0
	for i in RATE * 3:
		var t := float(i) / RATE
		rumble = lerpf(rumble, rng.randf_range(-1.0, 1.0), 0.035)
		var shape := minf(1.0, t * 11.0) * pow(1.0 - t / 3.0, 2.0)
		pcm.encode_s16(i * 2, roundi(rumble * shape * 29000.0))
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = RATE
	wave.data = pcm
	return wave

func _tire_wave() -> AudioStreamWAV:
	const RATE := 22050
	const FRAMES := RATE * 2
	var data := PackedByteArray()
	data.resize(FRAMES * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 486
	var low := 0.0
	var body := 0.0
	for i in FRAMES:
		var sample := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, sample, 0.04)
		body = lerpf(body, sample, 0.31)
		var edge := minf(1.0, minf(float(i), float(FRAMES - i - 1)) / 90.0)
		data.encode_s16(i * 2, roundi((body - low + sample * 0.12) * edge * 30000.0))
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = RATE
	wave.data = data
	wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wave.loop_end = FRAMES
	return wave

func cue(checkpoint: bool) -> void:
	if checkpoint:
		effects.stream = _checkpoint
		effects.pitch_scale = 1.0
		effects.volume_db = -15.0
		effects.play()
		return
	_riff(raspberries.ordinary())

var _tick := _chime(0.067)
var _horn := _horn_wave()

func select_tick() -> void:
	effects.stream = _tick
	effects.pitch_scale = 1.33
	effects.volume_db = -23
	effects.play()

func race_chime(streak: int) -> void:
	cue(true)
	effects.pitch_scale = [0.56, 0.9, 1.0, 1.125, 1.2, 1.35, 1.5, 1.8][clampi(streak,0,7)]

var _checkpoint := _chime(0.27)
const ECHO_TAP_INTERVAL := 0.188
var _echo_tests: Dictionary[int, AudioStreamWAV] = {}

# Two preallocated voices let a punchline land between quick presses.
# The rhythm mission and the incriminating tape always keep their pitch.
func _riff(id: StringName, fixed := false) -> void:
	if wind_player.playing:
		var old := wind_player
		wind_player = second_wind
		second_wind = old
	last_riff = id
	fart_caption = raspberries.Index.CAPTIONS[id]
	wind_player.stream = raspberries.clips[id]
	wind_player.pitch_scale = 1.0 if fixed else _pitch_rng.randf_range(0.925, 1.07)
	wind_player.volume_db = -6.0
	wind_player.play()

func sprint_puff() -> void:
	_riff(raspberries.ordinary())
	wind_player.volume_db = -12.0
	wind_player.pitch_scale *= 1.14

func let_rip(game: Node3D, jumping: bool) -> void:
	var id: StringName = raspberries.choose(game, jumping)
	_riff(id, id == raspberries.signature or id in raspberries.REPLY or id in [&"tape", &"low_c", &"march"])

func belch_call(beat: int) -> void:
	opponent.stream = raspberries.clips[raspberries.CALL[clampi(beat, 0, 2)]]
	opponent.pitch_scale = 1.0
	opponent.volume_db = -8.0
	opponent.play()

func paid_wind() -> AudioStreamWAV:
	return raspberries.clips[&"tape"]

func song_toot() -> void:
	_riff(&"low_c", true)

func finale() -> void:
	_riff(&"march", true)

func echo_test(reply: int, taps: int) -> float:
	if not _echo_tests.has(taps):
		_echo_tests[taps] = _echo_wave(taps)
	effects.stream = _echo_tests[taps]
	effects.pitch_scale = 0.92 + 0.07 * reply
	effects.volume_db = -17.0
	effects.play()
	return ECHO_TAP_INTERVAL / effects.pitch_scale

func _echo_wave(taps: int) -> AudioStreamWAV:
	const RATE := 22050
	var pcm := PackedByteArray()
	pcm.resize(ceili(((taps - 1) * ECHO_TAP_INTERVAL + 0.15) * RATE) * 2)
	for frame in pcm.size() / 2:
		var time := float(frame) / RATE
		var sample := 0.0
		for tap in taps:
			var local_time := time - float(tap) * ECHO_TAP_INTERVAL
			var envelope := smoothstep(0.0, 0.008, local_time) * (1.0 - smoothstep(0.046, 0.14, local_time))
			var phase := TAU * (530.0 * local_time - 480.0 * local_time * local_time)
			sample += (sin(phase) + 0.16 * sin(phase * 2.0)) * envelope * pow(0.43, float(tap))
		pcm.encode_s16(frame * 2, roundi(sample * 20000.0))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	clip.data = pcm
	return clip

func _chime(duration: float) -> AudioStreamWAV:
	const RATE := 22050
	var frames := int(duration * RATE)
	var bytes := PackedByteArray()
	bytes.resize(frames * 2)
	var phase := 0.0
	for frame in frames:
		var t := float(frame) / float(RATE)
		var frequency := 523.25 if t < 0.12 else 659.25
		phase += TAU * frequency / RATE
		var wave := sin(phase) * 0.61 + sin(phase * 2.0) * 0.21 + sin(phase * 3.0) * 0.11
		var envelope := minf(1.0, t * 105.0) * pow(1.0 - t / duration, 1.6)
		bytes.encode_s16(frame * 2, int(wave * envelope * 22000.0))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	clip.data = bytes
	return clip


func crash(material: StringName, world_position: Vector3, relative_speed: float) -> void:
	collisions.crash(material,world_position,relative_speed)

func impact(force: float) -> void:
	# Retain the unpositioned cue for callers with only a normalized force.
	var camera := get_viewport().get_camera_3d()
	var at := camera.global_position-camera.global_basis.z*8.0 if camera else Vector3.ZERO
	crash(&"vehicle",at,lerpf(5.0,25.0,clampf(force,0.0,1.0)))


func horn(car: Node3D = null) -> void:
	if car:
		street.cue(&"honk" if car.has_meta("wagon") else &"horn",-13.0)
		return
	effects.stream = _horn
	effects.pitch_scale = 1.0
	effects.volume_db = -12.0
	effects.play()

func _horn_wave() -> AudioStreamWAV:
	const RATE := 22050
	const FRAMES := 7056
	var data := PackedByteArray()
	data.resize(FRAMES * 2)
	for i in FRAMES:
		var t := float(i) / RATE
		var envelope := minf(t * 85.0, 1.0) * minf((0.32 - t) * 28.0, 1.0)
		var tone := sin(TAU * 349.23 * t) * 0.41 + sin(TAU * 440.0 * t) * 0.38 + sin(TAU * 880.0 * t) * 0.14
		data.encode_s16(i * 2, roundi(21000.0 * tone * envelope))
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = RATE
	wave.data = data
	return wave


func rain(active: bool, sheltered: bool, suspended: bool,rate:=1.,indoors:=false) -> void:
	if not active:
		if rain_player.playing:
			rain_player.stop()
		roof_rain.stop()
		return
	if rain_player.stream == null:
		rain_player.stream = _rain_wave()
	var attenuation:=linear_to_db(maxf(rate,.006))
	rain_bus.cutoff_hz = 882. if indoors else 1550.0 if sheltered else 7300.0
	rain_player.volume_db = (-34.5 if indoors else -31.0 if sheltered else -25.0)+attenuation
	rain_player.pitch_scale = .856+.144*rate
	roof_rain.volume_db = -27.+attenuation
	if not suspended and not rain_player.playing:
		rain_player.play()
	rain_player.stream_paused = suspended
	if not sheltered or indoors:
		roof_rain.stop()
		return
	if roof_rain.stream == null:
		roof_rain.stream = _roof_rain_wave()
	if not suspended and not roof_rain.playing:
		roof_rain.play()
	roof_rain.stream_paused = suspended

func _roof_rain_wave() -> AudioStreamWAV:
	const RATE := 16000
	const FRAMES := RATE * 4
	var bytes := PackedByteArray()
	bytes.resize(FRAMES * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1978
	var amplitude := 0.0
	var phase := 0.0
	var frequency := 280.0
	for i in FRAMES:
		if i > 160 and i < FRAMES - 640 and rng.randf() < 0.0014:
			amplitude = rng.randf_range(0.18, 0.85)
			frequency = rng.randf_range(180.0, 460.0)
			phase = 0.0
		phase += TAU * frequency / RATE
		amplitude *= 0.987
		bytes.encode_s16(i * 2, roundi(sin(phase) * amplitude * 22000.0))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	clip.data = bytes
	clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
	clip.loop_end = FRAMES
	return clip

func _exit_tree() -> void:
	var bus := AudioServer.get_bus_index(rain_bus_name)
	if bus > 0:
		AudioServer.remove_bus(bus)

func _rain_wave() -> AudioStreamWAV:
	const RATE := 22050
	const FRAMES := RATE * 3
	var bytes := PackedByteArray()
	bytes.resize(FRAMES * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 617
	var low := 0.0
	var drop := 0.0
	for i in FRAMES:
		var sample := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, sample, 0.10)
		drop *= 0.95
		if rng.randf() < 0.0019:
			drop = rng.randf_range(0.18, 0.42)
		var blend := minf(1.0, minf(float(i), float(FRAMES - i)) / 250.0)
		bytes.encode_s16(i * 2, roundi((sample * 0.18 + low * 0.40 + sample * drop) * 21000.0 * blend))
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = RATE
	wave.data = bytes
	wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wave.loop_end = FRAMES
	return wave
