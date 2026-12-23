extends SceneTree
# Deterministic input, full game update and stock camera. Never inject
# key events into the OS. Use a disposable game profile.
const Driver := preload("res://tests/test_driver.gd")
const SIZE := Vector2i(2560,1440)

func _initialize() -> void:
	call_deferred("start")

func start() -> void:
	var base := ProjectSettings.globalize_path("res://.build-tools/test-runs").simplify_path()
	if not OS.get_user_data_dir().simplify_path().begins_with(base + "/"):
		quit(2)
		return
	seed(127)
	root.mode = Window.MODE_WINDOWED
	root.unfocusable = true
	root.gui_disable_input = true
	root.size = SIZE
	root.content_scale_size = SIZE
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	var g := Driver.new()
	root.add_child(g)
	g.pacing.automatic=false
	g.set_process_input(false)
	g.set_process_unhandled_input(false)
	g._start_run(true)
	var start_position: Vector3=g.player.position
	for i in range(174):
		if i==18:g.keys=[KEY_W]
		if i==70:
			g.stores.wardrobe.cast_lead(2)
			g.city.toggle_golden_hour()
		if i==119:
			g.city.change_time()
			g.city.toggle_rain(g.camera)
		await RenderingServer.frame_post_draw
		if i in [56,112,168]:
			var tag: String = ["day","sunset","rain"][i/56-1]
			var frame:=root.get_texture().get_image()
			if frame.get_size()!=SIZE or frame.save_png("user://play_"+tag+".png")!=OK:
				push_error("Play capture "+tag)
				quit(1)
				return
			print("DATA ",tag," ",g.player.position," scale ",root.scaling_3d_scale)
	var distance := start_position.distance_to(g.player.position)
	g.keys=[]
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.35).timeout
	if distance < 2.:
		push_error("Player did not travel")
		quit(1)
		return
	print("PASS play ",distance)
	quit()
