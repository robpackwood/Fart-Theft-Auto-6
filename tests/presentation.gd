extends SceneTree

# A short control for the timing of submitted frames in an empty window.
# Keep this separate from the drive so it never loads the city or its scripts.
const GROUPS := ["Empty", "One cube", "One cube with 4x MSAA"]
const FRAMES := 48

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var prefix := ProjectSettings.globalize_path("res://.build-tools/test-runs").simplify_path()
	var save := ProjectSettings.globalize_path("user://").simplify_path()
	if not save.begins_with(prefix+"/") or DisplayServer.get_name()=="headless":
		push_error("Use Test-GasCity.ps1 -CheckPresentation with the isolated test profile.")
		quit(2)
		return
	root.mode = Window.MODE_FULLSCREEN if "--drive-fullscreen" in OS.get_cmdline_user_args() else Window.MODE_WINDOWED
	var stage := Node3D.new()
	root.add_child(stage)
	var camera := Camera3D.new()
	camera.position.z = 4.0
	stage.add_child(camera)
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	stage.add_child(box)
	root.msaa_3d = Viewport.MSAA_DISABLED
	for j in 6:
		await process_frame
	print("Actual window ",root.size," arch ",Engine.get_architecture_name()," adapter ",RenderingServer.get_video_adapter_name()," vsync ",DisplayServer.window_get_vsync_mode())
	for group in GROUPS.size():
		box.visible = group > 0
		if group == 2:
			root.msaa_3d = Viewport.MSAA_4X
		var previous := Time.get_ticks_usec()
		var start := previous
		var dt := PackedFloat32Array()
		for frame in FRAMES:
			box.rotation.y += .03
			await process_frame
			var now := Time.get_ticks_usec()
			dt.append((now-previous)*.001)
			previous = now
		dt.sort()
		var fps := float(FRAMES)*1000000./maxi(previous-start,1)
		print("%s   %.2f FPS    median %.2f ms    p95 %.2f ms    focus %s" % [GROUPS[group],fps,dt[FRAMES/2],dt[floori(FRAMES*.95)],root.has_focus()])
	stage.queue_free()
	await process_frame
	print("PASS presentation")
	quit()
