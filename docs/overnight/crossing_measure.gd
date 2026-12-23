extends "res://docs/overnight/rail_cost.gd"

func run()->void:
	if not setup():return
	g.camera.fov=54.
	for i in 8:await process_frame
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	RenderingServer.render_loop_enabled=false
	for wet in [false,true]:
		if wet:
			g.city.change_time()
			g.city.toggle_rain(g.camera)
		var label:="Storm " if wet else "Clear "
		await section(label+"driver",Vector3(117.9,2.26,-1.72),Vector3(149.,1.83,-1.53))
		await section(label+"river",Vector3(132.,2.86,26.98),Vector3(137.,2.172,-3.66))
		await section(label+"arch",Vector3(131.,2.37,-209.72),Vector3(147.,1.782,-212.53))
		await section(label+"coast",Vector3(125.,4.13,598.21),Vector3(149.,1.21,604.01))
	RenderingServer.render_loop_enabled=true
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.42).timeout
	if not failed:print("PASS bridge measurements")
	quit(int(failed))
