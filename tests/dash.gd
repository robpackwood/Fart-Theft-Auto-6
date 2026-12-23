extends SceneTree

const Driver := preload("res://tests/test_driver.gd")
const TICK := 1.0 / 30
var game: Node3D
var race: Node3D
var failures := 0

func _initialize() -> void:
	call_deferred("test")

func check(ok: bool, label: String) -> void:
	if ok:
		print("OK ", label)
	else:
		failures += 1
		push_error("FAIL " + label)

func press(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	game._unhandled_input(event)

func tick(keys: Array) -> void:
	game.keys = keys
	game._process(TICK)

func launch() -> void:
	game = Driver.new()
	root.add_child(game)
	game.set_process(false)
	race = game.dash
	game._start_dash()
	check(game.running and race.active and not game.wedding.active, "Start standalone Gas Dash from the menu")

func saved_best() -> float:
	var saved := ConfigFile.new()
	if saved.load(race.SAVE) != OK:
		return -1.0
	return float(saved.get_value("race", "best", -1.0))

func run_course(jump: bool) -> void:
	# All travel uses normal input. Aim at the next seat and jump once on
	# its painted launch pad, leaving the actual crossing test to the game.
	var launched := -1
	for frame in 600:
		if race.finished:
			break
		var keys := [KEY_W]
		var gate: int = race.index
		if jump and gate < race.DISTANCES.size():
			var offset: float = race.LANES[gate] - game.player.position.x
			if absf(offset) > 0.13:
				keys.append(KEY_D if offset > 0 else KEY_A)
			if launched != gate and race.DISTANCES[gate] - race.distance <= 4.6:
				press(KEY_SPACE)
				launched = gate
		tick(keys)
	check(race.finished and is_equal_approx(race.distance, 100.0) and race.index == 7, "Finish 100 metres and resolve seven rings")
	check(race.target.text=="109 / 109 yd","The sprint displays yards through the finish")
	var expected := 7 if jump else 0
	check(race.hits == expected and race.streak == expected, "Count %d successful jumps" % expected)
	var penalty := 0.0 if jump else 14.0
	check(race.pace.text == "%05.2f s" % (race.elapsed + penalty), "Final clock includes %.0f seconds of penalties" % penalty)
	check(game.score == 0 and game.heat == 0 and game.npc_ids.is_empty(), "Race spectators cannot pay sandbox points or raise heat")

func check_banter() -> void:
	var person: Node3D = game.people[0]
	var cast := {}
	for walker in game.people:
		cast[game.street.speaker(walker)] = true
	check(cast.size() == game.people.size(), "Every pedestrian has a distinct speaker name")
	var words: String = game.street.reply(game, person, "fart")
	check(not words.is_empty() and game.street.reply(game, game.people[1], "fart").is_empty(), "A group produces one readable reply")
	game.game_time += 3.0
	var reply: String = game.street.reply(game, person, "horn")
	check(not reply.is_empty() and reply != words, "A horn can answer a pedestrian’s setup")
	game.game_time += 3.0
	game.expose(person, game.player.position, true)
	var points: int = game.score
	var bubble: Control = game.game_interface.local_call
	game.game_time += 3.0
	game.expose(person, game.player.position, true)
	check(is_instance_valid(bubble) and game.game_interface.local_call != bubble and points > 0 and game.score == points, "Direct repeat changes the caption without farming points")

func test() -> void:
	if not Driver.isolated_profile():
		quit(2)
		return
	seed(674)
	# A non-empty campaign fixture catches both resets and accidental writes.
	var story_path: String = preload("res://scripts/wedding.gd").SAVE
	var checkpoint := ConfigFile.new()
	checkpoint.set_value("story", "step", 5)
	checkpoint.set_value("story", "points", 3750)
	checkpoint.set_value("story", "farts", 17)
	check(checkpoint.save(story_path) == OK, "Prepare isolated story checkpoint")
	var original := FileAccess.get_file_as_bytes(story_path)
	launch()
	for frame in 15:
		tick([])
	check(not race.started and race.elapsed == 0 and race.distance == 0 and race.record == 0, "Clock waits for forward input")
	for frame in 25:
		tick([KEY_W])
	press(KEY_SPACE)
	for frame in 15:
		tick([KEY_W])
	check(race.hits == 1 and game.jump_time > 0.0, "First seat cleared before pausing in midair")
	press(KEY_ESCAPE)
	var elapsed: float = race.elapsed
	tick([KEY_W])
	check(game.paused and race.elapsed == elapsed, "Pausing stops the race clock")
	game.game_interface.retry_button.pressed.emit()
	check(not game.paused and not race.started and race.index == 0 and race.hits == 0 and game.jump_time == 0 and race.distance == 0 and race.gates[0].visible, "Pause retry restores the start line and first seat")
	run_course(false)
	var slow: float = race.elapsed + 14.0
	check(is_equal_approx(race.record, slow) and is_equal_approx(saved_best(), slow), "First finish stores the penalized result")
	var again := root.gui_get_focus_owner() as Button
	if again != null and race.finish_card.is_ancestor_of(again):
		again.pressed.emit()
	check(not race.finished and not race.started and race.hits == 0 and race.tape.visible and race.record == slow, "Focused Run Again button starts a fresh attempt and retains the best")
	run_course(true)
	var best: float = race.elapsed
	check(best < slow and is_equal_approx(race.record, best) and is_equal_approx(saved_best(), best), "A clean finish replaces the slower saved time")
	game.queue_free()
	await process_frame
	await process_frame
	launch()
	check(is_equal_approx(race.record, best), "A new scene loads the best time")
	run_course(false)
	check(is_equal_approx(race.record, best) and is_equal_approx(saved_best(), best), "A slower attempt cannot overwrite the record")
	check(game.wedding.checkpoint == 5 and game.wedding.banked == 3750 and game.wedding.farts == 17 and FileAccess.get_file_as_bytes(story_path) == original, "Race and retries leave the story checkpoint untouched")
	game.queue_free()
	await process_frame
	await process_frame
	game = Driver.new()
	root.add_child(game)
	game.set_process(false)
	game._start_run(true)
	check_banter()
	game.queue_free()
	await process_frame
	await create_timer(0.4).timeout
	if failures == 0:
		print("PASS dash")
	quit(failures)
