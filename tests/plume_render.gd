extends SceneTree

# Cross-section the cloud with an unlit black wall. Only smoke in front
# of that wall should contribute, including from a camera inside the box.
const SIZE:=Vector2i(432,270)
var cam:=Camera3D.new()
var plume:=preload("res://scripts/gas_plume.gd").new()
var failed:=false

func _initialize()->void:call_deferred("run")

func check(ok:bool,msg:String)->void:
	if ok:print("OK ",msg)
	else:
		failed=true
		push_error(msg)

func shot()->Image:
	for i in 4:await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	check(image.get_size()==SIZE,"Read back gas pass")
	return image

func energy(image:Image)->Vector3:
	var sum:=Vector3.ZERO
	for y in range(3,SIZE.y-1,2):
		for x in range(3,SIZE.x-1,2):
			var c:=image.get_pixel(x,y)
			sum+=Vector3(c.r,c.g,c.b)
	return sum/(SIZE.x*SIZE.y*.25)

func change(a:Image,b:Image)->float:
	var delta:=.0
	for y in range(3,SIZE.y-1,2):
		for x in range(3,SIZE.x-1,2):
			delta+=absf(a.get_pixel(x,y).g-b.get_pixel(x,y).g)
	return delta/(SIZE.x*SIZE.y*.25)

func run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	root.content_scale_size=SIZE
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	root.msaa_3d=Viewport.MSAA_DISABLED
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color.BLACK
	cam.environment=env
	root.add_child(cam)
	root.add_child(plume)
	RenderingServer.global_shader_parameter_set("gas_sun",Vector4(.1,.988,.1,.7))
	cam.position=Vector3(.0,1.,3.5)
	cam.fov=45.
	plume.restart()
	plume.release_velocity=Vector3.RIGHT*1.37
	plume.drift(.625,Vector3(.24,0.,-.267),null,cam,1.,true)
	var origin:=plume.chamber.global_position
	cam.position=origin+Vector3.BACK*3.47
	var full:=await shot()
	var base:=energy(full)
	var held:=change(full,await shot())
	cam.position=origin+Vector3.RIGHT*3.47
	cam.look_at(origin)
	var orbit:=change(full,await shot())
	cam.position=origin+Vector3.BACK*3.47
	cam.look_at(origin)
	var returned:=change(full,await shot())
	print("Base ",base," held ",held," orbit ",orbit," return ",returned)
	check(base.y>.013 and base.y>base.z*1.2 and held<.0001 and returned<.0001 and orbit>.008,"The same smoke volume survives a camera orbit")
	var sides:Array[Image]=[]
	for side:float in [-1.,1.]:
		plume.slipstream(Vector3(side*.82,.16,.0),Vector3.BACK*11.3,.951)
		plume._air_turn(.252)
		sides.append(await shot())
		plume._air_turn(2.)
	var wake:=change(sides[0],sides[1])
	var calm:=change(full,await shot())
	print("Passing car, opposite sides ",wake," settled ",calm)
	check(wake>.001 and calm<.0001,"Passing cars turn the smoke and leave its path intact")
	var wall:=MeshInstance3D.new()
	var sheet:=BoxMesh.new()
	sheet.size=Vector3(15.,15.,.02)
	var ink:=StandardMaterial3D.new()
	ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color=Color.BLACK
	wall.material_override=ink
	wall.mesh=sheet
	root.add_child(wall)
	wall.position=origin
	var partial:=energy(await shot())
	wall.position.z+=2.53
	var blocked:=energy(await shot())
	print("Cut ",partial," behind wall ",blocked)
	check(partial.y>base.y*.05 and partial.y<base.y*.96 and blocked.y<.0001,"Only gas in front of a wall reaches the camera")
	wall.hide()
	var light:=OmniLight3D.new()
	root.add_child(light)
	light.light_color=Color("47abff")
	light.light_energy=2.7
	light.omni_range=5.
	light.position=origin+Vector3(.9,.14,.25)
	var blue:=energy(await shot())
	print("Lamp ",blue)
	check(blue.z>base.z+.001 and blue.z-base.z>blue.x-base.x,"Local lights tint the gas")
	light.hide()
	cam.position=origin
	var inside:=energy(await shot())
	check(inside.y>.015,"Entering a cloud keeps a continuous interior")
	cam.position=origin+Vector3.BACK*3.47
	plume.drift(2.18,Vector3.ZERO,null,cam,1.,true)
	var spent:=energy(await shot())
	check(spent.y<.0001,"Expired plume is transparent")
	if not failed:print("PASS plume_render")
	quit(int(failed))
