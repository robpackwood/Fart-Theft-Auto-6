extends RefCounted

# Horizontal coordinates stay in street space so pedestrians, pickups, routes
# and cars agree. Heights are metres above the street, speeds metres/second.
const GRAVITY := 17.8
const JOG := 4.92
const Stride := preload("res://scripts/stride.gd")
const RUN := Stride.SPRINT
var velocity := Vector3.ZERO
var lift_speed := 0.0
var height := 0.0
var flight := false
var phase := 0.54 * PI
var contact := false
var left := false
var impact := 0.0
var compression := 0.0
var spring := 0.0
var load := Vector3.ZERO
var speed := 0.0
var ground := 0.0
var footfalls := 0

# Each puff buys a short surge. Keep it separate from launches and the
# fixed-speed Gas Dash course. Stopping burns the remainder, never a refill.
const BURST_SECONDS := 0.85
const BURST_COST := 5.0
var burst := 0.0
var rest := 0.0
var winded := false

func reset() -> void:
	burst = 0.0
	rest = 0.0
	winded = false
	velocity = Vector3.ZERO
	load = Vector3.ZERO
	speed = 0.0
	lift_speed = 0.0
	height = 0.0
	ground = 0.0
	compression = 0.0
	spring = 0.0
	impact = 0.0
	flight = false
	phase = 0.54 * PI
	contact = false

func launch(direction: Vector3, duration: float, race: bool) -> void:
	lift_speed = GRAVITY * duration * 0.5
	height = ground
	flight = true
	if direction.length_squared() > 0.01:
		# Carry horizontal momentum, adding a short burst in the chosen direction.
		var axis := direction.normalized()
		var push := clampf(8.9 - velocity.dot(axis), 3.35, 8.9)
		velocity = (velocity + axis * push).limit_length(11.65)
	if race:
		velocity.z = -11.5

func travel(move: Vector2, sprint: bool, race: bool, grip: float, dt: float, launch_time: float) -> Vector3:
	contact = false
	impact = 0.0
	var axis := Vector3(move.x,0.0,move.y)
	if launch_time > 0.0 and not flight:
		launch(axis,launch_time,race)
	var goal := axis * (RUN if sprint else JOG)
	if sprint and not race and burst > 0.0:
		goal *= 1.0 + 0.19 * smoothstep(0.3, BURST_SECONDS, burst)
	var distance := Vector3.ZERO
	var start := velocity
	var count := maxi(1,ceili(dt * 120.0))
	var h := dt / count
	for i in count:
		var before := velocity
		if flight:
			height += h * (lift_speed - 0.5 * GRAVITY * h)
			lift_speed -= GRAVITY * h
			# Smaller authority in the air. A launched body cannot stop on a dime.
			if race:
				velocity.x = move_toward(velocity.x,goal.x,20.5*h)
				velocity.z *= exp(-0.20*h)
			elif axis.length_squared() > 0.01:
				velocity = velocity.move_toward(axis * (10.6 if sprint else 8.65),h * 10.0)
			else:
				velocity *= exp(-0.64*h)
		else:
			var braking := goal.dot(velocity) <= 0.0 or goal.length_squared() < velocity.length_squared()
			var limit := 36.5 if braking else 29.0
			if race:
				velocity.x = move_toward(velocity.x,goal.x,31.0*h)
				velocity.z = move_toward(velocity.z,goal.z,38.0*h)
			else:
				velocity = velocity.move_toward(goal,h * limit * grip)
		distance += (velocity+before) * (0.5*h)
		spring += (-215.0*compression - 19.5*spring) * h
		compression += spring * h
	var accel := (velocity-start) / maxf(dt,0.001)
	load = load.lerp(accel.limit_length(27),1.0-exp(-dt*11.0))
	return distance

func resolve(requested: Vector3, moved: Vector3, floor_height: float, dt: float) -> void:
	# Dissipate the blocked component. Retain motion along the obstacle.
	for i in [0,2]:
		if absf(requested[i]) > 0.00001 and absf(moved[i]) < absf(requested[i])*0.87:
			velocity[i] *= clampf(moved[i]/requested[i],0.0,1.0)
	speed = moved.length()/maxf(dt,0.001)
	ground = floor_height
	if flight:
		if height > ground or lift_speed > 0.0:
			return
		impact = -lift_speed
		lift_speed = 0.0
		spring = minf(impact*0.48,4.0)
		flight = false
		phase = PI if phase > PI else 0.0
		contact = true
	else:
		# One half-cycle per footfall, shared by the skeleton, audio and puddles.
		var step_size := Stride.length_at(speed)
		var delta_phase := moved.length()*PI/step_size
		contact = fposmod(phase,PI)+delta_phase >= PI
		phase = fposmod(phase+delta_phase,TAU)
	height = ground
	if contact:
		footfalls += 1
		left = phase < PI
