extends SkeletonModifier3D

# A small additive performance on near street rigs only. The walk loops
# and collision controller still own the hips, planted feet and route.
const Carry:=preload("res://scripts/street_carry.gd")
var carry:Carry
const Transfer:=preload("res://scripts/travel_pose.gd")
const Pose:=preload("res://scripts/captured_pose.gd")
const JOINTS:=[&"Spine",&"Spine2",&"Head",&"LeftArm",&"LeftForeArm",&"RightArm",&"RightForeArm"]
var bones:=PackedInt32Array()
var state:=Transfer.new()
var pose:=PackedVector3Array()
var previous:=Vector3.INF
var yaw:=.0
var interval:=.0

func attach(person:Node3D)->void:
	var body:Node3D=person.get_meta("actor_model")
	var skeleton:Skeleton3D=body.find_children("*","Skeleton3D",true,false)[0]
	for key in JOINTS:
		var bone:=skeleton.find_bone(key)
		assert(bone>=0)
		bones.append(bone)
	pose.resize(Pose.STRIDE)
	active=false
	name="ShoulderTransfer"
	skeleton.add_child(self)
	person.set_meta("shoulder_transfer",self)
	if person.has_meta("street_outfit") and not person.get_meta("clothing").get_shader_parameter("freight_worker"):
		var type:=Carry.choice(int(person.get_meta("index")))
		if type>=0:
			carry=Carry.new()
			carry.attach(person,type)

func clear()->void:
	if active:active=false
	previous=Vector3.INF

func follow(person:Node3D,animation:AnimationPlayer,dt:float,near:bool)->void:
	if not near or not animation.active or not person.is_visible_in_tree() or dt<.0001 or dt>.113:
		clear()
		return
	# Called before the next AI step. Measure the completed step against
	# its own interval so frames of different lengths don't induce a jerk.
	var gap:=previous.distance_squared_to(person.position)
	if gap>(.05+interval*6.2)**2 or interval<=.0:
		state.reset()
		active=false
	else:
		var speed:=sqrt(gap)/interval
		var phase:=TAU*animation.current_animation_position/maxf(.01,animation.current_animation_length)
		state.advance(interval,speed,angle_difference(yaw,person.rotation.y),phase,.42)
		active=state.release<1. || state.launch<1. || absf(state.corner)>.025
		if active:
			pose.fill(Vector3.ZERO)
			state.apply(pose)
	previous=person.position
	yaw=person.rotation.y
	interval=dt

# The rig faces +Z. Remove the parent's existing orientation before
# applying each extra rotation, so a bent elbow keeps its flexion.
func _turn(rig:Skeleton3D,bone:int,angles:Vector3)->void:
	var parent:=rig.get_bone_parent(bone)
	var basis:=rig.get_bone_global_pose(parent).basis.orthonormalized()
	var delta:=Basis.from_euler(angles*Vector3(-1.,1.,-1.))
	var local:=basis.transposed()*delta*basis
	rig.set_bone_pose_rotation(bone,(local.get_rotation_quaternion()*rig.get_bone_pose_rotation(bone)).normalized())

func _process_modification_with_delta(_dt:float)->void:
	var rig:=get_skeleton()
	var chest:=pose[Pose.CHEST]
	_turn(rig,bones[0],chest*.29)
	_turn(rig,bones[1],chest*.45)
	_turn(rig,bones[2],(pose[Pose.HEAD]-chest)*.72)
	for side in 2:
		var arm:=pose[Pose.ARM+side*Pose.SIDE]
		_turn(rig,bones[3+side*2],Vector3(arm.x*.62,.0,arm.z*.51))
		_turn(rig,bones[4+side*2],Vector3(arm.y*.48,.0,.0))
