extends "res://docs/overnight/fleet.gd"

# Interleave the two assemblies in a single, frozen city. Ignore the
# first twelve draws after each switch to settle the render queues.
func select_candidate(_upgraded:bool)->void:
	pass

func compare(label:String,eye:Vector3,focus:Vector3)->void:
	g.camera.position=eye
	g.camera.look_at(focus)
	g.camera.reset_physics_interpolation()
	var times:=[[],[]]
	var hits:=[0,0]
	var visible:=[0,0]
	var shadow:=[0,0]
	for mode in [0,1,1,0,1,0,0,1]:
		select_candidate(mode==1)
		for j in 43:
			var tick:=Time.get_ticks_usec()
			RenderingServer.force_draw(false,.01666667)
			await process_frame
			if j<12:continue
			times[mode].append((Time.get_ticks_usec()-tick)*.001)
		hits[mode]=root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
		visible[mode]=root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
		shadow[mode]=root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
	for row in times:row.sort()
	print("DATA ",label," medians %.3f / %.3f ms, draws "%[times[0][62],times[1][62]],hits," geometry ",visible," shadows ",shadow)
	if mini(hits[0],hits[1])<30 or mini(visible[0],visible[1])<60000:failed=true
