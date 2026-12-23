extends RefCounted

# Both branches of the Hot Drop lesson and the indoor pan service use one
# Pepperoni mesh. Only the room in use ever has counter models in the tree.
static func material()->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://scripts/kitchen.gdshader")
	mat.set_shader_parameter("crumb",preload("res://assets/materials/griddle.res"))
	mat.set_shader_parameter("finish",preload("res://assets/materials/enamel.res"))
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		mat.set_shader_parameter("blister",load("res://assets/detail/baked_crust.res"))
		mat.set_shader_parameter("relish",load("res://assets/detail/relish.res"))
	return mat

static func piece(parent:Node3D,finish:Material,key:String,at:Vector3,size:=1.)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.name=key
	node.mesh=load("res://assets/missions/"+key+".res")
	node.material_override=finish
	node.position=at
	node.scale=Vector3.ONE*size
	parent.add_child(node)
	return node

static func hot_drop(parent:Node3D)->MeshInstance3D:
	var finish:=material()
	piece(parent,finish,"HotDrop",Vector3.ZERO)
	piece(parent,finish,"Pepperoni",Vector3.UP*.106,1.41)
	return piece(parent,finish,"Fold",Vector3(0,.187,-.321))

var display:Node3D

func stock(room:Node3D,kind:String)->void:
	if display:display.hide()
	if kind!="pizza":return
	if not display:
		display=Node3D.new()
		display.name="FreshPans"
		room.add_child(display)
		var finish:=material()
		for i in 2:
			var at:=Vector3(1.48+.48*i,1.0775,.086-.09*i)
			piece(display,finish,"BlackPan",at)
			piece(display,finish,"Pepperoni" if i==0 else "Garden",at+Vector3.UP*.007)
	display.show()
