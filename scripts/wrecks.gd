extends Node3D

# Wrecks run on the street clock. Menus, audio, the controller and photo
# mode keep real time. A second collision can't prolong the camera move.
const Plume:=preload("res://scripts/wreck_plume.gd")
const Relief:=preload("res://scripts/relief.gd")
const LIMIT:=5
const ESCAPE:=7.5
const DANGER:=3.85
const LINES:=[
	"That was the seat warmer’s highest setting.",
	"The airbags worked. Unfortunately, you filled them.",
	"The fire chief wants to know what you had for lunch.",
	"The tow truck driver brought a spatula."
]
class Burn:
	var car:Node3D
	var plume:Plume
	var player:=false
	var age:=0.
	var deadline:=ESCAPE
	var flashed:=false
	var alarm:=false
	var exposure:=0.
	var race:=false


var g:Node3D
var card:=preload("res://scripts/crash_card.gd").new()
var spare:Array[Plume]=[]
var fires:Dictionary[Node3D,Burn]={}
var time_left:=.0
var duration:=1.
var lockout:=.0
var bend:=.0
var framing:=.0
var scale_time:=1.
var dead:=false
var elapsed:=.0
var lives:=0
var retry:Callable
var muted:=false
var near_fire:Node3D

func build(game:Node3D)->void:
	g=game
	name="Wrecks"
	card.build(g.game_interface)
	for i in LIMIT:
		var effect:=Plume.new()
		add_child(effect)
		effect.setup(g.sound.collisions.clips.furnace,1.,i)
		spare.append(effect)

func pause(state:bool)->void:
	if not state and not muted:return
	muted=state
	for fire:Burn in fires.values():fire.plume.pause(state)

func interrupt()->void:
	time_left=.0
	framing=.0
	scale_time=1.
	card.alert.hide()
	near_fire=null
	if g.current_car:release(g.current_car)

func stretch(dt:float)->float:
	lockout=maxf(.0,lockout-dt)
	if time_left<=0.:
		scale_time=1.
		framing=.0
		return dt
	var t:=1.-time_left/duration
	time_left=maxf(.0,time_left-dt)
	scale_time=lerpf(.235,1.,smoothstep(.38,1.,t))
	framing=(.37+.63*smoothstep(.0,.29,t))*(1.-smoothstep(.38,1.,t))
	return dt*scale_time

func strike(car:Node3D,other:Node3D,point:Vector3,closing:float,recoil:float)->void:
	if car!=g.current_car or closing<14. or dead:return
	var at:=point+Vector3.UP*(.68+Relief.ground(point))
	if closing>=20. and lockout<=0.:
		lockout=5.
		duration=lerpf(.96,1.64,smoothstep(20.,43.,closing))
		time_left=duration
		framing=.38
		bend=clampf((point-car.position).dot(car.basis.x)*.98,-1.,1.)
		if absf(bend)<.31:bend=.61 if car.get_index()%2==0 else -.61
		g.sound.collisions.cue(&"dazed",at,-11.,.97)
		if g.using_pad and g.pad_device in Input.get_connected_joypads():Input.start_joy_vibration(g.pad_device,.43,.73,.22)
	if other and closing>=25. and not other.has_meta("race_drive"):
		ignite(other,false)
	# Judge damage to the occupied vehicle by the velocity it actually
	# lost. A small car sent spinning can leave a heavy driver moving.
	var load:=recoil*(1.-.083*float(g.wallet.levels[3]))
	if load<15.:return
	var last:float=car.get_meta("wreck_contact",-100.)
	if g.game_time-last<.45:return
	car.set_meta("wreck_contact",g.game_time)
	if load>=32. or (load>20. and g.game_time-last<19.):ignite(car,true)

func ignite(car:Node3D,driver:bool)->void:
	if fires.has(car) or not car.visible:return
	if spare.is_empty():
		if not driver:return
		var retired:Node3D
		var d:=-1.
		for actor:Node3D in fires:
			var gap:=actor.position.distance_squared_to(car.position)
			if gap>d:
				retired=actor
				d=gap
		if retired:release(retired)
	if spare.is_empty():return
	var state:=Burn.new()
	state.car=car
	state.player=driver
	state.race=driver and g.campaign.race.active
	state.plume=spare.pop_back()
	state.deadline=(3.1 if state.race else ESCAPE) if driver else 5.2
	car.set_meta("burning",true)
	fires[car]=state
	if driver:g.nitrous.cut()

func release(car:Node3D)->void:
	if not fires.has(car):return
	var state:=fires[car]
	state.plume.clear()
	spare.append(state.plume)
	fires.erase(car)
	if is_instance_valid(car):
		car.remove_meta("burning")
		car.remove_meta("wreck_contact")
	if car==near_fire:
		near_fire=null
		card.alert.hide()

func _center(car:Node3D)->Vector3:
	var point:=Vector3(0.,.91,-1.51*float(car.get_meta("length_ratio",1.)))
	var kit:int=car.get_meta("series",0)
	if kit in [6,7,9]:point.y+=.18
	if kit in [1,2]:point.y-=.12
	if g.rollovers.is_active(car):
		var body:Node3D=car.get_node_or_null("RolloverChassis")
		if body:point=body.position+body.basis.orthonormalized()*point
	return car.global_transform*point

func _flash(state:Burn,at:Vector3)->void:
	var car:=state.car
	state.flashed=true
	g.sound.collisions.cue(&"whoomph",at,-6.,.91)
	g.vehicle_effects.spark_shower(at,Vector3.UP,g.camera.quaternion)
	g.rollovers._fragments(at,Vector3.UP*4.9)
	g.bodywork.hit(car,at,24.)
	g.bodywork.hit(car,car.position+car.basis.x*.97,15.)
	var gap:float=g.player.position.distance_to(car.position)
	if gap<23.:g.camera_shake=maxf(g.camera_shake,.15*(1.-smoothstep(5.,23.,gap)))
	if dead:return
	if car==g.current_car or (not g.current_car and gap<DANGER and state.exposure>=1.):
		fail("TOASTED",LINES[lives%LINES.size()])
	elif state.player and not g.current_car and gap<30.:
		g.message("You’re safe. The glove box is now a pizza oven.",2.9)

func _warning(state:Burn,left:float)->void:
	var command:="RUN   /   CLEAR THE CAR"
	if state.car==g.current_car:
		command="Y   /   GET OUT" if g.using_pad else "E   /   GET OUT"
		if state.race:command="BACK TO LAST GATE"
	card.warn(left,state.deadline,command)
	near_fire=state.car

func advance(dt:float)->void:
	if fires.is_empty():return
	near_fire=null
	var soonest:=INF
	for key:Variant in fires.keys():
		if not is_instance_valid(key):
			var lost:Burn=fires[key]
			lost.plume.clear()
			spare.append(lost.plume)
			fires.erase(key)
			continue
		var car:Node3D=key
		var state:=fires[car]
		if not car.visible or not car.has_meta("burning"):
			release(car)
			continue
		state.age+=dt
		var age:=state.age
		var at:=_center(car)
		var left:=state.deadline-age
		var pulse:=.0
		if left<=0.:
			if not state.flashed:_flash(state,at)
			pulse=exp(left*4.6)
			if left< -8.:
				release(car)
				continue
		elif not dead:
			var gap:float=g.player.position.distance_to(car.position)
			# Give anyone arriving late at a burning wreck time to react.
			# Exposure carries across an emergency exit, but not a safe retreat.
			if car==g.current_car or (not g.current_car and gap<6.25):
				state.exposure+=dt
			else:
				state.exposure=.0
			if car==g.current_car or (not g.current_car and gap<6.25 and left<soonest):
				_warning(state,left)
				soonest=left
			if age>1.6 and not state.alarm:
				g.sound.collisions.cue(&"alarm",at,-16.8,.92)
				state.alarm=true
		var fire:=smoothstep(.14,1.31,age)*(1.-smoothstep(1.,3.85,-left))
		var fumes:=smoothstep(.0,.44,age)*(1.-smoothstep(2.,4.6,-left))
		var motion:Vector3=car.get_meta("wake_velocity",Vector3.ZERO)
		if car==g.current_car and g.vehicle_effects.dynamics:motion=g.vehicle_effects.dynamics.velocity
		state.plume.step(dt,at,motion,g.wind,fire,fumes,pulse)
	if not near_fire:card.alert.hide()

func fail(title:String,line:String,checkpoint:=Callable(),hint:="")->void:
	if dead:return
	dead=true
	elapsed=.0
	lives+=1
	retry=checkpoint
	time_left=.0
	framing=.0
	scale_time=1.
	g.sound.suspend()
	g.nitrous.cut()
	g.radio.update(g,0.,false,true)
	g.pursuit.pause(true)
	g.game_interface.gameplay.hide()
	if hint.is_empty():
		hint="BACK AT THE LAST CHECKPOINT" if g.campaign.race.active or g.tax.active or g.lunch.active or g.wedding.active else "BACK ON YOUR FEET"
	card.result(title,line,hint)

func recover_step(dt:float)->void:
	elapsed+=dt
	card.curtain.modulate.a=smoothstep(.13,.53,elapsed)*(1.-smoothstep(2.48,2.83,elapsed))
	advance(dt)
	if elapsed<2.83:return
	var car:Node3D=g.current_car
	interrupt()
	dead=false
	card.curtain.hide()
	g.game_interface.gameplay.show()
	g.terrain.begin_step()
	if car:
		g.vehicle_effects.release_driver(car)
		g.bodywork.restore(car)
		car.set_meta("speed",.0)
		car.remove_meta("wreck_contact")
		g.pushes.reset(car)
	if retry.is_valid():
		retry.call()
	else:
		g.reset_after_loss(true,"TOASTED   /   Back at your checkpoint.")
	retry=Callable()
	g.camera_shake=.0
	g._center_view()
	g.camera_subject=null
	g.update_camera(1.)
	g.city.island.ocean.track(g)
	g.terrain.finish_step(g)
	g.vehicle_effects.project_lamps(g)
	g.update_hud()

# A blocked door in a pileup should not become an unavoidable death.
# Try the remaining side windows, then the roof and a clear landing nearby.
func escape(car:Node3D)->Vector3:
	var no_cars:Array[Node3D]=[]
	for ring in 6:
		var distance:=1.68+ring*.78
		for i in 16:
			var p:=car.position+car.basis.x.rotated(Vector3.UP,i*TAU/16.)*distance
			if not g.city.clear_at(p,.48) or not g.city._vehicle_clear(p,p,.45,g.vehicle_obstacles,null):continue
			if g.people.any(func(person:Node3D)->bool:return person.position.distance_squared_to(p)<.76):continue
			if g.city.clear_car_access(car.position,p,g.vehicle_obstacles,car) or (ring>=2 and g.city.clear_car_access(car.position,p,no_cars,car)):return p
	return Vector3.INF
