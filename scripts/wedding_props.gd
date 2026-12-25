extends Node3D

# Everything here is set dressing. Collision stays with the existing streets and cars.
const PINK := Color("ff3975")
const PEACH := Color("ff9660")
const SUN := Color("ffbf36")
const CREAM := Color("fff2d1")
const MINT := Color("56f6d4")
const INK := Color("271e44")
const LEAF := Color("258c79")

var game: Node3D
var arch := Node3D.new()
var ribbons := Node3D.new()
var cake := Node3D.new()
var bouquet := Node3D.new()
var halo := Node3D.new()
var groom := Node3D.new()
var lenses: Array[Node3D] = []
var cans: Array[Node3D] = []
var can_velocities: Array[Vector3] = []
var can_offset: Array[Vector3] = []
var old_speed := 0.0
var load := Vector2.ZERO
var load_rate := Vector2.ZERO
var gates: Array[Node3D] = []
var wig := Node3D.new()
var flight: Tween
var mic_light: Label3D
const PUNCH := Vector3(-3.39, 1.01, -0.42)
const WIG_START := Vector3(-1.1, 1.71, -1.7)

static func dress_cake(board:Node3D)->void:
	var icing:=ShaderMaterial.new()
	icing.shader=preload("res://scripts/fondant.gdshader")
	icing.set_shader_parameter("sugar",preload("res://assets/missions/Scuffs.res"))
	var stack:=[preload("res://assets/detail/FondantBase.res"),
			preload("res://assets/detail/FondantMiddle.res"),preload("res://assets/detail/FondantTop.res")]
	for i in stack.size():
		var tier:=preload("res://scripts/mission_prop.gd").mount(board,stack[i],icing,Vector3.UP*.32*i)
		if i==2:
			preload("res://scripts/mission_prop.gd").mount(tier,preload("res://assets/detail/FirstDance.res"),icing,Vector3.UP*.32)

func _piece(parent: Node3D, mesh: Mesh, at: Vector3, color: Color, lit := false) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.position = at
	piece.material_override = game.city.material(color, lit)
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(piece)
	return piece

func _ball(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 10
	mesh.rings = 5
	var piece := _piece(parent, mesh, at, color)
	piece.scale = size
	return piece

func _disc(parent: Node3D, at: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = 24
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	return _piece(parent, mesh, at, color)

func _hoop(parent: Node3D, at: Vector3, radius: float, width: float, tint: Color) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - width
	mesh.outer_radius = radius
	mesh.rings = 48
	mesh.ring_segments = 6
	return _piece(parent, mesh, at, tint, true)

func _bar(parent: Node3D, a: Vector3, b: Vector3, width: float, tint: Color, lit := false) -> MeshInstance3D:
	var piece: MeshInstance3D = game.city.block(parent, (a + b) / 2, Vector3(width, a.distance_to(b), width), tint, false, lit)
	piece.quaternion = Quaternion(Vector3.UP, a.direction_to(b))
	return piece

func _roses(parent: Node3D, at: Vector3, size: float) -> void:
	for i in 7:
		var color: Color = [PINK, PEACH, CREAM, PINK, SUN, CREAM, PINK][i]
		var pos := at + Vector3(sin(i * 2.4), cos(i * 2.4), cos(i * 3.2) * 0.45) * size * sqrt(i) * 0.54
		_ball(parent, pos, Vector3.ONE * size * 1.15, color)
		if i % 2 == 0:
			_ball(parent, pos + Vector3.UP * size * 0.48, Vector3(size * 0.62, size * 1.46, size * 0.6), LEAF).rotation.z = i * 0.67

func build(host: Node3D, course: Array) -> void:
	game = host
	add_child(arch)
	arch.position = Vector3(0, 0, -3.7)
	for side in [-1.0, 1.0]:
		var x: float = side * 3.42
		_bar(arch, Vector3(x, 0, 0), Vector3(x, 3.72, 0), 0.16, CREAM)
		_disc(arch, Vector3(x, 0.31, 0), 0.31, 0.6, SUN)
		_roses(arch, Vector3(x, 0.81, 0), 0.24)
		_roses(arch, Vector3(x, 3.76, 0), 0.37)
		_bar(arch, Vector3(x, 3.7, 0), Vector3(0, 4.35, 0), 0.18, CREAM)
		for i in 7:
			var t := float(i + 1) / 8.0
			var top := Vector3(x * t, 4.36 - t * 0.65 - sin(t * PI) * 0.65, 0)
			_ball(arch, top, Vector3.ONE * 0.17, CREAM if i % 2 else PINK)
	_roses(arch, Vector3.UP * 4.38, 0.42)
	game.city.block(arch, Vector3(0, 0.047, 3.93), Vector3(2.54, 0.008, 7.8), PINK, false)
	for side in [-1, 1]:
		game.city.block(arch, Vector3(1.19 * side, 0.054, 3.93), Vector3(0.04, 0.005, 7.8), SUN, false)
	_broadcast()
	game.cars[0].add_child(ribbons)
	for side in [-1.0, 1.0]:
		for i in 2:
			var line := Node3D.new()
			ribbons.add_child(line)
			line.position = Vector3(side * (0.33 + i * 0.33), 0.49, 2.21)
			var length := 0.74 + i * 0.43
			var end := Vector3(0, -0.34, length)
			_bar(line, Vector3.ZERO, end, 0.026, CREAM)
			_disc(line, end, 0.1, 0.23, PEACH if i == 0 else MINT).rotation.x = PI * 0.45
			cans.append(line)
			can_velocities.append(Vector3.ZERO)
			can_offset.append(end)
		_roses(ribbons, Vector3(side * 0.74, 1.07, 1.95), 0.112)
		_bar(ribbons, Vector3(side * 0.73, 1.075, 1.97), Vector3(0, 0.87, 2.34), 0.045, CREAM)
	var plaque: Node3D = game.city.block(ribbons, Vector3(0, 0.82, 2.36), Vector3(1.32, 0.34, 0.035), INK)
	var note: Label3D = game.city._sign(ribbons, "JUST FARTED", plaque.position + Vector3(0, 0, 0.024), 34, SUN)
	note.pixel_size = 0.00485
	note.outline_size = 1
	add_child(groom)
	game.art.person(groom, INK, 77, "Downtown", true)
	game.art.pause_when_hidden(groom)
	game.art.contact_shadow(groom, Vector2(0.48, 0.45))
	groom.position = Vector3(45.8, 0, -26.35)
	groom.rotation.y = PI
	_roses(groom, Vector3(0.18, 1.29, -0.18), 0.064)
	for i in 3:
		var lens := Node3D.new()
		add_child(lens)
		lenses.append(lens)
		for j in 3:
			_bar(lens, Vector3(0.48 * sin(TAU * j / 3.0), 0, 0.48 * cos(TAU * j / 3.0)), Vector3.UP * 1.28, 0.055, INK)
		game.city.block(lens, Vector3.UP * 1.48, Vector3(0.77, 0.51, 0.35), INK)
		_disc(lens, Vector3(0, 1.45, 0.26), 0.21, 0.23, CREAM).rotation.x = PI / 2
		_disc(lens, Vector3(0, 1.45, 0.395), 0.16, 0.1, INK).rotation.x = PI / 2
		game.city.block(lens, Vector3(0.25, 1.82, 0), Vector3(0.16, 0.16, 0.16), PINK, false, true)
		_hoop(lens, Vector3.UP * 0.08, 2.45, 0.09, SUN)
	game.cars[0].add_child(cake)
	cake.position = Vector3(0, 1.35, 0)
	dress_cake(cake)
	add_child(bouquet)
	_roses(bouquet, Vector3.ZERO, 0.31)
	_bar(bouquet, Vector3.DOWN * 0.72, Vector3.ZERO, 0.14, LEAF)
	_ball(bouquet, Vector3.DOWN * 0.34, Vector3(0.37, 0.19, 0.28), PINK)
	add_child(halo)
	_hoop(halo, Vector3.UP * 0.07, 1.87, 0.11, SUN)
	for i in 6:
		var a := TAU * i / 6
		var piece: Node3D = game.city.block(halo, Vector3(sin(a) * 1.48, 0.09, cos(a) * 1.48), Vector3(0.38, 0.04, 0.10), CREAM, false, true)
		piece.rotation.y = a
	for i in course.size():
		var gate := Node3D.new()
		add_child(gate)
		gate.position = course[i]
		gates.append(gate)
		var prev: Vector3 = Vector3(0, 0, -23) if i == 0 else course[i - 1]
		gate.rotation.y = atan2(prev.x - gate.position.x, prev.z - gate.position.z)
		for side in [-1, 1]:
			var base := Vector3(3.46 * side, 0, 0)
			_bar(gate, base, base + Vector3.UP * 3.4, 0.14, MINT, true)
			for j in 3:
				var end := base + Vector3(-0.68 * side, 0.8 + j * 0.9, 0)
				for d in [-1, 1]:
					_bar(gate, end, end + Vector3(0.51 * side, d * 0.32, 0), 0.19, SUN, true)
		_bar(gate, Vector3(-3.46, 0.09, 0), Vector3(3.46, 0.09, 0), 0.12, SUN, true)
	bouquet.hide()
	halo.hide()
	groom.hide()
	cake.hide()
	arch.hide()
	ribbons.hide()
	for item in lenses + gates:
		item.hide()

func _broadcast() -> void:
	var mic := Node3D.new()
	arch.add_child(mic)
	mic.position = Vector3(0.48, 0.07, 2.9)
	_disc(mic, Vector3.ZERO, 0.30, 0.095, INK)
	_disc(mic, Vector3.UP * 0.065, 0.18, 0.07, SUN)
	_disc(mic, Vector3.UP * 0.72, 0.037, 1.38, INK)
	_disc(mic, Vector3.UP * 1.16, 0.072, 0.14, SUN)
	_ball(mic, Vector3.UP * 1.58, Vector3(0.41, 0.56, 0.34), INK)
	for i in 6:
		var radius := 0.21 - 0.037 * pow(absf(i - 2.5), 1.5) * 0.45
		_disc(mic, Vector3.UP * (1.41 + i * 0.066), radius, 0.036, CREAM).scale.z = 0.86
	for side in [-1, 1]:
		var bracket := Vector3(0.235 * side, 1.28, 0)
		_bar(mic, Vector3.UP * 1.28, bracket, 0.061, SUN)
		_bar(mic, bracket, bracket + Vector3.UP * 0.32, 0.061, SUN)
	game.city.block(mic, Vector3(0, 1.03, 0), Vector3(1.14, 0.38, 0.145), INK, false)
	mic_light = game.city._sign(mic, "ON AIR", Vector3(0, 1.03, 0.08), 36, PINK)
	mic_light.pixel_size = 0.0066
	mic_light.outline_size = 1
	var table := Node3D.new()
	arch.add_child(table)
	table.global_position = PUNCH
	_disc(table, Vector3.DOWN * 0.54, 0.51, 0.89, CREAM)
	_disc(table, Vector3.DOWN * 0.18, 0.58, 0.20, PINK)
	_disc(table, Vector3.DOWN * 0.10, 0.59, 0.04, SUN)
	_ball(table, Vector3.ZERO, Vector3(0.83, 0.42, 0.83), Color("74bbea"))
	_disc(table, Vector3.UP * 0.16, 0.40, 0.11, Color("ff3d59"))
	_hoop(table, Vector3.UP * 0.20, 0.435, 0.04, CREAM)
	for i in 5:
		_disc(table, Vector3(0.26 * sin(i * 2.6), 0.221, 0.26 * cos(i * 2.6)), 0.075, 0.015, SUN)
	arch.add_child(wig)
	for i in 14:
		var h := 0.055 if i < 9 else 0.17
		var r := 0.155 if i < 9 else 0.085
		_ball(wig, Vector3(r * cos(i * 2.4), h, r * sin(i * 2.4)), Vector3.ONE * 0.21, Color("d1c3e2") if i % 2 else Color("f3ebff"))
	_ball(wig, Vector3(0, 0.29, 0), Vector3(0.30, 0.24, 0.29), Color("e3def9"))
	_ball(wig, Vector3(-0.12, 0.23, 0.08), Vector3.ONE * 0.15, PINK)

func mic_live(live: bool) -> void:
	mic_light.text = "ON AIR" if live else "OFF AIR"
	mic_light.modulate = PINK if live else MINT
	if live:
		if flight and flight.is_valid():
			flight.kill()
		_wig_arc(0.0)
	elif not flight or not flight.is_valid():
		_wig_arc(1.0)

func _wig_arc(t: float) -> void:
	wig.global_position = WIG_START.lerp(PUNCH + Vector3.UP * 0.22, t) + Vector3.UP * (8.9 * t * (1.0 - t))
	wig.rotation = Vector3(t * TAU, 0, t * TAU)

func blow_wig() -> void:
	flight = create_tween()
	flight.tween_method(_wig_arc, 0.0, 1.0, 1.22)
	flight.tween_callback(celebrate.bind(PUNCH - Vector3.UP))

func gas_burst(at: Vector3, direction: Vector3) -> void:
	var vapor:Node3D = game.acquire_cloud()
	vapor.visual_only = true
	vapor.strength = 1.48
	vapor.position = at
	vapor.release_velocity = direction * 2.2
	vapor.drift(0.,Vector3.ZERO,game.city,game.camera)

func reset_motion() -> void:
	load = Vector2.ZERO
	load_rate = Vector2.ZERO
	old_speed = 0.0
	for i in cans.size():
		can_velocities[i] = Vector3.ZERO
		can_offset[i] = Vector3(0,-0.34,0.74 + (i%2)*0.43)

func tick(seconds: float, speed: float, turn: float, dt: float) -> void:
	halo.rotation.y = seconds * 1.8
	if dt <= 0.0 or (not ribbons.visible and not cake.visible):
		return
	var car: Node3D = game.cars[0]
	var forward := float(car.get_meta("speed",0.0))
	var accel := clampf((forward-old_speed)/dt,-18.0,18.0)
	old_speed = forward
	var lateral := clampf(float(car.get_meta("yaw_rate",-turn))*forward,-14.0,14.0)
	var slices := maxi(1,ceili(minf(dt,0.25)*90.0))
	var h := minf(dt,0.25)/slices
	for slice in slices:
		# The tiers move on a damped spring loaded by both axles.
		var lean := Vector2(accel*0.012,-lateral*0.021)
		load_rate += ((lean-load)*61.0-load_rate*6.8)*h
		load += load_rate*h
		if ribbons.visible:
			for i in cans.size():
				_drag_can(i,seconds,forward,lateral,accel,h)
	if cake.visible:
		cake.rotation = Vector3(load.x,0,load.y)
		for i in 3:
			var tier := cake.get_child(i) as Node3D
			tier.position.x = -load.y*0.051*i*i
			tier.position.z = load.x*0.041*i*i
			tier.rotation.z = load.y*0.29*i

func _drag_can(i: int, seconds: float, speed: float, lateral: float, accel: float, h: float) -> void:
	var rest := Vector3(0,-0.34,0.74+float(i%2)*0.43)
	var pos := can_offset[i]
	var v := can_velocities[i]
	var load_force := Vector3(lateral,-9.81,accel+0.055*speed*absf(speed))
	v += (load_force-v*1.8)*h
	pos += v*h
	# A taut cord can pull only along its own length. Road contact
	# reflects normal speed and drags the can along the lane.
	var axis := pos.normalized()
	pos = axis*rest.length()
	v -= axis*v.dot(axis)
	if pos.y < -0.337:
		pos.y = -0.337
		var bump := maxf(0.0,sin(17.0*seconds+2.1*i))*minf(1.0,absf(speed)*0.035)
		v.y = maxf(0.0,-v.y*0.40)+bump
		v.x *= exp(-h*4.0)
		v.z += speed*0.25*h
	pos.z = maxf(pos.z,0.16)
	can_velocities[i] = v.limit_length(5.0)
	can_offset[i] = pos
	cans[i].quaternion = Quaternion(rest.normalized(),pos.normalized())

func celebrate(at: Vector3) -> void:
	var spray := CPUParticles3D.new()
	spray.amount = 44
	spray.particle_flag_rotate_y = true
	spray.lifetime = 1.68
	spray.one_shot = true
	spray.explosiveness = 0.97
	spray.direction = Vector3.UP
	spray.spread = 61.0
	spray.gravity = Vector3.DOWN * 7.2
	spray.initial_velocity_min = 2.8
	spray.initial_velocity_max = 7.3
	spray.angle_min = -160.0
	spray.angle_max = 160.0
	spray.angular_velocity_min = -490.0
	spray.angular_velocity_max = 490.0
	var chip := BoxMesh.new()
	chip.size = Vector3(0.062, 0.119, 0.012)
	var ink := StandardMaterial3D.new()
	ink.vertex_color_use_as_albedo = true
	ink.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	ink.distance_fade_min_distance = 1.6
	ink.distance_fade_max_distance = 4.0
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	chip.material = ink
	spray.mesh = chip
	spray.color_initial_ramp = Gradient.new()
	spray.color_initial_ramp.colors = PackedColorArray([PINK, SUN, MINT, CREAM])
	spray.color_initial_ramp.offsets = PackedFloat32Array([0.0,0.27,0.58,1.0])
	spray.position = at + Vector3.UP * 1.28
	add_child(spray)
	spray.finished.connect(spray.queue_free)
	spray.emitting = true
