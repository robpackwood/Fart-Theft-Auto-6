extends Node3D

const CYCLE := 16.0
const WALK_TIME := 6.5
const CLEARANCE_END := 7.4
# Both the driver simulation and the render batches address this slot.
var junctions: Dictionary[Vector2i, int] = {}
var walk_signs: Dictionary = {}
var curb_symbols: Dictionary = {}
var countdowns: Dictionary = {}
var fixtures: Array[MultiMesh] = []
const ARM: ArrayMesh = preload("res://assets/detail/mast_arm.res")
var overhead := MultiMeshInstance3D.new()
var housing := ShaderMaterial.new()
var pools := MultiMeshInstance3D.new()
var previous_state: Array[PackedInt32Array] = []
var crossing_lamps: Dictionary = {}
const COLORS := [Color("56d58d"), Color("ffc467"), Color("f66056")]
var walk_audio: AudioStreamPlayer3D
var walk_clip: AudioStreamWAV
var clearance_clip: AudioStreamWAV
var time := 0.0

func _batch(shape: Mesh, finish: Material, distance: float, target: MultiMeshInstance3D) -> MultiMesh:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	# In Compatibility an absent instance colour can zero the vertex
	# paint when there is a custom data buffer.
	batch.use_colors = shape is ArrayMesh
	batch.mesh = shape
	target.multimesh = batch
	target.material_override = finish
	target.visibility_range_end = distance + 102.0
	target.visibility_range_end_margin = 12.0
	add_child(target)
	return batch

# Keep the six live optics per span in a single city batch. Each steel
# arm can then drop to the low mesh independently beyond its junction.
func _span(city: Node3D, post: Node3D, axis: int) -> Transform3D:
	var arm := MeshInstance3D.new()
	arm.name = "MastArm"
	arm.mesh = ARM
	arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arm.material_override = housing
	arm.rotation.y = PI*.5 if axis == 0 else -PI*.5
	arm.visibility_range_end = 324.
	arm.visibility_range_end_margin = 12.
	post.add_child(arm)
	city.register_camera_prop(arm, Vector3(0,4.76,0), Vector3(.198,3.14,.198))
	city.register_camera_prop(arm, Vector3(-3.43,6.13,0), Vector3(6.86,.21,.21))
	for x: float in [-3.17,-6.27]:
		city.register_camera_prop(arm, Vector3(x,5.26,0), Vector3(.565,1.304,.593))
	return post.transform * arm.transform

func build(city: Node3D) -> void:
	var hardware := preload("res://scripts/crossing_fixture.gd").new()
	housing.shader = preload("res://scripts/crossing_fixture.gdshader")
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		housing.set_shader_parameter("signal_optics",load("res://assets/detail/diode_array.res"))
		housing.set_shader_parameter("sign_film",load("res://assets/detail/retroreflector.res"))
	housing.set_shader_parameter("grain", preload("res://assets/asphalt_07_Diffuse.jpg"))
	for axis in 2:
		var poles := MultiMeshInstance3D.new()
		poles.name = "EastWestSignals" if axis == 0 else "NorthSouthSignals"
		fixtures.append(_batch(hardware.build(axis), housing, 222.0, poles))
		poles.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		previous_state.append(PackedInt32Array())
	var reflection_plane := PlaneMesh.new()
	reflection_plane.size = Vector2.ONE
	var bounce := ShaderMaterial.new()
	bounce.shader = preload("res://scripts/signal_reflection.gdshader")
	pools.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pools.name = "SignalReflections"
	pools.extra_cull_margin = 68.0
	var reflections := _batch(reflection_plane, bounce, 121.0, pools)
	overhead.name = "OverheadSignals"
	overhead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var optics := _batch(ARM.get_meta("optics"), housing, 222., overhead)
	var spans: Array[Transform3D] = []
	var poses: Array[Transform3D] = []
	var reflected_poses: Array[Transform3D] = []
	walk_clip = _crossing_chirp(false)
	clearance_clip = _crossing_chirp(true)
	walk_audio = AudioStreamPlayer3D.new()
	walk_audio.stream = walk_clip
	walk_audio.volume_db = -18.0
	walk_audio.unit_size = 2.8
	walk_audio.max_distance = 12.0
	add_child(walk_audio)
	for x in range(-3, 4):
		for z in range(-3, 4):
			if posmod(x + z, 2) != 0:
				continue
			var tile := Vector2i(x, z)
			var signs: Array[Label3D] = []
			var symbols: Array[Label3D] = []
			var timers: Array[Label3D] = []
			var crossing_light := OmniLight3D.new()
			crossing_light.position = Vector3(x * 23.0 + 3.9, 2.6, z * 23.0 - 4.3)
			crossing_light.light_color = Color("f8e6bc")
			crossing_light.light_energy = 0.72
			crossing_light.omni_range = 6.2
			crossing_light.hide()
			add_child(crossing_light)
			crossing_lamps[tile] = crossing_light
			for axis in 2:
				var post := Node3D.new()
				post.position = Vector3(x * 23.0 + 4.72, 0, z * 23.0 + (-4.72 if axis == 0 else 4.72))
				post.rotation.y = axis * PI / 2.0
				add_child(post)
				hardware.attach(post,axis,housing)
				spans.append(_span(city,post,axis))
				poses.append(post.transform)
				var puddle := post.position + Vector3.UP * 0.017
				reflected_poses.append(Transform3D(Basis(Vector3.UP, (1-axis)*PI*0.5), puddle))
				city.obstacle(post, Vector3.ZERO, Vector2(0.22, 0.22))
				city.register_camera_prop(post, Vector3(0, 1.29, 0), Vector3(0.11, 2.58, 0.11))
				city.register_camera_prop(post, Vector3(0, 2.77, 0), Vector3(0.46, 0.80, 0.31))
				if axis == 0:
					city.register_camera_prop(post, Vector3(-0.52, 3.34, 0), Vector3(1.06, 0.13, 0.22))
				var sign: Label3D = city._sign(post, "WAIT", Vector3(0, 2.03, 0.18), 25, Color("ff9171"))
				sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				city.lettering.mount(sign, 56.0)
				signs.append(sign)
				var timer: Label3D = city._sign(post, "", Vector3(0, 1.82, 0.18), 23, Color("ffc467"))
				timer.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				city.lettering.mount(timer, 48.0)
				timers.append(timer)
				var symbol: Label3D = city._sign(post, "×", hardware.indicator(axis), 48, Color("242827"))
				symbol.rotation.x = -PI / 2.0
				# East-west crosses toward -X here. The other post's local +X points toward -Z.
				if axis == 0:
					symbol.rotate_object_local(Vector3.BACK, PI)
				symbol.pixel_size = 0.0039
				symbol.outline_size = 0
				city.lettering.mount(symbol, 54.0)
				symbols.append(symbol)
			junctions[tile] = junctions.size()
			walk_signs[tile] = signs
			curb_symbols[tile] = symbols
			countdowns[tile] = timers
	optics.instance_count = poses.size()
	reflections.instance_count = poses.size()
	for axis in 2:
		fixtures[axis].instance_count = junctions.size()
		var shadow:=MultiMeshInstance3D.new()
		shadow.name="PostShadows%d"%axis
		var batch:=MultiMesh.new()
		batch.mesh=hardware.silhouette(axis)
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.instance_count=junctions.size()
		shadow.multimesh=batch
		shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		add_child(shadow)
		previous_state[axis].resize(junctions.size())
		previous_state[axis].fill(-1)
		for slot in junctions.size():
			var i := slot * 2 + axis
			optics.set_instance_transform(i, spans[i])
			optics.set_instance_color(i, Color.WHITE)
			fixtures[axis].set_instance_transform(slot, poses[i])
			batch.set_instance_transform(slot,poses[i])
			fixtures[axis].set_instance_color(slot, Color.WHITE)
			reflections.set_instance_transform(i, reflected_poses[i])
	update(city, 0.0)

func listen(at: Vector3, suspended: bool) -> void:
	var tile := Vector2i(roundi(at.x / 23.0), roundi(at.z / 23.0))
	var closest := 8.0 * 8.0
	var source: Label3D
	var clip := walk_clip
	if not suspended and walk_signs.has(tile):
		for axis in 2:
			var sign: Label3D = walk_signs[tile][axis]
			var phase := _lamp(_phase(tile), axis == 0)
			var gap := sign.global_position.distance_squared_to(at)
			if phase < 2 and gap < closest:
				closest = gap
				source = sign
				clip = walk_clip if phase == 0 else clearance_clip
	if source == null:
		if walk_audio.playing:
			walk_audio.stop()
		return
	var position_now := source.global_position
	if not walk_audio.playing or walk_audio.global_position != position_now or walk_audio.stream != clip:
		walk_audio.global_position = position_now
		walk_audio.stream = clip
		walk_audio.play()

func _crossing_chirp(clearance: bool) -> AudioStreamWAV:
	const RATE := 16000
	var samples := PackedByteArray()
	samples.resize(RATE * 2)
	for i in RATE:
		var seconds := float(i) / RATE
		var pulse := fposmod(seconds, 0.25 if clearance else 0.5)
		var envelope := minf(1.0, pulse * 260.0) * maxf(0.0, 1.0 - pulse * 9.0)
		var pitch := 550.0 if clearance else (860.0 if seconds < 0.5 else 700.0)
		samples.encode_s16(i * 2, roundi(sin(TAU * pitch * pulse) * envelope * 10500.0))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	clip.data = samples
	clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
	clip.loop_end = RATE
	return clip

func _phase(tile: Vector2i) -> float:
	return fposmod(time + float(tile.x * 3 + tile.y * 5), CYCLE)

func _lamp(phase: float, east_west: bool) -> int:
	var offset := _axis_time(phase, east_west)
	return 0 if offset < WALK_TIME else (1 if offset < CLEARANCE_END else 2)

func _axis_time(phase: float, east_west: bool) -> float:
	return fposmod(phase + (0.0 if east_west else CYCLE * 0.5), CYCLE)

func update(city: Node3D, delta: float) -> void:
	var previous := floori(time * 10.0)
	time += delta
	if delta > 0.0 and previous == floori(time * 10.0):
		return
	if delta == 0.0:
		housing.set_shader_parameter("night", city.night)
		housing.set_shader_parameter("wet", city.wet)
		pools.visible = city.wet
	for tile: Vector2i in junctions:
		var slot := junctions[tile]
		var phase := _phase(tile)
		if delta == 0.0:
			crossing_lamps[tile].visible = city.night
		for axis in 2:
			var active := _lamp(phase, axis == 0)
			var timer: Label3D = countdowns[tile][axis]
			if previous_state[axis][slot] != active:
				timer.visible = active < 2
				timer.modulate = Color(COLORS[1] if active == 1 else Color("9bf1c2"), timer.modulate.a)
				previous_state[axis][slot] = active
				var color := Color(float(active),0,0,1)
				fixtures[axis].set_instance_custom_data(slot, color)
				overhead.multimesh.set_instance_custom_data(slot*2+axis, color)
				pools.multimesh.set_instance_custom_data(slot*2+axis, Color(COLORS[active], 2.53 + 0.24*active))
				var sign: Label3D = walk_signs[tile][axis]
				sign.text = "WALK" if active == 0 else "WAIT"
				sign.modulate = Color(Color("9bf1c2") if active == 0 else Color("ff9171"), sign.modulate.a)
				var symbol: Label3D = curb_symbols[tile][axis]
				symbol.text = "→" if active == 0 else "×"
			if timer.visible:
				var phase_time := _axis_time(phase, axis == 0)
				var caption := "%ds" % ceili(WALK_TIME - phase_time)
				if active == 1:
					caption = "CLEAR  %.1fs" % (CLEARANCE_END - phase_time)
				if timer.text != caption:
					timer.text = caption

func stop_at_red(at: Vector3, ahead: Vector3) -> bool:
	return red_approach_speed(at, ahead) == 0.0

func red_approach_speed(at: Vector3, ahead: Vector3) -> float:
	var tile := Vector2i(roundi(ahead.x / 23.0), roundi(ahead.z / 23.0))
	if not junctions.has(tile):
		return 1.0
	var motion := ahead - at
	var east_west := absf(motion.x) > absf(motion.z)
	var center := Vector3(tile.x * 23.0, 0, tile.y * 23.0)
	var along := at.x - center.x if east_west else at.z - center.z
	var step := motion.x if east_west else motion.z
	var across := at.z - center.z if east_west else at.x - center.x
	var distance := absf(along)
	if absf(across) >= 3.0 or distance < 4.2 or along * step >= 0.0 or _lamp(_phase(tile), east_west) == 0:
		return 1.0
	if distance <= 7.4:
		return 0.0
	return lerpf(0.25, 1.0, smoothstep(7.4, 12.0, distance))


func pedestrian_waits(at: Vector3, motion: Vector3) -> bool:
	var tile := Vector2i(roundi(at.x / 23.0), roundi(at.z / 23.0))
	if not junctions.has(tile):
		return false
	var east_west := absf(motion.x) > absf(motion.z)
	var center := Vector3(tile.x * 23.0, 0, tile.y * 23.0)
	var along := at.x - center.x if east_west else at.z - center.z
	var across := at.z - center.z if east_west else at.x - center.x
	var step := motion.x if east_west else motion.z
	# Walk with parallel traffic. Anyone already in the crossing keeps moving.
	return absf(across) < 5.6 and absf(along) >= 4.55 and absf(along + step) < 4.55 and _lamp(_phase(tile), east_west) != 0
