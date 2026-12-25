extends SceneTree

# Move one vehicle at a time above the buildings. Keep the orthographic
# camera fixed in angle and compare both sides of the body switch.
const Driver:=preload("res://tests/test_driver.gd")
const SIZE:=Vector2i(512,208)
var g:Node3D
var failed:=false

func _initialize()->void:call_deferred("run")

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
	var c:Node3D=g.city
	c.weather.select(c,g.camera,c.weather.CLEAR)
	c.set_clock(790.)
	c.atmosphere.fog_enabled=false
	c.atmosphere.volumetric_fog_enabled=false
	c.atmosphere.ssil_enabled=false
	var center:=Vector3(0.,950.,0.)
	g.camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	g.camera.size=2.66
	g.camera.far=67.
	var seen:Dictionary={}
	for car:Node3D in g.vehicle_obstacles:
		var id:int=preload("res://scripts/fleet.gd").design(car)
		if seen.has(id) or id==10 or id<0:continue
		seen[id]=true
		var near:MeshInstance3D=car.get_meta("cabin_glass")
		var far:MeshInstance3D=car.get_node("StreetBody")
		var saved:=car.global_transform
		var shown:=car.visible
		car.global_transform=Transform3D(Basis.IDENTITY,center)
		car.show()
		car.reset_physics_interpolation()
		var label:=str(id)
		print("BODY ",label," ",near.mesh.get_aabb()," ",far.mesh.get_aabb())
		var shots:Dictionary={"side":Vector3(1.,.08,.02),"tail":Vector3(.41,.18,1.),"nose":Vector3(-.75,.16,-1.)}
		for angle:String in shots:
			for lod:String in ["near","far"]:
				var at:=center+Vector3.UP*.88
				var d:=near.visibility_range_end+(-1.06 if lod=="near" else 1.06)
				g.camera.position=at+shots[angle].normalized()*d
				g.camera.look_at(at)
				g.camera.reset_physics_interpolation()
				for i in 5:await RenderingServer.frame_post_draw
				var name:="user://"+angle+label+lod+".png"
				if root.get_texture().get_image().save_png(name)!=OK:failed=true
		car.global_transform=saved
		car.visible=shown
	if not (seen.has(3) and seen.has(4)):failed=true
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.4).timeout
	if not failed:print("PASS body_range")
	quit(int(failed))
