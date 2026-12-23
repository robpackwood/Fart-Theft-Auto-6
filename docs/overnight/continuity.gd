extends "res://docs/overnight/fleet.gd"

# Matched stills for visual regression tests. No recording or player save.
func sample(label:String, eye:Vector3, aim:Vector3, fov:float, bank:=0.)->void:
	g.camera.global_position=eye
	g.camera.look_at(aim)
	g.camera.rotate_object_local(Vector3.BACK,bank)
	g.camera.fov=fov
	g.city.update_weather(g.camera,g.wind)
	g.camera.reset_physics_interpolation()
	if label in ["running","shutdown"]:
		# Flush the previous view and allow the plume visibility to propagate.
		for i in 4:
			await process_frame
			RenderingServer.force_draw(false,1./30.)
	RenderingServer.force_draw(false,1./30.)
	await process_frame
	var shot:=root.get_texture().get_image()
	if shot.get_size()!=Vector2i(2560,1440):
		failed=true
		return
	if label.begins_with("sky"):
		shot.resize(640,360,Image.INTERPOLATE_BILINEAR)
	if shot.save_png("user://"+label+".png")!=OK:failed=true

func run()->void:
	if not setup():return
	g._start_run(true)
	g.game_interface.hide()
	g.game_interface.title_screen.hide()
	g.player.hide()
	g.city.toggle_golden_hour()
	g.camera.far=3600.
	g.city.weather.hold=220.
	for i in 8:await process_frame
	RenderingServer.render_loop_enabled=false
	# Opening flyover. Both roof transitions fall inside this interval.
	for k in range(104,166):
		var u:=float(k)/180.
		await sample("sky%03d"%k,Vector3(185.-56.*u,88.-39.*u,103.-96.*u),Vector3(17.-21.*u,25.-13.*u,-25.-32.*u),41.-4.*u,.013*sin(u*PI))
	for k in 8:
		await sample("rail%02d"%k,Vector3(150.-k*.06,21.4,-66.9+k*.003),Vector3(101.,14.68,-69.),36.)
	var plant:Node3D=g.city.get_node("Gas City Nuclear")
	var eye:=plant.to_global(Vector3(0,44,230))
	var aim:=plant.to_global(Vector3(0,71,0))
	await sample("running",eye,aim,48.)
	g.campaign.live=true
	g.campaign.logbook.start()
	g.campaign.join("watt")
	g.campaign.odd_jobs.deck.hide()
	await sample("shutdown",eye,aim,48.)
	RenderingServer.render_loop_enabled=true
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.4).timeout
	print("FAIL continuity" if failed else "PASS continuity")
	quit(1 if failed else 0)
