extends CanvasLayer

const Type := preload("res://scripts/air_type.gd")
const Press := preload("res://scripts/press.gd")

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
	get_parent().game_interface.settings_panel.shortcuts.controls = "Shift+F1"
	OS.add_logger(errors)
	_build()

func _exit_tree() -> void:
	OS.remove_logger(errors)
	if visible:
		Input.mouse_mode = previous_mouse
		get_tree().paused = was_paused

func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not visible:
		# Leave Shift+F1 to the existing Controls shortcut.
		if key and key.keycode == KEY_F1 and not key.shift_pressed:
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
				_send()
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

func _send() -> void:
	if not visible or field.text.strip_edges().is_empty():
		return
	draft.note = field.text.strip_edges()
	var error := _save()
	if error != OK:
		status.text = "Save failed. Check .devnotes and retry."
		status.add_theme_color_override("font_color", Type.CORAL)
		push_error("Could not save developer note: " + error_string(error))
		field.grab_focus()
		return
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
	status.text = "Esc to cancel     •     %d / %d" % [words.length(), field.max_length]
	status.add_theme_color_override("font_color", Color("b7cbe2"))

func _build() -> void:
	var shade := ColorRect.new()
	shade.color = Color("050a19a6")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := Type.frame(shade, Rect2(0, 0, 558, 320), Type.INK, 12, 2, Color("354561"))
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
	status = Type.label(card, "", Rect2(25, 261, 335, 39), 16)
	send_button.position = Vector2(368, 261)
	send_button.size = Vector2(166, 39)
	send_button.focus_mode = Control.FOCUS_NONE
	send_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	send_button.text = "SEND   /   ENTER"
	send_button.add_theme_font_override("font", Type.NARROW)
	send_button.add_theme_font_size_override("font_size", 19)
	for state in ["normal", "hover", "pressed", "disabled"]:
		send_button.add_theme_stylebox_override(state, _box({
			"normal": Type.MINT, "hover": Type.PAPER, "pressed": Type.SUN, "disabled": Color("485775")
		}[state]))
		send_button.add_theme_color_override("font_color" if state == "normal" else "font_" + state + "_color", Type.INK)
	send_button.pressed.connect(_send)
	card.add_child(send_button)

func _box(color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(5)
	box.content_margin_left = 12
	box.content_margin_right = 12
	return box
