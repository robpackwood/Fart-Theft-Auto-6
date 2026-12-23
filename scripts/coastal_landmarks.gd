extends RefCounted

const ObjectValues := preload("res://scripts/object_values.gd")

# Fixed shore landmarks. Each model is one indexed surface, including
# its fittings. Only the rotors and the boats need a moving local frame.
const RED := Color("cc3525")
const OCHRE := Color("edaa35")
const IVORY := Color("f4efe0")
const IRON := Color("283338a6")
const BRONZE := Color("966544a6")
const SEA := Color("17788d")
const LENS := Color("ffe08d00")
const LIT := Color("ffe79533")
const GLASS := Color("1b405680")

var _world: Node3D
var _surface: SurfaceTool
var _paint := ShaderMaterial.new()
var _index := 0
var _yaw := Basis.IDENTITY

func build(city: Node3D) -> void:
	_world = Node3D.new()
	_world.name = "CoastalLandmarks"
	city.add_child(_world)
	city.island.ocean.moorings=_paint
	_paint.shader = preload("res://scripts/coastal_landmarks.gdshader")
	_paint.set_shader_parameter("masonry", preload("res://assets/materials/white_stucco_02_diff.jpg"))
	_paint.set_shader_parameter("plate", preload("res://assets/materials/precast_concrete_wall_diff.jpg"))
	var spit: Vector2 = city.island.shore(0.0, 13.0)
	# Pick an open stretch of beach. Do not displace generated palms or
	# intersect the ring road, even where the shoreline curves sharply.
	for i in 21:
		var at: Vector2 = city.island.shore(0.009*i*(-1 if i%2 else 1), 13.0)
		var tile := Vector2i((at/23.0).floor())
		var clear := true
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				var key := tile + Vector2i(dx,dz)
				if city.island.palms.has(key) and at.distance_to(city.island.palms[key]) < 8.2:
					clear = false
		if clear:
			spit = at
			break
	var point := Vector3(spit.x,0,spit.y)
	_watchtower()
	var lighthouse := _commit("EastPointLight", point, 0.0, 0, 1180.0)
	lighthouse.rotation.y = -PI*0.5
	city.lighthouse_entry=point+Vector3.LEFT*4.63
	# Intersecting rectangular strips approximate the round foundation.
	for i in 7:
		var x := (i-3)*1.27
		var reach := sqrt(4.63*4.63-x*x)
		city.obstacle(lighthouse,Vector3(x,0,0),Vector2(1.27,reach*2.0))
	city.register_camera_prop(_world,point+Vector3.UP*13.7,Vector3(7.3,27.4,7.3))
	var blade_model: ArrayMesh
	var mast_model: ArrayMesh
	for i in 7:
		var farm: Vector2 = city.island.shore(PI+(i-3)*0.094,-65.0-41.0*(i%2))
		var base := Vector3(farm.x, 0.0, farm.y)
		var yaw := 1.09
		if i == 0:
			_turbine()
			mast_model = _surface.commit()
			_rotor()
			blade_model = _surface.commit()
		_mount("Mast%d"%i, mast_model, base, yaw, 0, 1260.0)
		var hub := base + Basis(Vector3.UP,yaw) * Vector3(0.0,45.0,4.15)
		_mount("Rotor%d"%i, blade_model, hub, yaw, 1, 1260.0)
	for i in 6:
		var buoy: Vector2 = city.island.shore(PI*0.48+0.047*(i-2),-26.0-13.5*(i%3))
		_yacht([RED, SEA, OCHRE, Color("244678"), Color("dd793d"), SEA][i])
		var boat := _commit("Regatta%d"%i,Vector3(buoy.x,0,buoy.y),0.46+sin(i*4.2)*0.62,2,690.0)
		ObjectValues.write(boat, "draft_gain",smoothstep(-2.,39.,26.+13.5*(i%3)))
		boat.scale = Vector3.ONE * (0.87 + 0.16 * (i%3))
	_surface = null

func _begin() -> void:
	_surface = SurfaceTool.new()
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_index = 0
	_yaw = Basis.IDENTITY

func _commit(title: String, at: Vector3, yaw: float, motion: int, distance: float) -> MeshInstance3D:
	return _mount(title, _surface.commit(), at, yaw, motion, distance)

func _mount(title: String, shape: ArrayMesh, at: Vector3, yaw: float, motion: int, distance: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = shape
	node.position = at
	node.rotation.y = yaw
	node.visibility_range_end = distance
	node.visibility_range_end_margin = 22.0
	if motion > 0:
		node.extra_cull_margin = 7.0 if motion == 1 else 3.8
	node.material_override = _paint
	ObjectValues.write(node, "movement",motion)
	_world.add_child(node)
	return node

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	_surface.set_color(color)
	_surface.set_normal(_yaw * (c-a).cross(b-a).normalized())
	for p: Vector3 in [a,b,c,d]:
		_surface.add_vertex(_yaw*p)
	for i: int in [0,1,2,2,3,0]:
		_surface.add_index(_index+i)
	_index += 4

func _box(at: Vector3, size: Vector3, tint: Color, axes := Basis.IDENTITY) -> void:
	var x := axes.x * size.x * 0.5
	var y := axes.y * size.y * 0.5
	var z := axes.z * size.z * 0.5
	for s: float in [-1.0,1.0]:
		var p := at + z*s
		_quad(p-x*s-y,p-x*s+y,p+x*s+y,p+x*s-y,tint)
		p = at + y*s
		_quad(p-x-z*s,p-x+z*s,p+x+z*s,p+x-z*s,tint)
		p = at + x*s
		_quad(p+z*s-y,p+z*s+y,p-z*s+y,p-z*s-y,tint)

func _strut(a: Vector3, b: Vector3, width: float, tint: Color) -> void:
	_box((a+b)*0.5,Vector3(width,a.distance_to(b),width),tint,Basis(Quaternion(Vector3.UP,(b-a).normalized())))

func _radial(angle: float) -> Vector3:
	return Vector3(sin(angle),0.0,cos(angle))

func _ring(y0: float, y1: float, r0: float, r1: float, tint: Color, sides := 32, capped := true) -> void:
	var low := Vector3.UP*y0
	var high := Vector3.UP*y1
	for i in sides:
		var a := _radial(i*TAU/sides)
		var b := _radial((i+1)*TAU/sides)
		_quad(low+a*r0,high+a*r1,high+b*r1,low+b*r0,tint)
		if capped:
			_quad(high,high+a*r1,high+b*r1,high,tint)
			_quad(low,low+b*r0,low+a*r0,low,tint)

func _gallery(y: float, radius: float, posts: int, tint: Color) -> void:
	for i in posts:
		var a := _radial(i*TAU/posts)*radius + Vector3.UP*y
		var b := _radial((i+1)*TAU/posts)*radius + Vector3.UP*y
		_strut(a,a+Vector3.UP*1.03,0.067,tint)
		for rail: float in [0.52,1.01]:
			_strut(a+Vector3.UP*rail,b+Vector3.UP*rail,0.049,tint)

func _watchtower() -> void:
	_begin()
	_ring(-0.1,0.22,4.63,4.63,Color("8e806da6"))
	_ring(0.22,0.49,4.28,4.28,Color("b5a089a6"))
	_ring(0.49,1.21,4.0,3.9,Color("645e54a6"))
	_ring(1.21,1.42,4.06,4.0,IVORY)
	for level in 5:
		var y := 1.42 + 4.33*level
		var r := 3.72 - 0.327*level
		var tint := IVORY if level%2==0 else RED
		_ring(y,y+4.33,r,r-0.327,tint,40,false)
		for i in 4:
			_yaw = Basis(Vector3.UP,i*PI*0.5)
			if i==0 and level==0:
				_box(Vector3(0,1.7,3.848),Vector3(1.72,2.59,0.66),IVORY)
				_box(Vector3(0,1.66,4.181),Vector3(1.40,2.42,0.09),IRON)
				_box(Vector3(0,2.958,3.922),Vector3(2.08,0.145,0.91),RED)
				for k in 8:
					_box(Vector3((k-3.5)*0.16,1.663,4.237),Vector3(0.143,2.32,0.064),Color("7c4430a6"))
				_box(Vector3(0,2.221,4.288),Vector3(0.99,0.60,0.042),LIT)
				for m in 4:
					_box(Vector3((m-1.5)*0.238,2.221,4.322),Vector3(0.033,0.61,0.032),IRON)
				_box(Vector3(-0.463,1.53,4.356),Vector3(0.081,0.252,0.163),BRONZE)
			else:
				var at := Vector3(0,y+2.16,r-0.11)
				_box(at,Vector3(0.758,1.459,0.237),RED if level%2==0 else IVORY)
				_box(at+Vector3.BACK*0.143,Vector3(0.576,1.296,0.062),GLASS)
				_box(at+Vector3.BACK*0.179,Vector3(0.039,1.31,0.042),IVORY)
				_box(at+Vector3.BACK*0.179,Vector3(0.596,0.048,0.044),IVORY)
				_box(at+Vector3(0,-0.732,0.093),Vector3(0.951,0.129,0.307),IRON)
		_yaw = Basis.IDENTITY
	_ring(23.07,23.79,2.13,3.13,IVORY)
	_ring(23.79,24.02,3.23,3.23,IRON)
	_ring(24.02,25.49,1.83,1.83,RED)
	_gallery(24.02,3.11,28,IRON)
	_ring(25.48,25.72,2.01,2.01,IRON)
	_ring(25.72,28.08,1.746,1.746,LENS,16,false)
	for i in 16:
		var base := _radial(i*TAU/16.0)*1.75
		_box(base+Vector3.UP*26.852,Vector3(0.082,2.389,0.082),IRON)
	_ring(26.83,26.95,1.77,1.77,IRON,16,false)
	_ring(28.08,28.29,2.16,2.16,IRON)
	_ring(28.29,29.38,2.16,0.37,RED)
	_ring(29.38,29.71,0.39,0.29,BRONZE)
	_ring(29.71,31.28,0.066,0.041,IRON,8)

func _turbine() -> void:
	_begin()
	_ring(-1.0,4.26,2.02,1.73,OCHRE,20)
	_ring(4.18,4.48,2.41,2.41,IRON,20)
	_gallery(4.48,2.24,12,OCHRE)
	_ring(4.48,45.13,1.48,0.79,IVORY,24)
	_box(Vector3(0,45.06,-0.304),Vector3(3.184,2.76,7.17),IVORY)
	_box(Vector3(0,45.32,-3.69),Vector3(3.203,0.687,0.54),SEA)
	_box(Vector3(0,46.65,-2.72),Vector3(0.248,0.414,0.248),LIT)
	for i in 5:
		_box(Vector3(0,45.29-i*0.183,-3.941),Vector3(2.293,0.089,0.081),IRON)

func _rotor() -> void:
	_begin()
	# Swept, tapering airfoils with a thick root and a warning stripe.
	for i in 3:
		var spin := Basis(Vector3.BACK,i*TAU/3.0)
		_box(spin*Vector3(0.0,0.59,-0.29),Vector3(1.86,2.31,2.37),IVORY,spin)
		var edge := PackedVector2Array([Vector2(0.78,0.69), Vector2(1.32,4.87),
			Vector2(0.83,11.93),Vector2(0.54,19.83),Vector2(0.37,22.68),Vector2(0.064,25.4)])
		for k in range(1,edge.size()):
			var a := edge[k-1]
			var b := edge[k]
			var tint := RED if k==4 else IVORY
			var da := Vector3(0.0026*a.y*a.y,0.0,0.0)
			var db := Vector3(0.0026*b.y*b.y,0.0,0.0)
			for s: float in [-1.0,1.0]:
				var u := da+Vector3(s*a.x,a.y,0.0)
				var v := db+Vector3(s*b.x,b.y,0.0)
				var p := da+Vector3(0,a.y,0.33*a.x)
				var q := db+Vector3(0,b.y,0.33*b.x)
				_quad(spin*u,spin*v,spin*q,spin*p,tint)
			_quad(spin*(da+Vector3(-a.x,a.y,0)),spin*(db+Vector3(-b.x,b.y,0)),
				spin*(db+Vector3(b.x,b.y,0)),spin*(da+Vector3(a.x,a.y,0)),tint)

func _yacht(paint: Color) -> void:
	_begin()
	# Curved deck, waterline stripe, raised transom and pointed bow.
	var beam := [1.11,1.53,1.71,1.77,1.70,1.51,1.21,0.741,0.01]
	for i in 8:
		var x := (i-4)*1.39
		var high := 1.21 + 0.026*(i-3)*(i-3)
		var next := 1.21 + 0.026*(i-2)*(i-2)
		var a := Vector3(x,high,beam[i])
		var b := Vector3(x+1.39,next,beam[i+1])
		_quad(a,b,Vector3(b.x,b.y,-b.z),Vector3(a.x,a.y,-a.z),IVORY)
		for s: float in [-1.0,1.0]:
			a.z = absf(a.z)*s
			b.z = absf(b.z)*s
			var c := Vector3(a.x*0.897,-0.46,a.z*0.67)
			var d := Vector3(b.x*0.897,-0.46,b.z*0.67)
			var rail_a := a.lerp(c,0.143)
			var rail_b := b.lerp(d,0.143)
			_quad(a,rail_a,rail_b,b,IVORY)
			_quad(rail_a,c,d,rail_b,paint)
			_strut(a,b,0.049,IRON)
			_strut(a,a+Vector3.UP*0.53,0.048,IRON)
			_strut(a+Vector3.UP*0.53,b+Vector3.UP*0.53,0.035,IRON)
	_box(Vector3(-5.21,0.62,0),Vector3(0.69,1.52,2.02),paint)
	_box(Vector3(-0.53,1.496,0),Vector3(4.3,0.79,2.071),IVORY)
	_box(Vector3(-0.53,1.722,0),Vector3(3.92,0.401,2.143),GLASS)
	_box(Vector3(-0.53,1.95,0),Vector3(4.32,0.164,2.25),IVORY)
	var peak := Vector3(0.33,15.47,0)
	_strut(Vector3(0.33,1.1,0),peak,0.144,IRON)
	_strut(Vector3(-4.89,2.64,0),Vector3(0.33,2.64,0),0.13,IRON)
	for s: float in [-1.0,1.0]:
		_strut(Vector3(s*5.45,1.73,0),peak,0.035,IRON)
		for u in 5:
			for v in 8:
				var a := u*0.2
				var b := v*0.125
				var tint := paint if v in [2,6] or (s>0.0 and v==3) else IVORY
				_quad(_sail(a,b,s),_sail(a,b+0.125,s),_sail(a+0.2,b+0.125,s),_sail(a+0.2,b,s),tint)
	_box(peak,Vector3(0.165,0.21,0.165),LIT)

func _sail(u: float, v: float, side: float) -> Vector3:
	var foot := Vector3(0.33+side*(0.153+4.91*u),2.74+(0.04 if side<0 else 0.32)*u,0)
	var join := 15.0 if side<0 else 13.67
	var belly := (1.0-v)*sin(u*PI)*(0.87+sin(v*PI)*0.44)
	return foot.lerp(Vector3(0.33+side*0.131,join,0),v) + Vector3.BACK*belly
