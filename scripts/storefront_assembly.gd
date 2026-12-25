extends RefCounted

# The letters, symbols and electrical fittings keep their original positions.
# The brand, backdrop and Blender modules use a single surface at every range.
const PARTS := preload("res://assets/detail/storefront.res")
const Finishes := preload("res://scripts/surface_library.gd")
static var modules := {}

static func material() -> ShaderMaterial:
	var result := ShaderMaterial.new()
	result.shader = preload("res://scripts/shop_exterior.gdshader")
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		result.set_shader_parameter("suncloth",load("res://assets/detail/suncloth.res"))
		result.set_shader_parameter("verdigris",load("res://assets/detail/verdigris.res"))
		result.set_shader_parameter("spar_varnish",load("res://assets/detail/spar_varnish.res"))
	Finishes.metal(result)
	Finishes.timber(result)
	Finishes.cloth(result)
	result.set_shader_parameter("stone",preload("res://assets/materials/precast_concrete_wall_diff.jpg"))
	return result

static func attach(form:RefCounted, key:String, palette:Array) -> void:
	if not modules.has(key):
		modules[key] = PARTS.get_meta(key).surface_get_arrays(0)
	var shape: Array = modules[key]
	var offset: int = form.positions.size()
	var dyes: PackedColorArray = shape[Mesh.ARRAY_COLOR]
	var tags: PackedVector2Array = shape[Mesh.ARRAY_TEX_UV]
	form.positions.append_array(shape[Mesh.ARRAY_VERTEX])
	form.normals.append_array(shape[Mesh.ARRAY_NORMAL])
	for i in tags.size():
		form.colors.append(palette[roundi(tags[i].y)] * dyes[i])
		form.styles.append(Vector2(tags[i].x,0))
	for index: int in shape[Mesh.ARRAY_INDEX]:
		form.triangles.append(offset+index)

static func roof(style:int)->String:
	if style in [16,18]:return ""
	return "cloth" if style in [0,3,4,6] else "canopy"

static func assemble(form:RefCounted, style:int) -> ArrayMesh:
	var posts:bool = style in form.POLES
	var cover:=roof(style)
	var awning:=cover=="cloth"
	var long_sign := style in [1,2,3,4,5,7,10,13,14]
	var palette := [Color.WHITE,form.PAINT[style],form.TRIM[style]]
	attach(form,"shop",palette)
	attach(form,"crossbars4" if posts else "crossbars2",palette)
	if not cover.is_empty():
		attach(form,"marquee" if long_sign else "signboard",palette)
		if not awning:
			attach(form,"canopy",palette)
	var common: PackedInt32Array = form.triangles
	form.triangles = PackedInt32Array()
	if posts:attach(form,"colonnade_mid",palette)
	if awning:attach(form,"cloth_mid",palette)
	var distant:PackedInt32Array=common+form.triangles
	form.triangles = common
	if posts:attach(form,"colonnade",palette)
	if awning:attach(form,"cloth",palette)
	if cover=="canopy":attach(form,"canopy_lamps",palette)
	attach(form,"moulding",palette)
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=form.positions
	data[Mesh.ARRAY_NORMAL]=form.normals
	data[Mesh.ARRAY_COLOR]=form.colors
	data[Mesh.ARRAY_TEX_UV]=form.styles
	data[Mesh.ARRAY_INDEX]=form.triangles
	var shell:=ArrayMesh.new()
	shell.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{.014:distant})
	return shell
