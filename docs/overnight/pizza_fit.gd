extends "res://docs/overnight/pod_fit.gd"

func run()->void:
	if not setup():return
	g._start_run(true)
	g.game_interface.hide()
	g.game_interface.title_screen.hide()
	g.city.weather.hold=180.
	for i in 6:await process_frame
	RenderingServer.render_loop_enabled=false
	var tiles:Array=g.city.island.PIZZERIAS
	for i in tiles.size():
		var center:=(Vector3(tiles[i].x,0.,tiles[i].y)+Vector3(.5,0.,.5))*23.
		var at:=center+Vector3(0.,2.54,1.8)
		g.player.position=center+Vector3.BACK*6.1
		for step in 6:
			g._process(.0167)
			g.game_interface.hide()
			await process_frame
		g.player.hide()
		await shot("pizza%d"%i,center+Vector3(-2.3,2.07,15.8),at,39.)
		await shot("pizzaRoad%d"%i,center+Vector3(9.8,4.07,14.6),at,39.)
		print("VIEW Pizza Butt ",tiles[i])
	g.city.change_time()
	g.city.toggle_rain(g.camera)
	var last:Vector3=g.player.position-Vector3.BACK*6.1
	for step in 8:
		g._process(.0167)
		g.game_interface.hide()
		await process_frame
	g.player.hide()
	await shot("pizzaNight",last+Vector3(-6.,1.79,15.),last+Vector3(0.,2.55,2.),39.)
	g.campaign.live=true
	g.campaign.logbook.start()
	g.campaign.logbook.active=""
	g.player.position=last+Vector3.BACK*5.96
	var service=g.stores
	service.outside(1.)
	if service.enter() and service.inside and service.active.kind=="pizza":
		service.passage.finish()
		service.bar.hide()
		g.player.hide()
		g.game_interface.hide()
		await shot("pizzaBooths",last+Vector3(-1.,1.56,3.83),last+Vector3(.08,1.21,-.75),55.)
		await shot("pizzaPans",last+Vector3(1.1,1.59,.86),last+Vector3(1.61,1.13,.04),41.)
	else:
		failed=true
	finish()
