extends RefCounted
const FINISH:=preload("res://scripts/mission_prop.gdshader")
const DETAIL:=preload("res://assets/missions/Scuffs.res")

static func coating(afloat:=false)->ShaderMaterial:
	var material:=ShaderMaterial.new()
	material.shader=FINISH
	material.set_shader_parameter("grain",DETAIL)
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		material.set_shader_parameter("die_texture",preload("res://assets/detail/moulded.res"))
		material.set_shader_parameter("ink_stock",preload("res://assets/detail/letterpress.res"))
		material.set_shader_parameter("crust_detail",preload("res://assets/detail/baked_crust.res"))
		material.set_shader_parameter("filling_detail",preload("res://assets/detail/relish.res"))
		material.set_shader_parameter("rolled_tin",preload("res://assets/detail/tinplate.res"))
	material.set_shader_parameter("afloat",afloat)
	return material

static func mount(parent:Node3D,mesh:ArrayMesh,material:ShaderMaterial,at:=Vector3.ZERO)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.name=mesh.resource_name
	node.mesh=mesh
	node.position=at
	node.material_override=material
	parent.add_child(node)
	return node
