extends SceneTree

# Real panoramas, looking up the avenue and across the sunward shore.
const Weather:=preload("res://scripts/island_weather.gd")
const SIZE:=Vector2i(768,432)
const FAIR:=preload("res://assets/materials/kloofendal_48d_partly_cloudy_puresky.hdr")
const RAIN:=preload("res://assets/materials/overcast_soil_puresky.hdr")
const DUSK:=preload("res://assets/materials/qwantani_dusk_2_puresky.hdr")
var camera:=Camera3D.new()
var sky:=ShaderMaterial.new()
var errors:=0

func _initialize()->void:call_deferred("run")

func check(ok:bool,label:String)->void:
	if not ok:
		errors+=1
		push_error("FAIL "+label)

func capture(tag:String,settings:Array)->Image:
	var angle:float=deg_to_rad(settings[0])
	var bearing:float=deg_to_rad(settings[1])
	var sun:=Vector3(-sin(bearing)*cos(angle),sin(angle),cos(bearing)*cos(angle))
	RenderingServer.global_shader_parameter_set("gas_sun",Vector4(sun.x,sun.y,sun.z,1.))
	RenderingServer.global_shader_parameter_set("gas_front",Weather.AIR[settings[2]])
	RenderingServer.global_shader_parameter_set("gas_air",Vector4(.02,.01,.31,.0))
	RenderingServer.global_shader_parameter_set("gas_twilight",settings[5] if settings.size()>5 else .0)
	RenderingServer.global_shader_parameter_set("gas_horizon",Vector3(.63,.71,.83))
	sky.set_shader_parameter("night",settings[3])
	sky.set_shader_parameter("sunset",settings[0]<30.)
	camera.look_at(settings[4])
	for i in 4:await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	check(image.get_size()==SIZE,"Fixed sky viewport")
	if "--save" in OS.get_cmdline_user_args():image.save_png("user://"+tag+".png")
	return image

func run()->void:
	var method:="gl_compatibility" if "--expected-renderer=gl_compatibility" in OS.get_cmdline_user_args() else "forward_plus"
	if DisplayServer.get_name()=="headless" or RenderingServer.get_current_rendering_method()!=method:
		push_error("Expected "+method+" on a graphics device.")
		quit(2)
		return
	root.mode=Window.MODE_WINDOWED
	root.content_scale_size=SIZE
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	root.size=SIZE
	root.add_child(camera)
	var env:=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	sky.shader=preload("res://scripts/cloud_layer.gdshader")
	sky.set_shader_parameter("plate",FAIR)
	sky.set_shader_parameter("other_plate",RAIN)
	sky.set_shader_parameter("dusk_plate",DUSK)
	env.sky.sky_material=sky
	camera.environment=env
	camera.fov=52.
	var stats:={}
	var north:=Vector3(.0,.49,-1.)
	var east:=Vector3(1.,.49,.0)
	var south:=Vector3(.0,.49,1.)
	var west:=Vector3(-1.,.49,.0)
	for entry in [
		["clear",58.,180.,Weather.CLEAR,false,north],
		["day",58.,180.,Weather.BREEZE,false,north],
		["shore",58.,180.,Weather.BREEZE,false,east],
		["overcast",46.,160.,Weather.HIGH,false,north],
		["evening",19.,250.,Weather.BREEZE,false,north],
		["sun",19.,250.,Weather.BREEZE,false,east],
		["pastel",19.,250.,Weather.BREEZE,false,west],
		["south",19.,250.,Weather.BREEZE,false,south],
		["moon",31.,280.,Weather.BREEZE,true,east],
		["stars",31.,280.,Weather.CLEAR,true,north],
		["wet",31.,280.,Weather.STORM,true,east],
		["rain",46.,160.,Weather.STORM,false,north]]:
		var image:=await capture(entry[0],entry.slice(1))
		var clip:=0
		var detail:=.0
		var light:=.0
		var count:=.0
		for y in range(16,SIZE.y-28,4):
			for x in range(16,SIZE.x-22,4):
				var a:=image.get_pixel(x,y)
				var b:=image.get_pixel(x+6,y)
				if maxf(maxf(a.r,a.g),a.b)>.997:clip+=1
				detail+=absf(a.get_luminance()-b.get_luminance())
				light+=a.get_luminance()
				count+=1.
		stats[entry[0]]=Vector3(light/count,clip/count,detail/count)
		print("%s light %.3f clipping %.3f detail %.5f"%[entry[0],light/count,clip/count,detail/count])
	# In open sky even one clipped channel makes the highlight turn flat.
	check(stats.day.y<.075 and stats.evening.y<.075,"No fixed solar hotspot")
	check(stats.day.z>.006 and stats.evening.z>.004,"Retain the clouds into sunset")
	check(stats.sun.x>stats.pastel.x+.09,"The brightest sky follows the key")
	check(stats.clear.z<stats.day.z*.6,"Clearing weather thins the cumulus")
	check(stats.wet.x<stats.rain.x*.55,"Keep the storm dark at night")
	for bearing in [102.,258.]:
		for front in [Weather.CLEAR,Weather.BREEZE,Weather.DRIZZLE,Weather.STORM]:
			var edge:=[10.5,bearing,front,false,north,1.]
			var away:=await capture("edge%d-%d"%[int(bearing),front],edge)
			edge[3]=true
			edge[5]=.0
			var night:=await capture("night%d-%d"%[int(bearing),front],edge)
			var worst:=.0
			for y in range(16,SIZE.y-16,8):
				for x in range(16,SIZE.x-16,8):
					worst=maxf(worst,absf(away.get_pixel(x,y).get_luminance()-night.get_pixel(x,y).get_luminance()))
			print("Boundary ",bearing," ",front," max change ",worst)
			check(worst<.02,"No visible jump at sunrise or nightfall")
	if errors==0:print("PASS sky_weather_render")
	quit(int(errors>0))
