extends SceneTree

const Driver := preload("res://tests/test_driver.gd")
const STEP := 1.0/60.0

class Pad extends Driver:
	var deflection := {}
	func axis(axis_id: JoyAxis) -> float:
		return float(deflection.get(axis_id,0.0))

var game: Pad
var car: Node3D
var city: Node3D
var objects: RefCounted
var failures := 0
var empty: Array[Node3D] = []

func _initialize() -> void:
	call_deferred("test")

func check(ok: bool, label: String) -> void:
	if ok:
		print("OK ",label)
	else:
		failures += 1
		push_error("FAIL "+label)

func input_for(axes: Dictionary, frames: int) -> void:
	game.deflection = axes
	for i in frames:
		game._process(STEP)

func r3() -> void:
	var event := InputEventJoypadButton.new()
	event.pressed = true
	event.button_index = JOY_BUTTON_RIGHT_STICK
	game._unhandled_input(event)

func controls() -> void:
	game.player.position = Vector3.ZERO
	game.player.rotation = Vector3.ZERO
	game.update_camera(1.0)
	input_for({JOY_AXIS_RIGHT_X:0.09,JOY_AXIS_RIGHT_Y:0.08},10)
	check(is_zero_approx(game.view_yaw) and is_zero_approx(game.view_tilt),"A small right-stick drift leaves the camera centered")
	var original := game.camera.position
	input_for({JOY_AXIS_RIGHT_X:0.94,JOY_AXIS_RIGHT_Y:0.38},21)
	check(game.view_yaw < -0.55 and game.view_tilt > 0.1 and game.camera.position.distance_to(original)>1.0,"The right stick orbits and tilts the camera on foot")
	check(game.player.position.is_zero_approx(),"Looking around does not move the player")
	var ahead := Vector3.FORWARD.rotated(Vector3.UP,game.view_yaw)
	input_for({JOY_AXIS_LEFT_Y:-1.0},16)
	check(game.player.position.length()>0.35 and game.player.position.normalized().dot(ahead)>0.98,"Left-stick movement on foot follows the rotated view")
	r3()
	check(is_equal_approx(game.view_yaw,game.player.rotation.y) and is_zero_approx(game.view_tilt) and is_zero_approx(game.look_hold),"R3 recenters behind the walker")
	car.position = Vector3.ZERO
	car.rotation = Vector3.ZERO
	game.current_car = car
	game.player.hide()
	car.show()
	input_for({},1)
	check(is_zero_approx(game.view_yaw),"Entering the car clears walking orbit")
	game.update_camera(1.0)
	original = game.camera.position
	input_for({JOY_AXIS_RIGHT_X:-0.94,JOY_AXIS_RIGHT_Y:0.34},18)
	check(game.view_yaw>0.52 and game.view_tilt>0.1 and game.camera.position.distance_to(original)>1.0 and car.position.is_zero_approx() and is_zero_approx(car.rotation.y),"Right-stick look does not steer or accelerate the car")
	r3()
	check(is_zero_approx(game.view_yaw) and is_zero_approx(game.view_tilt),"R3 recenters the chase camera")
	input_for({JOY_AXIS_TRIGGER_RIGHT:1.0},30)
	var speed := float(car.get_meta("speed"))
	check(speed>3.0 and car.position.z< -0.65,"Right trigger accelerates")
	input_for({JOY_AXIS_LEFT_X:0.74,JOY_AXIS_TRIGGER_RIGHT:1.0},15)
	check(absf(car.rotation.y)>0.03 and is_zero_approx(game.view_yaw),"Left stick steers independently of camera orbit")
	input_for({JOY_AXIS_TRIGGER_LEFT:1.0},17)
	check(float(car.get_meta("speed"))<speed,"Left trigger brakes")
	input_for({JOY_AXIS_TRIGGER_LEFT:1.0},42)
	check(float(car.get_meta("speed"))< -0.35,"Holding left trigger selects reverse")

func start(at: Vector3, heading: float, speed: float) -> RefCounted:
	game.vehicle_effects.release_driver(car)
	game.bodywork.restore(car)
	car.position = at
	car.rotation = Vector3(0,heading,0)
	car.set_meta("speed",speed)
	var drive: RefCounted = game.vehicle_effects.control(car)
	drive.throttle = 0.0
	drive.brake = 0.0
	drive.steering = 0.0
	return drive

func beach() -> void:
	check(not objects.umbrellas.is_empty(),"Beach umbrellas are registered")
	var pole = objects.umbrellas.values()[0]
	var at: Vector3 = pole.home.origin
	var camera_from := at+Vector3(0,1.0,1.3)
	var camera_to := at+Vector3(0,1.0,-1.3)
	check(pole.batch!=null and pole.slot>=0 and pole.slot<pole.batch.instance_count,"Beach pole retains its render instance")
	check(not city.clear_at(at,0.15) and city.camera_clearance(camera_from,camera_to).distance_to(camera_to)>0.6,"The standing umbrella blocks pedestrians and the camera")
	# Approach from inland. Starting parallel to the beach at this spot
	# overlaps another obstacle before the first driving step.
	var drive := start(at+Vector3.LEFT*5.5,-PI*0.5,23.0)
	check(city.car_fits(car.position,car.rotation.y,empty,car,car.position),"The beach approach starts clear of other obstacles")
	for i in 24:
		drive.drive(game,car,empty,STEP)
	check(pole.displaced and pole in objects.live and car.position.x > at.x+1.0 and drive.speed>16.0,"At 23 m/s the car passes through a lightweight umbrella without stopping")
	check(city.clear_at(at,0.15) and city.camera_clearance(camera_from,camera_to).is_equal_approx(camera_to),"The displaced pole leaves no invisible collision or camera box")
	var center: Vector3 = pole.center
	objects.advance(game,0.12)
	check(pole.center.distance_to(center)>0.7 and not pole.orient.is_equal_approx(pole.home.basis),"Loose canvas flies forward and tumbles")
	game.camera.position = at+Vector3.UP*2
	for i in 126:
		objects.advance(game,0.10)
	check(pole.asleep and pole.displaced and pole.bounces>0,"The canopy bounces and settles without resetting in view")
	game.camera.position = Vector3.ZERO
	car.position = at
	objects.advance(game,STEP)
	check(pole.displaced,"A parked car prevents an offscreen reset through its body")
	car.position = Vector3.ZERO
	objects.advance(game,STEP)
	check(not pole.displaced and pole not in objects.live and not city.clear_at(at,0.15) and city.camera_clearance(camera_from,camera_to).distance_to(camera_to)>0.6,"Leaving the beach restores the umbrella and both collision shapes")

func ground_contacts() -> void:
	# The small contact meshes are shared by every instance. Compare one
	# of each type against the actual LOD0 vertices, including tilted poses.
	var keys := {&"bench":"Seat",&"bin":"Litter",&"sign":"Names",&"paper_rack":"EveningDraft"}
	var counts := {}
	var fits := true
	var error := 0.0
	for cell: Array in objects.cells.values():
		for prop in cell:
			if prop.kind not in keys:
				continue
			var model := prop.root.get_node_or_null("PaintedFrame") as MeshInstance3D
			if not model or not model.mesh or prop.contacts.is_empty() or prop.resting_axes.is_empty():
				fits = false
				continue
			var key: String = keys[prop.kind]
			var source: Resource = city.fittings.CASTINGS if key in ["Names","Seat"] else city.fittings.BOXES
			fits = fits and model.mesh == source.get_meta(key) and model.material_override == city.fittings.casting
			counts[key] = counts.get(key,0)+1
			if counts[key]>1:
				continue
			var initial: Basis = prop.orient
			var data := model.mesh.surface_get_arrays(0)
			var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
			var center: Vector3 = prop.half.y * Vector3.UP
			var samples: PackedVector3Array = prop.resting_axes.duplicate()
			for i in 41:
				samples.append(Vector3(cos(i*2.4),i*.11-2.2,sin(i*2.4)).normalized())
			for j in samples.size():
				var axis := samples[j]
				prop.orient = Basis(Quaternion(axis,Vector3.UP))
				var height: float = objects._support(prop)
				var measured := -INF
				var contact := {}
				for k in indices:
					var depth := (center-points[k]).dot(axis)
					measured = maxf(measured,depth)
					if j<prop.resting_axes.size() and absf(height-depth)<.0001:
						contact[points[k]] = true
				if j<prop.resting_axes.size():fits = fits and contact.size()>=3
				error = maxf(error,absf(height-measured))
			prop.orient = initial
	print("DATA cast counts ",counts," maximum contact error ",error)
	# Each outlying diner has one bench and bin in addition to the core city.
	var diners:int=city.island.DINERS.size()
	check(fits and counts.get("Names")==81 and counts.get("Seat")==96+diners and counts.get("Litter")==74+diners and counts.get("EveningDraft")==city.DRAFT_EDITIONS.size(),
		"All street fittings use the fitted model and settle on supporting faces")
	check(error<.0001,"Rotation and contact stay within 0.1 mm of the visible geometry")

func furniture() -> void:
	# Use a real street bench with an unobstructed approach from an avenue.
	for cell in objects.cells.values():
		for seat in cell:
			if seat.kind != &"bench" or not seat.prompt_at.is_finite():
				continue
			var center: Vector2 = seat.bounds.get_center()
			var at := Vector3(center.x,0,center.y)
			for heading: float in [0.0,PI,PI*0.5,-PI*0.5]:
				var rear := Vector3.BACK.rotated(Vector3.UP,heading)
				var approach := at+rear*5.5
				car.rotation = Vector3(0,heading,0)
				if not city.car_fits(approach,heading,empty,car,approach):
					continue
				var clear := true
				for step in 12:
					var point := approach-rear*(0.25*(step+1))
					if not city.car_fits(point,heading,empty,car,point):
						clear = objects.contact(city,car,point)==seat
						break
				if not clear:
					continue
				var drive := start(approach,heading,22.0)
				drive.drive(game,car,empty,0.18)
				check(seat.displaced and drive.speed > 15.0 and not seat.prompt.has(seat.prompt_at),"A speeding car frees the bench and its reading prompt")
				objects.advance(game,0.12)
				check(seat.root.global_position.distance_to(seat.home.origin)>0.3 and game.bodywork.severity(car)>0.0,"A heavy object moves visibly and leaves body damage")
				return
	check(false,"An accessible city bench is available")

func solid_wall() -> void:
	# Approach an actual outer-district facade from its adjacent street.
	for bounds: Rect2 in city.island.lots.values():
		var at := Vector3(bounds.get_center().x,0,bounds.end.y)
		var approach := at+Vector3.BACK*6.4
		car.rotation = Vector3.ZERO
		if not city.car_fits(approach,0.0,empty,car,approach):
			continue
		var drive := start(approach,0.0,23.0)
		drive.drive(game,car,empty,0.30)
		check(car.position.z > at.z+2.2 and car.position.z < at.z+3.7 and drive.hardest>17.0 and drive.speed<1.0,"A real building still stops the bumper at speed")
		check(game.bodywork.severity(car)>0.65,"A wall strike causes significant body damage")
		return
	check(false,"A clear wall approach exists on the island")

func test() -> void:
	if not Driver.isolated_profile():
		quit(2)
		return
	seed(509)
	game = Pad.new()
	root.add_child(game)
	game.set_process(false)
	game._start_run(true)
	car = game.cars[0]
	city = game.city
	objects = city.street_objects
	for vehicle: Node3D in game.vehicle_obstacles:
		vehicle.hide()
	for pedestrian: Node3D in game.people:
		pedestrian.hide()
	controls()
	beach()
	ground_contacts()
	furniture()
	solid_wall()
	game.queue_free()
	await process_frame
	await create_timer(0.35).timeout
	if failures==0:
		print("PASS street_objects")
	quit(failures)
