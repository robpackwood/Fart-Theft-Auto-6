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

func check_fleet() -> void:
	const Fleet := preload("res://scripts/fleet.gd")
	const Door := preload("res://scripts/coach_door.gd")
	var shells := {}
	var horizons := {}
	var variants := {}
	var cabins_ok := true
	var lights_ok := true
	var patrol_count := 0
	for car: Node3D in g.vehicle_obstacles:
		var design := Fleet.design(car)
		var shell: MeshInstance3D = car.get_meta("cabin_glass")
		var far: MeshInstance3D = car.get_node("Horizon")
		var marked: bool = car.get_meta("patrol",false)
		if not marked and design not in [0,7,1]:
			if design>=12:
				check(false,"Civilian received a marked body")
			continue
		if design in shells:
			check(shells[design] == shell.mesh and horizons[design] == far.mesh, "Reuse near and distant geometry on "+str(design))
		else:
			shells[design] = shell.mesh
			horizons[design] = far.mesh
		if not marked:
			continue
		var series: int = car.get_meta("series")
		patrol_count += 1
		variants[series] = design
		var workshop := Fleet.workshop(design)
		var street: MeshInstance3D = car.get_node("StreetBody")
		var pilot: Node3D = car.get_node("Cockpit")
		if not workshop:
			check(false,"Missing patrol workshop")
			return
		var label: String = shell.mesh.resource_name
		check(design == Fleet.PATROL[series] and Door.model(car) == series,label+" chassis")
		check(shell.mesh == workshop.get_meta("coach") and street.mesh == workshop.get_meta("street"),label+" shell")
		check(shell.mesh.get_surface_count() == 5 and street.mesh.get_surface_count() == 5,label+" layer count")
		check(shell.mesh.get_aabb().size.distance_to(street.mesh.get_aabb().size) < .075,label+" close and street bounds")
		check(car.get_meta("tailpipe") == workshop.get_meta("tailpipe"),label+" exhaust anchor")
		for side: float in [-1.,1.]:
			var liner: MeshInstance3D = pilot.liners[side]
			cabins_ok = cabins_ok and (pilot.transform * liner.transform).is_equal_approx(Transform3D.IDENTITY)
			cabins_ok = cabins_ok and Door.panel_path(car,side,0) == Door.path_for(design,side,0)
		cabins_ok = cabins_ok and pilot.steering_rim.mesh == workshop.get_meta("Steering")
		cabins_ok = cabins_ok and pilot.get_node("Cabin").mesh == workshop.get_meta("Cabin")
		for body in [shell,street]:
			lights_ok = lights_ok and body.get_active_material(3) == car.get_meta("front_lens")
			lights_ok = lights_ok and body.get_active_material(4) == car.get_meta("rear_lens")
	for series in [0,7,1]:
		var key: int = Fleet.PATROL[series]
		check(variants.has(series) and shells[series] != shells[key] and horizons[series] != horizons[key], "Distinct from civilian series "+str(series))
	check(patrol_count == 7, "Seven marked active and reserve cars")
	check(cabins_ok, "Police seats, live steering, sill alignment and pre-cut shells")
	check(lights_ok, "Both shell distances share per-car lighting controls")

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
	check_fleet()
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
