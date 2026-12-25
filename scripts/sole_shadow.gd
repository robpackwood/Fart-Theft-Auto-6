extends MeshInstance3D

# Follow the final skeleton, including turns, the idle weight shift and all
# blended mocap tracks. A fall temporarily replaces the material and owns
# its own pose. Distant walkers share the inexpensive stationary patch.
const JOINTS := [&"Hips",&"Neck",&"HeadTop_End",
	&"LeftUpLeg",&"LeftLeg",&"LeftFoot",&"LeftToeBase",&"LeftArm",&"LeftForeArm",&"LeftHand",
	&"RightUpLeg",&"RightLeg",&"RightFoot",&"RightToeBase",&"RightArm",&"RightForeArm",&"RightHand"]
const FEET := [5,6,12,13]
var rig: Skeleton3D
var close: ShaderMaterial
var shared: ShaderMaterial
var indices := PackedInt32Array()
var points := PackedVector3Array()
var forward := false

func bind_model(model:Node3D) -> void:
	var rigs:=model.find_children("*","Skeleton3D",true,false)
	if rigs.is_empty():return
	rig=rigs[0]
	shared=material_override
	for joint in JOINTS:
		var id:=rig.find_bone(joint)
		if id<0:return
		indices.append(id)
	points.resize(indices.size())
	forward=RenderingServer.get_current_rendering_method()=="forward_plus"
	rig.skeleton_updated.connect(capture)

func capture() -> void:
	# A pending skeleton update can arrive between detaching the old
	# viewport and freeing its actors during a checkpoint reload.
	if not is_inside_tree() or not is_instance_valid(rig) or not rig.is_inside_tree():return
	if not is_visible_in_tree() or (material_override!=shared and material_override!=close):return
	var view:=get_viewport()
	if not view:return
	var camera:=view.get_camera_3d()
	if not camera:return
	var distance:=global_position.distance_squared_to(camera.global_position)
	if distance>24.*24.:
		if material_override!=shared:material_override=shared
		return
	if material_override==shared and distance>21.*21.:return
	if not close:
		close=shared.duplicate()
		close.set_shader_parameter("actor_kind",1)
	if material_override!=close:material_override=close
	close.set_shader_parameter("night",shared.get_shader_parameter("night")==true)
	var local:Transform3D=get_parent().global_transform.affine_inverse()*rig.global_transform
	local.origin.y-=position.y-.009
	if forward:
		for i in FEET:
			points[i]=local*rig.get_bone_global_pose(indices[i]).origin
	else:
		for i in indices.size():
			points[i]=local*rig.get_bone_global_pose(indices[i]).origin
		points[2]=points[2].lerp(points[1],.36)
	close.set_shader_parameter("joints",points)
