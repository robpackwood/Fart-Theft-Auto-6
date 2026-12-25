extends SkeletonModifier3D

# The resident rig is authored in metres, +X in front and +Z to the right.
# Work in that frame, then rotate into the skeleton's +Z-forward space.
enum { COFFEE, PHONE, MARKET }
const TURN:=Basis(Vector3.UP,-PI*.5)
const MODELS:=[preload("res://assets/detail/SidewalkCoffee.res"),
	preload("res://assets/detail/TextMessage.res"),preload("res://assets/detail/Groceries.res")]
const JOINTS:=[&"RightArm",&"RightForeArm",&"RightHand",&"RightHandIndex1"]
const Finish:=preload("res://scripts/street_carry.gdshader")
# Front of the upper lip, measured on the actual head meshes at the
# two mouth heights. Keep the drinking slot on the near side of the lid.
const LIPS:={"singer":.111,"driver":.127,"porter":.121,"clerk":.108,"dancer":.116,
	"coach":.114,"reporter":.103,"bartender":.119,"baker":.101,"mayor":.107,"sailor":.122}
const SLOT:=Vector3(.0,.065,.031)
static var finish:ShaderMaterial
var head:int
var mouth:Vector3
var portrait:MeshInstance3D
var ids:=PackedInt32Array()
var bind:Array[Transform3D]=[]
var span:=Vector2.ZERO
var unit:=1.
var kind:=0
var phase:=.0
var seconds:=.0
var lift:=.0
var swing:=.0
var pendulum:=.0
var rate:=.0
var running:=false
var item:MeshInstance3D
var attachment:BoneAttachment3D
var wrist:=Transform3D.IDENTITY
var grip:=Vector3.ZERO

static func choice(id:int)->int:
	# Keep most hands free. Offsets avoid the head and walk cycles.
	var slot:=posmod(id*17+id/4,11)
	return slot if slot<=MARKET else -1

func attach(person:Node3D,type:int)->void:
	kind=type
	phase=fposmod(.161*int(person.get_meta("index")),.999)
	var model:Node3D=person.get_meta("actor_model")
	var rig:Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
	var shirt:MeshInstance3D=model.find_children("*","MeshInstance3D",true,false)[0]
	var skin:=shirt.skin
	portrait=person.get_meta("portrait")
	head=rig.find_bone("Head")
	var cast_name:=portrait.mesh.resource_path.get_file().get_basename()
	mouth=Vector3(.0,portrait.finish.get_shader_parameter("mouth_height"),LIPS[cast_name])
	unit=rig.global_basis.x.length()
	for key in JOINTS:
		ids.append(rig.find_bone(key))
		for i in skin.get_bind_count():
			if skin.get_bind_name(i)==key:
				bind.append(skin.get_bind_pose(i))
				break
		assert(bind.size()==ids.size() and ids[-1]>=0)
	for i in 2:
		span[i]=bind[i].affine_inverse().origin.distance_to(bind[i+1].affine_inverse().origin)*unit
	name="StreetCarry"
	rig.add_child(self)
	attachment=BoneAttachment3D.new()
	attachment.bone_name=JOINTS[2]
	rig.add_child(attachment)
	item=MeshInstance3D.new()
	item.name="HandProp"
	item.mesh=MODELS[kind]
	if not finish:
		finish=ShaderMaterial.new()
		finish.shader=Finish
	item.material_override=finish
	attachment.add_child(item)
	attachment.on_skeleton_update()
	grip=[Vector3(.004,-.054,.069),Vector3(.03631,-.05051,.06319),Vector3(.001,-.033,.078)][kind]
	# The hand mesh starts a little beyond the forearm bind pivot.
	grip+=Vector3(-.042,1.275,.763)-bind[2].affine_inverse().origin*unit
	rest()

func rest()->void:
	if active:active=false
	item.hide()
	lift=.0
	swing=.0
	pendulum=.0
	rate=.0

func follow(person:Node3D,animation:AnimationPlayer,dt:float,time:float)->void:
	if (not animation.active or not person.is_visible_in_tree() or person.has_meta("reaction")
			or person.get_meta("flee",.0)>.0 or person.get_meta("clothing").get_shader_parameter("seaside")):
		if active:rest()
		return
	active=true
	item.show()
	seconds=time
	var pace:=float(animation.current_animation==&"Human Armature|Walk")
	running=animation.current_animation in [&"Human Armature|Run",&"Human Armature|Sprint"]
	if running:pace=1.
	var cycle:=TAU*animation.current_animation_position/maxf(.01,animation.current_animation_length)
	var elapsed:=clampf(dt,.0,.18)
	swing=lerpf(swing,pace*sin(cycle),1.-exp(-elapsed*16.))
	var free:bool=not running and not portrait.listener.active and not is_instance_valid(portrait.listener.partner)
	if kind==MARKET:
		# Small-angle pendulum driven by the hand, integrated in bounded
		# steps so a walker on the far AI cadence never gains energy.
		var steps:=maxi(1,ceili(elapsed*90.))
		var h:=elapsed/steps
		for i in steps:
			rate+=h*(5.3*swing-32.*pendulum-5.4*rate)
			pendulum=clampf(pendulum+h*rate,-.29,.29)
	else:
		var t:=fposmod(time+phase*13.,13.)
		var amount:=.0
		if kind==COFFEE and free and pace==.0:
			amount=smoothstep(1.,1.82,t)*(1.-smoothstep(2.69,3.54,t))
		if kind==PHONE and free:
			amount=smoothstep(.4,1.5,t)*(1.-smoothstep(6.2,7.23,t))
			if lift>.38 and not portrait.listener.checking():
				portrait.listener.glance(item.global_position,.24)
		lift=lerpf(lift,amount,1.-exp(-elapsed*9.))

func _pose(rig:Skeleton3D,index:int,axis:Basis)->void:
	var parent:=rig.get_bone_parent(ids[index])
	var base:=rig.get_bone_global_pose(parent).basis.orthonormalized()
	var rotation:=base.transposed()*TURN*axis*bind[index].basis.orthonormalized().transposed()
	rig.set_bone_pose_rotation(ids[index],rotation.orthonormalized().get_rotation_quaternion())

func _process_modification_with_delta(_dt:float)->void:
	var rig:=get_skeleton()
	var shoulder:=TURN.transposed()*rig.get_bone_global_pose(ids[0]).origin*unit
	var wobble:=.011*sin(seconds*2.28+phase*TAU)
	var target:=Vector3.ZERO
	var pole:=Vector3(-.94,-1.,.53)
	var hand:=Basis(Vector3.UP,Vector3.BACK,Vector3.RIGHT)
	var prop:=Basis.IDENTITY
	var curl:=1.46
	match kind:
		COFFEE:
			var tipping:=Basis(Vector3.BACK,lift*.78+.034*swing)
			hand=tipping*Basis(Vector3.UP,.22+.59*lift)*hand
			prop=tipping*Basis(Vector3.UP,-PI*.5)
			target=shoulder+Vector3(.305+.032*swing,-.201+wobble,.024)
			if lift>.001:
				var lip:=TURN.transposed()*(rig.get_bone_global_pose(head)*portrait.transform*mouth)*unit
				var sip:=lip-prop*SLOT
				target=target.lerp(sip,lift)+Vector3(.107,.0,.0)*(4.*lift*(1.-lift))
		PHONE:
			var tilt:=Basis(Vector3.BACK,-1.03+.54*lift)
			prop=tilt*Basis(Vector3.UP,-PI*.5)
			# Tilt the fingers across the back of the case. The narrow
			# edge rests between the thumb and first knuckle.
			hand=prop*Basis(Vector3.BACK,-.2894)*Basis(Vector3.UP,PI*.5+1.24183)*hand
			target=shoulder+Vector3(.304+.041*swing,-.289+wobble,.017)
			target=target.lerp(shoulder+Vector3(.432,-.037,-.056),lift)
			curl=.88
		MARKET:
			prop=Basis(Vector3.BACK,pendulum)
			hand=Basis(Vector3.RIGHT,PI*.5)
			pole=Vector3(-1.,-.23,.35)
			target=shoulder+Vector3(.072+.138*swing,-.592+wobble,.223)
			curl=1.79
	var delta:=(target-hand*grip-shoulder).limit_length(span.x+span.y-.001)
	var length:=maxf(.001,delta.length())
	var axis:=delta/length
	var along:=(length*length+span.x*span.x-span.y*span.y)/(2.*length)
	var elbow:=axis*along+pole.slide(axis).normalized()*sqrt(maxf(.0,span.x*span.x-along*along))
	var upper:=elbow.normalized()
	var lower:=(delta-elbow).normalized()
	# Transport the wrist axis back down the sleeve to avoid overtwisting
	# the cuff. Correct for the small tilt of both bones in the bind pose.
	var a:=bind[0].affine_inverse().origin.direction_to(bind[1].affine_inverse().origin)
	var b:=bind[1].affine_inverse().origin.direction_to(bind[2].affine_inverse().origin)
	var fore:=Basis(Quaternion(hand*b,lower))*hand
	_pose(rig,0,Basis(Quaternion(a,upper)))
	_pose(rig,1,fore)
	_pose(rig,2,hand)
	_pose(rig,3,hand*Basis(Vector3.RIGHT,curl))
	wrist=rig.get_bone_global_pose(ids[2])
	var hinge:=bind[2].basis.orthonormalized()
	item.transform=Transform3D(hinge*hand.transposed()*prop/unit,
		hinge*(grip/unit))
