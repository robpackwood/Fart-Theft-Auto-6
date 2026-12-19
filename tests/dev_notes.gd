extends SceneTree

# Run with a real window and isolated saves. Only the explicit submission
# mode writes to the project inbox. Routine test runs stay under user://.
var game: Node
var chat: CanvasLayer
var failed := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, what: String) -> bool:
	if ok:
		print("OK ", what)
	else:
		failed += 1
		push_error(what)
	return ok

func press(key: Key, shift := false, codepoint := 0) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.shift_pressed = shift
		event.unicode = codepoint if down else 0
		event.pressed = down
		root.push_input(event, true)

func hold_w(down: bool) -> void:
	# push_input alone does not update the Input singleton polled by the player.
	var event := InputEventKey.new()
	event.keycode = KEY_W
	event.physical_keycode = KEY_W
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func click_send() -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = chat.send_button.get_global_rect().get_center()
		event.pressed = down
		root.push_input(event, true)

func files() -> PackedStringArray:
	if DirAccess.dir_exists_absolute(chat.notes_dir):
		return DirAccess.get_files_at(chat.notes_dir)
	return PackedStringArray()

func test_cancel() -> void:
	var before := files()
	var time: float = game.game_time
	var gas: float = game.gas
	var pos: Vector3 = game.player.global_position
	press(KEY_F1)
	await RenderingServer.frame_post_draw
	if not check(chat.visible and chat.field.has_focus() and paused, "F1 pauses the street and focuses the note"):
		return
	press(KEY_ENTER)
	check(chat.visible and files() == before, "Empty Enter leaves the note open")
	hold_w(true)
	press(KEY_F, false, 102)
	var event := InputEventJoypadButton.new()
	event.button_index = JOY_BUTTON_DPAD_UP
	event.pressed = true
	root.push_input(event, true)
	for frame in 2:
		await RenderingServer.frame_post_draw
	check(Input.is_key_pressed(KEY_W) and pos == game.player.global_position and time == game.game_time, "Holding W cannot advance the player or clock")
	check(game.gas == gas and not game.destination_map.visible and chat.field.text.ends_with("f"), "Typing and controller input cannot fire actions or open the map")
	hold_w(false)
	var first: Image = chat.shot
	press(KEY_ESCAPE)
	check(not chat.visible and not paused and not game.paused and files() == before, "Esc discards the draft without opening Pause")
	press(KEY_F1)
	check(chat.visible and chat.shot == first and chat.field.text.is_empty(), "Immediate reopen keeps the clean frame without the previous draft")
	press(KEY_ESCAPE)
	await RenderingServer.frame_post_draw
	check(game.game_time > time, "Street resumes after Esc")

func submit(words: String, by_mouse: bool) -> void:
	var before := files()
	var was_paused: bool = game.paused
	var pos: Vector3 = game.player.global_position
	var frame := root.get_texture().get_image()
	press(KEY_F1)
	await RenderingServer.frame_post_draw
	if not check(chat.visible and chat.thumbnail.is_visible_in_tree() and chat.thumbnail.texture != null, "The draft shows the attached frame"):
		return
	for letter in words:
		press(letter.to_upper().unicode_at(0) as Key, false, letter.unicode_at(0))
	await RenderingServer.frame_post_draw
	if not check(chat.field.text == words, "The complete note reached the editor"):
		return
	root.get_texture().get_image().save_png("user://dev-notes-overlay.png")
	if by_mouse:
		click_send()
	else:
		press(KEY_ENTER)
	await RenderingServer.frame_post_draw
	check(not chat.visible and not paused and game.paused == was_paused, "Sending restores the original game state")
	var added := []
	for file in files():
		if file not in before and file.get_extension() in ["json", "png"]:
			added.append(file)
	if not check(added.size() == 2 and added[0].ends_with(".json") and added[1] == added[0].get_basename() + ".png", "Exactly one matching PNG and JSON"):
		return
	var path: String = chat.notes_dir.path_join(added[0])
	print("Saved ", ProjectSettings.globalize_path(path))
	var record: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	check(record.status == "pending" and record.note == words and record.screenshot == added[1] and record.id == added[0].get_basename(), "Pending note references its own screenshot")
	if chat.notes_dir.begins_with("user://"):
		check(record.recent_errors.has("test log entry"), "Recent error messages reach the saved note")
	var coords: Dictionary = record.player_position
	check(not record.scene.is_empty() and not record.created_at.is_empty() and record.recent_errors is Array and pos.is_equal_approx(Vector3(coords.x, coords.y, coords.z)), "Scene, time, player position and error history captured")
	var saved := Image.load_from_file(chat.notes_dir.path_join(added[1]))
	frame.convert(Image.FORMAT_RGB8)
	saved.convert(Image.FORMAT_RGB8)
	check(saved.get_size() == frame.get_size() and saved.get_data() == frame.get_data(), "Every screenshot pixel matches the frame before F1")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var live := "--submit-dev-note" in args
	var note := OS.get_environment("GAS_CITY_TEST_NOTE").strip_edges()
	var test_root := ProjectSettings.globalize_path("res://.build-tools/test-runs").simplify_path()
	if DisplayServer.get_name() == "headless" or not ProjectSettings.globalize_path("user://").simplify_path().begins_with(test_root + "/"):
		push_error("Use a rendered game and an isolated test profile under .build-tools/test-runs.")
		quit(2)
		return
	if live and note.is_empty():
		push_error("--submit-dev-note requires GAS_CITY_TEST_NOTE")
		quit(2)
		return
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280, 720)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	game = current_scene
	chat = game.get_node_or_null("DevNotes")
	if not check(chat != null, "Developer overlay available"):
		quit(1)
		return
	if not live:
		chat.notes_dir = "user://notes-" + str(Time.get_ticks_usec())
		printerr("test log entry")
	game._start_run(true)
	for frame in 3:
		await RenderingServer.frame_post_draw
	if not live:
		await test_cancel()
	press(KEY_F1, true)
	await RenderingServer.frame_post_draw
	check(game.paused and game.game_interface.settings_panel.visible and not chat.visible, "Shift+F1 opens Controls")
	check(game.game_interface.settings_panel.guide.lines[8 * 4 + 1].text == "Esc  /  Shift+F1", "The guide shows the development shortcut")
	root.get_texture().get_image().save_png("user://dev-notes-controls.png")
	var on_controls := live and "--dev-note-controls" in args
	if on_controls and not failed:
		await submit(note, false)
	press(KEY_F1, true)
	await RenderingServer.frame_post_draw
	check(not game.paused and not game.game_interface.settings_panel.visible and not chat.visible, "Shift+F1 returns to play")
	if not failed and not on_controls:
		await submit(note if live else "Check the street sign", false)
		if not failed and not live:
			await submit("Check the map", true)
	game.sound.suspend()
	game.queue_free()
	await process_frame
	await process_frame
	if not failed:
		print("PASS dev_notes")
	quit(failed)
