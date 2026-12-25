extends SceneTree

const Driver := preload("res://tests/test_driver.gd")
const TICK := 1.0 / 30
const WEDDING_SAVE := preload("res://scripts/wedding.gd").SAVE
const TOUR_SAVE := "user://battle-of-the-buns.cfg"
var game: Node3D
var story: Node
var failures := 0

func _initialize() -> void:
	call_deferred("test")

func check(ok: bool, label: String) -> void:
	if ok:
		print("OK ", label)
	else:
		failures += 1
		push_error("FAIL %s at %s, mission %d" % [label, game.player.position, game.mission])

func launch() -> void:
	game = Driver.new()
	root.add_child(game)
	game.set_process(false)
	story = game.wedding
	check(game.game_interface.title_screen.play.has_focus(), "Story keeps first focus with a side story save")
	check(game.camera.cull_mask == 0, "Menu suppresses covered world geometry")
	game.game_interface.title_screen.play.pressed.emit()
	if game.game_interface.settings_panel.page=="players":game.game_interface.settings_panel.buttons[0].pressed.emit()
	if game.campaign.phone.visible:game.campaign.join("buns")
	check(game.camera.cull_mask != 0, "Starting a tour restores world rendering")
	check(game.running and story.active and story.tour_active, "Start Battle of the Buns from the title")

func press(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	game._unhandled_input(event)

func sim(keys: Array, seconds: float) -> void:
	game.keys = keys
	for i in roundi(seconds / TICK):
		game._process(TICK)

func drive_to(z: float) -> void:
	for frame in 150:
		if game.player.position.z <= z:
			return
		sim([KEY_W], TICK)
	check(false, "Reach z = %.1f on keyboard" % z)

func place_car(z: float, speed := 0.0) -> void:
	var car: Node3D = game.cars[0]
	car.position = Vector3(0, 0, z)
	car.rotation.y = 0
	car.set_meta("speed", speed)
	game.player.position = car.position
	sim([], TICK)

func play_jingle() -> void:
	var phrases: Array = story.tour.RIFFS
	check(phrases.size() == 2 and story.listen > 0, "Radio plays the first of two phrases")
	press(KEY_F)
	check(story.mistakes == 0 and story.progress == 0, "Ignore notes during the demo")
	sim([], 6.0)
	press(KEY_H if phrases[0][0] == "F" else KEY_F)
	check(story.mistakes == 1 and story.progress == 0 and story.listen > 0, "A wrong note replays the demo")
	for phrase in phrases:
		sim([], 6.0)
		for note in phrase:
			press(KEY_H if note == "H" else KEY_F)
			sim([], TICK)
	check(game.mission == 5, "Both horn and fart phrases unlock the finale")

func test() -> void:
	if not Driver.isolated_profile():
		quit(2)
		return
	seed(675)
	# Keep a real, different campaign in the same isolated profile throughout.
	var saved := ConfigFile.new()
	saved.set_value("story", "step", 5)
	saved.set_value("story", "points", 3750)
	saved.set_value("story", "farts", 17)
	if saved.save(WEDDING_SAVE) != OK:
		push_error("Failed to prepare isolated wedding checkpoint")
		quit(2)
		return
	var original := FileAccess.get_file_as_bytes(WEDDING_SAVE)
	launch()
	# Run the cinematic explicitly on the dummy display and check both exits.
	game.roadshow = preload("res://scripts/roadshow.gd").new()
	game.roadshow.begin(game)
	sim([],1.0)
	check(game.roadshow.live and not game.game_interface.gameplay.visible and game.mission == 0, "Opening shot holds the tour and hides overlays")
	press(KEY_W)
	check(not game.roadshow.live and game.game_interface.gameplay.visible and game.view_lens.get_shader_parameter("aperture") == 0.0, "Movement cuts to the playable camera and restores focus")
	game.roadshow = preload("res://scripts/roadshow.gd").new()
	game.roadshow.begin(game)
	sim([],3.9)
	check(not game.roadshow.live and game.game_interface.gameplay.visible and game.camera.fov >= 55.0, "Intro finishes automatically with the shoulder view")
	press(KEY_F1)
	sim([],TICK)
	check(game.showing_help and game.game_interface.settings_panel.page=="controls" and game.paused, "Controls open in Settings and pause play")
	press(KEY_F1)
	sim([],TICK)
	check(not game.showing_help and not game.game_interface.settings_panel.visible and not game.paused, "Play resumes without a permanent guide")
	press(KEY_F)
	check(game.mission == 0 and game.current_car == null, "Start on foot and reject auditions away from the mic")
	sim([KEY_W], 1.15)
	var origin: Vector3 = story.tour.show_art.stage.global_position
	var audience_ready := true
	for i in 4:
		var fan: Node3D = game.people[i]
		var sight := fan.position.direction_to(game.player.position)
		audience_ready = audience_ready and absf(fan.position.x) > 1.7 and (-fan.basis.z).dot(sight) > 0.94
		for box: AABB in story.tour.show_art.CAMERA_RIG:
			audience_ready = audience_ready and not box.has_point(fan.position - origin + Vector3.UP)
	check(audience_ready, "The front row faces the player from clear spots beside the mic")
	var clear := true
	var distance := INF
	for frame in 121:
		game.view_yaw = TAU * float(frame) / 120.0
		game.update_camera(TICK)
		var cam: Vector3 = game.camera.position - origin
		var face: Vector3 = game.player.position - origin + Vector3.UP * 1.61
		distance = minf(distance, cam.distance_to(face))
		clear = clear and AABB(Vector3(-2.97, 2.11, -2.70), Vector3(5.94, 2.43, 0.46)).intersects_segment(cam, face) == null
	check(clear and distance > 1.0, "Full orbit at the microphone keeps the player in front of the marquee")
	game.view_yaw = 0.0
	game.update_camera(1.0)
	press(KEY_F)
	sim([], TICK)
	check(game.mission == 1, "Audition at the microphone")
	sim([KEY_S], 1.1)
	press(KEY_E)
	sim([], 0.2)
	check(game.mission == 2 and game.current_car == game.cars[0], "Get into the blue car")
	place_car(-9.0)
	var top: Vector2 = game.camera.unproject_position(story.target + Vector3.UP*4.38)
	check(story.ui.pointer.visible and story.ui.pointer.position.y+15.0 < top.y, "Distance and arrow clear the top of the first boost gate")
	drive_to(-16.0)
	press(KEY_F)
	drive_to(-25.0)
	check(story.exhaust.visible and story.burst > 0.0, "A rolling boost lights the tailpipes")
	check(story.progress == 1, "Cross the first gate after boosting on approach")
	press(KEY_ESCAPE)
	game.game_interface.retry_button.pressed.emit()
	check(not game.paused and game.mission == 2 and story.progress == 0 and game.current_car == game.cars[0], "Retry resets the gates and restores the car")
	check(not story.exhaust.visible, "Retry cuts the exhaust jets")
	var blue:Node3D=game.current_car
	check(game.city.car_fits(blue.position,0.,game.vehicle_obstacles,blue,blue.position,game.people)
		and game.city.car_fits(blue.position+Vector3.FORWARD*4.,0.,game.vehicle_obstacles,blue,blue.position),
		"Retry finds a clear approach among live cross traffic")
	drive_to(-29.0)
	check(story.progress == 0, "Crossing without a boost leaves the gate open")
	# Line up repeat passes and a return trip to the skipped gate.
	for gate in [2, 2, 1, 3]:
		place_car(-23.0 * gate + 1.0, 8.0)
		press(KEY_F)
		sim([KEY_W], 0.65)
		if gate == 2:
			check(story.progress == 1, "Second gate pays once even after a repeat pass")
		elif gate == 1:
			check(story.progress == 2, "Recover the missed first gate")
	check(game.mission == 3, "Three distinct gates unlock the station")
	if story.calls.size() == 2:
		story._advance_calls(6.0)
	var question: String = story.ui.copy.text
	var voice: AudioStream = game.sound.voices.dialogue.stream
	place_car(-87.0, 8.0)
	check(game.mission == 3, "A rolling car cannot start the radio show")
	place_car(-87.0)
	sim([], 0.25)
	check(question.contains("coffee?") and story.ui.copy.text == question and story.ui.call.visible and game.sound.voices.dialogue.stream == voice and story.call_left > 0.0, "A fast park lets Flo finish her question")
	story._advance_calls(story.call_left + TICK)
	check(story.ui.copy.text.begins_with("Half a teaspoon") and story.calls.size() == 2, "Len answers once before the jingle")
	check(game.mission == 4 and saved.load(TOUR_SAVE) == OK and saved.get_value("story", "step", -1) == 4, "Parking saves a separate tour checkpoint")
	var points: int = story.banked
	var farts: int = story.farts
	check(FileAccess.get_file_as_bytes(WEDDING_SAVE) == original, "Tour and retry preserve the wedding checkpoint")
	game.queue_free()
	await process_frame
	await process_frame
	launch()
	check(game.mission == 4 and game.current_car == game.cars[0], "The title button resumes the parked radio show")
	check(game.score == points and story.farts == farts and farts > 0, "Restore the radio score and fart count")
	play_jingle()
	press(KEY_E)
	check(game.current_car == null, "Exit the car for the live finale")
	for i in 40:
		if not game.boarding.active:break
		sim([], .08)
	check(not game.boarding.active and game.player.visible,"Finish stepping out before the live finale")
	sim([KEY_W], 1.6)
	check(game.player.position.distance_to(Vector3(0, 0, -95)) < 3.0, "Walk to the giant bean")
	for i in 3:
		press(KEY_F)
		press(KEY_F)
		sim([], 0.65)
		check(story.progress == i + 1 and game.mission == 5, "Inflate once per cooldown, puff %d" % (i + 1))
	check(story.ui.copy.text.contains("fart jump") and not story.ui.copy.text.contains("Keep farting"), "Full bean prompts the final jump immediately")
	press(KEY_SPACE)
	sim([], 1.0)
	for i in 5:
		story.tick(6.0, Vector3.INF)
	check(story.ui.completed and not story.active, "A fart jump pops the bean and ends the show")
	story.ui.dismiss()
	check(not story.ui.completed and game.mission == 10 and not game.campaign_completed, "Return to free roam without completing the wedding")
	check(saved.load(TOUR_SAVE) == OK and saved.get_value("story", "step", -1) == 0, "Clear the finished tour checkpoint")
	check(FileAccess.get_file_as_bytes(WEDDING_SAVE) == original, "Wedding save remains byte-for-byte intact after the ending")
	check(game.radio.debut_pending, "The winning jingle is queued on the car radio")
	game.player.position = game.cars[0].position + Vector3.RIGHT * 2.2
	game.interact()
	press(KEY_J)
	check(game.radio.debut_note == 0 and not game.radio.debut_pending, "Tuning in starts the debut single")
	sim([], 4.0)
	check(game.radio.debut_note == -1, "The radio completes the two phrases")
	game.queue_free()
	await process_frame
	await process_frame
	await create_timer(0.4).timeout
	if failures == 0:
		print("PASS air")
	quit(failures)
