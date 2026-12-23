extends Node3D

# The sea side of each Blender part faces +X. The left row is turned
# around its own up axis, preserving lettering, normals and winding.
const STEP:=3.175
const FIRST:=10.9125
const EDGE:=18.41
const CURB:=preload("res://assets/missions/PierKerb.res")
const PILE:=preload("res://assets/missions/PierFender.res")
const LAMP:=preload("res://assets/missions/PierLight.res")

func _init()->void:
	name="Apron"
	var finish:=ShaderMaterial.new()
	finish.shader=preload("res://scripts/pier_lights.gdshader")
	finish.set_shader_parameter("oxide",preload("res://assets/detail/quay_rust.res"))
	finish.set_shader_parameter("casting",preload("res://assets/materials/precast_concrete_wall_diff.jpg"))
	finish.set_shader_parameter("tide",preload("res://assets/materials/tideline.res"))
	_place(CURB,1,finish)
	_place(PILE,3,finish)
	_place(LAMP,6,finish)

static func apron()->Vector4:
	# First mast, spacing, last mast and lateral centre of the light pool.
	return Vector4(FIRST,6.*STEP,FIRST-36.*STEP,EDGE-3.87)

func _place(mesh:ArrayMesh,stride:int,finish:Material)->void:
	var group:=MultiMesh.new()
	group.transform_format=MultiMesh.TRANSFORM_3D
	group.use_custom_data=true
	group.use_colors=true
	group.mesh=mesh
	group.instance_count=2*ceili(40./stride)
	var poses:Array[Transform3D]=[]
	var id:=0
	for side in [-1,1]:
		var basis:=Basis(Vector3.UP,PI if side<0 else .0)
		for n in range(0,40,stride):
			var pos:=Vector3(side*EDGE,0.,FIRST-n*STEP)
			var pose:=Transform3D(basis,pos)
			poses.append(pose)
			group.set_instance_transform(id,pose)
			group.set_instance_color(id,Color.WHITE)
			group.set_instance_custom_data(id,Color(fposmod(float(id)*.619,1.),float(n%3),float(n%6),1.))
			id+=1
	var draw:=MultiMeshInstance3D.new()
	draw.name=mesh.resource_name
	draw.multimesh=group
	draw.material_override=finish
	add_child(draw)
	preload("res://scripts/rail_civil.gd").shadow(draw,mesh,poses)
