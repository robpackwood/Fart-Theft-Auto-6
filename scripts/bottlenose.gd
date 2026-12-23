extends Skeleton3D

const ObjectValues := preload("res://scripts/object_values.gd")

# The Blender skin and vertex groups are shared. Each swimmer owns its pose.
const MODEL:=preload("res://assets/missions/Bottlenose.res")
const VENT:=Vector3(.0,.26,-.369)
const NOSE:=Vector3(.0,-.025,-1.15)
var body:=MeshInstance3D.new()

func fit(material:ShaderMaterial,index:int)->void:
	var skin:Skin=MODEL.get_meta("armature")
	var parents:PackedInt32Array=MODEL.get_meta("parents")
	for i in skin.get_bind_count():
		add_bone(skin.get_bind_name(i))
		var parent:=parents[i]
		set_bone_parent(i,parent)
		var bind:=skin.get_bind_pose(i).affine_inverse()
		set_bone_rest(i,bind if parent<0 else skin.get_bind_pose(parent)*bind)
	reset_bone_poses()
	body.name="Bottlenose"
	add_child(body)
	body.skeleton=NodePath("..")
	body.mesh=MODEL
	body.skin=skin
	body.material_override=material
	body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.extra_cull_margin=.82
	ObjectValues.write(body, "coat",[
		Vector4(.96,1.01,1.05,.08), Vector4(1.07,1.04,.99,.42), Vector4(.91,.934,.957,.85)][index])

func stroke(cycle:float,effort:float,bank:float,dive:float)->void:
	# Flukes trail the stock, then feather through the return stroke.
	# Local rotations preserve the length of every link through the kick.
	set_bone_pose_rotation(1,Quaternion(Vector3.RIGHT,.068*sin(cycle)*effort-.052*dive))
	set_bone_pose_rotation(2,Quaternion(Vector3.RIGHT,.155*sin(cycle-.59)*effort-.073*dive))
	set_bone_pose_rotation(3,Quaternion(Vector3.RIGHT,.255*sin(cycle-1.22)*effort))
	set_bone_pose_rotation(4,Quaternion(Vector3.RIGHT,.419*sin(cycle-2.48)*effort+.112*dive))
	for i in 2:
		var side:float=2.*i-1.
		var angle:float=side*(.113*sin(cycle*.5+.31)*effort-.23*absf(dive))-.87*bank
		set_bone_pose_rotation(5+i,Quaternion(Vector3.BACK,angle)*Quaternion(Vector3.RIGHT,.24*dive))
