extends SceneTree
# Command-line --resolution alone can be overridden by a fullscreen project.
func _initialize() -> void:
	call_deferred("start")

func start() -> void:
	var path := ProjectSettings.globalize_path("res://.build-tools/test-runs").simplify_path()
	if not OS.get_user_data_dir().simplify_path().begins_with(path + "/") or "--benchmark" not in OS.get_cmdline_user_args():
		quit(2)
		return
	root.mode = Window.MODE_WINDOWED
	root.unfocusable = true
	var target := Vector2i(1600,900) if "900p" in OS.get_cmdline_user_args() else Vector2i(2560,1440)
	for i in 5: await process_frame
	root.size = target
	root.content_scale_size = target
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	for i in 5: await process_frame
	print("DATA rendered pixels ", root.get_texture().get_size(), " window ",root.size)
	if Vector2i(root.get_texture().get_size()) != target:
		push_error("Size changed to " + str(root.size))
		quit(1)
		return
	seed(127)
	root.add_child(load("res://main.tscn").instantiate())
