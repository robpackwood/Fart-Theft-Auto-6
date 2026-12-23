extends "res://docs/overnight/fleet.gd"

func run()->void:
	if not setup():return
	var land:RefCounted=g.city.island
	var streets:RefCounted=land.suburbs
	var view:=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view,true)
	for i in 8:await process_frame
	RenderingServer.render_loop_enabled=false
	var cases:=[streets.ADDRESS,Vector2i(-33,-3),Vector2i(-33,0),Vector2i(-32,-3)]
	var labels:=["Cottage","Patio","Villa","Townhouse"]
	for scene in 4:
		var tile:Vector2i=cases[scene]
		var offset:Vector2=land.lots[tile].get_center()
		var outward:Vector3=streets.facings[tile]
		var wall:=Transform3D(Basis(Vector3.UP.cross(outward),Vector3.UP,outward),Vector3(offset.x,0.,offset.y))
		var route:Vector3=wall*Vector3(0.,0.,5.52)
		g.stores.windows.update(route,{})
		g.camera.fov=54.
		var rows:=[[],[],[],[],[]]
		for i in 98:
			var advance:=clampf((i-22)/75.,.0,1.)
			g.camera.position=wall*Vector3(5.41-advance*9.28,1.61,12.76-5.87*advance)
			g.camera.look_at(wall*Vector3(.21,1.98,4.08))
			g.camera.reset_physics_interpolation()
			var start:=Time.get_ticks_usec()
			RenderingServer.force_draw(false,.01667)
			await process_frame
			if i<22:continue
			rows[0].append(float(Time.get_ticks_usec()-start)*.001)
			rows[1].append(RenderingServer.viewport_get_measured_render_time_cpu(view))
			rows[2].append(root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
			rows[3].append(root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
			rows[4].append(root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
		var summary:=[]
		for series:Array in rows:
			series.sort()
			summary.append(snappedf(series[38],.01))
		print("DATA ",labels[scene]," frame / CPU ms, draws, visible and shadow triangles ",summary)
		if summary[0]<=0 or summary[2]<=0 or summary[3]<=0:failed=true
	RenderingServer.render_loop_enabled=true
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.25).timeout
	if not failed:print("PASS residential drive")
	quit(int(failed))
