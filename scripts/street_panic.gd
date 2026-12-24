extends Node3D

# Watch for a crossing time rather than a radial proximity. A parked car or
# a car leaving the crossing should not send the sidewalk running.
const Residents := preload("res://scripts/citizen_rig.gd")
const SHOUTS := [
	preload("res://assets/panic/cry.wav"),
	preload("res://assets/panic/shriek.wav"),
	preload("res://assets/panic/whoa.wav"),
	preload("res://assets/panic/protest.wav"),
	preload("res://assets/panic/alarm.wav"),
	preload("res://assets/panic/howl.wav"),
	preload("res://assets/panic/squeal.wav"),
	preload("res://assets/panic/yelp.wav"),
]
const GASPS := [
	preload("res://assets/panic/gasp.wav"),
	preload("res://assets/panic/startle.wav"),
	preload("res://assets/panic/shock.wav"),
	preload("res://assets/panic/grunt.wav"),
]
const MAX_VOICES := 4
const ALERT_SPEED := 4.2

class Flinch extends Residents.Take:
	var turn := 1.0
	func _process_modification_with_delta(_delta: float) -> void:
		var rig := get_skeleton()
		var push := smoothstep(0.16,0.48,age)
		var swing := sin(age*17.0)*push
		_aim(rig,"Spine","Spine1",Vector3(turn*0.16,1.0,-0.19+0.47*push))
		_aim(rig,"Head","HeadTop_End",Vector3(turn*0.19,1.0,-0.35+0.45*push))
		# Shield the face briefly before resuming the running arm swing.
		_aim(rig,"LeftArm","LeftForeArm",Vector3(0.69,-0.34+turn*0.23,0.49+swing*0.40))
		_aim(rig,"RightArm","RightForeArm",Vector3(-0.69,-0.34-turn*0.23,0.49-swing*0.40))
		_aim(rig,"LeftForeArm","LeftHand",Vector3(-0.40,1.0,0.16+push*0.4))
		_aim(rig,"RightForeArm","RightHand",Vector3(0.40,1.0,0.16+push*0.4))

class Escape:
	var pose: Flinch
	var age := 0.0
	var delay := 0.0
	var side := Vector3.ZERO
	var source := Vector3.ZERO
	var direction := Vector3.ZERO
	var pace := 0.0
	var velocity := Vector3.ZERO
	var duration := 0.0
	var yelled := false
	var danger := 0.0
	var stuck := 0.0

var active: Dictionary[Node3D,Escape] = {}
var _voices: Array[AudioStreamPlayer3D] = []
var _owners: Array[Node3D] = []
var _cursor := 0
var _clock := 0.0
var _last_cry := -1.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 63841
	for i in MAX_VOICES:
		var voice := AudioStreamPlayer3D.new()
		voice.unit_size = 10.0
		voice.max_distance = 42.0
		voice.max_db = -4.5
		voice.attenuation_filter_cutoff_hz = 7100.0
		add_child(voice)
		_voices.append(voice)
		_owners.append(null)

func is_active(person: Node3D) -> bool:
	return active.has(person)

func _release(person: Node3D) -> void:
	if active.has(person):
		var escape := active[person]
		active.erase(person)
		if is_instance_valid(escape.pose):
			escape.pose.influence = 0.0
			escape.pose.queue_free()
		person.rotation.z = 0.0
		if not person.has_meta("injured"):
			person.get_meta("clothing").set_shader_parameter("shock",0.0)

func reset(person: Node3D) -> void:
	_release(person)
	if person.has_meta("shout_at"):
		person.remove_meta("shout_at")
	for i in _owners.size():
		if _owners[i] == person:
			_voices[i].stop()
			_owners[i] = null

func impact(person: Node3D, speed: float) -> void:
	_release(person)
	_cry(person,speed,true)

func _cry(person: Node3D, speed: float, hit: bool) -> void:
	# Let an existing scream carry across contact instead of doubling it.
	var elapsed := _clock - float(person.get_meta("shout_at",-10.0))
	if elapsed < (0.68 if hit else 3.5) or _clock-_last_cry < (0.055 if hit else 0.14):
		return
	var id := int(person.get_meta("index"))
	var kind := int(person.get_meta("clothing").get_shader_parameter("wardrobe"))
	var register: int = [2,3,1,0,2,1,1,2][clampi(kind,0,7)]
	var strong := speed >= (6.0 if hit else 9.5)
	var stream: AudioStreamWAV
	if strong:
		var take := register*2+_rng.randi_range(0,1)
		if take == int(person.get_meta("last_shout",-1)):
			take = take ^ 1
		person.set_meta("last_shout",take)
		stream = SHOUTS[take]
	else:
		stream = GASPS[register if not hit else 3]
	var index := _owners.find(person)
	if index < 0:
		index = _cursor
		_cursor = (_cursor+1)%MAX_VOICES
	var voice := _voices[index]
	_owners[index] = person
	voice.stream = stream
	voice.position = person.position+Vector3.UP*1.54
	voice.pitch_scale = (0.91 if register==3 else 0.97) + float(posmod(id*3,7))*0.017 + _rng.randf_range(-0.036,0.036)
	voice.volume_db = (-8.5 if hit else -10.2) - (2.4 if register==3 else 0.0) - (0.0 if strong else 2.0)
	voice.play()
	person.set_meta("shout_at",_clock)
	_last_cry = _clock

func advance(game, dt: float) -> void:
	if dt <= 0.0:
		return
	_clock += dt
	for i in _voices.size():
		if is_instance_valid(_owners[i]) and _voices[i].playing:
			_voices[i].position = _owners[i].position+Vector3.UP*1.43
		else:
			_owners[i] = null
	if game.current_car != null:
		var car: Node3D = game.current_car
		var velocity := -car.basis.z*float(car.get_meta("speed",0.0))
		velocity += car.basis.x*float(car.get_meta("side_speed",0.0))
		_watch(game,car,velocity,float(car.get_meta("yaw_rate",0.0)))
	for unit in game.pursuit.team:
		var cruiser:Node3D=unit.car
		if cruiser.visible:_watch(game,cruiser,-cruiser.basis.z*float(cruiser.get_meta("road_speed",0.0)),0.0)
	for car: Node3D in game.rollovers.active.keys():
		if is_instance_valid(car):
			_watch(game,car,car.get_meta("wake_velocity",Vector3.ZERO),0.0)
	for entry: Variant in active.keys():
		if not is_instance_valid(entry):
			active.erase(entry)
			continue
		var person: Node3D = entry
		if not person.visible or game.injuries.is_active(person) or person not in game.people:
			reset(person)
			continue
		_step(game,person,active[person],dt)

func _watch(game, car: Node3D, velocity: Vector3, yaw: float) -> void:
	var speed := velocity.length()
	if speed < ALERT_SPEED:
		return
	var forward := velocity/speed
	var half_width: float = game.city.vehicle_half_width(car)
	var reach := minf(30.0,3.0+speed*1.15)
	for person: Node3D in game.people:
		var offset := person.position-car.position
		if offset.length_squared()>reach*reach or not person.visible or active.has(person) or game.injuries.is_active(person):
			continue
		if game.wedding.active and game.mission==0 and int(person.get_meta("index"))<4:
			continue
		var walk: Vector3 = person.get_meta("walk_velocity",Vector3.ZERO)
		var closing := speed-walk.dot(forward)
		var distance := offset.dot(forward)
		if distance < 1.2 or closing < 2.0:
			continue
		var t := maxf(0.0,(distance-2.53)/closing)
		var id := int(person.get_meta("index"))
		if t>0.86+float(posmod(id*7,11))*0.026:
			continue
		# First-order circular arc prediction. A car drifting broadside
		# exposes more of its length than one travelling straight ahead.
		var axis := forward.rotated(Vector3.UP,clampf(yaw*t*0.49,-0.61,0.61))
		var right := axis.cross(Vector3.UP)
		var lateral := offset.dot(right)
		var across := lateral+clampf(walk.dot(right),-2.2,2.2)*t
		var clearance := half_width+0.76+1.4*absf(car.basis.z.dot(right))
		# A fast, close pass draws the eyes before it calls for a full
		# evasive step. Do not trigger a cry or disturb the walking path.
		if absf(across)>clearance:
			if speed>9. and t<.85 and absf(across)<clearance+2. and person.has_meta("portrait") and game._street_visible(car.position,person.position,1.25):
				var listener = person.get_meta("portrait").listener
				if listener:listener.glance(car.position+Vector3.UP*1.18,.29)
			continue
		if not game._street_visible(car.position,person.position,1.25):
			continue
		var side := signf(lateral) if absf(lateral)>0.12 else (1.0 if id%2==0 else -1.0)
		var escape := Escape.new()
		escape.side = right*side
		escape.source = car.position
		escape.direction = _path(game,person,escape.side,axis,absf(lateral))
		escape.danger = speed
		escape.pace = 4.42+0.14*float(posmod(id*7,6))
		escape.velocity = walk
		escape.delay = 0.115+0.018*float(posmod(id*5,7))
		escape.duration = escape.delay + clampf(t+0.22,0.71,1.15)
		active[person] = escape
		var model: Node3D = person.get_meta("actor_model")
		var rig: Skeleton3D = model.find_children("*","Skeleton3D",true,false)[0]
		escape.pose = Flinch.new()
		escape.pose.influence = 0.0
		escape.pose.turn = side
		rig.add_child(escape.pose)
		person.set_meta("deferred_move",0.0)

func _path(game, person: Node3D, side: Vector3, forward: Vector3, gap: float) -> Vector3:
	# Probe both escape routes and diagonals. Prefer the closer curb unless
	# a street fixture, vehicle or other pedestrian cuts off the way.
	var best := side
	var score := -INF
	for x: float in [1.0,-1.0]:
		for z: float in [0.0,0.69,-0.69]:
			var choice := (side*x+forward*z).normalized()
			var here := person.position
			for step in 5:
				var dest: Vector3 = game.city.slide(here,choice*0.54,0.35,game.vehicle_obstacles)
				if not game._crowd_clear(person,here,dest) or dest.distance_squared_to(here)<0.04:
					break
				here = dest
			var distance := (here-person.position).dot(side)
			var value := absf(gap+distance) - 0.18*absf(z) - (0.25 if x<0.0 else 0.0)
			if value>score:
				score = value
				best = choice
			if distance>2.6:
				return choice
	return best

func _step(game, person: Node3D, escape: Escape, dt: float) -> void:
	escape.age += dt
	var run := escape.age-escape.delay
	if not escape.yelled and run>=-0.052:
		_cry(person,escape.danger,false)
		escape.yelled = person.has_meta("shout_at") and _clock-float(person.get_meta("shout_at"))<0.6
	var from := person.position
	var pace := escape.pace*(0.93 if game.city.wet else 1.0)
	pace *= 1.0-smoothstep(escape.duration-0.31,escape.duration,escape.age)
	var desired := escape.direction*pace if run>0.0 else Vector3.ZERO
	escape.velocity = escape.velocity.move_toward(desired,dt*(13.5 if game.city.wet else 17.0))
	var movement := escape.velocity*minf(dt,0.12)
	person.position = game._pedestrian_step(from,movement,person)
	var delta := person.position-from
	if delta.length_squared()<movement.length_squared()*0.12 and run>0.0:
		escape.stuck += dt
		if escape.stuck>0.10:
			escape.direction = _path(game,person,escape.side,Vector3.UP.cross(escape.side),0.56)
			escape.stuck = 0.0
	person.set_meta("walk_velocity",delta/dt)
	var animation: AnimationPlayer = person.get_meta("animation")
	animation.active = true
	var moving := delta.length()/dt
	game.art.animate(person,.92 if moving>.7 else 0.,moving)
	var facing := from.direction_to(escape.source) if run<0.0 else escape.direction
	person.rotation.y = lerp_angle(person.rotation.y,atan2(-facing.x,-facing.z),1.0-exp(-dt*14.0))
	person.rotation.z = lerpf(person.rotation.z,0.11*escape.pose.turn*(1.0-smoothstep(0.10,0.44,run)),1.0-exp(-dt*15.0))
	escape.pose.age = escape.age
	escape.pose.influence = smoothstep(0.0,0.13,escape.age)*(1.0-smoothstep(0.18,0.55,run))
	person.get_meta("clothing").set_shader_parameter("shock",1.0-smoothstep(0.26,0.73,run))
	if moving>0.35:
		game.wet_footsteps.step(person,from,game.city)
	if escape.age>=escape.duration:
		_release(person)
