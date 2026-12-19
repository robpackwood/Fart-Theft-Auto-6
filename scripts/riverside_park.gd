extends RefCounted

# The west block is a public garden. Its east neighbour has an open drive
# aisle between two rows of stalls. Coordinates are in metres, east/south.
const GARDEN := Vector2(184, 46)
const LOT := Vector2(230, 46)
const STALLS := 8
const PITCH := 3.3
const AISLE := 4.2
const DEPTH := 5.8
const POCKET := 4.98
const LOOP := 10.7
const CREAM := Color("fff2c9")
const GREEN := Color("12564a")
const COPPER := Color("328782")
const BRASS := Color("ebb353")
const IRON := Color("26373c")
const TILE := Color("b55a37")
const PAINT := Color("fff5db")
var _city: Node3D

static func owns(block: Vector2i) -> bool:
	return block.y == 1 and block.x in [4,5]

static func on_site(p: Vector2) -> bool:
	return p.x >= 161.0 and p.x <= 253.0 and p.y >= 23.0 and p.y <= 69.0

# Keep the incoming and outgoing tangents perpendicular while the driver
# merges. The turn itself starts from the outside lane clear of through cars.
static func turn_target(at: Vector3, corner: Vector3, incoming: Vector3, outgoing: Vector3) -> Vector3:
	var along := (corner-at).dot(incoming)
	var shift := POCKET - (23.0-absf(corner.z-GARDEN.y))
	return corner + outgoing * shift * (1.0-smoothstep(17.0,32.0,along))

static func stall(index: int) -> Vector3:
	var side := -1.0 if index < STALLS else 1.0
	var x := LOT.x + (index % STALLS - (STALLS-1)*0.5) * PITCH
	return Vector3(x, 0, LOT.y + side * (AISLE + DEPTH*0.5))

static func surface(p: Vector2, wet: bool) -> int:
	var local := p - (GARDEN if p.x < 207.0 else LOT)
	var side := absf(local.x)
	var end := absf(local.y)
	var before := 23.0 + local.x * signf(local.y)
	var width := 4.4 + 2.3 * (1.0-smoothstep(22.0,36.0,before))
	var parking := p.x > 207.0 and (end < AISLE or (side < 14.4 and end < AISLE+DEPTH))
	if parking or side > 18.6 or end > 23.0-width:
		return 2 if wet else 0
	if side > 16.0 or end > 20.4-width:
		return 0
	if p.x < 207.0:
		var radius := local.length()
		if minf(side,end)<1.3 or radius<4.8 or absf(radius-LOOP)<1.1:
			return 0
	elif end < 12.2 or side > 14.4:
		return 0
	return 1

func build(city: Node3D) -> void:
	_city = city
	city.island.parks[Vector2i(4,1)] = true
	city.island.parks[Vector2i(5,1)] = true
	var garden := _site("RiversidePark", GARDEN)
	_walkways(garden)
	_bandstand(garden)
	_fountain(garden)
	_gate(garden,Vector3(-14.6,0,0),-PI*0.5,"RIVER WALK")
	_gate(garden,Vector3(14.6,0,0),PI*0.5,"PUBLIC PARKING")
	_gate(garden,Vector3(0,0,13.8),0.0,"SOUTH GATE")
	_groves(garden)
	_finish(garden)
	var lot := _site("PublicParking", LOT)
	_parking(lot)
	_finish(lot)

func _site(title: String, center: Vector2) -> Node3D:
	var root := Node3D.new()
	root.name = title
	root.position = Vector3(center.x,0,center.y)
	_city.add_child(root)
	return root

func _frame(parent: Node3D, at: Vector3, angle: float, title: String) -> Node3D:
	var frame := Node3D.new()
	frame.position = at
	frame.rotation.y = angle
	frame.name = title
	parent.add_child(frame)
	return frame

func _post(root: Node3D, at: Vector3, width: float, height: float) -> void:
	_city.obstacle(root,at,Vector2.ONE*width)
	_city.register_camera_prop(root,at+Vector3.UP*height*0.5, Vector3(width,height,width))

func _drum(root: Node3D, y: float, h: float, base: float, cap: float, finish: Material, sides:=8) -> MeshInstance3D:
	var cylinder := CylinderMesh.new()
	cylinder.radial_segments = sides
	cylinder.rings = 1
	cylinder.top_radius = cap
	cylinder.bottom_radius = base
	cylinder.height = h
	var part := MeshInstance3D.new()
	part.mesh = cylinder
	part.position.y = y
	part.rotation.y = PI/sides
	part.material_override = finish
	root.add_child(part)
	return part

func _ring(root: Node3D, radius: float, width: float, y: float, finish: Material) -> void:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_normal(Vector3.UP)
	mesh.set_tangent(Plane(Vector3.RIGHT,1))
	for i in 97:
		var normal := Vector3.BACK.rotated(Vector3.UP, TAU * i / 96.0)
		for side: float in [-0.5,0.5]:
			var p := normal*(radius+width*side)
			mesh.set_uv(Vector2(p.x,p.z))
			mesh.add_vertex(p)
		if i > 0:
			for k: int in [0,2,1,2,3,1]:
				mesh.add_index((i-1)*2+k)
	var band := MeshInstance3D.new()
	band.mesh = mesh.commit()
	band.material_override = finish
	band.position.y = y
	band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(band)

func _walkways(root: Node3D) -> void:
	var tile: Material = _city.material(TILE)
	_city.block(root,Vector3(0,-0.022,0),Vector3(35.5,0.026,2.6),CREAM,false).material_override = _city.park_paving
	_city.block(root,Vector3(0,-0.018,0),Vector3(2.6,0.026,30.6),CREAM,false).material_override = _city.park_paving
	_ring(root,LOOP,2.2,0,_city.park_paving)
	for offset: float in [-1.03,1.03]:
		_ring(root,LOOP+offset,0.14,0.008,tile)
	_drum(root,-0.008,0.026,4.8,4.8,_city.park_paving,64)
	_ring(root,4.62,0.26,0.012,tile)
	_ring(root,2.55,0.12,0.012,_city.material(GREEN))
	_ring(root,2.38,0.05,0.012,_city.material(BRASS))
	for i in 4:
		var arm := _frame(root,Vector3.ZERO,i*PI*0.5,"Promenade")
		for s: float in [-1.0,1.0]:
			_city.block(arm,Vector3(1.23*s,-0.009,7.06),Vector3(0.14,0.018,4.96),TILE,false)
			var length := 3.35 if i%2 == 0 else 5.66
			_city.block(arm,Vector3(1.23*s,-0.009,11.8+length*0.5),Vector3(0.14,0.018,length),TILE,false)

func _bandstand(root: Node3D) -> void:
	var stage := _frame(root,Vector3.ZERO,0.0,"CopperBandstand")
	var patina: Material = _city._static_enamel(COPPER,0.51,0.39)
	var gilt: Material = _city._static_enamel(BRASS,0.28,0.66)
	_drum(stage,3.03,0.16,4.05,4.13,_city.material(CREAM))
	_drum(stage,3.155,0.1,4.2,4.2,gilt)
	_drum(stage,3.99,1.58,4.19,0.82,patina)
	_drum(stage,4.8,0.13,0.88,0.92,gilt)
	_drum(stage,5.1,0.58,0.66,0.66,_city.material(CREAM,true))
	_drum(stage,5.38,0.125,0.94,0.97,gilt)
	_drum(stage,5.73,0.62,1.01,0.08,patina)
	_drum(stage,6.19,0.57,0.086,0.03,gilt)
	_city.register_camera_prop(stage,Vector3(0,3.3,0),Vector3(7.36,0.66,7.36))
	for i in 8:
		var arch := _frame(stage,Vector3.ZERO,TAU*(i+0.5)/8.0,"Arch")
		var foot := Vector3.BACK*3.34
		_post(arch,foot,0.33,3.0)
		_city.block(arch,foot+Vector3.UP*1.48,Vector3(0.2,2.98,0.2),CREAM)
		_city.block(arch,foot+Vector3.UP*0.21,Vector3(0.34,0.44,0.34),GREEN)
		for h: float in [0.46,2.66,2.91]:
			_city.block(arch,foot+Vector3.UP*h,Vector3(0.29,0.092,0.29),BRASS)
		for s: float in [-1.0,1.0]:
			_city.block(arch,Vector3(0.34*s,2.63,3.19),Vector3(0.113,1.02,0.116),CREAM).rotation = Vector3(-0.28,0,-0.81*s)
		_city.block(arch,Vector3(0,5.1,0.65),Vector3(0.12,0.57,0.12),GREEN)
		_city.block(arch,Vector3(0,4.01,2.52),Vector3(0.054,0.067,3.73),BRASS).rotation.x = atan2(1.58,3.37)
	_city._batch_lot(stage,false)
	_city._add_lamp_pool(root, Vector3(0,0.022,0), Vector2(1.5,2.0))

func _fountain(root: Node3D) -> void:
	var at := Vector3(5.06,0,-5.06)
	var spring := _frame(root,at,0.0,"LilyFountain")
	var stone: Material = _city._fountain_stone()
	_drum(spring,0.045,0.135,1.92,1.83,stone,48)
	var bowl := _drum(spring,0.31,0.41,1.77,1.85,stone,48)
	bowl.set_instance_shader_parameter("basin_masonry",true)
	bowl.set_instance_shader_parameter("basin_glaze",Vector3(0.033,0.32,0.3))
	_drum(spring,0.52,0.024,1.72,1.72,_city._fountain_water,64)
	_drum(spring,0.8,0.64,0.32,0.18,stone,32)
	_drum(spring,1.22,0.3,0.19,0.6,stone,32)
	_drum(spring,1.37,0.026,0.54,0.54,_city._fountain_water,32)
	for rim: Vector3 in [Vector3(1.66,0.53,1.92),Vector3(0.52,1.376,0.62)]:
		var coping := TorusMesh.new()
		coping.inner_radius = rim.x
		coping.outer_radius = rim.z
		coping.rings = 48
		coping.ring_segments = 8
		var band := MeshInstance3D.new()
		band.mesh = coping
		band.position.y = rim.y
		band.material_override = stone
		band.set_instance_shader_parameter("coping_joints",true)
		spring.add_child(band)
	_city._fountain_spray(spring,Color("82e6e6"))
	_city._add_lamp_pool(root,at+Vector3.UP*0.01,Vector2(1.04,1.55))
	_city._prop_shadow(root,at,Vector2.ONE*2.68)
	# Two perpendicular rectangles keep all four corners off the path.
	_city.obstacle(root,at,Vector2(3.7,2.36))
	_city.obstacle(root,at,Vector2(2.36,3.7))
	_city.register_camera_prop(root,at+Vector3.UP*0.29,Vector3(3.64,0.62,3.64))
	_city.register_camera_prop(root,at+Vector3.UP,Vector3(1.1,0.81,1.1))

func _letter(root: Node3D, words: String, at: Vector3, width: float) -> Label3D:
	var text: Label3D = _city._sign(root,words,at,96,CREAM)
	text.pixel_size = width / ThemeDB.fallback_font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,96).x
	text.outline_size = 3
	_city.lettering.mount(text, 175.0)
	return text

func _gate(root: Node3D, at: Vector3, yaw: float, exit_name: String) -> void:
	var gate := _frame(root,at,yaw,"RiversideGate")
	for s: float in [-1.0,1.0]:
		var foot := Vector3(2.45*s,0,0)
		_post(gate,foot,0.42,3.84)
		_city.block(gate,foot+Vector3.UP*1.87,Vector3(0.29,3.78,0.29),GREEN)
		_city.block(gate,foot+Vector3.UP*0.33,Vector3(0.44,0.69,0.44),CREAM)
		_city.block(gate,foot+Vector3.UP*0.7,Vector3(0.49,0.085,0.49),BRASS)
		_city.block(gate,foot+Vector3.UP*3.82,Vector3(0.42,0.12,0.42),BRASS)
		_city.block(gate,foot+Vector3.UP*4.03,Vector3(0.275,0.32,0.275),CREAM,true,true)
		_city.block(gate,foot+Vector3.UP*4.23,Vector3(0.36,0.09,0.36),GREEN)
		_city.block(gate,Vector3(s*2.04,2.52,0),Vector3(0.118,1.18,0.12),BRASS).rotation.z = s*PI*0.25
		_city.block(gate,Vector3(0,3.31+s*0.447,0),Vector3(4.91,0.079,0.25),BRASS)
	_letter(gate,"RIVERSIDE PARK",Vector3(0,3.31,0.119),4.21)
	_letter(gate,exit_name,Vector3(0,3.31,-0.119),minf(4.25,exit_name.length()*0.29)).rotation.y = PI
	_city.block(gate,Vector3(0,3.31,0),Vector3(4.92,0.83,0.21),GREEN)
	_city.register_camera_prop(gate,Vector3(0,3.31,0),Vector3(5.08,0.91,0.31))
	_city._add_lamp_pool(root,at+Vector3.UP*0.011,Vector2(1.35,1.38))

func _lamp(root: Node3D, at: Vector3) -> void:
	_post(root,at,0.18,3.4)
	_city.block(root,at+Vector3.UP*1.46,Vector3(0.107,2.97,0.107),IRON)
	_city.block(root,at+Vector3.UP*0.24,Vector3(0.225,0.52,0.225),IRON)
	_city.block(root,at+Vector3.UP*0.52,Vector3(0.26,0.067,0.26),BRASS)
	_city.block(root,at+Vector3.UP*3.08,Vector3(0.352,0.49,0.352),CREAM,true,true)
	for h: float in [2.82,3.36]:
		_city.block(root,at+Vector3.UP*h,Vector3(0.51,0.08,0.51),IRON)
	for x: float in [-0.185,0.185]:
		for z: float in [-0.185,0.185]:
			_city.block(root,at+Vector3(x,3.08,z),Vector3(0.035,0.54,0.035),IRON)
	_city.block(root,at+Vector3.UP*3.45,Vector3(0.27,0.12,0.27),BRASS)
	_city._add_lamp_pool(root,at+Vector3.UP*0.015,Vector2(1.28,1.62))

func _palm(root: Node3D, at: Vector3, size: float) -> void:
	var world := root.to_global(at)
	var p := Vector2(world.x,world.z)
	_city.island._palm(Vector2i((p/23.0).floor()),p,size)

func _tree(root: Node3D, at: Vector3, spread: float) -> void:
	_city.obstacle(root,at,Vector2.ONE*0.21*spread)
	_city._tree_trunk(root,at,spread)
	_city._canopy(root,at,spread)
	_city._prop_shadow(root,at,Vector2.ONE*spread)

func _groves(root: Node3D) -> void:
	for x: float in [-1,1]:
		for z: float in [-1,1]:
			_palm(root,Vector3(13.17*x,0,10.81*z),1.46+0.19*x*z)
			_tree(root,Vector3(8.04*x,0,11.81*z),1.47+x*z*0.09)
			_tree(root,Vector3(14.17*x,0,6.34*z),1.62)
			_lamp(root,Vector3(8.64*x,0,8.67*z))
			var frame := _frame(root,Vector3(4.85*x,0,11.36*z),atan2(-x*4.85,-z*11.36),"RestStop")
			_city._bench(frame,Vector3.ZERO)
			if x < 0 or z > 0:
				_tree(root,Vector3(x*5.04,0,z*5.22),1.49)
			for i in 9:
				var angle := 0.3+i*0.12
				var p := Vector3(x*cos(angle),0,z*sin(angle))*8.89
				_city.seaside.plant(root,p,1.03+0.13*cos(i*3.4),i/3)
				var spot := root.to_global(p*0.936)
				_city.island._instance(&"SeaOats",spot-Vector3.UP*0.02,Vector3(1.26,0.74,1.26),Color.WHITE,angle)
			for i in 5:
				_city.seaside.plant(root,Vector3(x*(11.8+0.68*i),0,z*11.33),1.29,i+2)
			for i in 4:
				_city.seaside.plant(root,Vector3(x*(2.88+0.62*i),0,z*13.14),1.13,i)

func _parking_sign(root: Node3D, side: float) -> void:
	var at := Vector3(side*15.4,0,-side*5.65)
	var frame := _frame(root,at,PI*0.5*side,"ParkingSign")
	_post(frame,Vector3.ZERO,0.18,3.88)
	_city.block(frame,Vector3(0,1.37,0),Vector3(0.127,2.79,0.127),IRON)
	_city.block(frame,Vector3(0,3.0,0),Vector3(1.71,1.94,0.126),CREAM)
	_city.block(frame,Vector3(0,3.0,0),Vector3(1.57,1.8,0.14),Color("145083"))
	for s: float in [-1,1]:
		_letter(frame,"P",Vector3(0,3.14,s*0.095),0.91).rotation.y = PI if s < 0 else 0.0
		_letter(frame,"PUBLIC",Vector3(0,2.33,s*0.095),1.16).rotation.y = PI if s < 0 else 0.0
	_city.register_camera_prop(frame,Vector3(0,3,0),Vector3(1.7,1.94,0.16))

func _parking(root: Node3D) -> void:
	var span := STALLS*PITCH
	for s: float in [-1,1]:
		_parking_sign(root,s)
		# The stripe ends 4.2 m from the centreline on each side, leaving
		# an 8.4 m aisle for turning into and backing out of the stalls.
		for i in STALLS+1:
			var divider := Vector3(PITCH*i-span*0.5,-0.008,(AISLE+DEPTH*0.5)*s)
			_city._road_paint(root,divider,Vector3(0.116,0.024,DEPTH),PAINT)
		_city._road_paint(root,Vector3(0,-0.006,s*9.96),Vector3(span,0.02,0.128),PAINT)
		for x: float in [-1,1]:
			_palm(root,Vector3(11.35*x,0,12.91*s),1.38)
			_lamp(root,Vector3(13.7*x,0,9.66*s))
			_tree(root,Vector3(3.69*x,0,12.98*s),1.34)
			for i in 10:
				_city.seaside.plant(root,Vector3(x*(4.28+i*0.71),0,s*12.88),0.9,i/3)
		# Pedestrian crossings join the walkways behind both parking rows
		# to the park pavement across the shared north/south avenue.
		for i in 10:
			_city._road_paint(root,Vector3(-26.6+i*0.8,-0.007,11.0*s),Vector3(0.43,0.02,1.47),PAINT)
		_city._road_paint(root,Vector3(s*17.78,-0.009,s*1.94),Vector3(0.24,0.024,3.76),PAINT)
		for i in 3:
			_city._road_paint(root,Vector3(s*(15.0+i),-0.009,0),Vector3(0.67,0.02,0.14),BRASS)
	for index in STALLS*2:
		var at := root.to_local(stall(index))
		at.z = signf(at.z)*9.62
		_city.block(root,at+Vector3.UP*0.047,Vector3(1.81,0.122,0.194),IRON)
		for offset: float in [-0.61,0.61]:
			_city.block(root,at+Vector3(offset,0.063,0),Vector3(0.26,0.106,0.201),BRASS)

func _curbs(root: Node3D) -> void:
	# Match the road flare. Stop before both zebra ramps and leave a
	# dropped kerb at the entrances and the painted pedestrian crossings.
	const STONE := Color("c7beaf")
	for s: float in [-1,1]:
		var previous := Vector3.ZERO
		for i in 19:
			var before := 7.7+1.7*i
			var flare := 2.30*(1.0-smoothstep(22.0,36.0,before))
			var point := Vector3(s*(before-23.0),0.018,s*(18.49-flare))
			if i>0:
				var section := point-previous
				var size := Vector3(section.length()-0.014,0.112,0.184)
				_city.block(root,point.lerp(previous,0.5),size,STONE,false).rotation.y = -atan2(section.z,section.x)
			previous = point
		for end: float in [-1,1]:
			var start := 4.44 if root.position.x == LOT.x else 1.52
			for span: Vector2 in [Vector2(start,10.0),Vector2(12.0,14.9)]:
				var center := Vector3(18.49*s,0.018,end*(span.x+span.y)*0.5)
				_city.block(root,center,Vector3(0.184,0.112,span.y-span.x),STONE,false)

func _finish(root: Node3D) -> void:
	_curbs(root)
	_city._batch_lot(root,false)
	# Batch the branch cylinders and flowering plants, too. They share a
	# mesh and material across the entire block, with independent transforms.
	var groups := {}
	for part in root.get_children():
		if part is MeshInstance3D and (part.mesh == _city.branch_mesh or part.material_override == _city.seaside._foliage):
			var pieces: Array = groups.get_or_add(part.mesh,[])
			pieces.append(part)
	for mesh: Mesh in groups:
		var parts: Array = groups[mesh]
		var batch := MultiMesh.new()
		batch.mesh = mesh
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.instance_count = parts.size()
		var draw := MultiMeshInstance3D.new()
		draw.material_override = parts[0].material_override
		draw.cast_shadow = parts[0].cast_shadow
		draw.visibility_range_end = 180.0 if mesh == _city.branch_mesh else 92.0
		for i in parts.size():
			batch.set_instance_transform(i,parts[i].transform)
			parts[i].free()
		draw.multimesh = batch
		root.add_child(draw)
	for piece: GeometryInstance3D in root.find_children("*","GeometryInstance3D",true,false):
		if piece.visibility_range_end == 0: piece.visibility_range_end = 180.0
