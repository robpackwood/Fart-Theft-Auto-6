extends RefCounted

const ObjectValues := preload("res://scripts/object_values.gd")

# At street distance, use a shared shell with the same paint, glass and live
# lights. Build it in the local coordinates of the imported car (X is length).
const BODY_RANGE := 32.0
const WHEEL_RANGE := 24.0
var shell := ArrayMesh.new()
var materials: Array[int] = []
var drum := CylinderMesh.new()

func build(source: ArrayMesh) -> void:
	var slots := {}
	for i in source.get_surface_count():
		slots[source.surface_get_material(i).resource_name] = i

	var skin := _surface(slots["paint"])
	var glass := _surface(slots["glass.001"])
	var trim := _surface(slots["black.001"])
	var tail := _surface(slots["redlens"])
	var front := _surface(slots["clearlens"])
	var levels := [
		_ring(0.22, 2.22, 2.23, 0.777, 0.146),
		_ring(0.39, 2.35, 2.37, 0.841, 0.165),
		_ring(0.75, 2.35, 2.37, 0.912, 0.170),
		_ring(0.86, 2.34, 2.35, 0.912, 0.160),
		_ring(0.943, 2.19, 2.31, 0.858, 0.110),
		_ring(0.979, 1.35, 1.35, 0.846, 0.076),
		_ring(1.367, 0.68, 0.79, 0.685, 0.057),
		_ring(1.394, 0.64, 0.74, 0.643, 0.058)
	]
	for j in levels.size()-1:
		var lower: PackedVector3Array = levels[j]
		var upper: PackedVector3Array = levels[j+1]
		for i in lower.size():
			var next := (i+1) % lower.size()
			var target := glass if j == 5 and i % 2 == 0 else skin
			_tri(target,lower[i],lower[next],upper[next])
			_tri(target,lower[i],upper[next],upper[i])
	for i in range(1,7):
		_tri(skin,levels[-1][0],levels[-1][i],levels[-1][i+1])
		_tri(trim,levels[0][0],levels[0][i+1],levels[0][i])
	for side: float in [-1.0,1.0]:
		_box(front,Vector3(-2.354,0.776,0.6*side),Vector3(0.068,0.122,0.34))
		_box(tail,Vector3(2.35,0.837,0.602*side),Vector3(0.098,0.151,0.387))
		_box(trim,Vector3(-0.88,1.06,0.933*side),Vector3(0.16,0.106,0.265))
	_box(trim,Vector3(-2.367,0.621,0),Vector3(0.059,0.205,0.91))
	_box(trim,Vector3(2.347,0.35,0),Vector3(0.083,0.124,1.36))
	for surface: SurfaceTool in [skin, glass, trim, tail, front]:
		surface.generate_normals()
		surface.commit(shell)

	drum.radial_segments = 12
	drum.rings = 0
	drum.top_radius = 0.33
	drum.bottom_radius = 0.33
	drum.height = 0.25
	var tire := ShaderMaterial.new()
	tire.shader = preload("res://scripts/wheel_distance.gdshader")
	tire.set_shader_parameter("wheel_faces",preload("res://assets/detail/street_wheels.res"))
	drum.material = tire


func _surface(slot: int) -> SurfaceTool:
	materials.append(slot)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	return surface

func _ring(y: float, nose: float, rear: float, width: float, bevel: float) -> PackedVector3Array:
	return PackedVector3Array([
		Vector3(-nose+bevel,y,-width),Vector3(rear-bevel,y,-width),
		Vector3(rear,y,-width+bevel),Vector3(rear,y,width-bevel),
		Vector3(rear-bevel,y,width),Vector3(-nose+bevel,y,width),
		Vector3(-nose,y,width-bevel),Vector3(-nose,y,-width+bevel)
	])

func _tri(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)

func _box(surface: SurfaceTool, center: Vector3, size: Vector3) -> void:
	var box := BoxMesh.new()
	box.size = size
	var arrays := box.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i: int in arrays[Mesh.ARRAY_INDEX]:
		surface.add_vertex(verts[i] + center)

func body(nearby: MeshInstance3D, car: Node3D, finish: int) -> void:
	var far := MeshInstance3D.new()
	far.name = "StreetBody"
	far.mesh = shell
	far.transform = nearby.transform
	far.custom_aabb = nearby.get_aabb()
	for i in materials.size():
		far.set_surface_override_material(i, nearby.get_active_material(materials[i]))
	nearby.visibility_range_end = BODY_RANGE
	far.visibility_range_begin = BODY_RANGE
	car.add_child(far)
	ObjectValues.write(far, "sedan_livery", finish)
	ObjectValues.write(far, "sedan_rear_glass", true)

func wheel(nearby: MeshInstance3D, pivot: Node3D, series: int) -> void:
	var far := MeshInstance3D.new()
	far.name = "StreetWheel"
	far.mesh = drum
	ObjectValues.write(far, "wheel_series",float(series))
	far.rotation.z = PI / 2.0
	nearby.visibility_range_end = WHEEL_RANGE
	far.visibility_range_begin = WHEEL_RANGE
	pivot.add_child(far)
