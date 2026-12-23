extends "res://docs/overnight/fleet.gd"

func section(key:String,eye:Vector3,look:Vector3)->void:
	g.camera.position=eye
	g.camera.look_at(look)
	g.camera.reset_physics_interpolation()
	var times:PackedFloat64Array=[]
	var gpu:PackedFloat64Array=[]
	var draws:PackedInt32Array=[]
	var triangles:PackedInt32Array=[]
	var shadows:PackedInt32Array=[]
	var rid:=root.get_viewport_rid()
	for k in 136:
		var start:=Time.get_ticks_usec()
		RenderingServer.force_draw(false,.01666667)
		await process_frame
		if k<40:continue
		times.append(float(Time.get_ticks_usec()-start)*.001)
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		draws.append(root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
		triangles.append(root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
		shadows.append(root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
	for values in [times,gpu,draws,triangles,shadows]:values.sort()
	print("DATA ",key," median %.2f ms, GPU %.2f ms, %d draws, %d visible, %d shadow"%[times[48],gpu[48],draws[48],triangles[48],shadows[48]])
	if draws[48]<50 or triangles[48]<100000:failed=true

func run()->void:
	if not setup():return
	g.camera.fov=56.
	for i in 8:await process_frame
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	RenderingServer.render_loop_enabled=false
	print("DATA rail groups ",g.metro.beams.keys()," size ",root.get_texture().get_size())
	for i in 2:
		await section("Gust",Vector3(.8,3.30,13.5),Vector3(2.,1.48,2.))
		await section("Windward",Vector3(-23.27,1.59,20.24),Vector3(-22.95,5.16,11.58))
		await section("Platform",Vector3(-20.794,11.123,82.213),Vector3(-19.894,10.843,75.55))
		await section("Junction",Vector3(-20.4,11.08,-55.5),Vector3(-20.299,10.284,-65.3))
		if i==0:
			g.city.change_time()
			g.city.toggle_rain(g.camera)
	RenderingServer.render_loop_enabled=true
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.45).timeout
	if not failed:print("PASS railway measurements")
	quit(int(failed))
