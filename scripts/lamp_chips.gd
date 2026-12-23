extends RefCounted

# A handful of small pieces leave each lens exactly once, at the moment
# it fails. They share a single world-space draw and a short lifetime.
const LIMIT := 48
class Chip:
	var at: Vector3
	var velocity: Vector3
	var tint: Color
	var spin: Vector3
	var size: Vector3
	var age := 0.0
	var life := 1.2

var chips: Array[Chip] = []
var batch: MultiMesh
var rng := RandomNumberGenerator.new()

func _init() -> void:
	rng.seed = 7913

func _setup(game: Node3D) -> void:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.15
	material.metallic = 0.37
	material.emission_enabled = true
	material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	material.emission = Color(0.10,0.12,0.14)
	var shard := PrismMesh.new()
	shard.left_to_right = 0.68
	shard.material = material
	batch = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = shard
	batch.instance_count = LIMIT
	batch.visible_instance_count = 0
	var dust := MultiMeshInstance3D.new()
	dust.name = "LensFragments"
	dust.multimesh = batch
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.add_child(dust)

func scatter(car: Node3D, at: Vector3) -> void:
	var speed: float = car.get_meta("speed",0.0)
	var speed_world: Vector3 = car.get_meta("wake_velocity",Vector3.ZERO)
	if absf(speed)>0.1:
		speed_world = -car.basis.z*speed
	for i in mini(7,LIMIT-chips.size()):
		var chip := Chip.new()
		chip.at = car.global_transform*at
		var vx := signf(at.x)*rng.randf_range(0.65,3.62)
		var vy := rng.randf_range(0.44,3.73)
		var vz := signf(at.z)*rng.randf_range(-1.8,1.93)
		chip.velocity = car.global_basis*Vector3(vx,vy,vz)+speed_world*0.21
		chip.size = Vector3(rng.randf_range(0.032,0.094),0.007,rng.randf_range(0.026,0.073))
		chip.tint = Color("da2635") if at.z>0.0 and i%3 else Color("b0dfe7")
		chip.spin = Vector3(18.3,vx*1.71,vy*8.0)
		chip.life = rng.randf_range(1.18,2.45)
		chips.append(chip)

func advance(game: Node3D, delta: float) -> void:
	if chips.is_empty():
		return
	if not batch:
		_setup(game)
	var count := 0
	for chip in chips:
		chip.age += delta
		if chip.age >= chip.life:
			continue
		chip.at += chip.velocity*delta
		chip.velocity.y -= 11.7*delta
		if chip.at.y < 0.10:
			var ground := 0.033
			if game.city.has_method("wet_footstep_height"):
				ground = maxf(ground,game.city.wet_footstep_height(chip.at)+0.009)
			if chip.at.y <= ground:
				chip.at.y = ground
				chip.velocity *= Vector3(0.60,-0.37,0.60)
				if chip.velocity.y < 0.54:
					chip.spin = Vector3.ZERO
					chip.velocity = Vector3.ZERO
		var size := chip.size*smoothstep(0.0,0.29,chip.life-chip.age)
		var turn := Basis.from_euler(chip.spin*chip.age)*Basis.from_scale(size)
		batch.set_instance_transform(count,Transform3D(turn,chip.at))
		batch.set_instance_color(count,chip.tint)
		chips[count] = chip
		count += 1
	chips.resize(count)
	batch.visible_instance_count = count
