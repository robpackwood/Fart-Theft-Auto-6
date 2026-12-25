extends "res://scripts/gas_city.gd"

# Refuse to start a suite if a direct Godot invocation would touch a
# player's real campaign. Check the resolved save location before adding nodes.
static func isolated_profile() -> bool:
	var test_root := ProjectSettings.globalize_path("res://.build-tools/test-runs").simplify_path()
	var saves := ProjectSettings.globalize_path("user://").simplify_path()
	if DisplayServer.get_name() != "headless" or not saves.begins_with(test_root + "/"):
		push_error("Run Test-GasCity.ps1 to isolate the test saves.")
		return false
	return true

var keys: Array = []

# Geometry-only suites can finish on the same tick as the title music starts.
# Give the audio server time to release the MP3 before freeing the scene.
func stop_title_audio() -> void:
	sound.suspend()
	var music := game_interface.theme_player
	music.decks[music.TITLE].stop()
	await get_tree().process_frame
	await get_tree().process_frame

# Replaying seconds of collisions or rescues inside a single frame
# queues positional streams before the mixer has serviced a physics tick.
# Keep the scene alive for that tick and explicitly retire the voices.
func finish_playback() -> void:
	sound.suspend()
	await get_tree().physics_frame
	for player in find_children("*", "", true, false):
		if player is AudioStreamPlayer or player is AudioStreamPlayer3D or player is AudioStreamPlayer2D:
			player.stop()
	await get_tree().physics_frame
	await get_tree().process_frame

func pressed(key: Key, _button: JoyButton = JOY_BUTTON_INVALID) -> bool:
	return keys.has(key)

func axis(_axis_id: JoyAxis) -> float:
	return 0.0
