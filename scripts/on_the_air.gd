extends Node3D

# Each insert belongs to the record, not the street simulation. No advances
# to traffic, campaign time, the wedding load or the club's combat resolver.
const Rig:=preload("res://scripts/citizen_rig.gd")
const Speech:=preload("res://scripts/citizen_attention.gd")
const Mitt:=preload("res://scripts/club_mitt.gd")
const Wedding:=preload("res://scripts/wedding_props.gd")
const Step:=preload("res://scripts/single_chart.gd").STEP
var stage:=Node3D.new()
var party:=Node3D.new()
var pose:Array[Rig.Take]=[]
var audience:Array[Node3D]=[]
var skyline:=false
var gloves:SkeletonModifier3D
var barry:Node3D
var face:MeshInstance3D
var line:Speech
var couple:Node3D
var puff:=MeshInstance3D.new()
var lens:Dictionary={}

func _person(g:Node3D,number:int,shirt:Color)->Node3D:
	var actor:=Node3D.new()
	stage.add_child(actor)
	actor.set_meta("index",number)
	actor.set_meta("flee",.0)
	g.art.person(actor,shirt,number)
	actor.rotation.y=PI
	g.art.animate(actor,.0)
	return actor

func prepare(g:Node3D)->void:
	name="OnTheAir"
	hide()
	add_child(stage)
	add_child(party)
	var roof:float=g.city.camera_roofs[g.city.DutchOven.TILE]
	stage.position=Vector3(34.5,roof+3.2,-34.5)
	party.position=Vector3(34.5,roof+1.45,-34.5)
	# Use the real fight-night ring, red gloves, Barry's rig and his crowd.
	preload("res://scripts/club_ring.gd").new().build(stage)
	barry=_person(g,77,Color("e89e2d"))
	g.art.contact_shadow(barry,Vector2(.46,.43))
	Mitt.dress_visitor(barry,g.art.residents.original,Mitt.new().make(Color("df2443")))
	gloves=g.boxing.stance(barry)
	face=barry.get_meta("portrait")
	line=Speech.new(face,null,77)
	for i in 6:
		var guest:=_person(g,[74,87,99,89,82,92][i],Color(["488a7c","2c4868","c55542","edbb57","295a87","d92d47"][i]))
		guest.position=Vector3((i-2.5)*.913,-.659,-3.53-(i%2)*.25)
		guest.rotation.y=PI+.109*guest.position.x
		var rig:Skeleton3D=guest.get_meta("actor_model").find_children("*","Skeleton3D",true,false)[0]
		var wave:=Rig.Take.new()
		wave.kind=Rig.Take.FAN if i%3==0 else Rig.Take.JUMP
		rig.add_child(wave)
		pose.append(wave)
		audience.append(guest)
	Wedding.dress_cake(party)
	couple=party.get_node("FondantTop/FirstDance")
	party.add_child(puff)
	preload("res://scripts/gas_plume.gd").fit(puff)
	puff.hide()
	var light:=OmniLight3D.new()
	party.add_child(light)
	light.position=Vector3(-1.13,2.5,1.46)
	light.light_color=Color("ffdfc0")
	light.light_energy=2.1
	light.omni_range=4.5
	leave(g)

func _close_skyline(g:Node3D)->void:
	if not skyline:return
	skyline=false
	var line_b:RefCounted=g.metro.tracks[1]
	line_b.frame_train(line_b.at,line_b.opening)
	line_b.car.reset_physics_interpolation()
	g.city.boulevard.frame_flight()

func leave(g:Node3D)->void:
	_close_skyline(g)
	if not lens.is_empty():
		for k in lens:g.view_lens.set_shader_parameter(k,lens[k])
		lens.clear()
	hide()
	stage.hide()
	party.hide()
	process_mode=Node.PROCESS_MODE_DISABLED

func _frame(g:Node3D,eye:Vector3,target:Vector3,angle:float,aperture:=.0)->void:
	if lens.is_empty():
		for k in ["rush","focus_distance","aperture"]:lens[k]=g.view_lens.get_shader_parameter(k)
	g.camera.global_transform=Transform3D(Basis.IDENTITY,eye).looking_at(target)
	g.camera.fov=angle
	g.view_lens.set_shader_parameter("rush",.0)
	g.view_lens.set_shader_parameter("focus_distance",eye.distance_to(target))
	g.view_lens.set_shader_parameter("aperture",aperture)

func _ringside(g:Node3D,t:float,quote:String)->void:
	var beats:=t*11.
	var eye:=Vector3(-.654+.84*t,1.34+.19*t,2.6-.67*t)
	barry.rotation.y=PI+atan2(eye.x,eye.z)+.045*sin(beats*PI*.5)
	gloves.influence=.863+.12*cos(PI*beats)
	gloves.age=beats*Step
	gloves.pull=smoothstep(8.3,9.42,beats)*(1.-smoothstep(9.42,9.89,beats))
	gloves.throw_arm=smoothstep(9.39,9.97,beats)*(1.-smoothstep(10.02,10.82,beats))
	if not stage.visible:
		stage.show()
		face.listener.reset(face)
		line.speak(quote,10.61*Step)
	var speech:=line.line_pose(line.started+beats*Step)
	face.listener.perform(face,speech,true)
	for i in pose.size():
		var phase:=beats*PI+i*1.89
		pose[i].age=1.+phase*.134
		pose[i].influence=.43+.168*sin(phase)+.37*smoothstep(.57,.88,t)
		audience[i].position.y=-.659+.079*maxf(.0,cos(phase)) if i%3!=0 else -.659
	var at:=Vector3(.0,1.23+.16*t,.0)
	_frame(g,stage.position+eye,stage.position+at,41.-11.*t,.255)

func _reception(g:Node3D,t:float)->void:
	party.show()
	var beat:=12.*t
	var lift:=smoothstep(.545,.91,t)
	couple.rotation.y=.42+TAU*t
	couple.position.y=.32+.863*lift+.008*sin(TAU*beat/3.)
	# A tiny smoke charge inside the music box launches the whole
	# plinth. Bind its age to the same clock as the camera and dialogue.
	var age:=clampf((t-.529)/.538,.0,1.)
	puff.visible=age>.0 and age<.94
	if puff.visible:
		var spread:=.21+.45*smoothstep(.0,.21,age)+.31*age
		puff.scale=Vector3(spread,.23+lift*.74,spread)
		puff.position=Vector3(.032,.962+.49*lift,.0)
		puff.material_override.set_shader_parameter("state",Vector4(age,.91,3.7,.19))
	var sweep:=.75-1.34*t
	var eye:=Vector3(0,1.47+.37*lift,2.353-.834*t).rotated(Vector3.UP,sweep)
	var at:=Vector3(0,.767+.402*smoothstep(.0,.7,t)+.768*lift,0)
	_frame(g,party.position+eye,party.position+at,44.-4.*t,.51)

func insert(g:Node3D,who:String,quote:String,side:int,u:float)->void:
	show()
	process_mode=Node.PROCESS_MODE_INHERIT
	var t:=lerpf(u,smoothstep(.0,1.,u),.54)
	if who!="FLO":_close_skyline(g)
	if who!="BARRY":stage.hide()
	if who!="JULES":party.hide()
	match who:
		"BARRY":_ringside(g,u,quote)
		"JULES":_reception(g,u)
		"FLO":
			var line_b:RefCounted=g.metro.tracks[1]
			line_b.frame_train(-21.+70.*u,.0)
			g.city.boulevard.frame_flight(-4.3+11.*Step*u)
			if not skyline:line_b.car.reset_physics_interpolation()
			skyline=true
			_frame(g,Vector3(2.+10.*t,22.+9.*t,-102.+12.*t),Vector3(1.,10.5+11.5*t,-64.),45.)
		"DOT":
			# The paid release puts two spinning fans above the entrance.
			# On the free release the speakers follow the beat instead.
			var wall:Node3D=g.campaign.bonus
			var flip:float=1. if side==2 else -1.
			var at:=wall.position+Vector3(flip*2.067*(1.-t),-.28*t,0)
			var eye:=wall.position+Vector3(flip*(3.34-5.88*t),.46+1.23*t,3.23+5.12*t)
			wall.power=.41+.57*pow(cos(PI*u*12.),4.)
			_frame(g,eye,at,37.+6.*t,.089)

func paper(g:Node3D,side:int,time:float)->void:
	var t:=.5-.5*cos(time*.18)
	if side==1:
		_frame(g,Vector3(14.+13.*t,53.+4.*t,83.-11.*t),Vector3(3.,33.,11.),44.)
	else:
		_frame(g,Vector3(30.5+5.7*t,3.4+1.28*t,-17.-t*2.),Vector3(34.5,3.73,-29.6),44.)
	g.camera.rotate_y(.31)
