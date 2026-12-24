extends CanvasLayer

# Measure time between rendered game-loop iterations using the monotonic clock.
# Simulation delta can be clamped by Godot, particularly on slow hardware.
const Press := preload("res://scripts/press.gd")
const PASSES := ["Daylight", "Sunset", "Rain at night"]
const CAPTURES := ["user://Gust-day.png", "user://Gust-sunset.png", "user://Gust-rain.png"]
const WARMUP_US := 1_500_000
const SAMPLE_US := 6_000_000
const HUD_REFRESH_US := 400_000
const REPORT := "user://render-report.txt"
const QUICK_REPORT := "user://render-report-quick.txt"

var game: Node3D
var hints: Label
var meter: Control
var enabled := false
var summary: Label
var details: Label
var action: Label
var step := -1
var automatic := false
var quick := false
var captures := false
var captured := 0
var started := 0
var previous := 0
var measuring := false
var frames := 0
var refreshed := 0
var times := PackedFloat64Array()
var results: Array[Dictionary] = []
var path := REPORT
var written := false

func _ready() -> void:
	name = "RenderReport"
	layer = 40
	game = get_parent()
	set_process(false)
	var args := OS.get_cmdline_user_args()
	automatic = args.has("--benchmark") or args.has("--benchmark-once")
	quick = automatic and args.has("--quick")
	captures = automatic and args.has("--captures")
	path = QUICK_REPORT if quick else REPORT
	if DisplayServer.get_name() == "headless":
		set_process_input(false)
		if automatic:
			printerr("A graphical display is required for the Gas City benchmark.")
			get_tree().quit(2)
		return
	_build()
	if automatic:
		if args.has("--benchmark-once") and FileAccess.file_exists(path):
			print("Gas City benchmark already saved at ", ProjectSettings.globalize_path(path))
			get_tree().quit()
			return
		_begin.call_deferred()

func _build() -> void:
	meter = Press.card(self, Rect2(438,10,404,61))
	Press.strip(meter,Rect2(0,0,404,61),Color("100e24eb"),7)
	Press.strip(meter,Rect2(10,59,383,2),Press.MINT,1)
	summary = Press.text(meter,"",Rect2(10,4,384,27),17,Press.MINT,false,HORIZONTAL_ALIGNMENT_CENTER)
	details = Press.text(meter,"",Rect2(10,29,384,24),13,Press.PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)
	details.clip_text = true
	details.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	action = Press.outline(Press.text(self,"",Rect2(300,652,680,44),16,Press.PAPER,false,HORIZONTAL_ALIGNMENT_CENTER),5)
	meter.hide()
	action.hide()

func _method() -> String:
	match RenderingServer.get_current_rendering_method():
		"forward_plus": return "Forward+"
		"gl_compatibility": return "Compatibility"
		"mobile": return "Mobile"
		_: return RenderingServer.get_current_rendering_method()

func _quality() -> String:
	var mode:=str(game.get_meta("quality_name","High")) if _method() == "Forward+" else "Standard"
	if game.pacing.lighter_lighting:mode += " (Auto)"
	return mode+(" + RT" if game.city.island.traced else " / RT off")

func refresh_quality() -> void:
	if hints:
		hints.text = "SHIFT+B   BENCHMARK      I   STATS      RAYS " + ("ON" if game.city.island.traced else "OFF")
		if _method() == "Forward+":
			hints.text += "      Q   " + ("BALANCED" if game.city.forward_lighting.balanced else "HIGH")

func _driver() -> String:
	return RenderingServer.get_current_rendering_driver_name().to_upper()

func _input(event: InputEvent) -> void:
	if game.game_interface.settings_panel.visible or (game.lunch.shift and game.lunch.shift.visible):return
	var key := event as InputEventKey
	if step >= 0:
		if key and key.pressed and not key.echo:
			if key.keycode == KEY_ESCAPE or (step == PASSES.size() and key.keycode in [KEY_ENTER,KEY_KP_ENTER]):
				_leave()
			elif step == PASSES.size() and key.keycode == KEY_O and written:
				_reveal()
		# Allow mouse interaction with the reveal button on the results screen.
		if step < PASSES.size() or not event is InputEventMouse:
			get_viewport().set_input_as_handled()
		return
	if not key or not key.pressed or key.echo or key.ctrl_pressed or key.meta_pressed or key.alt_pressed:
		return
	# Reflection and frame controls only use function keys during play.
	if key.keycode==KEY_F6 and game.running:
		game.city.island.set_tracing(not game.city.island.traced)
		refresh_quality()
		if game.running: game.message("Ray-traced reflections " + ("on" if game.city.island.traced else "off"),2.0)
		get_viewport().set_input_as_handled()
	elif key.keycode==KEY_I or (key.keycode==KEY_F3 and game.running):
		toggle_meter()
		get_viewport().set_input_as_handled()
	elif not game.running and game.game_interface.title_screen.visible:
		if key.keycode == KEY_B and game.game_interface.title_screen.page.visible:
			get_viewport().set_input_as_handled()
			if key.shift_pressed:
				_begin()
			else:
				game.game_interface.title_screen.toggle_beach()
		elif key.keycode == KEY_Q:
			refresh_quality.call_deferred()

func toggle_meter() -> void:
	if meter == null:
		_build()
	enabled = not enabled
	meter.visible = enabled and not game.game_interface.settings_panel.visible
	if enabled:
		summary.text = _method() + "     /     " + _driver()
		details.text = RenderingServer.get_video_adapter_name()
		refreshed = Time.get_ticks_usec()
		frames = 0
	set_process(enabled)

func _process(_delta: float) -> void:
	if step < 0 and enabled:
		meter.visible = not game.game_interface.settings_panel.visible
		if not meter.visible:
			refreshed = Time.get_ticks_usec()
			frames = 0
			return
	var now := Time.get_ticks_usec()
	frames += 1
	if now - refreshed >= HUD_REFRESH_US:
		var ms := (now-refreshed) / (1000.0*frames)
		summary.text = "%s   /   %s      %.1f FPS    %.1f ms" % [_method(),_driver(),1000.0/ms,ms]
		if game.running:
			details.text="%s    •    3D %d%%    •    p95 %.1f ms"%[_quality(),roundi(get_viewport().scaling_3d_scale*100.),game.pacing.tail]
		else:
			details.text = "%s    •    %s" % [RenderingServer.get_video_adapter_name(),_quality()]
		frames = 0
		refreshed = now
	if step >= 0 and step < PASSES.size():
		_sample(now)

func _begin() -> void:
	# Stay on the title scene. Do not enter, advance or save any game mode.
	if game.running or step >= 0:
		return
	game.set_meta("render_benchmark",true)
	game.game_interface.title_screen.hide()
	meter.show()
	action.show()
	summary.text = _method() + "     /     " + _driver()
	details.text = RenderingServer.get_video_adapter_name()
	refreshed = Time.get_ticks_usec()
	frames = 0
	_next_pass()
	set_process(true)

func _next_pass() -> void:
	step += 1
	if step == PASSES.size():
		_finish()
		return
	if step == 1:
		game.city.toggle_golden_hour()
	elif step == 2:
		game.city.change_time()
		game.city.toggle_rain(game.camera)
		game._update_headlights(game.cars[0])
	_camera(0.0)
	if captures:
		hide()
	action.text = "%d / 3     %s    •    Warming up       [Esc] Cancel" % [step+1,PASSES[step].to_upper()]
	times.clear()
	measuring = false
	started = Time.get_ticks_usec()
	previous = started

func _sample(now: int) -> void:
	var elapsed := now - started
	var interval := maxi(1,now-previous)
	previous = now
	times.append(interval*0.001)
	if not measuring:
		# Read back a clean fourth frame during warm-up only. Leave at least
		# two frames afterwards to keep the PNG write out of timed intervals.
		if captures and times.size() == 4:
			RenderingServer.frame_post_draw.connect(_capture.bind(step),CONNECT_ONE_SHOT)
		if (quick and times.size() >= (6 if captures else 3)) or (not quick and elapsed >= WARMUP_US and times.size() >= 8):
			measuring = true
			times.clear()
			started = now
			action.text = "%d / 3     %s    •    Measuring       [Esc] Cancel" % [step+1,PASSES[step].to_upper()]
	else:
		var fraction := times.size()/6.0 if quick else float(elapsed)/SAMPLE_US
		if fraction >= 1.0:
			results.append(statistics(times))
			_next_pass()
			return
		_camera(fraction)
	var dt := minf(interval*0.000001,0.1)
	game.game_time += dt
	game._update_wind()
	game._update_traffic(dt)
	game.vehicle_effects.road_effects(game,dt)
	game.update_people(dt)
	game.city.update_storm(dt)
	game.city.update_weather(game.camera,game.wind)
	game.art.update_surface_weather(dt)
	game._update_wagon_wipers(dt)
	game.city.pose_garden_flowers(game.wind,game.game_time)

func _camera(t: float) -> void:
	# Trace the same street at each light level, staying between the curbs.
	var cam: Camera3D = game.camera
	var z := lerpf(13.5,-20.5,t)
	cam.fov = 56.0
	cam.position = Vector3(0.8-2.2*sin(PI*t), 3.30+0.58*sin(TAU*t), z)
	cam.look_at(Vector3(2.0*cos(PI*t),1.48,z-11.5))

func _capture(index: int) -> void:
	if step != index or not is_inside_tree():
		return
	var image := get_viewport().get_texture().get_image()
	show()
	if image and not image.is_empty() and image.save_png(CAPTURES[index]) == OK:
		captured += 1
		print("Captured ",ProjectSettings.globalize_path(CAPTURES[index]))
	else:
		printerr("Could not save ",ProjectSettings.globalize_path(CAPTURES[index]))

static func statistics(samples: PackedFloat64Array) -> Dictionary:
	var ordered := samples.duplicate()
	ordered.sort()
	var count := ordered.size()
	var slow := ceili(count*0.01)
	var total := 0.0
	var tail := 0.0
	for i in count:
		total += ordered[i]
		if i >= count-slow:
			tail += ordered[i]
	return {
		"count":count, "fps":1000.0*count/total, "ms":total/count,
		"p95":ordered[ceili(0.95*count)-1], "low":1000.0*slow/tail
	}

func _report() -> String:
	var lines := PackedStringArray()
	lines.append("GAS CITY   /   RENDER TEST   /   " + Time.get_datetime_string_from_system(false,true))
	if DisplayServer.get_name() == "headless":
		lines.append("Headless functional test only. No graphics performance data.")
	if quick:
		lines.append("Quick smoke test only. Six samples per pass do not measure sustained performance.")
	lines.append("System     %s %s    %s" % [OS.get_name(),OS.get_version(),Engine.get_architecture_name()])
	lines.append("Godot      " + Engine.get_version_info().string)
	lines.append("Renderer   %s    %s    %s" % [_method(),_driver(),_quality()])
	lines.append("Ray tracing   " + ("GPU shader / island building proxies" if game.city.island.traced else "Disabled"))
	lines.append("GPU        " + RenderingServer.get_video_adapter_name())
	lines.append("API        " + RenderingServer.get_video_adapter_api_version())
	var vsync := ["Off","On","Adaptive","Mailbox"][DisplayServer.window_get_vsync_mode()] as String
	lines.append("Window     %s    3D scale %.2f    VSync %s    FPS limit %s" % [get_window().size,get_viewport().scaling_3d_scale,vsync,"Off" if Engine.max_fps == 0 else str(Engine.max_fps)])
	var extent:=preload("res://scripts/frame_pacing.gd").output_pixels(get_window())
	var pixels:=Vector2(extent)*get_viewport().scaling_3d_scale
	lines.append("3D target  %d × %d    Output  %d × %d" % [roundi(pixels.x),roundi(pixels.y),extent.x,extent.y])
	lines.append("")
	for i in PASSES.size():
		var row := results[i]
		lines.append("%s    %d frames    %.1f FPS    %.2f ms average    %.2f ms p95    %.1f FPS 1%% low" % [PASSES[i],row.count,row.fps,row.ms,row.p95,row.low])
	lines.append("")
	lines.append("The same camera traverses Gust Avenue with live traffic and walkers in each pass.")
	lines.append("Frame intervals include the active frame cap and VSync. Warm-up frames are excluded.")
	lines.append("p95 is the 95th percentile frame time. 1% low is 1000 divided by the mean of the slowest 1% of frame times in ms.")
	return "\n".join(lines)

func _finish() -> void:
	set_process(false)
	meter.hide()
	action.hide()
	var text := _report()
	if DisplayServer.get_name() != "headless":
		print(text)
	var out := FileAccess.open(path,FileAccess.WRITE)
	if out:
		out.store_line(text)
		out.flush()
		written = out.get_error() == OK
		out.close()
	if not written:
		printerr("Could not save ",ProjectSettings.globalize_path(path))
	elif DisplayServer.get_name() != "headless":
		print("Saved ",ProjectSettings.globalize_path(path))
	if automatic:
		# Let the audio thread release the current radio stream before
		# shutting down a command-line benchmark.
		var code := 0 if written and (not captures or captured == PASSES.size()) else 1
		var tree := get_tree()
		game.sound.suspend()
		game.queue_free()
		tree.create_timer(.5).timeout.connect(tree.quit.bind(code))
		return
	_results()

func _results() -> void:
	var panel := Press.card(self,Rect2(259,138,762,444))
	Press.strip(panel,Rect2(0,0,762,444),Color("100e24f9"),21)
	Press.strip(panel,Rect2(30,0,702,4),Press.MINT,2)
	Press.text(panel,"CITY BENCHMARK",Rect2(48,20,352,53),36,Press.MANGO)
	Press.text(panel,_method()+"    /    "+_driver()+"    /    "+_quality(),Rect2(389,24,322,42),16,Press.MINT,false,HORIZONTAL_ALIGNMENT_RIGHT)
	var device := Press.text(panel,RenderingServer.get_video_adapter_name()+"    •    "+str(get_window().size),Rect2(48,73,660,28),16,Press.PAPER,false)
	device.clip_text = true
	Press.strip(panel,Rect2(40,124,682,35),Color("453765"),5)
	for col in 4:
		var names := ["AVG FPS","AVG ms","P95 ms","1% LOW"]
		var keys := ["fps","ms","p95","low"]
		var x := 261 + col*111
		Press.text(panel,names[col],Rect2(x,123,108,36),15,Press.MINT,false,HORIZONTAL_ALIGNMENT_RIGHT)
		for i in results.size():
			Press.text(panel,"%.1f" % results[i][keys[col]],Rect2(x,165+43*i,108,42),22,Press.PAPER,false,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in results.size():
		Press.text(panel,PASSES[i].to_upper(),Rect2(54,165+43*i,190,42),22,Press.PAPER)
	var button := Button.new()
	button.position = Vector2(49,322)
	button.size = Vector2(348,44)
	button.focus_mode = Control.FOCUS_NONE
	button.text = "[O]   SHOW REPORT IN " + ("FINDER" if OS.get_name() == "macOS" else "FOLDER")
	button.add_theme_font_override("font",Press.typeface(false))
	button.add_theme_font_size_override("font_size",16)
	button.pressed.connect(_reveal)
	button.disabled = not written
	panel.add_child(button)
	Press.text(panel,"[ENTER]   BACK TO TITLE",Rect2(413,322,288,44),16,Press.MANGO,false,HORIZONTAL_ALIGNMENT_RIGHT)
	var file_label := Press.text(panel,ProjectSettings.globalize_path(path) if written else "Report could not be written.",Rect2(50,378,658,30),13,Press.PAPER,false)
	file_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	file_label.clip_text = true

func _reveal() -> void:
	if OS.shell_show_in_file_manager(ProjectSettings.globalize_path(path)) != OK:
		OS.shell_open(OS.get_user_data_dir())

func _leave() -> void:
	set_process(false)
	if automatic:
		get_tree().quit(2)
	else:
		get_tree().reload_current_scene.call_deferred()
