extends RefCounted

# The street meshes are optimized for an upright car. Close the exposed
# underside with a pressed floor pan, transaxles and a shielded exhaust.
# Share a single surface per body type, visible only on a tumbling car.
var cache: Dictionary[bool,ArrayMesh] = {}
var cube := BoxMesh.new().get_mesh_arrays()
var tube: Array

func prepare()->void:
	for estate:bool in [true,false]:cache[estate]=_build(estate)

func attach(car: Node3D, wagon: bool) -> MeshInstance3D:
	var fitted:=car.get_node_or_null("RolloverChassis") as MeshInstance3D
	if fitted:
		fitted.show()
		return fitted
	if not cache.has(wagon):
		cache[wagon] = _build(wagon)
	var underside := MeshInstance3D.new()
	underside.name = "RolloverChassis"
	underside.mesh = cache[wagon]
	underside.scale.z=float(car.get_meta("length_ratio",1.))
	underside.visibility_range_end=55.
	car.add_child(underside)
	return underside

func _build(wagon: bool) -> ArrayMesh:
	var pan := SurfaceTool.new()
	pan.begin(Mesh.PRIMITIVE_TRIANGLES)
	if tube.is_empty():
		var cylinder := CylinderMesh.new()
		cylinder.rings = 0
		cylinder.radial_segments = 10
		cylinder.height = 1.0
		tube = cylinder.get_mesh_arrays()
	var graphite := Color("262933")
	var steel := Color("50575d")
	var alloy := Color("aba69e")
	var y := 0.245 if wagon else 0.171
	var z := 1.29 if wagon else 1.34
	_box(pan,Vector3(0,y+0.09,0),Vector3(1.29,0.18,4.03),graphite)
	_box(pan,Vector3(0,y+0.045,0),Vector3(1.63,0.116,1.79),graphite)
	# Shield and resonator, then the shared silencer under the boot.
	_box(pan,Vector3(0.1,y-0.017,0.28),Vector3(0.30,0.031,2.61),steel)
	_pipe(pan,Vector3(0.1,y-0.051,-1.2),Vector3(0.1,y-0.051,1.72),0.066,alloy)
	_pipe(pan,Vector3(0.1,y-0.049,-0.76),Vector3(0.1,y-0.049,-0.43),0.105,steel)
	_pipe(pan,Vector3(-0.48,y-0.019,1.67),Vector3(0.48,y-0.019,1.67),0.19,alloy)
	for side: float in [-1.0,1.0]:
		_box(pan,Vector3(0.51*side,y,0),Vector3(0.072,0.052,3.52),steel)
		for rib in 5:
			_box(pan,Vector3(0.34*side,y,0.39*rib-0.78),Vector3(0.28,0.042,0.045),steel)
		_pipe(pan,Vector3(-1.0,y+0.12,z*side),Vector3(1.0,y+0.12,z*side),0.126,graphite)
		_box(pan,Vector3(0,y,z*side),Vector3(1.27,0.067,0.132),steel)
		for axle: float in [-z,z]:
			var knuckle := Vector3(side*(0.92 if wagon else 0.79),y+0.043,axle)
			for mount: float in [-0.28,0.28]:
				_pipe(pan,knuckle,Vector3(side*0.35,y-0.01,axle+mount),0.075,steel)
		_pipe(pan,Vector3(0.34*side,y-0.015,1.67),Vector3(0.577*side,y-0.007,1.87),0.088,steel)
		_pipe(pan,Vector3(0.577*side,y-0.007,1.87),Vector3(0.577*side,y+0.04,2.1 if wagon else 2.31),0.088,steel)
		_pipe(pan,Vector3(0.32*side,y-0.019,1.67),Vector3(0.36*side,y-0.019,1.67),0.204,steel)
	_box(pan,Vector3(0,y,-1.38),Vector3(0.8,0.11,0.65),graphite)
	for rib in 7:
		_box(pan,Vector3(0,y-0.055,-1.59+rib*0.07),Vector3(0.59,0.029,0.026),steel)
	var finish := StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo = true
	finish.vertex_color_is_srgb = true
	finish.metallic = 0.46
	finish.roughness = 0.67
	pan.set_material(finish)
	return pan.commit()

func _box(pan: SurfaceTool, at: Vector3, size: Vector3, color: Color) -> void:
	for index in cube[Mesh.ARRAY_INDEX]:
		pan.set_color(color)
		pan.set_normal(cube[Mesh.ARRAY_NORMAL][index])
		pan.add_vertex(at+size*cube[Mesh.ARRAY_VERTEX][index])

func _pipe(pan: SurfaceTool, start: Vector3, end: Vector3, diameter: float, color: Color) -> void:
	var center := (start+end)*0.5
	var rot := Basis(Quaternion(Vector3.UP,start.direction_to(end)))
	var size := Vector3(diameter,start.distance_to(end),diameter)
	for index in tube[Mesh.ARRAY_INDEX]:
		pan.set_color(color)
		pan.set_normal(rot*tube[Mesh.ARRAY_NORMAL][index])
		pan.add_vertex(center + rot*(size*tube[Mesh.ARRAY_VERTEX][index]))
