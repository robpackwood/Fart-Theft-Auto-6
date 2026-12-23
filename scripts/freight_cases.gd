extends MultiMeshInstance3D

# One batch per location. The two meshes have different lengths and fold
# counts, with the same sized locks, cast corner pockets and hand grips.
# Leave the full turning radius between the hard drive limit and the
# inboard company panel, with a clear return behind it at the kerb.
const BERTH:=16.14
const SHORT:=preload("res://assets/missions/CargoShort.res")
const LONG:=preload("res://assets/missions/CargoLong.res")
const COLORS:=[Color("357978"),Color("b95135"),Color("395879"),
	Color("cb8232"),Color("7f4e45"),Color("386963")]

func _init(pier:bool)->void:
	name="DockFreight" if pier else "AuditFreight"
	var finish:=ShaderMaterial.new()
	finish.shader=preload("res://scripts/container_steel.gdshader")
	finish.set_shader_parameter("oxide",preload("res://assets/detail/quay_rust.res"))
	finish.set_shader_parameter("enamel",preload("res://assets/detail/coach_enamel.res"))
	finish.set_shader_parameter("half_height",1.729 if pier else 1.145)
	finish.set_shader_parameter("half_length",4. if pier else 2.125)
	material_override=finish
	var group:=MultiMesh.new()
	group.transform_format=MultiMesh.TRANSFORM_3D
	group.use_custom_data=true
	# Compatibility multiplies custom-data batches by the instance tint.
	group.use_colors=true
	group.mesh=LONG if pier else SHORT
	group.instance_count=10 if pier else 3
	multimesh=group
	if pier:
		var poses:Array[Transform3D]=[]
		for row in 2:
			for k in 5:
				var ink:Color=COLORS[(k+row*3)%COLORS.size()]
				var at:=Vector3(BERTH*(row*2-1),1.7295,-21.*k)
				install(5*row+k,at,ink)
				poses.append(Transform3D(Basis.IDENTITY,at))
		preload("res://scripts/rail_civil.gd").shadow(self,LONG,poses)
	else:
		visibility_range_end=292.
		visibility_range_end_margin=24.

func install(id:int,at:Vector3,ink:Color)->void:
	multimesh.set_instance_transform(id,Transform3D(Basis.IDENTITY,at))
	multimesh.set_instance_color(id,Color.WHITE)
	multimesh.set_instance_custom_data(id,Color(ink,fposmod((id+1)*.618034,1.)))
