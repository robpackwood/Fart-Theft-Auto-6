extends RefCounted

const ObjectValues := preload("res://scripts/object_values.gd")
const Stock:=preload("res://assets/detail/loading.res")
const Indies:=preload("res://scripts/independents.gd")
const Finish:=preload("res://scripts/surface_library.gd")
const Style:=preload("res://scripts/high_street_details.gd")
# Each pair uses its own Cycles product photograph over one of the 16
# rooms. Keep the shop order aligned with Indies.SHOPS.
const SHELVES:=[
	0,1,14,3,4,5,1,7, 6,5,23,5,22,0,8,9,
	10,11,9,12,13,14,23,21, 11,5,7,23,4,22,4,15,
	8,19,16,12,17,10,5,20, 7,7,21,13,8,9,4,17,
	11,9,6,17,17,18,18,2, 3,14,5,0,23,17,0,19]
const ROOMS:=[5,12,9,8,7,8,14,4,5,13,9,4,14,13,15,7,12,14,5,5,6,4,8,11]
var finishes:Dictionary={}
var cases:=ShaderMaterial.new()

func _init()->void:
	cases.shader=preload("res://scripts/packing_case.gdshader")
	Finish.metal(cases)
	Finish.timber(cases)

func prepare(day_ended:bool,raining:bool)->void:
	cases.set_shader_parameter("wet",raining)
	for display in ROOMS.size():
		var finish:=ShaderMaterial.new()
		finish.shader=preload("res://scripts/independent_windows.gdshader")
		Finish.rooms(finish)
		Finish.glass(finish)
		Finish.metal(finish)
		finish.set_shader_parameter("wet",raining)
		finish.set_shader_parameter("night",day_ended)
		finish.set_shader_parameter("stock",float(ROOMS[display]))
		finish.set_shader_parameter("products",Stock.get_meta("shelf%02d"%display))
		finishes[display]=finish

func change_time(night:bool)->void:
	for material:ShaderMaterial in finishes.values():material.set_shader_parameter("night",night)

func weather(wet:bool)->void:
	cases.set_shader_parameter("wet",wet)
	for material:ShaderMaterial in finishes.values():material.set_shader_parameter("wet",wet)

func mount(windows:MeshInstance3D,id:int)->void:
	var pair:=windows.get_node_or_null("Showcases") as MeshInstance3D
	if id<Indies.FIRST:
		if pair:pair.hide()
		return
	if not pair:
		pair=MeshInstance3D.new()
		pair.name="Showcases"
		pair.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pair.mesh=Stock.get_meta("Arcade")
		windows.add_child(pair)
	pair.material_override=finishes[SHELVES[id-Indies.FIRST]]
	ObjectValues.write(pair, "enamel",Style.COLORS[id%12])
	pair.show()

func fixture(lot:Node3D,key:String,position:Vector3)->void:
	var item:=MeshInstance3D.new()
	item.name=key
	item.mesh=Stock.get_meta(key)
	item.position=position
	item.material_override=cases
	lot.add_child(item,true)
