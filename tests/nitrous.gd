extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
var g:Node3D
var failed:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,what:String)->void:
	if ok:print("OK ",what)
	else:
		push_error(what)
		failed+=1

func setup(car:Node3D,fuel:=100.)->void:
	if g.current_car:g._hide_headlights(g.current_car)
	g.current_car=car
	car.position=Vector3(1.5,0,14)
	car.rotation=Vector3.ZERO
	car.set_meta("speed",0.)
	g.player.position=car.position
	g.player.hide()
	g.gas=fuel
	g.heat=0.
	g.fart_cooldown=0.
	g.keys=[]
	g.passenger=false

func go(keys:Array,t:float,hz:=60.)->float:
	g.keys=keys
	for i in roundi(t*hz):
		g.update_car(1./hz,Vector2.ZERO)
		g.nitrous.pose(g)
	return g.current_car.get_meta("speed")

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	g.vehicle_obstacles.clear()
	for npc:Node3D in g.people:npc.position=Vector3(38,0,33)
	for n in [0,1,2,g.cars.size()-1]:
		var car:Node3D=g.cars[n]
		setup(car)
		var normal:=go([KEY_W],.55)
		setup(car)
		g.toot()
		var boosted:=go([KEY_W],.55)
		check(g.nitrous.power>0. and boosted>normal+8. and g.gas==92.,"A tap spends eight gas and accelerates "+str(car.get_meta("handling").name))
		check((g.wedding.exhaust if n==0 else g.nitrous.trail).visible,"Jets are visible on this car")
		go([KEY_S],.04)
		check(g.nitrous.power==0. and not g.nitrous.surge.playing,"Braking stops thrust and sound")
	setup(g.cars[2])
	g.toot()
	check(go([],.9)==0. and g.gas==92.,"Cabin fart does not move a stationary car")
	setup(g.cars[2],7.)
	g.toot()
	go([KEY_F,KEY_W],.45)
	check(g.gas==7. and g.nitrous.power==0.,"No boost without fuel")
	var readings:=[]
	for hz:float in [30.,60.,120.]:
		setup(g.cars[0])
		g.toot()
		go([KEY_W,KEY_F],1.2,hz)
		readings.append(g.gas)
		check(g.gas<84. and g.nitrous.power>.8 and g.current_car.get_meta("speed")>g.SEDAN.top+6.,"Held boost exceeds the normal speed limit at %s Hz"%hz)
	check(readings.max()-readings.min()<.04,"Continuous flow is frame rate independent")
	g._toggle_pause()
	var before:float=g.gas
	g._process(.6)
	check(g.gas==before and g.nitrous.surge.stream_paused,"Pause freezes boost consumption and its audio")
	g._toggle_pause()
	g._process(.016)
	g._hide_headlights(g.current_car)
	check(not g.nitrous.car and not g.nitrous.surge.playing,"Leaving a car cuts the fuel line")
	setup(g.cars[0],9.)
	var trigger:=InputEventJoypadButton.new()
	trigger.button_index=JOY_BUTTON_RIGHT_SHOULDER
	trigger.pressed=true
	g._unhandled_input(trigger)
	go([KEY_W,KEY_F],1.1)
	check(g.gas<.01 and g.gas>=0. and g.nitrous.power==0.,"Shoulder button starts a boost and an empty tank ends it")
	go([KEY_SPACE],4.4)
	check(g.gas>2. and g.gas<8.,"A small reserve starts to regenerate after a delay")
	g.queue_free()
	await process_frame
	await create_timer(.3).timeout
	if not failed:print("PASS nitrous")
	quit(failed)
