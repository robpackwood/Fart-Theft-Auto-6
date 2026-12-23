extends RefCounted

# Unique pairs for the ten car series and the wagon. The handed castings
# include a second index buffer for street distance. Keep the tire on the same
# rolling pivot as the disc. The brake saddle attaches to the steering knuckle.
const LIBRARY := preload("res://assets/detail/fleet_wheels.res")
const WAGON := 10
var cache: Dictionary = {}
var casting := ShaderMaterial.new()

func _init() -> void:
	casting.shader = preload("res://scripts/rim.gdshader")
	casting.resource_name = "casting"
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		casting.set_shader_parameter("lathe",load("res://assets/detail/burnish.res"))
	casting.set_shader_parameter("finish_map",preload("res://scripts/material_grain.gd").grain())

func build(donor: Mesh, id: int, side: float, personal := false) -> ArrayMesh:
	var key := (11 if personal else id)*2 + int(side < 0.)
	if cache.has(key):
		return cache[key]
	const Bean := preload("res://assets/detail/bean01.res")
	var model: ArrayMesh = Bean.get_meta("left" if side < 0. else "right") if personal else LIBRARY.get_meta("wheels")[key]
	var result := model.duplicate() as ArrayMesh
	result.surface_set_material(0,casting)
	if donor:
		for i in donor.get_surface_count():
			var mat := donor.surface_get_material(i)
			if not mat.resource_name.begins_with("rubber"):
				continue
			var slot := result.get_surface_count()
			result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,donor.surface_get_arrays(i))
			result.surface_set_material(slot,mat)
	cache[key] = result
	return result
