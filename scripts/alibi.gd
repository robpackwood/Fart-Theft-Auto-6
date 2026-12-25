extends Node

# Whoever Smelt It. Keep the same cruiser and real police search from
# the first theft until Barry steps out of the back at the restaurant.
const Guard:=preload("res://scripts/foot_patrol.gd")
const Camera:=preload("res://scripts/booking_camera.gd")
const DROP:=Vector3(34.5,0,-24.73)
const LINES:=[
	"They arrested me for your fart. I was the only one who stayed!",
	"Get in! Before his eyes stop watering!",
	"Hotbox it. That thing on the dash can tell our butts apart.",
	"It says it needs a moving sample. Why? Does it get carsick?",
	"That’s your fart all right. I remember the little whistle.",
	"Window! Window! I just blinked and my eyes stuck shut!",
	"It’s a match! Take me to The Dutch Oven.",
	"You lost them! You know what? That last one might’ve been me.",
	"Park up. I’m going inside for some fresh air.",
	"Thanks. I’ll get the bus home. You’re still banned, right?"
]
var g:Node3D
var active:=false
var stage:=0
var car:Node3D
var guard:Guard
var guest:Node3D
var feed:Camera
var walking:=.0
var anchor:=Vector3.INF
var duration:=6.5
var pressure:=.0
var samples:=.0
var full:=.0
var total:=.0
var idle:=.0
var vented:=false
var thanked:=false
var clear_line:=false
var tasted:=false
var parked:=.0
var last:=Vector3.ZERO
var attempts:=0
var idle_hint:=false
var toward:=Vector3.ZERO

func _build()->void:
	car=g.depot.bays[0].car
	guard=Guard.new()
	guard.setup(g,car,3)
	guest=Node3D.new()
	guest.name="Barry Beans"
	guest.set_meta("flee",.0)
	g.add_child(guest)
	g.art.person(guest,Camera.DYE,Camera.NUMBER)
	g.art.contact_shadow(guest,Vector2(.43,.422))
	guest.hide()
	guest.get_meta("animation").active=false
	feed=Camera.new()
	feed.setup(g,car)

func begin(checkpoint:int)->void:
	if not feed:_build()
	active=true
	attempts=0
	total=.0
	car.set_meta("reserved",true)
	_reset(checkpoint)

func _reset(checkpoint:int)->void:
	g.street_guide.cancel()
	g.wrecks.interrupt()
	g.boxing.reset()
	g.pursuit.reset(g)
	g.clear_clouds()
	g.nitrous.cut()
	g.arrest_timer=.0
	g.gas=100.
	g.heat=.0
	g.fart_cooldown=.0
	g.message_time=.0
	g.banner.hide()
	g.windows_open=false
	g.cabin=.0
	g.reset_jump()
	g.runner.reset()
	if g.current_car:
		g._hide_headlights(g.current_car)
		g.current_car=null
	g.passenger=false
	guest.hide()
	guest.get_meta("animation").active=false
	walking=.0
	guard.remove()
	var bay:Dictionary=g.depot.bays[0]
	g.depot.restore(bay)
	stage=clampi(checkpoint,0,2)
	duration=maxf(4.25,6.5-.8*attempts)
	pressure=.0
	samples=.0
	idle=.0
	parked=.0
	full=.0
	vented=false
	thanked=false
	clear_line=false
	tasted=false
	idle_hint=false
	last=car.position
	feed.start()
	g.player.position=bay.step+Vector3.LEFT*2.57
	g.player.show()
	g.player.rotation=Vector3(0,-PI*.5,0)
	g.camera_subject=null
	if stage==0:
		guard.deploy(bay.step+Vector3.RIGHT*.456)
		feed.speak(LINES[0])
	else:
		g.player.position=bay.step
		# Returning to a checkpoint is not another theft or a score bonus.
		car.set_meta("stolen",true)
		car.get_node("Cockpit").set_process(true)
		g.current_car=car
		g.player.hide()
		g.pursuit.incident(g,1.33,car.position,"STOLEN CRUISER",true)
		g.heat=1.33 if stage==2 or attempts>0 else 2.1
		g.pursuit.report(g,.0)
		g.update_police(.001)
		g.player.position=car.position
		g.banner.hide()
		g.message_time=.0
		feed.speak(LINES[2 if stage==1 else 6])
	g._center_view()
	g.update_camera(1.)
	anchor=Vector3.INF
	_route()
	feed.move(.0,stage,.0,.0,duration,2.3)

func recover(sank:bool,reason:String)->void:
	attempts+=1
	g.campaign.logbook.loss("alibi")
	_reset(stage)
	if reason!="":g.message(reason,2.32)
	else:g.message("SUNK    /    So much for a dry fart." if sank else "BUSTED    /    Offshore stash saved 75%." if g.wallet.has_kit("tower") else "BUSTED    /    Cash confiscated. Barry saved your seat.",2.33)

func _fail(title:String,line:String)->void:
	if g.wrecks.dead:return
	g.sound.voices.dialogue.stop()
	g.wrecks.fail(title,line,_again,"RETRY FROM THE LAST CHECKPOINT")

func _again()->void:
	recover(true,"Barry packed you a spare pair of pants.")

func entry_blocked(nearest:Node3D)->bool:
	if nearest!=car:
		g.message("Get close to car 01. Barry’s in the back.",1.43)
		return true
	if stage==0 and guard.breath<=.0:
		g.message("Guard on duty!   "+("[RB]" if g.using_pad else "[F]")+"    Fart up close",1.6)
		return true
	return false

func entered()->void:
	if g.current_car!=car:return
	if stage==0:
		stage=1
		g.campaign.checkpoint("alibi",stage)
		g.wedding.tour.audio.ding(1)
		guard.stranded=true
		car.remove_meta("on_foot")
		feed.speak(LINES[2])
		g.message_time=.0
		g.banner.hide()
	last=car.position
	_route()

func toot()->bool:
	if not g.current_car:
		if stage!=0 or not guard.in_reach():return false
		guard.dust(false)
		guard.recovery=guard.breath
		feed.speak(LINES[1])
		return true
	if g.current_car!=car or stage!=1:return false
	pressure=clampf(pressure+(12. if g.windows_open else 35.),.0,100.)
	feed.burst()
	if pressure>90.:
		if not vented:feed.speak(LINES[5])
		vented=true
	return true

func window()->void:
	if g.windows_open:
		g.cabin=pressure
		g._release_window_vapor()
		g.cabin=.0
		if stage==1 and pressure>90.:g.sound._riff(&"tape",true)

func _sample(dt:float)->void:
	var driving:bool=g.current_car==car
	pressure=maxf(.0,pressure-dt*(30. if not driving or g.windows_open else 3.57))
	var limit:=2.3+.45*mini(2,attempts)
	if pressure>90.:
		full+=dt
		if full>=limit:
			_fail("CASE CLOSED","Marty passed gas. Then Marty passed out. Barry asked for a new cellmate.")
			return
	else:full=.0
	var speed:=car.position.distance_to(last)/maxf(.001,dt)
	last=car.position
	if not driving:return
	if speed<3.4 or absf(float(car.get_meta("speed",.0)))<3.4:
		idle+=dt
		if idle>5.7 and not idle_hint and feed.clip<=.0:
			idle_hint=true
			feed.speak(LINES[3])
		return
	idle=.0
	if pressure<50. or pressure>90.:return
	samples+=dt
	if samples>1.23 and not tasted and feed.clip<=.0:
		tasted=true
		feed.speak(LINES[4])
	if samples<duration:return
	stage=2
	g.campaign.checkpoint("alibi",2)
	g.wedding.tour.audio.ding(2)
	feed.speak(LINES[6])
	g.windows_open=true
	window()
	# The confirmed match clears Barry’s report. They are still looking
	# for the stolen car, so keep an active search until it actually fades.
	if g.heat>1.:
		g.heat=maxf(1.13,g.heat-1.6)
		g.pursuit.peak=g.heat
		g.pursuit.base_heat=g.heat
		g.pursuit.span=3.5+1.19*g.heat

func _route()->void:
	var spot:=Vector3.INF
	if g.current_car!=car:
		spot=guard.position if stage==0 and guard.breath<=.0 else car.position
	elif stage==2:spot=DROP
	var map:Control=g.destination_map
	if spot==anchor:return
	anchor=spot
	if anchor.is_finite():map._set_pin(map.ACTIVE_MISSION,anchor)
	elif map.destination_name==map.ACTIVE_MISSION:map._set_pin("",Vector3.INF)

func _drop(dt:float)->void:
	pressure=maxf(.0,pressure-18.*dt)
	if g.current_car!=car or g.pursuit.active or g.heat>0. or g.pursuit.pending>0.:
		parked=.0
		return
	var d:=car.position.distance_to(DROP)
	if not clear_line and d>32. and feed.clip<=.0:
		feed.speak(LINES[7])
		clear_line=true
	if d<17. and not thanked and feed.clip<=.0:
		feed.speak(LINES[8])
		thanked=true
	if d>8.4 or absf(float(car.get_meta("speed",.0)))>1.62:
		parked=.0
		return
	parked+=dt
	if parked<.59:return
	var stop:Vector3=g.city.car_exit_point(car,g.vehicle_obstacles,g.people,car.to_local(DROP+Vector3.FORWARD*4.).x<.0)
	if not stop.is_finite():
		g.message("Give Barry room to open a door",.67)
		return
	g.sound.collisions.cue(&"open",stop+Vector3.UP,-13.)
	guest.position=stop
	toward=Vector3(34.5,0,-28.35)
	guest.show()
	guest.get_meta("animation").active=true
	g.campaign.finish("alibi",roundi(total*1000.))
	retire()
	walking=5.6
	g.game_interface.overheard("BARRY   /   CHARGES DROPPED",LINES[9])
	g.sound.voices.say(LINES[9])
	g.campaign.resume_streets()

func _walk_off(dt:float)->void:
	walking=maxf(.0,walking-dt)
	var delta:=toward-guest.position
	if delta.length()<.71 or walking<=.0:
		walking=.0
		guest.hide()
		guest.get_meta("animation").active=false
		return
	var d:=delta.normalized()
	guest.rotation.y=atan2(-d.x,-d.z)
	var old:=guest.position
	var pos:Vector3=g.city.slide(old,d*dt*1.99,.257,g.vehicle_obstacles)
	if old.distance_to(pos)<dt*.76:
		pos=g.city.slide(old,d.cross(Vector3.UP)*dt*1.83,.257,g.vehicle_obstacles)
	guest.position=pos
	g.art.animate(guest,.722,old.distance_to(pos)/maxf(.001,dt))

func step(dt:float)->void:
	if walking>0.:
		_walk_off(dt)
		return
	if not active or g.wrecks.dead:return
	total+=dt
	if g.gas<16.:g.gas=minf(16.,g.gas+dt*6.8)
	if guard.visible:
		if stage>0:guard.follow(dt,true)
		elif guard.breath>.0:
			guard.follow(dt)
			if guard.breath<=.0:guard.recovery=.0
		else:
			var aim:Vector3=guard.position-g.player.position
			guard.rotation.y=rotate_toward(guard.rotation.y,atan2(aim.x,aim.z),dt*3.7)
			g.art.animate(guard,.0)
	if car.has_meta("burning"):
		if g.current_car!=car and g.wrecks.fires.has(car) and g.wrecks.fires[car].flashed:_fail("TOASTED","Your alibi just went up in smoke.")
		return
	if not car.visible:
		_fail("TOASTED","Your alibi went up in smoke. Barry took the bus.")
		return
	if stage>0 and g.current_car!=car and g.player.position.distance_to(car.position)>56.:
		_fail("LEFT BEHIND","Barry can’t walk home. He’s still locked in the cruiser.")
		return
	if stage==1:_sample(dt)
	elif stage==2:_drop(dt)
	if not active:return
	_route()
	feed.move(dt,stage,pressure,samples,duration,2.3+.45*mini(2,attempts)-full)

func guide()->void:
	var pad:bool=g.using_pad
	var key:="Y" if pad else "E"
	var toot_key:="RB" if pad else "F"
	var vent_key:="B" if pad else "C"
	var task:=""
	if car.has_meta("burning"):task="Get out!   [%s]    Run 5 yd from the fire"%key
	elif stage==0:
		if guard.breath>.0:task="Steal car 01   [%s]    %.1f s"%[key,guard.breath]
		elif guard.in_reach():task="Fart in the guard’s face   [%s]"%toot_key
		else:task="Walk up to the guard at car 01"
	elif g.current_car!=car:task="Back in the cruiser   [%s]"%key
	elif stage==1:
		if pressure>90.:task="Airing out…" if g.windows_open else "Open the windows!   [%s]"%vent_key
		elif g.windows_open:task="Close the windows   [%s]"%vent_key
		elif pressure<50.:task="Hotbox it   [%s]    Get to 50%%"%toot_key
		elif idle>.0:task="Keep driving while the gauge is green"
		else:task="Hold 50–90%%   •   [%s] Fart   [%s] Vent"%[toot_key,vent_key]
	elif g.heat>0. or g.pursuit.active:task="Lose the police. Get out of the red circle."
	elif car.position.distance_to(DROP)>8.4:task="Drop Barry at The Dutch Oven"
	else:task="Stop here for Barry to get out"
	var ui:Control=g.wedding.ui
	ui.header(stage,3,"Whoever Smelt It",task)
	ui.extra.hide()
	ui._point_at(anchor)

func retire()->void:
	active=false
	if not feed:return
	g.sound.voices.dialogue.stop()
	guard.remove()
	feed.end()
	car.remove_meta("reserved")
	g._sync_cabin_glass(car,.0)
	g.wedding.ui.current.hide()
	g.wedding.ui.pointer.hide()
	g.wedding.ui.last_stage=-1
	if g.destination_map.destination_name==g.destination_map.ACTIVE_MISSION:g.destination_map._set_pin("",Vector3.INF)
	anchor=Vector3.INF
