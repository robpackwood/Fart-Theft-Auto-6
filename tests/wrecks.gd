extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
var bad:=0
var g:Driver
var car:Node3D
var other:Node3D
const DT:=1./60.

func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
	if ok:print("OK ",label)
	else:
		bad+=1
		push_error(label)

func reset()->void:
	g.terrain.begin_step()
	for item:Node3D in [car,other]:
		g.wrecks.release(item)
		g.vehicle_effects.release_driver(item)
		g.rollovers.reset(item)
		g.pushes.reset(item)
		g.bodywork.restore(item)
		item.set_meta("speed",0.)
	g.current_car=car
	g.player.hide()
	car.position=Vector3(0,0,-10.)
	car.rotation=Vector3.ZERO
	car.set_meta("stolen",true)
	g.player.position=car.position
	other.position=car.position+Vector3.FORWARD*7.
	other.rotation=Vector3(0.,PI*.5,0.)
	g.update_camera(1.)

func audio_test()->void:
	var bank:=g.sound.collisions
	var ok:=true
	var unique:Dictionary={}
	for key in bank.clips:
		var effect:AudioStreamWAV=bank.clips[key]
		unique[hash(effect.data)]=true
		ok=ok and effect.get_length()>.76 and (effect.loop_mode==AudioStreamWAV.LOOP_FORWARD)==(key==&"furnace")
	check(ok and unique.size()==14,"Heavy effects are distinct and only fire loops")
	var slot:=bank._cursor
	bank.crash(&"vehicle",car.position,16.)
	check(bank.voices[slot].stream in bank.clips.values() and bank._cursor==(slot+2)%bank.POLYPHONY,"Heavy contact plays positioned body and glass layers")
	var before:=bank.last_fold
	bank.crash(&"vehicle",car.position+Vector3.RIGHT*3.,17.)
	check(bank.last_fold!=before,"Successive hard crashes select different body takes")

func broadside()->void:
	var scene:=g.wrecks
	var empty:Array[Node3D]=[]
	car.set_meta("speed",40.)
	var drive:=g.vehicle_effects.control(car)
	drive.drive(g,car,empty,.15)
	check(drive.hardest>=33. and g.rollovers.is_active(other) and scene.fires.has(other),"A heavy broadside rolls the target and ignites it")
	check(scene.time_left>.95 and scene.stretch(DT)<DT*.35,"A real impact triggers slow motion")
	var time:=scene.time_left
	scene.strike(car,other,car.position,35.,10.)
	check(scene.time_left==time,"Compound hits cannot extend slowdown")
	for frame in 120:
		var scaled:=scene.stretch(DT)
		g.rollovers.advance(g,scaled)
		scene.advance(scaled)
	check(is_equal_approx(scene.scale_time,1.) and scene.framing==0. and Engine.time_scale==1.,"Camera and time return without modifying the engine clock")
	var fire:=scene.fires[other]
	check(fire.plume.contact.visible and fire.plume.column.multimesh.visible_instance_count>0 and fire.plume.light.visible,"Smoke, warm light and flame follow the body")
	g.paused=true
	var age:=fire.age
	g._process(.14)
	check(fire.age==age and fire.plume.muted,"Pausing stops the clock and the fire audio")
	g.paused=false
	g.wrecks.pause(false)
	g.pursuit.reset(g)

func escape()->void:
	var scene:=g.wrecks
	scene.strike(car,null,car.position,14.,18.)
	check(scene.fires.is_empty(),"One moderate collision is survivable")
	g.game_time+=1.
	scene.strike(car,null,car.position,21.,22.)
	check(scene.fires.has(car),"Repeated impacts increase a damaged car’s risk")
	scene.advance(.2)
	check(scene.card.alert.visible and scene.card.route.text.contains("GET OUT"),"Escape warning names the control")
	car.set_meta("speed",12.)
	g.interact()
	check(g.current_car==null and g.player.visible and g.nearby_car()!=car,"Emergency exit is available above ordinary walking speed")
	g.player.position=Vector3(0,0,4)
	for frame in 981:scene.advance(DT)
	check(not scene.dead and scene.fires.is_empty() and scene.spare.size()==scene.LIMIT and not car.has_meta("burning"),"A safe escape retires every effect and keeps the character alive")

func late_arrival()->void:
	var scene:=g.wrecks
	g.current_car=null
	g.player.show()
	g.player.position=g.START
	scene.ignite(other,false)
	for frame in 290:scene.advance(DT)
	g.player.position=other.position+Vector3.RIGHT*3.
	for frame in 26:scene.advance(DT)
	check(scene.fires[other].flashed and not scene.dead,"An unseen wreck cannot kill a new arrival without a second of warning")
	scene.release(other)

func transfer()->void:
	var third:Node3D=g.cars[2]
	g.current_car=null
	g.player.position=g.START
	g.player.show()
	other.rotation=Vector3.ZERO
	other.position=car.position+Vector3.FORWARD*5.54
	third.rotation=Vector3.ZERO
	third.position=other.position+Vector3.FORWARD*5.34
	var last:=third.position
	var middle:=other.position
	var before:=g.vehicle_obstacles.duplicate()
	g.vehicle_obstacles.assign([car,other,third])
	g.pushes.strike(g,car,Vector3.FORWARD*14.,car.position)
	var peak:=.0
	for i in 175:
		g.game_time+=DT
		g.pushes.step(g,DT)
		peak=maxf(peak,third.get_meta("collision_kick",Vector3.ZERO).length())
	check(other.position.distance_to(middle)>.45 and third.position.distance_to(last)>.09 and g.bodywork.severity(other)>.06,"A struck car can move the next car in a line")
	check(peak>.0 and peak<7.2 and g.pushes.parked.is_empty(),"Secondary contacts lose energy and eventually settle")
	g.vehicle_obstacles.assign(before)
	third.position=Vector3(-26,0,-23)
	g.current_car=car

func loss()->void:
	var scene:=g.wrecks
	scene.ignite(car,true)
	var cash:=g.wallet.balance
	g.terrain.finish_step(g)
	for frame in 186:
		g._process(.05)
		if scene.dead:break
	check(scene.dead and scene.card.curtain.visible and not g.game_interface.gameplay.visible,"Ignoring the warning loses the car")
	for frame in 61:g._process(.05)
	check(not scene.dead and not scene.card.curtain.visible and g.current_car==null and g.player.visible and g.player.position.distance_to(g.START)<1. and not car.has_meta("burning"),"Recovery leaves the player on the street with working controls")
	check(g.wallet.balance==cash,"A wreck cannot confiscate cash like an arrest")
	g.keys=[KEY_W]
	for frame in 12:g._process(DT)
	g.keys.clear()
	check(g.player.position.distance_to(g.START)>.1,"On-foot input works after a wreck")

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	car=g.cars[0]
	other=g.cars[1]
	for person:Node3D in g.people:
		if person.position.distance_to(Vector3(0,0,-15))<18.:person.position=Vector3(-42,0,-20.)
	for item:Node3D in g.vehicle_obstacles:
		if item.position.distance_to(Vector3(0,0,-15))<14.:item.position=Vector3(48,0,69)
	reset()
	audio_test()
	broadside()
	reset()
	escape()
	reset()
	late_arrival()
	reset()
	transfer()
	reset()
	loss()
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.3).timeout
	if bad==0:print("PASS wrecks")
	quit(bad)
