extends RefCounted

const ObjectValues := preload("res://scripts/object_values.gd")

# Keep each breakaway object's geometry under its own physics root.
# The two crossing blades, for example, still rotate with the same post,
# but the fasteners and all the colours need only one draw call.
const TIMBER := preload("res://scripts/weathered_wood.gdshader")
var enamel := ShaderMaterial.new()
var wood := ShaderMaterial.new()
const StreetObjects := preload("res://scripts/street_objects.gd")
const BOXES := preload("res://assets/detail/curbside.res")
const CASTINGS := preload("res://assets/detail/streetkit.res")
var casting := ShaderMaterial.new()

func _init() -> void:
	casting.shader = preload("res://scripts/street_cast.gdshader")
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		casting.set_shader_parameter("spar_varnish",load("res://assets/detail/spar_varnish.res"))
		casting.set_shader_parameter("sign_film",load("res://assets/detail/retroreflector.res"))
	preload("res://scripts/surface_library.gd").metal(casting)
	preload("res://scripts/surface_library.gd").timber(casting)
	enamel.shader = preload("res://scripts/fitting_enamel.gdshader")
	preload("res://scripts/surface_library.gd").metal(enamel)
	enamel.set_shader_parameter("surface_grit", preload("res://assets/asphalt_07_Diffuse.jpg"))
	wood.shader = TIMBER
	preload("res://scripts/surface_library.gd").timber(wood)
	wood.set_shader_parameter("slat_colors", true)

func weather(wet: bool) -> void:
	casting.set_shader_parameter("wet", wet)
	enamel.set_shader_parameter("wet", wet)
	wood.set_shader_parameter("wet", wet)

func install(prop: StreetObjects.Prop, mesh: ArrayMesh, reach: float, district:=Color.WHITE) -> void:
	var root := prop.root
	prop.contacts = mesh.get_meta("contact_points")
	prop.resting_axes = mesh.get_meta("resting_axes")
	prop.radius = mesh.get_meta("contact_radius")
	var body := MeshInstance3D.new()
	body.name = "PaintedFrame"
	body.mesh = mesh
	body.material_override = casting
	body.visibility_range_end = reach
	body.visibility_range_end_margin = reach * .1
	root.add_child(body)
	ObjectValues.write(body, "district_tint", Vector3(district.r,district.g,district.b))
	ObjectValues.write(body, "patina", float(posmod(hash(root.global_position), 127))/127.)

static func channels(paint: ShaderMaterial, street_name: bool) -> Color:
	return Color(paint.get_shader_parameter("paint_wear"),paint.get_shader_parameter("base_metallic"),float(street_name),1.0)
