extends SceneTree

# Copy into tests/ in a development build, with a temporary profile.
# Optional -- --views=day,rain and --cameras=chase,corner accept subsets.
const Driver:=preload("res://tests/test_driver.gd")
const SIZE:=Vector2i(2560,1440)
var g:Driver
var failed:=false
var views:=PackedStringArray()
var cameras:=PackedStringArray()
var light:String

func _initialize()->void:call_deferred("run")

func shot(id:String,eye:Vector3,aim:Vector3,fov:float)->void:
	if not cameras.is_empty() and not cameras.has(id):return
	g.camera.position=eye
	g.camera.look_at(aim)
	g.camera.fov=fov
	g.camera.reset_physics_interpolation()
	g.city.update_weather(g.camera,g.wind)
	g.vehicle_effects.project_lamps(g)
	for i in 6:await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	var label:=id+"-"+light
	if image.get_size()!=SIZE or image.save_png("user://"+label+".png")!=OK:failed=true
	print("VIEW ",label," ",image.get_size()," draws ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," triangles ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))

func run()->void:
	var home:=ProjectSettings.globalize_path("user://").simplify_path()
	var profiles:=ProjectSettings.globalize_path("res://.build-tools/test-runs").simplify_path()
	if not home.begins_with(profiles+"/") or DisplayServer.get_name()=="headless":
		quit(2)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--views="):views=arg.trim_prefix("--views=").split(",")
		if arg.begins_with("--cameras="):cameras=arg.trim_prefix("--cameras=").split(",")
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
	var driving:=OS.get_cmdline_user_args().has("--drive")
	if driving:
		g._start_run(true)
		g.player.position=g.player_car.position+Vector3.LEFT*1.57
		g._change_vehicle()
		g.boarding.finish()
		if g.current_car!=g.player_car or g.heat!=.0:
			quit(2)
			return
	else:
		g.campaign.start_as(1)
		g.campaign.close_phone()
	for i in 20:g._process(.05)
	g.game_interface.hide()
	g.camera.cull_mask=0xfffff
	g.view_lens.set_shader_parameter("aperture",.0)
	var city:=g.city
	var weather=city.weather
	var car:Node3D=g.player_car
	var pos:=car.position
	var local:=car.global_basis
	var player:=g.player.position
	print("Cast ",pos," ",local," player ",player)
	var kit=g.city.island.upper_floors
	for batch in g.city.get_node("GulfOfGas").find_children("*","MultiMeshInstance3D",true,false):
		if kit.REACH.has(batch.name):
			var reach:float=kit.REACH[batch.name]
			if not preload("res://tests/island.gd").facade_range(batch,reach):
				failed=true
				print("WRONG ",batch.name," ",batch.visibility_range_end," ",batch.multimesh.get_aabb())
	var setups:=[["mid",750.,weather.CLEAR],["day",792.,weather.CLEAR],["later",822.,weather.CLEAR],["dusk",1085.,weather.BREEZE],
			["night",1310.,weather.CLEAR],["rain",1340.,weather.STORM],
			["drizzle",1310.,weather.DRIZZLE],["damp",1310.,weather.BREAKS],
			["shower",920.,weather.SUNSHOWER],["cloud",840.,weather.HIGH],["breaks",1000.,weather.BREAKS]]
	if "--transitions" in OS.get_cmdline_user_args():
		setups.clear()
		for t:float in [359.98,360.,365.,1079.98,1080.,1120.,1130.,1139.98,1140.]:
			setups.append(["at%d"%roundi(t*100.),t,weather.CLEAR])
	for setup in setups:
		light=setup[0]
		if not views.is_empty() and not views.has(light):continue
		weather.select(city,g.camera,setup[2])
		city.set_clock(setup[1])
		g.art.update_weather()
		g.art.update_surface_weather(20.)
		g._update_headlights(car)
		g.vehicle_effects.running_lamps(car,city.night,city.night)
		if driving:
			for near in [false,true]:
				g.close_camera=near
				g._center_view()
				for i in 140:g.update_camera(.016)
				await shot("near" if near else "drive",g.camera.position,g.camera.position-g.camera.basis.z,g.camera.fov)
		else:g.player.show()
		await shot("walk",Vector3(.8,3.30,13.5),Vector3(2.,1.48,2.),56.)
		await shot("feet",player+Vector3(-1.25,.51,1.76),player+Vector3.UP*.31,31.)
		g.player.hide()
		await shot("chase",pos+local*Vector3(.0,2.73,6.85),pos+local*Vector3(.0,.44,-2.2),60.)
		await shot("rear",pos+local*Vector3(-.43,2.02,4.48),pos+local*Vector3(.0,1.05,1.13),31.)
		await shot("wheel",pos+local*Vector3(-3.02,.78,3.62),pos+local*Vector3(-.35,.55,.7),32.)
		await shot("hood",pos+local*Vector3(3.81,1.78,-5.44),pos+Vector3.UP*.85,31.)
		await shot("handle",pos+local*Vector3(-2.58,1.06,.912),pos+local*Vector3(-.945,.684,.19),32.)
		await shot("hatch",pos+local*Vector3(1.258,.47,4.349),pos+local*Vector3(.258,.59,2.17),28.)
		await shot("muzzle",pos+local*Vector3(-1.11,.57,-3.75),pos+local*Vector3(-.212,.433,-2.23),30.)
		await shot("panel",pos+local*Vector3(-5.,1.27,2.395),pos+local*Vector3(.0,.67,.102),24.)
		await shot("nose",pos+local*Vector3(.97,.815,-3.65),pos+local*Vector3(.585,.57,-2.31),20.)
		await shot("cluster",pos+local*Vector3(.741,.86,3.76),pos+local*Vector3(.481,.797,2.27),23.)
		if cameras.has("stop") or cameras.has("turn"):
			g.vehicle_effects.brake_lamps(car,true)
			g.vehicle_effects.turn_signal(car,1.,true)
			g.vehicle_effects.reverse_lamps(car,true)
			await shot("stop",pos+local*Vector3(-.43,2.02,4.48),pos+local*Vector3(.0,1.05,1.13),31.)
			await shot("turn",pos+local*Vector3(.97,.815,-3.65),pos+local*Vector3(.585,.57,-2.31),20.)
			g.vehicle_effects.brake_lamps(car,false)
			g.vehicle_effects.turn_signal(car,.0,false)
			g.vehicle_effects.reverse_lamps(car,false)
		await shot("paving",Vector3(5.32,.71,8.2),Vector3(4.88,.23,4.41),59.)
		await shot("slabs",Vector3(-5.76,.66,11.8),Vector3(-5.18,.18,5.74),58.)
		await shot("crossing",Vector3(.80,.61,3.86),Vector3(2.58,.11,1.49),43.)
		await shot("lane",Vector3(-3.12,1.21,4.92),Vector3(-2.25,.15,-.21),52.)
		await shot("corner",Vector3(2.36,1.52,3.12),Vector3(8.,2.5,-8.),56.)
		await shot("paint",Vector3(-.42,.87,4.12),Vector3(-3.4,.08,6.49),44.)
		await shot("arcade",Vector3(1.47,1.7,21.48),Vector3(-10.33,3.16,7.1),49.)
		await shot("elevated",Vector3(12.,19.,27.),Vector3(-6.,4.,-6.),57.)
		await shot("towers",Vector3(2.,8.41,36.),Vector3(-7.,25.,-28.),54.)
		await shot("coast",Vector3(84.,37.,143.),Vector3(1.,13.,16.),53.)
		if cameras.has("cruiser") or cameras.has("pushbar"):
			var cop:=g.police
			var rest:=cop.global_transform
			var active:=cop.visible
			car.hide()
			cop.global_transform=car.global_transform
			cop.show()
			g._update_headlights(cop)
			cop.reset_physics_interpolation()
			await shot("cruiser",pos+local*Vector3(-3.024,1.41,-5.36),pos+local*Vector3(.0,.801,-.79),29.)
			await shot("pushbar",pos+local*Vector3(-1.076,.82,-3.83),pos+local*Vector3(-.26,.567,-2.076),28.)
			cop.global_transform=rest
			cop.visible=active
			car.show()
		for cell in g.city.island.WORKS:
			var slab:Dictionary=g.city.island.plates[cell]
			var base:Vector3=slab.base+slab.setback+Vector3.UP*(slab.floors*3.08+.18)
			var spin:=Basis(Vector3.UP,g.city.island.WORKS[cell][1])
			var id:="port" if cell.x<0 and cell.y<0 else "wharf" if cell.y>0 else "luff"
			var aim:=base+spin*Vector3(6.,24.,.0)
			await shot(id,base+spin*Vector3(-12.,26.,68.),aim,42.)
			await shot(id+"-deck",base+spin*Vector3(11.,8.,16.),base+Vector3.UP*5.,36.)
			await shot(id+"-cab",base+spin*Vector3(9.3,29.,13.),base+Vector3.UP*29.8,31.)
			await shot(id+"-street",base+spin*Vector3(-4.,-base.y+1.77,12.),aim,53.)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.4).timeout
	if not failed:print("PASS street_views")
	quit(int(failed))
