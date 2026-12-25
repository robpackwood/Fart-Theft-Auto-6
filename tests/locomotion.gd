extends SceneTree

# Sample the game's animation clips on the imported citizen skeleton. This
# catches flips and slipping feet that are invisible in a single bind pose.
const Art := preload("res://scripts/actor_art.gd")
const Tailor := preload("res://scripts/citizen_tailor.gd")
const MOVES := [Art.Pose.WALK,Art.Pose.RUN,Art.Pose.SPRINT]
const RATES := [Art.Gait.WALK,Art.Gait.RUN,Art.Gait.SPRINT]
const SIDES := ["Left","Right"]
const SAMPLES := 128

class Stage extends Node3D:
	signal rain_changed(wet:bool)
	var wet := false
	func wet_footstep_height(_point:Vector3) -> float:
		return .023

var stage := Stage.new()
var art:Art
var failures := 0
var max_turn := .0
var wrist_flex := .0
var elbow_flex := .0
var planted_drift := .0
var steady_seats := true
var shifts_weight := true
var min_height := INF
var max_clearance := -INF

func _initialize() -> void:
	call_deferred("run")

func check(ok:bool, label:String) -> void:
	if ok:
		print("OK ",label)
	else:
		push_error("FAIL "+label)
		failures+=1

func person(id:int) -> Node3D:
	var actor := Node3D.new()
	stage.add_child(actor)
	actor.rotation.y=PI
	art.person(actor,Color("7191bf"),id)
	return actor

func feet(body:MeshInstance3D) -> Array[PackedVector3Array]:
	# Toes and heels roll as one shoe. Transform the actual tread vertices
	# from bind space into the foot joint's local coordinates.
	var points:Array[PackedVector3Array]=[PackedVector3Array(),PackedVector3Array()]
	var binds := {}
	for j in body.skin.get_bind_count():
		binds[body.skin.get_bind_name(j)]=body.skin.get_bind_pose(j)
	var mesh := body.mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array=mesh[Mesh.ARRAY_VERTEX]
	var ids:PackedVector2Array=mesh[Mesh.ARRAY_TEX_UV2]
	for i in ids.size():
		if roundi(ids[i].y)-3!=Tailor.OUTSOLE or ids[i].x>.011:continue
		var side:=int(vertices[i].z>0.)
		points[side].append(binds[SIDES[side]+"Foot"]*vertices[i])
	return points

func check_joints(clip:Animation) -> void:
	for track in clip.get_track_count():
		if clip.track_get_type(track)!=Animation.TYPE_ROTATION_3D:continue
		var last:Quaternion=clip.track_get_key_value(track,0)
		for k in range(1,clip.track_get_key_count(track)):
			var next:Quaternion=clip.track_get_key_value(track,k)
			max_turn=maxf(max_turn,last.angle_to(next))
			last=next

func sample(actor:Node3D, action:StringName, rate:float, seated:=false) -> Vector3:
	var rig:Skeleton3D=actor.find_children("*","Skeleton3D",true,false)[0]
	var unit:=rig.global_basis.x.length()
	var soles:=feet(actor.find_children("*","MeshInstance3D",true,false)[0])
	var player:AnimationPlayer=actor.get_meta("animation")
	check_joints(player.get_animation(action))
	player.stop()
	player.play(action)
	player.advance(.0)
	var length:=player.current_animation_length
	var support:=Art.Gait.Stride.contact_span(rate*length*.5) if rate>0. else 2.
	var start:=[Vector3.ZERO,Vector3.ZERO]
	var peaks:=Vector3(-INF,-INF,-INF)
	var initial:=Vector3.ZERO
	var shift:=.0
	for k in SAMPLES+1:
		var phase:=float(k)/SAMPLES
		player.seek(phase*length,true)
		var hips:=rig.get_bone_global_pose(rig.find_bone("Hips")).origin*unit
		var head:=rig.get_bone_global_pose(rig.find_bone("Head")).origin*unit
		if not k:initial=hips
		shift=maxf(shift,initial.distance_to(hips))
		for side in 2:
			var key:String=SIDES[side]
			var shoe:=rig.get_bone_global_pose(rig.find_bone(key+"Foot"))
			var shoulder:=rig.get_bone_global_pose(rig.find_bone(key+"Arm")).origin
			var elbow:=rig.get_bone_global_pose(rig.find_bone(key+"ForeArm")).origin
			var hand:=rig.get_bone_global_pose(rig.find_bone(key+"Hand")).origin
			var finger:=rig.get_bone_global_pose(rig.find_bone(key+"HandIndex1")).origin
			wrist_flex=maxf(wrist_flex,(hand-elbow).angle_to(finger-hand))
			elbow_flex=maxf(elbow_flex,(elbow-shoulder).angle_to(hand-elbow))
			if not k:start[side]=shoe.origin
			if rate==0.:
				planted_drift=maxf(planted_drift,start[side].distance_to(shoe.origin)*unit)
			var clearance:=INF
			for point:Vector3 in soles[side]:
				clearance=minf(clearance,(shoe*point).y*unit)
			min_height=minf(min_height,clearance)
			if fposmod(phase*2.+side,2.)<=support:
				max_clearance=maxf(max_clearance,clearance)
			peaks=peaks.max(Vector3(shoe.origin.y*unit,hand.y*unit-hips.y,head.z-hips.z))
	if rate==0.:
		if seated:
			steady_seats=steady_seats and absf(initial.y-.649)<.01 and shift<.005
		else:
			shifts_weight=shifts_weight and shift>.02 and shift<.09
	return peaks

func check_contacts() -> void:
	var camera:=Camera3D.new()
	camera.position=Vector3(0,1,4)
	stage.add_child(camera)
	camera.make_current()
	var actor:=person(5)
	art.contact_shadow(actor,Vector2(.46,.43))
	var projection=actor.get_meta("actor_shadow")
	var animator:AnimationPlayer=actor.get_meta("animation")
	animator.play(Art.Pose.WALK)
	animator.advance(.0)
	var rig:Skeleton3D=projection.rig
	var stride:=.0
	var state:=true
	for k in 16:
		animator.seek(animator.current_animation_length*float(k)/16.,true)
		projection.capture()
		var points:PackedVector3Array=projection.material_override.get_shader_parameter("joints")
		if points.size()!=17:
			state=false
			break
		var pose:=actor.global_transform.affine_inverse()*rig.global_transform
		for i in [5,6,12,13]:
			var actual:=pose*rig.get_bone_global_pose(projection.indices[i]).origin
			# The contact plane rides 9 mm above the local street.
			actual.y-=projection.position.y-.009
			state=state and points[i].distance_to(actual)<.001
		stride=maxf(stride,absf(points[5].z-points[12].z))
	print("Ankle span ",stride," projected in pavement coordinates ",state)
	check(state and stride>.32,"Heel and toe projections follow both planted and swinging legs")
	camera.position.z=29.
	projection.capture()
	check(projection.material_override==art.ground_materials[0],"Across the avenue, walkers return to the shared patch")
	actor.free()
	camera.free()

func transfer_test()->void:
	var actor:=person(7)
	var anim:AnimationPlayer=actor.get_meta("animation")
	var transfer:=preload("res://scripts/citizen_transfer.gd").new()
	transfer.attach(actor)
	var rig:=transfer.get_skeleton()
	var head:=rig.find_bone("Head")
	var arm:=rig.find_bone("RightForeArm")
	var ankle:=rig.find_bone("RightFoot")
	art.animate(actor,.42,1.33)
	anim.advance(.28)
	var initial:=rig.get_bone_global_pose(head)
	var arm_start:=rig.get_bone_global_pose(arm)
	var support:=rig.get_bone_global_pose(ankle)
	var dt:=1./60.
	transfer.follow(actor,anim,dt,true)
	var driving:=false
	for tick in 60:
		actor.rotation.y+=dt*2.44
		actor.position-=actor.basis.z*1.33*dt
		transfer.follow(actor,anim,dt,true)
		if tick==6:driving=transfer.state.launch<.5
	transfer._process_modification_with_delta(dt)
	var facing:=(rig.get_bone_global_pose(head).basis*initial.basis.inverse()).get_euler()
	var reach:=arm_start.origin.distance_to(rig.get_bone_global_pose(arm).origin)
	print("Pedestrian draw, glance and arm shift ",driving," ",facing," ",reach)
	check(driving && transfer.active && facing.y>.031 && reach>.00007,"A corner changes the chest, shoulders and sightline")
	check(rig.get_bone_global_pose(ankle).is_equal_approx(support),"The upper-body layer leaves the tread pinned")
	transfer.follow(actor,anim,dt,true)
	check(transfer.state.release<.1,"Stopping at a signal triggers the brake take")
	for i in 60:transfer.follow(actor,anim,dt,true)
	check(not transfer.active,"A stationary pedestrian stops evaluating the extra layer")
	actor.position.x+=317.
	transfer.follow(actor,anim,dt,true)
	check(not transfer.active && transfer.state.last_speed==.0,"Recycled actors do not lean into a teleport")
	actor.position.z-=.024
	transfer.follow(actor,anim,dt,true)
	check(transfer.active,"The new route starts a new stride")
	transfer.follow(actor,anim,dt,false)
	check(not transfer.active && not transfer.previous.is_finite(),"Distant and scripted actors release all steering history")
	actor.free()

func run() -> void:
	if not OS.get_user_data_dir().replace("\\","/").contains("/.build-tools/test-runs/"):
		quit(2)
		return
	root.add_child(stage)
	art=Art.new(stage)
	check_contacts()
	transfer_test()
	var standing:={}
	var moving:={}
	var riding:={}
	var increasing:=true
	for id in 8:
		var actor:=person(id)
		var player:AnimationPlayer=actor.get_meta("animation")
		standing[player.get_animation(Art.Pose.IDLE)]=true
		sample(actor,Art.Pose.IDLE,.0)
		var previous:=Vector3(-INF,-INF,-INF)
		for j in MOVES.size():
			var clip:=player.get_animation(MOVES[j])
			if moving.has(clip):continue
			moving[clip]=true
			var peaks:=sample(actor,MOVES[j],RATES[j])
			var delta:=peaks-previous
			if j>0:print("DATA gait ",id," ",MOVES[j]," foot height, hand height and lean changes ",delta)
			increasing=increasing and delta.x>.1 and delta.y>.08 and delta.z>.03
			previous=peaks
		actor.free()
	for i in 18:
		var id:=535+i*5
		var actor:=person(id)
		art.residents.posture.sit(actor,id)
		var player:AnimationPlayer=actor.get_meta("animation")
		var clip:=player.get_animation(Art.Pose.IDLE)
		if not riding.has(clip):
			riding[clip]=true
			sample(actor,Art.Pose.IDLE,.0,true)
		actor.free()
	check(standing.size()==8 and moving.size()==12 and riding.size()==4,"Eight standing poses share four cadences and all four seated poses appear on trains")
	check(steady_seats,"Riders stay on the bench while turning their heads and shoulders")
	check(shifts_weight,"All eight standing poses shift weight over the planted feet")
	check(increasing,"Walking, running and sprinting increase foot lift, arm drive and forward lean")
	print("Peak turn, wrist and elbow bend in degrees ", Vector3(rad_to_deg(max_turn),rad_to_deg(wrist_flex),rad_to_deg(elbow_flex)))
	check(max_turn<.9 and wrist_flex<1.07 and elbow_flex<2.69,"Gestures use continuous joint rotations and stay within reach")
	print("Drift, lowest tread and peak planted clearance in mm ",Vector3(planted_drift,min_height,max_clearance)*1000.)
	check(planted_drift<.0005,"Both feet stay fixed while the hips shift")
	check(is_finite(min_height) and is_finite(max_clearance) and min_height>-.001 and max_clearance<.006,"Soles meet the floor at rest and during contact")
	stage.free()
	if not failures:print("PASS locomotion")
	quit(1 if failures else 0)
