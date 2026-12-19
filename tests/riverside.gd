extends RefCounted

const Park := preload("res://scripts/riverside_park.gd")

static func exercise(game: Node3D, check: Callable) -> void:
	var city: Node3D = game.city
	var park := Vector3(Park.GARDEN.x,0,Park.GARDEN.y)
	var open := true
	for i in 192:
		var at := park + Vector3.RIGHT.rotated(Vector3.UP,TAU*i/192.0)*Park.LOOP
		if not city.clear_at(at,0.42): open = false
	for i in range(-72,73):
		for arm: Vector3 in [Vector3.RIGHT,Vector3.BACK]:
			if not city.clear_at(park + arm*0.25*i,0.42): open = false
	check.call(open and not city.clear_at(park+Vector3(5.06,0,-5.06),0.42),
		"Both paths and the full park loop are walkable around a solid fountain")
	var walk: PackedVector3Array = game.island_crowds._block(Park.GARDEN+Vector2(7,7))
	var valid := walk.size() > 2
	for i in walk.size():
		for t: float in [0.0,0.25,0.5,0.75]:
			if not city.clear_at(walk[i].lerp(walk[i-1],t),0.55): valid = false
	check.call(valid,"Island walkers follow the circular path without clipping furniture")

	var parked: Array[Node3D] = []
	for car: Node3D in game.cars:
		if car.position.distance_squared_to(Vector3(230,0,46)) < 15.0*15.0:
			parked.append(car)
	var clear := 0
	var occupied := 0
	var driver: Node3D = game.cars[0]
	for index in Park.STALLS*2:
		var at := Park.stall(index)
		var existing: Node3D = null
		for car in parked:
			if car.position.distance_squared_to(at) < 0.04: existing = car
		if existing:
			if city.car_exit_point(existing,parked).is_finite(): occupied += 1
			continue
		var fits := true
		var prior := Vector3(at.x,0,46)
		var heading := 0.0 if at.z < 46.0 else PI
		for step in range(1,31):
			var sample := Vector3(at.x,0,lerpf(46.0,at.z,step/30.0))
			if not city.car_fits(sample,heading,parked,driver,prior): fits = false
			prior = sample
		if fits: clear += 1
	check.call(occupied == 5 and clear == 11,
		"Five parked cars have clear doors and all eleven empty bays accept a sedan")
	var drive := true
	for z: float in [44.1,47.9]:
		for x in range(207*4,253*4):
			var at := Vector3(x*0.25,0,z)
			if not city.car_fits(at,PI*0.5,parked,driver,at-Vector3.RIGHT*0.25): drive = false
	check.call(drive and city.foot_surface(Vector3(230,0,46)) == (2 if city.wet else 0),
		"Both entrances connect to the full width of the public parking aisle")

	var fleet: Node = game.get_node("IslandTraffic")
	var loops:bool = fleet.grid.size()>fleet.fleet.size()
	for mid: Vector3 in fleet.grid.values():
		if mid.x == 138.0 and absf(mid.z) != 92.0: loops = false
	check.call(loops,"Traffic never chooses a loop across a river dead end")
	var routes: Array[int] = []
	for i in game.traffic.size():
		if game.traffic[i].has_meta("riverside_route"): routes.append(i)
	var pockets := {}
	var bends := {}
	for step in 540:
		game._update_traffic(1.0/15.0)
		for i in routes:
			var car: Node3D = game.traffic[i]
			var edge: int = game.traffic_stops[i]
			var to: Vector3 = game.traffic_routes[i][edge]
			if edge%2 == 1:
				var distance := absf(to.x-car.position.x)
				var strip := 23.0-absf(car.position.z-46.0)
				if distance < 13.0 and distance > 8.0 and absf(strip-Park.POCKET)<0.24:
					pockets[Vector2i(i,edge)] = true
			elif absf(to.z-car.position.z) < 24.0 and absf(to.x-car.position.x)<0.24:
				bends[Vector2i(i,edge)] = true
		if pockets.size()==4 and bends.size()==4: break
	check.call(pockets.size()==4 and bends.size()==4,
		"Traffic merges into all four turn lanes and captures all four exits")
