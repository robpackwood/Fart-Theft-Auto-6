extends "res://production/city.gd"
const Duo:=preload("res://scripts/double_exposure.gd")

func run()->void:
	if not setup():return
	g.player.show()
	g.camera.near=.035
	g.stores.wardrobe.cast_lead(2)
	var wardrobe=g.stores.wardrobe
	if not wardrobe.shades.visible or wardrobe.last_fit.w!=1:
		push_error("Missing Heartbreaker aviators")
		quit(1)
		return
	if "leads" in args:
		await together()
		await run_up(2)
		await run_up(1)
	else:
		await wheels()
	g.sound.suspend()
	g.queue_free()
	await process_frame
	print("PASS street footage ",t)
	quit()

func photo(eye:Vector3,aim:Vector3,lens:float,aperture:=.0,bank:=.0)->void:
	g.camera.global_position=eye
	g.camera.look_at(aim)
	g.camera.rotate_object_local(Vector3.BACK,bank)
	g.camera.fov=lens
	g.view_lens.set_shader_parameter("focus_distance",eye.distance_to(aim)-.06)
	g.view_lens.set_shader_parameter("aperture",aperture)
	g.city.update_weather(g.camera,g.wind)
	g.camera.reset_physics_interpolation()
	t+=1

func together()->void:
	var pair:=Duo.new()
	g.player.position=Vector3(0.,0.,4.)
	g.player.rotation.y=PI
	if not pair.open(g):
		push_error("Missing duo")
		return
	var initial:=pair.yaw
	print("TAKE pair ",t," ",initial)
	pair.cloud=false
	pair.pose(0)
	for i in 300:
		g._process(1./RATE)
		g.player.hide()
		var u:=i/300.
		pair.yaw=initial+.38-.74*u
		pair.radius=3.41-1.16*u
		pair.elevation=-.109+.135*u
		pair.shift=Vector2(-.017,-.028)
		if i>=176:
			# Compose the live shot for the logo at frame left.
			pair.shift.x-=.534*smoothstep(176.,235.,i)
		if i==150:pair.toggle_cloud(g)
		pair.update(g,Vector2.ZERO,.0,.0,.0,.0)
		for n in pair.steam.size():
			var mist:=pair.steam[n]
			mist.material_override.set_shader_parameter("age",.08+.091*n+.068*sin(i*.043+n))
		g.city.update_weather(g.camera,g.wind)
		g.camera.reset_physics_interpolation()
		t+=1
		await process_frame
	pair.finish()
	g.view_lens.set_shader_parameter("aperture",.0)

func run_up(id:int)->void:
	g.stores.wardrobe.cast_lead(id)
	g.player.position=Vector3(-.53,0.,8.1)
	g.player.rotation.y=.0
	g.runner.reset()
	print("TAKE lead ",id," ",t)
	for i in 174:
		var u:=i/174.
		g.keys=[KEY_W]
		if i>78:g.keys.append(KEY_SHIFT)
		if i==105:g.toot(true)
		g.view_yaw=.0
		g._process(1./RATE)
		var foot:=g.player.position
		var eye:=foot+Vector3(.69-1.06*u,1.57-.58*u,-1.49-2.33*u)
		var aim:=foot+Vector3(0.,1.54-.42*u,.0)
		if i>=96:
			eye.y=.52+.36*u
			aim.y=1.08
			eye.x=2.47+1.04*u
			eye.z+=.76
		photo(eye,aim,24.+20.*u,.136)
		await process_frame
	g.keys.clear()

func wheels()->void:
	var series:=1 if "jet" in args else 2
	var car:Node3D
	for unit:Node3D in g.vehicle_obstacles:
		if unit.get_meta("series",0)==series and unit not in g.traffic:
			car=unit
			break
	if not car:
		push_error("Car unavailable")
		return
	var bridge:="bridge" in args
	car.position=Vector3(21.,0.,1.84) if bridge else Vector3(1.84,0.,57.)
	car.rotation=Vector3(0,-PI*.5 if bridge else .0,0)
	g.player.position=car.to_global(Vector3(-1.55,.0,.0))
	g._change_vehicle()
	if g.current_car!=car:
		push_error("Could not enter car")
		return
	print("TAKE ",car.get_meta("handling")," ",car.position)
	for i in 390:
		g.keys=[] if i<37 else [KEY_W]
		if i==111 or i==171:g.toot()
		if "slide" in args and i>=125 and i<147:g.keys=[KEY_A,KEY_SPACE]
		g._process(1./RATE)
		if not g.current_car:break
		var here:=car.global_position
		var heading:=Basis(Vector3.UP,car.rotation.y)
		var eye:=Vector3(-2.19+.010*i,.59,-5.014)
		var aim:=Vector3(0.,.674,-1.16)
		var lens:=30.
		var bank:=-.018
		if i>=64 and i<100:
			eye=Vector3(2.78,.48+float(i-64)*.013,-2.34-.045*(i-64))
			aim=Vector3(.44,.6,-1.15)
			lens=29.
		elif i>=100 and i<152:
			eye=Vector3(1.59-.027*(i-100),1.25+.025*(i-100),5.46+.03*(i-100))
			aim=Vector3(0.,.97,-1.)
			lens=46.
		elif i>=152 and i<204:
			eye=Vector3(-2.12+.015*(i-152),.73,-5.02-.03*(i-152))
			aim=Vector3(0.,.63,-.66)
			lens=27.
		elif i>=204:
			eye=Vector3(.39,2.63,6.97)
			aim=Vector3(0.,1.24,-2.87)
			lens=51.
		if i%30==0:print("DATA ",i," ",here," ",car.get_meta("speed")," ",car.rotation.y)
		photo(here+heading*eye,here+heading*aim,lens,.073,bank)
		await process_frame
