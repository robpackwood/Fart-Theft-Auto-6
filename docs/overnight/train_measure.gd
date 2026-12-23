extends "res://docs/overnight/rail_cost.gd"
const Train:=preload("res://scripts/metro_line.gd")

func run()->void:
	if not setup():return
	g.camera.fov=54.
	for i in 8:await process_frame
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	RenderingServer.render_loop_enabled=false
	for id in 2:
		if id==1:
			g.city.change_time()
			g.city.toggle_rain(g.camera)
		var line:Train=g.metro.tracks[id]
		var stop:int=3 if id==0 else 2
		line.reset(stop,1)
		var t:=line.car.global_transform
		var face:=t.translated_local(Vector3(0.,0.,Train.LENGTH+5.103))
		var s:float=line.stations[stop].side
		var name:String=["Windward","Crosstown"][id]
		await section(name+" cab",face*Vector3(3.04*s,1.74,4.335),face*Vector3(0.,1.19,-.871))
		await section(name+" far",face*Vector3(-7.882*s,5.193,12.416),face*Vector3(0.,1.,-5.732))
		await section(name+" interior",t*Vector3(.289,1.58,3.182),t*Vector3(-.226,.974,-1.773))
		line.advance(1.08)
		await section(name+" platform",t*Vector3(s*3.662,1.467,.547),t*Vector3(s*1.414,1.114,.0))
	RenderingServer.render_loop_enabled=true
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.42).timeout
	if not failed:print("PASS train measurements")
	quit(int(failed))
