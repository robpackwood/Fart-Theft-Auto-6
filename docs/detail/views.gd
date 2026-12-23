extends SceneTree

# Fixed cameras and animation time. The profile stays under the QA build.
var g: Node3D
var requested := OS.get_cmdline_user_args()
func _initialize() -> void:
	call_deferred("run")

func snap(label: String, eye: Vector3, aim: Vector3, fov: float) -> void:
	if not ("all" in requested or label in requested): return
	g.camera.fov = fov
	g.camera.position = eye
	g.camera.look_at(aim)
	for i in 7:
		await process_frame
		RenderingServer.force_draw(false)
	var image := root.get_texture().get_image()
	var ok := image.save_png("user://" + label + ".png")
	print("VIEW ", label, " ", image.get_size(), " ", ok)
	if image.get_size()!=Vector2i(1600,900) or ok!=OK:
		push_error("Invalid frame "+label)
		quit(1)

# The tracking camera and expression cues are staged. Sample the actual
# stride, body skin, cuff springs and hair simulation once per video frame.
func tracking(lead: Node3D) -> void:
	const Stride := preload("res://scripts/stride.gd")
	const DT := 1./30.
	const FRAMES := 150
	const PACE := 1.42
	lead.performer.set_process(false)
	g.city.toggle_golden_hour()
	for role in [1,2]:
		g.stores.wardrobe.cast_lead(role)
		if role==2: g.stores.wardrobe.wear("shades",1)
		lead.face.set_process(false)
		lead.speed = PACE/Stride.SPRINT
		for i in range(-12,FRAMES):
			var t := i*DT
			var approach := smoothstep(.025,.994,float(i)/FRAMES)
			var z := 5.3+PACE*t
			g.player.position = Vector3(-.31,0.,z)
			lead.clock = t+2.5
			lead.stride = fposmod(t*PI*PACE/Stride.length_at(PACE)+.27,TAU)
			lead._pose(0.)
			lead.performer._process(DT)
			var aim := Vector3(-.31,lerpf(.837,1.482,approach),z)
			var angle := lerpf(-.347,.281,approach)*(1. if role==1 else -1.)
			var arm := Vector3(sin(angle),.065,cos(angle))*lerpf(3.24,1.29,approach)
			g.camera.position = aim+arm
			g.camera.look_at(aim)
			g.camera.fov = lerpf(35.,21.,approach)
			lead.face.partner_eye = g.camera.position
			lead.face._process(DT)
			var effort := Vector4(0,0,smoothstep(2.5,4.12,t)*(.28 if role==1 else .62),0)
			lead.face.finish.set_shader_parameter("effort",effort)
			RenderingServer.global_shader_parameter_set("gas_portrait_time",t+.82)
			await RenderingServer.frame_post_draw
			if i<0: continue
			var img := root.get_texture().get_image()
			var index: int = i+(role-1)*FRAMES
			if img.get_size()!=Vector2i(1600,900) or img.save_jpg("user://walk%03d.jpg"%index,.99)!=OK:
				push_error("Capture failed at frame "+str(index))
				quit(1)
				return
			if i%30==0: print("WALK ",index)
	print("PASS tracking")

func run() -> void:
	var path := ProjectSettings.globalize_path("res://.build-tools/test-runs").simplify_path()
	if not OS.get_user_data_dir().simplify_path().begins_with(path + "/"):
		quit(2)
		return
	seed(127)
	root.mode = Window.MODE_WINDOWED
	print("DATA initial ",root.size)
	root.unfocusable = true
	root.gui_disable_input = true
	root.size = Vector2i(1600,900)
	root.content_scale_size = root.size
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	print("DATA ready ",root.size)
	g.set_process(false)
	g.set_process_input(false)
	g.set_process_unhandled_input(false)
	g.get_node("RenderReport").set_process_input(false)
	g.get_node("RenderReport").hide()
	g.pacing.automatic = false
	g.game_interface.hide()
	g.game_interface.title_screen.hide()
	g.camera.cull_mask = 0xfffff
	RenderingServer.global_shader_parameter_set("gas_portrait_time",.65)
	g.player.position = Vector3(.2,0,7.6)
	g.player.rotation.y = PI
	var hero: Node3D = g.player.get_meta("cartoon_hero")
	hero.set_process(false)
	if "tracking" in requested:
		await tracking(hero)
		g.sound.suspend()
		g.queue_free()
		await process_frame
		await create_timer(.5).timeout
		quit()
		return
	await snap("default",Vector3(.49,1.27,10.5),Vector3(.2,.835,7.6),36.)
	for i in [1,2]:
		var who := "finger" if i == 1 else "hearts"
		g.stores.wardrobe.cast_lead(i)
		hero._pose(0.)
		var face: Node3D = hero.face
		face.set_process(false)
		var aim := face.to_global(Vector3(0,.096,.061))
		await snap(who,aim+Vector3(-.211,.041,.74),aim,22.)
		await snap(who+"Front",aim+Vector3(.002,.025,1.),aim,17.)
		await snap(who+"Profile",aim+Vector3(.558,.045,.406),aim,25.)
		await snap(who+"Back",aim+Vector3(.32,-.13,-1.77),aim-Vector3(0,.37,0),41.)
		if i == 2: g.stores.wardrobe.wear("shades",1)
		await snap(who+"Shirt",aim+Vector3(-.4,-.17,1.63),aim-Vector3(0,.342,0),35.)
		await snap(who+"Full",aim+Vector3(.11,-.23,2.94),aim-Vector3(0,.76,0),38.)
		if "fit" in requested:
			var hip: Vector3 = g.player.position+Vector3.UP*.857
			await snap(who+"Waist",hip+Vector3(.56,-.062,.6),hip,29.)
			await snap(who+"Seat",hip+Vector3(-.52,-.045,-.74),hip,30.)
			hero.speed=.194
			hero.stride=.66
			hero._pose(.0)
			await snap(who+"Step",hip+Vector3(.742,-.083,.295),hip,30.)
			await snap(who+"Walk",hip+Vector3(-.338,.338,2.934),hip,38.)
			hero.speed=0.
			hero.stride=0.
			hero._pose(0.)
	if "pair" in requested or "all" in requested:
		var pair := preload("res://scripts/double_exposure.gd").new()
		if pair.open(g):
			await snap("duo",g.camera.position,pair.target,g.camera.fov)
			await snap("together",pair.target+Vector3(0,.276,1.73),pair.target+Vector3.UP*.128,21.8)
			pair.finish()
		else: push_error("Duo blocked")
	g.player.hide()
	await snap("lawn",Vector3(-114.7,4.3,-14.2),Vector3(-123,1.33,-13.65),56.)
	await snap("crown",Vector3(-117.2,4.62,-13.3),Vector3(-123.,4.3,-13.4),52.)
	await snap("grass",Vector3(-125,.78,-10),Vector3(-125.2,.0,-12),56.)
	await snap("park",Vector3(-138,4.3,-2.8),Vector3(-138,0,-16),56.)
	await snap("shops",Vector3(-4.7,1.6,10),Vector3(-7.,1.66,6.5),64.)
	await snap("wall",Vector3(-4.778,1.756,-8.412),Vector3(-6.998,1.637,-10.591),59.)
	await snap("stone",Vector3(-103.5,2.42,2.4),Vector3(-103.5,2.34,7.),51.)
	await snap("brick",Vector3(-98,2.8,-3.6),Vector3(-103.5,1.32,7.),56.)
	await snap("road",Vector3(-.25,.92,7.4),Vector3(.42,0.,5.7),57.)
	await snap("ring",Vector3(-36.52,.966,89.1),Vector3(-37.1,0.,91.9),53.)
	await snap("lane",Vector3(1.746,1.237,10.67),Vector3(1.96,.0,6.42),58.)
	await snap("avenue",Vector3(-61.,2.1,69.),Vector3(79.,2.,69.),62.)
	var car:Node3D = g.cars[0]
	var spot := Vector3(1.83,0.,10.)
	car.position = spot
	car.rotation = Vector3.ZERO
	car.show()
	await snap("car",spot+Vector3(3.4,1.48,-4.86),spot+Vector3(0,.75,0),33.)
	await snap("lamp",spot+Vector3(1.61,.85,-3.09),spot+Vector3(.65,.64,-1.97),38.)
	await snap("wheel",spot+Vector3(1.94,.5,-1.58),spot+Vector3(.89,.37,-1.36),40.)
	await snap("stack",spot+Vector3(.14,1.03,-.092),spot+Vector3(.0,.77,-.88),52.)
	await snap("cabin",spot+Vector3(-.29,1.12,.38),spot+Vector3(-.17,.83,-.94),75.)
	g.city.toggle_golden_hour()
	await snap("gold",Vector3(-98,2.8,-3.6),Vector3(-103.5,1.32,7.),56.)
	g.city.change_time()
	g.city.toggle_rain(g.camera)
	g._update_headlights(car)
	await snap("wet",spot+Vector3(3.4,1.48,-4.86),spot+Vector3(0,.75,0),33.)
	await snap("wetroad",Vector3(-.25,.92,7.4),Vector3(.42,0.,5.7),57.)
	await snap("night",Vector3(-61.,2.1,69.),Vector3(79.,2.,69.),62.)
	if "pair" in requested or "all" in requested:
		g.player.show()
		g.player.position = Vector3(-.312,0.,7.6)
		var pair := preload("res://scripts/double_exposure.gd").new()
		if pair.open(g):
			await snap("cover",pair.target+Vector3(0,.216,2.52),pair.target-Vector3.UP*.062,24.)
			pair.finish()
		else: push_error("Night duo blocked")
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.5).timeout
	print("PASS views")
	quit()
