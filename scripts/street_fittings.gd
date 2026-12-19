extends RefCounted

# Keep each breakaway object's geometry under its own physics root.
# The two crossing blades, for example, still rotate with the same post,
# but the fasteners and all the colours need only one draw call.
const TIMBER := preload("res://scripts/weathered_wood.gdshader")
const METAL := preload("res://scripts/static_enamel.gdshader")
var enamel := ShaderMaterial.new()
var wood := ShaderMaterial.new()

func _init() -> void:
	enamel.shader = preload("res://scripts/fitting_enamel.gdshader")
	enamel.set_shader_parameter("surface_grit", preload("res://assets/asphalt_07_Diffuse.jpg"))
	wood.shader = TIMBER
	wood.set_shader_parameter("slat_colors", true)

func weather(wet: bool) -> void:
	enamel.set_shader_parameter("wet", wet)
	wood.set_shader_parameter("wet", wet)

func pack(root: Node3D, cube: BoxMesh, distance: float) -> void:
	var slats: Array[MeshInstance3D] = []
	var frame: Array[MeshInstance3D] = []
	for piece: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		if piece.mesh != cube or piece.has_meta("dynamic_material") or piece.get_child_count() > 0:
			continue
		var paint := piece.material_override as ShaderMaterial
		if paint == null:
			continue
		if paint.shader == TIMBER:
			slats.append(piece)
		elif paint.shader == METAL:
			frame.append(piece)
	if not frame.is_empty():
		_build(root, frame, cube, enamel, distance)
	if not slats.is_empty():
		_build(root, slats, cube, wood, distance)

func _build(root: Node3D, pieces: Array[MeshInstance3D], cube: BoxMesh, finish: ShaderMaterial, distance: float) -> void:
	var poses := MultiMesh.new()
	poses.transform_format = MultiMesh.TRANSFORM_3D
	poses.use_colors = true
	poses.use_custom_data = finish == enamel
	poses.mesh = cube
	poses.instance_count = pieces.size()
	var inverse := root.global_transform.affine_inverse()
	for i in pieces.size():
		var piece := pieces[i]
		var paint := piece.material_override as ShaderMaterial
		poses.set_instance_transform(i, inverse * piece.global_transform)
		if finish == enamel:
			poses.set_instance_custom_data(i, paint.get_shader_parameter("paint"))
			poses.set_instance_color(i, channels(paint, piece.has_meta("street_blade")))
		else:
			poses.set_instance_color(i, paint.get_shader_parameter("stain"))
		piece.free()
	var draw := MultiMeshInstance3D.new()
	draw.name = "PaintedFrame" if finish == enamel else "WoodenSlats"
	draw.material_override = finish
	draw.multimesh = poses
	draw.visibility_range_end = distance
	draw.visibility_range_end_margin = distance * 0.1
	root.add_child(draw)

static func channels(paint: ShaderMaterial, street_name: bool) -> Color:
	return Color(paint.get_shader_parameter("paint_wear"),paint.get_shader_parameter("base_metallic"),float(street_name),1.0)
