extends RefCounted

const Fleet:=preload("res://scripts/fleet.gd")
const PANS:=preload("res://assets/detail/floorpan.res")
# Vertical clearance under the belly cover, relative to the 190 mm
# stamp on the assembly jig. Match the fifteen car bodies.
const CLEARANCE:=[.632,.414,.414,.704,.704,.89,1.045,1.062,.632,1.07,1.16,.61,.632,1.055,.414]
var cache:Dictionary[StringName,ArrayMesh]={}

static func layout(id:int)->StringName:
	if id in [7,8]:return &"TractionPack"
	if id in [1,2,5,11,14]:return &"DualBank"
	if id in [6,9]:return &"LadderFrame"
	return &"Floorpan"

func prepare()->void:
	if not cache.is_empty():return
	var finish:=ShaderMaterial.new()
	finish.shader=preload("res://scripts/floorpan.gdshader")
	finish.set_shader_parameter("grain",preload("res://scripts/material_grain.gd").grain())
	preload("res://scripts/block_light.gd").apply(finish)
	for name in PANS.get_meta_list():
		var panel:=PANS.get_meta(name).duplicate() as ArrayMesh
		panel.surface_set_material(0,finish)
		cache[name]=panel

func attach(car:Node3D,wagon:bool)->MeshInstance3D:
	var fitted:=car.get_node_or_null("RolloverChassis") as MeshInstance3D
	if fitted:
		fitted.show()
		return fitted
	prepare()
	var id:=10 if wagon else Fleet.design(car)
	var underside:=MeshInstance3D.new()
	underside.name="RolloverChassis"
	underside.mesh=cache[layout(id)]
	underside.scale=Vector3(1.,CLEARANCE[id],1.29/1.318 if wagon else float(car.get_meta("length_ratio",1.)))
	underside.visibility_range_end=55.
	car.add_child(underside)
	return underside
