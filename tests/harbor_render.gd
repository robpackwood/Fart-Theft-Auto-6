extends SceneTree

const Island:=preload("res://scripts/island.gd")
var cam:=Camera3D.new()
var sun:=DirectionalLight3D.new()
var failed:=false

func _initialize()->void:
	call_deferred("run")

func check(ok:bool,msg:String)->void:
	if ok:print("OK ",msg)
	else:
		push_error(msg)
		failed=true

func photo(title:String)->Image:
	for i in 4:await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	if img.get_size()!=Vector2i(432,270):check(false,"Harbor capture size "+str(img.get_size()))
	if "--save" in OS.get_cmdline_user_args():img.save_png("user://harbor-"+title+".png")
	return img

# Count bright foam, yellow paint, warm windows and cabin reflections
# using channel differences so both renderers tolerate different exposure.
func tally(img:Image,r:Rect2i)->Vector3:
	r=r.intersection(Rect2i(Vector2i.ZERO,img.get_size()))
	var count:=Vector3.ZERO
	for y in range(r.position.y,r.end.y):
		for x in range(r.position.x,r.end.x):
			var c:=img.get_pixel(x,y)
			if minf(c.r,minf(c.g,c.b))>.59:count.x+=1.
			if c.r>.35 and c.g>.21 and c.g>c.b+.14 and c.r>c.b+.21:count.y+=1.
			if c.r>.16 and c.r>c.b+.103 and c.r>c.g+.049:count.z+=1.
	return count

func change(a:Image,b:Image)->float:
	var error:=.0
	for y in range(10,260,2):
		for x in range(10,422,2):
			error+=absf(a.get_pixel(x,y).get_luminance()-b.get_pixel(x,y).get_luminance())
	return error/(206.*125.)

func wind_sea(sea:RefCounted)->void:
	var waves:Texture2DArray=sea.material.get_shader_parameter("wind_sea")
	check(waves and waves.get_layers()==128 and waves.get_width()==144 and waves.get_height()==144,"Blender wind sea has 128 frames")
	var blank:=Image.create(4,4,false,Image.FORMAT_RGBA8)
	blank.fill(Color(.5,.5,.5,.5))
	blank.generate_mipmaps()
	var layers:Array[Image]=[]
	for i in 128:layers.append(blank)
	var still:=Texture2DArray.new()
	check(still.create_from_images(layers)==OK,"Neutral water control")
	var shore:=Island.shore(.97,-24.)
	cam.position=Vector3(shore.x,6.74,shore.y)
	cam.look_at(cam.position+Vector3(3.,-6.,4.))
	cam.fov=55.
	var frames:Array[Image]=[]
	for index in 7:
		RenderingServer.global_shader_parameter_set("gas_tide_time",8.+(index-3)/48.)
		frames.append(await photo("chop%d"%index))
	var steps:=PackedFloat32Array()
	for i in 6:steps.append(change(frames[i],frames[i+1]))
	var repeat:=change(frames[6],await photo("frozen"))
	sea.material.set_shader_parameter("wind_sea",still)
	var response:=change(frames[6],await photo("neutral"))
	sea.material.set_shader_parameter("wind_sea",waves)
	RenderingServer.global_shader_parameter_set("gas_tide_time",-1.)
	print("Wind sea frame delta ",steps," frozen ",repeat," response ",response)
	check(response>.008 and repeat<.001,"Short waves move reflected light and hold on the swim clock")
	check(steps[0]>.0005 and steps[2]<steps[0]*2.1 and steps[3]<steps[5]*2.1,"No luminance jump through the short wave loop")

func breakers(sea:RefCounted)->void:
	var swash:Texture2DArray=sea.material.get_shader_parameter("swash")
	check(swash and swash.get_layers()==96 and swash.get_width()==256 and swash.get_height()==96,"Three successive rollers in the surf field")
	var blank:=Image.create(4,4,false,Image.FORMAT_RGBA8)
	blank.fill(Color(0.,0.,0.,0.))
	blank.generate_mipmaps()
	var layers:Array[Image]=[]
	for i in 96:layers.append(blank)
	var still:=Texture2DArray.new()
	check(still.create_from_images(layers)==OK,"Empty surf control")
	var shore:=Island.shore(.97,-12.)
	var tangent:=(Island.shore(.971)-Island.shore(.969)).normalized()
	cam.position=Vector3(shore.x,19.,shore.y)
	cam.look_at(cam.position+Vector3.DOWN,Vector3(tangent.y,0.,-tangent.x))
	cam.fov=50.
	var t:=TAU*3./2.74
	var frames:Array[Image]=[]
	for index in 5:
		RenderingServer.global_shader_parameter_set("gas_tide_time",t+(index-2)/48.)
		frames.append(await photo("surf%d"%index))
	var steps:=PackedFloat32Array()
	for i in 4:steps.append(change(frames[i],frames[i+1]))
	var freeze:=change(frames[4],await photo("held"))
	sea.material.set_shader_parameter("swash",still)
	var off:=await photo("clear")
	sea.material.set_shader_parameter("swash",swash)
	RenderingServer.global_shader_parameter_set("gas_tide_time",-1.)
	var columns:=PackedInt32Array()
	for x in range(6,426):
		var covered:=0
		for y in range(5,265):
			if frames[4].get_pixel(x,y).r-off.get_pixel(x,y).r>.26:covered+=1
		columns.push_back(covered)
	columns.sort()
	print("Surf 10/50/90% ",columns[42]," ",columns[210]," ",columns[378]," motion ",steps," held ",freeze)
	check(columns[378]>columns[42]+12 and columns[210]>3,"Breaking crests spill in patches")
	check(freeze<.001 and steps[1]>.001 and steps[2]<2.*steps[0],"Surf runs continuously over the loop and freezes with the tide")

func rain(sea:RefCounted)->void:
	var shore:=Island.shore(.97,-16.)
	cam.position=Vector3(shore.x,2.6,shore.y)
	cam.look_at(cam.position+Vector3.DOWN,Vector3.FORWARD)
	cam.fov=55.
	RenderingServer.global_shader_parameter_set("gas_tide_time",3.75)
	RenderingServer.global_shader_parameter_set("gas_front",Vector4(.8,.95,.0,.0))
	var control:=await photo("surface")
	sea.weather(true)
	var active:=await photo("rain")
	var freeze:=change(active,await photo("stopped"))
	var delta:=change(active,control)
	RenderingServer.global_shader_parameter_set("gas_tide_time",4.25)
	var later:=await photo("later")
	sea.weather(false)
	var off:=await photo("later_off")
	var a:=0
	var b:=0
	var both:=0
	for y in range(8,262):
		for x in range(8,424):
			var initial:=absf(active.get_pixel(x,y).r-control.get_pixel(x,y).r)>.035
			var final:=absf(later.get_pixel(x,y).r-off.get_pixel(x,y).r)>.035
			if initial:a+=1
			if final:b+=1
			if initial and final:both+=1
	print("Rain on sea ",delta," held ",freeze," pixels ",a," then ",b," common ",both)
	check(freeze<.0001 and delta>.0001,"Rain on swells follows the pause clock")
	check(mini(a,b)>50 and both*2<mini(a,b),"Rain rings break up in new places")
	RenderingServer.global_shader_parameter_set("gas_tide_time",-1.)
	RenderingServer.global_shader_parameter_set("gas_front",Vector4.ZERO)

func run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	root.mode=Window.MODE_WINDOWED
	# Keep the foam and cabin probes on the same grid across displays.
	root.content_scale_size=Vector2i(432,270)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	root.size=root.content_scale_size
	root.msaa_3d=Viewport.MSAA_DISABLED
	var scene:=Node3D.new()
	root.add_child(scene)
	scene.add_child(cam)
	var env:=Environment.new()
	cam.environment=env
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("43718e")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d6eeff")
	env.ambient_light_energy=.7
	scene.add_child(sun)
	sun.rotation_degrees=Vector3(-59.,-30.,0.)
	sun.light_energy=1.2
	var island:=Island.new()
	var sea:=island.ocean
	var fleet:=sea.shipping
	RenderingServer.global_shader_parameter_set("gas_rt",false)
	island.sky(Vector3(.35,.9,.21).normalized(),Color("1774b5"),Color("76b7d5"),1.)
	sea.build(scene,island)
	var t:=5.
	var p:=fleet.position_at(1,0,t)
	var x:=(fleet.position_at(1,0,t+.5)-fleet.position_at(1,0,t-.5)).normalized()
	var z:=x.cross(Vector3.UP)
	cam.position=p-x*16.+Vector3.UP*31.+z*24.
	cam.fov=42.
	cam.look_at(p-x*16.)
	# Hold animation time constant so exposure and ocean drift can't
	# introduce false positives. Disable only the water response.
	Engine.time_scale=0.
	fleet.track(cam.position,-90.,t)
	var wake:=await photo("wash")
	sea.material.set_shader_parameter("ferry",Vector4.ZERO)
	var flat:=await photo("flat")
	var trail:=Rect2i(45,85,151,100)
	var active:=tally(wake,trail)
	var empty:=tally(flat,trail)
	print("Trail white, yellow, warm ",active," / ",empty)
	check(active.x>empty.x+320.,"Trailing foam is visible behind the ferry")
	cam.position=p+Vector3.UP*2.64+z*33.
	cam.look_at(p+Vector3.UP*1.42)
	fleet.track(cam.position,-90.,t)
	var day:=await photo("side")
	var above:=Rect2i(45,56,340,91)
	var hull:=tally(day,above)
	print("Hull ",hull)
	check(hull.y>350.,"The ferry shows its yellow hull above water")
	var side:=cam.transform
	sea.material.set_shader_parameter("ferry",Vector4.ZERO)
	await wind_sea(sea)
	await breakers(sea)
	await rain(sea)
	cam.transform=side
	cam.fov=42.
	fleet.track(cam.position,-90.,t)
	sun.light_energy=.11
	env.ambient_light_energy=.18
	island.sky(Vector3(.0,-1.,0.),Color("0a1124"),Color("192947"),0.)
	var night:=await photo("night")
	sea.material.set_shader_parameter("ferry",Vector4.ZERO)
	var off:=await photo("off")
	var at:=Rect2i(47,168,336,70)
	var on:=tally(night,at)
	var dark:=tally(off,at)
	var cabin:=tally(night,above)
	print("Warm cabin ",cabin," water ",on," without mirror ",dark)
	check(cabin.z>420.,"Cabin windows emit warm light at night")
	check(on.z>dark.z+82.,"A separate amber reflection falls on the water")
	Engine.time_scale=1.
	scene.free()
	if not failed:print("PASS harbor_render")
	quit(1 if failed else 0)
