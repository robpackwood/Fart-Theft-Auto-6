extends Node3D

const LIFE := 2.8
const SHADER := preload("res://scripts/gas_plume.gdshader")
static var quad := QuadMesh.new()
var life := LIFE
var visual_only := false
var release_velocity := Vector3.ZERO
# Keep a horizontal footprint for visibility queries. Each billow entrains
# the surrounding air and rises as its initial jet dissipates.
var lift := 0.0
var buoyancy := 0.0
var current := Vector3.ZERO
var eddy := Vector3.ZERO
var strength := 1.0
var puffs: Array[MeshInstance3D] = []

static func bind_cloud(surface:ShaderMaterial)->void:
	surface.set_shader_parameter("wisps",preload("res://assets/materials/vapor.res"))
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		surface.set_shader_parameter("particle_volume",load("res://assets/detail/billow.res"))

func _ready() -> void:
	for i in 7:
		var puff := MeshInstance3D.new()
		puff.mesh = quad
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var surface := ShaderMaterial.new()
		surface.shader = SHADER
		bind_cloud(surface)
		surface.set_shader_parameter("phase", float(i) * 13.12)
		surface.set_shader_parameter("strength", strength)
		puff.material_override = surface
		add_child(puff)
		puffs.append(puff)

func restart()->void:
	life=LIFE
	visual_only=false
	release_velocity=Vector3.ZERO
	lift=0.
	buoyancy=0.
	current=Vector3.ZERO
	eddy=Vector3.ZERO
	strength=1.
	transform=Transform3D.IDENTITY
	show()

func drift(delta: float, breeze: Vector3, city: Node3D, camera: Camera3D, decay_rate: float = 1.0, open_air := false) -> void:
	life -= delta * decay_rate
	var steps := maxi(1,ceili(delta*60.0))
	var h := delta/steps
	for step in steps:
		var last := current + release_velocity
		current = current.lerp(breeze,1.0-exp(-h*5.2))
		release_velocity *= exp(-h*1.82)
		var jet := current + release_velocity
		var move := (last+jet)*(0.5*h)
		var before := position
		position = before + move if open_air else city.slide(before,move,0.0)
		# Shelter from buildings. Roll the blocked flow back up the wall.
		var blocked := move-(position-before)
		var rise := strength*0.49 + blocked.length()/maxf(h,0.001)*0.42
		buoyancy = lerpf(buoyancy,rise,1.0-exp(-h*3.8))
		lift += buoyancy*h
		eddy = eddy.lerp(jet.cross(Vector3.UP),1.0-exp(-h*3.0))
	var airflow := current + release_velocity + Vector3.UP*buoyancy
	var age := clampf(1.0 - life / LIFE, 0.0, 1.0)
	var view_airflow := camera.global_basis.inverse() * airflow
	var screen_airflow := Vector2(view_airflow.x, -view_airflow.y).limit_length(2.0) * 0.5
	var view_light: Vector3 = camera.global_basis.inverse() * city.sun.global_basis.z
	var screen_light := Vector2(view_light.x, -view_light.y).limit_length()
	var daylight := 0.48 if city.night else (0.76 if city.wet else 1.0)
	for i in puffs.size():
		var puff := puffs[i]
		var phase := float(i) * 2.39996
		var spread := 0.24 + smoothstep(0.0,0.17,age) * 0.21 + age * 0.98
		var curl := phase + age * (0.68 + 0.07 * i)
		var drift_offset := airflow * age * float(i) * 0.045
		var rise := Vector3.UP * (0.49 + lift + sin(phase+age*2.1) * (0.26+age*0.29))
		var branch := Vector3(cos(curl) * spread, 0, sin(curl) * spread) + drift_offset
		branch += eddy * (sin(curl + age*6.0)*0.21*age)
		var origin := global_position + rise
		var limited: Vector3 = origin + branch if open_air else city.camera_clearance(origin, origin + branch)
		puff.position = to_local(limited)
		puff.quaternion = camera.quaternion
		var spread_fraction := clampf(origin.distance_to(limited) / maxf(branch.length(), 0.01), 0.0, 1.0)
		puff.scale = Vector3.ONE * (0.62 + smoothstep(0.0,0.12,age) * 0.51 + age * 0.87 + 0.21 * cos(phase)) * lerpf(0.64, 1.0, spread_fraction)
		if age==0.0 or age<=delta*decay_rate/LIFE+.001:
			puff.material_override.set_shader_parameter("strength",strength)
		puff.material_override.set_shader_parameter("age", age)
		puff.material_override.set_shader_parameter("airflow", screen_airflow)
		puff.material_override.set_shader_parameter("light_direction", screen_light)
		puff.material_override.set_shader_parameter("light_tint", city.sun.light_color)
		puff.material_override.set_shader_parameter("daylight", daylight)
