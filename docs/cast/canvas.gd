extends SceneTree

const Pacing:=preload("res://scripts/frame_pacing.gd")
func _initialize()->void:call_deferred("run")

func run()->void:
	var path:=ProjectSettings.globalize_path("res://.build-tools/test-runs").simplify_path()
	if not OS.get_user_data_dir().simplify_path().begins_with(path+"/"):
		quit(2)
		return
	root.unfocusable=true
	root.content_scale_size=Vector2i(1280,720)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.mode=Window.MODE_FULLSCREEN
	var pace:=Pacing.new()
	for aspect in [Window.CONTENT_SCALE_ASPECT_KEEP,Window.CONTENT_SCALE_ASPECT_EXPAND,Window.CONTENT_SCALE_ASPECT_KEEP]:
		root.content_scale_aspect=aspect
		for i in 8:await RenderingServer.frame_post_draw
		root.oversampling_override=4.
		pace.resize(root)
		for i in 8:await RenderingServer.frame_post_draw
		var actual:=root.get_texture().get_image().get_size()
		var predicted:=Pacing.output_pixels(root)
		print("DATA ",root.size," canvas ",actual," predicted ",predicted," world ",(Vector2(actual)*root.scaling_3d_scale).round())
		if actual!=predicted or not is_equal_approx(root.scaling_3d_scale,pace.render_scale(actual)):
			push_error("Invalid scale")
			quit(1)
			return
	print("PASS fullscreen canvas")
	quit()
