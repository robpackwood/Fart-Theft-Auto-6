extends "res://docs/overnight/rail_cost.gd"
const River:=preload("res://scripts/river.gd")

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
		var wall:=Vector3(River.center(24.)+River.half_width(24.),0,24.)
		await section(label+"boat",wall+Vector3(-7.8,-1.211,-1.96),wall+Vector3(-2.81,-2.362,.51))
		await section(label+"river",Vector3(136.,1.58,15.526),Vector3(141.,.24,44.252))
		await section(label+"rail",wall+Vector3(2.33,1.561,-2.714),wall+Vector3(.083,1.138,.051))
		await section(label+"driver",Vector3(161.11,2.86,44.679),Vector3(159.421,1.66,29.006))
	RenderingServer.render_loop_enabled=true
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.42).timeout
	if not failed:print("PASS landing measurements")
	quit(int(failed))
