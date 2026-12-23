extends RefCounted

const ObjectValues := preload("res://scripts/object_values.gd")

# Four unsprung wheels stay on the ground. Only the shell, glass, trim,
# lamps and attached cargo inherit spring travel and weight transfer.
# Keep the original node paths for paint shops, the wipers and the roof rack.
var pieces: Dictionary[int,Transform3D] = {}
var wheels: Array[Node3D] = []
var hubs: Array[Vector3] = []
var shadow: Node3D
var shadow_y := 0.0
var road_pitch := 0.0
var road_bank := 0.0
var road_pitch_rate := 0.0
var road_bank_rate := 0.0
const CENTER := Vector3(0.0,0.57,0.0)

func mount(car: Node3D) -> void:
	# A collision or a repair may change a fitting's rest pose mid-drive.
	car.set_meta("spring_rest",pieces)
	wheels = car.get_meta("axles")
	shadow = car.get_meta("actor_shadow")
	shadow_y = shadow.position.y
	for hub in wheels:
		hubs.append(hub.position)

func _pose(car: Node3D, height: float, pitch: float, roll: float) -> void:
	var swivel := Basis(Vector3.BACK,roll)*Basis(Vector3.RIGHT,pitch)
	var frame := Transform3D(swivel,CENTER-swivel*CENTER+Vector3.UP*height)
	# A crate, sticker or scuff may be replaced while driving. Enumerate the
	# current children and remember poses by ID, never retaining a freed node.
	for part in car.get_children():
		if not part is Node3D or part in wheels or part == shadow:
			continue
		var id := part.get_instance_id()
		if not pieces.has(id):
			pieces[id] = part.transform
		part.transform = frame*pieces[id]

func settle(car: Node3D) -> void:
	car.remove_meta("spring_rest")
	for i in wheels.size():
		wheels[i].rotation.y = 0.0
		wheels[i].position = hubs[i]
	for part in car.get_children():
		var id := part.get_instance_id()
		if pieces.has(id):
			part.transform = pieces[id]
	if is_instance_valid(shadow):
		shadow.position.y = shadow_y
		ObjectValues.write(shadow, &"steering_pair",Vector2.ZERO)
	for value in ["body_pitch","body_roll","yaw_rate","side_speed","tire_slip"]:
		car.set_meta(value,0.0)

func jolt(weight: float, car: Node3D, kick: Vector3) -> void:
	var rebound := weight*exp(-weight*8.1)*sin(weight*21.0)
	_pose(car,0.25*rebound,rebound*clampf(-kick.dot(car.basis.z)*0.11,-0.9,0.9),rebound*clampf(kick.dot(car.basis.x)*0.14,-1.0,1.0))

func pose(car: Node3D, city: Node3D, driver: RefCounted, dt: float, cake: Node3D, cargo: Node3D, intact: bool) -> void:
	var height := 0.0
	var nose := 0.0
	var right := 0.0
	var pivot_angle := tan(float(driver.steer_angle))
	var steering_pair:=Vector2.ZERO
	for i in wheels.size():
		var hub := wheels[i]
		var rest := hubs[i]
		var front := rest.z < 0.0
		# Ackermann steering gives the inner wheel a sharper angle. The
		# outside pair travels farther around a corner and rotates faster.
		var angle := atan(pivot_angle*driver.wheelbase/(driver.wheelbase+rest.x*pivot_angle)) if front else 0.0
		hub.rotation.y = angle
		if front:steering_pair[0 if rest.x<0. else 1]=angle
		var length: float = (driver.travel+rest.x*driver.turn_distance) / cos(angle)
		if not front:
			length *= 1.0 - float(driver.lockup)*0.96
		var tire := hub.get_child(0) as Node3D
		tire.rotate_object_local(tire.get_meta("roll_axis",Vector3.UP),length/float(tire.get_meta("roll_radius",0.38)))
		var contact := car.to_global(rest)
		var ground: float = maxf(0.0,city.wet_footstep_height(contact)-0.023)
		# Small displacement from the road surface is spatially anchored,
		# keeping the wheels still at a stop and in phase over bumps.
		var texture := sin(contact.z*2.91 + sin(contact.x*2.86))*cos(contact.x*3.29+contact.z*0.72)
		ground += 0.007*texture*smoothstep(1.0,7.5,absf(driver.speed))
		hub.position.y = rest.y + ground
		height += ground*0.25
		nose += ground*(0.5 if front else -0.5)/float(driver.wheelbase)
		right += ground*0.25/rest.x
	shadow.position.y = shadow_y + maxf(0.0,city.wet_footstep_height(car.position)-0.023)
	ObjectValues.write(shadow, &"steering_pair",steering_pair)
	var count := maxi(1,ceili(dt*90.0))
	var h := dt/count
	for i in count:
		driver.lift_rate += ((height-driver.lift)*338.0-driver.lift_rate*21.0)*h
		driver.lift += driver.lift_rate*h
		road_pitch_rate += ((nose-road_pitch)*285.0-road_pitch_rate*18.0)*h
		road_bank_rate += ((right-road_bank)*235.0-road_bank_rate*17.0)*h
		road_pitch += road_pitch_rate*h
		road_bank += road_bank_rate*h
	var pitch := clampf(road_pitch+driver.pitch,-0.089,0.078)
	var roll := clampf(road_bank+driver.bank,-0.107,0.107)
	_pose(car,driver.lift,pitch,roll)
	# The balancing cake animates its own wobble after this pose.
	if cake and cake.get_parent() == car and cake.visible:
		cake.rotation.y = 0.0
	if cargo and cargo.get_parent() == car and not intact:
		cargo.rotation.z = roll+0.13
	car.set_meta("body_pitch",pitch)
	car.set_meta("body_roll",roll)
