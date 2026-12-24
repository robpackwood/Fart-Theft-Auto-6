extends RefCounted

# Unique pairs for the ten car series and the wagon. The handed castings
# include a second index buffer for street distance. Keep the tire on the same
# rolling pivot as the disc. The brake saddle attaches to the steering knuckle.
const LIBRARY := preload("res://assets/detail/fleet_wheels.res")
const WAGON := 10
var cache: Dictionary = {}
var casting:=finish(false)

static func finish(saddle:bool)->ShaderMaterial:
	var casting:=ShaderMaterial.new()
	casting.shader = preload("res://scripts/rim.gdshader")
	casting.resource_name = "BrakeEnamel" if saddle else "casting"
	preload("res://scripts/block_light.gd").apply(casting)
	casting.set_shader_parameter("saddle",saddle)
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		casting.set_shader_parameter("lathe",load("res://assets/detail/burnish.res"))
	casting.set_shader_parameter("finish_map",preload("res://scripts/material_grain.gd").grain())
	return casting

func build(donor: Mesh, id: int, side: float) -> ArrayMesh:
	var key := id*2 + int(side < 0.)
	if cache.has(key):
		return cache[key]
	var kit := preload("res://scripts/fleet.gd").workshop(id)
	var model: ArrayMesh = kit.get_meta("left" if side < 0. else "right") if kit else LIBRARY.get_meta("wheels")[key]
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
