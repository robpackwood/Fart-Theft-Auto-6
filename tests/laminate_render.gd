extends SceneTree

# Frame the player's back glass against a dark cabin. Sweep a directional
# light across it without bloom or traffic obscuring the brightest pixels.
const Values:=preload("res://scripts/object_values.gd")
const SIZE:=Vector2i(800,480)
var failed:=false

func _initialize()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	call_deferred("run")

func run()->void:
	var view:=SubViewport.new()
	view.own_world_3d=true
	view.size=SIZE
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var eye:=Camera3D.new()
	view.add_child(eye)
	eye.fov=12.
	eye.look_at_from_position(Vector3(0.,2.73,6.85),Vector3(0.,1.15,1.12))
	var shell:=MeshInstance3D.new()
	shell.mesh=preload("res://assets/detail/bean01.res").get_meta("coach")
	shell.rotation.y=-PI*.5
	shell.scale=Vector3(.94,.94,1.065)
	var glass:=ShaderMaterial.new()
	glass.shader=preload("res://scripts/car_glass.gdshader")
	glass.set_shader_parameter("finish_map",preload("res://scripts/material_grain.gd").grain())
	glass.set_shader_parameter("sun_strength",1.)
	var mask:=StandardMaterial3D.new()
	mask.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mask.albedo_color=Color.BLACK
	for i in shell.mesh.get_surface_count():shell.set_surface_override_material(i,glass if i==1 else mask)
	view.add_child(shell)
	Values.write(shell,"sedan_rear_glass",true)
	Values.write(shell,"panel_state",Vector4(.92,1.43,0.,0.))
	var sun:=DirectionalLight3D.new()
	sun.light_energy=1.8
	view.add_child(sun)
	var peak:=0
	var lit:=0
	for bearing in [170.,180.,188.,194.]:
		sun.rotation_degrees=Vector3(-58.,-bearing,0.)
		var axis:=sun.global_basis.z
		RenderingServer.global_shader_parameter_set("gas_sun",Vector4(axis.x,axis.y,axis.z,1.))
		for frame in 6:await RenderingServer.frame_post_draw
		var image:=view.get_texture().get_image()
		if OS.get_cmdline_user_args().has("--save"):image.save_png("user://pane%d.png"%bearing)
		var white:=0
		var highlights:=0
		for y in range(170,325,2):
			for x in range(180,620,2):
				var pixel:=image.get_pixel(x,y)
				if minf(minf(pixel.r,pixel.g),pixel.b)>.965:white+=1
				if pixel.g>.43:highlights+=1
		peak=maxi(peak,white)
		lit=maxi(lit,highlights)
		print("Sun ",bearing," white ",white," highlights ",highlights)
	failed=peak>900 or lit<300
	if failed:push_error("Rear window lost its reflection or clipped a broad white patch")
	view.queue_free()
	await process_frame
	if not failed:print("PASS laminate_render")
	quit(int(failed))
