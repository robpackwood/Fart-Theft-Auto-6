extends SceneTree

const Driver:=preload("res://tests/test_driver.gd")
var g:Node3D
var source:Node3D
var target:Node3D
var extra:Node3D
var failures:=0
var clear:Array[Node3D]=[]

func _initialize()->void:call_deferred("run")
func check(ok:bool,what:String)->void:
	if ok:print("OK ",what)
	else:
		failures+=1
		push_error(what+"  •  %s %s %s"%[source.position,target.position,extra.position])

func reset(reverse:=false,across:=false)->void:
	g.vehicle_effects.release_driver(source)
	for car:Node3D in [source,target,extra]:
		g.pushes.reset(car)
		car.rotation=Vector3.ZERO
		car.set_meta("speed",0.)
		g.vehicle_effects._finish_jolt(car)
	source.position=Vector3(2.4,0,0)
	target.position=Vector3(2.4,0,5. if reverse else -5.)
	if across:
		target.position.z=-3.55
		target.rotation.y=PI*.5
	extra.position=Vector3(2.4,0,30.)
	g.player.position=source.position
	g.heat=0.

func run_for(dt:float,t:float,reverse:=false,power:=true)->void:
	var drive=g.vehicle_effects.control(source)
	drive.throttle=1. if power and not reverse else 0.
	drive.brake=1. if power and reverse else 0.
	for i in roundi(t/dt):
		g.pushes.step(g,dt)
		drive.drive(g,source,clear,dt)
		g.player.position=source.position

func run()->void:
	if not Driver.isolated_profile():
		quit(1)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	source=g.cars[0]
	target=g.cars[1]
	extra=g.cars[2]
	g.vehicle_obstacles.assign([source,target,extra])
	g.current_car=source
	g.player.hide()
	for person:Node3D in g.people:person.position=Vector3(35,0,35)
	var distances:=[]
	for hz:float in [30.,60.,120.]:
		reset()
		run_for(1./hz,1.5)
		print(hz," Hz push ",-target.position.z-5.," m")
		distances.append(-target.position.z)
		check(target.position.z< -7. and source.position.z< -2. and source.position.z-target.position.z>3.8,"Sustained pressure from a standing start at %s Hz"%hz)
	check(distances.max()-distances.min()<.83,"Comparable displacement across frame rates")
	reset(true)
	run_for(1./60.,1.5,true)
	check(target.position.z>7. and source.position.z>2.,"Reverse pushes the car behind you")
	reset(false,true)
	check(not g.city.car_fits(target.position,target.rotation.y,clear,target,target.position),"Crosswise wagon is touching the intersection furniture")
	run_for(1./60.,.5)
	check(absf(target.position.z+3.55)<.02,"Do not force a trapped car into a fixed object")
	reset(false,true)
	target.position.x=0.
	source.position.x=0.
	check(g.city.car_fits(target.position,target.rotation.y,clear,target,target.position),"Wagon has room across the middle of the street")
	run_for(1./60.,1.6)
	check(target.position.z< -6. and not g.rollovers.is_active(target),"Push across the axis of the tires without flipping")
	reset()
	extra.position=Vector3(2.4,0,-10.1)
	run_for(1./60.,1.9)
	check(extra.position.z< -11.3 and g.pushes.line_length==2,"A queue of two cars gives way")
	var person:Node3D=g.people[0]
	person.position=extra.position+Vector3.FORWARD*4.
	person.show()
	var guard:=person.position
	run_for(1./60.,1.)
	check(extra.position.z>guard.z+2.4 and person.position==guard and target.position.z>extra.position.z+4.,"The entire line stops for someone beyond the second car")
	person.position=Vector3(35,0,35)
	reset()
	source.set_meta("speed",10.)
	run_for(1./60.,.45,false,false)
	check(target.position.z< -5.7 and g.bodywork.severity(target)>0.,"Parked cars slide and dent from a short impact")
	reset()
	g._toggle_pause()
	check(not g.game_interface.retry_button.disabled,"Roadside recovery offered from the pause menu")
	g.game_interface.retry_button.pressed.emit()
	check(not g.paused and g.current_car==source and source.position.distance_to(Vector3(2.4,0,0))>=5. and g.city.car_fits(source.position,source.rotation.y,g.vehicle_obstacles,source,source.position,g.people),"A tow returns the same vehicle to a clear road")
	g.heat=1.
	check(not g.can_tow(),"A tow cannot skip a pursuit")
	g.queue_free()
	await process_frame
	await create_timer(.3).timeout
	if not failures:print("PASS push")
	quit(failures)
