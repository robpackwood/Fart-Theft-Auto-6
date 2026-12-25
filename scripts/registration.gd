extends RefCounted

const SHEET:=preload("res://assets/detail/registration.res")
const FINISH:=preload("res://scripts/registration.gdshader")
const DIES:="0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ-"

# The rigid parent moves with the bumper. One mesh carries the housing,
# stamped lettering, permit and lamps through every camera distance.
static func press(number:String,wear:float)->MeshInstance3D:
	assert(number.length()>0 and number.length()<=8)
	var digits:=[Vector4.ZERO,Vector4.ZERO]
	for i in number.length():
		var index:=DIES.find(number[i])
		assert(index>=0)
		digits[i/4][i%4]=index
	var film:=ShaderMaterial.new()
	film.shader=FINISH
	film.set_shader_parameter("first",digits[0])
	film.set_shader_parameter("last",digits[1])
	film.set_shader_parameter("count",float(number.length()))
	film.set_shader_parameter("wear",wear)
	film.set_shader_parameter("estate",number.begins_with("WGN"))
	film.set_shader_parameter("grain",preload("res://scripts/material_grain.gd").grain())
	film.set_shader_parameter("dies",SHEET.get_meta("dies"))
	var plate:=MeshInstance3D.new()
	plate.name="Stamp"
	plate.mesh=SHEET
	plate.material_override=film
	plate.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plate.set_meta("registration",number)
	return plate
