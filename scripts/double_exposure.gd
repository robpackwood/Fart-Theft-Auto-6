extends RefCounted

# The two performers live on temporary marks, independent of the campaign
# player. Switching poses never touches inventory, animation or the tour.
const Plume:=preload("res://scripts/gas_plume.gd")
const Hero:=preload("res://scripts/cartoon_hero.gd")
const Wardrobe:=preload("res://scripts/wardrobe.gd")
const Glass:=preload("res://scripts/block_light.gd")
const NAMES:=["Back to back","He dealt it","She dealt it","Duet in B flat","No comment"]
const LENSES:=[43.,24.,17.5]
const FRAME:=[-.346,.0,.104]
const LIGHTING:=1<<14
var poses:Array[Vector3]=[]
var last_eye:=Vector3.INF
var marks:Array[Node3D]=[]
var actors:Array[Hero]=[]
var steam:Array[MeshInstance3D]=[]
var shades:MeshInstance3D
var subject:Node3D
var target:=Vector3.ZERO
var yaw:=.0
var elevation:=.093
var radius:=2.61
var shift:=Vector2.ZERO
var lens:=1
var look:=0
var cloud:=true
var moisture:=-1.
var lamps:Array[OmniLight3D]=[]
var last_night:=false

func open(g:Node3D)->bool:
	if g.current_car or not g.player.visible or g.jump_time>.0:return false
	var origin:Vector3=g.player.position
	target=origin+Vector3.UP*1.271
	var initial:float=g.player.rotation.y+PI
	var best:=.0
	# Rotate the pair as a unit to find a clear sightline by a wall.
	for offset:float in [.0,.53,-.53,1.06,-1.06,1.57,-1.57,PI]:
		var bearing:=initial+offset
		var arm:=Vector3.RIGHT.rotated(Vector3.UP,bearing)*.239
		if not g.city.clear_at(origin+arm,.31) or not g.city.clear_at(origin-arm,.31):continue
		var d:=target.distance_to(_eye(g,bearing,elevation,radius))
		if d>best:
			yaw=bearing
			best=d
		if d>2.53:break
	if best<1.49:return false
	if best<2.23:lens=0
	subject=g.player
	subject.hide()
	for id in [1,2]:
		var side:=1. if id==1 else -1.
		var mark:=Node3D.new()
		mark.name="PhotoCall"+str(id)
		# Match the shoulder and eye heights on the cover. The scale is at
		# ground level so both boots stay on the same mark.
		if id==2: mark.scale=Vector3.ONE*.991
		g.add_child(mark)
		mark.rotation.y=yaw+PI-side*.714
		mark.position=origin+Vector3(-side*.174,.0,side*.046).rotated(Vector3.UP,yaw)
		var actor:=Hero.new()
		mark.add_child(actor)
		mark.set_meta("cartoon_hero",actor)
		actor.set_process(false)
		actor.choose_lead(id)
		actor.face.set_process(false)
		actor.clock=.64 if id==1 else 2.94
		actor._pose(.0)
		g.art.contact_shadow(mark,Vector2(.46,.43))
		marks.append(mark)
		actors.append(actor)
		if id==2:
			var design:=Wardrobe.new()
			design.optics(1,true)
			shades=MeshInstance3D.new()
			shades.mesh=design.bake()
			shades.material_override=Glass.eyewear() if RenderingServer.get_current_rendering_method()=="forward_plus" else actor.finish(actor.PURPLE)
			actor.face.add_child(shades)
		for i in 3:_puff(g,origin,yaw,side,i)
	# Feather the cover light onto the two figures, leaving nearby
	# buildings, cars and pedestrians in their normal street light.
	for actor in actors:
		for piece in actor.find_children("*","GeometryInstance3D",true,false):
			piece.layers|=LIGHTING
	for setup in [[Vector3(-1.19,.62,-.794),"ff982f"],[Vector3(1.29,.716,-.681),"8ebcff"],[Vector3(.327,1.,1.24),"ffd4ab"]]:
		var lamp:=OmniLight3D.new()
		lamp.light_cull_mask=LIGHTING
		lamp.omni_range=2.794
		lamp.light_color=Color(setup[1])
		lamp.light_specular=.66
		marks[0].add_child(lamp)
		lamp.global_position=target+setup[0].rotated(Vector3.UP,yaw)
		lamps.append(lamp)
	pose(0)
	update(g,Vector2.ZERO,.0,.0,.0,.0)
	return true

func _puff(g:Node3D,origin:Vector3,heading:float,side:float,i:int)->void:
	# Freeze three different stages of the jet at the two marks.
	# The air stays on set when the photographer walks around the pair.
	var mist:=MeshInstance3D.new()
	var mat:=Plume.fit(mist)
	var age:=.123+.151*i
	mat.set_shader_parameter("state",Vector4(age,.844-.158*i,.82+side*1.54+float(i)*3.13,.0))
	mat.set_shader_parameter("shear",Vector3(.084*side,-.067,.171))
	g.add_child(mist)
	mist.layers|=LIGHTING
	var offset:=Vector3(-side*(.314+.182*i),.859+.075*i+.026*sin(5.12*i+side),-.24-.093*i)
	var frame:=Basis(Vector3.UP,heading-side*1.94)
	var size:=Vector3(.456,.49,.626)*(1.+i*.37)
	mist.transform=Transform3D(frame.scaled_local(size),origin+offset.rotated(Vector3.UP,heading))
	steam.append(mist)

func toggle_cloud(g:Node3D)->void:
	if look==4:return
	cloud=not cloud
	if cloud:g.sound.let_rip(g,false)
	_show_cloud()

func _show_cloud()->void:
	for i in steam.size():
		var active:=look==0 or look==3 or (look==1 and i<3) or (look==2 and i>=3)
		steam[i].visible=active and cloud

func pose(by:int)->void:
	look=posmod(look+by,NAMES.size())
	_show_cloud()
	poses.clear()
	last_eye=Vector3.INF
	for actor in actors:
		var man:=actor.lead_id==1
		var side:=1. if man else -1.
		var accused:=look==actor.lead_id
		var witness:=look in [1,2] and not accused
		var duet:=look==3
		var silent:=look==4
		var turn:=.599-(.358 if accused else .0)+(.292 if witness else .0)
		var tilt:float=(.073 if man else .119)+(.116 if witness else -.088 if accused else .0)
		actor.body.rotation=Vector3(-.019 if man else -.056,side*.012,side*.024)
		actor._waist()
		actor.head.rotation=Vector3(-.063 if witness else .104 if duet else -.021,side*turn,side*tilt)
		if look==0:
			actor.body.rotation.z=side*(.059 if man else .071)
			actor._waist()
			actor.head.rotation=Vector3(.017 if man else .085,side*(.468 if man else .424),side*(.076 if man else .158))
		poses.append(actor.head.rotation)
		var laugh:=.245 if man else .828
		if accused: laugh=.677
		if witness or silent: laugh=.0
		var effort:=Vector4(.0,.74 if duet else .0,laugh,.793 if duet else .0)
		actor.face.finish.set_shader_parameter("pose_time",1.585 if man else 1.571)
		actor.face.finish.set_shader_parameter("effort",effort)
		actor.face.pose_alarm=.646 if witness else .0
		actor.face.update_expression()
		var glance:=.0039 if witness else -.0027 if accused else .0
		actor.face.finish.set_shader_parameter("convergence",.0)
		actor.face.finish.set_shader_parameter("attention",Vector2(glance*side,-.00068 if witness else -.00015))
		for i in 2:
			var hand:=float(i*2-1)
			var inner:bool=(i==0)==man
			actor.arms[i].rotation=Vector3(.06 if inner else -.122,.029*hand,(.071 if inner else .156)*hand)
			actor.elbows[i].rotation=Vector3(.226,-.12*hand,.0)
			actor.wrists[i].rotation=Vector3(.012,.15*hand,.01)
			actor._bend(actor.sleeves[i],actor.elbows[i])
		actor.clench(.60 if duet else .22)
		actor.performer.sync()
		actor.drape(.0)
		actor._update_shadow()

func aim_at_lens(eye:Vector3)->void:
	# The two accusation poses are looking at one another. For the
	# others, derive each head from its mark so an orbit is reversible.
	if look in [1,2] or eye==last_eye:return
	last_eye=eye
	var socket:=Vector3(.0,.1127,.105)
	for i in actors.size():
		var actor:=actors[i]
		var face:=actor.face
		actor.head.rotation=poses[i]
		var axis:=(face.to_local(eye)-socket).normalized()
		var effort:=smoothstep(.19,.767,axis.z)
		var follow:=Vector3(-axis.y*.28,axis.x*.34,.0).clamp(Vector3(-.093,-.135,.0),Vector3(.093,.135,.0))
		actor.head.rotation=poses[i]+follow*effort
		actor.performer.sync()
		var offset:=face.to_local(eye)-socket
		var direction:=offset.normalized()
		var aim:=Vector2(direction.x*.0072,direction.y*.0055)*effort
		face.finish.set_shader_parameter("attention",aim)
		face.finish.set_shader_parameter("convergence",minf(.00052,.00035/maxf(.24,offset.length()))*effort)

func _eye(g:Node3D,angle:float,height:float,distance:float)->Vector3:
	var delta:=Vector3(sin(angle),height,cos(angle)).normalized()*distance
	return g.city.camera_clearance(target,target+delta,g.vehicle_obstacles,null)

func update(g:Node3D,pan:Vector2,turn:float,tilt:float,zoom:float,dt:float)->void:
	var next:=yaw+turn*dt*1.49
	var height:=clampf(elevation+tilt*dt,-.65,1.14)
	var distance:=clampf(radius-zoom*dt*1.52,1.24,5.91)
	var eye:=_eye(g,next,height,distance)
	if eye.distance_to(target)<1.09:
		eye=_eye(g,yaw,elevation,radius)
	else:
		yaw=next
		elevation=height
		radius=distance
	shift=(shift+pan*.63*dt).clamp(Vector2(-.86,-.47),Vector2(.86,.69))
	var right:=Vector3(cos(yaw),0,-sin(yaw))
	var up:=(eye-target).normalized().cross(right)
	var camera:Camera3D=g.camera
	camera.fov=LENSES[lens]
	camera.position=eye
	aim_at_lens(eye)
	camera.look_at(target+right*shift.x+up*(FRAME[lens]-shift.y))
	g.view_lens.set_shader_parameter("focus_distance",eye.distance_to(target)-.046)
	g.view_lens.set_shader_parameter("aperture",.316)
	var level:float=g.art.applied_clothing_wetness
	if moisture<.0 or last_night!=g.city.night:
		last_night=g.city.night
		for i in lamps.size():
			lamps[i].light_energy=([6.14,2.25,.77] if last_night else [1.67,1.03,.44])[i]
	if moisture!=level:
		moisture=level
		for actor in actors:
			for surface:ShaderMaterial in actor.finishes.values():surface.set_shader_parameter("wetness",level)
			actor.fingers.set_shader_parameter("wetness",level)
			actor.face.update_expression()

func finish()->void:
	if subject:subject.show()
	for node in marks+steam:
		node.hide()
		node.queue_free()
	actors.clear()
	marks.clear()
	steam.clear()
	lamps.clear()
	subject=null
