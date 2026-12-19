extends RefCounted

# Rehearsals can seek the same gesture by shot time. The game instead
# starts the lift when the report opens, then uses the actual voice length.
const KEY:=&"witness_call"
const RAISE:=.54
const LOWER:=.55
const EXAMPLE:="Hello? Could you send a car? The air's gone bad."
const Phone:=preload("res://scripts/witness_phone.gd")
const Posture:=preload("res://scripts/citizen_posture.gd")
const Attention:=preload("res://scripts/citizen_attention.gd")
const Portrait:=preload("res://scripts/portrait.gd")

class Call extends SkeletonModifier3D:
	var actor:Node3D
	var face:Portrait
	var handset:MeshInstance3D
	var unit:float
	var hand_bind:Basis
	var index_bind:Basis
	var head:int
	var upper:int
	var lower:int
	var wrist:int
	var fingers:int
	var animation:AnimationPlayer
	var idle_weight:=.0
	var elapsed:=.0
	var duration:=3.5
	var mouth:Attention
	var speaking:=false
	var spoken_at:=RAISE
	var previous:Vector3
	var lift:=.0

	func setup(person:Node3D,portrait:Portrait,rig:Skeleton3D,skin:Skin)->void:
		name="WitnessCall"
		actor=person
		face=portrait
		previous=actor.position
		head=rig.find_bone("Head")
		upper=rig.find_bone("RightArm")
		lower=rig.find_bone("RightForeArm")
		wrist=rig.find_bone("RightHand")
		fingers=rig.find_bone("RightHandIndex1")
		animation=actor.get_meta("animation")
		idle_weight=float(animation.assigned_animation==Posture.IDLE)
		unit=1./rig.global_basis.x.length()
		for i in skin.get_bind_count():
			match skin.get_bind_name(i):
				&"RightHand":hand_bind=skin.get_bind_pose(i).basis.inverse().orthonormalized()
				&"RightHandIndex1":index_bind=skin.get_bind_pose(i).basis.inverse().orthonormalized()
		handset=MeshInstance3D.new()
		handset.name="Handset"
		handset.mesh=Phone.shared()
		handset.visibility_range_end=44.
		handset.visibility_range_end_margin=1.5
		handset.hide()
		add_child(handset)
		rig.add_child(self)
		person.set_meta(KEY,self)

	func end()->void:
		if not active:return
		active=false
		handset.hide()
		if speaking and is_instance_valid(face) and not face.listener.active:
			face.finish.set_shader_parameter("speech",Vector4.ZERO)
		if is_instance_valid(actor):actor.remove_meta(KEY)
		queue_free()

	func say(words:String,at:float)->void:
		spoken_at=at
		if words.is_empty():
			mouth=null
			if speaking and not face.listener.active:
				face.finish.set_shader_parameter("speech",Vector4.ZERO)
			speaking=false
			return
		# Generate silent syllables on a separate clock. Never take over
		# the live speech track or reset a glance, caption or conversation.
		mouth=Attention.new(face,null,0)
		mouth.speak(words,maxf(.1,duration-at-LOWER))

	func seek(age:float)->void:
		idle_weight=move_toward(idle_weight,float(animation.assigned_animation==Posture.IDLE),absf(age-elapsed)/.19)
		elapsed=age
		lift=smoothstep(.0,RAISE,age)*smoothstep(.0,LOWER,duration-age)
		if face.listener.active:
			speaking=false
			return
		if mouth:
			var shape:=mouth.line_pose(mouth.started+age-spoken_at)
			face.finish.set_shader_parameter("speech",shape*lift)
			speaking=true

	func _turn(rig:Skeleton3D,bone:int,basis:Basis,weight:float)->void:
		var parent:=rig.get_bone_global_pose(rig.get_bone_parent(bone))
		var local:=parent.basis.orthonormalized().transposed()*basis
		var rotation:=local.orthonormalized().get_rotation_quaternion()
		rig.set_bone_pose_rotation(bone,rig.get_bone_pose_rotation(bone).slerp(rotation,weight))

	func _process_modification_with_delta(_dt:float)->void:
		if not active or lift<=.0:
			handset.hide()
			return
		var rig:=get_skeleton()
		# The listener tips their head towards the receiver. Solve from
		# the moving portrait, including eye contact and the current stride.
		var beat:=sin(elapsed*8.2)+.32*sin(elapsed*13.8)
		if idle_weight>.0:_rest_free_arm(rig)
		var nod:=.037*beat+.17*sin(PI*lift)
		var tilt:=Basis(Vector3.BACK,.121+.018*sin(elapsed*3.6))*Basis(Vector3.RIGHT,nod)
		_turn(rig,head,rig.get_bone_global_pose(head).basis*tilt,lift)
		var look:=rig.get_bone_global_pose(head)*face.transform
		var direction:=look.basis.orthonormalized()
		var ear:=look*Vector3(-(.103 if face.flowing else .092),.097,.003)
		# The top of the glass rests against the ear, its base by the jaw.
		var held:=direction*Basis(Vector3.UP,-PI*.5+.14)*Basis(Vector3.BACK,.85)
		var center:=ear-held.y*(.066*unit)
		# Bind space: +Z extends along the fingers, +Y out of the palm.
		var grip:=Basis(Vector3.BACK,-.05)*Basis(Vector3.LEFT,Vector3.BACK,Vector3.UP)
		var palm:=held*grip
		var offset:=Vector3(.002,-.028,.112)*unit
		var goal:=center-palm*offset
		_reach(rig,goal,palm)
		var hand:=rig.get_bone_global_pose(wrist)
		var skin:=hand.basis.orthonormalized()*hand_bind.transposed()
		var reveal:=smoothstep(.023,.142,minf(elapsed,duration-elapsed))
		handset.visible=reveal>.001
		handset.transform=Transform3D((skin*grip.transposed()).scaled(Vector3.ONE*unit*maxf(.001,reveal)),
				hand.origin+skin*offset*reveal)

	func _rest_free_arm(rig:Skeleton3D)->void:
		# Idle gestures include touching an ear and folding both arms.
		# Let the spare hand fall loose while preserving a moving arm swing.
		var sway:=sin(elapsed*3.7+.15)
		var beat:=smoothstep(.91,1.53,elapsed)*(1.-smoothstep(1.72,2.45,elapsed))
		var weight:=idle_weight*smoothstep(.0,.79,lift)
		var elbow:=Vector3(.163,-1.,-.115+.049*sway+.09*beat).normalized()
		var fore:=Vector3(.036+.13*beat,-1.,.31+.052*sway+.325*beat).normalized()
		var a:=Vector3.FORWARD.slide(elbow).normalized()
		var b:=Vector3.FORWARD.slide(fore).normalized()
		var sleeve:=Basis(fore,.13)*Basis(b,fore,b.cross(fore))
		_turn(rig,rig.find_bone("LeftArm"),Basis(a,elbow,a.cross(elbow)),weight)
		_turn(rig,rig.find_bone("LeftForeArm"),sleeve,weight)
		_turn(rig,rig.find_bone("LeftHand"),Basis(fore,-.19)*sleeve,weight)

	func _reach(rig:Skeleton3D,goal:Vector3,palm:Basis)->void:
		var shoulder:=rig.get_bone_global_pose(upper).origin
		var joint:=rig.get_bone_global_pose(lower).origin
		var hand:=rig.get_bone_global_pose(wrist)
		var a:=shoulder.distance_to(joint)
		var b:=joint.distance_to(hand.origin)
		# Lift in an arc clear of the coat. Resolve the elbow in the
		# shoulder/wrist plane, favouring a low, slightly open elbow.
		var arc:=4.*lift*(1.-lift)
		var to:=hand.origin.lerp(goal,lift)-shoulder+Vector3(-.043,.01,.239)*unit*arc
		var d:=clampf(to.length(),absf(a-b)+.0001,a+b-.00001)
		var axis:=to.normalized()
		var along:=(d*d+a*a-b*b)/(2.*d)
		var pole:=Vector3(-.287+.198*lift,-axis.z,axis.y)
		var bend:=pole.slide(axis).normalized()
		var elbow:=axis*along+bend*sqrt(maxf(.0,a*a-along*along))
		var arm:=elbow.normalized()
		var fore:=(axis*d-elbow).normalized()
		var hinge:=fore.cross(arm).normalized()
		var reach:=smoothstep(.0,.59,lift)
		_turn(rig,upper,Basis(arm.cross(hinge),arm,hinge),reach)
		var first:=hand.basis.orthonormalized()*hand_bind.transposed()
		var back:=(Basis(Vector3.UP,.27*arc)*palm.y).slide(fore).normalized()
		var roll:=hinge.signed_angle_to(-back,fore)
		var lower_frame:=Basis(fore,clampf(roll,-1.45,1.45)*.74)*Basis(fore.cross(hinge),fore,hinge)
		_turn(rig,lower,lower_frame,reach)
		var line:=rig.get_bone_global_pose(lower).origin.direction_to(rig.get_bone_global_pose(wrist).origin)
		var across:=back.cross(line).normalized()
		var cradle:=Basis(across,line.cross(across),line)
		var hold:=first.slerp(cradle,smoothstep(.0,.43,lift)).slerp(palm,smoothstep(.64,1.,lift))
		_turn(rig,wrist,hold*hand_bind,1.)
		var curl:=hand_bind.transposed()*Basis(Vector3.RIGHT,-.17)*index_bind
		rig.set_bone_pose_rotation(fingers,rig.get_bone_pose_rotation(fingers).slerp(
				curl.orthonormalized().get_rotation_quaternion(),reach))

static func clear(person:Node3D)->void:
	if is_instance_valid(person) and person.has_meta(KEY):
		var take:Call=person.get_meta(KEY)
		if is_instance_valid(take):take.end()
		else:person.remove_meta(KEY)

static func _attach(person:Node3D)->Call:
	if not is_instance_valid(person) or not person.has_meta("portrait"):return null
	if person.has_meta(KEY):return person.get_meta(KEY)
	var face:=person.get_meta("portrait") as Portrait
	if not face or not face.listener or not face.get_parent() is BoneAttachment3D:return null
	var rig:=face.get_parent().get_parent() as Skeleton3D
	if not rig:return null
	for mesh:MeshInstance3D in rig.find_children("*","MeshInstance3D",true,false):
		if not mesh.skin or not mesh.has_meta("cut"):continue
		var take:=Call.new()
		take.setup(person,face,rig,mesh.skin)
		return take
	return null

static func pose(person:Node3D,elapsed_seconds:float,duration:=3.5,words:=EXAMPLE)->void:
	if elapsed_seconds<.0 or elapsed_seconds>=duration:
		clear(person)
		return
	var take:=_attach(person)
	if not take:return
	take.duration=duration
	if not take.mouth:take.say(words,RAISE)
	take.seek(elapsed_seconds)

# A second report may start while the first witness is still speaking.
# Only active calls have a modifier, and redialling reuses the same one.
var calls:Array[Call]=[]

func dial(person:Node3D)->void:
	var take:=_attach(person)
	if not take:return
	if take not in calls:calls.append(take)
	if take.elapsed>take.duration-LOWER:
		take.elapsed=RAISE*(take.duration-take.elapsed)/LOWER
	take.duration=take.elapsed+3.5
	take.say("Hello? Police?",take.elapsed+RAISE)

func answer(person:Node3D,words:String,spoken:float)->void:
	if not is_instance_valid(person) or not person.has_meta(KEY):return
	var take:Call=person.get_meta(KEY)
	take.duration=maxf(take.duration,take.elapsed+spoken+.1+LOWER)
	take.say(words if spoken<=.0 else "",take.elapsed)

func interrupt(person:Node3D)->void:
	if not is_instance_valid(person) or not person.has_meta(KEY):return
	var take:Call=person.get_meta(KEY)
	var remaining:=LOWER*minf(1.,take.elapsed/RAISE)
	take.elapsed=maxf(RAISE,take.elapsed)
	take.duration=take.elapsed+remaining
	take.say("",take.elapsed)

func speaker(person:Node3D)->Node3D:
	# A pooled walker can be reassigned before dispatch answers. Keep
	# the report, but do not pin a caption or voice to the new occupant.
	if not is_instance_valid(person):return null
	return person if person.has_meta(KEY) or not person.has_meta("portrait") else null

func step(g:Node3D,dt:float)->void:
	for i in range(calls.size()-1,-1,-1):
		var take:=calls[i]
		if not is_instance_valid(take) or not take.active:
			calls.remove_at(i)
			continue
		var person:=take.actor
		if take.elapsed+dt>=take.duration or not is_instance_valid(person) or not person.is_visible_in_tree() \
				or person.position.distance_squared_to(take.previous)>4. or g.injuries.is_active(person) \
				or g.boxing.rival==person or g.panic.is_active(person):
			take.end()
			calls.remove_at(i)
			continue
		take.previous=person.position
		# Overlay a flinch or a startle added in this same frame.
		var rig:=take.get_skeleton()
		if take.get_index()!=rig.get_child_count()-1:rig.move_child(take,-1)
		take.seek(take.elapsed+dt)

func reset()->void:
	for take in calls:
		if is_instance_valid(take):take.end()
	calls.clear()
