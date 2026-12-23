extends "res://docs/overnight/pod_fit.gd"

# Use the actual wardrobe, pose solver and cab. Freeze breathing and gaze
# at the same instant so lighting and camera comparisons are reproducible.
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
	for light in ["Day","Sun","Night"]:
		if light=="Sun":g.city.toggle_golden_hour()
		if light=="Night":g.city.change_time()
		for role in [1,2]:
			var who:String=("finger" if role==1 else "hearts")+light
			g.stores.wardrobe.cast_lead(role)
			var face:Node3D=hero.face
			face.set_process(false)
			hero.speed=0.
			hero.stride=0.
			hero._pose(.0)
			hero.performer.sync()
			for step in 8:hero.drape(1./60.)
			var aim:=face.to_global(Vector3(0,.093,.052))
			await shot(who+"Front",aim+Vector3(0,.02,.92),aim,20.)
			await shot(who+"Turn",aim+Vector3(-.44,.04,.69),aim,24.)
			await shot(who+"Side",aim+Vector3(.81,.035,.07),aim,24.)
			hero.speed=.227
			hero.stride=.91
			hero._pose(.0)
			hero.performer.sync()
			hero.drape(1./60.)
			var focus:Vector3=g.player.position+Vector3.UP*.95
			await shot(who+"Walk",focus+Vector3(-.8,.14,3.18),focus,35.)
			if light=="Day":
				var hip:=focus-Vector3.UP*.064
				await shot(who+"Hem",hip+Vector3(.47,.03,.67),hip,31.)
				var low:Vector3=g.player.position+Vector3.UP*.145
				await shot(who+"Shoes",low+Vector3(.86,.044,.75),low,27.)
			g.player.hide()
			var car:Node3D=g.cars[0]
			var cab=car.get_node("Cockpit")
			var old:=car.transform
			var shown:=car.visible
			car.position=Vector3(1.83,0,10.)
			car.rotation=Vector3.ZERO
			car.show()
			g.current_car=car
			cab._process(1.)
			if not cab.head.visible or cab.head.mesh!=hero.face.mesh:failed=true
			var target:Vector3=cab.head.to_global(Vector3(0,.06,.05))
			await shot(who+"Cab",target+Vector3(.54,.01,-.46),target,41.)
			if light=="Day":
				target+=Vector3(.03,-.27,-.29)
				await shot(who+"Grip",target+Vector3(.57,.19,.02),target,48.)
			g.current_car=null
			cab._process(1.)
			car.transform=old
			car.visible=shown
			g.player.show()
			print("DATA ",who)
		if "quick" in requests:break
	finish()
