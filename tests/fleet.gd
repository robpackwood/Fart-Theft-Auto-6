extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
var g:Node3D
var failures:=0

func _initialize()->void:call_deferred("run")
func check(ok:bool,what:String)->void:
	if ok:print("OK ",what)
	else:
		failures+=1
		push_error(what)

func wheel_ranges()->void:
	var series:={}
	var shared:=true
	for car:Node3D in g.vehicle_obstacles:
		var id:=-1 if car.has_meta("wagon") else int(car.get_meta("series"))
		if series.has(id):continue
		series[id]=true
		var horizon:MeshInstance3D=car.get_node("Horizon")
		var bounds:=horizon.custom_aabb if horizon.custom_aabb.has_volume() else horizon.get_aabb()
		var center:=horizon.global_transform*bounds.get_center()
		for hub:Node3D in car.get_meta("axles"):
			var tire:MeshInstance3D=hub.get_node("StreetWheel")
			var offset:=center.distance_to(tire.global_transform*tire.get_aabb().get_center())
			shared=shared and tire.get_node_or_null(tire.visibility_parent)==horizon
			shared=shared and tire.visibility_range_end>horizon.visibility_range_begin+offset
			shared=shared and (hub.get_child(0) as MeshInstance3D).visibility_range_end==tire.visibility_range_begin
	check(shared and series.size()>=11,"All four tires switch with the full car from every direction on all ten series and the wagon")

func run()->void:
	if not Driver.isolated_profile():
		quit(1)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	wheel_ranges()
	var registration:Dictionary={}
	var loop:Dictionary={}
	var checks:Dictionary={}
	for car:Node3D in g.traffic:loop[car.get_meta("series")]=true
	for car:Node3D in g.vehicle_obstacles:
		var id:int=car.get_meta("series")
		var plate:String=car.get_meta("registration_id")
		registration[plate]=true
		if id<5:continue
		var model:String=g.Fleet.SPECS[id].name
		var paint:MeshInstance3D=car.get_meta("cabin_glass")
		var distant:MeshInstance3D=car.get_node("StreetBody")
		if checks.has(id):
			if paint.mesh!=checks[id]:check(false,"Reuse body mesh on "+plate)
		else:
			checks[id]=paint.mesh
			var dims:=paint.mesh.get_aabb().size*paint.scale
			var other:=distant.mesh.get_aabb().size*distant.scale
			check(dims.distance_to(other)<.075 and dims.x>4.2 and dims.x<5.52 and dims.y>1.32 and dims.y<2.1,model+" matching body shapes "+str(dims))
			check(loop.has(id),model+" on public roads")
			check(car.get_meta("axles").size()==4 and car.has_node("Cockpit"),model+" suspension and passenger cabin")
			g.vehicle_effects.brake_lamps(car,true)
			g.vehicle_effects.reverse_lamps(car,true)
			check(car.get_meta("rear_lens").get_shader_parameter("braking") and car.get_meta("front_lens").get_shader_parameter("reversing"),model+" live lights")
		if car in g.cars and car not in g.island_traffic.fleet:
			var p:=car.position
			var exit:Vector3=g.city.car_exit_point(car,g.vehicle_obstacles,g.people)
			print(model," ",p," at ",exit)
			check(g.city.car_fits(p,car.rotation.y,g.vehicle_obstacles,car,p,g.people) and exit.is_finite(),model+" parked clear with an exit")
			if exit.is_finite():
				# Re-enter a previously borrowed car. Five fresh theft reports
				# in a row bring a patrol into the next parking space.
				car.set_meta("stolen",true)
				g.player.position=exit
				g.interact()
				check(g.current_car==car,model+" enter from sidewalk")
				if g.current_car:
					for i in 90:
						if not g.boarding.active:break
						g._process(1./30.)
					check(not g.boarding.active and not g.player.visible,model+" settled behind the wheel")
					g.keys=[KEY_W]
					for i in 8:g._process(.01666)
					g.keys=[]
					check(float(car.get_meta("speed"))>.1,model+" clears parking spot")
					car.set_meta("speed",0.)
					g.interact()
					g.current_car=null
					g.player.show()
	check(registration.size()==g.vehicle_obstacles.size(),"Distinct registrations for saved paint and stickers")
	check(checks.size()==5,"All five new vehicles represented")
	g.queue_free()
	await process_frame
	await create_timer(.3).timeout
	if not failures:print("PASS fleet")
	quit(failures)
