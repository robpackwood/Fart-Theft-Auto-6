extends RefCounted

# Compatibility shares a single light-space depth pass between the road and
# the street lens. Shear each roof onto the ground plane, with height as depth.
# Only the sun vector changes as time passes. No CPU maps or per-lot draws.
const SIZE := 2048
const SPAN := 270.0
var volumes: Array[AABB] = []
var projection: SubViewport
var atlas: ViewportTexture
var last_axis := Vector3.ZERO

func box(center: Vector3, size: Vector3) -> void:
	volumes.append(AABB(center - size * 0.5, size))

func build(city: Node3D, surfaces: Array) -> void:
	projection = SubViewport.new()
	projection.name = "StreetElevation"
	projection.size = Vector2i(SIZE, SIZE)
	projection.own_world_3d = true
	projection.gui_disable_input = true
	projection.render_target_update_mode = SubViewport.UPDATE_DISABLED
	city.add_child(projection)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = SPAN
	camera.near = 0.5
	camera.far = 100.0
	camera.rotation_degrees.x = -90.0
	camera.position.y = 84.0
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color.BLACK
	projection.add_child(camera)
	var caster := MultiMeshInstance3D.new()
	caster.multimesh = MultiMesh.new()
	caster.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	caster.multimesh.mesh = BoxMesh.new()
	caster.multimesh.instance_count = volumes.size()
	for i in volumes.size():
		var item := volumes[i]
		var size := item.size
		if size.x > 5.0 and size.z > 5.0:
			size -= Vector3(0.34,0.0,0.34)
		caster.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(size), item.get_center()))
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/street_elevation.gdshader")
	caster.material_override = material
	caster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	projection.add_child(caster)
	atlas = projection.get_texture()
	for surface: ShaderMaterial in surfaces:
		surface.set_shader_parameter("street_print", atlas)
	apply(surfaces, 0.42)
	move(city.sun.global_basis.z)

func move(axis: Vector3) -> void:
	if projection != null and axis.y > 0.0 and not axis.is_equal_approx(last_axis):
		last_axis = axis
		projection.render_target_update_mode = SubViewport.UPDATE_ONCE

func apply(surfaces: Array, strength: float) -> void:
	for surface: ShaderMaterial in surfaces:
		surface.set_shader_parameter("print_strength", strength)
