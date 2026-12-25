extends SceneTree

# Translate the same set of façades by a pixel in four steps. Measure
# how far the intermediate samples deviate from the two endpoints.
# Keep the frames square to the wall to isolate the window shader.
const VIEW:=Vector2i(432,270)
var camera:=Camera3D.new()
var towers:=MultiMeshInstance3D.new()
var failed:=false

func _initialize()->void:
	if DisplayServer.get_name()=="headless":
		camera.free()
		towers.free()
		quit(2)
		return
	call_deferred("run")

func run()->void:
	root.mode=Window.MODE_WINDOWED
	root.size=VIEW
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_size=VIEW
	root.scaling_3d_scale=1.
	root.msaa_3d=Viewport.MSAA_DISABLED
	root.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED
	var sky:=WorldEnvironment.new()
	sky.environment=Environment.new()
	sky.environment.background_mode=Environment.BG_COLOR
	sky.environment.background_color=Color("10172b")
	sky.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color=Color("495575")
	sky.environment.ambient_light_energy=.27
	root.add_child(sky)
	root.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.far=1400.
	var m:=MultiMesh.new()
	m.mesh=BoxMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_custom_data=true
	m.use_colors=true
	m.instance_count=4
	for i in 4:
		var p:=Vector3((i-1.5)*23.,24.64,0)
		m.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(18.7,49.28,12)),p))
		m.set_instance_color(i,Color.WHITE)
		m.set_instance_custom_data(i,Color(1. if i!=2 else .44,.17+i*.183,.85-i*.192,.15+i*.27))
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://scripts/distant_buildings.gdshader")
	preload("res://scripts/frontage.gd").new().skin_skyline(mat)
	mat.set_shader_parameter("night",true)
	mat.set_shader_parameter("horizon",Color("1a2747"))
	mat.set_shader_parameter("haze",Color("2b3860"))
	RenderingServer.global_shader_parameter_set("gas_rt",false)
	towers.multimesh=m
	towers.material_override=mat
	root.add_child(towers)
	await sunset(mat)
	for meters:float in [334.,752.,1100.]:
		var scale_m:=meters/1545.
		camera.size=VIEW.y*scale_m
		for axis:Vector3 in [Vector3.UP,Vector3.RIGHT]:
			await sweep(meters,scale_m,axis)
	towers.queue_free()
	camera.queue_free()
	sky.queue_free()
	for i in 5:await RenderingServer.frame_post_draw
	if not failed:print("PASS glazing_render")
	quit(int(failed))

# Keep both light and camera fixed. At half dusk the different floors
# should still include day shifts as well as lit and changing rooms.
func sunset(mat:ShaderMaterial)->void:
	camera.size=60.
	camera.position=Vector3(0.,24.64,340.)
	camera.reset_physics_interpolation()
	var views:Array[Image]=[]
	for fraction:float in [.0,.52,1.,.0]:
		mat.set_shader_parameter("night",views.size()==3)
		RenderingServer.global_shader_parameter_set("gas_twilight",fraction)
		for tick in 3:await RenderingServer.frame_post_draw
		views.append(root.get_texture().get_image())
	var early:=0
	var late:=0
	var changing:=0
	var jumps:=0
	for y in range(30,240):
		for x in range(30,402):
			var day:=views[0].get_pixel(x,y).get_luminance()
			var half:=views[1].get_pixel(x,y).get_luminance()
			var last:=views[2].get_pixel(x,y).get_luminance()
			var night:=views[3].get_pixel(x,y).get_luminance()
			if absf(last-night)>.065:jumps+=1
			if absf(night-day)<.125:continue
			var progress:=(half-day)/(night-day)
			if progress<.075:late+=1
			elif progress>.925:early+=1
			else:changing+=1
	print("Dusk samples early %d late %d fading %d boundary jumps %d"%[early,late,changing,jumps])
	if mini(early,late)<300 or changing<150 or jumps>100:
		push_error("Tower rooms should change independently before the clock switches")
		failed=true

func sweep(range_m:float,scale_m:float,axis:Vector3)->void:
	var images:Array[Image]=[]
	for k in 5:
		camera.position=Vector3(.0,24.64,range_m+6.)+axis*(scale_m*.25*k)
		camera.reset_physics_interpolation()
		for frame in 3:await RenderingServer.frame_post_draw
		var frame:=root.get_texture().get_image()
		if not frame or frame.get_size()!=VIEW:
			push_error("Missing native-resolution façade")
			failed=true
			return
		images.append(frame)
	var light:=.0
	var contrast:=.0
	var error:=.0
	var samples:=0
	var outliers:=0
	for y in range(6,VIEW.y-6):
		if absf(y-VIEW.y*.5)*scale_m>24.64-3.*scale_m:continue
		for x in range(6,VIEW.x-6):
			var wx:float=absf(x-VIEW.x*.5)*scale_m
			if absf(fposmod(wx,23.)-11.5)>9.35-scale_m*3. or wx>46.:continue
			var start:=images[0].get_pixel(x,y).get_luminance()
			var stop:=images[4].get_pixel(x,y).get_luminance()
			samples+=1
			light+=start
			contrast+=absf(start-stop)
			for k in range(1,4):
				var delta:=absf(images[k].get_pixel(x,y).get_luminance()-lerpf(start,stop,k*.25))
				error+=delta/3.
				if delta>.103:outliers+=1
	error/=samples
	light/=samples
	contrast/=samples
	var jumps:=outliers/(samples*3.)
	print(int(range_m)," m ",axis," brightness %.4f contrast %.4f departure %.4f jumps %.4f"%[light,contrast,error,jumps])
	# Permit differences in lamp timing, GPU precision and output transfer.
	# Fewer than 1.6% of the quarter steps may jump 26 display levels.
	if light<.059 or contrast<.019 or error>.018 or jumps>.016:
		push_error("Check window contrast and stability")
		failed=true
