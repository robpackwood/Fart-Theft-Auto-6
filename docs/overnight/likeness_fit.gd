extends "res://docs/overnight/pod_fit.gd"

func run()->void:
	if not setup():return
	g._start_run(true)
	g.game_interface.hide()
	g.game_interface.title_screen.hide()
	g.city.weather.hold=180.
	RenderingServer.global_shader_parameter_set("gas_portrait_time",.65)
	g.player.position=Vector3(.2,0,7.6)
	g.player.rotation.y=PI
	g.player.show()
	var hero=g.player.get_meta("cartoon_hero")
	hero.set_process(false)
	for k in 6:await process_frame
	RenderingServer.render_loop_enabled=false
	g.stores.wardrobe.cast_lead(2)
	var face:Node3D=hero.face
	face.set_process(false)
	hero.speed=0.
	hero.stride=0.
	hero._pose(.0)
	hero.performer.sync()
	for step in 8:hero.drape(1./60.)
	var aim:=face.to_global(Vector3(0,.092,.052))
	# The unmodified gameplay idle at three fixed positions comes first.
	var cameras:={"front":Vector3(0,.02,.92),"turn":Vector3(-.466,.027,.795),"profile":Vector3(-.886,.02,.238)}
	for angle in cameras:
		await shot(angle+"-game",aim+cameras[angle],aim,19.5)
		print("VIEW ",angle)
	await shot("counterpart",aim+Vector3(.481,.008,.781),aim,19.5)
	if "short" in requests:
		finish()
		return
	var lens:=Vector3(-.18,.012,.89)
	if "motion" in requests:
		# Evaluate the same effort curve used by a live reaction. Leave
		# time for both the jaw and the smile to return to their rest pose.
		for i in 49:
			hero.perform(1./30.,1. if i<4 else .0)
			if i in [0,3,5,7,10,13,18,22,27,32,36,40,45,48]:
				print("CUE ",i," ",hero.mood)
				await shot("cue%02d"%i,aim+lens,aim,18.)
	face.finish.set_shader_parameter("effort",Vector4(.0,.0,1.,.0))
	await shot("laugh",aim+lens,aim,19.)
	face.finish.set_shader_parameter("effort",Vector4.ZERO)
	face.finish.set_shader_parameter("speech",Vector4(.44,.01,.53,.14))
	await shot("speech",aim+lens,aim,19.)
	face.finish.set_shader_parameter("speech",Vector4(.35,.71,.0,.12))
	await shot("vowel",aim+lens,aim,19.)
	face.finish.set_shader_parameter("speech",Vector4.ZERO)
	await shot("walk",aim+Vector3(-.52,.05,1.93),aim-Vector3.UP*.29,37.)
	g.stores.wardrobe.cast_lead(1)
	await shot("finger",aim+Vector3(.11,.01,.96),aim,21.)
	g.stores.wardrobe.cast_lead(2)
	g.city.change_time()
	g.city.toggle_rain(g.camera)
	for k in 8:
		g.city.update_weather(g.camera,g.wind)
		await process_frame
	await shot("evening",aim+lens,aim,20.)
	if "motion" in requests:
		face.finish.set_shader_parameter("effort",Vector4(.0,.0,.94,.0))
		await shot("night-smile",aim+Vector3(.37,.051,.83),aim,21.)
		g.city.toggle_rain(g.camera)
		g.city.toggle_golden_hour()
		for k in 7:
			g.city.update_weather(g.camera,g.wind)
			await process_frame
		await shot("gold-smile",aim+Vector3(.31,.029,.84),aim,21.)
	print("VIEW expressions, wardrobe, dusk")
	finish()
