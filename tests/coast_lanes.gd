extends SceneTree

const Driver := preload("res://tests/test_driver.gd")
const AudioShutdown := preload("res://tests/audio_shutdown.gd")
const Road := preload("res://scripts/coast_lanes.gd")
const Island := preload("res://scripts/island.gd")
var failures := 0
var empty: Array[Node3D] = []

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1
	else:
		print("OK ",message)

func lap(lane: int, g: Node3D) -> void:
	var route: PackedVector3Array = g.island_traffic.coast.lanes[lane]
	var car: Node3D = g.island_traffic.fleet[1]
	var at := route[0]
	var stop := 1
	var distance := 0.
	var crossed := false
	var samples := 0
	var offset := 0.0
	var blocked := 0
	var depth := 0.0
	var pace := 13.1
	for i in 5100:
		var old := stop
		stop = Road.advance(at,route,stop)
		if old > stop:
			crossed = true
		if crossed and stop >= 1:
			break
		var forward := Road.steer(at,route,stop,pace)
		var closest := Geometry3D.get_closest_point_to_segment(at,route[stop-1],route[stop])
		offset = maxf(offset,at.distance_to(closest))
		depth = maxf(depth,absf(Island.inland(Vector2(at.x,at.z))-Island.BEACH_ROAD))
		var delta := [0.11,0.0833,0.0667,0.126][i%4] as float
		var next := at+forward*pace*delta
		if not g.city.car_fits(next,atan2(-forward.x,-forward.z),empty,car,at):
			if blocked<3:
				print("Obstruction on lane ",lane," near ",at)
			blocked += 1
		samples += 1
		distance += next.distance_to(at)
		at = next
	print("Lane ",lane," ",samples," steps, ",roundi(distance)," m, deviation ",offset," m, centreline depth ",depth)
	check(crossed and distance>4000. and offset<0.48 and depth<3.65,"Steering stays within the lane at highway speed")
	check(blocked==0,"Both river mouths and every coastal bend admit a moving vehicle")

func run() -> void:
	if not Driver.isolated_profile():
		quit(1)
		return
	var game := Driver.new()
	root.add_child(game)
	game.set_process(false)
	game._start_island()
	var traffic := game.island_traffic
	var start := game.current_car.position
	var fleet := traffic.fleet.duplicate()
	traffic._process(1./60.)
	var coast := traffic.coast
	check(coast.active and coast.travel==-1,"Starting the island drive looks ahead along the correct coast lane")
	var first := PackedVector3Array()
	var prepared := 0
	for i in Road.SLOTS:
		var vehicle: Node3D = fleet[i]
		first.append(vehicle.position)
		if vehicle.has_meta("coast_route") and vehicle.position.distance_to(start)>135. and not traffic._on_screen(vehicle.position):
			prepared += 1
	check(prepared==Road.SLOTS,"Highway vehicles join outside the camera and clear of the starting grid")
	check(traffic.fleet==fleet and fleet.size()==traffic.MOVING+traffic.PARKED,"Additional routes require no additional cars")
	for i in 80:
		var delta := 1./30.
		game.terrain.begin_step()
		game._update_traffic(delta)
	var progress := true
	for i in Road.SLOTS:
		var vehicle: Node3D = fleet[i]
		if vehicle.position.distance_to(first[i])<20.0 or vehicle.get_meta("road_speed",0.)<8.:
			progress = false
	check(progress,"Live city AI advances on both sides without braking at sample points")
	var separation := INF
	for i in Road.SAMPLE_COUNT:
		separation = minf(separation,coast.lanes[0][i].distance_to(coast.lanes[1][-i]))
	check(separation>3.4, "Oncoming lanes retain lateral clearance on tight curves")
	lap(0,game)
	lap(1,game)
	var car := game.current_car
	car.position = Vector3(-212,0,-69)
	game.player.position = car.position
	game.camera.position = car.position+Vector3.BACK*5.
	traffic._process(1./60.)
	var grid := not coast.active
	for i in Road.SLOTS:
		var unit: Node3D = fleet[i]
		grid = grid and not unit.has_meta("coast_route") and traffic.homes[i].is_finite()
		grid = grid and game.traffic_routes[traffic.start+i].size()==4 and game.traffic_speed[traffic.start+i]<8.
	check(grid and traffic.fleet==fleet,"All reused drivers recover ordinary block routes and speeds inland")
	await AudioShutdown.finish(self,game)
	if not failures:
		print("PASS coast_lanes")
	quit(failures)
