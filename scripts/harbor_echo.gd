extends AudioStreamPlayer3D

# A single source on the closest passing boat, with a small pause for the
# skipper to answer and a sound delay proportional to the round trip.
const NOTES:=[preload("res://assets/harbor-0.wav"),preload("res://assets/harbor-1.wav"),preload("res://assets/harbor-2.wav")]
const PUNCH:=[.88,.67,.74]
const REACH:=174.
var vessel:Node3D
var resume_at:=-1.
var start:=-1.
var due:=-1.
var next:=0.
var index:=-1
var replies:=0
var smoke:=MeshInstance3D.new()
var ink:=ShaderMaterial.new()

func _ready()->void:
	name="PortOfCall"
	unit_size=75.
	max_distance=255.
	max_db=-8.
	panning_strength=.76
	max_polyphony=1
	var plane:=QuadMesh.new()
	plane.size=Vector2(11.,11.)
	smoke.mesh=plane
	smoke.extra_cull_margin=7.
	smoke.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ink.shader=preload("res://scripts/smoke_ring.gdshader")
	smoke.material_override=ink
	add_child(smoke)
	smoke.hide()

func ask(g:Node3D)->void:
	if g.game_time<next or not g.current_car or not g.street_guide.open_road(g) or g.pursuit.active or g.heat>0.:return
	var pos:Vector3=g.current_car.position
	var fleet:RefCounted=g.city.island.ocean.shipping
	if not fleet.nearby or g.city.island.inland(Vector2(pos.x,pos.z))>58.:return
	var best:=REACH
	for boat:Node3D in fleet.vessels:
		if not boat.is_visible_in_tree():continue
		var d:=pos.distance_to(boat.global_position)
		if d<best:
			best=d
			vessel=boat
	if not vessel:return
	due=g.game_time+.45+2.*best/343.
	next=g.game_time+18.

func freeze(state:bool)->void:
	# play() on a spatial source queues playback until physics. A queued
	# note has no mixer voice to pause yet, so hold its offset explicitly.
	if state and start>=0. and resume_at<0. and playing:
		resume_at=maxf(.0,get_playback_position())
		stop()
	elif not state and resume_at>=0.:
		play(resume_at)
		resume_at=-1.

func cancel()->void:
	stop()
	smoke.hide()
	resume_at=-1.
	vessel=null
	due=-1.
	start=-1.

func update_echo(g:Node3D)->void:
	if not is_instance_valid(vessel):return
	if not vessel.is_visible_in_tree() or g.immersion.active or g.lunch.active or g.pursuit.active or global_position.distance_to(g.camera.position)>max_distance and start>=0.:
		cancel()
		return
	var big:bool=vessel.name.begins_with("Ferry")
	global_position=vessel.to_global(Vector3(-3.72,6.2,0) if big else Vector3(-2.71,4.39,0.))
	if due>=.0:
		if g.game_time<due:return
		start=g.game_time
		due=-1.
		index=(index+1)%NOTES.size()
		stream=NOTES[index]
		pitch_scale=.915 if big else 1.045
		volume_db=-10. if g.current_car and not g.windows_open else -7.
		replies+=1
		play()
	var age:float=(g.game_time-start)*pitch_scale-PUNCH[index]
	if age>2.15:
		cancel()
		return
	if age<0.:return
	var drift:Vector3=g.wind
	drift.y=0.
	smoke.position=Vector3.UP*(.66+age*3.74)+drift*minf(1.,age)*.63+vessel.basis.x*(-age*(4.5 if big else 6.7))
	ink.set_shader_parameter("age",age)
	smoke.show()
