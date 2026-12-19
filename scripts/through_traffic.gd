extends RefCounted

# Opposing streams pass the main junction and connect residential streets
# to the offices and the freight yards. Each rectangle is a clockwise loop.
# A driver can take a different block when the player leaves downtown.
const BLOCKS := [
	Vector4(-3,-4,0,1), Vector4(-3,-4,0,1), Vector4(-3,-4,0,1),
	Vector4(0,-4,2,0), Vector4(0,-4,2,0), Vector4(0,-4,2,0),
	Vector4(-4,0,1,3), Vector4(-4,0,1,3),
	Vector4(-2,-1,3,2), Vector4(-2,-1,3,2),
	Vector4(-1,-3,0,1), Vector4(0,-3,1,0),
	Vector4(2,-2,4,3), Vector4(-4,-3,-2,1),
	Vector4(-2,1,1,4), Vector4(1,-4,4,-1)
]
const SIZE := 16
const SERIES := [5,0,9,8,2,6,7,3,0,4,9,1,5,6,7,8]
const PAINT := ["567781","e8c858","413d53","936151","cecbc0","386259","2e3746","adb482","7f4145","86bcc5","6a5368","e5993e","426799","c2b8a5","83858b","b4c8c0"]
const SIDES := [1,1,2,3,3,0,0,2,0,2,3,1,1,2,3,2]
const MIX := [0.675,0.17,0.57,0.875,0.62,0.50,0.696,0.68,0.51,0.67,0.73,0.41,0.47,0.47,0.64,0.40]
const LANE := 1.55

var routes: Array[PackedVector3Array] = []
var start := 0
var detours: Dictionary = {}

func build(pool: Node, first: int) -> void:
	var g: Node3D = pool.game
	start = first
	for id in SIZE:
		var b: Vector4 = BLOCKS[id] * 23.0
		var path := PackedVector3Array([
			Vector3(b.x+LANE,0,b.y+LANE),Vector3(b.z-LANE,0,b.y+LANE),
			Vector3(b.z-LANE,0,b.w-LANE),Vector3(b.x+LANE,0,b.w-LANE)])
		# Leave extra room by the median in front of the opening crosswalk.
		if b.z == 0.0:
			path[1].x = -2.06
			path[2].x = -2.06
		routes.append(path)
		# Register after the original fleet to preserve plates and garage saves.
		var car: Node3D = g.make_car(path[0],Color(PAINT[id]),false,SERIES[id])
		g.cars.pop_back()
		var index := start + id
		var slot: int = pool.start + index
		pool.fleet.insert(index,car)
		pool.homes.insert(index,Vector3.INF)
		g.traffic.insert(slot,car)
		g.traffic_routes.insert(slot,path)
		g.traffic_stops.insert(slot,1)
		g.traffic_speed.insert(slot,6.0)
		if not join(pool,index,car,Vector3.ZERO,true):
			push_error("No opening in the central traffic lanes for car %d" % id)
		g.vehicle_obstacles.append(car)

func join(pool: Node, index: int, car: Node3D, focus: Vector3, initial: bool) -> bool:
	var g: Node3D = pool.game
	var id := index-start
	var slot: int = pool.start+index
	var route := routes[id]
	if detours.has(slot) and g.wedding.active and g.wedding.tour_active:
		route = detours[slot].loop
	for k in 16:
		var edge := (int(SIDES[id]) + k / 4) % 4
		var next := (edge+1)%4
		var dir := route[edge].direction_to(route[next])
		var at := route[edge].lerp(route[next],fposmod(float(MIX[id])+float(k%4)*0.25,1.0))
		if minf(at.distance_to(route[edge]),at.distance_to(route[next])) < 7.0:
			continue
		if not initial and (at.distance_squared_to(focus)<pool.REAR_GUARD*pool.REAR_GUARD or pool._on_screen(at)):
			continue
		if not pool._clear(at,dir):
			continue
		if not g.city.car_fits(at,atan2(-dir.x,-dir.z),g.vehicle_obstacles,car,at,g.people):
			continue
		var speed := 6.1 + 0.48 * float(posmod(id*7,6))
		pool._reuse(car,at,dir)
		car.set_meta("through_route",true)
		car.set_meta("road_speed",speed)
		car.set_meta("wake_velocity",dir*speed)
		pool.homes[index] = Vector3.INF
		g.traffic_routes[slot] = route
		g.traffic_stops[slot] = next
		g.traffic_speed[slot] = speed
		return true
	return false

# Close the four blocks between the two live microphones, including the
# approaches to all three gates. Circulate on the neighbouring blocks so
# the same drivers can rejoin their old circuit on a shared stretch of road.
func close_avenue(pool: Node) -> void:
	if not detours.is_empty():
		return
	var g: Node3D = pool.game
	var first: int = pool.start + start
	for slot: int in g.traffic.size():
		var through := slot >= first and slot < first + SIZE
		if slot >= pool.start and not through:
			continue
		var normal: PackedVector3Array = routes[slot-first] if through else g.traffic_routes[slot]
		if normal[0].x > 8.0 or normal[1].x < -8.0 or normal[0].z > 9.0 or normal[2].z < -104.0:
			continue
		var stop: int = g.traffic_stops[slot]
		var west := stop == 0 or stop == 3
		if normal[1].x < 8.0 or (normal[0].x < -40.0 and normal[1].x < 40.0):
			west = true
		elif normal[0].x > -8.0 or (normal[1].x > 40.0 and normal[0].x > -40.0):
			west = false
		# Keep every turn clockwise. Shorten wide circuits by one block
		# and shift narrow circuits outward, preserving both cross streets.
		var left := minf(normal[0].x,-46.0+LANE) if west else 23.0+LANE
		var right := -23.0-LANE if west else maxf(normal[1].x,46.0-LANE)
		var loop := normal.duplicate()
		for i in 4:
			loop[i].x = left if i in [0,3] else right
		detours[slot] = {"normal":normal,"loop":loop}
	direct(pool,g.traffic_tick == 0)

func direct(pool: Node, opening := false) -> void:
	var g: Node3D = pool.game
	var live: bool = g.wedding.active and g.wedding.tour_active
	var pending := false
	for slot: int in detours:
		var plan: Dictionary = detours[slot]
		var route: PackedVector3Array = g.traffic_routes[slot]
		if route != plan.normal and route != plan.loop and (not plan.has("turn") or route != plan.turn):
			continue # The island pool reassigned this slot away from downtown.
		var car: Node3D = g.traffic[slot]
		# A restart on a live street can catch drivers partway across.
		# Let them clear the gates during the audition and release the
		# start line once the tour car has passed the first gate.
		var z := car.position.z
		var at_start: bool = absf(z)<17.0 and (g.mission<2 or (g.mission==2 and g.player.position.z > -23.0))
		var at_finish: bool = z > -104.0 and z < -77.0 and g.mission>=2
		var at_gate: bool = g.mission==2 and z < -17.0 and z>=-77.0
		var reserved: bool = live and (at_start or at_finish or at_gate)
		if plan.has("held") and not reserved:
			g.traffic_speed[slot] = plan.held
			plan.erase("held")
		if route == (plan.loop if live else plan.normal):
			continue
		pending = true
		if car == g.current_car or car.has_meta("stolen") or car.has_meta("burning") or g.rollovers.is_active(car):
			continue
		var stop: int = g.traffic_stops[slot]
		var dir := route[(stop+3)%4].direction_to(route[stop])
		var target: PackedVector3Array = plan.loop if live else plan.normal
		var same_lane := route[stop].z == target[stop].z if stop%2 else route[stop].x == target[stop].x
		var crosses_gate := reserved and stop%2 == 1 and car.position.x*target[stop].x < 0.0
		if same_lane and not crosses_gate and (target[stop] == route[stop] or (target[stop]-car.position).dot(dir)>6.0):
			g.traffic_routes[slot] = target
			continue
		if not live or route != plan.normal:
			continue
		# Before the opening shot only, place the through drivers already
		# past their last turn on a clear segment of their new circuit.
		if opening and car.has_meta("through_route") and join(pool,slot-pool.start,car,g.player.position,true):
			continue
		if stop%2 == 0 and absf(car.position.x) < 8.0:
			# A live start can catch a driver on the avenue itself. Take
			# the first reachable side street before joining the bypass.
			var row := ceilf((car.position.z*dir.z+6.0+LANE)/23.0)*23.0-LANE
			var turn := route.duplicate()
			turn[stop].z = row*dir.z
			turn[(stop+1)%4].z = row*dir.z
			if absf(turn[stop].z)>8.0 and row<=route[stop].z*dir.z and turn[stop].z*car.position.z>0.0:
				plan.turn = turn
				g.traffic_routes[slot] = turn
				continue
		# Too late for a turn. Stop short of the crossing, retaining all
		# normal swept collisions and braking. Drivers already past it leave.
		var distance := -car.position.dot(dir)
		if reserved and (stop%2 == 1 or absf(car.position.x)<8.0) and distance>5.0 and distance<16.0 and not plan.has("held"):
			plan.held = g.traffic_speed[slot]
			g.traffic_speed[slot] = 0.0
	if not live and not pending:
		detours.clear()
