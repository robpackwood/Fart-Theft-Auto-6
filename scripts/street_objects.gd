extends RefCounted

# Lightweight objects keep their normal walking/traffic footprint until
# physically struck. Remove the exact registered boxes, including the camera
# boxes, for the entire time a prop is away from its original spot.
const CELL := 8.0
const GRAVITY := 9.81
const MAX_STEP := 1.0/90.0
# Includes the edge of a sector of beach umbrellas at its longest draw range.
const RESET_RANGE := 420.0

class Prop:
	var root: Node3D
	var batch: MultiMesh
	var slot := -1
	var home: Transform3D
	var kind: StringName
	var sound: StringName
	var mass: float
	var release: float
	var half: Vector3
	# Shared vertices and stable face normals of the fitted Blender hull,
	# expressed around the same pivot used by write().
	var contacts := PackedVector3Array()
	var resting_axes := PackedVector3Array()
	var radius := 0.0
	var contact_patch: MeshInstance3D
	var bounds: Rect2
	var shapes: Array = []
	var shadow: Node3D
	var label: Node3D
	var prompt: Dictionary
	var prompt_at := Vector3.INF
	var text: Variant
	var displaced := false
	var velocity := Vector3.ZERO
	var spin := Vector3.ZERO
	var center := Vector3.ZERO
	var orient := Basis.IDENTITY
	var age := 0.0
	var bounces := 0
	var asleep := false

	func write(pose: Transform3D) -> void:
		if batch:
			batch.set_instance_transform(slot,pose)
		else:
			root.global_transform = pose

	func attach(enable: bool) -> void:
		for pair: Array in shapes:
			if enable:
				pair[0].append(pair[1])
			else:
				pair[0].erase(pair[1])
		if shadow:
			shadow.visible = enable
		if contact_patch and enable:
			contact_patch.queue_free()
			contact_patch = null
		if label:
			label.visible = enable
		if prompt_at.is_finite():
			if enable:
				prompt[prompt_at] = text
			else:
				prompt.erase(prompt_at)
		displaced = not enable

var cells := {}
var umbrellas: Dictionary[Vector3,Prop] = {}
var live: Array[Prop] = []

func register(node: Node3D, kind: StringName, material: StringName, mass: float, release: float, dimensions: Vector3) -> Prop:
	var body := Prop.new()
	body.kind = kind
	body.sound = material
	body.mass = mass
	body.release = release
	body.half = dimensions*0.5
	if node:
		body.root = node
		body.home = node.global_transform
		node.set_meta("movable_prop",true)
	return body

func place(body: Prop, bounds: Rect2) -> void:
	body.bounds = bounds
	var key := Vector2i((bounds.get_center()/CELL).floor())
	if not cells.has(key):
		cells[key] = []
	cells[key].append(body)

func beach(city: Node3D, spot: Vector3, yaw: float) -> void:
	var body := register(null,&"parasol",&"fabric",4.8,0.0,Vector3(2.9,2.48,2.9))
	body.home = Transform3D(Basis(Vector3.UP,yaw),spot)
	umbrellas[spot] = body
	city.obstacle(city,spot,Vector2.ONE*0.113,body)
	city.register_camera_prop(city,spot+Vector3.UP,Vector3(0.15,2.07,0.15),body)

func bind_shade(at: Vector3, batch: MultiMesh, slot: int) -> void:
	var body := umbrellas[at]
	body.batch = batch
	body.slot = slot

func link_prompt(body: Prop, table: Dictionary, at: Vector3) -> void:
	body.prompt_at = at
	body.prompt = table
	body.text = table[at]

# Only called on a blocked sweep. Reuse the exact same side probes and
# clearance as City.car_fits. No impulses during AI lookahead or camera tests.
func contact(city, car: Node3D, at: Vector3) -> Prop:
	var center := Vector2(at.x,at.z)
	var lo := Vector2i(((center-Vector2.ONE*5.0)/CELL).floor())
	var hi := Vector2i(((center+Vector2.ONE*5.0)/CELL).floor())
	var axis := Vector2(car.basis.z.x,car.basis.z.z)
	var lateral := Vector2(axis.y,-axis.x) * (float(city.vehicle_half_width(car))-float(city.CAR_RADIUS))
	for x in range(lo.x,hi.x+1):
		for z in range(lo.y,hi.y+1):
			for prop: Prop in cells.get(Vector2i(x,z),[]):
				if prop.displaced or prop.bounds.get_center().distance_squared_to(center)>20.25:
					continue
				var bound := prop.bounds.grow(city.CAR_RADIUS)
				for distance: float in city.CAR_PROBES:
					var p := center + axis*distance
					if bound.has_point(p) or bound.has_point(p+lateral) or bound.has_point(p-lateral):
						return prop
	return null

# A pole first resists at its socket, then the detached object exchanges
# momentum with the bumper. Light canvas barely loads the suspension.
func strike(game, car: Node3D, prop: Prop, incoming: Vector3, bumper:=true) -> float:
	var speed := incoming.length()
	if prop.displaced or speed < maxf(prop.release,0.035):
		return 1.0
	var mass := 1570.0 if car.has_meta("wagon") else 1320.0
	var direction := incoming/speed
	var side := direction.cross(Vector3.UP)
	var arm := clampf((prop.home.origin-car.position).dot(side),-1.0,1.0)
	var energy := sqrt(maxf(0.0,speed*speed-prop.release*prop.release*0.67))
	var impulse := minf(energy*1.15*mass/(mass+prop.mass),17.0)
	var outgoing := maxf(0.0,energy-impulse*prop.mass/mass)
	var point := prop.home.origin+Vector3.UP*minf(0.63,prop.half.y)
	prop.center = prop.home.origin+Vector3.UP*prop.half.y
	prop.orient = prop.home.basis
	prop.velocity = (direction+side*arm*0.62).normalized()*impulse
	var light := clampf(1.0-prop.mass/116.0,0.0,1.0)
	prop.velocity.y = minf(2.1+light*3.8,impulse*(0.24+light*0.28))
	prop.spin = (Vector3.UP.cross(direction)+Vector3.UP*arm*0.55)*minf(10.0,1.9+impulse*0.58)/maxf(0.84,prop.half.y)
	prop.age = 0.0
	prop.bounces = 0
	prop.asleep = false
	prop.attach(false)
	if not prop.contacts.is_empty():
		prop.contact_patch = game.city._prop_shadow(game.city, prop.center, Vector2.ONE)
		prop.contact_patch.hide()
	live.append(prop)
	game.sound.crash(prop.sound,point,speed)
	var force := speed*minf(1.0,sqrt(prop.mass/196.0))
	game.camera_shake = maxf(game.camera_shake,minf(0.18,force*0.011))
	if bumper and force>4.0:
		game.bodywork.hit(car,point,force)
	return clampf(outgoing/speed,0.0,0.9999)

func _support(body: Prop) -> float:
	var down := body.orient.transposed()*Vector3.DOWN
	if body.kind == &"parasol":
		# The thin pole and the circular canopy have different radii.
		var radius := Vector2(down.x,down.z).length()
		return maxf(absf(down.y)*1.24+radius*0.043,down.y*0.73+radius*1.45)
	if not body.contacts.is_empty():
		var reach := 0.0
		for point: Vector3 in body.contacts:
			reach = maxf(reach,down.dot(point))
		return reach
	return down.abs().dot(body.half)

# A casting may bridge the kerb, with separate points touching two
# surfaces. Skip terrain sampling entirely on the flat part of a block.
func _near_kerb(city: Node3D, body: Prop) -> bool:
	var pos:=Vector2(body.center.x,body.center.z).posmod(city.BLOCK)
	var edge:Vector2=(pos-Vector2.ONE*(float(city.BLOCK)*.5)).abs()
	return absf(maxf(edge.x,edge.y)-7.)<body.radius+.14

func _contact_level(city: Node3D, body: Prop, pose: Basis) -> float:
	var level:=-INF
	for point:Vector3 in body.contacts:
		var offset:=pose*point
		if level+offset.y>.17:continue
		level=maxf(level,city.street_floor(body.center+offset)-offset.y)
	return level

func _seat_on_kerb(city: Node3D, body: Prop) -> void:
	# Once per impact, give the object a small final pitch and roll to
	# reach a second contact instead of projecting a flat curb over a road.
	var level:=_contact_level(city,body,body.orient)
	if absf(level-city.street_floor(body.center)-_support(body))<.001:return
	for step:float in [.09,.045,.0225,.01125,.005625,.0028125,.00140625]:
		for axis:Vector3 in [Vector3.RIGHT,Vector3.BACK]:
			var start:=body.orient
			for sign_dir:float in [-1.,1.]:
				var trial:=Basis(axis,sign_dir*step)*start
				var y:=_contact_level(city,body,trial)
				if y<level:
					level=y
					body.orient=trial

func _cast_shadow(city: Node3D, body: Prop) -> void:
	# The original contact shadow belongs to the home socket. A loose
	# object's patch stays horizontal while it tumbles.
	var patch:=body.contact_patch
	var level:float=city.street_floor(body.center)
	var gap:=body.center.y-_support(body)-level
	patch.visible=gap<.48
	if not patch.visible:return
	var axis:=body.orient.y if body.kind==&"sign" else body.orient.x
	var yaw:=atan2(-axis.z,axis.x)
	var turn:=Basis(Vector3.UP,yaw)
	var box:=AABB()
	for point:Vector3 in body.contacts:
		box=box.expand(turn.transposed()*(body.orient*point))
	var width:=maxf(.19,box.size.x)
	var depth:=maxf(.19,box.size.z)
	if body.kind==&"sign":depth=minf(depth,.52)
	var pivot:=body.center+turn*box.get_center()
	pivot.y=level+.006
	patch.global_transform=Transform3D(turn*Basis.from_scale(Vector3(width*.794,1.,depth*.794)),pivot)
	patch.transparency=smoothstep(.0,.48,gap)

func _step(game, body: Prop, dt: float) -> void:
	var canopy := body.kind == &"parasol"
	var drag := (0.23 if canopy else 0.025)*body.velocity.length()
	body.velocity *= exp(-drag*dt)
	body.velocity.y -= GRAVITY*dt
	if canopy:
		body.velocity += game.wind*dt*2.3
	var speed := body.spin.length()
	if speed>0.001:
		body.orient = (Basis(body.spin/speed,speed*dt)*body.orient).orthonormalized()
	var next := body.center+body.velocity*dt
	# Small loose objects can cross kerbs and slide on the road. A facade
	# clips the lateral component while the vertical flight continues.
	if not game.city.clear_at(next,0.12):
		if not game.city.clear_at(Vector3(next.x,next.y,body.center.z),0.12):
			body.velocity.x *= -0.28
			next.x = body.center.x
		if not game.city.clear_at(Vector3(body.center.x,next.y,next.z),0.12):
			body.velocity.z *= -0.28
			next.z = body.center.z
	body.center = next
	var fitted:=not body.contacts.is_empty()
	if fitted and next.y>body.radius+.17:return
	var floor_y:float=game.city.street_floor(next) if fitted else maxf(.016,game.city.wet_footstep_height(next))
	var kerb:=fitted and _near_kerb(game.city,body)
	var minimum:=_contact_level(game.city,body,body.orient) if kerb else floor_y+_support(body)
	if next.y > minimum:
		return
	body.center.y = minimum
	if body.velocity.y < -1.45 and body.bounces<4:
		if body.age>0.13:
			game.sound.crash(body.sound,next,absf(body.velocity.y)*0.82)
		body.bounces += 1
		body.velocity.y *= -0.28 if canopy else -0.34
		body.spin *= 0.74
	else:
		body.velocity.y = 0.0
	var slide := minf(1.0,dt*(5.8 if canopy else 3.9))
	body.velocity = body.velocity.lerp(Vector3.UP*body.velocity.y,slide)
	body.spin *= exp(-dt*3.9)
	# Gravity brings a toppling body to rest on its broadest nearby face.
	if body.velocity.y == 0.0 and body.spin.length_squared()<3.0:
		var up := body.orient.transposed()*Vector3.UP
		var local := Vector3.ZERO
		if body.resting_axes.is_empty():
			var index := up.abs().max_axis_index()
			if canopy:
				index = 0 if absf(up.x)>absf(up.z) else 2
			local[index] = 1.0 if up[index]>=0 else -1.0
		else:
			# A fallen sign rests on its shoe and blade edges. A seat can
			# rest on the arm and slats. Neither is a simple box on its side.
			var best := -INF
			for axis: Vector3 in body.resting_axes:
				var score := up.dot(axis)
				if score>best:
					local = axis
					best = score
		var turn := Quaternion(body.orient*local,Vector3.UP)
		var goal := Basis(turn)*body.orient
		body.orient = body.orient.slerp(goal,1.0-exp(-dt*9.5)).orthonormalized()
		if body.velocity.length_squared()<0.02 and body.spin.length_squared()<0.008 and up.dot(local)>0.998:
			if not body.resting_axes.is_empty():
				body.orient = goal.orthonormalized()
				if kerb:_seat_on_kerb(game.city,body)
			body.asleep = true
		body.center.y = _contact_level(game.city,body,body.orient) if kerb else floor_y+_support(body)

func _in_view(planes: Array[Plane], at: Vector3, radius: float) -> bool:
	for plane in planes:
		if plane.distance_to(at) > radius:
			return false
	return true

func advance(game, dt: float) -> void:
	if live.is_empty():
		return
	var planes: Array[Plane] = []
	for i in range(live.size()-1,-1,-1):
		var prop := live[i]
		prop.age += dt
		if not prop.asleep:
			var steps := maxi(1,ceili(minf(0.20,dt)/MAX_STEP))
			for tick in steps:
				_step(game,prop,minf(0.2,dt)/steps)
			prop.write(Transform3D(prop.orient,prop.center-prop.orient.y*prop.half.y))
			if prop.contact_patch:_cast_shadow(game.city,prop)
			if prop.age>6.0:
				prop.asleep = true
		# Looking back down a long avenue can show both the loose object
		# and its empty parking spot. Wait for both to leave the picture.
		if prop.age < 12.0:
			continue
		var eye: Vector3 = game.camera.global_position
		var distance_sq := minf(prop.home.origin.distance_squared_to(eye), prop.center.distance_squared_to(eye))
		if distance_sq < 3600.0:
			continue
		if distance_sq < RESET_RANGE * RESET_RANGE:
			if planes.is_empty():
				planes = game.camera.get_frustum()
			var radius := prop.half.length() + 0.5
			var upright := prop.home.origin + prop.home.basis.y * prop.half.y
			if _in_view(planes, upright, radius) or _in_view(planes, prop.center, radius):
				continue
		if not game.city._vehicle_clear(prop.home.origin,prop.home.origin,0.95,game.vehicle_obstacles,null):
			continue
		var free := true
		for walker: Node3D in game.people:
			if walker.position.distance_squared_to(prop.home.origin)<2.25:
				free = false
				break
		if free:
			prop.write(prop.home)
			prop.attach(true)
			live.remove_at(i)
