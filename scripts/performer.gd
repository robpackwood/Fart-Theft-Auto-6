extends Skeleton3D

# Blender deform bones follow the game's procedural controls. Their absolute
# targets include grounded feet, the grip on a prop and the door interaction.
const MAN := preload("res://assets/performers/player_man.res")
const WOMAN := preload("res://assets/performers/player_woman.res")
const RESIDENTS := [preload("res://assets/performers/resident_man.res"),preload("res://assets/performers/resident_woman.res")]
const ARM := [8,20]
const THIGH := [31,36]
var surface := MeshInstance3D.new()
var rest:Array[Transform3D]=[]
var posed:Array[Transform3D]=[]
var controls:Node3D

# Reuse the scene's skeleton node so animation tracks and attachments keep
# their targets. The bind transforms, hierarchy and weights come from Blender.
static func dress_resident(rig:Skeleton3D,body:MeshInstance3D,female:bool)->void:
	var model:ArrayMesh=RESIDENTS[int(female)]
	var skin:Skin=model.get_meta("armature")
	var parents:PackedInt32Array=model.get_meta("parents")
	for i in skin.get_bind_count():
		var bone:=rig.find_bone(skin.get_bind_name(i))
		var parent:=parents[i]
		var up:=rig.find_bone(skin.get_bind_name(parent)) if parent>=0 else -1
		assert(bone>=0 && rig.get_bone_parent(bone)==up)
		var bind:=skin.get_bind_pose(i).affine_inverse()
		rig.set_bone_rest(bone,bind if parent<0 else skin.get_bind_pose(parent)*bind)
	rig.reset_bone_poses()
	body.skin=skin

func attach(actor:Node3D)->void:
	controls=actor
	name="Performer"
	process_priority=80
	actor.add_child(self)
	surface.name="DressedBody"
	add_child(surface)
	surface.skeleton=NodePath("..")
	surface.material_override=actor.finish(actor.PURPLE)
	surface.extra_cull_margin=.9
	surface.lod_bias=2.3
	select_body(false)

func select_body(female:bool)->void:
	var geometry:ArrayMesh=WOMAN if female else MAN
	var skin:Skin=geometry.get_meta("armature")
	var parents:PackedInt32Array=geometry.get_meta("parents")
	var init:=get_bone_count()==0
	rest.resize(skin.get_bind_count())
	posed.resize(rest.size())
	for i in rest.size():
		if init:
			add_bone(skin.get_bind_name(i))
			set_bone_parent(i,parents[i])
		rest[i]=skin.get_bind_pose(i).affine_inverse()
		posed[i]=rest[i]
		set_bone_rest(i,rest[i] if parents[i]<0 else rest[parents[i]].affine_inverse()*rest[i])
	reset_bone_poses()
	surface.mesh=geometry
	surface.skin=skin
	sync()

func _process(_dt:float)->void:
	# Runs after the IK and prop solvers, even for manually staged characters.
	if is_visible_in_tree():
		sync()
		controls.drape(_dt)
	else:
		controls.fabric.reset()

func _target(i:int,axis:Basis,at:Vector3)->void:
	posed[i]=Transform3D(axis*rest[i].basis,at)
	var parent:=get_bone_parent(i)
	var local:=posed[i] if parent<0 else posed[parent].affine_inverse()*posed[i]
	set_bone_pose_position(i,local.origin)
	set_bone_pose_rotation(i,local.basis.orthonormalized().get_rotation_quaternion())

func sync()->void:
	var pelvis:Transform3D=controls.pelvis.transform
	var chest:Transform3D=controls.body.transform
	var base:=rest[0].origin
	_target(0,pelvis.basis,pelvis.origin)
	# Divide torsion over the lumbar and thoracic spine. The shoulder
	# target stays exact when punching, jumping or lifting a crate.
	for i in range(1,4):
		var arc:float=[.0,.24,.64,1.][i]
		var pivot:=rest[i].origin-base
		var spine:=pelvis.interpolate_with(chest,arc)
		_target(i,spine.basis,spine*pivot)
	var head:Transform3D=chest*controls.head.transform
	_target(4,chest.basis.slerp(head.basis,.46),chest*(rest[4].origin-base))
	_target(5,head.basis,head.origin)
	for i in 2:
		var side:=float(i*2-1)
		var arm:Transform3D=chest*controls.arms[i].transform
		var elbow:Transform3D=arm*controls.elbows[i].transform
		var wrist:Transform3D=elbow*controls.wrists[i].transform
		var bind_turn:=Basis(Vector3.BACK,-side*PI*.5)
		var shoulder:int=ARM[i]
		var clavicle:=chest*(rest[shoulder-1].origin-base)
		var neutral:=chest.basis*(rest[shoulder].origin-rest[shoulder-1].origin)
		var lift:=Quaternion(neutral.normalized(),(arm.origin-clavicle).normalized())
		_target(shoulder-1,Basis(lift)*chest.basis,clavicle)
		_target(shoulder,arm.basis*bind_turn,arm.origin)
		# Share pronation along the radius. The elbow-to-hand axis is
		# invariant under this roll, so the grip stays on its target.
		var roll:=Basis(Vector3.UP,controls.wrists[i].rotation.y*.44)
		_target(shoulder+1,elbow.basis*roll*bind_turn,elbow.origin)
		_target(shoulder+2,wrist.basis*bind_turn,wrist.origin)
		var thigh:Transform3D=controls.legs[i].transform
		var calf:Transform3D=thigh*controls.knees[i].transform
		var ankle:Transform3D=calf*controls.feet[i].transform
		var leg:int=THIGH[i]
		_target(leg,thigh.basis,thigh.origin)
		_target(leg+1,calf.basis,calf.origin)
		_target(leg+2,ankle.basis,ankle.origin)
