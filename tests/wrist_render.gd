extends "res://tests/footwork.gd"

var camera:=Camera3D.new()

func picture(id:String)->Image:
	for i in 4:
		await process_frame
		RenderingServer.force_draw(false,1./60.)
	var image:=root.get_texture().get_image()
	if "--save" in OS.get_cmdline_user_args():image.save_png("user://"+id+".png")
	return image

# The cut between the two meshes crosses a row roughly halfway down
# this orthographic view. Compare both silhouette edges in millimetres.
func measure(image:Image,tag:String)->void:
	var middle:=image.get_size()/2
	var mm:=camera.size*1000./float(image.get_height())
	var worst:=.0
	var min_span:=INF
	for side in [-1,1]:
		var previous:=.0
		for row in range(-11,19):
			var span:=0
			for x in 104:
				var color:=image.get_pixel(middle.x+x*side,middle.y+row)
				if color.r<color.b:break
				span+=1
			if row>-11:worst=maxf(worst,absf(previous-span)*mm)
			min_span=minf(min_span,span*mm)
			previous=span
	var seam:=.0
	var previous:=.0
	for row in range(-10,14):
		var level:=.0
		for x in range(-17,18):
			level+=image.get_pixel(middle.x+x,middle.y+row).get_luminance()/35.
		if row>-10:seam=maxf(seam,absf(previous-level))
		previous=level
	print(tag," edge step mm, half width mm, light step ",Vector3(worst,min_span,seam))
	check(worst<1.9 && min_span>15. && seam<.029,"Skin joins the gripping hand without a shelf or a dark ring")

func changed(a:Image,b:Image)->int:
	var count:=0
	for x in range(260,388):
		for y in range(139,267):
			var diff:=a.get_pixel(x,y)-b.get_pixel(x,y)
			if maxf(absf(diff.r),maxf(absf(diff.g),absf(diff.b)))>.09:count+=1
	return count

func dial()->void:
	# Look down onto the real watch, thumb side towards the crown.
	var elbow:=hero.elbows[0]
	var fore:=elbow.global_basis
	var centre:=elbow.to_global(Vector3(-.034,-.201,.0))
	camera.size=.095
	camera.position=centre-fore.x*.5
	camera.look_at(centre,fore.z)
	RenderingServer.global_shader_parameter_set("gas_clock_minutes",840.)
	RenderingServer.global_shader_parameter_set("gas_portrait_time",31.)
	var afternoon:=await picture("two")
	var held:=await picture("two-held")
	RenderingServer.global_shader_parameter_set("gas_clock_minutes",1065.)
	var later:=await picture("five-forty-five")
	RenderingServer.global_shader_parameter_set("gas_portrait_time",47.)
	var seconds:=await picture("tick")
	var hold:=changed(afternoon,held)
	var turn:=changed(afternoon,later)
	var tick:=changed(later,seconds)
	print("Watch dial changed pixels ",[hold,turn,tick])
	check(hold<10 && turn>300 && tick>25 && tick<turn,"Hour and minute hands follow city time, seconds follow animation, both hold in a still")
	camera.size=.192

func run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	root.mode=Window.MODE_WINDOWED
	root.content_scale_size=Vector2i(648,405)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	root.size=root.content_scale_size
	root.msaa_3d=Viewport.MSAA_DISABLED
	root.add_child(street)
	street.add_child(actor)
	actor.add_child(hero)
	hero.set_process(false)
	street.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=.192
	var light:=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-36,-162,0)
	light.light_energy=.91
	street.add_child(light)
	var world:=WorldEnvironment.new()
	world.environment=Environment.new()
	world.environment.background_mode=Environment.BG_COLOR
	world.environment.background_color=Color("334766")
	world.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_energy=.72
	world.environment.ambient_light_color=Color("ceddfa")
	street.add_child(world)
	RenderingServer.global_shader_parameter_set("gas_sun",Vector4(.12,.85,-.51,.92))
	for id in [1,2]:
		hero.choose_lead(id)
		hero.speed=.0
		hero._pose(.0)
		hero.performer.sync()
		for hand in 2:
			var anchor:Transform3D=hero.wrists[hand].global_transform
			var fore:=hero.elbows[hand].global_basis
			# Measure the anatomy with the strap and rings removed.
			hero.sleeves[hand].hide()
			for grip:float in [.0,1.]:
				hero.clench(grip)
				var axis:=Vector3.FORWARD
				camera.position=anchor.origin+fore*axis*.5
				camera.look_at(anchor.origin,fore.y)
				var tag:="wrist%d-%d-%d"%[id,hand,int(grip)]
				measure(await picture(tag),tag)
			hero.sleeves[hand].show()
		if id==1:await dial()
	street.queue_free()
	await process_frame
	await process_frame
	if not failed:print("PASS wrist_render")
	quit(failed)
