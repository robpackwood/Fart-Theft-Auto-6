extends RefCounted

# The core uses the empty fourth component of its floor records. Distant
# plates retain all four floor values, including the deli's parent tower.
const FACES:=preload("res://assets/detail/shop_faces.res")

static func place(grid:Image,span:int)->void:
	var sites:PackedVector2Array=FACES.get_meta("places")
	for i in sites.size()-1:
		var slot:=Vector2i(sites[i])+Vector2i(span/2,span/2+4*span)
		var levels:=grid.get_pixelv(slot)
		if levels.g<.1:
			levels.a=-1.-i
			grid.set_pixelv(slot,levels)

static func bind(surface:ShaderMaterial)->void:
	surface.set_shader_parameter("shop_faces",FACES)
	surface.set_shader_parameter("deli_lot",FACES.get_meta("deli"))
