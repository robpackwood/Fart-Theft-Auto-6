extends Node

# Reuse the city's driving AI and collision list. Each outer block owns
# the four lanes immediately to its right, with a parking strip beyond them.
# A fixed fleet moves between blocks outside the render range. The next
# set of parcels follows measured travel, independent of camera orbit.
const Island := preload("res://scripts/island.gd")
const Park := preload("res://scripts/riverside_park.gd")
const Through := preload("res://scripts/through_traffic.gd")
const LOCAL := 7
const MOVING := LOCAL + Through.SIZE
const ORIGINAL_PARKING := 9
const EXTRA_MODELS:=[6,2,3,1,9,7,0,8,4,5,2,0,8,9]
const EXTRA_PAINT:=["252b33","36796c","b8bcbd","dfa24d","e5dccc","812f27","8d90a5","316777","4b6489","8c8768","bd5339","294659","ebeae6","505537"]
const PARKED := ORIGINAL_PARKING+14
var parking_slots:=ORIGINAL_PARKING
const LANE := 1.61
const CURB := 4.17
const PALETTE := ["126876","f5db9b","a83730","414150","bfc6b9","5997ab","df9248","32664e"]
const CORNERS := [Vector3(-1,0,-1),Vector3(1,0,-1),Vector3(1,0,1),Vector3(-1,0,1)]
const OUT_OF_SIGHT:=186.
const MOVING_KEEP:=151.
const CURB_KEEP:=193.
const BORROWED_KEEP:=280.
const RECENT_KEEP:=226.
const REAR_GUARD:=127.
const Coast := preload("res://scripts/coast_lanes.gd")
var coast := Coast.new()
var through := Through.new()
var moving_slots := LOCAL
var game: Node3D
var start := 0
var fleet: Array[Node3D] = []
var homes := PackedVector3Array()
var last := Vector3.ZERO
var previous:=Vector3.ZERO
var velocity:=Vector3.ZERO
var ahead:=Vector3.ZERO
var near_blocks:Array[Vector3]=[]
var grid:Dictionary={}
var cursor:=0
var pending:=0
var plan:=Vector3.ZERO

func setup(world: Node3D) -> void:
	game = world
	start = game.traffic.size()
	name = "IslandTraffic"
	game.add_child(self)
	for x in range(-Island.REACH,Island.REACH+1):
		for z in range(-Island.REACH,Island.REACH+1):
			# Exclude the core and the two through roads bisecting a block.
			if x == 0 or z == 0 or maxi(absi(x),absi(z)) < 3:
				continue
			var mid := Vector3(x,0,z)*Island.BLOCK
			if _has_roads(mid):
				grid[Vector2i(x,z)]=mid
	coast.build()
	_fill(Vector3.ZERO,Vector3.ZERO,true)
	_riverside()

func add_through_routes() -> void:
	through.build(self,LOCAL)
	moving_slots = MOVING

	# Allocate additional parking after all legacy vehicles received their
	# registration numbers. Keep the coupe last in the garage carousel.
	var last_car:Node3D=game.cars.back()
	parking_slots=PARKED
	cursor=fleet.size()
	pending=MOVING+PARKED-cursor
	_dispatch(Vector3.ZERO,true)
	game.cars.erase(last_car)
	game.cars.append(last_car)
	assert(fleet.size()==MOVING+PARKED)

# Permanent public parking stays usable even when the island vehicle pool
# migrates. These are ordinary parked vehicles, so a player can borrow one.
func _riverside() -> void:
	for index: int in [1, 5, 10, 12, 15]:
		var paint: Color = game.CORAL if index == 12 else Color(PALETTE[index%PALETTE.size()])
		var type_id:int={1:2,5:3,10:1,12:0,15:4}[index]
		if type_id:paint=Color(game.Fleet.COLORS[type_id])
		var parked: Node3D = game.make_car(Park.stall(index),paint,false,type_id)
		if index in [5,10,15]:
			parked.rotation.y = PI
	for center: Vector2 in [Park.GARDEN, Park.LOT]:
		var loop := PackedVector3Array()
		for step: Vector3 in CORNERS:
			loop.append(Vector3(center.x,0,center.y)+step*(Island.CELL-LANE))
		var edge := 3 if center == Park.GARDEN else 1
		var car: Node3D = game.make_car(loop[edge].lerp(loop[edge-1],0.84),Color(PALETTE[edge+1]),false,5 if edge==1 else 8)
		car.rotation.y = PI*0.5 if edge == 3 else -PI*0.5
		car.set_meta("riverside_route",true)
		game.cars.pop_back()
		game.traffic.append(car)
		game.traffic_routes.append(loop)
		game.traffic_stops.append(edge)
		game.traffic_speed.append(6.0 + 0.2*edge)

func _has_roads(mid: Vector3) -> bool:
	var center := Vector2(mid.x,mid.z)
	if mid.x == 138.0 and absf(mid.z) != 92.0:
		return false
	# These two blocks already have traffic and no curbside parking.
	if center == Park.GARDEN or center == Park.LOT:
		return false
	if game.city.NORTH_TERRACE_BOUNDS.grow(29.0).has_point(center):
		return false
	# Keep the parking and turning envelopes clear of both the coast
	# highway and beach, even where the shoreline curves between corners.
	for v: Vector3 in CORNERS:
		var corner := Vector2(v.x,v.z)*Island.CELL
		if Island.inland(center+corner) < 52.0 or Island.inland(center+Vector2(corner.x,0)) < 52.0 or Island.inland(center+Vector2(0,corner.y)) < 52.0:
			return false
	return true

func show_detour()->void:
	through.close_avenue(self)

func _process(dt:float)->void:
	if not game.running or not game.camera:return
	if not through.detours.is_empty():through.direct(self)
	var focus:Vector3=game.current_car.position if game.current_car else game.player.position
	focus.y=0.
	var shift:=focus-previous
	previous=focus
	var warp:=shift.length_squared()>65.*65.
	if warp:
		velocity=Vector3.ZERO
	elif dt>.00001:
		velocity=velocity.lerp((shift/dt).limit_length(75.),1.-exp(-dt*8.))
	var direction:=velocity.normalized() if velocity.length()>1. else Vector3.ZERO
	# Follow a bend, while measured velocity still owns the prediction
	# during a slide or in reverse. The range covers two to three city
	# blocks plus the time it takes the pool to service all slots.
	if game.current_car and direction!=Vector3.ZERO:
		var curve:=clampf(float(game.current_car.get_meta("yaw_rate",0.))*.49,-.51,.51)
		direction=direction.rotated(Vector3.UP,curve)
	ahead=direction*minf(208.,48.+velocity.length()*3.35)
	if warp or coast.needs_refresh(dt) or focus.distance_squared_to(last)>14.*14. or (focus+ahead).distance_squared_to(plan)>26.*26.:
		last=focus
		_fill(focus,focus+ahead,warp)
	elif pending>0:
		_dispatch(focus,false)

func _fill(focus:Vector3,target:Vector3,warp:bool)->void:
	coast.plan(focus,velocity,-game.camera.basis.z if game.camera else Vector3.FORWARD)
	plan=target
	near_blocks.clear()
	var tile:=Vector2i(roundi(target.x/Island.BLOCK),roundi(target.z/Island.BLOCK))
	for x in range(tile.x-5,tile.x+6):
		for z in range(tile.y-5,tile.y+6):
			var key:=Vector2i(x,z)
			if grid.has(key):
				var mid:Vector3=grid[key]
				if mid.distance_squared_to(target)<212.*212.:near_blocks.append(mid)
	near_blocks.sort_custom(func(a:Vector3,b:Vector3)->bool:
		return a.distance_squared_to(target)<b.distance_squared_to(target))
	pending=moving_slots+parking_slots
	if warp:cursor=0
	_dispatch(focus,warp)

func _dispatch(focus:Vector3,warp:bool)->void:
	# Stagger relocations over several frames. Keep the cursor across
	# rapid turns so low frame rates can't starve the end of the pool.
	var target:=plan
	var event:Node3D=game.campaign.race
	for attempt in pending if warp else mini(pending,4):
		var index:=cursor
		cursor=(cursor+1)%(moving_slots+parking_slots)
		pending-=1
		var moving := index < moving_slots
		var car: Node3D = null if index >= fleet.size() else fleet[index]
		if car:
			if car.has_meta("burning") or car==game.current_car or car==game.air_miles.fare_car or car==game.fragile_air.delivery_car or game.rollovers.is_active(car):
				continue
			var range_sq:=car.position.distance_squared_to(focus)
			var keep:=MOVING_KEEP if moving else CURB_KEEP
			if car.has_meta("stolen"):keep=BORROWED_KEEP
			elif car.has_meta("crush_zones"):keep=RECENT_KEEP
			if range_sq<keep*keep:continue
			if event.active and event.keep_clear(car.position,64.):continue
			if _on_screen(car.position):
				continue
			if index >= LOCAL and moving:
				var central := maxf(absf(target.x),absf(target.z))
				var radius := 142.0 if car.has_meta("through_route") else 123.0
				if central < radius:
					if not car.has_meta("through_route") or car.has_meta("stolen"):
						through.join(self,index,car,focus,warp)
					continue
			if coast.active and index < Coast.SLOTS:
				_dispatch_coastal(car, focus, index)
				continue
		for mid in near_blocks:
			if car and not car.has_meta("stolen") and mid.distance_squared_to(target)+26.0*26.0 >= homes[index].distance_squared_to(target):
				break
			if event.active and event.detours.has(mid):continue
			var reserved := homes.find(mid)
			if reserved >= 0 and ((reserved<moving_slots) == moving or homes.rfind(mid) != reserved):
				continue
			# Clockwise circulation on the right. Two neighboring blocks
			# share a street but have opposing lanes and distinct parking.
			var edge := posmod(roundi(mid.x/Island.BLOCK)*7+roundi(mid.z/Island.BLOCK)*3+index,4)
			var dir: Vector3 = (CORNERS[(edge+1)%4]-CORNERS[edge])*0.5
			var at := mid+Vector3.UP.cross(dir)*(Island.CELL-(LANE if moving else CURB))
			if not moving and Island.Avenues.distance_to_road(Vector2(at.x,at.z))<7.: continue
			if not warp and (at.distance_squared_to(focus)<REAR_GUARD*REAR_GUARD or _on_screen(at)):
				continue
			if event.active and event.keep_clear(at,57.):continue
			if not _clear(at,dir):
				continue
			if not car:
				var extra:=index-MOVING-ORIGINAL_PARKING
				var paint: Color
				var series:int
				if extra>=0:
					paint=Color(EXTRA_PAINT[extra])
					series=EXTRA_MODELS[extra]
				else:
					paint=game.CORAL if index in [3,11] else Color(PALETTE[index%PALETTE.size()])
					series=[5,9,3,0,7,8,6,4,6,2,5,0,1,9,7,8][index]
				car = game.make_car(at,paint,false,series)
				if extra>=0:game.vehicle_obstacles.append(car)
				fleet.append(car)
				homes.append(mid)
				if moving:
					game.cars.pop_back()
					game.traffic.append(car)
					game.traffic_routes.append(PackedVector3Array())
					game.traffic_stops.append(0)
					game.traffic_speed.append(5.0+float(index%4)*0.72)
			_reuse(car, at, dir)
			if car.has_meta("coast_route") or car.has_meta("through_route"):
				car.remove_meta("coast_route")
				car.remove_meta("through_route")
				game.traffic_speed[start+index] = 5.0+float(index%4)*0.72
			homes[index] = mid
			if moving:
				var loop := PackedVector3Array()
				for step: Vector3 in CORNERS:
					loop.append(mid+step*(Island.CELL-LANE))
				game.traffic_routes[start+index] = loop
				game.traffic_stops[start+index] = (edge+1)%4
			break

func _reuse(car: Node3D, at: Vector3, dir: Vector3) -> void:
	game.vehicle_effects._finish_jolt(car)
	car.remove_meta("wreck_contact")
	if car.has_meta("stolen"):
		game.street_keys.restore_ai(game,car)
	game.bodywork.restore(car)
	game.pushes.reset(car)
	game.vehicle_effects.brake_lamps(car, false)
	game.vehicle_effects.reverse_lamps(car, false)
	game.vehicle_effects.turn_signal(car, 0., false)
	car.remove_meta("tire_sample")
	car.remove_meta("coast_shift")
	car.remove_meta("coast_until")
	car.set_meta("kick_spin", 0.)
	car.set_meta("wake_velocity", Vector3.ZERO)
	car.set_meta("road_speed", 0.)
	car.set_meta("deferred_drive", 0.)
	car.position = at
	car.rotation = Vector3(0.,atan2(-dir.x,-dir.z),0.)
	car.set_meta("collision_kick",Vector3.ZERO)

func _dispatch_coastal(car: Node3D, focus: Vector3, index: int) -> void:
	if car.has_meta("coast_route") and coast.stay(car,focus):
		return
	var lane := coast.lanes[index%2]
	for extra in 5:
		var at := coast.slot_for(index,extra)
		var point := lane[at]
		if point.distance_squared_to(focus)<136.*136. or _on_screen(point):
			continue
		var spaced := true
		for i in Coast.SLOTS:
			if i == index or i >= fleet.size() or not fleet[i].has_meta("coast_route"):
				continue
			if point.distance_squared_to(fleet[i].position) < (43.*43. if i%2==index%2 else 12.*12.):
				spaced = false
				break
		if not spaced:
			continue
		var stop := (at+1)%lane.size()
		var dir := point.direction_to(lane[stop])
		if not _clear(point,dir):
			continue
		var pace := 11.2+0.63*index
		_reuse(car,point,dir)
		car.set_meta("coast_route",true)
		car.set_meta("road_speed",pace)
		car.set_meta("wake_velocity",dir*pace)
		homes[index] = Vector3.INF
		game.traffic_routes[start+index] = lane
		game.traffic_stops[start+index] = stop
		game.traffic_speed[start+index] = pace
		break

func _on_screen(at:Vector3)->bool:
	var eye:Vector3=game.camera.position
	if at.distance_squared_to(eye)>OUT_OF_SIGHT*OUT_OF_SIGHT:return false
	# Pad the full frustum including several frames of camera orbit.
	var ray:=at-eye
	ray.y=0.
	return ray.normalized().dot(-game.camera.basis.z)>-.14

func _clear(at: Vector3, dir: Vector3) -> bool:
	for probe: float in [-1.36,0.0,1.36]:
		if not game.city.clear_at(at+dir*probe,1.34):
			return false
	for car: Node3D in game.vehicle_obstacles:
		if car.visible and car.position.distance_squared_to(at)<5.5*5.5:
			return false
	return true
