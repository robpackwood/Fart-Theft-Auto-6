extends "res://docs/overnight/pod_fit.gd"

func run()->void:
	if not setup():return
	g._start_run(true)
	g.game_interface.hide()
	g.game_interface.title_screen.hide()
	g.city.weather.hold=180.
	var sports:Node3D
	for car:Node3D in g.vehicle_obstacles:
		if not sports and int(car.get_meta("series",-1))==2:sports=car
		car.hide()
	g.stores.wardrobe.cast_lead(2)
	g.player.position=Vector3(.2,0,7.6)
	g.player.rotation.y=PI
	g.player.show()
	for i in 6:await process_frame
	RenderingServer.render_loop_enabled=false
	var puff:=preload("res://scripts/gas_plume.gd").new()
	g.add_child(puff)
	puff.position=g.player.position+Vector3(.39,.27,-.28)
	var aim:=puff.position+Vector3(.32,.71,.0)
	var eye:=aim+Vector3(-.8,.22,4.24)
	g.camera.position=eye
	g.camera.look_at(aim)
	for i in 143:
		puff.drift(1./60.,Vector3(.56,.0,-.12),g.city,g.camera)
		if i in [11,37,75,141]:await shot("billow%03d"%i,eye,aim,36.)
	puff.queue_free()
	g.player.hide()
	if not sports:
		failed=true
		finish()
		return
	sports.position=Vector3(.2,0.,7.6)
	sports.rotation=Vector3.ZERO
	sports.show()
	var vent:=preload("res://scripts/radiator_steam.gd").new()
	for i in 84:
		if i%3==0:vent.vent(g,sports,.54,.95,.0)
		vent.advance(g,1./60.)
	aim=sports.position+Vector3(.45,1.18,-1.39)
	await shot("steam",aim+Vector3(3.3,.52,-2.98),aim,38.)
	vent.clear(sports)
	vent.advance(g,1./60.)
	var smoke:=preload("res://scripts/wreck_plume.gd").new()
	g.add_child(smoke)
	smoke.setup(null)
	smoke.muted=true
	for i in 187:smoke.step(1./60.,aim-Vector3.UP*.33,Vector3.ZERO,Vector3(.34,.0,.17),.86,1.)
	await shot("smoke",aim+Vector3(6.,.71,-3.82),aim+Vector3.UP*.6,46.)
	print("VIEW ejection, wind, dispersion, cooling and soot")
	finish()
