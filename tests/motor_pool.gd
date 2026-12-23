extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
var g:Driver
var failures:=0

func _initialize()->void:call_deferred("run")
func check(ok:bool,title:String)->void:
	if ok:print("OK ",title)
	else:
		push_error(title)
		failures+=1

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	g.campaign.live=true
	g.campaign.logbook.start()
	g.campaign.resume_streets()
	var p:=g.depot
	var count:=g.vehicle_obstacles.size()
	check(p.bays.size()==4 and p.lights.size()==7 and g.pursuit.team.size()==3,"Four parked cars and three rolling units")
	var models:={}
	for bay in p.bays:
		var car:Node3D=bay.car
		models[car.get_meta("series")]=true
		var pos:Vector3=bay.at
		g.player.position=bay.step
		var room:=g.city.clear_at(g.player.position,.42) and g.city.car_fits(pos,PI*.5,g.vehicle_obstacles,car,pos,g.people)
		check(room and car.visible and g.nearby_car()==car and not car.get_node("Cockpit").passenger.visible,"Clear parking at "+bay.name)
		g.interact()
		check(g.current_car==car and g.heat>2. and g.street_keys.drivers.is_empty() and not g.passenger,"Take an empty cruiser without inventing a driver")
		g.horn_cooldown=.0
		g.honk()
		for i in 19:g._process(.02)
		check(p.siren==car and bay.flash.siren.playing and g.pursuit.active and g.pursuit.count>0,"Use the lights and siren while pursued")
		g._toggle_pause()
		g._process(.02)
		check(not bay.flash.siren.playing,"Pause siren")
		g._toggle_pause()
		g._process(.02)
		check(bay.flash.siren.playing,"Resume siren")
		g.honk()
		check(not bay.flash.siren.playing and not p.siren,"Switch off")
		# The siren responds on pickup, but the driver has to finish
		# climbing into the seat before the accelerator is unlocked.
		for i in 96:
			if not g.boarding.active:break
			g._process(1./30.)
		check(not g.boarding.active and g.current_car==car,"Finish boarding the cruiser at "+bay.name)
		g.keys=[KEY_W]
		for i in 31:g._process(.02)
		check(car.position.distance_to(pos)>.5,"Accelerate away from curb")
		g.keys=[]
		car.set_meta("speed",.0)
		g.interact()
		check(not g.current_car and car.has_meta("stolen"),"Abandon the cruiser")
		var current:Transform3D=car.transform
		g.bodywork.hit(car,car.position+car.basis.z*1.93,16.77)
		g.player.position=pos+Vector3(23,.0,23)
		g.camera.position=g.player.position+Vector3(0,2,6)
		for i in 101:p.step()
		check(car.transform==current and car.has_meta("stolen") and car.has_meta("crush_zones"),"Same chassis and dents around the corner")
		g.pursuit.reset(g)
		g.heat=.0
		g.player.position=Vector3(423,0.,92)
		g.camera.position=g.player.position+Vector3(0,2,6)
		for i in 102:p.step()
		check(not car.has_meta("stolen") and car.position.distance_to(pos)<.1 and not car.has_meta("crush_zones"),"Return the same off-screen car to its station")
	check(g.vehicle_obstacles.size()==count and models.size()==3,"Three body styles and constant fleet size")
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(.26).timeout
	if not failures:print("PASS motor_pool")
	quit(failures)
