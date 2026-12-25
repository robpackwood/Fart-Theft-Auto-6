extends RefCounted

# Only fixed opaque pieces of standard lots are eligible. Movable
# furniture, scripted lights, lettering, and the panes and trim of the
# towers retain their own transforms, materials and visibility ranges.
const Fittings := preload("res://scripts/street_fittings.gd")
const PAINT := preload("res://scripts/street_material.gdshader")
const HARDWARE := preload("res://scripts/static_enamel.gdshader")
const BLOCKS := 2
enum Kind { FIXED, LENS, POOL, SHADOW }

class Group:
	var shape: Mesh
	var finish: Material
	var casts: GeometryInstance3D.ShadowCastingSetting
	var radius: float
	var kind: Kind
	var poses: Array[Transform3D] = []
	var pigments := PackedColorArray()
	var finishes := PackedColorArray()

var _groups := {}
var _paint: ShaderMaterial
var _pigments: Dictionary[Material, Color] = {}
var _origin: Transform3D
var _span: float

func begin(city: Node3D) -> void:
	_origin = city.global_transform.affine_inverse()
	_span = city.BLOCK * BLOCKS
	_paint = ShaderMaterial.new()
	_paint.shader = PAINT
	preload("res://scripts/surface_library.gd").metal(_paint)
	_paint.set_shader_parameter("pigment_per_instance", true)
	_paint.set_shader_parameter("grain_map", preload("res://assets/concrete_tile_facade_Diffuse.jpg"))

func _pigment(finish: ShaderMaterial) -> Color:
	if not _pigments.has(finish):
		var tint: Color = finish.get_shader_parameter("tint")
		# The other three channels hold sRGB. The alpha channel carries both
		# metallic amount (0 or .3) and the emissive flag, in half precision.
		tint.a = float(finish.get_shader_parameter("metallic_amount"))
		if finish.get_shader_parameter("luminous"):
			tint.a += 1.0
		_pigments[finish] = tint
	return _pigments[finish]

func _bucket(shape: Mesh, finish: Material, at: Vector3, casts: GeometryInstance3D.ShadowCastingSetting, radius: float, kind: Kind) -> Group:
	var cell := Vector2i(floori(at.x / _span), floori(at.z / _span))
	var key := [cell, finish, shape, casts, radius, kind]
	if not _groups.has(key):
		var pool := Group.new()
		pool.finish = finish
		pool.shape = shape
		pool.casts = casts
		pool.radius = radius
		pool.kind = kind
		_groups[key] = pool
	return _groups[key]

# Called by the original lot builder on its same-material box groups.
# Separate small fittings from structural pieces so they still retire
# early. Extend ranges by half the cluster diagonal to cover both edges.
func collect(city: Node3D, pieces: Array) -> bool:
	var first: MeshInstance3D = pieces[0]
	var finish := first.material_override as ShaderMaterial
	if not finish or city.tower_trim.has(finish):
		return false
	var colored := finish.shader == PAINT
	var glazing: bool = finish == city._glass
	var surface: bool = glazing or finish == city.facade_sidewalk or city.shop_glass.has(finish) or city.roof_materials.values().has(finish)
	if not surface and not colored and finish.shader != HARDWARE and finish != city.planter_soil:
		return false
	var span := 0.0
	for piece: MeshInstance3D in pieces:
		if not piece.is_visible_in_tree() or piece.visibility_range_end > 0.0 or piece.visibility_range_begin > 0.0 or piece.get_child_count() != 0:
			return false
		var size := piece.scale.abs()
		span = maxf(span, maxf(size.x, maxf(size.y, size.z)))
	var radius := 0.0 if span >= 1.9 else 139.0
	if glazing:
		radius = 198.0
	var pigment := _pigment(finish) if colored else Color.WHITE
	var common := _paint if colored else finish
	var hardware := finish.shader == HARDWARE
	var channels := Color.WHITE
	if hardware:
		common = city.fittings.enamel
		pigment = finish.get_shader_parameter("paint")
		channels = Fittings.channels(finish, false)
	for piece: MeshInstance3D in pieces:
		var pose := _origin * piece.global_transform
		var group := _bucket(piece.mesh, common, pose.origin, piece.cast_shadow, radius, Kind.FIXED)
		group.poses.append(pose)
		if colored or hardware:
			group.pigments.append(pigment)
		if hardware:
			group.finishes.append(channels)
		piece.free()
	return true

func decal(piece: MeshInstance3D, kind: Kind) -> void:
	var pose := _origin * piece.global_transform
	var radius := 145.0 if kind == Kind.SHADOW else 297.0
	var group := _bucket(piece.mesh, piece.material_override, pose.origin, piece.cast_shadow, radius, kind)
	group.poses.append(pose)
	piece.free()

func finish(city: Node3D) -> void:
	var container := Node3D.new()
	container.name = "FixedStreetDetails"
	city.add_child(container)
	for group: Group in _groups.values():
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_custom_data = not group.pigments.is_empty()
		batch.use_colors = not group.finishes.is_empty()
		batch.mesh = group.shape
		batch.instance_count = group.poses.size()
		for i in group.poses.size():
			batch.set_instance_transform(i, group.poses[i])
			if batch.use_custom_data:
				batch.set_instance_custom_data(i, group.pigments[i])
			if batch.use_colors:
				batch.set_instance_color(i, group.finishes[i])
		var item := MultiMeshInstance3D.new()
		item.multimesh = batch
		item.material_override = group.finish
		item.cast_shadow = group.casts
		if group.radius > 0.0:
			item.visibility_range_end = group.radius + _span * 0.71
			item.visibility_range_end_margin = 8.0
			if group.kind != Kind.SHADOW:
				preload("res://scripts/street_detail.gd").soften(item,26.)
		match group.kind:
			Kind.LENS:
				city.lamp_lenses.append(item)
			Kind.POOL:
				item.visible = city.night
				city.lamp_pools.append(item)
		container.add_child(item)
	_groups.clear()
	_pigments.clear()
