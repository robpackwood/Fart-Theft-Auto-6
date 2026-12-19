extends RefCounted

# The ends of a storefront are wider than its pavement. Walk a connected
# run of clear sides, pausing to look at a window before turning back.
const SIDES := [Vector3.FORWARD,Vector3.RIGHT,Vector3.BACK,Vector3.LEFT]
const HALF := 5.53
const BLOCK := 23.0
var baked: Dictionary = {}
var taken: Dictionary = {}

class Walk:
	var points: PackedVector3Array
	var next := 1
	var sign_dir := 1
	var waiting := 0.0
	var blocked := 0.0
	var speed := 1.1
	var crossing := false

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
		p.set_meta("street_walk",walk)
		var toward := walk.points[walk.next]-p.position
		p.rotation.y = atan2(-toward.x,-toward.z)
