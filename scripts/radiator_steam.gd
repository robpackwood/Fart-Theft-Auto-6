extends RefCounted

# Nearby damaged engines all feed the same world-space batch. Turbulence
# carries the vapor over the hood. In motion it disperses in the wake.
const MAX_PUFFS := 100
class Puff:
	var source: Node3D
	var position: Vector3
	var velocity: Vector3
	var opacity: float
	var phase: float
	var size: float
	var age := 0.0
	var lifetime: float

var puffs: Array[Puff] = []
var batch: MultiMesh
var material: ShaderMaterial
var rng := RandomNumberGenerator.new()
var dark := false

func _setup(game: Node3D) -> void:
	rng.seed = 6023
	var mesh := QuadMesh.new()
	material = ShaderMaterial.new()
	material.shader = preload("res://scripts/radiator_steam.gdshader")
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		material.set_shader_parameter("particle_volume",load("res://assets/detail/condensate.res"))
	mesh.material = material
	batch = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = mesh
	batch.instance_count = MAX_PUFFS
	batch.visible_instance_count = 0
	var cloud := MultiMeshInstance3D.new()
	cloud.name = "RadiatorVapor"
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloud.extra_cull_margin = 3.0
	cloud.multimesh = batch
	game.add_child(cloud)

func vent(game: Node3D, car: Node3D, local_x: float, pressure: float, speed: float) -> void:
	if puffs.size() >= MAX_PUFFS:
		return
	if not batch:
		_setup(game)
	var puff := Puff.new()
	puff.source = car
	var side := signf(local_x+0.001)
	if absf(local_x) < 0.30:
		side = 1.0 if rng.randf() < 0.5 else -1.0
	var across := rng.randf_range(0.49,0.78)*side
	puff.position = car.position+car.basis*Vector3(across,1.03,-1.77*float(car.get_meta("length_ratio",1.)))
	var airflow := clampf(absf(speed)*0.075,0.0,1.0)
	var sideways := side*rng.randf_range(0.32,1.03)*(1.0+airflow)
	puff.velocity = car.basis*Vector3(sideways,1.74 + pressure*0.67 + rng.randf_range(-0.33,0.50),-0.81*speed)
	puff.opacity = minf(0.66,0.56*pressure)*(1.0-0.24*airflow)
	puff.phase = rng.randf_range(0.0,600.0)
	puff.size = rng.randf_range(1.75,2.45)
	puff.lifetime = rng.randf_range(1.03,1.64)*(1.0-0.27*airflow)
	puffs.append(puff)

func clear(car: Node3D) -> void:
	for i in range(puffs.size()-1,-1,-1):
		if puffs[i].source == car:
			puffs.remove_at(i)
	if batch and puffs.is_empty():
		batch.visible_instance_count = 0

func advance(game: Node3D, delta: float) -> void:
	if puffs.is_empty():
		return
	if dark != game.city.night:
		dark = game.city.night
		material.set_shader_parameter("night",dark)
	var count := 0
	var wind: Vector3 = game.wind
	var drag := 1.0-exp(-1.63*delta)
	for puff in puffs:
		puff.age += delta
		if puff.age >= puff.lifetime or not is_instance_valid(puff.source):
			continue
		var t := puff.age/puff.lifetime
		puff.position += puff.velocity*delta
		puff.velocity = puff.velocity.lerp(wind+Vector3.UP*1.47,drag)
		var amount := puff.opacity*(1.0-smoothstep(0.10,1.0,t))
		var diameter := 0.31+puff.size*sqrt(t)
		batch.set_instance_transform(count,Transform3D(Basis.IDENTITY,puff.position))
		batch.set_instance_custom_data(count,Color(amount,puff.phase,t,diameter))
		puffs[count] = puff
		count += 1
	puffs.resize(count)
	batch.visible_instance_count = count
