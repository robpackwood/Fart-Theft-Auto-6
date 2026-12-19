extends Node3D

# The mic is the local origin. All of the scenery moves with the show, except
# the road gates and the portable radio on the wagon's roof.
const INK := Color("20153e")
const BLACK := Color("100f24")
const PURPLE := Color("50338a")
const PINK := Color("ff2777")
const AQUA := Color("24ffea")
const GOLD := Color("ffb726")
const WHITE := Color("fff6ce")
const RED := Color("ed4235")
const SILVER := Color("b4cee2")
const FRONT := Vector3.BACK

var game_world: Node3D
var stage := Node3D.new()
var balloon := Node3D.new()
var stereo := Node3D.new()
var gates: Array[Node3D] = []

var _cube := BoxMesh.new()
var _round := SphereMesh.new()
var _drum := CylinderMesh.new()
var _star_mesh := ArrayMesh.new()
var _materials: Dictionary = {}
var _meters: Array[Node3D] = []
var _woofers: Array[Node3D] = []
var _searchlights: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _notes: Array[Node3D] = []
var _eyes: Array[Node3D] = []
var _mascot := Node3D.new()
var _lit := StandardMaterial3D.new()
var _cup := Node3D.new()
var _lid := Node3D.new()
var _spill_time := INF
var _cast_shadows := false
const COFFEE := Vector3(0.802, 1.026, 0.004)

# The marquee and speaker cabinets travel with the microphones, outside
# the static city collision index. Reserve the space below the sign too.
# The camera's near plane can see the underside before its center hits it.
const CAMERA_RIG := [
	AABB(Vector3(-3.52, 0, -2.93), Vector3(7.04, 4.82, 0.99)),
	AABB(Vector3(-3.91, 0, -2.07), Vector3(1.78, 2.73, 1.42)),
	AABB(Vector3(2.13, 0, -2.07), Vector3(1.78, 2.73, 1.42))
]

func clear_orbit(focus: Vector3, eye: Vector3) -> Vector3:
	var origin := stage.global_position
	var from := focus - origin
	var to := eye - origin
	for fixture: AABB in CAMERA_RIG:
		if fixture.has_point(from):
			continue
		var wall: Variant = fixture.intersects_segment(from, to)
		if wall is Vector3 and from.distance_squared_to(wall) > 0.64:
			to = wall
	return origin + to

func build(game: Node3D) -> void:
	game_world = game
	_cast_shadows = game.city.sun.shadow_enabled
	_round.radial_segments = 20
	_round.rings = 10
	_drum.radial_segments = 28
	_drum.rings = 1
	_star_mesh = _star_shape()
	_lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lit.albedo_color = PINK
	stage.name = "RadioRoadshow"
	add_child(stage)
	stage.position.z = -0.5
	_build_stage()
	balloon.name = "BarryTheBean"
	stage.add_child(balloon)
	balloon.position = Vector3(0, 4.51, -2.5)
	balloon.add_child(_mascot)
	_build_bean()
	stereo.name = "CarStereo"
	game.cars[0].add_child(stereo)
	stereo.position = Vector3(0, 1.355, 0.13)
	_build_radio()
	for i in 3:
		var gate := Node3D.new()
		gate.name = "BoostGate%d" % (i + 1)
		add_child(gate)
		gates.append(gate)
		_build_gate(gate, i)
		_batch(gate)
	_batch(stage)
	_batch(stereo)
	_batch(_mascot)
	tick(0.0, 0.0)

func _finish(tint: Color, neon: bool, finish := -1) -> Material:
	var style := finish
	if style < 0:
		if neon or tint not in [INK,BLACK,PURPLE,SILVER,GOLD]:
			style = 4 if neon else 5
		else:
			style = 2 if tint == GOLD or tint == SILVER else 0
	var key := Vector2i(tint.to_rgba32(),style)
	if not _materials.has(key):
		if style < 4:
			var shader := ShaderMaterial.new()
			shader.shader = preload("res://scripts/roadshow_finish.gdshader")
			shader.set_shader_parameter("tint",tint)
			shader.set_shader_parameter("surface",style)
			shader.set_shader_parameter("grain",preload("res://scripts/material_grain.gd").grain())
			_materials[key] = shader
		else:
			var mat := StandardMaterial3D.new()
			mat.albedo_color = tint
			mat.roughness = 0.32 if tint == RED else 0.62
			if neon:
				mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_materials[key] = mat
	return _materials[key]

func _part(parent: Node3D, mesh: Mesh, at: Vector3, size: Vector3, tint: Color, neon := false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = at
	m.scale = size
	m.material_override = _finish(tint, neon)
	# Only solid silhouettes belong in the sun cascades. The signs include
	# many tiny bulbs and transparent beams that should never block the sun.
	var solid := (mesh == _cube and size.length_squared() > 0.31) or (mesh == _drum and size.y > 0.19 and size.x > 0.076)
	solid = solid or (mesh == _round and size.length_squared() > 0.38) or parent == _cup
	if not _cast_shadows or neon or not solid:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m

func _box(parent: Node3D, at: Vector3, size: Vector3, tint: Color, neon := false) -> MeshInstance3D:
	return _part(parent, _cube, at, size, tint, neon)

func _orb(parent: Node3D, at: Vector3, size: Vector3, tint: Color, neon := false) -> MeshInstance3D:
	return _part(parent, _round, at, size, tint, neon)

func _rod(parent: Node3D, a: Vector3, b: Vector3, radius: float, tint: Color, neon := false) -> MeshInstance3D:
	var size := Vector3(radius * 2.0, a.distance_to(b) * 0.5, radius * 2.0)
	var rod := _part(parent, _drum, (a + b) * 0.5, size, tint, neon)
	rod.quaternion = Quaternion(Vector3.UP, a.direction_to(b))
	return rod

func _disc(parent: Node3D, at: Vector3, radius: float, depth: float, tint: Color, neon := false) -> MeshInstance3D:
	return _rod(parent, at - FRONT * depth * 0.5, at + FRONT * depth * 0.5, radius, tint, neon)

func _text(parent: Node3D, words: String, at: Vector3, size: float, tint: Color) -> Label3D:
	var text := Label3D.new()
	text.text = words
	text.position = at
	text.font = preload("res://scripts/press.gd").typeface(true)
	text.font_size = 96
	text.pixel_size = size / 96.0
	text.outline_size = 3
	text.outline_modulate = BLACK
	text.modulate = tint
	text.double_sided = false
	text.visibility_range_end = 78.0
	parent.add_child(text)
	return text

func _star_shape() -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var contour: Array[Vector3] = []
	for i in 10:
		var a := i * PI / 5.0
		contour.append(Vector3(sin(a), cos(a), 0.0) * (1.0 if i % 2 == 0 else 0.49))
	for i in 10:
		var p := contour[i]
		var q := contour[(i + 1) % 10]
		var h := FRONT * 0.14
		for point: Vector3 in [FRONT * 0.26, p + h, q + h, -h, q - h, p - h,
				p + h, p - h, q - h, q - h, q + h, p + h]:
			mesh.add_vertex(point)
	mesh.generate_normals()
	return mesh.commit()

func _star(parent: Node3D, at: Vector3, radius: float) -> void:
	_part(parent, _star_mesh, at, Vector3.ONE * radius, INK)
	_part(parent, _star_mesh, at + FRONT * radius * 0.16, Vector3.ONE * radius * 0.85, GOLD, true)
	_part(parent, _star_mesh, at + FRONT * radius * 0.26, Vector3.ONE * radius * 0.47, WHITE, true)

func _speaker(parent: Node3D, at: Vector3, radius: float, color: Color) -> void:
	_disc(parent, at, radius, 0.12 * radius, color, true)
	_disc(parent, at + FRONT * radius * 0.07, radius * 0.90, radius * 0.085, BLACK)
	_disc(parent, at + FRONT * radius * 0.12, radius * 0.73, radius * 0.045, PURPLE).material_override = _finish(PURPLE,false,1)
	var cone := Node3D.new()
	parent.add_child(cone)
	cone.position = at + FRONT * radius * 0.16
	_orb(cone, Vector3.ZERO, Vector3(1.27, 1.27, 0.20) * radius, INK).material_override = _finish(INK,false,1)
	_disc(cone, FRONT * radius * 0.098, radius * 0.38, radius * 0.064, color, true)
	_orb(cone, FRONT * radius * 0.14, Vector3(0.57, 0.57, 0.29) * radius, BLACK)
	_woofers.append(cone)

func _equalizer(parent: Node3D, at: Vector3, width: float, height: float, count: int) -> void:
	for i in count:
		var channel := Node3D.new()
		parent.add_child(channel)
		channel.position = at + Vector3.RIGHT * width * ((i + 0.5) / count - 0.5)
		_meters.append(channel)
		var stripe := Vector3(width * 0.72 / count, height * 0.82, 0.016)
		_box(channel, Vector3.UP * height * 0.41, stripe, AQUA if i % 3 else GOLD, true)
		_box(channel, Vector3.UP * height * 0.94, stripe * Vector3(1, 0.14, 1), PINK, true)

func _light(parent: Node3D, at: Vector3, extent: Vector2, color: Color, strength: float, floating := false) -> void:
	var mesh := QuadMesh.new()
	mesh.size = extent
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/festival_light.gdshader")
	mat.set_shader_parameter("tint",color)
	mat.set_shader_parameter("power",strength)
	mat.set_shader_parameter("halo",floating)
	var glow := _part(parent,mesh,at,Vector3.ONE,color)
	glow.material_override = mat
	if not floating:
		glow.rotation.x = -PI*0.5

func _contact(center: Vector3, extent: Vector2) -> void:
	var patch := QuadMesh.new()
	patch.size = extent
	var shade := ShaderMaterial.new()
	shade.shader = preload("res://scripts/contact_shadow.gdshader")
	var node := _part(stage,patch,center,Vector3.ONE,BLACK)
	node.material_override = shade
	node.rotation.x = -PI*0.5

func _build_stage() -> void:
	# Thin printed floor mat, with concentric rings marking the live mic.
	for i in 4:
		var radius: float = [2.40, 2.32, 1.92, 1.85][i]
		var tint: Color = [AQUA, INK, GOLD, PURPLE][i]
		var slab := _rod(stage, Vector3.UP * 0.032, Vector3.UP * (0.047 + 0.003 * i), radius, tint, i % 2 == 0)
		if i == 3:
			slab.material_override = _finish(PURPLE,false,3)
	for i in 18:
		var a := TAU * i / 18
		_box(stage, Vector3(sin(a) * 2.13, 0.057, cos(a) * 2.13), Vector3(0.22, 0.014, 0.063), PINK if i % 2 else WHITE, true).rotation.y = a
	_contact(Vector3(0,0.031,-0.2),Vector2(6.6,6.5))
	_contact(Vector3(0,0.062,0.06),Vector2(1.1,1.30))
	_build_mic()
	var banner := Vector3(0, 3.33, -2.50)
	_box(stage, banner, Vector3(5.94, 2.43, 0.40), BLACK)
	_box(stage, banner + FRONT * 0.145, Vector3(5.82, 2.40, 0.20), PINK, true)
	var display := QuadMesh.new()
	display.size = Vector2(5.74, 2.32)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/show_screen.gdshader")
	mat.set_shader_parameter("artwork",preload("res://assets/buns-marquee.png"))
	_part(stage,display,banner+FRONT*0.26,Vector3.ONE,INK).material_override = mat
	for s: float in [-1.0, 1.0]:
		var light := PINK if s < 0 else AQUA
		for j in 13:
			_orb(stage,banner+Vector3(s*(j+0.5)*0.216,1.22,0.24),Vector3.ONE*0.073,WHITE,true)
		_star(stage,banner+Vector3(3.16*s,0.49,0.32),0.72)
		_light(stage,banner+Vector3(3.16*s,0.49,0.56),Vector2(2.8,2.8),GOLD,0.61,true)
		_light(stage,Vector3(s*2.64,0.089,-0.81),Vector2(4.8,4.35),light,0.83)
		_equalizer(stage,Vector3(s*3.16,2.39,-2.18),0.62,0.87,5)
		var pillar := Vector3(3.02 * s, 0, -2.50)
		for j: float in [-1.0, 1.0]:
			var foot := pillar + Vector3.RIGHT * j * 0.22
			_rod(stage, foot, foot + Vector3.UP * 3.92, 0.069, SILVER)
		for j in 6:
			var offset := Vector3.RIGHT * (0.22 if j % 2 else -0.22)
			_rod(stage, pillar + offset + Vector3.UP * j * 0.49, pillar - offset + Vector3.UP * (j + 1) * 0.49, 0.038, PURPLE)
		var cabinet := Vector3(3.04 * s, 1.23, -1.37)
		for corner: float in [-1.0,1.0]:
			for level: float in [-1.0,1.0]:
				var bracket := cabinet + Vector3(0.637*corner, level*1.16,0.43)
				_box(stage,bracket,Vector3(0.12,0.16,0.17),SILVER)
				_disc(stage,bracket+FRONT*0.09,0.033,0.016,INK)
		_light(stage,cabinet+Vector3(0,-0.50,0.66),Vector2.ONE*2.46,light,0.35,true)
		_box(stage, cabinet, Vector3(1.34, 2.45, 0.88), INK)
		_box(stage, cabinet + FRONT * 0.43, Vector3(1.23, 2.32, 0.084), BLACK)
		for edge: float in [-1.0, 1.0]:
			_box(stage, cabinet + Vector3(0.62 * edge, 0, 0.473), Vector3(0.028, 2.25, 0.031), light, true)
			_box(stage, cabinet + Vector3(0.63 * edge, 1.18, 0), Vector3(0.107, 0.12, 0.90), SILVER)
		_speaker(stage, cabinet + Vector3(0, -0.507, 0.50), 0.542, light)
		_speaker(stage, cabinet + Vector3(0, 0.54, 0.50), 0.391, GOLD)
		_contact(Vector3(3.04*s,0.048,-1.28),Vector2(3.0,2.25))
		_contact(Vector3(s*2.85,0.048,0.93),Vector2(1.6,1.44))
		_spotlight(Vector3(s * 2.85, 0.37, 0.93), light)

func _build_mic() -> void:
	_rod(stage, Vector3.UP * 0.06, Vector3.UP * 0.136, 0.31, BLACK)
	_rod(stage, Vector3.UP * 0.14, Vector3.UP * 1.42, 0.047, SILVER)
	_rod(stage, Vector3.UP * 1.24, Vector3.UP * 1.40, 0.085, GOLD)
	_orb(stage, Vector3.UP * 1.62, Vector3(0.43, 0.62, 0.39), BLACK)
	for i in 7:
		var level := (i - 3) * 0.068
		var r := 0.223 - level * level * 1.21
		_rod(stage, Vector3.UP * (1.60 + level), Vector3.UP * (1.638 + level), r, GOLD)
	for s: float in [-1, 1]:
		var bracket := Vector3(s * 0.25, 1.29, 0)
		_rod(stage, Vector3.UP * 1.29, bracket, 0.035, GOLD)
		_rod(stage, bracket, bracket + Vector3.UP * 0.32, 0.035, GOLD)
	_box(stage, Vector3.UP * 1.012, Vector3(1.12, 0.356, 0.175), INK)
	_disc(stage, Vector3(-0.397, 1.01, 0.096), 0.077, 0.02, PINK, true).material_override = _lit
	_text(stage, "LIVE", Vector3(0.091, 1.01, 0.103), 0.31, WHITE)

func _spotlight(at: Vector3, tint: Color) -> void:
	_rod(stage, at - Vector3.UP * 0.35, at - Vector3.UP * 0.18, 0.36, BLACK)
	var pivot := Node3D.new()
	stage.add_child(pivot)
	pivot.position = at
	_searchlights.append(pivot)
	_rod(pivot, Vector3.DOWN * 0.21, Vector3.UP * 0.24, 0.225, PURPLE)
	_rod(pivot, Vector3.UP * 0.23, Vector3.UP * 0.28, 0.20, tint, true)
	var beam := CylinderMesh.new()
	beam.bottom_radius = 0.18
	beam.top_radius = 0.73
	beam.height = 4.6
	beam.radial_segments = 16
	beam.cap_top = false
	beam.cap_bottom = false
	var cone := _part(pivot, beam, Vector3.UP * 2.58, Vector3.ONE, tint)
	var glow := ShaderMaterial.new()
	glow.shader = preload("res://scripts/festival_light.gdshader")
	glow.set_shader_parameter("tint",tint)
	glow.set_shader_parameter("beam",true)
	cone.material_override = glow
	_light(pivot,Vector3.UP * 0.34,Vector2.ONE*2.74,tint,1.17,true)

func _bean_mesh() -> ArrayMesh:
	# Bend a smooth ellipsoid into the profile of a kidney bean. Preserve the
	# rounded highlights by rotating the normals with the local bend.
	var sphere := SphereMesh.new()
	sphere.radial_segments = 44
	sphere.rings = 32
	var arrays := sphere.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in verts.size():
		var v := verts[i]
		var t := v.y * 2.0
		var bend := t * t * 0.58 + 0.084 * t - 0.154
		var taper := 1.0 - 0.08 * t + 0.32 * t * t
		verts[i] = Vector3(v.x * 1.99 * taper + bend, v.y * 2.83 + 1.70, v.z * 1.88)
		var n := normals[i]
		var slope := 1.16 * t + 0.084 + v.x * 1.99 * (0.64 * t - 0.08)
		var nx := n.x / (0.995 * taper)
		normals[i] = Vector3(nx, (n.y - nx * slope) / 1.415, n.z / 0.94).normalized()
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func _build_bean() -> void:
	var bean := _part(_mascot, _bean_mesh(), Vector3.ZERO, Vector3.ONE, RED)
	if _cast_shadows:
		bean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var vinyl := ShaderMaterial.new()
	vinyl.shader = preload("res://scripts/mascot.gdshader")
	bean.material_override = vinyl
	var smile := Vector3(-0.08, 1.47, 0.91)
	_orb(_mascot, smile, Vector3(0.83, 0.53, 0.16), BLACK).rotation.z = 0.11
	_orb(_mascot, smile + Vector3(0.06, -0.134, 0.064), Vector3(0.43, 0.188, 0.067), PINK)
	_box(_mascot, smile + Vector3(-0.10, 0.13, 0.064), Vector3(0.31, 0.14, 0.064), WHITE).rotation.z = 0.09
	for s: float in [-1.0, 1.0]:
		var eye := Node3D.new()
		_mascot.add_child(eye)
		eye.position = Vector3(-0.105 + s * 0.31, 2.05 + s * 0.041, 0.829)
		_eyes.append(eye)
		_orb(eye, Vector3.ZERO, Vector3(0.555, 0.664, 0.335), WHITE)
		_orb(eye, Vector3(-s * 0.067, -0.008, 0.136), Vector3(0.249, 0.365, 0.161), BLACK)
		_orb(eye, Vector3(-s * 0.067 - 0.042, 0.077, 0.204), Vector3.ONE * 0.073, WHITE, true)
		_orb(_mascot, eye.position + Vector3(0.031, 0.406, -0.09 + s * 0.067), Vector3(0.387, 0.111, 0.136), INK).rotation.z = -s * 0.32
		_orb(_mascot, Vector3(-0.113 + s * 0.625, 1.687, 0.765 - 0.047 * s), Vector3(0.289, 0.162, 0.12), PINK)
		# DJ cans with a gold button, and inflated white trainers.
		var ear := Vector3(-0.07 + s * 0.964, 2.13, 0)
		_orb(_mascot, ear, Vector3(0.49, 0.87, 0.75), INK)
		_orb(_mascot, ear + Vector3.RIGHT * s * 0.129, Vector3(0.38, 0.68, 0.58), AQUA, true)
		_orb(_mascot, ear + Vector3.RIGHT * s * 0.235, Vector3(0.24, 0.54, 0.48), PURPLE)
		var shoe := Vector3(0.26 + s * 0.425, 0.24, 0.21)
		_rod(_mascot, shoe, shoe + Vector3.UP * 0.39, 0.12, INK)
		_orb(_mascot, shoe, Vector3(0.746, 0.45, 0.92), WHITE)
		_orb(_mascot, shoe - Vector3.UP * 0.12, Vector3(0.78, 0.24, 0.95), INK)
		_orb(_mascot, shoe + Vector3(0, -0.021, 0.441), Vector3(0.48, 0.071, 0.072), GOLD)
		var arm := Node3D.new()
		arm.position = Vector3(-0.08 + s * 0.84, 1.45, 0)
		_mascot.add_child(arm)
		_arms.append(arm)
		var elbow := Vector3(0.63 * s, -0.067, 0.16)
		var fist := Vector3(s * 1.02, 0.655, 0.39)
		_rod(arm, Vector3.ZERO, elbow, 0.138, RED)
		_orb(arm, elbow, Vector3.ONE * 0.282, RED)
		_rod(arm, elbow, fist, 0.136, RED)
		_rod(arm, elbow.lerp(fist, 0.54), elbow.lerp(fist, 0.75), 0.209, GOLD)
		_orb(arm, fist, Vector3(0.62, 0.60, 0.55), WHITE)
		_orb(arm, fist + Vector3(-s * 0.22, 0.222, 0.062), Vector3(0.233, 0.485, 0.30), WHITE).rotation.z = s * 0.39
		for i in 3:
			_orb(arm, fist + Vector3(s * 0.12, (i - 1) * 0.133, 0.166), Vector3(0.464, 0.185, 0.296), WHITE)
	# A jaunty five-point inflatable crown with each inflated tip capped.
	var crown := Node3D.new()
	crown.position = Vector3(0.37, 2.94, 0)
	crown.rotation.z = -0.21
	_mascot.add_child(crown)
	_rod(crown, Vector3.ZERO, Vector3.UP * 0.312, 0.609, GOLD)
	_rod(crown, Vector3.UP * 0.081, Vector3.UP * 0.169, 0.628, PINK, true)
	for i in 5:
		var angle := TAU * i / 5.0
		var axis := Vector3(sin(angle), 0, cos(angle))
		var point := axis * 0.73 + Vector3.UP * (0.79 if i else 0.94)
		var mesh := CylinderMesh.new()
		mesh.bottom_radius = 0.307
		mesh.top_radius = 0.044
		mesh.radial_segments = 8
		var root := axis * 0.386 + Vector3.UP * 0.22
		mesh.height = root.distance_to(point)
		var tip := _part(crown, mesh, (root + point) * 0.5, Vector3.ONE, GOLD)
		tip.quaternion = Quaternion(Vector3.UP, root.direction_to(point))
		_orb(crown, point, Vector3.ONE * 0.20, WHITE, true)
	_star(crown, Vector3(0, 0.22, 0.65), 0.271)
	_batch(crown)

func _build_radio() -> void:
	var center := Vector3(0, 0.64, 0.0)
	var back := center + FRONT * 0.31
	_box(stereo, center, Vector3(1.88, 0.78, 0.57), INK)
	_box(stereo, back - FRONT * 0.031, Vector3(1.79, 0.69, 0.098), GOLD)
	_box(stereo, center - FRONT * 0.29, Vector3(1.73, 0.56, 0.042), PURPLE)
	for s: float in [-1.0, 1.0]:
		# Clamped rails sink slightly into the curved roof at all four feet.
		var mount := Vector3(s * 0.47, 0.125, 0.0)
		_box(stereo,mount,Vector3(0.128,0.255,0.63),BLACK)
		_box(stereo,mount+FRONT*0.318,Vector3(0.09,0.143,0.026),SILVER)
		_box(stereo,mount-FRONT*0.318,Vector3(0.09,0.143,0.026),SILVER)
		_box(stereo,Vector3(s*0.47,0,0),Vector3(0.174,0.085,0.88),BLACK)
		for axis: float in [-1.0,1.0]:
			_box(stereo,Vector3(s*0.47,-0.082,axis*0.284),Vector3(0.173,0.171,0.196),BLACK)
		var grill := center+Vector3(0.612*s,0,-0.322)
		for rib in 7:
			_box(stereo,grill+Vector3.UP*(rib-3)*0.066,Vector3(0.338,0.032,0.027),BLACK)
		_box(stereo,center+Vector3(0.935*s,0,0),Vector3(0.035,0.286,0.370),BLACK)
		for rib in 4:
			_box(stereo,center+Vector3(0.954*s,rib*0.061-0.092,0),Vector3(0.013,0.026,0.310),PURPLE)
		_box(stereo, center + Vector3(s * 0.845, 0.09, 0), Vector3(0.096, 0.63, 0.60), PINK)
		_speaker(stereo, back + Vector3(0.54 * s, -0.015, 0.044), 0.293, AQUA if s > 0 else PINK)
		_box(stereo, center + Vector3(s * 0.56, 0.504, 0), Vector3(0.081, 0.24, 0.108), SILVER)
	_box(stereo, center + Vector3.UP * 0.64, Vector3(1.198, 0.093, 0.146), BLACK)
	var face := Node3D.new()
	stereo.add_child(face)
	face.position = center + Vector3.FORWARD*0.325
	face.rotation.y = PI
	_box(face, Vector3.ZERO, Vector3(0.81,0.39,0.033),BLACK)
	_box(face, Vector3.UP*0.154,Vector3(0.72,0.017,0.052),AQUA,true)
	_text(face,"97.3 FM",FRONT*0.032,0.179,WHITE)
	_box(face, Vector3.DOWN*0.147,Vector3(0.72,0.017,0.052),PINK,true)
	_batch(face)
	var aerial := center + Vector3(-0.81, 0.383, -0.103)
	var tip := aerial + Vector3(-0.312, 0.58, 0)
	_rod(stereo, aerial, tip, 0.018, SILVER)
	_orb(stereo, tip, Vector3.ONE * 0.078, PINK, true)
	_box(stereo, back + FRONT * 0.033, Vector3(0.476, 0.50, 0.044), BLACK)
	_text(stereo, "97.3", back + Vector3(0, 0.092, 0.069), 0.167, WHITE)
	_equalizer(stereo, back + Vector3(0, -0.19, 0.074), 0.39, 0.16, 6)
	for i in 5:
		_box(stereo, center + Vector3((i - 2) * 0.103, 0.44, 0.134), Vector3(0.084, 0.11, 0.15), PINK if i == 0 else WHITE)
	# Len's coffee rides on the boombox. The lid stays for his punchline.
	stereo.add_child(_cup)
	_cup.position = COFFEE
	var paper := CylinderMesh.new()
	paper.top_radius = 0.157
	paper.bottom_radius = 0.117
	paper.height = 0.372
	_part(_cup, paper, Vector3.UP * 0.186, Vector3.ONE, RED)
	_rod(_cup, Vector3.UP * 0.114, Vector3.UP * 0.251, 0.15, WHITE)
	_rod(_cup, Vector3.UP * 0.369, Vector3.UP * 0.375, 0.148, Color("402037"))
	_star(_cup, Vector3(0, 0.18, 0.155), 0.112)
	stereo.add_child(_lid)
	_lid.position = COFFEE + Vector3.UP * 0.37
	_rod(_lid, Vector3.ZERO, Vector3.UP * 0.045, 0.181, WHITE)
	_rod(_lid, Vector3.UP * 0.044, Vector3.UP * 0.084, 0.152, WHITE)
	_orb(_lid, Vector3(0, 0.083, 0.105), Vector3(0.084, 0.01, 0.041), BLACK)

func reset_coffee(beat: int) -> void:
	_spill_time = INF if beat < 3 else -2.0
	_cup.visible = beat < 3
	_cup.position = COFFEE
	_cup.rotation = Vector3.ZERO
	_lid.position = COFFEE + (Vector3.UP * 0.37 if beat < 3 else Vector3(-0.039, 0, 0.095))
	_lid.rotation = Vector3.ZERO

func _coffee(seconds: float, power: float) -> void:
	if is_inf(_spill_time):
		if not balloon.visible:
			return
		if gates[0].visible:
			if power < 0.80:
				return
			_spill_time = seconds
		else:
			# The player may be resuming at the stage after the driving leg.
			_spill_time = seconds - 1.0 if power < 0.80 else seconds
	var t := clampf(seconds - _spill_time, 0.0, 1.0)
	if _cup.visible:
		var ride: Node3D = game_world.cars[0]
		var release := Vector3(3.86,3.12,1.46-float(ride.get_meta("speed",0.0)))
		game_world.debris.toss(_cup,ride.basis*release,Vector3(10.5,-2.6,-11.7),0.14,0.45,1.21)
	var fall := clampf(t * 1.57, 0.0, 1.0)
	_lid.position = COFFEE + Vector3(-0.039 * fall, 0.37 * (1.0 - fall) + sin(fall * PI) * 0.37, 0.095 * fall)
	_lid.rotation.x = TAU * fall

func _build_gate(gate: Node3D, index: int) -> void:
	var tint: Color = [AQUA, PINK, GOLD][index]
	var header := Vector3(0, 3.90, 0)
	_box(gate, header, Vector3(6.97, 0.29, 0.21), INK)
	_box(gate, header + FRONT * 0.105, Vector3(6.96, 0.11, 0.057), tint, true)
	_box(gate, header, Vector3(5.48, 0.97, 0.38), tint, true)
	_box(gate, header + FRONT * 0.19, Vector3(5.36, 0.83, 0.094), INK)
	_text(gate, "FART BOOST", header + FRONT * 0.259, 0.703, WHITE)
	_box(gate, Vector3.UP * 0.061, Vector3(6.85, 0.044, 0.176), tint, true)
	for s: float in [-1.0, 1.0]:
		var side := Vector3(s * 3.414, 0, 0)
		_rod(gate, side, side + Vector3.UP * 0.32, 0.37, BLACK)
		_rod(gate, side, side + Vector3.UP * 3.96, 0.139, INK)
		_rod(gate, side + FRONT * 0.103, side + FRONT * 0.103 + Vector3.UP * 3.96, 0.054, tint, true)
		for j in 3:
			var middle := side + Vector3(-s * 0.56, j * 0.899 + 0.811, 0.176)
			for dy: float in [-0.31, 0.31]:
				_rod(gate, middle, middle + Vector3(s * 0.518, dy, 0), 0.09, GOLD if index != 2 else AQUA, true)
		var note := Node3D.new()
		note.position = side + Vector3(0, 3.88, 0.183)
		gate.add_child(note)
		_notes.append(note)
		_disc(note, Vector3.ZERO, 0.622, 0.11, INK)
		_disc(note, FRONT * 0.068, 0.565, 0.042, tint, true)
		_orb(note, Vector3(-0.118, -0.219, 0.095), Vector3(0.477, 0.316, 0.113), BLACK).rotation.z = 0.21
		_box(note, Vector3(0.064, 0.06, 0.113), Vector3(0.117, 0.612, 0.056), BLACK)
		_box(note, Vector3(0.201, 0.251, 0.112), Vector3(0.377, 0.143, 0.051), BLACK).rotation.z = -0.34

# Keep the stationary trim and lightbulbs in a handful of draws. Each animated
# part has its own pivot and survives the batching of its parent unchanged.
func _batch(parent: Node3D) -> void:
	var groups: Dictionary = {}
	for obj in parent.get_children():
		if obj is MeshInstance3D:
			var key := Vector3i(obj.mesh.get_instance_id(), obj.material_override.get_instance_id(), obj.cast_shadow)
			if not groups.has(key):
				groups[key] = []
			groups[key].append(obj)
	for group: Array in groups.values():
		if group.size() < 3:
			continue
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = group[0].mesh
		batch.instance_count = group.size()
		var combined := MultiMeshInstance3D.new()
		combined.multimesh = batch
		combined.material_override = group[0].material_override
		combined.cast_shadow = group[0].cast_shadow
		parent.add_child(combined)
		for i in group.size():
			batch.set_instance_transform(i, group[i].transform)
			group[i].free()

func tick(seconds: float, power: float) -> void:
	if is_inf(_spill_time) or seconds - _spill_time < 1.1 or _cup.visible:
		_coffee(seconds, power)
	var beat := pow(maxf(0.0, cos(seconds * TAU * 2.0)), 4.0)
	var energy := 0.26 + 0.74 * clampf(power, 0.0, 1.0)
	for i in _meters.size():
		var level := 0.5 + 0.5 * sin(seconds * 13.0 + i * 1.62)
		_meters[i].scale.y = 0.18 + (level * 0.62 + beat * 0.20) * (0.45 + 0.55 * energy)
	for cone in _woofers:
		cone.scale = Vector3.ONE * (1.0 + 0.24 * beat * energy)
	for i in _notes.size():
		_notes[i].rotation.z = 0.28 * sin(seconds * 4.0 + PI * i)
		_notes[i].scale = Vector3.ONE * (1.0 + 0.071 * beat)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_searchlights[i].rotation = Vector3(-0.41, 0, side * (0.29 + 0.33 * sin(seconds * 1.85 + i)))
		_arms[i].rotation.z = side * (0.17 + 0.37 * sin(seconds * 3.86 + PI * i))
		_eyes[i].scale.y = 1.0 - 0.91 * smoothstep(0.994, 1.0, sin(seconds * 2.01))
	_mascot.rotation.z = sin(seconds * 2.14) * 0.062
	_mascot.position.y = (0.081 + 0.068 * sin(seconds * 2.30)) * energy
	_lit.albedo_color = PINK.lerp(WHITE, beat * 0.84)
