extends RefCounted

# The ends of a storefront are wider than its pavement. Walk a connected
# run of clear sides, pausing to look at a window before turning back.
const SIDES := [Vector3.FORWARD,Vector3.RIGHT,Vector3.BACK,Vector3.LEFT]
const HALF := 5.53
const BLOCK := 23.0
var baked: Dictionary = {}
var taken: Dictionary = {}
var crossings: Dictionary = {}

# A crossing is an extension of an existing pavement route. Both curbs
# must be clear and connected to usable footpaths before assigning it.
class Crosswalk:
	var tile: Vector2i
	var east_west: bool
	var near_index: int
	var waiting := .0
	var elapsed := .0
	var pressure := .0

	func _room(g: Node3D, start: Vector3, end: Vector3) -> bool:
		# Include a speeding car up to 1.5 seconds away at 100 km/h.
		# This query only runs for walkers ready to leave the curb.
		var vehicles: Array[Node3D] = g.cars_grid.around(start.lerp(end,.5),42.)
		var dir := start.direction_to(end)
		for car in vehicles:
			if not car.visible or absf(car.position.y-start.y)>2.:continue
			var closest := Geometry3D.get_closest_point_to_segment(car.position,start,end)
			var local := car.to_local(closest)
			if absf(local.x) < g.city.vehicle_half_width(car)+.51 and absf(local.z)<maxf(g.city.vehicle_front_extent(car),g.city.vehicle_rear_extent(car))+.46:
				return false
			# A red-light runner may be clear of the paint right now.
			var velocity := -car.basis.z * float(car.get_meta("speed" if car == g.current_car else "road_speed", .0))
			var approach := velocity.slide(dir)
			if approach.length_squared() < 9.:continue
			var t := (closest-car.position).dot(approach)/approach.length_squared()
			if t > .0 and t < 1.5 and absf((closest-car.position-velocity*t).dot(dir)) < 1.7:
				return false
		return true

	func approach(g: Node3D, p: Node3D, walk: Walk, dt: float) -> Vector3:
		var start := walk.points[walk.next-walk.sign_dir]
		var end := walk.points[walk.next]
		var dir := start.direction_to(end)
		var toward := p.position.direction_to(end)
		var side := Vector3.UP.cross(dir)
		var speed := 1.77 + .17*walk.speed
		if walk.crossing:
			elapsed += dt
			var motion: Vector3 = p.get_meta("walk_velocity",Vector3.ZERO)
			pressure = maxf(.0,pressure + (dt if motion.dot(dir)<.2 else -2.*dt))
			if pressure > 1.1:
				# A newly parked car can cut the route in half. Retreat to
				# the original pavement if still on its side of the road.
				if (p.position-start.lerp(end,.5)).dot(dir)<0.:
					walk.sign_dir *= -1
					walk.next += walk.sign_dir
					toward = p.position.direction_to(start)
				pressure = .0
			var drift := clampf((start-p.position).dot(side)*2.5,-.57,.57)
			return (toward+side*drift).normalized()*speed
		waiting += dt
		var phase: float = g.city.signals._axis_time(g.city.signals._phase(tile),east_west)
		var check := sin(waiting*3.4 + walk.speed*5.)
		p.rotation.y = lerp_angle(p.rotation.y,atan2(-dir.x,-dir.z)+check*.37,1.-exp(-dt*6.))
		if p.has_meta("portrait"):
			var listener = p.get_meta("portrait").listener
			if listener:
				listener.glance(p.position+Vector3.UP*1.41+dir*2.8+side*check*4.42,.17)
		# Leave enough of the green interval for both lanes plus acceleration.
		# A late arrival looks both ways and catches the next WALK.
		if waiting>.57 and phase < 1.3 and _room(g,start,end):
			walk.crossing = true
			waiting = .0
			elapsed = .0
			pressure = .0
			return toward*speed
		if waiting>20.:
			walk.sign_dir *= -1
			walk.next = clampi(walk.next+2*walk.sign_dir,0,walk.points.size()-1)
			waiting = .0
		return Vector3.ZERO

class Walk:
	var points: PackedVector3Array
	var next := 1
	var sign_dir := 1
	var waiting := 0.0
	var blocked := 0.0
	var speed := 1.1
	var crossing := false
	var zebra: Crosswalk

	func on_zebra() -> bool:
		return zebra != null and next == zebra.near_index + int(sign_dir>0)

	func advance() -> void:
		if next == 0 or next == points.size()-1:
			if points[0] == points[-1]:
				next = 0 if sign_dir > 0 else points.size()-1
			else:
				sign_dir = -sign_dir
				waiting = 0.47 + 1.1 * speed
		next += sign_dir

	func step(p: Node3D, dt: float) -> Vector3:
		if waiting > 0.0:
			waiting -= dt
			return Vector3.ZERO
		var toward := points[next] - p.position
		if toward.length_squared() < 0.10:
			crossing = false
			advance()
			toward = points[next] - p.position
			if waiting > 0.0:
				return Vector3.ZERO
		if on_zebra():
			blocked = .0
			return zebra.approach(p.get_parent(),p,self,dt)
		# A vehicle can park on a walk after the paths were baked. Turn
		# round if the next leg stays blocked. Never reverse mid-crossing.
		var last: Vector3 = p.get_meta("walk_velocity",Vector3.ZERO)
		if not crossing and last.dot(toward.normalized()) < 0.18:
			blocked += dt
			if blocked > 1.7:
				blocked = 0.0
				sign_dir = -sign_dir
				next = clampi(next + sign_dir,0,points.size()-1)
				return Vector3.ZERO
		else:
			blocked = 0.0
		return toward.normalized() * speed

func _clear(city: Node3D, a: Vector3, b: Vector3) -> bool:
	var steps := ceili(a.distance_to(b) / 0.32)
	for i in steps+1:
		if not city.clear_at(a.lerp(b,float(i)/steps),0.43):
			return false
	return true

func _build(city: Node3D, tile: Vector2i) -> Array:
	if baked.has(tile):
		return baked[tile]
	var center := Vector3(tile.x+0.5,0,tile.y+0.5) * BLOCK
	var sides := []
	for i in 4:
		var axis: Vector3 = SIDES[i]
		var across: Vector3 = SIDES[(i+1)%4]
		var a := center + (axis-across)*HALF
		var b := center + (axis+across)*HALF
		var strip := PackedVector3Array()
		if _clear(city,a,b):
			strip = PackedVector3Array([a,b])
		else:
			# Try the inside and outside of a bench or sandwich board.
			for offset: float in [-0.42,0.48,0.87]:
				var c := a + axis*offset + across*1.14
				var d := b + axis*offset - across*1.14
				if _clear(city,c,d) and _clear(city,a,c) and _clear(city,d,b):
					strip = PackedVector3Array([a,c,d,b])
					break
		sides.append(strip)
	baked[tile] = sides
	return sides

func _route(city: Node3D, at: Vector3, index: int) -> PackedVector3Array:
	var best := INF
	var result := PackedVector3Array()
	var chosen := Vector3.ZERO
	var home := Vector2i(floori(at.x/BLOCK),floori(at.z/BLOCK))
	for offset: Vector2i in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]:
		var tile := home + offset
		if abs(tile.x + 0.5) > 4.5 or abs(tile.y + 0.5) > 4.5:
			continue
		var sides := _build(city,tile)
		for i in 4:
			var path: PackedVector3Array = sides[i]
			if path.is_empty():
				continue
			path = path.duplicate()
			for j in range(1,4):
				var side: PackedVector3Array = sides[(i+j)%4]
				if side.is_empty():
					break
				path.append_array(side.slice(1))
			var center := path[0].lerp(sides[i][-1],0.5)
			var cost := center.distance_squared_to(at) + 260.0 * float(taken.get(center,0)) - minf(60.0,path.size()*11.0)
			if cost < best:
				best = cost
				result = path
				chosen = center
		if best < 88.0:
			break
	if not result.is_empty():
		taken[chosen] = int(taken.get(chosen,0)) + 1
		if index%2:
			result.reverse()
	return result

func _connect(city: Node3D, walk: Walk, id: int) -> void:
	var a := walk.points[-1]
	var tile := Vector2i(roundi(a.x/BLOCK),roundi(a.z/BLOCK))
	if not city.signals.junctions.has(tile) or crossings.has(tile):return
	var origin := Vector3(tile.x,0,tile.y)*BLOCK
	var corner := a-origin
	for i in 2:
		var east_west := (id+i)%2 == 0
		var across := Vector3.RIGHT if east_west else Vector3.BACK
		var along := Vector3.UP.cross(across)
		var outward := along*signf(corner.dot(along))
		var edge := across*signf(corner.dot(across))*5.54
		# Street-name posts and drain inlets can obstruct the middle of
		# the paint. Try the inner stripes and either far pavement.
		for inset: float in [.0,.25,.39]:
			var mark: Vector3 = origin+outward*(city.CROSSING_OFFSET-inset)
			var start := mark + edge
			var end := mark - edge
			if not _clear(city,a,start) or not _clear(city,start,end):continue
			var b := a-2.*across*corner.dot(across)
			if not _clear(city,end,b):continue
			for exit_dir: Vector3 in [outward,-edge.normalized()]:
				var stop := b+exit_dir*5.38
				if not _clear(city,b,stop):continue
				var extension := Crosswalk.new()
				extension.tile = tile
				extension.east_west = east_west
				extension.near_index = walk.points.size()
				walk.zebra = extension
				walk.points.append_array(PackedVector3Array([start,end,b,stop]))
				crossings[tile] = true
				return

func setup(g: Node3D) -> void:
	for index in 70:
		var p: Node3D = g.people[index]
		var walk := Walk.new()
		walk.speed = 0.91 + float((index*7)%13) * 0.043
		if index < 4:
			# Keep the opening group in earshot. Cross the first zebra,
			# then continue along the kerb instead of pacing in traffic.
			var side := -1.0 if index < 2 else 1.0
			p.position.z = -4.15 + (0.38 if index%2 else -0.38)
			walk.points = PackedVector3Array([Vector3(side*5.86,0,-5.96), Vector3(side*5.86,0,-16.7)])
			walk.next = 0
			walk.sign_dir = -1
			walk.crossing = true
			walk.speed = 0.88 + index * 0.05
		else:
			walk.points = _route(g.city,p.position,index)
			if walk.points.is_empty():
				continue
			var first := 0
			for k in walk.points.size()-1:
				if walk.points[k].distance_squared_to(walk.points[k+1]) > 24.0:
					first = k
					break
			var a := walk.points[first]
			var b := walk.points[first+1]
			walk.next = first+1
			for trial in 11:
				var candidate := a.lerp(b,0.10+0.08*posmod(index*5+trial*4,11))
				var occupied := false
				for previous in index:
					if g.people[previous].position.distance_squared_to(candidate)<0.78:
						occupied = true
						break
				if not occupied and g.city._vehicle_clear(candidate,candidate,0.4,g.vehicle_obstacles,null):
					p.position = candidate
					break
		if index >= 4 and index < 64:_connect(g.city,walk,index)
		p.set_meta("street_walk",walk)
		var toward := walk.points[walk.next]-p.position
		p.rotation.y = atan2(-toward.x,-toward.z)
