extends RefCounted

# A single shared draw call for the rear light bridge, deck spoiler, skirts,
# exhaust finishers and diffuser. Coordinates in metres relative to the chassis.
const DARK := Color(0.013,0.023,0.052)
const METAL := Color(0.52,0.60,0.72)
const RED := Color(0.90,0.03,0.04)
const BLACK := Color(0.003,0.004,0.008)
var tool := SurfaceTool.new()
var estate: ArrayMesh
var hubcap: ArrayMesh
var brake: ArrayMesh

func _init() -> void:
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://scripts/vehicle_trim.gdshader")
	finish.set_shader_parameter("finish_map",preload("res://scripts/material_grain.gd").grain())
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_wagon_trim()
	_wagon_fittings()
	tool.index()
	estate = tool.commit()
	estate.surface_set_material(0,finish)
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_wheel_trim()
	hubcap = tool.commit()
	hubcap.surface_set_material(0,finish)
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_caliper()
	brake = tool.commit()
	brake.surface_set_material(0,finish)
	tool = null

func _wheel_trim() -> void:
	# Beaded stainless lip, raised wheel bolts and a stamped centre cap.
	for ring: Vector4 in [Vector4(0.201,0.22,0.183,0.178),Vector4(0.189,0.201,0.18,0.183),
			Vector4(0.086,0.096,0.185,0.18),Vector4(0.05,0.064,0.202,0.188)]:
		for i in 44:
			var a := Vector3(cos(i*TAU/44.0),0,sin(i*TAU/44.0))
			var b := Vector3(cos((i+1)*TAU/44.0),0,sin((i+1)*TAU/44.0))
			var z1 := Vector3.UP*ring.z
			var z2 := Vector3.UP*ring.w
			_quad(z1+ring.x*a,z1+ring.x*b,z2+ring.y*b,z2+ring.y*a,METAL)
	for bolt in 5:
		var angle := bolt*TAU/5.0
		var origin := Vector3(cos(angle)*0.104,0.179,sin(angle)*0.104)
		for i in 6:
			var a := Vector3(cos(i*PI/3.0),0,sin(i*PI/3.0))*0.014
			var b := Vector3(cos((i+1)*PI/3.0),0,sin((i+1)*PI/3.0))*0.014
			var top := origin+Vector3.UP*0.018
			_triangle(top,top+b,top+a,METAL)
			_quad(origin+a,origin+b,top+b,top+a,Color("828686"))
	for i in [-1,0,1]:
		_strip(Vector3(i*0.015-0.004,0.201,-0.013),Vector3(i*0.015+0.004,0.201,0.013),0.008,0.003,METAL)

func _caliper() -> void:
	# Clamped to the knuckle. The rotor turns with the rim, this stays put.
	for i in 7:
		var a := -0.46+i*0.13
		var b := a+0.13
		var v := Vector3(0,sin(a),cos(a))
		var w := Vector3(0,sin(b),cos(b))
		var far := Vector3.RIGHT*0.077
		var near := Vector3.RIGHT*0.031
		var red := Color("db4223")
		_quad(far+v*0.103,far+w*0.103,far+w*0.186,far+v*0.186,red)
		_quad(near+v*0.186,far+v*0.186,far+w*0.186,near+w*0.186,Color("a72d25"))
	_box(Vector3(0.08,0.0,0.137),Vector3(0.008,0.092,0.009),METAL)

func fit_caliper(pivot: Node3D) -> void:
	var jaw := MeshInstance3D.new()
	jaw.mesh = brake
	jaw.scale.x = signf(pivot.position.x)
	jaw.visibility_range_end = 14.0
	pivot.add_child(jaw)

func fit_wagon(car: Node3D) -> void:
	var rail := MeshInstance3D.new()
	rail.mesh = estate
	rail.name = "EstateBodyTrim"
	rail.visibility_range_end = 44.0
	car.add_child(rail)
	for pivot: Node3D in car.get_meta("axles"):
		var cap := MeshInstance3D.new()
		cap.mesh = hubcap
		cap.rotation.x = PI if pivot.position.x > 0 else 0.0
		cap.visibility_range_end = 20.0
		pivot.get_child(0).add_child(cap)

func _strip(a: Vector3, b: Vector3, width: float, depth: float, color: Color) -> void:
	var dir := (b-a).normalized()
	var u := Vector3.RIGHT if absf(dir.x) < 0.6 else Vector3.BACK
	u = u.slide(dir).normalized()
	var v := u.cross(dir)*depth*0.5
	u *= 0.5*width
	var points := [u+v,u-v,-u-v,-u+v]
	for i in 4:
		var j := (i+1)%4
		_quad(a+points[i],a+points[j],b+points[j],b+points[i],color)
	_quad(a+u+v,a-u+v,a-u-v,a+u-v,color)
	_quad(b+u+v,b+u-v,b-u-v,b-u+v,color)

# All fixed parts follow the same per-vertex deformation as the body.
# The moving rear wiper, roof luggage, mirrors and active lamps remain live.
func _wagon_fittings() -> void:
	var steel := Color("a2adb7")
	var rubber := Color("21252d")
	for side: float in [-1.0, 1.0]:
		for end: float in [-0.31, 1.01]:
			_box(Vector3(side * 0.48, 1.49, end), Vector3(0.083, 0.064, 0.14), rubber)
		_box(Vector3(side * 0.48, 1.53, 0.35), Vector3(0.052, 0.044, 1.46), steel)
		_box(Vector3(side * 0.925, 1.08, -0.46), Vector3(0.21, 0.041, 0.075), rubber)
		for z: float in [-0.31, 0.78]:
			_box(Vector3(side*1.015,0.79,z),Vector3(0.025,0.055,0.24),rubber)
			_box(Vector3(side*1.038,0.797,z),Vector3(0.028,0.026,0.17),steel)
			_box(Vector3(side*1.052,0.793,z+0.055),Vector3(0.007,0.011,0.012),BLACK)
		_box(Vector3(side*1.016,0.644,0.18),Vector3(0.016,0.40,0.018),rubber)
		_box(Vector3(side*1.019,0.511,0.05),Vector3(0.022,0.037,1.64),rubber)
	for z: float in [-0.23,0.88]:
		_box(Vector3(0,1.562,z),Vector3(1.06,0.029,0.092),steel)
		_box(Vector3(0,1.581,z),Vector3(0.86,0.011,0.057),rubber)
		for side: float in [-1.,1.]:
			_box(Vector3(side*0.49,1.554,z),Vector3(0.095,0.06,0.12),rubber)
	# Separate slats catch a moving highlight, and deform independently.
	_box(Vector3(0,0.62,-2.11),Vector3(0.79,0.22,0.10),BLACK)
	for rib in range(-6,7):
		_box(Vector3(rib*0.054,0.62,-2.162),Vector3(0.011,0.17,0.012),rubber)
	for slat in 4:
		_box(Vector3(0,0.55+slat*0.043,-2.17),Vector3(0.74,0.015,0.019),steel)
	_box(Vector3(0,0.625,-2.184),Vector3(0.095,0.048,0.019),Color("b89456"))
	_box(Vector3(0,0.764,2.124),Vector3(0.33,0.064,0.025),rubber)
	_box(Vector3(0,0.773,2.142),Vector3(0.25,0.026,0.025),steel)
	_box(Vector3(0,1.328,1.258),Vector3(0.37,0.068,0.045),rubber)
	for end: float in [-1.,1.]:
		# Subdivide the chrome so an off-centre hit can buckle the bumper.
		for j in range(-6,7):
			_box(Vector3(j*0.15,0.49,end*2.1),Vector3(0.15,0.13,0.14),steel)
			_box(Vector3(j*0.135,0.49,end*2.168),Vector3(0.135,0.079,0.016),rubber)
		for side: float in [-1.,1.]:
			_box(Vector3(side*0.911,0.49,end*2.17),Vector3(0.024,0.024,0.009),steel)

func _wagon_trim() -> void:
	var brushed := Color("81888c")
	for s: float in [-1,1]:
		# Pressed pillars, weatherstrips and chrome ceiling rails.
		var sill := Vector3(s*0.858,0.941,-0.922)
		var rail := Vector3(s*0.565,1.423,-0.413)
		var back := Vector3(s*0.569,1.423,1.074)
		var hatch := Vector3(s*0.849,0.943,1.734)
		_strip(sill,rail,0.11,0.068,DARK)
		_strip(rail,back,0.087,0.057,DARK)
		_strip(back,hatch,0.142,0.087,DARK)
		_strip(sill,hatch,0.062,0.046,DARK)
		_strip(sill+Vector3(s*0.032,-0.017,0),hatch+Vector3(s*0.032,-0.017,0),0.016,0.012,METAL)
		_strip(Vector3(s*0.811,1.034,-0.72),Vector3(s*0.811,1.034,1.399),0.038,0.035,DARK)
		_strip(Vector3(s*0.776,1.31,-0.494),Vector3(s*0.776,1.31,1.206),0.042,0.046,DARK)
		for z: float in [0.32,0.91]:
			_strip(Vector3(s*0.813,1.046,z),Vector3(s*0.777,1.318,z),0.05,0.058,DARK)
			_strip(Vector3(s*0.777,1.318,z),Vector3(s*0.558,1.425,z),0.035,0.051,DARK)
		# Box-in the lamp buckets at the corners instead of letting the
		# lenses jut out of a tapering sheet-metal nose.
		for end: float in [-1,1]:
			_box(Vector3(s*0.713,0.679,2.06*end),Vector3(0.473,0.249,0.092),BLACK)
			_box(Vector3(s*0.716,0.802,2.055*end),Vector3(0.459,0.016,0.102),METAL)
			_box(Vector3(s*0.948,0.483,1.947*end),Vector3(0.099,0.127,0.373),brushed)
			_box(Vector3(s*0.996,0.49,1.934*end),Vector3(0.032,0.058,0.364),DARK)
			_box(Vector3(s*1.001,0.677,1.86*end),Vector3(0.029,0.052,0.109),RED)
			var axle := Vector3(0,0.37,1.29*end)
			for i in 36:
				var a := PI*i/36.0
				var b := PI*(i+1)/36.0
				var one := Vector3(0,sin(a),cos(a))
				var two := Vector3(0,sin(b),cos(b))
				var x := Vector3(s*1.072,0,0)+axle
				_quad(x+one*0.412,x+two*0.412,x+two*0.452,x+one*0.452,DARK)
				_quad(x+one*0.412,x+one*0.412-Vector3.RIGHT*s*0.171,x+two*0.412-Vector3.RIGHT*s*0.171,x+two*0.412,BLACK)
				_quad(x+one*0.452,x+two*0.452,x+two*0.452-Vector3.RIGHT*s*0.081,x+one*0.452-Vector3.RIGHT*s*0.081,DARK)
		_box(Vector3(s*1.01,0.343,0),Vector3(0.084,0.102,1.76),DARK)
		_box(Vector3(s*1.052,0.369,0),Vector3(0.015,0.017,1.71),brushed)
		_box(Vector3(s*1.017,0.65,-0.677),Vector3(0.008,0.51,0.01),BLACK)
		_strip(Vector3(s*1.013,0.699,0.87),Vector3(s*0.991,0.904,1.061),0.009,0.013,BLACK)
		_box(Vector3(s*0.421,0.42,2.098),Vector3(0.772,0.088,0.018),DARK)
		_box(Vector3(s*0.788,0.397,2.119),Vector3(0.186,0.039,0.036),RED)
		_box(Vector3(s*1.019,0.512,0.05),Vector3(0.033,0.012,1.635),brushed)
	_box(Vector3(0,0.879,0.39),Vector3(1.66,0.06,2.405),DARK)
	_box(Vector3(0,0.383,-2.069),Vector3(1.773,0.12,0.089),DARK)
	_box(Vector3(0,0.369,2.068),Vector3(1.721,0.113,0.087),DARK)
	_box(Vector3(0,1.439,1.122),Vector3(1.257,0.055,0.178),DARK)
	_box(Vector3(0,0.956,1.744),Vector3(1.673,0.033,0.032),DARK)
	_box(Vector3(0,0.939,-0.934),Vector3(1.72,0.034,0.032),DARK)

func _box(at: Vector3, size: Vector3, tint: Color, roll := 0.0) -> void:
	var sides := [Vector3.RIGHT,Vector3.UP,Vector3.BACK]
	var rot := Basis(Vector3.BACK,roll)
	for i in 3:
		var normal: Vector3 = rot * sides[i] * size[i] * 0.5
		var a: Vector3 = rot * sides[(i+1)%3] * size[(i+1)%3] * 0.5
		var b: Vector3 = rot * sides[(i+2)%3] * size[(i+2)%3] * 0.5
		for direction: float in [-1.0,1.0]:
			var center := at + normal*direction
			var across := a*direction
			_quad(center-across-b,center+across-b,center+across+b,center-across+b,tint)

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	_triangle(a,b,c,color)
	_triangle(a,c,d,color)

func _triangle(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	a.z*=length_ratio
	b.z*=length_ratio
	c.z*=length_ratio
	tool.set_normal((b-a).cross(c-a).normalized())
	tool.set_color(color)
	tool.add_vertex(a)
	tool.add_vertex(c)
	tool.add_vertex(b)

var special_kits:Dictionary={}
var length_ratio:=1.

func special(car:Node3D,id:int) -> void:
	if not special_kits.has(id):
		length_ratio=preload("res://scripts/fleet.gd").length_ratio(id)
		tool=SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rack:=1.493 if id==3 else 1.573
		for side:float in [-1.,1.]:
			for end:float in [-.25,.79]:
				_box(Vector3(side*.56,rack-.092,end),Vector3(.044,.227,.072),DARK)
				if side>0:_box(Vector3(0,rack,end),Vector3(1.4,.04,.047),METAL)
			_box(Vector3(side*.64,rack+.063,.375),Vector3(.039,.134,1.52),DARK)
			_box(Vector3(side*.60,.33,2.267),Vector3(.061,.186,.128),BLACK)
		for n in range(-3,4):
			_box(Vector3(.157*n,rack+.033,.375),Vector3(.055,.027,1.48),METAL)
		_box(Vector3(0,.345,2.237),Vector3(1.863,.106,.114),METAL,-.032 if id==3 else .012)
		if id==4:
			for j in 3:
				_box(Vector3(-.11,rack+.097+j*.071,.34),Vector3(.703,.067,2.41-j*.33),Color("955f37"))
			for z:float in [-.22,.98]:
				_box(Vector3(-.11,rack+.18,z),Vector3(.737,.226,.041),BLACK)
		var model:=tool.commit()
		model.surface_set_material(0,estate.surface_get_material(0))
		special_kits[id]=model
		length_ratio=1.
	var part:=MeshInstance3D.new()
	part.name="BodyKit"
	part.mesh=special_kits[id]
	part.set_instance_shader_parameter("chassis_ratio",float(car.get_meta("length_ratio",1.)))
	part.visibility_range_end=132.
	car.add_child(part)

