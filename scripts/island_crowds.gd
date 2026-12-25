extends Node

# People outside the old centre use the same collision, traffic, reactions,
# score and banter as the downtown cast. Only registered walkers participate
# in the simulation. Reuse their skeletons and shared portrait meshes.
const Island := preload("res://scripts/island.gd")
const Park := preload("res://scripts/riverside_park.gd")
const StreetOutfit:=preload("res://scripts/street_outfit.gd")
const Distant:=preload("res://scripts/far_walker.gd")
var distant:=Distant.new()
const LIMIT := 36
const LOCAL := 12
const GUARD := 109.
const MIN_KEEP := 137.
const KEEP := 192.
const FIRST_ID := 408
const STREET := ["a34b37", "427783", "b68441", "893f58", "727b4c", "435d88", "7a598d", "52636a", "b05845", "47826b"]
const BEACH := ["008e97", "e36950", "d9a330", "e589a0", "499d9c", "3b7cb3", "9769ad", "318776", "d75536", "5097b7"]
var _game: Node3D
var _active: Array[Node3D] = []
var _resting: Array[Node3D] = []
var _random := RandomNumberGenerator.new()
var _previous := Vector2.INF
var _elapsed := 0.0
var _born := 0

# Match the animation envelope and the guard band for assigning a rig.
# DownTheBlock becomes the common visibility parent once all parts are ready.
static func set_distance(part:GeometryInstance3D,forward:bool)->void:
	if part.visibility_range_end!=0. and part.visibility_range_end<=48.:return
	part.visibility_range_end=Distant.SWITCH
	part.visibility_range_end_margin=5. if forward else 0.
	if forward:part.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF

func setup(game: Node3D) -> void:
	_game = game
	_random.seed = 81839
	name = "IslandCrowds"
	# Build and bind rigs with the rest of the cast, before control passes
	# to the player. An inactive rig doesn't participate in AI or physics.
	for i in LIMIT:
		var person:Node3D=game.make_person(Vector3.ZERO,Color(STREET[i%STREET.size()]),FIRST_ID+i,true)
		game.art.residents.prepare_swimwear(person)
		person.name="IslandWalker%d"%i
		for mesh:GeometryInstance3D in person.find_children("*","GeometryInstance3D",true,false):
			set_distance(mesh,game.city.forward_lighting.active)
		distant.install(person,game.city.forward_lighting.active)
		_born+=1
		_park(person)
	_resting.reverse()

func _process(delta: float) -> void:
	if not _game.running or _game.paused or _game.photo_mode.active or _game.destination_map.visible:
		return
	if _game.game_interface.choice_overlay.visible or _game.dash.active or _game.wedding.ui.completed:
		return
	var target: Vector3 = _game.current_car.position if _game.current_car else _game.player.position
	var focus := Vector2(target.x, target.z)
	var central := maxf(absf(focus.x), absf(focus.y))
	if central < 32.0 and _active.is_empty():
		return
	_elapsed += delta
	var travel := focus.distance_squared_to(_previous)
	if _elapsed < 0.17 and travel < 4.0:
		return
	var arrival := travel > 58.0 * 58.0
	_previous = focus
	_elapsed = 0.0
	var eye:Vector3=_game.camera.position
	var motion:Vector3=_game.island_traffic.velocity
	var speed:=motion.length()
	var front:Vector3=-_game.camera.global_basis.z
	var look:=Vector2(front.x,front.z).normalized()
	if speed>2.:
		var projected:Vector3=_game.island_traffic.ahead
		if projected.length_squared()>1.:
			look=Vector2(projected.x,projected.z).normalized()
	var projection:=focus+look*lerpf(18.,77.,smoothstep(1.8,38.,speed))
	var local:=0
	var staged:=0
	var nearby:=0
	var release:=-1
	var farthest:=0.
	# Keep each identity, outfit, route, heading and reactions intact through
	# a U-turn. Only evict a distant walker early if all rigs are occupied.
	for i in range(_active.size()-1, -1, -1):
		var walker := _active[i]
		var distance:=walker.position.distance_squared_to(target)
		if distance<79.*79.:local+=1
		if distance<128.*128.:nearby+=1
		var here:=Vector2(walker.position.x,walker.position.z)
		if here.distance_squared_to(projection)<64.*64.:staged+=1
		if distance<MIN_KEEP*MIN_KEEP or walker.position.distance_squared_to(eye)<GUARD*GUARD:continue
		if walker==_game.boxing.rival or walker==_game.boxing.challenger:continue
		if distance > KEEP*KEEP:
			_park(walker)
			_active.remove_at(i)
			if release>i:release-=1
		elif distance>farthest and not _game.injuries.is_active(walker) and not _game.panic.is_active(walker):
			release=i
			farthest=distance
	if central<33. or (_resting.is_empty() and release<0):
		return
	# Count people in the direction of travel separately from the live
	# buffer behind us so an out-and-back drive doesn't empty the next block.
	if speed<4. and (local>=LOCAL or nearby>=18):return
	if speed>=4. and (staged>=10 or (nearby>=24 and staged>=6)):return
	var cone:=lerpf(1.72,.52,smoothstep(3.,40.,speed))
	var trials:=16 if arrival else 9
	for attempt in trials:
		var advance:=not arrival and attempt<trials-3
		var direction:=look.rotated(_random.randf_range(-cone,cone) if advance else _random.randf_range(-PI,PI))
		var radius:=_random.randf_range(101.,121.) if advance else _random.randf_range(13.,77.)
		if speed<4. and attempt<4 and not arrival:
			direction=-look.rotated(_random.randf_range(-1.26,1.26))
			radius=_random.randf_range(42.,74.)
		var seed_at:=focus+direction*radius
		var beach := Island.inland(seed_at) < 35.0
		var route := _coast(seed_at) if beach else _block(seed_at)
		if route.is_empty(): continue
		var start := route[0].lerp(route[1], _random.randf_range(0.08,0.92))
		var distance := start.distance_squared_to(target)
		if distance < 9.*9. or distance > 124.*124.:continue
		if not arrival and start.distance_squared_to(eye)<GUARD*GUARD:
			var offset:=start-eye
			offset.y=0.
			if offset.normalized().dot(front)>-.18 or distance<26.*26.:continue
		if speed>=4. and (local>=LOCAL or nearby>=19) and (Vector2(start.x,start.z)-focus).dot(look)<49.:continue
		if not _spaced(start):continue
		if _resting.is_empty():
			_park(_active[release])
			_active.remove_at(release)
		_place(route, start, beach)
		if not arrival or _active.size()>=LIMIT or _resting.is_empty() or _active.size()>=LOCAL:
			return

func _spaced(start: Vector3) -> bool:
	for other in _active:
		if other.position.distance_squared_to(start) < 4.2 * 4.2:
			return false
	for car: Node3D in _game.vehicle_obstacles:
		if car.position.distance_squared_to(start) < 3.5 * 3.5:
			return false
	return true

func _walkable(p: Vector2, beach: bool) -> bool:
	if maxf(absf(p.x), absf(p.y)) < 121.0:
		return false
	var depth := Island.inland(p)
	if (beach and (depth < 6.0 or depth > 31.0)) or (not beach and depth < 45.2):
		return false
	return _game.city.clear_at(Vector3(p.x, 0.0, p.y), 0.55)

# Map each trial to a sidewalk, clipping the ends at both ordinary
# intersections and the two central through roads.
func _block(p: Vector2) -> PackedVector3Array:
	var block := (p / Island.BLOCK).round() * Island.BLOCK
	var offset := p - block
	var along_x := _random.randf() < 0.5
	var across := Vector2.DOWN if along_x else Vector2.RIGHT
	var along := Vector2.RIGHT if along_x else Vector2.DOWN
	if block == Park.GARDEN and offset.length_squared() < 16.0*16.0:
		# Cross at the pavilion or follow the circular promenade. Both
		# directions share the same path as the player, inside the seats.
		if absf(offset.dot(across)) < 4.0:
			var span := 16.5 if along_x else 14.25
			return _segment(block+across*_random.randf_range(-0.19,0.19),along,span,span,false)
		var route := PackedVector3Array()
		var turn := TAU/24.0 * (-1.0 if along_x else 1.0)
		var radius := Park.LOOP + _random.randf_range(-0.31,0.31)
		for i in 24:
			var point := block + Vector2.from_angle(offset.angle()+i*turn)*radius
			route.append(Vector3(point.x,0,point.y))
		return route
	var sign_side := signf(offset.dot(across))
	var road := block.dot(across) + sign_side * 23.0
	if block.dot(across) == 0.0 and absf(offset.dot(across)) < 11.5:
		road = 0.0
		sign_side *= -1.0
	var width := _random.randf_range(4.86, 5.22)
	var center := block.dot(along)
	var low := center - 17.7
	var high := center + 17.7
	# The right-turn pockets replace most of the old kerb. Let walkers
	# follow the widened sidewalk and keep the car park drive aisle open.
	if Park.owns(Vector2i(block / Island.BLOCK)):
		if along_x:
			width += 2.66
		else:
			low += 2.56
			high -= 2.56
			if block.x == Park.LOT.x:
				if p.y > center: low = center + Park.AISLE + 0.7
				else: high = center - Park.AISLE - 0.7
	if center == 0.0:
		if offset.dot(along) > 0.0:
			low = 5.3
		else:
			high = -5.3
	var middle := clampf(p.dot(along), low, high)
	var at := across * (road - sign_side * width) + along * middle
	return _segment(at, along, middle - low, high - middle, false)

# Follow a local tangent to the shoreline. Unlike a radial offset this also
# works on the deep bends of the western bays.
func _coast(p: Vector2) -> PackedVector3Array:
	var gradient := Vector2(Island.inland(p+Vector2.RIGHT)-Island.inland(p+Vector2.LEFT),
		Island.inland(p+Vector2.DOWN)-Island.inland(p+Vector2.UP)) * 0.5
	if gradient.length_squared() < 0.03:
		return PackedVector3Array()
	var depth := _random.randf_range(8.0, 29.0)
	var at := p + gradient * (depth-Island.inland(p)) / gradient.length_squared()
	return _segment(at, gradient.normalized().orthogonal(), 16.0, 16.0, true)

func _segment(at: Vector2, axis: Vector2, back: float, ahead: float, beach: bool) -> PackedVector3Array:
	var path := PackedVector3Array()
	if not _walkable(at, beach):
		return path
	for side: float in [-1.0, 1.0]:
		var point := at
		var span := back if side < 0.0 else ahead
		for i in floori(span/0.75):
			var next := point + axis * (side * 0.75)
			if not _walkable(next, beach):
				break
			point = next
		path.append(Vector3(point.x, 0.0, point.y))
	if path[0].distance_squared_to(path[1]) < 8.0 * 8.0:
		return PackedVector3Array()
	if _random.randf() < 0.5:
		path.reverse()
	return path

func _place(route: PackedVector3Array, start: Vector3, beach: bool) -> void:
	if _resting.is_empty():return
	var person:Node3D=_resting.pop_back()
	_game.people.append(person)
	person.process_mode=Node.PROCESS_MODE_INHERIT
	person.show()
	person.set_meta("garden_corner", 1)
	person.remove_meta("garden_talk_until")
	person.remove_meta("garden_pause_until")
	person.set_meta("island_route", route)
	person.set_meta("deferred_move", 0.0)
	person.set_meta("flee", 0.0)
	person.set_meta("walk_velocity", Vector3.ZERO)
	person.position = start
	var heading := start.direction_to(route[1])
	person.rotation = Vector3(0.0, atan2(-heading.x, -heading.z), 0.0)
	var jacket: ShaderMaterial = person.get_meta("clothing")
	var index := posmod(int(person.get_meta("index")) - FIRST_ID + Island.district(Vector2(start.x,start.z)), STREET.size())
	_game.art.residents.seaside(person,beach)
	var outfit:StreetOutfit=person.get_meta("street_outfit")
	jacket.set_shader_parameter("jacket", Color(BEACH[index]) if beach else outfit.cloth(Color(STREET[index])))
	Distant.dress(person,beach)
	var animation: AnimationPlayer = person.get_meta("animation")
	animation.active = true
	_game.art.animate(person, 0.42)
	animation.seek(_random.randf() * animation.current_animation_length, true)
	_active.append(person)

func _park(person: Node3D) -> void:
	_game.clear_reaction(person)
	_game.panic.reset(person)
	_game.injuries.reset(person)
	_game.people.erase(person)
	if person.has_meta("reaction"):
		_game.art.residents.pose_reaction(person, 3.0)
	var carry:Node=person.get_meta("shoulder_transfer").carry
	if carry:carry.rest()
	person.hide()
	person.process_mode = Node.PROCESS_MODE_DISABLED
	_resting.append(person)
