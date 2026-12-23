extends CanvasLayer

const Type := preload("res://scripts/air_type.gd")
const Press := preload("res://scripts/press.gd")
const CHAT_PROMPT := "Process new notes for Gas City. Review the local screenshots and my comments for each refinement."

# The installed game has no writable res://. Only the local Metal app in
# this project's dist folder can publish to the project's note queue.
static func local_inbox() -> String:
	if DisplayServer.get_name() == "headless":
		return ""
	if OS.has_feature("editor") and OS.is_debug_build():
		return "res://.devnotes"
	if not OS.has_feature("gas_metal") or not OS.has_feature("macos"):
		return ""
	var dist := OS.get_executable_path().get_base_dir().path_join("../../..").simplify_path()
	var project := dist.get_base_dir()
	if dist.get_file() != "dist" or not FileAccess.file_exists(project.path_join("project.godot")):
		return ""
	if not FileAccess.file_exists(project.path_join("tools/devnotes.cjs")):
		return ""
	return project.path_join(".devnotes")

# Godot can report errors from worker threads. Never touch the UI in callbacks.
class RecentErrors extends Logger:
	var mutex := Mutex.new()
	var entries: Array[String] = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_WARNING:
			record("%s:%d  %s" % [file, line, code if rationale.is_empty() else rationale])

	func _log_message(message: String, error: bool) -> void:
		if error:
			record(message)

	func record(message: String) -> void:
		mutex.lock()
		entries.append(message.strip_edges().left(600))
		if entries.size() > 12:
			entries.pop_front()
		mutex.unlock()

	func snapshot() -> Array[String]:
		mutex.lock()
		var result := entries.duplicate()
		mutex.unlock()
		return result

var notes_dir := "res://.devnotes"
var errors := RecentErrors.new()
var field := LineEdit.new()
var thumbnail := TextureRect.new()
var send_button := Button.new()
var copy_button := Button.new()
var copy_prompt: Callable = DisplayServer.clipboard_set
var location: Label
var coordinates: Label
var status: Label
var shot: Image
var draft: Dictionary
var previous_focus: Control
var previous_mouse: Input.MouseMode
var was_paused: bool

func _ready() -> void:
	name = "DevNotes"
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 120
	hide()
	var bindings: Dictionary = get_parent().game_interface.settings_panel.shortcuts
	bindings.controls = "Shift+F1"
	bindings.notes = "F1 or Cmd+Shift+N" if OS.has_feature("macos") else "F1"
	OS.add_logger(errors)
	_build()
	if "--check-local-notes" in OS.get_cmdline_user_args() and OS.has_feature("gas_metal"):
		call_deferred("_check_local_notes")

# Check the actual Mac export in its installed location. Only a disposable
# profile inside the build tree may run this check or save a test frame.
func _check_local_notes() -> void:
	var tests := notes_dir.get_base_dir().path_join(".build-tools/test-runs") + "/"
	if not OS.get_user_data_dir().simplify_path().begins_with(tests):
		push_error("Use an isolated test profile for the local notes check.")
		get_tree().quit(2)
		return
	notes_dir = "user://notes-%d" % Time.get_ticks_usec()
	var copied: Array[String] = []
	copy_prompt = func(message:String): copied.append(message)
	for i in 4: await RenderingServer.frame_post_draw
	var expected := get_viewport().get_texture().get_image()
	for code in [KEY_F1, KEY_ESCAPE, KEY_N]:
		for down in [true, false]:
			var key := InputEventKey.new()
			key.keycode = code
			key.pressed = down
			key.shift_pressed = code == KEY_N
			key.meta_pressed = code == KEY_N
			get_viewport().push_input(key, true)
		if visible != (code != KEY_ESCAPE) or get_tree().paused != visible:
			push_error("Note shortcut failed for key %d" % code)
			get_tree().quit(1)
			return
	var file := notes_dir.path_join(draft.screenshot)
	field.text = "Local Mac note check"
	field.text_changed.emit(field.text)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://note-overlay.png")
	copy_button.pressed.emit()
	var saved := Image.load_from_file(file)
	var record = JSON.parse_string(FileAccess.get_file_as_string(file.get_basename()+".json"))
	if saved and record and not visible and copied == [CHAT_PROMPT] and record.note == field.text:
		saved.convert(Image.FORMAT_RGB8)
		expected.convert(Image.FORMAT_RGB8)
		if saved.get_data() == expected.get_data():
			print("PASS local Mac notes, F1, Esc, Cmd+Shift+N, screenshot, note, copy prompt")
			var tree := get_tree()
			get_parent().sound.suspend()
			get_parent().queue_free()
			tree.create_timer(.5).timeout.connect(tree.quit)
			return
	push_error("The local note or captured frame failed verification.")
	get_tree().quit(1)

func _exit_tree() -> void:
	OS.remove_logger(errors)
	if visible:
		Input.mouse_mode = previous_mouse
		get_tree().paused = was_paused

func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not visible:
		# Leave Shift+F1 to the existing Controls shortcut.
		var shortcut := key and key.keycode == KEY_N and key.meta_pressed and key.shift_pressed
		if shortcut or (key and key.keycode == KEY_F1 and not key.shift_pressed):
			get_viewport().set_input_as_handled()
			if key.pressed and not key.echo:
				_open()
		return
	# While the tree is paused, only this layer handles events. Keep keyboard
	# focus in the editor and prevent gamepad navigation of underlying menus.
	if key and key.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		if key.pressed and not key.echo:
			if key.keycode == KEY_ESCAPE:
				_close()
			else:
				_send(key.meta_pressed and OS.has_feature("macos"))
	elif key and key.keycode == KEY_TAB:
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
		get_viewport().set_input_as_handled()

func _open() -> void:
	# Read the last presented frame synchronously, before changing UI or focus.
	if shot == null:
		shot = get_viewport().get_texture().get_image()
	if shot == null or shot.is_empty():
		shot = null
		push_error("Could not capture the game frame.")
		return
	var game := get_parent()
	game.pacing.sample(game, true)
	var pos: Vector3 = game.player.global_position
	var now := Time.get_unix_time_from_system()
	var utc := Time.get_datetime_string_from_unix_time(int(now))
	var millis := int(now * 1000) % 1000
	var stamp := utc.replace("-", "").replace(":", "").replace("T", "-")
	var id := "%s-%03d-%s" % [stamp, millis, Crypto.new().generate_random_bytes(4).hex_encode()]
	draft = {
		"id": id, "status": "pending", "created_at": "%s.%03dZ" % [utc, millis],
		"screenshot": id + ".png", "scene": str(game.name), "scene_path": game.scene_file_path,
		"player_position": {"x": pos.x, "y": pos.y, "z": pos.z},
		"recent_errors": errors.snapshot()
	}
	previous_focus = get_viewport().gui_get_focus_owner()
	previous_mouse = Input.mouse_mode
	was_paused = get_tree().paused
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	thumbnail.texture = ImageTexture.create_from_image(shot)
	location.text = "%s    /    %d × %d" % [game.name, shot.get_width(), shot.get_height()]
	coordinates.text = "X  %.1f      Y  %.1f      Z  %.1f" % [pos.x, pos.y, pos.z]
	field.clear()
	_update_field("")
	show()
	field.grab_focus()

func _close() -> void:
	hide()
	thumbnail.texture = null
	# An immediate second F1 can arrive while the last frame still contains
	# the dialog. Keep the clean image until the street has rendered again.
	if not RenderingServer.frame_post_draw.is_connected(_release_frame):
		RenderingServer.frame_post_draw.connect(_release_frame, CONNECT_ONE_SHOT)
	draft.clear()
	Input.mouse_mode = previous_mouse
	get_tree().paused = was_paused
	if is_instance_valid(previous_focus) and previous_focus.is_visible_in_tree():
		previous_focus.grab_focus()

func _release_frame() -> void:
	if not visible:
		shot = null

func _send(with_prompt := false) -> void:
	if not visible or field.text.strip_edges().is_empty():
		return
	draft.note = field.text.strip_edges()
	var error := _save()
	if error != OK:
		status.text = "Save failed. Retry."
		status.add_theme_color_override("font_color", Type.CORAL)
		push_error("Could not save developer note: " + error_string(error))
		field.grab_focus()
		return
	if with_prompt:
		copy_prompt.call(CHAT_PROMPT)
	_close()

func _save() -> Error:
	var error := DirAccess.make_dir_recursive_absolute(notes_dir)
	if error != OK:
		return error
	var png := notes_dir.path_join(draft.screenshot)
	var json := notes_dir.path_join(draft.id + ".json")
	if FileAccess.file_exists(json) or FileAccess.file_exists(png):
		return ERR_ALREADY_EXISTS
	# Publish the JSON last. A processor can never claim half a pair.
	error = shot.save_png(png)
	if error == OK:
		var file := FileAccess.open(json + ".tmp", FileAccess.WRITE)
		if file == null:
			error = FileAccess.get_open_error()
		else:
			file.store_string(JSON.stringify(draft, "  ") + "\n")
			file.flush()
			error = file.get_error()
			file.close()
	if error == OK:
		error = DirAccess.rename_absolute(json + ".tmp", json)
	if error != OK:
		DirAccess.remove_absolute(json + ".tmp")
		DirAccess.remove_absolute(png)
	return error

func _update_field(words: String) -> void:
	send_button.disabled = words.strip_edges().is_empty()
	copy_button.disabled = send_button.disabled
	status.text = "Esc cancels     %d / %d" % [words.length(), field.max_length]
	status.add_theme_color_override("font_color", Color("b7cbe2"))

func _build() -> void:
	var shade := ColorRect.new()
	shade.color = Color("050a19a6")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := Type.frame(shade, Rect2(0, 0, 558, 366), Type.INK, 12, 2, Color("354561"))
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	Press.strip(card, Rect2(23, 18, 207, 39), Type.SUN, 9)
	Type.label(card, "DEVELOPER NOTE", Rect2(39, 16, 190, 40), 29, Type.INK, Type.HEAD)
	Type.label(card, "GAS CITY   /   LOCAL", Rect2(290, 18, 243, 39), 17, Type.MINT, Type.NARROW, HORIZONTAL_ALIGNMENT_RIGHT)
	Type.frame(card, Rect2(24, 74, 196, 112), Color("324a69"), 3)
	thumbnail.position = Vector2(26, 76)
	thumbnail.size = Vector2(192, 108)
	thumbnail.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumbnail.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	card.add_child(thumbnail)
	Type.label(card, "SCREENSHOT ATTACHED", Rect2(242, 80, 290, 28), 20, Type.MINT, Type.NARROW)
	location = Type.label(card, "", Rect2(242, 113, 290, 28), 20, Type.PAPER, Type.BOLD)
	coordinates = Type.label(card, "", Rect2(242, 146, 290, 26), 17, Color("b7cbe2"))
	field.position = Vector2(24, 202)
	field.size = Vector2(510, 46)
	field.max_length = 480
	field.placeholder_text = "What needs fixing?"
	field.add_theme_font_override("font", Type.BODY)
	field.add_theme_font_size_override("font_size", 19)
	field.add_theme_color_override("font_color", Type.INK)
	field.add_theme_color_override("font_placeholder_color", Color("60697a"))
	field.add_theme_color_override("caret_color", Type.INK)
	field.add_theme_stylebox_override("normal", _box(Type.PAPER))
	field.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	field.text_changed.connect(_update_field)
	card.add_child(field)
	Type.label(card, "Cmd+Return saves and copies the prompt. Paste it in Codex. Notes stay on this Mac." if OS.has_feature("macos") else "Notes stay on this computer. Paste the copied prompt into Codex to request fixes.", Rect2(24, 250, 510, 36), 15, Type.PAPER, Type.NARROW)
	status = Type.label(card, "", Rect2(25, 298, 171, 39), 15)
	_button(card,send_button,"SAVE   /   ENTER",Rect2(198,298,130,42),Type.PAPER)
	_button(card,copy_button,"SAVE & COPY PROMPT",Rect2(338,298,196,42),Type.MINT)
	send_button.pressed.connect(_send)
	copy_button.pressed.connect(_send.bind(true))

func _button(card:Control, button:Button, caption:String, rect:Rect2, fill:Color) -> void:
	button.position = rect.position
	button.size = rect.size
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.text = caption
	button.add_theme_font_override("font", Type.NARROW)
	button.add_theme_font_size_override("font_size", 18)
	for state in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, _box({
			"normal": fill, "hover": Type.SUN, "pressed": Type.SUN, "disabled": Color("485775")
		}[state]))
		button.add_theme_color_override("font_color" if state == "normal" else "font_" + state + "_color", Type.INK)
	card.add_child(button)

func _box(color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(5)
	box.content_margin_left = 12
	box.content_margin_right = 12
	return box
