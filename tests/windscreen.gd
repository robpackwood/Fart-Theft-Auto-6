extends SceneTree

const Driver:=preload("res://tests/test_driver.gd")
const Values:=preload("res://scripts/object_values.gd")
const Gear:=preload("res://scripts/windscreen.gd")
var failed:=false

func check(valid:bool,message:String)->void:
	if not valid:
		failed=true
		push_error("FAIL "+message)

func _initialize()->void:
	call_deferred("run")

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	var g:=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	g.city.weather.select(g.city,g.camera,6)
	var bank:Gear=g.art.washers
	var cars:Array[Node3D]=[]
	g.vehicle_obstacles.clear()
	for i in 15:
		var car:Node3D
		if i==11:car=g.player_car
		elif i>=12:car=g.pursuit.team[i-12].car
		else:car=g.make_car(Vector3(3.,0.,19.),g.CORAL if i==10 else Color("304589"),false,i if i<10 else 0)
		car.show()
		car.position=g.camera.position+Vector3(2,0,-3)
		cars.append(car)
		var w:Gear.Linkage=car.get_meta("linkage")
		var count:=3 if i==6 else 2
		check(w.id==i and w.blades.mesh.get_faces().size()==count*1872*3,"Frame and motor %d"%i)
		g.current_car=car
		g._update_wagon_wipers(1./30.)
		check(w.active and w.rain>.5 and w.wheel>.0,"Squall on %d"%i)
		var key:Vector4=Values.read(w.blades,Gear.SLOT)
		check(key.x==i+1 and key==Values.read(w.glass,Gear.SLOT),"Both materials follow the same stroke %d"%i)
		if i in [3,6,10,11,13]:
			var door:=g.boarding.door
			door.open(car,-1.)
			g._update_wagon_wipers(1./30.)
			door.move(.53)
			check(w.blades.visible and not door.held.has(w.blades),"Blade stays on the cowl")
			if i==10:
				var estate:=door.sources(car)
				var mirrors:=0
				var matched:=estate.size()==3
				for panel in estate:matched=matched and panel in door.held
				for wing:MeshInstance3D in car.get_node("WagonDoorTrim").get_children():
					if wing.position.x<0.:
						mirrors+=1
						matched=matched and wing in door.held and not wing.visible
					else:matched=matched and wing not in door.held and wing.visible
				check(matched and mirrors==2 and door.held.size()==estate.size()+mirrors,
						"Only three estate panels and the driver mirror housing and glass follow the hinge")
			check(not door.bindings.is_empty(),"Window present on split body")
			for panel in door.bindings:
				check(Values.read(panel,Gear.SLOT)==Values.read(w.blades,Gear.SLOT),"Mid-stroke egress %d"%i)
			door.release()
			if i==10:
				for wing:MeshInstance3D in car.get_node("WagonDoorTrim").get_children():
					check(wing.visible,"Closing the door restores the estate mirror")
		g.current_car=null
		for n in 50:g._update_wagon_wipers(1./30.)
		check(not w.active and is_zero_approx(w.wheel) and is_zero_approx(w.rain),"Return to rest %d"%i)
	var test:=cars[11]
	for hz:int in [20,60,120]:
		bank.start(test,true)
		var w:Gear.Linkage=test.get_meta("linkage")
		for n in 3*hz:bank.tick(1./hz,test,1.,true)
		check(is_equal_approx(w.wheel,3.*1.205-3.*1.063) and is_equal_approx(w.last,1.063),"Motor time at %d Hz"%hz)
		w.wheel=1.657
		bank.tick(1./hz,test,1.,true)
		check(is_equal_approx(w.wheel,1.205/hz) and is_equal_approx(w.last,1.657),"Speed up while parked")
		for n in 2*hz:g._update_wagon_wipers(1./hz)
	cars[1].set_meta("road_speed",7.)
	cars[2].set_meta("road_speed",7.)
	g.vehicle_obstacles.assign([cars[0],cars[1],cars[2]])
	for n in 50:g._update_wagon_wipers(1./40.)
	check(bank.moving.size()==2 and not bank.moving.has(cars[0]),"Parked cars stay parked")
	check(absf(cars[1].get_meta("linkage").wheel-cars[2].get_meta("linkage").wheel)>.005,"Staggered timing")
	cars[1].position+=Vector3(45,0,0)
	cars[2].set_meta("burning",true)
	for n in 80:g._update_wagon_wipers(1./40.)
	check(bank.moving.is_empty(),"Cull distant and disabled cars")
	g.queue_free()
	await process_frame
	await create_timer(.37).timeout
	if not failed:print("PASS windscreen")
	quit(int(failed))
