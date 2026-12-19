extends Node3D

const LightBar := preload("res://scripts/cruiser_lights.gd")
var lenses: MeshInstance3D
var glare: MeshInstance3D
var reflection: MeshInstance3D
var pulse := 0.
var wet := false
var offset:=0.
var red: OmniLight3D
var blue: OmniLight3D
var siren: AudioStreamPlayer3D
var reply:=AudioStreamPlayer3D.new()

func _ready() -> void:
	red = _light(-0.40, Color("ff4839"))
	blue = _light(0.40, Color("5294ff"))
	siren = AudioStreamPlayer3D.new()
	siren.stream = _wave()
	siren.unit_size = 6.0
	siren.max_distance = 57.0
	siren.volume_db = -14.0
	siren.max_db = -12.0
	add_child(siren)
	reply.unit_size=12.
	reply.max_distance=49.
	reply.volume_db=-8.
	add_child(reply)
	update(false, 0.0, false)

func setup_car(height:float,id:int,city:Node3D)->void:
	siren.pitch_scale=[1.,.824,1.19][id]
	siren.volume_db=-14. if id==0 else -19.
	offset=.237*id
	position.y=height-1.437
	lenses=_optics(LightBar.new().build(id,position.y),preload("res://scripts/cruiser_lights.gdshader"))
	var screen:=QuadMesh.new()
	screen.size=Vector2(2.15,1.11)
	glare=_optics(screen,preload("res://scripts/cruiser_halo.gdshader"))
	glare.position=LightBar.BASE
	glare.extra_cull_margin=1.3
	glare.hide()
	var patch:=PlaneMesh.new()
	patch.size=Vector2.ONE
	reflection=_optics(patch,preload("res://scripts/cruiser_reflection.gdshader"))
	reflection.position=LightBar.BASE
	reflection.extra_cull_margin=30.
	reflection.visibility_range_end=60.
	reflection.material_override.set_shader_parameter("height",LightBar.BASE.y+position.y)
	reflection.material_override.set_shader_parameter("grille",LightBar.GRILLE[id])
	city.rain_changed.connect(_weather.bind(city))
	_weather(city)

func _weather(city:Node3D)->void:
	wet=city.wet
	reflection.visible=wet and pulse!=0.

func _optics(mesh:Mesh,shader:Shader)->MeshInstance3D:
	var part:=MeshInstance3D.new()
	var finish:=ShaderMaterial.new()
	finish.shader=shader
	part.mesh=mesh
	part.material_override=finish
	part.visibility_range_end=77.
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part

func _light(side: float, tint: Color) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(side, 1.7, 0.12)
	lamp.omni_range = 11.0
	lamp.light_color = tint
	add_child(lamp)
	return lamp

func update(active: bool, time: float, suspended: bool) -> void:
	var first:=fposmod(time+offset,.68)<.34
	var next:=(-1. if first else 1.) if active and fposmod(time+offset,.17)<.123 else 0.
	if lenses and pulse!=next:
		pulse=next
		lenses.material_override.set_shader_parameter("pulse",pulse)
		glare.material_override.set_shader_parameter("pulse",pulse)
		reflection.material_override.set_shader_parameter("pulse",pulse)
		glare.visible=pulse!=0.
		reflection.visible=wet and pulse!=0.
	red.visible = active and first
	blue.visible = active and not first
	# Stop pending 3D playback as well as an already mixed stream. A pause
	# during the first physics tick can precede the first mix.
	if active and not suspended:
		if not siren.playing:siren.play(fposmod(time,1.4))
	else:
		if siren.playing:siren.stop()
		if reply.playing:reply.stop()

func sputter(sound:AudioStream)->void:
	reply.stream=sound
	reply.play()

func _wave() -> AudioStreamWAV:
	const RATE := 22050
	const PERIOD := 1.4
	var bytes := PackedByteArray()
	var size := roundi(RATE * PERIOD)
	bytes.resize(size * 2)
	for i in size:
		var t := float(i) / float(size)
		var phase := TAU * (980.0 * t - 58.0 * sin(TAU * t))
		var sample := (sin(phase) + sin(phase * 2.0) * 0.19) * 11000.0
		bytes.encode_s16(i * 2, roundi(sample))
	var clip := AudioStreamWAV.new()
	clip.data = bytes
	clip.mix_rate = RATE
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
	clip.loop_end = size
	return clip

