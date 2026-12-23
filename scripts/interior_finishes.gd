extends RefCounted

const FOLIAGE:=preload("res://assets/interiors/botanical.png")
const SWATCHES:=preload("res://assets/interiors/weaves.png")
const PRINTS:=preload("res://assets/interiors/island_prints.png")
const SURFACES:=preload("res://assets/interiors/millwork.png")
const TILES:=preload("res://assets/interiors/courtyard.png")
const FABRIC:=preload("res://assets/materials/poly_wool_herringbone_diff.jpg")
const HIDE:=preload("res://assets/materials/brown_leather_diff.jpg")
const HIDE_RELIEF:=preload("res://assets/materials/brown_leather_nor_gl.jpg")

static func dress(mat:ShaderMaterial)->void:
	mat.set_shader_parameter("heritage",preload("res://assets/materials/heritage.res"))
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		mat.set_shader_parameter("seat_weave",load("res://assets/detail/woven_cane.res"))
		mat.set_shader_parameter("firing",load("res://assets/detail/crazing.res"))
		mat.set_shader_parameter("polished_slab",load("res://assets/detail/calcite.res"))
		mat.set_shader_parameter("plaster_pores",load("res://assets/detail/acoustic.res"))
		mat.set_shader_parameter("oak_rays",load("res://assets/detail/quartersawn.res"))
		mat.set_shader_parameter("seat_grain",load("res://assets/detail/nappa.res"))
	if RenderingServer.get_current_rendering_method()=="gl_compatibility":
		preload("res://scripts/surface_library.gd").building_layers(mat)
	else:
		preload("res://scripts/surface_library.gd").timber(mat)
		mat.set_shader_parameter("terrazzo",preload("res://assets/materials/terrazzo.res"))
		mat.set_shader_parameter("boucle",preload("res://assets/materials/boucle.res"))
	mat.set_shader_parameter("swatches",SWATCHES)
	mat.set_shader_parameter("botanical",FOLIAGE)
	mat.set_shader_parameter("prints",PRINTS)
	mat.set_shader_parameter("faces",SURFACES)
	mat.set_shader_parameter("courtyard",TILES)
	mat.set_shader_parameter("twill",FABRIC)
	mat.set_shader_parameter("grain",HIDE)
	mat.set_shader_parameter("grain_n",HIDE_RELIEF)

static func tune(mat:ShaderMaterial,id:int,hue:Color,depth:=4.,width:=4.4)->void:
	mat.set_shader_parameter("phase",Vector2(posmod(id*7,601)/601.,posmod(id*37,457)/457.))
	mat.set_shader_parameter("lining",hue)
	mat.set_shader_parameter("extent",Vector2(width,depth))
	mat.set_shader_parameter("stone_type",float(posmod(id,3)))

# Room footprints double as a small distance field for contact shadows.
# Updated only when changing rooms, including when a cached floor returns.
static func contacts(mat:ShaderMaterial,areas:Array,window:=false)->void:
	var layout:=PackedVector4Array()
	layout.resize(24)
	for i in mini(areas.size(),24):
		var region:Rect2=areas[i]
		var center:=region.get_center()
		layout[i]=Vector4(center.x,center.y,region.size.x*.5,region.size.y*.5)
	mat.set_shader_parameter("units",layout)
	mat.set_shader_parameter("count_units",mini(24,areas.size()))
	mat.set_shader_parameter("clerestory",window)
