extends RefCounted

# These are linear data maps. Load them once and let every instance of
# a material share the same texture and mip chain.
static func skin(material:ShaderMaterial) -> void:
	material.set_shader_parameter("complexion_field",preload("res://assets/portraits/complexion_field.res"))
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		material.set_shader_parameter("vellus",preload("res://assets/detail/vellus.res"))

static func stone(material:ShaderMaterial) -> void:
	material.set_shader_parameter("runoff_map",preload("res://assets/materials/weathering.res"))
	material.set_shader_parameter("mineral_map",preload("res://assets/materials/mineral.res"))
	material.set_shader_parameter("kiln",preload("res://assets/materials/clinker.res"))

static func glass(material:ShaderMaterial) -> void:
	material.set_shader_parameter("glass_film",preload("res://assets/materials/glazing.res"))

const TILING:=preload("res://assets/detail/shingles.res")

static func roofs(material:ShaderMaterial) -> void:
	material.set_shader_parameter("slate_courses",TILING.get_meta("Slate"))
	material.set_shader_parameter("split_slate",preload("res://assets/materials/slate.res"))

static func membrane(material:ShaderMaterial) -> void:
	material.set_shader_parameter("cap_sheet",preload("res://assets/detail/membrane.res"))
	material.set_shader_parameter("grit",preload("res://assets/asphalt_07_Diffuse.jpg"))

static func gardens(material:ShaderMaterial) -> void:
	material.set_shader_parameter("sward",preload("res://assets/materials/lawn.res"))

static func rooms(material:ShaderMaterial) -> void:
	material.set_shader_parameter("window_sets",preload("res://assets/interiors/window_sets.res"))

static func asphalt(material:ShaderMaterial) -> void:
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		material.set_shader_parameter("compression_bed",load("res://assets/detail/aggregate.res"))
	material.set_shader_parameter("bitumen_field",preload("res://assets/detail/tar.res"))
	material.set_shader_parameter("macadam",preload("res://assets/materials/macadam.res"))
	material.set_shader_parameter("fissures",preload("res://assets/materials/fissures.res"))

static func pavers(material:ShaderMaterial) -> void:
	material.set_shader_parameter("broom_finish",preload("res://assets/materials/concrete.res"))

static func metal(material:ShaderMaterial) -> void:
	material.set_shader_parameter("powder_coat",preload("res://assets/materials/enamel.res"))
	material.set_shader_parameter("rolled_steel",preload("res://assets/materials/pressed.res"))

static func timber(material:ShaderMaterial) -> void:
	material.set_shader_parameter("walnut",preload("res://assets/materials/walnut.res"))

static func cloth(material:ShaderMaterial) -> void:
	material.set_shader_parameter("canvas_fibres",preload("res://assets/materials/boucle.res"))
