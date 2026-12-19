extends SceneTree
const Driver := preload("res://tests/test_driver.gd")
const Pacing := preload("res://scripts/frame_pacing.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if ok:
		print("OK ",message)
	else:
		failures += 1
		push_error(message)

func history(game: Node3D) -> void:
	var p: RefCounted = game.pacing
	check(Pacing.previous_session().is_empty(), "No fake data in the first session")
	for i in 900:
		p.played = (i+1)*2.0
		p.avg = 100.0 if i == 760 else 1000.0/60.0
		p.tail = p.avg*1.15
		p.worst = p.avg*1.3
		p.window_calls = 260+i
		p.window_triangles = 670000+i
		p.lighter_lighting = i==760
		p._record(game)
		if i==760 or i==890:
			p._log(game)
	check(p.trace.size()==300 and p.trace.front()[0]==1202.0 and p.trace.back()[0]==1800.0, "Ten-minute chart stays bounded through thirty minutes")
	check(p.trace[160][1]==10.0 and p.trace[160][16]==1020.0, "A five-minute drop stays associated with the right draw count")
	var reload := Pacing.previous_session()
	check(reload.size()==2 and reload[0][1]==10.0 and reload[1][1]==60.0, "A subsequent run can inspect the local report")
	check(reload.size()==2 and reload[0][19]==1. and reload[1][19]==0., "The history identifies lighter lighting during the drop")
	var f := FileAccess.open(Pacing.LOG_PATH,FileAccess.WRITE)
	f.store_line(Pacing.LEGACY_HEADER)
	f.store_line(p.rows[0].rsplit(",",true,1)[0])
	f.close()
	var legacy := Pacing.previous_session()
	check(legacy.size()==1 and legacy[0][19]==0. and legacy[0][1]==10., "Reports from earlier releases remain readable")
	f = FileAccess.open(Pacing.LOG_PATH,FileAccess.WRITE)
	f.store_line(Pacing.HEADER)
	f.store_line("1,2,broken")
	f.store_line(p.rows[0])
	f.store_line(p.rows[0])
	f.store_line(p.rows[1].replace("60.0","nan"))
	f.close()
	check(Pacing.previous_session().size()==1, "Partial and corrupt data cannot corrupt the graph")

func quality(game: Node3D) -> void:
	var prior := Engine.max_fps
	var p: RefCounted = game.pacing
	Engine.max_fps = 0
	p.restore_limit(-20)
	check(Engine.max_fps==0,"Invalid limits leave the display alone")
	p.restore_limit(30)
	for i in 32:
		p.review(33.4,36.0)
	check(p.level==0 and Engine.max_fps==30, "A deliberate 30 FPS limit is not treated as overload")
	for i in 3:
		p.review(77.0,123.0)
	check(p.level>0,"Persistent misses at the lower limit still apply Auto")
	p.cycle_limit()
	check(Engine.max_fps==0 and p.limit==0,"Display mode restores uncapped engine timing")
	Engine.max_fps = prior

func stress() -> void:
	var p := Pacing.new()
	p.limit = 60
	for i in 10:p.review(100.,150.)
	check(is_equal_approx(p.scale(),.6) and not p.lighter_lighting, "A sustained 10 FPS first reaches the scale floor on High")
	for i in 6:
		p.review(100.,150.)
		p.review(100.,150.)
		p.review(22.,30.)
	check(not p.lighter_lighting,"Intermittent dips at the floor keep full lighting")
	for i in 3:p.review(100.,150.)
	check(p.lighter_lighting and p.level==5, "Three consecutive critical windows ease lighting costs")
	for i in 34:p.review(16.6,17.)
	check(p.lighter_lighting and p.level==3, "Recovery waits for sustained success beyond two resolution steps")
	for i in 4:p.review(16.6,17.)
	check(not p.lighter_lighting and p.level==3, "Full effects return before the final steps of resolution")
	for i in 34:p.review(16.6,17.)
	check(p.level==0 and not p.lighter_lighting,"Steady recovery can regain full native detail")
	p.reset(true)
	for i in 32:p.review(100.,140.)
	check(p.level==4 and not p.lighter_lighting,"Balanced keeps its own light budget")
	p.reset(false)
	p.automatic = false
	for i in 32:p.review(100.,140.)
	check(p.level==0 and not p.lighter_lighting,"Fixed High remains untouched")
	p.automatic = true
	p.limit = 30
	for i in 32:p.review(43.,48.)
	check(p.level==5 and not p.lighter_lighting,"Severe threshold respects the chosen 30 FPS budget")
	for i in 3:p.review(77.,87.)
	check(p.lighter_lighting,"A sustained 13 FPS still qualifies on a 30 FPS target")
	p.reset(false)
	check(p.level==0 and not p.lighter_lighting,"No lighting reduction persists across profiles")

func menu(game: Node3D) -> void:
	var screen: Node = game.game_interface.settings_panel
	var report: Node = game.get_node("RenderReport")
	screen.settings()
	screen.buttons[4].pressed.emit()
	check(screen.page=="performance" and screen.history.rows.size()==300,"Performance page opens from Settings")
	var picker: Button = screen.buttons[-2]
	picker.pressed.emit()
	check(screen.history.current==160, "Find Slowest jumps to the dip")
	picker.pressed.emit()
	check(screen.history.current==299, "A second press returns to the latest sample")
	var key := InputEventKey.new()
	key.keycode = KEY_LEFT
	key.pressed = true
	screen.handle(key)
	check(screen.history.current==298, "Keyboard and directional navigation inspect a single sample")
	var pad := InputEventJoypadButton.new()
	pad.pressed = true
	pad.button_index = JOY_BUTTON_LEFT_SHOULDER
	screen.handle(pad)
	check(screen.history.current==283, "Shoulder seeks 30 seconds toward the start")
	key.keycode=KEY_PAGEDOWN
	screen.handle(key)
	check(screen.history.current==298,"Page Down seeks the same period forward")
	var save: Button = screen.buttons[-3]
	var original := FileAccess.get_file_as_bytes(Pacing.LOG_PATH)
	check(save.get_child(0).text=="SAVE SNAPSHOT","Save is available independently of the active profile")
	save.pressed.emit()
	var path: String = screen.history.snapshot
	check(not path.is_empty() and FileAccess.file_exists(path) and save.get_child(0).text=="SHOW IN FOLDER","Save creates a dated local snapshot")
	if not path.is_empty():
		var copies := FileAccess.get_file_as_string(path).strip_edges().split("\n")
		check(copies.size()==301 and copies[0]==Pacing.HEADER,"All 300 chart samples plus stable header")
		if copies.size()==301:
			var dip := copies[161].split(",")
			check(dip.size()==20 and dip[0]=="1522" and dip[1]=="10.0" and dip[16]=="1020" and dip[19]=="1","Preserved the 10 FPS interval and light setting")
		var copy := FileAccess.get_file_as_bytes(path)
		var chart := preload("res://scripts/frame_history.gd").new()
		check(not chart.save_snapshot(),"Empty charts do not create snapshots")
		chart.load_run(game.pacing)
		check(chart.save_snapshot() and chart.snapshot!=path and FileAccess.get_file_as_bytes(path)==copy,"Saving twice keeps both files intact")
		chart.free()
	check(FileAccess.get_file_as_bytes(Pacing.LOG_PATH)==original,"Snapshot never overwrites the rolling file")
	var frame_limit: Button
	var stats: Button
	for item: Button in screen.buttons:
		match item.get_child(0).text:
			"FRAME LIMIT":frame_limit=item
			"LIVE STATS":stats=item
	if not frame_limit or not stats:
		check(false,"Expected frame and overlay controls")
		return
	frame_limit.pressed.emit()
	var cfg := ConfigFile.new()
	check(cfg.load("user://graphics.cfg")==OK and cfg.get_value("graphics","frame_limit",0)==60, "Frame cap is a preference independent of the save")
	stats.pressed.emit()
	check(report.enabled and not report.meter.visible, "Overlay doesn't cover performance settings")
	screen.back()
	check(screen.page=="settings" and screen.buttons[4].has_focus(),"Controller focus returns to Performance")
	screen.close()
	report._process(0.016)
	check(report.meter.visible, "Stats resume when the panel is dismissed")
	report.toggle_meter()
	check(not report.enabled and not report.is_processing(), "Disabling stats stops the callback")

func run() -> void:
	if not Driver.isolated_profile():
		quit(2)
		return
	var game := Driver.new()
	root.add_child(game)
	game.set_process(false)
	history(game)
	quality(game)
	stress()
	menu(game)
	await process_frame
	game.queue_free()
	await process_frame
	await create_timer(.3).timeout
	if not failures:
		print("PASS frame_history")
	quit(failures)
