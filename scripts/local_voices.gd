extends AudioStreamPlayer3D

# One short conversation at a time across the street, counter and radio.
# Stream just the current performance, even during a large chain reaction.
const Take := preload("res://scripts/voice_performance.gd")
# The three response units and the station guard keep their own voice.
const PATROL := [2,1,2,0]
var performance := Take.new()
var actor:Node3D
var patrol:=-1
var face:MeshInstance3D
var inside:=false
var passenger:=false
var remote:=false
var role:=""
var duration:=0.
var delay:=0.
var clock:=0.
var gap:=0.
var recent:Dictionary[String,float]={}

func _ready()->void:
	name="Locals"
	max_polyphony=1
	attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
	panning_strength=.62
	finished.connect(release)

func portrait(person:Node3D)->MeshInstance3D:
	if not is_instance_valid(person):return null
	if person.has_meta("portrait"):return person.get_meta("portrait")
	var cockpit:=person.get_node_or_null("Cockpit")
	return cockpit.rider if cockpit else null

func casting(speaker:String, person:Node3D, key:String)->String:
	if speaker=="DISPATCH":return "hq"
	if speaker in ["dash0","dash1","ring0","ring1","ring2"]:return speaker
	var id:=key.left(5).hex_to_int()
	var head:=portrait(person)
	var female:=id%2==1
	if is_instance_valid(person):
		id=int(person.get_meta("index",person.get_index()))
		if head and head.mesh:
			female=str(head.mesh.get_meta("skin","")).ends_with("_female")
			if not person.has_meta("index"):
				id=head.mesh.resource_path.hash()
	var part:="f" if female else "m"
	if is_instance_valid(person) and person.has_meta("foot_patrol"):
		var unit:=posmod(int(person.get_meta("foot_patrol")),PATROL.size())
		return ("radio_" if speaker.begins_with("UNIT ") else "officer_")+part+str(PATROL[unit])
	return part+str(posmod(id+floori(id/6.),3))

func _place(g:Node3D)->void:
	# Scanner traffic and callers are heard on the receiver. For the other
	# lines, pan from the actual speaker and soften distant shouts.
	if remote:
		global_position=g.camera.global_position-g.camera.global_basis.z
		volume_db=g.sound.voices.level_db(-6.)
		return
	global_position=face.global_position if face else actor.global_position+Vector3.UP*1.52
	var range_m:=global_position.distance_to(g.camera.global_position)
	var reach:=maxf(.001,1.-smoothstep(20.,38.,range_m))
	volume_db=g.sound.voices.level_db(-5.7-clampf((range_m-7.)*.55,.0,14.)+linear_to_db(reach))

func _pose(pose:Vector4, live:bool)->void:
	if not is_instance_valid(face):return
	if face.listener:
		face.listener.perform(face,pose,live)
	else:
		# Seated riders have no standing look-at controller.
		face.material_override.set_shader_parameter("speech",pose)

func start(g:Node3D,speaker:String,words:String,person:Node3D)->float:
	if duration>0. or gap>0. or words.is_empty():return 0.
	for old in recent.keys():
		if recent[old]<=clock:recent.erase(old)
	var key:=words.md5_text().left(12)
	if recent.has(key):return 0.
	var source:=person
	var unit:=-1
	if speaker.begins_with("UNIT "):
		var index:=int(speaker.get_slice(" ",1))-1
		if index>=0 and index<g.pursuit.team.size():
			unit=index
			source=g.pursuit.team[index].officer
	var id:=casting(speaker,source,key)
	var path:=Take.ROOT+id+"_"+key+".ogg"
	if not ResourceLoader.exists(path):return 0.
	var clip:=load(path) as AudioStream
	if not clip:return 0.
	performance.read(id,key)
	role=id
	actor=person
	patrol=unit
	face=_officer(g) if patrol>=0 else portrait(person)
	remote=not is_instance_valid(person) or speaker.begins_with("CALLER ")
	passenger=speaker=="PASSENGER"
	inside=g.stores.inside
	# A breath after the horn, cough or toot keeps the joke intelligible.
	delay=.42 if speaker.begins_with("UNIT ") or speaker.begins_with("OFFICER ") else .0
	var wind:AudioStreamPlayer=g.sound.wind_player
	if wind.playing and wind.stream:
		var left:float=(wind.stream.get_length()-wind.get_playback_position())/wind.pitch_scale
		delay=maxf(delay,clampf(left-.14,.0,.54))
	duration=clip.get_length()+delay
	recent[key]=clock+18.
	stream=clip
	stream_paused=false
	_place(g)
	_pose(Vector4.ZERO,true)
	if delay<=.0:play()
	return duration

# A police voice stays on the scanner while its expression follows the
# officer, even when they leave the car before the line has finished.
func _officer(g:Node3D)->MeshInstance3D:
	if patrol<0 or patrol>=g.pursuit.team.size():return null
	var unit=g.pursuit.team[patrol]
	if unit.officer.is_visible_in_tree():return portrait(unit.officer)
	return unit.cockpit.rider

func speaker_face()->MeshInstance3D:
	if remote or duration<=0. or stream_paused or not is_instance_valid(face):return null
	if not face.is_visible_in_tree() or (face.listener and not face.listener.performing):return null
	return face

func release()->void:
	if duration>0.:
		_pose(Vector4.ZERO,false)
		gap=.34
		stop()
		stream=null
	performance.frames.clear()
	actor=null
	patrol=-1
	face=null
	duration=0.
	delay=0.
	role=""

func reset()->void:
	release()
	recent.clear()
	gap=.0

func update(g:Node3D,dt:float,paused:bool)->void:
	if not paused:
		gap=maxf(0.,gap-dt)
		clock+=dt
	if duration<=.0:return
	if inside!=g.stores.inside or g.stores.passage.active or g.wrecks.dead or (inside and g.stores.home.music_open):
		release()
		return
	if passenger and (actor!=g.current_car or not g.passenger):
		release()
		return
	if not remote and (not is_instance_valid(actor) or not actor.is_visible_in_tree()):
		release()
		return
	if not remote and actor.global_position.distance_squared_to(g.camera.global_position)>40.*40.:
		release()
		return
	if patrol>=0:
		var visible_face:=_officer(g)
		if visible_face!=face:
			_pose(Vector4.ZERO,false)
			face=visible_face
			_pose(Vector4.ZERO,true)
	if is_instance_valid(face) and face.listener and not face.listener.performing:
		# A street pool reset cancels a performance before reusing its face.
		release()
		return
	if stream_paused!=paused:stream_paused=paused
	if paused:return
	_place(g)
	if delay>0.:
		delay=maxf(.0,delay-dt)
		if delay<=.0:play()
		return
	if is_instance_valid(face):_pose(performance.sample(get_playback_position()),true)
