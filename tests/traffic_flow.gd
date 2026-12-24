extends SceneTree

const Driver := preload("res://tests/test_driver.gd")
var failed := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, what: String) -> void:
	if ok:
		print("OK ",what)
	else:
		failed += 1
		push_error(what)

func roadshow() -> void:
	var g := Driver.new()
	root.add_child(g)
	g.set_process(false)
	var fleet := g.traffic.duplicate()
	var circuits := g.traffic_routes.duplicate(true)
	g._start_tour()
	var traffic := g.island_traffic.through
	var drivers := traffic.detours.keys()
	var last := PackedVector3Array()
	var travel := PackedFloat32Array()
	for car: Node3D in fleet:
		last.append(car.position)
		travel.append(0.0)
	var clear := true
	var steady := true
	var restored := true
	for frame in 15*220:
		if frame == 15*16:
			g.mission = 2
			g.wedding.tour.start(2)
		if frame == 15*90:
			g.wedding.retire()
			g.mission = 10
		g._process(1./15.)
		for slot: int in drivers:
			var car: Node3D = fleet[slot]
			var gap := last[slot].distance_to(car.position)
			steady = steady and car.visible and gap<2.5
			last[slot] = car.position
			if frame>=15*90:
				continue
			if frame>15*45:
				travel[slot] += gap
			var at := car.position
			var stage: Vector3 = g.wedding.tour.show_art.stage.position
			if absf(at.x)<6.0 and (absf(at.z-stage.z)<5.0 or (frame>45 and at.z > -101.0 and at.z < 9.0)):
				if clear:print("Blocked stage route ",slot," ",at," frame ",frame)
				clear = false
		if frame>=15*90 and traffic.detours.is_empty():
			break
		if frame%300==299:await process_frame
	var moving := true
	for slot: int in drivers:
		if travel[slot]<60.0:
			print("Slow detour ",slot," ",travel[slot]," m at ",last[slot])
			moving = false
		restored = restored and g.traffic_routes[slot]==circuits[slot]
	check(drivers.size()>=10 and clear,"Tour drivers clear both microphones, gate crossings and the walk from parking")
	check(moving and steady and fleet==g.traffic,"The bypass keeps the same cars moving without visible jumps")
	check(traffic.detours.is_empty() and restored,"Drivers return to their normal circuits after the show")
	g.wedding.begin_tour()
	var seamless := true
	for slot: int in drivers:
		seamless = seamless and fleet[slot].position.is_equal_approx(last[slot])
	check(seamless,"Starting a tour on a live street never moves existing drivers")
	g.sound.suspend()
	g.queue_free()
	await process_frame

func crossing_checks(g: Node3D) -> void:
	var car: Node3D = g.player_car
	var start := Vector3(-5.54,0.,4.15)
	var end := Vector3(5.54,0.,4.15)
	var crossing := preload("res://scripts/footpaths.gd").Crosswalk.new()
	var subject: Node3D = g.people[4]
	var walk := preload("res://scripts/footpaths.gd").Walk.new()
	walk.points = PackedVector3Array([start, end])
	walk.zebra = crossing
	crossing.east_west = true
	var original: Transform3D = car.transform
	var time: float = g.city.signals.time
	var old_pos := subject.transform
	subject.position = start
	g.current_car = car
	var vehicles: Array[Node3D] = [car]
	car.position = Vector3(1.55,0.,34.15)
	car.rotation = Vector3.ZERO
	g.cars_grid.begin(vehicles)
	car.set_meta("speed",25.)
	check(not crossing._room(g,start,end),"Spot a red-light runner 30 metres from the crossing")
	car.set_meta("speed",-25.)
	check(crossing._room(g,start,end),"Allow a car travelling away from the crossing")
	car.set_meta("speed",.0)
	car.position = start.lerp(end,.5)
	g.cars_grid.begin(vehicles)
	check(not crossing._room(g,start,end),"Wait for a vehicle parked on the stripes")
	car.position = Vector3(1.55,0.,18.6)
	g.cars_grid.begin(vehicles)
	g.city.signals.time = 12.
	for frame in 40:walk.step(subject,.025)
	check(not walk.crossing and subject.get_meta("portrait").listener.checking(),"Look both ways while waiting at red")
	g.city.signals.time = 6.
	walk.step(subject,.025)
	check(not walk.crossing,"Do not start on the final half second of WALK")
	g.city.signals.time = .3
	walk.step(subject,.025)
	check(walk.crossing,"Take the next safe gap on a fresh green")
	g.city.signals.time = time
	car.transform = original
	g.current_car = null
	subject.transform = old_pos
	g.cars_grid.begin(g.vehicle_obstacles)

func run() -> void:
	if not Driver.isolated_profile():
		quit(1)
		return
	var g := Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	var pool := g.island_traffic
	var original := g.traffic.duplicate()
	var registration := {}
	var legal := true
	for car: Node3D in g.vehicle_obstacles:
		registration[car.get_meta("registration_id")] = true
		if car.visible and car in original:
			legal = legal and g.city.car_fits(car.position,car.rotation.y,g.vehicle_obstacles,car,car.position,g.people)
	check(legal and g.traffic.size()==37 and pool.fleet.size()==46, "All 37 moving cars start clear of other vehicles, pedestrians and buildings")
	check(registration.size()==g.vehicle_obstacles.size() and g.cars[-1].get_meta("registration_id")=="GC-044","No duplicate plates or changed saved car IDs")
	var paths := true
	for i in 70:
		var p: Node3D = g.people[i]
		var path: RefCounted = p.get_meta("street_walk",null)
		paths = paths and path != null and path.points.size()>=2 and g.city.clear_at(p.position,0.35)
	check(paths,"Main pedestrian routes start on clear ground")
	crossing_checks(g)
	var passed: Array[float] = []
	var before := PackedVector3Array()
	var samples := 0
	var crossed := true
	var trips := {}
	var walking := {}
	var longest := .0
	var complete := 0
	var legal_starts := true
	var forward := 0
	for car: Node3D in original:
		passed.append(0.0)
		before.append(car.position)
	# A stationary human in the opening shot used to hold up a whole
	# queue. Run long enough to observe multiple signal cycles per driver.
	for frame in 15*130:
		g._process(1.0/15.)
		# Track every committed crossing, including the first and last
		# step. Nobody may enter against a red or idle in a traffic lane.
		for i in range(4,64):
			var path: RefCounted = g.people[i].get_meta("street_walk")
			if not path.zebra:continue
			var w: RefCounted = path.zebra
			if path.crossing and not walking.has(i):
				var phase:float = g.city.signals._axis_time(g.city.signals._phase(w.tile),w.east_west)
				legal_starts = legal_starts and phase < 1.31
				walking[i] = frame
				trips[w.tile] = true
			elif not path.crossing and walking.has(i):
				complete += 1
				longest = maxf(longest,(frame-int(walking[i]))/15.)
				walking.erase(i)
		if frame % 15 == 14:
			for i in original.size():
				var car: Node3D = original[i]
				var travel := car.position.distance_to(before[i])
				if frame >= 15*45:
					passed[i] += travel
				before[i] = car.position
				if travel > 0.5 and car.position.distance_to(g.player.position)<65.0:
					samples += 1
					if absf(car.position.x)<4.0 and car.position.z<-5.0:
						forward += 1
			if frame>15*10:
				for i in 70:
					var at: Vector3 = g.people[i].position
					if minf(absf(at.x-snappedf(at.x,23.)),absf(at.z-snappedf(at.z,23.)))<3.4:
						var path: RefCounted = g.people[i].get_meta("street_walk")
						if not walking.has(i) or not path.crossing or not path.on_zebra():
							print("Off route ", i, " at ", at)
							crossed = false
						else:
							var a:Vector3 = path.points[path.zebra.near_index]
							var b:Vector3 = path.points[path.zebra.near_index+1]
							crossed = crossed and Geometry3D.get_closest_point_to_segment(at,a,b).distance_to(at)<.675
		if frame % 300 == 299:
			await process_frame
	print("Average traffic within 65 m ",samples/130.0,"  down the avenue ",forward/130.0,"  slowest driver travelled ",passed.min())
	for i in passed.size():
		if passed[i]<96.:
			var car:Node3D=original[i]
			print("Low travel ",i," ",car.get_meta("registration_id")," ",passed[i]," m at ",car.position," target ",g.traffic_routes[i][g.traffic_stops[i]])
			for other:Node3D in g.vehicle_obstacles:
				if other!=car and other.visible and car.position.distance_squared_to(other.position)<9.*9.:
					print("    ",other.get_meta("registration_id")," ",other.position)
	print("Crossings at ",trips.keys()," completed ",complete," longest ",longest)
	check(crossed, "Travel lanes stay clear except for active zebra crossings")
	check(legal_starts and trips.size()>=4 and complete>=8 and longest<8., "Wait for WALK and clear both lanes before the opposing signal")
	check(samples>130*6 and forward>130, "Moving traffic remains visible along the main avenue")
	check(passed.min() > 96.0, "Every AI driver continues through the final 85 seconds")
	check(original==g.traffic and g.vehicle_obstacles.size()==registration.size(), "City circuits never allocate new traffic")
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await roadshow()
	await create_timer(0.25).timeout
	if not failed:
		print("PASS traffic_flow")
	quit(failed)
