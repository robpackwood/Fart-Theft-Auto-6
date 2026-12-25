extends SceneTree

# Front, three-quarter and close lip views on the production head.
# Copy into tests/ and launch with --script and an isolated user profile.
const Portrait:=preload("res://scripts/portrait.gd")
const SIZE:=Vector2i(720,540)
var camera:=Camera3D.new()

func _initialize()->void:
	call_deferred("run")

func take(label:String)->void:
	for i in 5:await RenderingServer.frame_post_draw
	var frame:=root.get_texture().get_image()
	assert(frame.get_size()==SIZE)
	assert(frame.save_png("user://"+label+".png")==OK)

func run()->void:
	root.mode=Window.MODE_WINDOWED
	root.content_scale_size=SIZE
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	root.size=SIZE
	root.msaa_3d=Viewport.MSAA_4X
	var stage:=Node3D.new()
	root.add_child(stage)
	stage.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	var light:=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-30,-27,0)
	light.light_energy=.95
	stage.add_child(light)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("334766")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy=.63
	env.ambient_light_color=Color("ceddfa")
	camera.environment=env
	var face:=Portrait.new()
	var shirt:=ShaderMaterial.new()
	shirt.shader=preload("res://scripts/cartoon_hero.gdshader")
	face.attach(stage,shirt,-1,-1)
	face.cast_lead(false)
	face.set_process(false)
	var mat:=face.finish
	mat.set_shader_parameter("phase",.0)
	mat.set_shader_parameter("attention",Vector2.ZERO)
	mat.set_shader_parameter("reaction",Vector3.ZERO)
	mat.set_shader_parameter("pose_time",.65)
	RenderingServer.global_shader_parameter_set("gas_portrait_time",.65)
	for strength in [0,24,49,67,82,100,-1]:
		mat.set_shader_parameter("effort",Vector4(.0,.0,.245 if strength==24 else maxf(.0,strength*.01),.0))
		mat.set_shader_parameter("speech",Vector4(.6,.25,.0,.0) if strength<0 else Vector4.ZERO)
		camera.size=.266
		camera.position=Vector3(.0,.104,.78)
		camera.rotation=Vector3.ZERO
		await take("front-%d"%strength)
		camera.position=Vector3(.31,.023,.87)
		camera.look_at(Vector3(.0,.106,.041))
		await take("side-%d"%strength)
		camera.position=Vector3(.0,.044,.78)
		camera.rotation=Vector3.ZERO
		camera.size=.072
		await take("mouth-%d"%strength)
	print("PASS expression_views")
	quit()
