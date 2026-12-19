extends Node3D

# The pedestrian root stays on the street for navigation and island streaming.
# Only the skinned model rolls, about its hips, with a short ballistic flight.
const Residents = preload("res://scripts/citizen_rig.gd")
const GRAVITY := 13.5
const STANDING := 0.85
const LYING := 0.145
const MIN_SPEED := 2.8
const FALL_SPEED := 4.4
const GET_UP := 1.24

class Fall extends Residents.Take:
	const JOINTS := [&"Hips", &"Neck", &"HeadTop_End",
		&"LeftUpLeg", &"LeftLeg", &"LeftFoot", &"LeftToeBase", &"LeftArm", &"LeftForeArm", &"LeftHand",
		&"RightUpLeg", &"RightLeg", &"RightFoot", &"RightToeBase", &"RightArm", &"RightForeArm", &"RightHand"]
	var joints := PackedVector3Array()
	var crouch := 0.0
	var curl := 0.0
	var bracing := 0.0
	var rise := 0.0
	var shadow: MeshInstance3D

	# While sitting up, pull the feet along the ground and pivot over them.
	# Solve against each resident's actual hip, knee and ankle spacing.
	func _plant(rig: Skeleton3D, local: Transform3D, side: String, sign_x: float) -> void:
		var hip := rig.get_bone_global_pose(rig.find_bone(side + "UpLeg")).origin
		var knee := rig.get_bone_global_pose(rig.find_bone(side + "Leg")).origin
		var foot := rig.get_bone_global_pose(rig.find_bone(side + "Foot")).origin
		var reach := lerpf(0.64, 0.07, smoothstep(0.07, 0.67, rise))
		var target := Vector3(sign_x * 0.17, shadow.position.y + 0.048, -reach)
		var ankle := foot.lerp(local.affine_inverse() * target, smoothstep(0.0, 0.17, rise))
		var upper := hip.distance_to(knee)
		var lower := knee.distance_to(foot)
		var distance := clampf(hip.distance_to(ankle), absf(upper - lower) + 0.0001, upper + lower - 0.0001)
		var axis := hip.direction_to(ankle)
		var along := (distance * distance + upper * upper - lower * lower) / (2.0 * distance)
		var bend := Vector3(-sign_x * 0.26, 0.0, 1.0).slide(axis).normalized()
		var thigh := axis * along + bend * sqrt(maxf(0.0, upper * upper - along * along))
		_aim(rig, side + "UpLeg", side + "Leg", thigh)
		_aim(rig, side + "Leg", side + "Foot", ankle - hip - thigh)
		_aim(rig, side + "Foot", side + "ToeBase", local.basis.inverse() * Vector3(sign_x * 0.24, -0.24, -1))

	func _process_modification_with_delta(_delta: float) -> void:
		var rig := get_skeleton()
		var twist := sin(age * 13.0) * curl
		var flinch := maxf(curl, bracing)
		# Draw one knee and the forearms toward the chest in flight. At rest
		# one leg stays bent and the other rolls outwards onto the pavement.
		_aim(rig, "Spine", "Spine1", Vector3(0.0, 1.0 - crouch * 0.74, 0.22 * curl + crouch))
		_aim(rig, "Head", "HeadTop_End", Vector3(0.23 + twist * 0.19, 1, 0.48 * flinch + 0.74 * crouch - 0.26))
		_aim(rig, "LeftArm", "LeftForeArm", Vector3(0.68, -0.91 + flinch, -0.16 + curl * 0.68))
		_aim(rig, "LeftForeArm", "LeftHand", Vector3(0.83 - flinch, -0.32 + flinch, 0.12 + flinch - crouch * 0.46))
		_aim(rig, "RightArm", "RightForeArm", Vector3(-1, -0.32 + twist - rise, 0.08 + bracing))
		_aim(rig, "RightForeArm", "RightHand", Vector3(-0.25 + flinch + 0.54 * rise, 0.85 - minf(1.43, 4.0 * rise), 0.06 + flinch + 0.64 * rise))
		_aim(rig, "LeftUpLeg", "LeftLeg", Vector3(0.28, -1.0 + curl * 0.84 + crouch, 0.53 + curl * 0.89 + crouch))
		_aim(rig, "LeftLeg", "LeftFoot", Vector3(0.06, -1, -0.46 - curl * 0.55 + crouch * 0.24))
		_aim(rig, "RightUpLeg", "RightLeg", Vector3(-0.15, -1 + crouch * 0.62, 0.13 + flinch * 0.49 + crouch))
		_aim(rig, "RightLeg", "RightFoot", Vector3(-0.16, -1, -0.13 - flinch * 0.76 - crouch * 0.28))
		# Feed the existing articulated shadow shader in compatibility mode,
		# and its contact patches on hardware with real-time shadows.
		var local: Transform3D = shadow.get_parent().global_transform.affine_inverse() * rig.global_transform
		if rise > 0.0:
			_plant(rig, local, "Left", -1.0)
			_plant(rig, local, "Right", 1.0)
		for i in JOINTS.size():
			joints[i] = local * rig.get_bone_global_pose(rig.find_bone(JOINTS[i])).origin
		joints[2] = joints[2].lerp(joints[1], 0.36)
		shadow.material_override.set_shader_parameter("joints", joints)

class Injury:
	var model: Node3D
	var rest: Transform3D
	var street_view: Node3D
	var street_basis: Basis
	var pose: Fall
	var patch: ShaderMaterial
	var motion: Vector3
	var strength: float
	var yaw: float
	var heading: float
	var lift: float
	var flight: float
	var rotation: float
	var elapsed := 0.0
	var down := 0.0
	var rising := 0.0

# Untyped keys allow erase() after an island actor has been freed.
var active := {}
var fading := {}
var effects := preload("res://scripts/impact_spatter.gd").new()

func _ready() -> void:
	add_child(effects)

func set_blood(enabled: bool) -> void:
	effects.blood = enabled
	if not enabled:
		effects.drops.clear()
		effects.batch.visible_instance_count = 0
	for person in active.keys()+fading.keys():
		if not is_instance_valid(person):
			continue
		var amount := float(person.get_meta("injury_damage",0.0))*0.01
		if active.has(person) and active[person].flight <= 0.0:
			amount = 0.0
		elif fading.has(person):
			amount *= minf(1.0,fading[person]*0.5)
		person.get_meta("clothing").set_shader_parameter("injury",amount if enabled else 0.0)

func is_active(person: Node3D) -> bool:
	return active.has(person)

func _damage(person: Node3D, amount: float) -> void:
	var damage := minf(100.0, float(person.get_meta("injury_damage", 0.0)) + amount)
	person.set_meta("injury_damage", damage)
	person.set_meta("injury_health", 100.0 - damage)

func _fall(person: Node3D, state: Injury, contact: Vector3) -> void:
	state.flight = (state.lift + sqrt(state.lift * state.lift + 2.0 * GRAVITY * (STANDING - LYING))) / GRAVITY
	var damage := float(person.get_meta("injury_damage"))
	state.down = 0.8 + damage * 0.056
	person.get_meta("clothing").set_shader_parameter("injury", damage * 0.01 if effects.blood else 0.0)
	effects.spray(contact, state.motion.normalized(), state.strength)

func hit(game, person: Node3D, car: Node3D, velocity: Vector3, contact: Vector3) -> bool:
	velocity.y = 0.0
	var speed := velocity.length()
	if speed <= MIN_SPEED or is_active(person) or not person.has_meta("actor_model"):
		return false
	if "pursuit" in game and car==game.current_car:game.pursuit.incident(game,clampf(.99+speed*.071,1.15,2.9),car.position,"HIT & RUN")
	if "panic" in game:
		game.panic.impact(person,speed)
	if person.has_meta("reaction"):
		var reaction: SkeletonModifier3D = person.get_meta("reaction")
		reaction.influence = 0.0
		reaction.queue_free()
		person.remove_meta("reaction")
	person.rotation.z = 0.0
	person.set_meta("flee", 0.0)
	person.set_meta("walk_velocity", Vector3.ZERO)
	person.set_meta("deferred_move", 0.0)
	person.set_meta("injured", true)
	_damage(person, (speed - 1.5) * 4.5)
	fading.erase(person)
	game.art.animate(person, 0.0)
	var animation: AnimationPlayer = person.get_meta("animation")
	animation.active = true
	animation.speed_scale = 1.0
	var state := Injury.new()
	active[person] = state
	state.model = person.get_meta("actor_model")
	state.rest = state.model.transform
	state.rest.origin.y = 0.0
	if person.has_meta("street_view"):
		state.street_view = person.get_meta("street_view")
		state.street_basis = state.street_view.basis
	var rig: Skeleton3D = state.model.find_children("*", "Skeleton3D", true, false)[0]
	state.pose = Fall.new()
	state.pose.influence = 0.0
	state.pose.shadow = person.get_meta("actor_shadow")
	state.patch = state.pose.shadow.material_override
	state.pose.shadow.material_override = state.patch.duplicate()
	state.pose.shadow.material_override.set_shader_parameter("actor_kind", 1)
	state.pose.joints.resize(Fall.JOINTS.size())
	rig.add_child(state.pose)

	var forward := velocity / speed
	var lateral := forward.cross(Vector3.UP)
	var offset := clampf(lateral.dot(person.position - car.position), -1.0, 1.0)
	var direction := (forward + lateral * offset * 0.78).normalized()
	state.strength = clampf((speed - MIN_SPEED) / 21.0, 0.0, 1.0)
	state.yaw = person.rotation.y
	state.heading = atan2(direction.x, direction.z)
	state.motion = direction * minf(9.4, speed * 0.53)
	state.lift = 0.56 + state.strength * 5.3
	state.rotation = PI * 0.5 + (TAU if speed >= 17.0 else 0.0)
	var cloth: ShaderMaterial = person.get_meta("clothing")
	cloth.set_shader_parameter("hat_flight", 0.0)
	cloth.set_shader_parameter("shock", 1.0)
	if speed >= FALL_SPEED:
		contact.y = maxf(0.023, game.city.wet_footstep_height(person.position)) + 0.84
		_fall(person, state, contact)
	effects.thud(person.position + Vector3.UP, state.strength)
	return true

func advance(game, delta: float) -> void:
	effects.advance(game.city, delta)
	if active.is_empty() and fading.is_empty():
		return
	for actor: Variant in fading.keys():
		if not is_instance_valid(actor):
			fading.erase(actor)
			continue
		var person: Node3D = actor
		fading[person] -= delta
		if fading[person] <= 0.0:
			reset(person)
		elif effects.blood and fading[person] < 2.0:
			person.get_meta("clothing").set_shader_parameter("injury", float(person.get_meta("injury_damage")) * 0.005 * fading[person])
	for actor: Variant in active.keys():
		if not is_instance_valid(actor):
			active.erase(actor)
			continue
		var person: Node3D = actor
		var state: Injury = active[person]
		var prior := state.elapsed
		state.elapsed += delta
		if state.motion.length_squared() > 0.0001:
			var start := person.position
			var step := state.motion * delta
			person.position = game.city.slide(start, step, 0.38)
			var moved := person.position - start
			if absf(step.x - moved.x) > 0.001:
				state.motion.x *= -0.18
			if absf(step.z - moved.z) > 0.001:
				state.motion.z *= -0.18
			state.motion = state.motion.move_toward(Vector3.ZERO, delta * (10.5 if state.elapsed >= state.flight else 1.4))
		# A low-speed bump is a stagger unless the vehicle keeps moving
		# over the person. In that case they still need to fall clear.
		if state.flight == 0.0 and state.elapsed > 0.14 and not game.city._vehicle_clear(person.position, person.position, 0.39, game.vehicle_obstacles, null):
			var forward := Vector3(sin(state.heading), 0.0, cos(state.heading))
			state.motion = forward * 1.35
			state.yaw = person.rotation.y
			state.elapsed = 0.065
			state.rising = 0.0
			_damage(person, 12.0)
			_fall(person, state, person.position + Vector3.UP * 0.66)
		if state.flight > 0.0 and prior < state.flight and state.elapsed >= state.flight:
			state.motion *= 0.53
			effects.land(game.city, person.position, state.motion, state.strength)
		var clear := state.elapsed > (state.flight + state.down if state.flight > 0.0 else 0.62)
		if clear and game.city._vehicle_clear(person.position, person.position, 0.39, game.vehicle_obstacles, null):
			state.rising += delta
		elif clear:
			state.rising = move_toward(state.rising, 0.0, delta * 3.0)
		var progress := minf(1.0, state.rising / (GET_UP if state.flight > 0.0 else 0.38))
		_pose(game.city, person, state, progress)
		if progress >= 1.0:
			_release(person)
			if state.flight > 0.0:
				fading[person] = 9.0
			else:
				reset(person)

func _pose(city, person: Node3D, state: Injury, progress: float) -> void:
	var t := state.elapsed
	var pose := state.pose
	pose.age = t
	pose.influence = smoothstep(0.0, 0.17, t) * (1.0 - smoothstep(0.62, 1.0, progress))
	pose.bracing = 1.0 - smoothstep(0.08, 0.34, t)
	var floor_y := maxf(0.023, city.wet_footstep_height(person.position))
	pose.shadow.position.y = floor_y + 0.009
	var angle := 0.0
	var height := STANDING
	person.rotation.y = lerp_angle(state.yaw, state.heading, smoothstep(0.0, 0.29, t))
	if state.flight == 0.0:
		angle = 0.24 * sin(7.3 * minf(t, 0.43)) * (1.0 - progress)
		pose.influence *= 0.6
	elif t < state.flight:
		var phase := t / state.flight
		pose.curl = sin(phase * PI)
		angle = state.rotation * phase
		height += state.lift * t - 0.5 * GRAVITY * t * t
		height = maxf(height, LYING + (STANDING - LYING) * absf(cos(angle)))
	else:
		var bounce := sin(PI * clampf((t - state.flight) / 0.28, 0.0, 1.0)) * state.strength
		var up := smoothstep(0.02, 0.87, progress)
		pose.curl = 0.28 * bounce
		pose.crouch = smoothstep(0.0, 0.36, progress) * (1.0 - smoothstep(0.37, 0.95, progress))
		angle = (PI * 0.5 - 0.09 * bounce) * (1.0 - up)
		pose.rise = progress
		height = LYING + 0.13 * bounce + (STANDING - LYING) * smoothstep(0.29, 0.92, progress)
		height += 0.005 * sin(t * 3.5) * (1.0 - up)
	var roll := Basis(Vector3.RIGHT, angle)
	var pivot := Vector3.UP * (height + floor_y - 0.023)
	# The distant walker is a sibling with its own scale and forward axis.
	# Both bodies must rotate about the same hip through the entire fall.
	var fall := Transform3D(roll, pivot - roll.y * STANDING)
	state.model.transform = fall * state.rest
	if state.street_view:
		state.street_view.transform = Transform3D(roll * state.street_basis, state.model.position)
	var cloth: ShaderMaterial = person.get_meta("clothing")
	cloth.set_shader_parameter("shock", 1.0 - smoothstep(0.09, 0.33, t))
	cloth.set_shader_parameter("grimace", smoothstep(0.09, 0.32, t) * (1.0 - progress))

func _release(person: Node3D) -> void:
	var state: Injury = active[person]
	state.pose.influence = 0.0
	state.pose.shadow.material_override = state.patch
	state.pose.queue_free()
	state.model.transform = state.rest
	state.model.position.y = state.pose.shadow.position.y - 0.032
	if state.street_view:
		state.street_view.transform = Transform3D(state.street_basis, state.model.position)
	person.remove_meta("injured")
	var cloth: ShaderMaterial = person.get_meta("clothing")
	cloth.set_shader_parameter("shock", 0.0)
	cloth.set_shader_parameter("grimace", 0.0)
	active.erase(person)

# Island actors are reused, so clear the whole performance before reassignment.
func reset(person: Node3D) -> void:
	if active.has(person):
		_release(person)
	fading.erase(person)
	if person.has_meta("injury_damage"):
		person.remove_meta("injury_damage")
		person.remove_meta("injury_health")
		person.get_meta("clothing").set_shader_parameter("injury", 0.0)
