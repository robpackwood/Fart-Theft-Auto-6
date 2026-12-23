extends "res://docs/overnight/fleet.gd"

# Camera checks for the live actors, in the same water used by the mission.
func shot(tag:String,eye:Vector3,aim:Vector3,fov:float)->void:
	g.camera.position=eye
	g.camera.look_at(aim)
	g.camera.fov=fov
	g.camera.reset_physics_interpolation()
	g.city.update_weather(g.camera,g.wind)
	for i in 4:
		await process_frame
		RenderingServer.force_draw(false,1./30.)
	var image:=root.get_texture().get_image()
	if image.get_size()!=Vector2i(2560,1440) or image.save_jpg("user://"+tag+".jpg",.976)!=OK:failed=true

func run()->void:
	if not setup():return
	g._start_run(true)
	g.game_interface.hide()
	g.game_interface.title_screen.hide()
	g.sound.voices.gain=.0
	g.city.weather.hold=180.
	g.campaign.live=true
	g.campaign.logbook.start()
	for k in 6:await process_frame
	RenderingServer.render_loop_enabled=false
	var jar:MeshInstance3D=g.backlot.can
	var at:Vector3=jar.global_position-Vector3.UP*.21
	await shot("grip",at+Vector3(.46,.22,.79),at,39.)
	await shot("gripBack",at+Vector3(-.61,.34,-.75),at,41.)
	if "pier" in requests:
		g.campaign.logbook.done={"buns":1,"copies":1}
		g.campaign.join("tank")
		var tank=g.campaign.tank
		tank.deck.hide()
		at=tank.cans[0].global_position+Vector3.UP*1.2
		await shot("bean",at+Vector3(1.34,.79,4.48),at,42.)
		await shot("lid",at+Vector3(-1.12,3.7,1.06),at+Vector3.UP*1.02,44.)
		await shot("pickup",at+Vector3(-2.1,3.31,-8.02),at,44.)
		finish()
		return
	if "stunt" in requests:
		for job in ["buns","copies"]:
			g.campaign.logbook.begin(job)
			g.campaign.logbook.complete(job)
		g.campaign.resume_streets()
		g.campaign.join("stunt")
		g.backlot.job._carry()
		g.player.position=g.backlot.SITE+Vector3(1.,0.,6.)
		g.player.rotation.y=PI
		g.player.show()
		g.game_interface.hide()
		g.game_interface.title_screen.hide()
		var hero=g.player.get_meta("cartoon_hero")
		for i in 12:hero._process(.0167)
		at=jar.global_position
		print("DATA carried ",at," wrist ",hero.wrists[1].global_position)
		await shot("held",at+Vector3(.61,.18,.51),at-Vector3.UP*.085,48.)
		await shot("heldBack",at+Vector3(-.69,.15,-.51),at-Vector3.UP*.085,48.)
		await shot("heldFull",at+Vector3(.67,.36,2.2),g.player.position+Vector3.UP*.93,51.)
		g.backlot.job._record()
		at=jar.global_position-Vector3.UP*.219
		await shot("mark",at+Vector3(.44,.16,1.09),at,32.)
		finish()
		return
	g.campaign.join("watt")
	g.campaign.odd_jobs.deck.hide()
	g.player.hide()
	var j=g.campaign.odd_jobs.job
	var course=j.course
	var pod=j.crossing.pod
	var dir:Vector3=course.point(course.axis)
	var right:Vector3=course.point(course.side)
	pod.age=0.
	pod.show()
	var index:=0
	for k in 272:
		var pos:Vector2=course.at(145.+k*.164)
		course.water.tick(1./30.)
		course.floats(pos)
		course.water.wake(pos,course.axis,4.92,0.,0.,1.)
		pod.update(1./30.,pos,4.92,j.host)
		if k in [55,64,70,77,85,103,141,173,217,233,239,248]:
			var who:int=0 if k<95 or k==173 else 1 if k<160 else 2
			var dolphin=pod.pod[who]
			if not dolphin.visible:failed=true
			var center:Vector3=dolphin.global_position
			var distance:float=dolphin.scale.x*1.23
			await shot("swim%03d"%k,center+(right*2.95+dir*.76)*distance+Vector3.UP*.364,center,31.)
			var lane:Vector3=course.point(pos,course.water.height(pos)+1.76)
			await shot("lane%03d"%k,lane-dir*3.49,lane+dir*4.79-Vector3.UP*.61,51.)
			index+=1
		if k==71:
			var t:Transform3D=pod.pod[0].global_transform
			await shot("muzzle",t*Vector3(.91,.31,-1.37),t*Vector3(0.,.0,-.736),32.)
	var tin:MeshInstance3D=course.cans[4]
	tin.show()
	at=tin.global_position+Vector3.UP*.51
	await shot("tin",at+Vector3(1.14,.76,1.903),at,39.)
	await shot("pull",at+Vector3(-.56,1.55,.68),at+Vector3.UP*.405,37.)
	if index!=12:failed=true
	finish()

func finish()->void:
	RenderingServer.render_loop_enabled=true
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.4).timeout
	print("FAIL pod" if failed else "PASS mission captures")
	quit(int(failed))
