extends RefCounted

# All panels are rigid, Y-up in metres and look out along local +Z.
# The same graded material responds to rain and loss of power across town.
const FRAME := preload("res://assets/detail/FoundryFrame.res")
const HOIST := preload("res://assets/detail/FreightHoist.res")
const SWITCH := preload("res://assets/detail/SwitchBoard.res")
var finish := ShaderMaterial.new()
var counts := {}

func _init()->void:
	finish.shader = preload("res://scripts/district_metal.gdshader")
	finish.set_shader_parameter("brick",preload("res://assets/materials/factory_brick_diff.jpg"))
	finish.set_shader_parameter("brushed",preload("res://assets/detail/brightwork.res"))
	finish.set_shader_parameter("oxide",preload("res://assets/detail/quay_rust.res"))

func put(lot:Node3D, shape:ArrayMesh, side:int, offset:=Vector3.ZERO, casts:=true)->MeshInstance3D:
	var piece:=MeshInstance3D.new()
	piece.mesh=shape
	piece.material_override=finish
	piece.name=shape.resource_name+str(side)
	piece.rotation.y=side*PI*.5
	piece.position=piece.basis*(offset+Vector3.BACK*4.5)
	if not casts:piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lot.add_child(piece)
	counts[shape.resource_name]=int(counts.get(shape.resource_name,0))+1
	return piece

func foundry(city:Node3D, lot:Node3D, tile:Vector2i)->void:
	for side in 4:put(lot,FRAME,side)
	var left:=posmod(tile.x+2*tile.y,3)
	if left!=0:
		var lift:=put(lot,HOIST,2 if left==1 else 1)
		var bounds:=lift.mesh.get_aabb()
		city.register_camera_prop(lift,bounds.get_center(),bounds.size)
	var box:=put(lot,SWITCH,2,Vector3(-1.46,0,0),false)
	city.obstacle(box,Vector3(0,.96,.331),Vector2(.58,.494))
