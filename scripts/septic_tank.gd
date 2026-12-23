extends Node3D

const ObjectValues := preload("res://scripts/object_values.gd")

const Prop:=preload("res://scripts/mission_prop.gd")
const Units := preload("res://scripts/units.gd")

# A night shift on the decommissioned mill platform off North Pier.
# The tuba is a horn. Damage is the landing shock from the whole vehicle.
const T:=preload("res://scripts/air_type.gd")
const Exhaust:=preload("res://scripts/pier_exhaust.gd")
const Crawler:=preload("res://scripts/pier_crawler.gd")
const Cargo:=preload("res://scripts/freight_cases.gd")
const Apron:=preload("res://scripts/pier_lights.gd")
const Parts:=preload("res://scripts/pier_parts.gd")
const FERRY:=Vector3(230,0,-601)
const BASE:=Vector3(230.,2.4,-797.)
const MILL:=Vector3(0,0,-97.1)
const TARGET:=Vector3(0,.08,-84.)
const LANE_LIMIT:=11.28
const MILL_LIMIT:=-88.53
const PICKUPS:=[Vector3(0,0,-14),Vector3(-5,0,-38),Vector3(4,0,-63)]
const DROP:=1.13
var g:Node3D
var active:=false
var built:=false
var finish:=Parts.industrial()
var truck:=Node3D.new()
var hull:Crawler
var exhaust:Exhaust
var signboard:MeshInstance3D
var mill_finish:=ShaderMaterial.new()
var chunks:=[]
var cans:Array[Node3D]=[]
var receipts:MultiMeshInstance3D
var sparks:Array[MeshInstance3D]=[]
var plume:Array[MeshInstance3D]=[]
var stripe:MeshInstance3D
var circle:MeshInstance3D
var ring:MeshInstance3D
var bed:=AudioStreamPlayer.new()
var tracks:=AudioStreamPlayer.new()
var clock:=.0
var speed:=.0
var spin:=.0
var air:=.0
var pressure:=.0
var rumble:=.0
var shake:=.0
var fall:=.0
var health:=100
var orbit:=.0
var pitch:=.0
var chill:=.0
var counter:=0
var banner:=.0
var post:=""
var previous_cam:=Vector2.ZERO
var deck:=Control.new()
var status:Label
var nudge:Label
var gauge:Panel
var distance:Label
var arrows:=Label3D.new()
var wide:=false

func setup(host:Node3D,layer:CanvasLayer)->void:
	g=host
	name="NorthPier"
	position=BASE
	hide()
	add_child(truck)
	add_child(arrows)
	add_child(bed)
	add_child(tracks)
	deck.name="MillCrew"
	layer.add_child(deck)
	layer.move_child(deck,0)
	deck.hide()
	deck.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var tag:=T.frame(deck,Rect2(34,32,410,121),Color("101525f4"),13)
	T.label(tag,"NORTH PIER     /     97.3 FM",Rect2(18,5,257,28),16,T.MINT,T.BOLD)
	distance=T.label(tag,"",Rect2(217,5,171,28),16,T.SUN,T.BOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	status=T.label(tag,"",Rect2(17,28,377,51),36,T.PAPER,T.HEAD)
	T.frame(tag,Rect2(18,90,372,12),Color("323c51"),5)
	gauge=T.frame(tag,Rect2(18,90,372,12),T.SUN,5)
	var plate:=T.frame(deck,Rect2(230,629,820,57),Color("101525ef"),10)
	nudge=T.label(plate,"",Rect2(8,0,804,57),20,T.PAPER,T.BOLD,HORIZONTAL_ALIGNMENT_CENTER)
	arrows.font=T.HEAD
	arrows.font_size=88
	arrows.outline_size=23
	arrows.modulate=T.SUN
	arrows.outline_modulate=T.INK
	arrows.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	arrows.no_depth_test=true
	arrows.render_priority=39
	_power_plant()

# The steam lives on the city even when the mill mission is hidden. Supply
# two samples of the wind so a gust bends the fresh gas first and the plume
# keeps its old heading for a moment. No per-puff nodes or CPU simulation.
class CoolingTowers extends MultiMeshInstance3D:
	var game:Node3D
	var steam:ShaderMaterial
	var station:ShaderMaterial
	var works:ShaderMaterial
	var fresh:=Vector2.ZERO
	var trail:=Vector2.ZERO

	func sync_power()->void:
		# The mission switches the steam off before the city blackout
		# starts. Hiding an ancestor for a cut must not trip this circuit.
		station.set_shader_parameter("online",visible)
		works.set_shader_parameter("online",visible)

	func _ready()->void:
		visibility_changed.connect(sync_power)
		sync_power()
		fresh=Vector2(game.wind.x,game.wind.z).limit_length(1.)
		trail=fresh
		_process(.0)

	func _process(dt:float)->void:
		var wind:=Vector2(game.wind.x,game.wind.z).limit_length(1.)
		if dt>.0 and fresh.is_equal_approx(wind) and trail.is_equal_approx(wind):return
		fresh=fresh.lerp(wind,1.-exp(-dt*1.6))
		trail=trail.lerp(fresh,1.-exp(-dt*.32))
		steam.set_shader_parameter("breeze",Vector4(fresh.x,fresh.y,trail.x,trail.y))

func _power_plant()->void:
	var plant:=Parts.new()
	plant.station()
	var base:=plant.mount(g.city,Parts.industrial(),BASE+Vector3(106,-3.5,-181))
	base.name="Gas City Nuclear"
	base.rotation.y=-.484
	plant._sign(base,"GAS CITY   /   NUCLEAR POWER",Vector3(0,21,46.62),4.6,54.,T.MINT)
	var works:=preload("res://scripts/powerhouse.gd").new()
	base.add_child(works)
	var steam:=CoolingTowers.new()
	steam.name="Cooling Towers"
	steam.game=g
	steam.station=base.material_override
	steam.works=works.finish
	var billows:=MultiMesh.new()
	billows.transform_format=MultiMesh.TRANSFORM_3D
	billows.use_custom_data=true
	billows.mesh=QuadMesh.new()
	billows.instance_count=44
	for i in billows.instance_count:
		var mouth:Vector3=Parts.VENTS[i%2]
		billows.set_instance_transform(i,Transform3D(Basis.IDENTITY,mouth-Vector3.UP*4.))
		var phase:=float(i)/billows.instance_count
		billows.set_instance_custom_data(i,Color(phase,fposmod(i*.618,1.),fposmod(i*.414,1.),float(i%2)))
	steam.multimesh=billows
	steam.steam=_vapor(true)
	steam.steam.set_shader_parameter("wisps",preload("res://scripts/material_grain.gd").grain())
	steam.material_override=steam.steam
	steam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Bound the full wind-driven path, wide billboards and both vents in
	# station space. The old fixed eastward bounds clipped the west side.
	steam.custom_aabb=AABB(Vector3(-185,36,-165),Vector3(370,188,306))
	base.add_child(steam)

func _vapor(loop:bool)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://scripts/gulf_vapor.gdshader")
	mat.set_shader_parameter("continuous",loop)
	return mat

func _build()->void:
	if built:return
	built=true
	var dock:=Parts.new()
	dock.dock()
	finish.set_shader_parameter("apron",Apron.apron())
	finish.set_shader_parameter("berth",Cargo.BERTH)
	dock.mount(self,finish)
	add_child(Apron.new())
	add_child(Cargo.new(true))
	hull=Crawler.new()
	truck.add_child(hull)
	add_child(hull.trail)
	exhaust=Exhaust.new()
	add_child(exhaust)
	g.art.contact_shadow(truck,Vector2(4.56,5.62))
	hull.build(truck.get_meta("actor_shadow"))
	var print_finish:=Prop.coating()
	var marker:=Parts.new()
	marker.pickup_ring()
	var rim:=marker.bake()
	for p:Vector3 in PICKUPS:
		var piece:=Prop.mount(self,preload("res://assets/missions/Beans.res"),print_finish,p)
		ObjectValues.write(piece, "ink_shift",cans.size()*.347)
		var ring:=MeshInstance3D.new()
		ring.mesh=rim
		ring.material_override=finish
		ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.add_child(ring)
		cans.append(piece)
	_build_mill()
	var stencil:=Parts.new()
	for i in 32:
		var a:=i*TAU/32.
		var b:=(i+.8)*TAU/32.
		stencil._bar(Vector3(cos(a),0,sin(a)),Vector3(cos(b),0,sin(b)),.022,T.SUN,Parts.LAMP)
	stripe=stencil.mount(self,finish,TARGET)
	stripe.scale=Vector3(5.6,1.,5.6)
	circle=stencil.mount(self,finish)
	ring=stencil.mount(self,finish)
	var puff:=QuadMesh.new()
	var smoke:=_vapor(false)
	var flare:=_vapor(false)
	flare.set_shader_parameter("flash",true)
	flare.render_priority=1
	for i in 24:
		var ball:=MeshInstance3D.new()
		ball.mesh=puff
		ball.material_override=flare
		ball.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sparks.append(ball)
		add_child(ball)
		var cloud:=MeshInstance3D.new()
		cloud.mesh=puff
		cloud.material_override=smoke
		cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		plume.append(cloud)
		add_child(cloud)
	var paper:=MultiMesh.new()
	paper.transform_format=MultiMesh.TRANSFORM_3D
	paper.mesh=BoxMesh.new()
	paper.instance_count=192
	receipts=MultiMeshInstance3D.new()
	receipts.multimesh=paper
	receipts.custom_aabb=AABB(MILL-Vector3(50,1,56),Vector3(110,62,113))
	add_child(receipts)
	bed.stream=g.sound.street.clips[&"wagon_block"]
	tracks.stream=g.sound.street.clips[&"gravel"]

func _build_mill()->void:
	mill_finish.shader=preload("res://scripts/mill_surface.gdshader")
	mill_finish.set_shader_parameter("brick",preload("res://assets/materials/factory_brick_diff.jpg"))
	mill_finish.set_shader_parameter("clay_normal",preload("res://assets/materials/factory_brick_nor_gl.jpg"))
	mill_finish.set_shader_parameter("oxide",preload("res://assets/detail/quay_rust.res"))
	mill_finish.set_shader_parameter("sill",preload("res://assets/materials/precast_concrete_wall_diff.jpg"))
	mill_finish.set_shader_parameter("night_floors",preload("res://assets/interiors/night_floors.res"))
	preload("res://scripts/surface_library.gd").rooms(mill_finish)
	for level in 4:
		for bay in range(-2,3):
			var piece:=MeshInstance3D.new()
			if level==3:piece.mesh=preload("res://assets/missions/MillAttic.res")
			elif level==0 and bay==0:piece.mesh=preload("res://assets/missions/MillDoor.res")
			else:piece.mesh=preload("res://assets/missions/MillBay.res")
			piece.material_override=mill_finish
			add_child(piece)
			ObjectValues.write(piece, "bay_id",float(chunks.size()))
			var home:=MILL+Vector3(bay*4.62,level*3.08,0)
			chunks.append([piece,home,level,bay])
	signboard=MeshInstance3D.new()
	signboard.mesh=preload("res://assets/missions/MillSign.res")
	signboard.material_override=mill_finish
	add_child(signboard)

func enter(step:int)->void:
	_build()
	active=true
	previous_cam=Vector2(g.camera.h_offset,g.camera.v_offset)
	g.camera.h_offset=.0
	g.camera.v_offset=.0
	g.mission=16
	g.game_interface.gameplay.hide()
	g.player.position=FERRY
	g.player.hide()
	g.sound.suspend()
	g.radio.update(g,.0,false,true)
	g.pursuit.pause(true)
	g.city.listen_to_fountains(FERRY,true)
	g.city.freight_yard.listen_to_fan(FERRY,true)
	g.city.signals.listen(FERRY,true)
	show()
	deck.show()
	reset(step)
	bed.play()
	tracks.play()

func reset(step:int)->void:
	truck.position=Vector3.ZERO if step==0 else Vector3(0,0,-68.)
	truck.rotation=Vector3.ZERO
	air=.0
	speed=.0
	spin=.0
	pressure=0. if step==0 else 1.
	counter=0 if step==0 else 3
	health=100
	orbit=.0
	pitch=.0
	chill=.0
	fall=.0
	mill_finish.set_shader_parameter("collapse",.0)
	mill_finish.set_shader_parameter("damage",.0)
	clock=.0
	shake=.0
	rumble=.0
	banner=0.
	wide=false
	hull.reset(truck,pressure)
	exhaust.clear(truck.transform)
	for can in cans:can.visible=step==0
	_pickup_contacts()
	receipts.hide()
	for spark in sparks:spark.hide()
	for puff in plume:puff.hide()
	for part in chunks:
		part[0].transform=Transform3D(Basis.IDENTITY,part[1])
		part[0].show()
	signboard.transform=Transform3D(Basis.IDENTITY,MILL+Vector3(0,10.16,5.17))
	signboard.show()
	_post("LEN     /     The city ordered a septic tank. There was a typo.",2.67)
	step_frame(.0)

func _pickup_contacts()->void:
	var points:=PackedVector2Array()
	for can in cans:
		points.append(Vector2(can.position.x,can.position.z) if can.visible else Vector2(1000.,1000.))
	finish.set_shader_parameter("supply",points)

func _post(words:String,seconds:float)->void:
	post=words
	banner=seconds

func pause(yes:bool)->void:
	deck.visible=not yes
	bed.stream_paused=yes
	tracks.stream_paused=yes

func handle(event:InputEvent)->void:
	var key:int=event.keycode if event is InputEventKey and event.pressed and not event.echo else -1
	var pad:int=event.button_index if event is InputEventJoypadButton and event.pressed else -1
	if key==KEY_ESCAPE or pad==JOY_BUTTON_START:
		g._toggle_pause()
	elif key in [KEY_SPACE,KEY_F] or pad in [JOY_BUTTON_A,JOY_BUTTON_RIGHT_SHOULDER]:
		leap()
	elif key==KEY_V or pad==JOY_BUTTON_RIGHT_STICK:wide=not wide
	elif key==KEY_H or pad==JOY_BUTTON_LEFT_STICK:
		hull.honk=1.
		g.sound.horn()

func leap()->void:
	if air>0. or fall>0.:return
	if counter<3:
		_post("Three cans first. The tank runs on regular beans.",1.7)
		return
	if pressure<1.:
		_post("Recharging. Give your cheeks a second.",1.)
		return
	air=DROP
	pressure=.0
	g.sound.let_rip(g,true)
	g.sound.launch()
	shake=.26
	banner=.0

func _land()->void:
	hull.landing=1.
	var at:Vector3=truck.position
	at.y=.0
	var gap:=at.distance_to(stripe.position)
	rumble=.58
	ring.position=at+Vector3.UP*.126
	shake=.57
	g.sound.impact(.89)
	var damage:=100 if gap<5.68 else 58 if gap<10. else 29 if gap<16.5 else 0
	if damage==0:
		_post("You rattled a seagull. Land closer to the gold ring.",1.65)
		return
	health=maxi(0,health-damage)
	if health>0:
		g.sound.crash(&"glass",global_position+MILL,22.)
		_post("−%d%%    /    Land in the gold ring for a full blast!"%damage,1.86)
		mill_finish.set_shader_parameter("damage",1.)
		signboard.rotation.z=.197
		for part in chunks:
			if int(part[2])==3:part[0].position.y-=.546
		return
	fall=.001
	shake=.965
	speed=0.
	g.sound.thunder(false)
	g.sound.song_toot()
	for ball in sparks:ball.show()
	for puff in plume:puff.show()
	receipts.show()
	_post("LEN    /    It’s raining past-due notices. Open your mouth for a refund.",4.42)

func _drive(dt:float)->void:
	# Differential steering lets the tracks pivot when stopped.
	var gas:=clampf(float(g.pressed(KEY_W))-float(g.pressed(KEY_S))+g.axis(JOY_AXIS_TRIGGER_RIGHT)-g.axis(JOY_AXIS_TRIGGER_LEFT)-g.axis(JOY_AXIS_LEFT_Y),-1.,1.)
	var steer:=clampf(float(g.pressed(KEY_D))-float(g.pressed(KEY_A))+g.axis(JOY_AXIS_LEFT_X),-1.,1.)
	spin=move_toward(spin,-steer*(1.827-absf(speed)*.029),dt*6.1)
	if air<=.0:
		speed=move_toward(speed,gas*(14.35 if gas>0. else 9.),dt*(16. if absf(gas)<.03 or signf(gas)!=signf(speed) else 8.78))
		truck.rotation.y+=spin*dt
	var next:=truck.position-truck.basis.z*speed*dt
	var p:=Vector3(clampf(next.x,-LANE_LIMIT,LANE_LIMIT),0,clampf(next.z,MILL_LIMIT,8.1))
	if (Vector2(next.x,next.z)-Vector2(p.x,p.z)).length()>.01 and absf(speed)>5.:
		speed*=-.166
		shake=.26
		g.sound.impact(.45)
	truck.position=p
	if air>0.:
		air=maxf(0.,air-dt)
		var t:=1.-air/DROP
		hull.position.y=17.75*t*(1.-t)
		hull.rotation.x=-.244*sin(TAU*t)
		if air<=0.:
			hull.position.y=0.
			_land()
	elif counter==3:pressure=minf(1.,pressure+dt*.419)
	for i in 3:
		if not cans[i].visible:continue
		cans[i].rotation.y=sin(clock*2.+i)*.411
		if cans[i].position.distance_to(p)<3.61:
			cans[i].hide()
			_pickup_contacts()
			counter+=1
			g.sound.token(counter)
			pressure=counter/3.
			if counter==3:
				g.campaign.checkpoint("tank",1)
				_post("Aim for the gold ring. Jump while moving to carry your speed!",1.86)
			else:_post("BEAN CAN    /    %d of 3"%counter,.86)
	bed.pitch_scale=.622+absf(speed)*.0562
	bed.volume_db=-18.+absf(gas)*4.
	tracks.pitch_scale=.7+absf(speed)*.064
	tracks.volume_db=-42.+minf(25.,absf(speed)*2.31+absf(spin)*8.)

func _collapse(t:float)->void:
	mill_finish.set_shader_parameter("collapse",t)
	var core:=MILL+Vector3.UP*3.25
	for i in sparks.size():
		var a:=2.4*i
		var outward:=Vector3(cos(a),.947+sin(i*2.17)*.691,sin(a))
		var spread:=fposmod(2.375*i,1.)
		var f:=maxf(.001,t-.321*spread)
		var glow:=maxf(.001,sin(PI*minf(1.,f/.94)))
		var fire:=sparks[i]
		fire.visible=glow>.005
		fire.position=core+outward*(1.+f*12.4)
		fire.scale=Vector3.ONE*glow*(9.3+spread*8.9)
		var cloud:=plume[i]
		cloud.position=core+outward*(2.+9.*(1.-exp(-f*1.621)))+Vector3.UP*f*2.516
		cloud.scale=Vector3.ONE*(1.+f*7.)*(maxf(.001,1.-smoothstep(1.313+spread,4.719,f)))
		cloud.visible=f<4.522
	for i in chunks.size():
		var row:Array=chunks[i]
		var part:Node3D=row[0]
		var level:int=row[2]
		var bay:int=row[3]
		var lift:=maxf(.0,t-(3-level)*.092)
		var release:=minf(1.21,lift)
		var side:=float(bay) if bay else cos(i*7.76)
		var up:=4.03+level*1.473
		var p:Vector3=row[1]+Vector3(side*2.34*release,up*lift-12.6*lift*lift,sin(4.147*i)*5.22*release)
		var contact:=reverse_bounce(lift,float(level)*3.08,up)
		p.y=maxf(-.52+contact,p.y)
		part.position=p
		part.rotation.z=sin(i*1.81)*clampf(release*1.5,0.,1.)*.661
		part.rotation.y=cos(i*3.41)*release*.593
		part.rotation.x=sin(i*4.56)*release*.19
	signboard.position=MILL+Vector3(sin(t*2.31)*2.13,maxf(.85,10.16+6.4*t-9.81*t*t),5.17+minf(5.26,t*4.32))
	signboard.rotation=Vector3(clampf(1.632*t,0.,1.407),minf(.419,t),.063)
	for j in 192:
		var a:=j*2.39996
		var arc:=.28+fposmod(j*.718,1.)*.89
		var fly:=minf(t,3.21)
		var p:=core+Vector3(cos(a)*arc*11.253*fly,fly*(14.+arc*8.)-6.75*fly*fly,sin(a)*arc*11.253*fly)
		p.y=maxf(.13,p.y)
		var align:=Basis.from_euler(Vector3(3.14159*fly+j,11.*j+fly,sin(j*2.55+fly*5.)))
		receipts.multimesh.set_instance_transform(j,Transform3D(align.scaled_local(Vector3(.231,.358,.021)),p))

func reverse_bounce(t:float,y:float,v:float)->float:
	var since:=t-(v+sqrt(v*v+50.4*(y+.52)))/25.2
	return 0. if since<0. else absf(sin(since*10.4))*exp(-since*5.)*1.26

func _view(dt:float)->void:
	var pivot:=truck.position
	var goal:=stripe.position
	if counter<3:
		var best:=INF
		for can in cans:
			if can.visible and pivot.distance_squared_to(can.position)<best:
				best=pivot.distance_squared_to(can.position)
				goal=can.position
	var v:=goal-pivot
	var right:float=g.axis(JOY_AXIS_RIGHT_X)
	var up:float=g.axis(JOY_AXIS_RIGHT_Y)
	if absf(right)+absf(up)>.057:
		chill=1.4
		orbit-=right*dt*2.82
		pitch=clampf(pitch+up*dt*7.21,-2.,4.)
	else:
		chill=maxf(0.,chill-dt)
		if chill<=0.:
			orbit=lerp_angle(orbit,0.,minf(1.,dt*4.))
			pitch=lerpf(pitch,.0,minf(1.,dt*3.))
	var camera:Camera3D=g.camera
	var look:=pivot+Vector3.UP*(1.64+hull.position.y*.52)-truck.basis.z*4.87
	var eye:=pivot+Vector3(0,5.98+pitch+hull.position.y*.587,11.95 if wide else 8.46).rotated(Vector3.UP,truck.rotation.y+orbit)
	eye.y=maxf(3.811,eye.y)
	if fall>0.:
		var pan:=smoothstep(0.,2.393,fall)
		eye=pivot+Vector3(6.+pan*11.,5.26+pan*3.7,16.+pan*3.25)
		look=MILL+Vector3.UP*6.43
	camera.fov=64.
	var jolt:=Vector3(sin(clock*96.),cos(clock*82.),sin(clock*72.))*shake*.306
	camera.transform=Transform3D(Basis.IDENTITY,global_position+eye+jolt).looking_at(global_position+look)
	var range_m:=v.length()
	distance.text="%s    /    %03d mph"%[Units.distance(range_m),roundi(Units.mph(speed))]
	var inside:=range_m<5.68
	var angle:=wrapf(atan2(-v.x,-v.z)-truck.rotation.y,-PI,PI)
	var side:="" if range_m<5.68 else "    TURN LEFT" if angle>.6 else "    TURN RIGHT" if angle<-.6 else ""
	arrows.visible=fall==0. and range_m>7.
	arrows.position=goal+Vector3.UP*(3.679+.151*sin(clock*3.5))
	arrows.pixel_size=clampf(range_m*.000436,.009,.031)
	arrows.text="BEANS" if counter<3 else "LAND HERE"
	stripe.visible=counter==3 and fall==.0
	status.text="LOAD THE TANK    %d / 3"%counter if counter<3 else "MILL    /    %d%% LEFT"%health if not fall else "INVOICE MILL   /   FLAT"
	gauge.size.x=maxf(.001,pressure*372.)
	var key:="A" if g.using_pad else "Space"
	var steer:="RT / LT   Drive    •    L stick   Steer" if g.using_pad else "W / S   Drive    •    A / D   Steer"
	var hint:=steer+"    /    Roll over the red cans"
	if counter==3:
		hint="INCOMING!" if air>0. else "RECHARGING…" if pressure<1. else key+"    Jump-fart"+(" now!" if inside else "    •    Land inside the ring")
	if banner>0.:hint=post
	else:hint+=side
	nudge.text=hint
	T.fit(nudge,20,777.)
	g.city.update_weather(camera,g.wind)
	g.city.island.ocean.shipping.track(camera.position,-177.,g.game_time+clock)

func step_frame(dt:float)->void:
	clock+=dt
	banner=maxf(.0,banner-dt)
	shake=maxf(.0,shake-dt*1.32)
	rumble=maxf(.0,rumble-dt)
	if fall>0.:
		if fall<.58 and fall+dt>=.58:g.sound.crash(&"glass",global_position+MILL,23.)
		fall+=dt
		_collapse(fall)
		if fall>=4.4:
			g.campaign.finish("tank")
			g._street_action(retire)
			g.campaign.resume_streets()
			return
	else:_drive(minf(.08,dt))
	hull.advance(truck,dt,clock,speed,spin,pressure,air>0.)
	exhaust.feed(dt,clock,truck.transform*hull.transform*hull.body.transform,g.wind,hull.load_factor,speed)
	var forward:=-truck.basis.z
	finish.set_shader_parameter("crawler",Vector4(truck.position.x,truck.position.z,forward.x,forward.z))
	finish.set_shader_parameter("suspension",Vector2(hull.position.y,hull.brake))
	ring.visible=rumble>0.
	if ring.visible:ring.scale=Vector3.ONE*(.041+(.58-rumble)*32.)
	circle.visible=air>0.
	if circle.visible:
		var aim:=truck.position-truck.basis.z*speed*air
		circle.position=Vector3(clampf(aim.x,-LANE_LIMIT,LANE_LIMIT),.163,clampf(aim.z,MILL_LIMIT,8.1))
		circle.scale=Vector3(2.71,1.,2.71)
	_view(dt)

func retire()->void:
	if not active:return
	active=false
	deck.hide()
	hide()
	bed.stop()
	tracks.stop()
	g.mission=10
	g.camera.h_offset=previous_cam.x
	g.camera.v_offset=previous_cam.y
	g.player.show()
	g.player.position=FERRY+Vector3.FORWARD*6.
	g.game_interface.gameplay.show()
	g.update_camera(1.)
	g.city.update_weather(g.camera,g.wind)
	g.update_hud()
