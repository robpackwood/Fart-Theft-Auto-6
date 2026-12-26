extends SceneTree

# Exercise the sampling logic and menu without treating a headless run as GPU data.
const Driver := preload("res://tests/test_driver.gd")
const Report := preload("res://scripts/render_report.gd")
const SAVES := ["user://gas-city.cfg","user://side-progress.cfg","user://battle-of-the-buns.cfg","user://till-death-do-us-fart.cfg"]
var report: Report
var failures := 0

func _initialize() -> void:
	call_deferred("test")

func check(ok: bool, label: String) -> void:
	if ok:
		print("OK ",label)
	else:
		failures += 1
		push_error("FAIL " + label)

func press(code: Key, shift := false) -> void:
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = code
	key.shift_pressed = shift
	report._input(key)

func test() -> void:
	if not Driver.isolated_profile():
		quit(2)
		return
	var series := PackedFloat64Array()
	for i in 200:
		series.append(200.0-i)
	var measured := Report.statistics(series)
	check(measured.count == 200 and measured.ms == 100.5 and is_equal_approx(measured.fps,1000.0/100.5), "Mean FPS uses total frame time")
	check(measured.p95 == 190.0 and is_equal_approx(measured.low,1000.0/199.5) and series[0] == 200.0, "Frame p95 and slowest one percent on an unsorted series")
	var saved := ConfigFile.new()
	saved.set_value("records","score",479)
	saved.set_value("story","step",2)
	saved.set_value("activities","quiet_test_passed",true)
	var original := {}
	for file in SAVES:
		if saved.save(file) != OK:
			quit(2)
			return
		original[file] = FileAccess.get_file_as_bytes(file)
	var game: Node3D = load("res://main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	report = game.get_node_or_null("RenderReport")
	check(report != null and not report.is_processing() and not report.is_processing_input(), "Headless starts without a stats overlay")
	if not report:
		quit(1)
		return
	# Bypass the headless UI guard in this isolated test only.
	report._build()
	press(KEY_F3)
	check(not report.meter.visible, "Title ignores the old F3 shortcut")
	game.running=true
	press(KEY_F3)
	check(report.is_processing() and report.meter.visible, "F3 enables live statistics")
	press(KEY_I)
	check(not report.is_processing() and not report.meter.visible, "I hides the statistics and stops the sampling callback")
	game.running = true
	press(KEY_B)
	check(not game.has_meta("render_benchmark") and report.step == -1, "Gameplay keeps its own B shortcut")
	game.running = false
	report.quick = true
	report.path = Report.QUICK_REPORT
	var title = game.game_interface.title_screen
	var selection: int = title.selection
	title.advance(2.0)
	press(KEY_B)
	title.advance(13.0)
	check(title.beach and title.scene.texture.resource_path == title.BEACH_ART and not title.next.visible, "B holds alternate art across a scheduled dissolve")
	check(not game.has_meta("render_benchmark") and title.selection == selection, "Changing title art preserves selection and leaves the benchmark off")
	press(KEY_B)
	check(not title.beach and title.scene.texture.resource_path == title.VIEWS[0], "B again restores the original opening")
	press(KEY_B, true)
	check(game.has_meta("render_benchmark") and not game.running and not game.game_interface.title_screen.visible and game.camera.cull_mask != 0 and not root.disable_3d, "Title benchmark restores street rendering without opening a campaign")
	var labels := ["daylight","sunset","rain at night"]
	for i in 3:
		var wet := i == 2
		check(report.step == i and game.city.night == wet and game.city.wet == wet and (game.city.golden_hour or wet) == (i >= 1), "Benchmark enters " + labels[i])
		for j in 9:
			report._process(0.016)
	check(report.results.size() == 3 and report.results.all(func(row): return row.count == 6), "Quick mode excludes the warm-up from every pass")
	var text := FileAccess.get_file_as_string(Report.QUICK_REPORT)
	check(report.written and text.contains("Quick smoke test") and text.contains("p95") and text.contains("Rain at night") and not FileAccess.file_exists(Report.REPORT), "Diagnostic report uses the quick path only")
	check(not report.is_processing() and not game.running and not FileAccess.file_exists(Report.CAPTURES[0]), "Measurement stops on results and captures require explicit opt-in")
	game.score = game.best_score+400
	game.quiet_test_passed = false
	game._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	check(SAVES.all(func(file): return FileAccess.get_file_as_bytes(file) == original[file]), "Closing the benchmark leaves campaign and activity files byte-identical")
	press(KEY_ENTER)
	for i in 3:
		await process_frame
	check(is_instance_valid(current_scene) and current_scene.game_interface.title_screen.visible and not current_scene.has_meta("render_benchmark") and current_scene.best_score == 479, "Enter returns to a fresh title with the saved record")
	current_scene.queue_free()
	await process_frame
	await process_frame
	await create_timer(0.4).timeout
	if failures == 0:
		print("PASS render_report")
	quit(failures)
