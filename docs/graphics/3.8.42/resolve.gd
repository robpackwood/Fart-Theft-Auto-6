extends SceneTree

# Fixed city camera, pitched about 0.38 pixels per frame. Run in a development
# copy using an isolated profile. Record luminance without codec artefacts.
const Driver:=preload("res://tests/test_driver.gd")
const SIZE:=Vector2i(1600,900)
const MODES:={
	"fx2":[Viewport.MSAA_2X,Viewport.SCREEN_SPACE_AA_FXAA,false],
	"sm2":[Viewport.MSAA_2X,Viewport.SCREEN_SPACE_AA_SMAA,false],
	"fx4":[Viewport.MSAA_4X,Viewport.SCREEN_SPACE_AA_FXAA,false],
	"sm4":[Viewport.MSAA_4X,Viewport.SCREEN_SPACE_AA_SMAA,false],
	"taa":[Viewport.MSAA_DISABLED,Viewport.SCREEN_SPACE_AA_DISABLED,true],
}
const FRAMES:=26
var g:Driver
var failed:=false

func _initialize()->void:call_deferred("run")

func capture(id:String,eye:Vector3,target:Vector3,lens:float)->void:
	g.camera.position=eye
	g.camera.look_at(target)
	g.camera.fov=lens
	g.camera.reset_physics_interpolation()
	g.city.update_weather(g.camera,g.wind)
	g.city.island.ocean.track(g)
	g.stores.windows.update(eye,{})
	var start:=g.camera.basis
	var pitch:=.76*tan(deg_to_rad(lens*.5))/SIZE.y
	for key:String in MODES:
		var config:Array=MODES[key]
		root.msaa_3d=config[0]
		root.screen_space_aa=config[1]
		root.use_taa=config[2]
		var label:=id+"-"+key
		g.camera.basis=start
		for i in 30:await RenderingServer.frame_post_draw
		var time:=Time.get_ticks_usec()
		for i in 60:await RenderingServer.frame_post_draw
		print("RESOLVE ",label," ",(Time.get_ticks_usec()-time)/60000.," ms")
		var out:=FileAccess.open("user://"+label+".y",FileAccess.WRITE)
		for i in FRAMES:
			g.camera.basis=start.rotated(start.x,i*pitch)
			await RenderingServer.frame_post_draw
			var image:=root.get_texture().get_image()
			if image.get_size()!=SIZE:failed=true
			if i==6 and image.save_png("user://"+label+".png")!=OK:failed=true
			image.convert(Image.FORMAT_L8)
			out.store_buffer(image.get_data())
		out.close()

func run()->void:
	var home:=ProjectSettings.globalize_path("user://").simplify_path()
	var profiles:=ProjectSettings.globalize_path("res://.build-tools/test-runs").simplify_path()
	if DisplayServer.get_name()=="headless" or not home.begins_with(profiles+"/"):
		quit(2)
		return
	seed(9673)
	root.mode=Window.MODE_WINDOWED
	root.unfocusable=true
	root.gui_disable_input=true
	root.size=SIZE
	root.content_scale_size=SIZE
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.set_process_unhandled_input(false)
	g.get_node("RenderReport").hide()
	g.pacing.automatic=false
	g._start_run(true)
	g.game_interface.hide()
	g.player.hide()
	g.camera.cull_mask=0xfffff
	g.view_lens.set_shader_parameter("aperture",.0)
	root.scaling_3d_scale=1.
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	g.city.weather.select(g.city,g.camera,g.city.weather.CLEAR)
	g.city.set_clock(789.)
	await capture("avenue",Vector3(.8,3.30,13.5),Vector3(2.,1.48,2.),56.)
	g.city.set_clock(1044.)
	g.metro.tracks[1].frame_train(137.,0.)
	await capture("tracks",Vector3(152,19,-21),Vector3(128,12,-89),42.)
	g.city.set_clock(1302.)
	await capture("lights",Vector3(2.27,2.04,7.67),Vector3(-1.2,3.42,-9.42),49.)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.4).timeout
	if not failed:print("PASS resolve")
	quit(int(failed))
