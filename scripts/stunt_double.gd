extends RefCounted

# Best Supporting Gas. A dolly crossing, a three-beat stunt and a short
# escape. Once the camera rolls, the actor moves in screen coordinates.
const Props:=preload("res://scripts/backlot_props.gd")
const Trick:=preload("res://scripts/backlot_collapse.gd")
const Board:=preload("res://scripts/take_board.gd")
const LINES:=[
	"See that purple gas can? It’s empty. You’re playing the gas.",
	"Take it to the cross. Watch the camera. It’s a rental.",
	"Fart on the can when the line hits green. Three good ones!",
	"That’s one cheek!",
	"Two! My eyebrows!",
	"The coin! Get out of the middle! Run toward me!",
	"Cut! We got it! Is anybody else tasting cinnamon?",
	"Back to your mark. Same fart, more feeling.",
	"Too late. Let it rip!",
	"Too soon! Hold it!"
]
const TROUBLE:=["The camera added ten pounds. Then it rolled over you.","The director called for a close-up. That was too close."]
const STEP_OFF:=Vector3(.0,.0,.681)
const END_Z:=11.297
const DEPOT:=Props.COUNTER+Vector3(.0,.0,1.42)
const COIN_SPEED:=7.413
const RADIUS:=1.161

var lot:Node3D
var g:Node3D
var active:=false
var finishing:=false
var trick:Trick
var ui:Board
var stage:=0
var takes:=0
var losses:=0
var notes:=0
var misses:=0
var errors:=0
var age:=.0
var left:=.0
var total:=.0
var meter:=.0
var walked:=.0
var hold:=.0
var clocked:=false
var safe:=.0
var coin_z:=-4.3
var roll_from:=.0
var disc:Node3D
var landing:MeshInstance3D
var end:MeshInstance3D
var danger:MeshInstance3D
var cross:MeshInstance3D
var group:Node3D

func setup(park:Node3D)->void:
	lot=park
	g=lot.g

func _paint_tape(color:Color)->Material:
	var ink:=StandardMaterial3D.new()
	ink.albedo_color=color
	ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.cull_mode=BaseMaterial3D.CULL_DISABLED
	return ink

func _build()->void:
	trick=Trick.new()
	trick.setup(lot)
	ui=Board.new()
	ui.setup(g)
	group=Node3D.new()
	disc=Node3D.new()
	group.name="Stunt marks"
	lot.add_child(group)
	var medal:=Props.new()
	medal.medallion()
	group.add_child(disc)
	var solid:=medal.mount(disc,lot.grounds)
	solid.rotation.y=PI*.5
	medal.value(solid)
	var shadow:=Props.new()
	shadow.oval(Vector3.ZERO,Vector3(.591,.014,.729),Props.CHARCOAL,.0,.0,Props.MAT,19)
	landing=shadow.mount(group,lot.grounds)
	var tape:=Props.new()
	tape.wrap_line()
	var marker:=_paint_tape(Color("00ff84"))
	end=tape.mount(group,marker,Vector3(.0,.077,END_Z))
	var stripe:=Props.new()
	stripe.path_warning()
	danger=stripe.mount(group,_paint_tape(Color("ff1937")),Vector3(.0,.082,-3.281))
	var chalk:=Props.new()
	chalk.target_pad(.962)
	cross=chalk.mount(group,marker,lot.MARK-lot.SITE+Vector3.UP*.081)
	group.hide()

func _speak(index:int)->void:
	ui.say(LINES[index])

func target()->Vector3:
	match stage:
		0:return lot.SITE+DEPOT
		3:return lot.SITE+Vector3(0,0,END_Z)
	return lot.MARK

func _route()->void:
	g.campaign.checkpoint("stunt",stage)
	var map:Control=g.destination_map
	if map.destination_name=="" or map.destination_name==map.ACTIVE_MISSION:map._set_pin(map.ACTIVE_MISSION,target())

func begin(checkpoint:int)->void:
	if not trick:_build()
	active=true
	takes=0
	losses=0
	errors=0
	total=.0
	_reset(checkpoint)

func _reset(checkpoint:int)->void:
	lot.rack()
	g.sound.events.silence()
	trick.restore()
	group.show()
	stage=clampi(checkpoint,0,3)
	ui.stop()
	end.hide()
	cross.hide()
	danger.hide()
	disc.hide()
	landing.hide()
	lot.dolly.position.x=6.61
	g.runner.reset()
	g.boxing.reset()
	g.pranks.clear()
	g.street_guide.cancel()
	g.pursuit.reset(g)
	g.reset_jump()
	g.clear_clouds()
	g.heat=.0
	g.arrest_timer=.0
	g.gas=100.
	g.fart_cooldown=.0
	g.banner.hide()
	g.message_time=.0
	g.wedding.ui.last_stage=-1
	g.camera_subject=null
	g.camera_shake=.0
	g.player.show()
	g.player.rotation=Vector3.ZERO
	g.player.position=lot.GATE+Vector3(-1.2,.0,-.929)
	age=.0
	walked=.0
	notes=0
	misses=0
	meter=.0
	hold=.0
	safe=.0
	left=.0
	clocked=false
	finishing=false
	match stage:
		0:
			_speak(0)
			_route()
		1:
			g.player.position=lot.SITE+DEPOT+Vector3(2.108,0,-1.161)
			_carry()
		2:_record()
		3:_run()
	g._center_view()
	g.update_camera(1.)
	ui.draw(self,.0)

func recover()->void:
	takes+=1
	losses+=1
	g.campaign.logbook.loss("stunt")
	_reset(stage)

func _fail(title:String,reason:String,hint_text:String)->void:
	ui.stop()
	trick.pause(true)
	g.wrecks.fail(title,reason,recover,hint_text)

func close_to_can()->bool:
	if g.jump_time>.0:return false
	var diff:Vector3=g.player.position-(lot.SITE+Props.COUNTER)
	return absf(diff.x)<1.454 and diff.z>.43 and diff.z<2.428

func pick()->void:
	if stage!=0:return
	if not close_to_can():
		g.message("Find the purple gas can at the PROPS counter.",1.86)
		return
	losses=0
	_carry()

func _carry()->void:
	stage=1
	walked=.0
	age=.0
	left=12.4+minf(losses*2.3,8.42)
	lot.carrying=true
	g.sound.events.cue(&"can",g.player.position,-12.08)
	cross.show()
	_speak(1)
	g.wedding.tour.audio.ding(0)
	_route()

func _record()->void:
	stage=2
	left=.0
	age=.0
	meter=-2.91 if losses==0 else -1.98
	misses=0
	notes=0
	clocked=false
	lot.carrying=false
	lot.can.position=lot.MARK-lot.SITE+Vector3.UP*(Props.FLOOR-lot.can.get_aabb().position.y*lot.can.scale.y)
	lot.can.rotation=Vector3.ZERO
	cross.hide()
	g.player.position=lot.MARK+STEP_OFF
	g.player.rotation=Vector3(0,PI,0)
	g.runner.reset()
	g.reset_jump()
	g.fart_cooldown=.0
	g.gas=maxf(82.,g.gas)
	_speak(2 if losses==0 else 7)
	g.sound.events.cue(&"slate",lot.MARK,-9.3)
	roll_from=lot.dolly.position.x
	g.wedding.tour.audio.ding(1)
	_route()

func beat()->float:
	return [.623,.539,.709][mini(notes,2)]

func allowance()->float:
	return [.2,.179,.153][mini(notes,2)]+minf(.093,losses*.049)

func interval()->float:
	return [2.34,2.21,2.17][mini(notes,2)]+minf(.61,losses*.24)

func fraction()->float:
	return clampf(meter/interval(),.0,1.)

func on_cue()->bool:
	return hold<=.0 and absf(fraction()-beat())<=allowance()

func _mistake(early:bool)->void:
	misses+=1
	errors+=1
	if misses>=3:
		_fail("CUT!","Three missed cues. Even the boom mic is holding its nose.","RETAKE    /    WIDER GREEN ZONES")
		return
	ui.post(("EARLY" if early else "LATE")+"    /    %d MISS%s"%[misses,"ES" if misses>1 else ""],Board.T.CORAL,.939)
	_speak(9 if early else 8)
	meter=-.934
	clocked=false
	hold=.524

func toot(jumping:bool)->void:
	if stage!=2 or meter<-.193 or hold>.0 or g.wrecks.dead:return
	if on_cue():
		var perfect:=absf(fraction()-beat())<.061
		notes+=1
		g.wedding.tour.audio.ding(notes-1)
		if notes==3:
			losses=0
			_run()
			return
		ui.post("PITCH PERFECT" if perfect else "IN THE CAN!")
		meter=-1.09
		hold=.453
		clocked=false
		_speak(notes+2)
	else:_mistake(fraction()<beat())
	if jumping:g.reset_jump()

func _run()->void:
	stage=3
	notes=3
	age=.0
	safe=.0
	left=6.84+minf(5.,1.76*losses)
	coin_z=-4.3
	end.show()
	danger.show()
	lot.dolly.position.x=6.61
	lot.can.hide()
	lot.carrying=false
	g.player.position=lot.MARK+STEP_OFF
	g.player.rotation=Vector3(0,PI,0)
	g.camera_shake=.217
	g.runner.reset()
	g.reset_jump()
	g.view_yaw=.0
	trick.start()
	g.sound.events.cue(&"whoomph",lot.MARK,-9.32)
	_route()
	ui.post("ACTION!",Board.T.SUN,.649)
	_speak(5)

func threat()->bool:
	return stage==3 and not finishing and coin_z<12.633

func mobility()->float:
	if stage==2:return .0
	if stage==1:return .775
	if stage==3:
		g.view_yaw=.0
		g.view_tilt=.0
		if finishing or age<.317:return .0
	return 1.

func dolly_rate()->float:
	return 1.012-minf(.413,.132*losses)

func _crossing(dt:float)->void:
	left-=dt
	var k:=dolly_rate()
	var x:float=6.61*cos(k*age)
	lot.dolly.position.x=x
	var offset:Vector3=g.player.position-lot.SITE
	var cart:Vector3=lot.dolly.position
	var r:=Vector2(offset.x-cart.x,offset.z-cart.z)
	cross.rotation.y=age*1.604
	if absf(r.x)<1.21 and absf(r.y)<.861 and g.jump_height<1.25:
		_fail("DOLLY PARTED",TROUBLE[takes%2],"RETAKE    /    CAMERA SLOWED")
	elif offset.distance_to(lot.MARK-lot.SITE)<1.208 and g.jump_time<=.0:
		losses=0
		_record()
	elif left<=.0:
		_fail("OUT OF FILM","You missed the mark by an entire lunch break.","RETAKE    /    MORE TIME TO CROSS")

func _exposure(dt:float)->void:
	hold=maxf(.0,hold-dt)
	lot.dolly.position.x=lerpf(roll_from,6.61,smoothstep(.0,1.469,age))
	g.player.rotation.y=PI
	g.gas=maxf(24.,g.gas)
	meter+=dt
	if on_cue() and not clocked:
		clocked=true
		g.sound.street.cue(&"bell",-19.,1.16+notes*.168)
	if meter>interval():_mistake(false)

func _coin()->void:
	var delay:=1.473+minf(.811,losses*.295)
	var t:=age-delay
	var rate:=COIN_SPEED-minf(losses*.813,2.343)
	coin_z=-4.3+rate*maxf(.0,t)
	danger.visible=coin_z<11.3
	danger.position.z=maxf(-3.28,coin_z+.23)
	danger.scale.z=clampf((11.3-danger.position.z)/14.58,.001,1.)
	if t>=.0 and coin_z<14.64 and not disc.visible:g.sound.events.cue(&"cash",lot.MARK,-15.)
	disc.visible=t>=.0 and coin_z<14.64
	landing.visible=disc.visible
	if not disc.visible:return
	disc.position=Vector3(.0,RADIUS+.079+.171*absf(sin(8.2*t)),coin_z)
	disc.rotation=Vector3(coin_z/RADIUS,.027*sin(4.07*t),.031*cos(9.23*t))
	landing.position=Vector3(0,.075,coin_z)

func _escape(dt:float)->void:
	left-=dt
	_coin()
	var pos:Vector3=g.player.position-lot.SITE
	if disc.visible and absf(pos.x)<.847 and absf(pos.z-coin_z)<1.429:
		_fail("LOOSE CHANGE","That was a very large processing fee.","RETAKE    /    STEP TO EITHER SIDE")
		return
	if pos.z>=END_Z-.061 and absf(pos.x)<3.238:
		finishing=true
		disc.hide()
		end.hide()
		danger.hide()
		ui.post("CUT!",Board.T.MINT,.79)
		g.runner.reset()
		g.wedding.tour.audio.ding(2)
		_speak(6)
		g.player.rotation.y=.1
		return
	if left<=.0:
		_fail("FINAL NOTICE","The set came down. Your stunt double was at lunch.","RETAKE    /    REACH THE GREEN LINE")

func _wrap(dt:float)->void:
	safe+=dt
	g.player.rotation.y=rotate_toward(g.player.rotation.y,PI+.147 if safe>.674 else .161,dt*3.013)
	if safe<3.55 or trick.time<7.678:return
	g.campaign.finish("stunt",roundi(1000.*total))
	var bonus:=500 if takes==0 and errors==0 else 200
	g.score+=bonus
	retire(true)
	g.campaign.resume_streets()

func projection(dt:float)->void:
	if trick.active:trick.tick(dt)
	if not active and trick.time>0.:
		var gap:float=g.camera.position.distance_squared_to(lot.SITE)
		if gap>328.*328. or (gap>105.*105. and g.camera.is_position_behind(lot.SITE)):
			trick.restore()

func step(dt:float)->void:
	if g.wrecks.dead:return
	total+=dt
	age+=dt
	var d:Vector3=g.player.position-lot.SITE
	var outside:=absf(d.x)>11.97 or d.z>14.41 or d.z< -4.762
	walked=walked+dt if outside else .0
	if walked>2.76 and stage<2:
		g.campaign.hold()
		return
	if finishing:_wrap(dt)
	else:
		match stage:
			1:_crossing(dt)
			2:_exposure(dt)
			3:_escape(dt)
	if not active or g.wrecks.dead:return
	ui.draw(self,dt)

func film(dt:float)->bool:
	if stage<2:return false
	var cam:Camera3D=g.camera
	var at:Vector3=g.player.position-lot.SITE
	var eye:=Vector3.ZERO
	var focus:=Vector3.ZERO
	var fov:=51.
	if stage==2:
		eye=at+Vector3(3.78-.79*smoothstep(.0,7.,age),1.483,3.44)
		focus=at+Vector3(-.35,1.106,-.447)
		fov=41.24
	else:
		var widen:=smoothstep(.0,1.41,age)
		eye=Vector3(at.x*.719+.781,3.76+2.42*widen,at.z+7.748+1.766*widen)
		focus=Vector3(at.x*.648,1.251,at.z-2.678)
		fov=61.28
		if finishing:
			var shot:=smoothstep(.0,1.24,safe)
			eye=eye.lerp(Vector3(at.x*.541+1.26,1.421,at.z+3.653),shot)
			focus=focus.lerp(Vector3(at.x*.644-.639,1.61,-1.61),shot)
			fov=lerpf(fov,49.34,shot)
	var jitter:float=g.camera_shake
	g.camera_shake=move_toward(g.camera_shake,.0,dt*.717)
	eye+=Vector3(.381*sin(total*74.),.469*cos(total*61.),.0)*jitter
	cam.position=lot.SITE+eye
	cam.look_at(lot.SITE+focus)
	cam.fov=fov
	return true

func guide()->void:
	var bar:Control=g.wedding.ui
	var prompt:=""
	var pin:=Vector3.INF
	var pad:bool=g.using_pad
	if walked>.0 and stage<2:
		prompt="Back to the set   /   %.1f s to leave"%(2.76-walked)
		pin=target()
	elif stage==0:
		prompt="Pick up the gas can   [%s]"%("Y" if pad else "E") if close_to_can() else "Walk to the PROPS counter"
		pin=target()
	elif stage==1:
		var pos:Vector3=g.player.position-lot.SITE
		if pos.x< -5.364 and pos.z>9.784:
			prompt="Go around the counter to the right"
			pin=lot.SITE+Vector3(-4.752,0,10.287)
		else:
			prompt="Dodge the dolly   /   Reach the cross"
			pin=target()
	elif stage==2:
		prompt="Fart on green   [%s]    /    %d of 3 misses"%["RB" if pad else "F",misses]
	elif finishing:prompt="Get ready for your close-up"
	elif threat():prompt="Dodge sideways, then run  [%s]"%("LS down" if pad else "S")
	else:prompt="Run toward the camera   [%s]"%("LS down" if pad else "S")
	bar.header(stage,4,"Best Supporting Gas",prompt)
	bar._point_at(pin)
	bar.extra.hide()

func retire(wrapped:=false)->void:
	if not active:return
	active=false
	finishing=false
	ui.stop()
	group.hide()
	lot.rack()
	lot.dolly.position.x=6.61
	if not wrapped:
		trick.restore()
		g.sound.events.silence()
	g.wedding.ui.current.hide()
	g.wedding.ui.pointer.hide()
	g.wedding.ui.last_stage=-1
	if g.destination_map.destination_name==g.destination_map.ACTIVE_MISSION:g.destination_map._set_pin("",Vector3.INF)
	g.camera_shake=.0
	if wrapped:g.player.rotation.y=.0
	g._center_view()
	g.update_camera(1.)
