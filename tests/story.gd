extends SceneTree

const Driver := preload("res://tests/test_driver.gd")
var game: Node3D
var story: Node
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if ok:
		print("OK ", label)
	else:
		failures += 1
		push_error("FAIL " + label)

func launch(resume: bool) -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	story = game.wedding
	game.set_process(false)
	check(game.game_interface.title_screen.visible, "Title screen")
	check(ProjectSettings.get_setting("display/window/size/mode") == Window.MODE_FULLSCREEN, "Fullscreen startup")
	var credited := false
	for label: Label in game.game_interface.title_screen.find_children("*", "Label", true, false):
		if label.text == "Built by Asstra":
			credited = true
	check(credited, "Title credit")
	game._start_run(false, false, resume)

func step(dt := 0.04) -> void:
	game._process(dt)

func park(point: Vector3, angle := 0.0) -> void:
	var car: Node3D = game.cars[0]
	car.position = point
	car.rotation.y = angle
	game.player.position = point
	car.set_meta("speed", 0.0)
	step()

func finish_dialogue() -> void:
	for i in 5:
		story.tick(6.0, Vector3.INF)
	check(story.ui.completed and not story.active, "Ending screen")
	story.ui.dismiss()
	check(not story.ui.completed and game.mission == 10, "Continue to free roam")

func run() -> void:
	if not Driver.isolated_profile():
		quit(2)
		return
	seed(673)
	launch(false)
	step()
	check(story.active and game.mission == 0 and game.destination_map.has_pin(), "New story and waypoint")
	check(story.ui.call.is_visible_in_tree() and story.ui.pic.texture.atlas == story.ui.FACES, "Opening dialogue and portrait are on screen")
	game._toggle_pause()
	var elapsed: float = game.game_time
	step()
	check(game.paused and game.game_time == elapsed, "Pause freezes the simulation")
	game._toggle_pause()
	game.toot()
	check(game.mission == 0, "A fart outside the aisle cannot start the getaway")
	for i in 15:
		step(0.05)
		game.player.position = game._player_walk(game.player.position, Vector3.FORWARD * 0.33)
	game.toot()
	step()
	check(game.mission == 1, "Objection at the microphone")
	check(story.ui.pic.texture.atlas == story.ui.TAKES and story.ui.copy.text.contains("wig"), "Jules reacts to the wig with a different expression")
	game.player.position = game.START
	game.interact()
	step()
	step()
	check(game.mission == 2 and game.current_car == story.wedding_car and game.heat == 0.0, "No police for entering the wedding car")
	game.current_car.set_meta("speed", 10.0)
	step()
	check(game.heat > 2.0 and story.getaway_started, "The moving wedding getaway starts the scripted pursuit")
	game.arrest()
	check(game.current_car == game.cars[0] and game.heat == 0.0 and game.mission == 2, "Patrol retry waits for the car to move")
	game.current_car.set_meta("speed", 10.0)
	game.toot()
	step()
	check(story.burst > 0.0, "Gas boost")
	check(story.ui.copy.text.contains("tube"), "Being caught changes the exchange on retry")
	game.heat = 0.0
	step()
	check(game.mission == 3, "Escape")
	park(story.PICKUP, -PI / 2)
	step()
	check(game.mission == 4, "Groom pickup")
	game.toot()
	check(story.mistakes == 0 and story.progress == 0, "Input ignored during the demo")
	for i in 36:
		step(0.1)
	game.toot()
	check(story.mistakes == 1 and story.progress == 0, "Wrong note replays the riff")
	story._advance_calls(1.5)
	check(story.ui.copy.text.contains("doorbell") and story.ui.who.text == "DEV", "The groom notices a flubbed duet")
	for phrase in story.RIFFS:
		for i in 45:
			step(0.1)
		for sound in phrase:
			if sound == "H":
				game.honk()
			else:
				game.toot()
			step()
	check(game.mission == 5, "Two riffs")
	game.interact()
	check(game.current_car == null, "Exit at the groom")
	game.player.position = Vector3(57.5, 0, -21.2)
	step()
	for i in [1, 0, 2]:
		game.player.position = story.CAMERAS[i]
		game.fart_cooldown = 0.0
		game.toot()
		step()
	check(game.mission == 6 and story.tiers == 3, "Fog three cameras out of order")
	game.player.position = game.city.car_exit_point(game.cars[0], game.vehicle_obstacles, game.people)
	game.interact()
	step()
	check(game.current_car == game.cars[0], "Return to the wedding car")
	park(Vector3(46, 0, -23), PI / 2)
	game._report_impact(10, Vector3.RIGHT, game.player.position)
	var top: Node3D = story.props.cake.get_child(2)
	check(story.tiers == 2 and not top.visible, "Collision knocks off the top tier")
	for i in 7:
		step(0.1)
	game.toot()
	check(story.tiers == 3 and top.visible and story.stability == 100.0, "A stationary fart restores the cake")
	story._advance_calls(1.5)
	check(story.ui.copy.text.contains("flour") and story.calls.size() == 1, "Cake recovery queues its own joke")
	story._advance_calls(5.0)
	check(story.ui.copy.text.contains("buns") and story.ui.who.text == "BRO", "Follow-up lands with the correct speaker")
	park(story.PARTY, PI / 2)
	check(game.mission == 7, "Reception")
	game.interact()
	check(game.current_car == null, "Exit for the bouquet")
	game.player.position = Vector3(0, 0, -26)
	for i in 42:
		step(0.1)
	check(story.attempts == 1, "Bouquet retry")
	for landing in story.LANDINGS:
		game.player.position = landing
		for i in 35:
			step(0.1)
	check(game.mission == 8, "Three catches")
	story.restore()
	story.clock = 0.01
	game.current_car.set_meta("speed", 3.0)
	step()
	check(story.clock == 30.0 and not story.race_started, "Race timeout grants extra time")

	# Cross the first ring from just outside it on the boost's first frame.
	park(story.COURSE[0] + Vector3.BACK * 4.16)
	var before: float = story.clock
	game.current_car.set_meta("speed", 10.0)
	game.toot()
	step()
	check(story.progress == 1 and is_equal_approx(story.clock, before + 2.0 - 0.04), "Boosted gate grants exactly two seconds")
	park(story.COURSE[0])
	check(story.progress == 1 and story.clock < before + 2.0, "A cleared gate cannot pay twice")
	for gate in story.COURSE.slice(1):
		park(gate)
	check(game.mission == 9, "Race gates")
	var saved := ConfigFile.new()
	check(saved.load(story.SAVE) == OK and saved.get_value("story", "step", -1) == 9, "Checkpoint on disk")
	var score: int = story.banked
	var farts: int = story.farts
	game.queue_free()
	await process_frame
	await process_frame
	launch(true)
	check(game.mission == 9 and game.current_car == story.wedding_car and story.checkpoint == 9, "A fresh scene resumes the saved pursuit")
	check(game.score == score and story.farts == farts and farts > 0, "Score and fart count survive reload")
	park(game.GARAGE, PI)
	game.honk()
	check(game.mission == 9, "Garage ending locked during pursuit")
	game.heat = 0.0
	step()
	game.honk()
	check(game.campaign_completed and game.mission == 10 and story.ending == "JUST MARRIED", "Quiet ending")
	finish_dialogue()
	check(saved.load(story.SAVE) == OK and saved.get_value("story", "step", -1) == 0, "Completion clears the active checkpoint")
	story.checkpoint = 9
	story.begin(true)
	game.heat = 0.0
	park(game.GARAGE, PI)
	var prior: int = story.farts
	game.toot()
	check(game.mission == 10 and story.ending == "LIVE ON AIR" and story.farts == prior + 1, "Broadcast ending")
	var march: AudioStream = game.sound.wind_player.stream
	check(march != null and march.get_length() > 2.0 and march.get_length() < 3.0, "Fart wedding march")
	finish_dialogue()
	check(game.delivery_time == 0.0, "Story independent from replays")
	game.queue_free()
	await process_frame
	await process_frame
	await create_timer(0.40).timeout
	if failures == 0:
		print("PASS story")
	quit(failures)
