extends RefCounted

const ObjectValues := preload("res://scripts/object_values.gd")

# At street distance, use a shared shell with the same paint, glass and live
# lights. Blender reduces each donor panel in the same local coordinates.
const BODY_RANGE := 45.0
const WHEEL_RANGE := 31.0
const SHELL := preload("res://assets/detail/street_sedan.res")
var materials: Array[int] = []
var drum := CylinderMesh.new()

func build(source: ArrayMesh) -> void:
	var slots := {}
	for i in source.get_surface_count():
		slots[source.surface_get_material(i).resource_name] = i

	for i in SHELL.get_surface_count():
		materials.append(slots[SHELL.surface_get_name(i)])

	drum.radial_segments = 12
	drum.rings = 0
	drum.top_radius = 0.33
	drum.bottom_radius = 0.33
	drum.height = 0.25
	var tire := ShaderMaterial.new()
	tire.shader = preload("res://scripts/wheel_distance.gdshader")
	tire.set_shader_parameter("wheel_faces",preload("res://assets/detail/street_wheels.res"))
	drum.material = tire


func body(nearby: MeshInstance3D, car: Node3D, finish: int) -> void:
	var far := MeshInstance3D.new()
	far.name = "StreetBody"
	far.mesh = SHELL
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
