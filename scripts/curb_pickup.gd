extends RefCounted

# Classic Run, beat two. Use the same street actor and portrait throughout
# a ride. Never add a mission extra to the ambient pedestrian pool.
const STOP := Vector3(2.55, 0., -11.5)
const CURB := Vector3(5.62, 0., -11.5)
const VARIANT := 2
const JACKET := Color("815043")
const REACH := 2.55
var actor: Node3D
var active := false
var opening := false
var elapsed := 0.
var prompt := ""
var previous_ring: Mesh
var outline := TorusMesh.new()

func waiting() -> bool:
	return active and actor.visible

func begin(g: Node3D) -> void:
	if active or g.wedding.active or g.mission != 2 or g.current_car != g.player_car:return
	if not actor:
		actor = Node3D.new()
		actor.name = "DutchOvenPassenger"
		g.add_child(actor)
		actor.position = CURB
		g.art.person(actor, JACKET, VARIANT)
		g.art.contact_shadow(actor, Vector2(.46, .43))
		g.art.street_performer(actor, VARIANT)
	active = true
	actor.position = CURB
	actor.rotation.y = 2.25
	actor.show()
	prompt = "Stop at the curb to pick up your passenger"
	g.art.animate(actor, .0)
	g._late_marker(STOP, "PICKUP")
	var ring: MeshInstance3D = g.delivery_marker.get_node("DeliveryInnerRing")
	previous_ring = ring.mesh
	outline.inner_radius = REACH - .074
	outline.outer_radius = REACH
	outline.ring_segments = 6
	outline.rings = 72
	ring.mesh = outline
	ring.position.y = .058
	if not g.destination_map.has_pin():
		g.destination_map.follow_delivery_replay()

func _unmark(g: Node3D) -> void:
	if previous_ring:
		var ring: MeshInstance3D = g.delivery_marker.get_node("DeliveryInnerRing")
		ring.mesh = previous_ring
		ring.position.y = .18
		previous_ring = null
		if g.delivery_marker.position == STOP:g.delivery_marker.hide()
	var gps = g.destination_map
	if gps.destination_name == gps.ACTIVE_MISSION and gps.destination == STOP:
		gps._set_pin("", Vector3.INF)

func _close(g: Node3D) -> void:
	if not opening:return
	var door: Node3D = g.boarding.door
	if door.vehicle == g.player_car and not g.boarding.active:
		g.sound.collisions.cue(&"close", door.knob(), -12.4)
		door.release()
	opening = false
	elapsed = .0
	var model: Node3D = actor.get_meta("actor_model")
	model.rotation.x = .0

func cancel(g: Node3D) -> void:
	if not active:return
	_close(g)
	_unmark(g)
	actor.hide()
	active = false
	g.hot_box_time = .0
	g.hot_box_fraction = .0
	g.cabin = .0
	g.passenger = false
	g.player_car.set_meta("occupied", false)

func _walk(g: Node3D, point: Vector3, face: Vector3, dt: float) -> bool:
	var before := actor.position
	actor.position = before.move_toward(point, 1.68 * dt)
	var step := actor.position - before
	var moving := step.length_squared() > .000001
	var aim := step if moving else face - before
	if aim.length_squared() > .000001:
		actor.rotation.y = lerp_angle(actor.rotation.y, atan2(-aim.x, -aim.z), 1. - exp(-dt * 10.))
	g.art.animate(actor, .46 if moving else .0, step.length() / maxf(.001, dt))
	g.wet_footsteps.step(actor, before, g.city)
	return actor.position.distance_squared_to(point) < .0001

func advance(g: Node3D, dt: float) -> void:
	if not waiting():return
	var car: Node3D = g.player_car
	if g.current_car != car or g.wedding.active or g.mission != 2:
		cancel(g)
		return
	var gap := car.position.distance_to(STOP)
	var side := car.basis.x.x > .45
	var ready: bool = gap <= REACH and absf(car.get_meta("speed", .0)) < .6 and not g.boarding.active
	ready = ready and not car.has_meta("burning") and not g.rollovers.is_active(car)
	if not ready or not side:
		_close(g)
		prompt = "Stop at the curb to pick up your passenger"
		if ready and not side:prompt = "Turn around so the passenger door faces the curb"
		_walk(g, CURB, car.position, dt)
		return
	prompt = "Hold still while your passenger gets in"
	# Stand aft of the swing of the passenger door, then duck into the seat.
	var stand: Vector3 = car.transform * Vector3(1.43, .0, .49)
	var door: Node3D = g.boarding.door
	if not opening:
		if not _walk(g, stand, car.position, dt):return
		if door.vehicle:return
		door.travel = 1.04
		door.open(car, 1., true)
		g.sound.collisions.cue(&"open", door.knob(), -13.1)
		opening = true
		g.art.animate(actor, .0)
		return
	elapsed += dt
	door.move(smoothstep(.0, .37, elapsed))
	var lean := smoothstep(.34, .84, elapsed)
	actor.position = stand.lerp(car.transform * Vector3(.82, .0, -.11), lean)
	actor.rotation.y = lerp_angle(actor.rotation.y, car.rotation.y + 1.3, 1. - exp(-dt * 10.))
	var model: Node3D = actor.get_meta("actor_model")
	model.rotation.x = -.31 * lean
	g.art.animate(actor, .0)
	model.position.y -= .18 * lean
	if elapsed >= .84:
		actor.hide()
		car.get_node("Cockpit").story_rider(VARIANT, JACKET, 1)
		g.passenger = true
		g.windows_open = false
		_unmark(g)
		g.message("PASSENGER    Thanks! Mind if I get a little fresh air?", 2.7)

func finish_door(g: Node3D, dt: float) -> void:
	if not opening:return
	elapsed += dt
	g.boarding.door.move(1. - smoothstep(.84, 1.22, elapsed))
	if elapsed >= 1.22:_close(g)
