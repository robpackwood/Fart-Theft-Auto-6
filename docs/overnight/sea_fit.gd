extends "res://docs/overnight/pod_fit.gd"

func run()->void:
	if not setup():return
	g._start_run(true)
	g.game_interface.hide()
	g.game_interface.title_screen.hide()
	g.sound.voices.gain=.0
	g.city.weather.hold=180.
	g.campaign.live=true
	g.campaign.logbook.start()
	var flock=g.city.flock
	g.player.global_position=flock.pond.global_position+Vector3(-.71,0.,3.51)
	g.player.hide()
	for i in 6:
		g._process(.025)
		await process_frame
	RenderingServer.render_loop_enabled=false
	var body:MeshInstance3D=flock.parent
	var at:Vector3=body.global_position
	await shot("mallard",body.to_global(Vector3(.67,.32,1.03)),at+Vector3.UP*.135,28.)
	var chick:MeshInstance3D=flock.chicks[3]
	await shot("chick",chick.to_global(Vector3(.447,.33,.65)),chick.global_position+Vector3.UP*.15,29.)
	await shot("brood",chick.global_position+Vector3(-1.48,.724,1.55),chick.global_position+Vector3.UP*.15,42.)
	flock.reply(g.player.position,g.game_time)
	g.player.show()
	for k in 117:
		g.game_time+=.025
		flock.tick(g.city,g.player.position,true,.025,g.game_time)
		if k in [20,52,93]:
			var leader:Vector3=flock.chicks[0].position
			await shot("line"+str(k),leader+Vector3(1.21,.624,1.85),leader+Vector3(0.,.163,-.13),38.)
	g.campaign.join("watt")
	g.campaign.odd_jobs.deck.hide()
	g.player.hide()
	var j=g.campaign.odd_jobs.job
	var course=j.course
	var plant=j.plant
	for k in 2:
		var node:MeshInstance3D=course.markers[2+8*k]
		at=node.global_position
		course.floats(Vector2(at.x,at.z))
		await shot("beacon"+str(k),at+Vector3(4.13,2.38,5.84),at+Vector3.UP*1.45,33.)
		var ship:Node3D=course.boats[k]
		var eye:Vector3=course.point(course.at(course.crossing[k]))
		course.traffic(eye,[4.133,11.573][k])
		var ratio:float=1.52 if k else 1.
		await shot("wash"+str(k),ship.to_global(Vector3(-24.,14.,12.)*ratio),ship.to_global(Vector3(-6.,.5,0.)*ratio),42.)
	await shot("lip",plant.to_global(plant.LIP+Vector3(1.27,.99,2.43)),plant.to_global(plant.LIP),56.)
	await shot("rungs",plant.to_global(plant.LIP+Vector3(.129,-4.85,1.48)),plant.to_global(plant.LIP+Vector3.UP*(-4.8)),62.)
	await shot("fenders",plant.to_global(plant.LIP+Vector3(1.3,-6.47,10.47)),plant.to_global(plant.LIP+Vector3.UP*(-3.8)),59.)
	finish()
