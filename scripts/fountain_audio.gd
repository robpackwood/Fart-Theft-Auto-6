extends AudioStreamPlayer3D

static var water: AudioStreamWAV

func _ready() -> void:
	if water == null:
		water = _water_loop()
	stream = water
	unit_size = 2.4
	max_distance = 19.0
	volume_db = -17.0
	max_db = -15.0
	doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED

func listen(at: Vector3, suspended: bool) -> void:
	var nearby := not suspended and global_position.distance_squared_to(at) < 19.0 * 19.0
	if nearby and not playing:
		play()
	elif not nearby and playing:
		stop()

func _water_loop() -> AudioStreamWAV:
	const RATE := 22050
	const FRAMES := RATE * 4
	var data := PackedByteArray()
	data.resize(FRAMES * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2361
	var low := 0.0
	var burst := 0.0
	for i in FRAMES:
		var t := float(i) / RATE
		var sample := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, sample, 0.19)
		burst *= 0.988
		if rng.randf() < 0.002:
			burst += 0.20
		var flow := 0.74 + 0.13 * sin(TAU * 1.75 * t) + 0.09 * sin(TAU * 3.25 * t)
		var edge := minf(1.0, minf(float(i), float(FRAMES - i)) / 180.0)
		var audible := (low * 0.63 + sample * (0.10 + minf(burst, 0.32))) * flow * edge
		data.encode_s16(i * 2, roundi(audible * 23000.0))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	clip.data = data
	clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
	clip.loop_end = FRAMES
	return clip


