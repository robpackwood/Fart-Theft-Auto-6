extends "res://docs/overnight/fleet.gd"
# 30 fps QA frames, rendered at the normal target before reduction.
# Capture both sides along the moving train, within and outside the curve
# of the bridge, then cross below. The flight is the opening path in reverse.
const MOVES:=["near","far","cross","along","bridge","reverse","wet"]
func run()->void:
	if not setup():return
	g._start_run(true)
	g.game_interface.hide()
	g.game_interface.title_screen.hide()
	g.player.hide()
	g.city.toggle_golden_hour()
	g.city.weather.hold=240.
	g.camera.far=3600.
	for i in 8:await process_frame
	RenderingServer.render_loop_enabled=false
	var b=g.metro.tracks[1]
	for take in MOVES:
		b.reset(2,1)
		b.advance(b.DWELL+3.31)
		if take=="wet":
			g.city.change_time()
			g.city.toggle_rain(g.camera)
		for k in range(-4,60):
			var u:=maxf(.0,k/60.)
			if k>=0:g._process(1./30.)
			var p:Vector3=b.car.global_position
			var a:Vector3
			var f:Vector3
			var lens:=38.
			match take:
				"near","far","wet":
					var s:float=-1. if take=="far" else 1.
					a=p+Vector3(23.-5.*u,4.3-3.6*u,s*(9.+6.*u))
					f=p+Vector3(8.+3.*u,1.12,0.)
					lens=33.
				"cross":
					a=Vector3(123.+7.*u,4.2,-50.-34.*u)
					f=Vector3(130.+5.*u,11.,-69.-12.*u)
					lens=60.
				"along":
					a=Vector3(208.-22.*u,21.4,-66.9+u)
					f=Vector3(148.-22.*u,14.68,-69.)
				"bridge":
					a=Vector3(179.-68.*u,4.8,1.6)
					f=a+Vector3(-29.,.28,-.65)
					lens=57.
				"reverse":
					var t:float=(164.-60.*u)/180.
					a=Vector3(185.-56.*t,88.-39.*t,103.-96.*t)
					f=Vector3(17.-21.*t,25.-13.*t,-25.-32.*t)
					lens=41.-4.*t
			g.camera.position=a
			g.camera.look_at(f)
			g.camera.fov=lens
			g.city.update_weather(g.camera,g.wind)
			g.camera.reset_physics_interpolation()
			await process_frame
			RenderingServer.force_draw(false,1./30.)
			if k<0:continue
			var frame:=root.get_texture().get_image()
			if frame.get_size()!=Vector2i(2560,1440):failed=true
			frame.resize(1280,720,Image.INTERPOLATE_BILINEAR)
			if frame.save_jpg("user://%s%02d.jpg"%[take,k],.98)!=OK:failed=true
		print("DATA reviewed ",take)
	RenderingServer.render_loop_enabled=true
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.4).timeout
	print("FAIL rail" if failed else "PASS rail review captures")
	quit(int(failed))
