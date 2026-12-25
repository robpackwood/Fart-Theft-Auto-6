extends RefCounted

# Bake gestures and footsteps into clips once per style. All standing
# poses share four sets of walk, run and sprint animations. The game
# only needs to play and blend normal animation tracks for each actor.
const Gait := preload("res://scripts/citizen_gait.gd")
const Rest := preload("res://scripts/citizen_rest.gd")
const IDLE := &"Human Armature|Idle"
const WALK := &"Human Armature|Walk"
const RUN := &"Human Armature|Run"
const SPRINT := &"Human Armature|Sprint"
const GRIP := {IDLE:.0, WALK:.134, RUN:.495, SPRINT:.802}
var libraries: Dictionary = {}
var riding:Dictionary={}
var strides:Dictionary={}

func sit(person:Node3D,variant:int,seat_height:=.0)->void:
	var model:Node3D=person.get_meta("actor_model")
	var player:AnimationPlayer=person.get_meta("animation")
	# Train rider IDs advance in fives. A simple rotation hits every seat pose.
	var stance:=posmod(variant,4)
	var key:=Vector2i(stance,roundi(seat_height*1000.))
	if not riding.has(key):
		var rig:Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
		var mesh:MeshInstance3D=model.find_children("*","MeshInstance3D",true,false)[0]
		var clip:=_motion(player.get_animation(IDLE),rig,mesh.skin,stance,IDLE,true,seat_height)
		var library:=AnimationLibrary.new()
		library.add_animation(IDLE,clip)
		riding[key]=library
	player.stop()
	player.remove_animation_library(&"")
	player.add_animation_library(&"",riding[key])
	player.play(IDLE)
	player.seek(person.get_meta("rest_phase")*player.current_animation_length,true)

func install(model: Node3D, rig: Skeleton3D, skin: Skin, variant: int, apron:=false) -> void:
	var player: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	# Offset each group of eight, and the next wardrobe repeat, so
	# a familiar face can reappear with a different stance and pace.
	var stance := posmod(variant*3+variant/8+variant/24,8)
	var code:=stance+8*int(apron)
	if not libraries.has(code):
		var source := player.get_animation_library(&"")
		var library := AnimationLibrary.new()
		var pace:=code%4+4*int(apron)
		if not strides.has(pace):
			var loops:={}
			for action:StringName in [WALK,RUN,SPRINT]:
				var track := source.get_animation(RUN if action==SPRINT else action)
				loops[action]=_motion(track,rig,skin,pace%4,action,false,.0,apron)
			strides[pace]=loops
		for key in source.get_animation_list():
			if key in [WALK,RUN,SPRINT]:continue
			var clip := source.get_animation(key)
			if key==IDLE:clip=_motion(clip,rig,skin,stance,IDLE,false,.0,apron)
			library.add_animation(key,clip)
		for key in strides[pace]:
			library.add_animation(key,strides[pace][key])
		libraries[code] = library
	player.remove_animation_library(&"")
	player.add_animation_library(&"",libraries[code])

func _motion(original: Animation, rig: Skeleton3D, skin: Skin, stance: int, action:StringName,seated:=false,seat_height:=.0,apron:=false) -> Animation:
	var duration:=9.13+stance*.317
	var frames := []
	var unit:=rig.global_basis.x.length()
	if action!=IDLE:
		var rate := Gait.SPRINT if action==SPRINT else (Gait.RUN if action==RUN else Gait.WALK)
		var gait := Gait.new(skin,unit,stance,rate)
		duration=gait.duration
		gait.apron=apron
		for sample in 48:frames.append(gait.sample(TAU*sample/48.))
	else:
		var idle:=Rest.new(skin,unit,stance)
		idle.seat_height=seat_height
		idle.apron=apron
		for sample in 64:frames.append(idle.rest(TAU*sample/64.,seated))
	return keyframes(original,rig,skin,frames,duration,GRIP[action])

static func keyframes(original:Animation,rig:Skeleton3D,skin:Skin,frames:Array,duration:float,curl:float)->Animation:
	var motion:=Animation.new()
	motion.length=duration
	motion.loop_mode=Animation.LOOP_LINEAR
	var bind := {}
	var parents := {}
	for i in skin.get_bind_count():
		var key := skin.get_bind_name(i)
		bind[key] = skin.get_bind_pose(i).basis.inverse().orthonormalized()
		var parent := rig.get_bone_parent(rig.find_bone(key))
		parents[key] = rig.get_bone_name(parent) if parent >= 0 else &""
	frames.append(frames[0])
	for i in original.get_track_count():
		var type := original.track_get_type(i)
		var path := original.track_get_path(i)
		var bone := path.get_subname(0)
		if not bind.has(bone) or not type in [Animation.TYPE_POSITION_3D,Animation.TYPE_ROTATION_3D]:
			continue
		var track := motion.add_track(type)
		motion.track_set_path(track,path)
		if type == Animation.TYPE_POSITION_3D:
			for j in frames.size():
				motion.position_track_insert_key(track,motion.length*j/(frames.size()-1),frames[j].position)
		else:
			var parent: StringName = parents[bone]
			# The shoe and wrist carry their child joints. Bake one key for
			# each, tightening the grip by degrees as the pace increases.
			if bone.contains("HandIndex") or bone.contains("HandThumb") or bone.contains("Toe"):
				var bend:=Basis.IDENTITY
				if bone.ends_with("HandIndex1"):
					var side:=-1. if bone.begins_with("Left") else 1.
					bend=Basis(Vector3.RIGHT,side*curl)
				var local:Basis=bind[parent].transposed()*bend*bind[bone]
				motion.rotation_track_insert_key(track,.0,local.get_rotation_quaternion())
				continue
			for j in frames.size():
				var frame: Dictionary = frames[j]
				var rotation: Basis = frame[bone]*bind[bone]
				if frame.has(parent):
					var upper: Basis = frame[parent]*bind[parent]
					rotation = upper.transposed()*rotation
				motion.rotation_track_insert_key(track,motion.length*j/(frames.size()-1),rotation.orthonormalized().get_rotation_quaternion())
	return motion
