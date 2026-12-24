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
const Fleet:=preload("res://scripts/fleet.gd")
const Load:=preload("res://scripts/chassis_response.gd")
var support:=preload("res://scripts/wheel_support.gd").new()
var centers:Array[Vector3]=[]
var radii:=Vector4.ZERO
var angular_rate:=Vector4.ZERO
var tires:Array[MeshInstance3D]=[]
var pressures:=Vector4.ZERO
var scrub:=.0
var span:=2.7
var design:=-1
var last:=Vector3.INF
const CENTER := Vector3(0.0,0.57,0.0)

func mount(car: Node3D) -> void:
	# A collision or a repair may change a fitting's rest pose mid-drive.
	car.set_meta("spring_rest",pieces)
	wheels = car.get_meta("axles")
	shadow = car.get_meta("actor_shadow")
	shadow_y = shadow.position.y
	design=Fleet.design(car)
	for i in wheels.size():
		var hub:=wheels[i]
		hubs.append(hub.position)
		var tire:=hub.get_child(0) as MeshInstance3D
		tires.append(tire)
		centers.append(hub.position+tire.position)
		radii[i]=tire.get_meta("roll_radius",.38)
	support.fit(design,centers)
	span=support.forward[support.forward.max_axis_index()]-support.forward[support.forward.min_axis_index()]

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

# The front and rear axles carry opposite amounts of dive. The load
# comes from each spring after the bump stops have been applied. Keep
# lateral tread movement separate from road camber and suspension lift.
func _contact(driver:Load)->void:
	var load:=(support.compression/support.travel).clamp(-Vector4.ONE,Vector4.ONE)
	var shift:=snappedf(clampf(driver.bank/.042,-1.,1.),.025)
	for i in 4:
		var pressure:=snappedf(load[i],.025)
		if pressures[i]!=pressure or scrub!=shift:
			ObjectValues.write(tires[i],&"contact_load",Vector2(pressure,shift))
			pressures[i]=pressure
	scrub=shift

static func airborne(car:Node3D,flying:bool)->void:
	for hub:Node3D in car.get_meta("axles"):
		ObjectValues.write(hub.get_child(0),&"contact_load",Vector2(-2.,.0) if flying else Vector2.ZERO)

func settle(car: Node3D) -> void:
	angular_rate=Vector4.ZERO
	car.remove_meta("spring_rest")
	for i in wheels.size():
		wheels[i].rotation = Vector3.ZERO
		wheels[i].position = hubs[i]
		if pressures[i]!=.0 or scrub!=.0:ObjectValues.write(tires[i],&"contact_load",Vector2.ZERO)
	pressures=Vector4.ZERO
	scrub=.0
	for part in car.get_children():
		var id := part.get_instance_id()
		if pieces.has(id):
			part.transform = pieces[id]
	if is_instance_valid(shadow):
		shadow.position.y = shadow_y
		ObjectValues.write(shadow, &"steering_pair",Vector2.ZERO)
	for value in ["body_pitch","body_roll","yaw_rate","side_speed","tire_slip"]:
		car.set_meta(value,0.0)

func pose(car:Node3D,city:Node3D,driver:Load,dt:float,cake:Node3D,cargo:Node3D,intact:bool)->void:
	if driver.design!=design:driver.tune(design)
	var pivot_angle:=tan(float(driver.steer_angle))
	var steering_pair:=Vector2.ZERO
	var terrain:=Vector4.ZERO
	var pace:=absf(driver.speed)
	var detail:=smoothstep(.4,3.6,pace)*(1.-smoothstep(28.,52.,pace))
	for i in 4:
		var rest:=hubs[i]
		var hub:=wheels[i]
		var front:=rest.z<.0
		var track:=centers[i].x
		# The outside tire covers more distance. The inside steering
		# angle is tighter, measured at the contact patch on either side.
		var angle:=atan(pivot_angle*span/(span+track*pivot_angle)) if front else .0
		if front:steering_pair[0 if track<.0 else 1]=angle
		var distance:float=(driver.travel+track*driver.turn_distance)/cos(angle)
		if not front:distance*=1.-driver.lockup*.96
		var tire:=hub.get_child(0) as Node3D
		var roll_angle:=distance/radii[i]
		angular_rate[i]=absf(roll_angle)/dt if dt>.0 else .0
		tire.rotate_object_local(tire.get_meta("roll_axis",Vector3.UP),roll_angle)
		var contact:=car.to_global(centers[i])
		var ground:float=city.tire_rise(contact,radii[i])
		# Spatial road texture repeats at the rear axle. Fade short
		# wavelengths out at high speed rather than aliasing at 30 Hz.
		var grain:=sin(contact.z*2.91+sin(contact.x*2.86))*cos(contact.x*3.29+contact.z*.72)
		var swell:=sin(contact.z*1.17+contact.x*.54)*cos(contact.x*1.08-contact.z*.42)
		terrain[i]=ground+.003*grain*detail+.0035*swell*smoothstep(.7,6.,pace)
		hub.position.y=rest.y+terrain[i]
		hub.rotation.y=angle
	shadow.position.y=shadow_y+city.tire_rise(car.position,.265)
	ObjectValues.write(shadow,&"steering_pair",steering_pair)
	var moved:=not last.is_finite() or car.position.distance_squared_to(last)>pow(1.8+pace*dt,2.)
	support.advance(terrain,driver,dt,moved)
	_contact(driver)
	last=car.position
	var pitch:=support.pose.y
	var roll:=support.pose.z
	_pose(car,support.pose.x,pitch,roll)
	# The balancing cake animates its own wobble after this pose.
	if cake and cake.get_parent() == car and cake.visible:
		cake.rotation.y = 0.0
	if cargo and cargo.get_parent() == car and not intact:
		cargo.rotation.z = roll+0.13
	car.set_meta("body_pitch",pitch)
	car.set_meta("body_roll",roll)
