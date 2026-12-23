extends RefCounted

# Two six-face exposures captured by docs/surfaces/block_light.gd.
const MORNING:=preload("res://assets/materials/puff_day.res")
const NIGHT:=preload("res://assets/materials/puff_night.res")

static func apply(surface:ShaderMaterial)->void:
	surface.set_shader_parameter("puff_day",MORNING)
	surface.set_shader_parameter("puff_night",NIGHT)

static func eyewear()->ShaderMaterial:
	var lens:=ShaderMaterial.new()
	lens.shader=preload("res://scripts/eyewear.gdshader")
	apply(lens)
	lens.set_shader_parameter("polishing",preload("res://assets/materials/enamel.res"))
	return lens
