extends SceneTree

# A uniform test pavement allows the waterline, movement and dry return
# to be measured independently from rain, street shadows and traffic.
class Street extends Node3D:
	var storm_grate:=ShaderMaterial.new()

const Flow:=preload("res://scripts/runoff.gd")
var runoff:=Flow.new()
var city:=Street.new()
var eye:=Camera3D.new()
var failed:=false
const HERE:=Vector3(3.91,.0,7.28)

func _initialize()->void:call_deferred("run")

func check(ok:bool,msg:String)->void:
	if not ok:
		push_error(msg)
		failed=true

func shot()->Image:
	runoff.apply(city)
	runoff.track(eye.position)
	for i in 5:await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	check(image!=null and image.get_size()==root.content_scale_size,"Gutter readback failed")
	return image

func compare(a:Image,b:Image)->Vector2:
	var changed:=0
	var energy:=.0
	for y in range(5,a.get_height()-5):
		for x in range(5,a.get_width()-5):
			var change:=absf(a.get_pixel(x,y).b-b.get_pixel(x,y).b)
			if change>.026:changed+=1
			energy+=change
	return Vector2(changed,energy)

func run()->void:
	if DisplayServer.get_name()=="headless":
		city.free()
		eye.free()
		quit(2)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--expected-renderer="):check(arg.get_slice("=",1)==RenderingServer.get_current_rendering_method(),"Renderer mismatch")
	root.content_scale_size=Vector2i(432,270)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	root.msaa_3d=Viewport.MSAA_DISABLED
	root.add_child(city)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("190c08")
	root.world_3d.environment=env
	city.add_child(eye)
	eye.projection=Camera3D.PROJECTION_ORTHOGONAL
	eye.size=1.02
	eye.position=HERE+Vector3(-.15,1.46,1.33)
	eye.rotation.x=-PI*.5
	var key:=DirectionalLight3D.new()
	key.rotation_degrees=Vector3(-68,-19,0)
	city.add_child(key)
	RenderingServer.global_shader_parameter_set("gas_rt",false)
	RenderingServer.global_shader_parameter_set("gas_sky",Vector3(.57,.72,.96))
	RenderingServer.global_shader_parameter_set("gas_horizon",Vector3(.66,.75,.84))
	city.storm_grate.shader=preload("res://scripts/storm_grate.gdshader")
	runoff.register(HERE)
	runoff.build(city)
	var dry:=await shot()
	runoff.settle(.234,false)
	var fine:=await shot()
	runoff.settle(1.,false)
	var high:=await shot()
	var still:=await shot()
	runoff.advance(1.,.41)
	var later:=await shot()
	runoff.advance(.0,15.)
	var low:=await shot()
	runoff.advance(.0,85.)
	var gone:=await shot()
	var trickle:=compare(dry,fine)
	var storm:=compare(dry,high)
	var motion:=compare(high,later)
	var drying:=compare(dry,low)
	print("Gutter pixels and energy, drizzle ",trickle," storm ",storm," motion ",motion," receding ",drying)
	check(storm.x>20000 and trickle.x>6000 and trickle.x<storm.x*.93,"Pond climbs the camber as rain increases")
	check(drying.x<trickle.x and drying.x>100.,"Water continues to retreat after the shower")
	check(compare(still,high).y<1. and motion.y>18.,"A frozen frame holds and current resumes")
	check(compare(dry,gone).y<1. and not runoff.water.visible,"Drained gutters leave no visible film or draw")
	city.queue_free()
	await process_frame
	if not failed:print("PASS gutter_render")
	quit(int(failed))
