extends SceneTree

# Check shape and triangle counts on the production shader. Keep temporal
# filtering, reflections and screen-space effects out of pixel differences.
const STREET:=preload("res://scripts/boulevard.gd")
const SIZE:=Vector2i(2560,1440)
var tree:MeshInstance3D
var camera:Camera3D
var boulevard
var errors:=0
var primitives:=0

func _initialize()->void:call_deferred("run")

func snap(timer:float,far_tree:bool=false)->Image:
	tree.mesh=boulevard._make_palm(far_tree)
	RenderingServer.global_shader_parameter_set("gas_portrait_time",timer)
	for j in 4:await RenderingServer.frame_post_draw
	primitives=root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
	return root.get_texture().get_image()

func changes(a:Image,b:Image,region:Rect2i,step_px:int)->int:
	var count:=0
	for x in range(region.position.x,region.end.x,step_px):
		for y in range(region.position.y,region.end.y,step_px):
			var d:=a.get_pixel(x,y)-b.get_pixel(x,y)
			if absf(d.r)+absf(d.g)+absf(d.b)>.057:count+=1
	return count

func run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	root.mode=Window.MODE_WINDOWED
	root.unfocusable=true
	root.gui_disable_input=true
	root.size=SIZE
	root.content_scale_size=SIZE
	root.msaa_3d=Viewport.MSAA_DISABLED
	root.use_taa=false
	root.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED
	root.mesh_lod_threshold=1.82
	var scene:=Node3D.new()
	root.add_child(scene)
	var world:=WorldEnvironment.new()
	world.environment=Environment.new()
	world.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color=Color("c9d7f3")
	world.environment.background_mode=Environment.BG_COLOR
	world.environment.background_color=Color("efedf3")
	scene.add_child(world)
	var light:=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-45,-45,0)
	light.light_energy=1.45
	scene.add_child(light)
	camera=Camera3D.new()
	scene.add_child(camera)
	camera.fov=52.
	tree=MeshInstance3D.new()
	scene.add_child(tree)
	boulevard=STREET.new(scene)
	tree.custom_aabb=boulevard.palm_bounds()
	tree.material_override=boulevard._palm_finish
	boulevard.wind(Vector2(.55,-.19))
	camera.position=Vector3(0,3.62,8.1)
	var a:=await snap(.21)
	var b:=await snap(.84)
	var c:=await snap(.84)
	var view:=Rect2i(600,0,1360,1440)
	var idle:=changes(b,c,view,3)
	var motion:=changes(a,b,view,3)
	var roots:=changes(a,b,Rect2i(1040,1324,480,116),1)
	boulevard._palm_finish.set_shader_parameter("wet",true)
	var rain:=changes(c,await snap(.84),view,3)
	print("DATA motion ",motion," paused ",idle," roots ",roots," wet ",rain," faces ",primitives)
	if motion<4000 or idle!=0 or roots>300 or rain<3500:errors+=1
	boulevard._palm_finish.set_shader_parameter("wet",false)
	if "--save" in OS.get_cmdline_user_args():c.save_png("user://palm.png")
	for d in [10,14,18,22,28,35,42,58,76,100,104,122,136,218,380]:
		camera.position.z=d
		var close:=await snap(.84,d>136)
		var near_count:=primitives
		if "--save" in OS.get_cmdline_user_args() and d<100:close.save_png("user://tree%d.png"%d)
		if d>=104 and d<=136:
			var far_view:=await snap(.84,true)
			var change:=changes(close,far_view,Rect2i(1170,600,220,240),1)
			print("DATA switch ",d," m ",near_count," to ",primitives," difference ",change)
			if change>6:errors+=1
		else:
			print("DATA distance ",d," m ",near_count)
	if errors==0:print("PASS palm motion")
	else:push_error("Wind or visibility checks failed")
	quit(int(errors>0))
