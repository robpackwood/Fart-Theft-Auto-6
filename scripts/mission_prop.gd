extends RefCounted
const FINISH:=preload("res://scripts/mission_prop.gdshader")
const DETAIL:=preload("res://assets/missions/Scuffs.res")

static func coating(afloat:=false)->ShaderMaterial:
	var material:=ShaderMaterial.new()
	material.shader=FINISH
	material.set_shader_parameter("grain",DETAIL)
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
