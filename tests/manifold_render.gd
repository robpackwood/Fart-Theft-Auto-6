extends SceneTree

# Read the rendering of a single moving density volume from side and back.
const Exhaust:=preload("res://scripts/manifold.gd")
var failed:=false
var fx:=Exhaust.new()
var scene:=Node3D.new()
var camera:=Camera3D.new()
var wall:=MeshInstance3D.new()

func _initialize()->void:
	if DisplayServer.get_name()=="headless":
		wall.free()
		camera.free()
		scene.free()
		quit(2)
		return
	call_deferred("run")

func check(ok:bool,what:String)->void:
	if not ok:
		failed=true
		push_error(what)

func energy(dt:float)->Vector3:
	fx.clouds.advance(dt)
	for frame in 5:await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	var weighted:=Vector2.ZERO
	var weight:=.0
	for y in range(0,image.get_height(),2):
		for x in range(0,image.get_width(),2):
			var amount:=maxf(.0,image.get_pixel(x,y).g-.004)
			weighted+=Vector2(x,y)*amount
			weight+=amount
	return Vector3(weighted.x/maxf(.0001,weight),weighted.y/maxf(.0001,weight),weight)

func puff()->void:
	fx.clouds.clear()
	fx.clouds.emit(Transform3D.IDENTITY,Vector3(.23,.0,.84))

func run()->void:
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(480,270)
	root.content_scale_size=root.size
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	root.add_child(scene)
	scene.add_child(camera)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color.BLACK
	camera.environment=env
	camera.fov=31.
	var black:=StandardMaterial3D.new()
	black.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color=Color.BLACK
	wall.mesh=BoxMesh.new()
	wall.mesh.size=Vector3(6.,5.,.05)
	wall.material_override=black
	wall.position=Vector3(0.,.18,1.06)
	scene.add_child(wall)
	wall.hide()
	fx.mount(scene)
	RenderingServer.global_shader_parameter_set("gas_sun",Vector4(.0,1.,.0,1.))
	camera.position=Vector3(-1.83,.173,.397)
	camera.look_at(Vector3(.0,.18,.36))
	puff()
	var fresh:=await energy(.113)
	var rising:=await energy(.276)
	var old:=await energy(.627)
	print("EXHAUST fresh ",fresh," rising ",rising," old ",old)
	check(fresh.z>1. and rising.z>.45 and old.z<.01,"Plume release or expiry")
	check(fresh.y>rising.y+11. and absf(rising.x-fresh.x)>39.,"3D expansion and rise from pipe")
	camera.position=Vector3(.0,.213,2.474)
	camera.look_at(Vector3(.0,.17,.017))
	puff()
	var calm:=await energy(.341)
	wall.show()
	var occluded:=await energy(.0)
	wall.hide()
	fx.material.set_shader_parameter("draft",Vector2(.78,.0))
	puff()
	var blown:=await energy(.341)
	print("EXHAUST stern ",calm," wind ",blown," behind wall ",occluded)
	check(calm.z>.47 and blown.x>calm.x+15. and occluded.z<.01,"Wind and solid surface clipping")
	scene.queue_free()
	await process_frame
	if not failed:print("PASS manifold_render")
	quit(int(failed))
