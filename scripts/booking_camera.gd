extends Control

const ObjectValues := preload("res://scripts/object_values.gd")

# The rear-seat camera shares the passenger's actual face, expressions
# and clothes. Render only the seat in a small separate world, never draw
# the entire street twice. Disabled on the phone and outside this job.
const T:=preload("res://scripts/air_type.gd")
const Portrait:=preload("res://scripts/portrait.gd")
const DYE:=Color("e89e2d")
const NUMBER:=77
# Seat backs in the cruiser model are at -126 mm and +827 mm.
const ROW_SPACING:=.953
const FRONT:=preload("res://scripts/rider_clothes.gd").MOUNT
const REAR:=Vector3(-FRONT.x,FRONT.y,FRONT.z+ROW_SPACING)
var display:=SubViewport.new()
var screen:=TextureRect.new()
var chair:=MeshInstance3D.new()
var copy:=MeshInstance3D.new()
var lens:=Camera3D.new()
var halo:=DirectionalLight3D.new()
var key:=DirectionalLight3D.new()
var level:Label
var text:Label
var goal:Label
var stamp:Label
var panel:Panel
var gauge:Panel
var needle:Panel
var words:Panel
var gas:=ColorRect.new()
var g:Node3D
var pose:MeshInstance3D
var head:=Portrait.new()
var tank:=preload("res://scripts/cabin_fog.gd").new()
var clock:=.0
var talking:=.0
var clip:=.0
var flinch:=.0
var shock:=.0
var status:Label

func setup(host:Node3D,car:Node3D)->void:
	g=host
	var cabin:Node3D=car.get_node("Cockpit")
	var parts:Dictionary=g.art.cabin_parts
	# Use the relaxed henley pose, independent of the rotating front seat.
	pose=cabin._add(parts.guests[0],parts.daily_jacket,REAR)
	pose.name="Barry Beans"
	ObjectValues.write(pose, "garment_tint",DYE)
	head.in_cabin=true
	head.attach(pose,null,NUMBER,-1)
	head.visibility_range_end=24.
	head.rotation.y=PI
	head.position=Vector3(0.,.006,-.036)
	head.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	head.finish.set_shader_parameter("smile",.08)
	ObjectValues.write(pose, "complexion",head.complexion)
	ObjectValues.write(pose,"tailoring",float(str(head.mesh.get_meta("skin")).ends_with("_female")))
	cabin.add_child(tank)
	tank.position=Vector3(0.,1.009,-.037)
	tank.fill(true)
	name="Rear seat"
	mouse_filter=MOUSE_FILTER_IGNORE
	g.game_interface.gameplay.add_child(self)
	g.game_interface.gameplay.move_child(self,g.destination_map.get_index())
	_mirror(cabin.get_node("Cabin"))
	_ui()
	end()

func _mirror(interior:MeshInstance3D)->void:
	display.size=Vector2i(384,206)
	display.own_world_3d=true
	display.render_target_update_mode=SubViewport.UPDATE_DISABLED
	display.msaa_3d=Viewport.MSAA_2X
	display.handle_input_locally=false
	display.gui_disable_input=true
	add_child(display)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("172033")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("dae5ff")
	env.ambient_light_energy=.51
	lens.environment=env
	display.add_child(lens)
	lens.position=Vector3(-.15,.133,-.615)
	lens.look_at(Vector3(0.,.079,-.026))
	# Look from the rear side of the security grille.
	lens.near=.184
	lens.fov=35.
	lens.current=true
	for light:DirectionalLight3D in [key,halo]:display.add_child(light)
	key.rotation_degrees=Vector3(-27.,144.,0.)
	halo.rotation_degrees=Vector3(-18.,-32.,0.)
	key.light_color=Color("ffe1bd")
	display.add_child(chair)
	chair.mesh=pose.mesh
	chair.material_override=pose.material_override
	ObjectValues.write(chair, "garment_tint",DYE)
	ObjectValues.write(chair, "complexion",head.complexion)
	ObjectValues.write(chair, "tailoring",ObjectValues.read(pose,"tailoring"))
	chair.add_child(copy)
	copy.mesh=head.mesh
	copy.material_override=head.finish
	Portrait.attach_groom(copy)
	# Share the modeled rear bench and its upholstery. Its transform
	# stays in the car frame when the passenger flinches or turns.
	var seat:=MeshInstance3D.new()
	seat.name="CruiserInterior"
	seat.mesh=interior.mesh
	seat.material_override=interior.material_override
	seat.transform=Transform3D(Basis.IDENTITY,-REAR)*interior.transform
	seat.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	display.add_child(seat)

func _ui()->void:
	panel=T.frame(self,Rect2(485,16,309,118),Color("0b1025f8"),17,2,Color("a2b7ca"))
	screen.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	screen.stretch_mode=TextureRect.STRETCH_SCALE
	screen.texture=display.get_texture()
	screen.position=Vector2(8,8)
	screen.size=Vector2(190,102)
	screen.mouse_filter=MOUSE_FILTER_IGNORE
	panel.add_child(screen)
	screen.size=Vector2(190,102)
	gas.size=screen.size
	gas.mouse_filter=MOUSE_FILTER_IGNORE
	screen.add_child(gas)
	T.frame(screen,Rect2(9,9,9,9),T.CORAL,5)
	T.label(screen,"REC",Rect2(23,2,39,22),13,T.PAPER,T.BOLD)
	stamp=T.label(panel,"BACK SEAT",Rect2(204,9,100,26),15,T.MINT,T.NARROW,HORIZONTAL_ALIGNMENT_CENTER)
	level=T.label(panel,"01",Rect2(202,31,100,42),32,T.PAPER,T.HEAD,HORIZONTAL_ALIGNMENT_CENTER)
	status=T.label(panel,"BARRY",Rect2(202,73,100,28),20,T.SUN,T.NARROW,HORIZONTAL_ALIGNMENT_CENTER)
	gauge=T.frame(self,Rect2(30,109,380,59),Color("0a1125f2"),12)
	goal=T.label(gauge,"",Rect2(15,3,350,26),18,T.PAPER,T.BOLD)
	T.frame(gauge,Rect2(15,35,350,11),Color("505f7c"),5)
	T.frame(gauge,Rect2(190,35,140,11),T.MINT,4)
	T.frame(gauge,Rect2(331,35,34,11),T.CORAL,4)
	needle=T.frame(gauge,Rect2(10,30,10,21),T.PAPER,4,2,T.INK)
	words=T.frame(self,Rect2(293,558,694,53),Color("091124ee"),13,1,Color("405971"))
	T.label(words,"BARRY",Rect2(11,1,78,50),21,T.SUN,T.NARROW,HORIZONTAL_ALIGNMENT_CENTER)
	text=T.label(words,"",Rect2(96,0,581,52),19,T.PAPER,T.BODY)

func start()->void:
	g.game_interface.radio_card.position=Vector2(30,180)
	show()
	pose.show()
	clock=.0
	clip=.0
	flinch=.0
	shock=.0
	screen.show()
	tank.clear()
	words.hide()
	gauge.hide()
	display.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE

func end()->void:
	g.game_interface.radio_card.position=Vector2(576,22)
	g.banner.position.y=132.
	hide()
	pose.hide()
	tank.clear()
	clip=.0
	display.render_target_update_mode=SubViewport.UPDATE_DISABLED

func speak(phrase:String)->void:
	text.text=phrase
	T.fit(text,20,579.)
	if g.game_interface.local_call:g.game_interface.local_call.hide()
	clip=maxf(g.sound.voices.say(phrase),clampf(1.1+phrase.length()*.045,2.,5.2))
	talking=.0
	words.show()

func burst()->void:
	tank.burst()
	flinch=1.

func move(dt:float,stage:int,pressure:float,held:float,duration:float,danger:float)->void:
	clock+=dt
	clip=maxf(.0,clip-dt)
	talking+=dt
	flinch=maxf(.0,flinch-dt*1.04)
	shock=lerpf(shock,flinch,1.-exp(-dt*21.))
	var alarm:=smoothstep(.71,1.,pressure*.01)
	var grimace:=smoothstep(.32,.88,pressure*.01)
	var fear:=minf(.96,shock*.76+.42*alarm)
	var tint:=.5+.5*sin(clock*8.4)
	halo.light_color=Color("3388ff").lerp(Color("ff2b57"),tint)
	halo.light_energy=(2.4 if g.heat>0. else .58)
	key.light_energy=.96 if g.city.night else 1.18
	var talking_now:=smoothstep(.01,.18,clip)*smoothstep(.0,.13,talking)
	var jaw:=.43+.24*sin(23.7*talking)+.17*sin(31.7*talking)
	var beat:=.013*sin(3.11*clock)
	var bounce:=.004*sin(4.1*clock)
	pose.rotation=Vector3(.052*grimace+shock*.115+beat,.13+.06*sin(clock*1.4),-.034+beat)
	head.position=Vector3(.009*sin(2.23*clock),.006-.024*shock+bounce,-.036+.027*shock)
	head.rotation=Vector3(.034-.141*grimace+beat+.019*sin(19.*talking)*talking_now,PI+.128+.18*sin(1.419*clock)+beat,-.042+beat*3.-.126*shock)
	head.finish.set_shader_parameter("reaction",Vector3(fear,.72*grimace,.0))
	head.finish.set_shader_parameter("speech",Vector4(jaw,.33+.21*sin(12.2*talking),.21+.15*sin(16.*talking),.58)*talking_now)
	head.finish.set_shader_parameter("attention",Vector2(.002+.002*sin(clock*2.4),-.001+beat*.083))
	copy.transform=head.transform
	chair.rotation=pose.rotation
	tank.drift(dt,g.camera,pressure*.01)
	gas.color=Color(.824,1.,.24,pressure*.0022)
	words.visible=clip>.0
	if g.banner.visible:g.banner.position.y=181. if stage==1 else 142.
	gauge.visible=stage==1
	stamp.text=["CAR   /   01","CABIN","VERDICT"][stage]
	match stage:
		0:
			level.text="HELD"
			status.text="BARRY"
		1:
			level.text="%d%%"%roundi(pressure)
			needle.position.x=10.+3.5*pressure
			status.text="VENT!" if pressure>90. else "MORE GAS" if pressure<50. else "SAMPLING"
			goal.text="Drive in green     /     %.1f of %.1f sec"%[held,duration]
			if not g.windows_open and danger>0. and pressure>90.:goal.text="Too ripe!     /     Vent in %.1f sec"%danger
		2:
			level.text="FREE"
			status.text="TO GO"
	level.modulate=T.CORAL if stage==1 and pressure>90. else T.MINT if stage==2 or stage==1 and pressure>=50. else T.PAPER
