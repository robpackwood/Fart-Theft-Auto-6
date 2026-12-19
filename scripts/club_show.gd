extends Node3D

const Rig := preload("res://scripts/citizen_rig.gd")
const Attention := preload("res://scripts/citizen_attention.gd")
const Plume := preload("res://scripts/gas_plume.gd")
const Mitt := preload("res://scripts/club_mitt.gd")
var gloves:Array[MeshInstance3D]=[]
var palms:Array[MeshInstance3D]=[]
var losses:Array[Rig.Take]=[]
var guests:Array[Node3D]=[]
var boxers:Array[Node3D]=[]
var waves:Array[Rig.Take]=[]
var finish:ShaderMaterial
var gas:=Plume.new()
var excitement:=0.
var clock:=0.
var yaw:=0.
var height:=0.
var announcing:=-1
var taunt:=""
var look:=Vector3.ZERO
var boom:=Vector3.ZERO
var cut:=true
var glint:=MultiMesh.new()
var confetti_time:=3.

func _person(g:Node3D,id:int,color:Color)->Node3D:
	var p:=Node3D.new()
	add_child(p)
	p.set_meta("index",id)
	p.set_meta("flee",0.)
	g.art.person(p,color,id)
	return p

func build(g:Node3D)->void:
	name="FightNight"
	position=Vector3(34.5,g.city.camera_roofs[g.city.DutchOven.TILE]+3.2,-34.5)
	var ring:=preload("res://scripts/club_ring.gd").new()
	ring.build(self)
	finish=ring.surface
	# Actors in the inherited resolver use world space, like normal street
	# residents. Keep the ring itself local to the restaurant rooftop.
	var hero:Node3D=g.player.get_meta("cartoon_hero")
	gloves=Mitt.dress_player(hero,Mitt.new().make(Color("08aba8")))
	palms.assign(hero.palms)
	var red:=Mitt.new().make(Color("df2443"))
	for i in 3:
		var person:=_person(g,[77,91,86][i],Color(["e89e2d","cf315f","388e87"][i]))
		person.top_level=true
		g.art.contact_shadow(person,Vector2(.46,.43))
		Mitt.dress_visitor(person,g.art.residents.original,red)
		var rig:Skeleton3D=person.get_meta("actor_model").find_children("*","Skeleton3D",true,false)[0]
		var hold:=Rig.Take.new()
		hold.influence=0.
		hold.kind=Rig.Take.NOSE
		rig.add_child(hold)
		losses.append(hold)
		boxers.append(person)
		person.hide()
	for i in 8:
		var fan:=_person(g,[74,87,99,89,82,92,85,93][i],Color(["488a7c","2c4868","c55542","edbb57","295a87","d92d47","328baf","cc8927"][i]))
		var side:= -1. if i<4 else 1.
		fan.position=Vector3((.51+(i%4)*.825)*side,-.659,-3.526-(i%2)*.31)
		fan.rotation.y=PI+.12*fan.position.x
		guests.append(fan)
		var rig:Skeleton3D=fan.get_meta("actor_model").find_children("*","Skeleton3D",true,false)[0]
		var wave:=Rig.Take.new()
		wave.kind=Rig.Take.FAN if i%3==0 else Rig.Take.JUMP
		rig.add_child(wave)
		waves.append(wave)
	add_child(gas)
	gas.hide()
	_streamers()

func _streamers()->void:
	var foil:=StandardMaterial3D.new()
	foil.vertex_color_use_as_albedo=true
	foil.vertex_color_is_srgb=true
	foil.metallic=.24
	foil.roughness=.39
	foil.cull_mode=BaseMaterial3D.CULL_DISABLED
	var sliver:=QuadMesh.new()
	sliver.size=Vector2(.029,.064)
	sliver.material=foil
	glint.transform_format=MultiMesh.TRANSFORM_3D
	glint.use_colors=true
	glint.mesh=sliver
	glint.instance_count=104
	glint.visible_instance_count=0
	for i in glint.instance_count:
		glint.set_instance_color(i,Color(["ffce49","eb403e","36c8dc","fbf5c5"][i%4]))
	var strips:=MultiMeshInstance3D.new()
	strips.multimesh=glint
	strips.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(strips)

func _flutter(dt:float)->void:
	if confetti_time>=2.54:return
	confetti_time+=dt
	for i in glint.instance_count:
		var a:=float(i)*2.39997
		var t:=maxf(0.,confetti_time-fposmod(a*.731,.46))
		var side:float=-1. if i%2 else 1.
		var arc:=2.97*side*exp(-t*(.44+.8*absf(cos(a))))
		var rise:=.47+t*(5.65+sin(a*1.36)*2.75-5.41*t)
		var drift:=Vector3(arc+sin(t*5.+a)*t*.39,rise,-.28+1.49*sin(a)+.39*cos(t*5.33+a))
		glint.set_instance_transform(i,Transform3D(Basis.from_euler(Vector3(a+t*5.,a+9.*t,3.*a)),drift))
	glint.visible_instance_count=glint.instance_count if confetti_time<2.54 else 0

func retire()->void:
	for glove in gloves:glove.hide()
	for palm in palms:palm.show()
	hide()
	process_mode=Node.PROCESS_MODE_DISABLED
	gas.hide()
	glint.visible_instance_count=0

func present(g:Node3D,index:int)->Node3D:
	for glove in gloves:glove.show()
	for palm in palms:palm.hide()
	for hold in losses:hold.influence=0.
	for person in boxers:
		person.hide()
		person.process_mode=Node.PROCESS_MODE_DISABLED
	var actor:=boxers[index]
	actor.process_mode=Node.PROCESS_MODE_INHERIT
	actor.position=position+Vector3.RIGHT*.59
	actor.rotation=Vector3(0,PI*.5,0)
	actor.get_meta("actor_model").rotation=Vector3(0,PI,0)
	actor.show()
	g.art.animate(actor,0.)
	var face:MeshInstance3D=actor.get_meta("portrait")
	face.listener.reset(face)
	face.pose_alarm=.0
	announcing=-1
	gas.hide()
	confetti_time=3.
	glint.visible_instance_count=0
	excitement=.6
	yaw=.0
	height=.0
	cut=true
	return actor

func burst(at:Vector3)->void:
	gas.restart()
	gas.position=at-position+Vector3(.32,.225,.0)
	gas.release_velocity=Vector3(1.79,.0,.0)
	gas.strength=.83

func react(intensity:float)->void:
	excitement=maxf(excitement,intensity)

func _view(g:Node3D,b:RefCounted,dt:float)->void:
	var first:Vector3=g.player.position
	var last:Vector3=b.challenger.position
	var middle:Vector3=first.lerp(last,.5)
	var distance:float=last.x-first.x
	var camera:Camera3D=g.camera
	var stick:=Vector2(g.axis(JOY_AXIS_RIGHT_X),g.axis(JOY_AXIS_RIGHT_Y)).limit_length()
	if stick.length()>.19:
		yaw=clampf(yaw-stick.x*dt*1.67,-.91,.91)
		height=clampf(height+stick.y*dt*2.18,-.68,1.03)
	var focus:=middle+Vector3.UP*1.017
	var offset:=Vector3(.0,.471+height,2.52+maxf(.0,distance-2.16)*.35).rotated(Vector3.UP,yaw)
	if b.state==b.BILL or b.state==b.LOST or b.state==b.WON:
		# Come around to see the opponent speak, then pull out to the two-shot.
		var x:=clampf(middle.x-position.x,-1.12,1.12)
		focus=position+Vector3(x,1.12,0.)
		var ease:=smoothstep(0.,3.72,b.clock)
		offset=Vector3(-.92+ease*.38,1.126-ease*.53,2.479).rotated(Vector3.UP,yaw)
	elif b.state==b.REPLAY:
		offset*=1.-.19*sin(clampf(b.clock/1.27,.0,1.)*PI)
	var blend:=1. if cut else 1.-exp(-dt*8.9)
	look=look.lerp(focus,blend)
	boom=boom.lerp(offset,blend)
	cut=false
	camera.fov=51.
	var jolt:=Vector3(sin(clock*73.),.64*sin(clock*61.),.0)*minf(.043,g.camera_shake)
	camera.position=look+boom+jolt
	# Stay on the camera side of the front rope during lateral movement.
	camera.position.z=minf(camera.position.z,position.z+2.71)
	camera.position.x=clampf(camera.position.x,position.x-2.64,position.x+2.64)
	camera.look_at(look+jolt*.4)

func frame(g:Node3D,b:RefCounted,dt:float)->void:
	clock+=dt
	excitement=move_toward(excitement,0.,dt*.8)
	_view(g,b,dt)
	RenderingServer.global_shader_parameter_set("gas_portrait_time",g.game_time+clock)
	Attention.subject=g.player.position+Vector3.UP*1.57
	Attention.now=g.game_time+clock
	var face:MeshInstance3D=b.challenger.get_meta("portrait")
	if announcing!=b.state:
		announcing=b.state
		taunt=""
		if b.state==b.BILL:taunt=b.INTRO[b.match_id]
		elif b.state==b.WON:taunt=b.OUT[b.match_id]
		elif b.state==b.REPLAY:
			g.art.animate(b.challenger,0.)
			if b.strength==0:
				confetti_time=0.
				react(1.48)
		elif b.state==b.BOUT:face.listener.reset(face)
	# The result announcement can run past the replay. Keep the opponent's
	# voice clear of it, and let accepting the next bout interrupt either.
	if taunt!="" and not g.sound.voices.announcer.playing and g.sound.voices.hold<=0.:
		if g.sound.voices.nearby(g,"ring"+str(b.match_id),taunt,b.challenger)<=0.:
			face.listener.speak(taunt,3.75 if b.state==b.BILL else 3.)
		taunt=""
	var reaction:=losses[b.match_id]
	if b.state==b.REPLAY and b.strength==0:
		reaction.kind=Rig.Take.NOSE if gas.visible else Rig.Take.SWOON
		reaction.age=b.clock*.82
		reaction.influence=smoothstep(.0,.23,b.clock)
	elif b.state==b.WON:
		reaction.age=1.04+b.clock*.74
		reaction.influence=1.-smoothstep(.0,.68,b.clock)
	face.pose_alarm=maxf(reaction.influence*.86,smoothstep(.0,.3,b.stagger) if b.state==b.BOUT else 0.)
	for i in guests.size():
		var phase:=clock*(4.+fmod(float(i)*.23,1.))+i*1.89
		var stage:=.5+.5*sin(phase)
		waves[i].age=1.+phase*.13
		waves[i].influence=clampf(.23+stage*.29+excitement,.0,1.)
		guests[i].position.y=-.655+stage*minf(excitement,.85)*.128
	finish.set_shader_parameter("night",float(g.city.night))
	finish.set_shader_parameter("wetness",float(g.city.wet))
	finish.set_shader_parameter("foot_marks",Vector2(g.player.position.x-position.x,b.challenger.position.x-position.x))
	finish.set_shader_parameter("roar",excitement)
	if gas.visible:
		gas.drift(dt,g.wind*.17,g.city,g.camera,1.58)
		if gas.life<=0.:gas.hide()
	_flutter(dt)
