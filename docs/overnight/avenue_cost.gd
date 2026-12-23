extends "res://docs/overnight/avenue.gd"

# Reuse the survey's exact camera transforms, weather changes and traffic steps.
# Count visible and shadow passes separately. These are offscreen elapsed times,
# not GPU timestamps or a prediction of the frame rate while driving.
func frame(tag:String,eye:Vector3,focus:Vector3,fov:float)->void:
	g.camera.fov=fov
	g.camera.position=eye
	g.camera.look_at(focus)
	g.camera.reset_physics_interpolation()
	var times:=PackedFloat64Array()
	var calls:=PackedInt32Array()
	var primitives:=PackedInt32Array()
	var shadows:=PackedInt32Array()
	RenderingServer.render_loop_enabled=false
	for i in 95:
		var start:=Time.get_ticks_usec()
		RenderingServer.force_draw(false,1./60.)
		await process_frame
		if i<32:continue
		times.append((Time.get_ticks_usec()-start)*.001)
		calls.append(root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
		primitives.append(root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
		shadows.append(root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
	RenderingServer.render_loop_enabled=true
	times.sort()
	calls.sort()
	primitives.sort()
	shadows.sort()
	print("COST %s %.3f %.3f %d %d %d %.2f %.2f" % [tag,times[31],times[59],calls[31],primitives[31],shadows[31],
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576.,
		Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED)/1048576.])
	if calls[31]<30 or primitives[31]<60000 or root.get_texture().get_size()!=Vector2(2560,1440) or not is_equal_approx(root.scaling_3d_scale,1.):
		push_error("Invalid scene size or render counters for "+tag)
		failed=true
