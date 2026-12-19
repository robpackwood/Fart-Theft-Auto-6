extends Node3D

# A single bounded draw for spray, contact spatters and the trail after landing.
# Droplets keep their direction of travel when they flatten against the street.
const LIMIT := 256
const RATE := 22050

class Drop:
	var position: Vector3
	var velocity: Vector3
	var radius: float
	var ground := false
	var shape: Basis
	var life := 18.0

var blood := true
var drops: Array[Drop] = []
var batch := MultiMesh.new()
var rng := RandomNumberGenerator.new()
var sound := AudioStreamWAV.new()

func _ready() -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/impact_spatter.gdshader")
	var bead := SphereMesh.new()
	bead.radial_segments = 9
	bead.rings = 4
	bead.material = material
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = bead
	batch.instance_count = LIMIT
	batch.visible_instance_count = 0
	var mesh := MultiMeshInstance3D.new()
	mesh.multimesh = batch
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	_make_thud()

func _make_thud() -> void:
	# Short cloth snap above a bass note that drops rapidly in pitch.
	var pcm := PackedByteArray()
	pcm.resize(2 * int(RATE * 0.30))
	var hiss := 0.0
	var phase := 0.0
	for i in pcm.size() / 2:
		var t := float(i) / RATE
		hiss = lerpf(hiss, rng.randf_range(-1.0, 1.0), 0.42)
		phase += TAU * (56.0 + 132.0 * exp(-32.0 * t)) / RATE
		var pulse := sin(phase) * 0.65 * exp(-17.0 * t) + hiss * 0.72 * exp(-30.0 * t)
		pcm.encode_s16(2 * i, int(clampf(pulse, -1.0, 1.0) * 31000.0))
	sound.mix_rate = RATE
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.data = pcm

func thud(at: Vector3, strength: float) -> void:
	var voice := AudioStreamPlayer3D.new()
	voice.stream = sound
	voice.position = at+Vector3.UP*Relief.ground(at)
	voice.unit_size = 9.0
	voice.max_distance = 35.0
	voice.pitch_scale = rng.randf_range(1.04, 1.19) - strength * 0.28
	voice.volume_db = -7.0 + strength * 6.0
	add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()

func _drop(at: Vector3, velocity: Vector3, radius: float) -> Drop:
	if drops.size() == LIMIT:
		drops.pop_front()
	var drop := Drop.new()
	drop.position = at
	drop.velocity = velocity
	drop.radius = radius
	drops.append(drop)
	return drop

func spray(at: Vector3, direction: Vector3, strength: float) -> void:
	if not blood:
		return
	var across := direction.cross(Vector3.UP)
	for i in 10 + int(24.0 * strength):
		var velocity := direction * rng.randf_range(-1.1, 2.6 + strength * 5.0)
		velocity += across * rng.randf_range(-2.9, 2.9)
		velocity.y = rng.randf_range(-2.0, 2.7 + 2.1 * strength)
		_drop(at + across * rng.randf_range(-0.15, 0.15), velocity, rng.randf_range(0.012, 0.046) * (0.65 + 0.5 * strength))

func land(city, at: Vector3, motion: Vector3, strength: float) -> void:
	thud(at, strength * 0.54)
	if not blood:
		return
	var forward := motion.normalized()
	var across := forward.cross(Vector3.UP)
	var skid := motion.length_squared() / 21.0
	var start := at + forward * (0.18 + 0.85 * skid)
	for i in 5 + int(strength * 11.0):
		var offset := forward * rng.randf_range(-0.15 - 0.34 * skid, 0.45) + across * rng.randf_range(-0.19, 0.19)
		var radius := (0.16 if i < 2 else rng.randf_range(0.024, 0.078)) * (0.48 + strength * 0.75)
		_settle(city, _drop(start + offset, motion, radius))

const Relief:=preload("res://scripts/relief.gd")

func _settle(city, drop: Drop) -> void:
	drop.ground = true
	drop.position.y = maxf(0.023, city.wet_footstep_height(drop.position)) + 0.005
	var yaw := atan2(drop.velocity.x, drop.velocity.z)
	var drag := minf(4.1, 1.4 + Vector2(drop.velocity.x, drop.velocity.z).length() * 0.47)
	drop.shape = Relief.tangent(yaw,Relief.gradient(Vector2(drop.position.x,drop.position.z))) * Basis.from_scale(Vector3(drop.radius * 1.85, 0.005, drop.radius * drag))

func advance(city, delta: float) -> void:
	if drops.is_empty():
		return
	var count := 0
	for drop in drops:
		drop.life -= delta * (2.7 if city.wet else 1.0)
		if drop.life <= 0.0:
			continue
		if not drop.ground:
			drop.position += drop.velocity * delta
			drop.velocity.y -= 15.0 * delta
			if drop.position.y <= maxf(0.023, city.wet_footstep_height(drop.position)) + 0.005:
				_settle(city, drop)
			else:
				var aim := Basis(Quaternion(Vector3.BACK, drop.velocity.normalized()))
				drop.shape = aim * Basis.from_scale(Vector3(1.6, 1.6, 2.0 + drop.velocity.length() * 0.49) * drop.radius)
		var amount := clampf(drop.life * 0.42, 0.001, 1.0)
		batch.set_instance_color(count, Color(drop.life / 18.0, float(drop.ground), 0.0))
		batch.set_instance_transform(count, Transform3D(drop.shape.scaled(Vector3.ONE * amount), drop.position+Vector3.UP*Relief.ground(drop.position)))
		drops[count] = drop
		count += 1
	drops.resize(count)
	batch.visible_instance_count = count
