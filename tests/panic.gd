extends SceneTree

const Driver := preload("res://tests/test_driver.gd")
const STEP := 1.0/60.0
var game: Node3D
var person: Node3D
var friend: Node3D
var car: Node3D
var panic: Node3D
var failures := 0

func _initialize() -> void:
	call_deferred("test")

func check(ok: bool, label: String) -> void:
	if ok:
		print("OK ",label)
	else:
		failures += 1
		push_error("FAIL "+label)

func lane(speed: float, z: float, x := 0.0) -> void:
	panic.reset(person)
	panic.reset(friend)
	friend.hide()
	game.injuries.reset(person)
	game.vehicle_effects.release_driver(car)
	car.position = Vector3.ZERO
	car.rotation = Vector3.ZERO
	car.set_meta("speed",speed)
	car.set_meta("side_speed",0.0)
	person.position = Vector3(x,0,z)
	person.set_meta("walk_velocity",Vector3.ZERO)

func predictions() -> void:
	lane(0.0,-4.0)
	panic.advance(game,STEP)
	check(not panic.is_active(person),"A parked vehicle leaves walkers alone")
	lane(3.9,-5.0)
	panic.advance(game,STEP)
	check(not panic.is_active(person),"No screaming in slow traffic")
	lane(19.0,3.0)
	panic.advance(game,STEP)
	check(not panic.is_active(person),"A passing car does not scare someone behind it")
	lane(19.0,-14.0,2.75)
	panic.advance(game,STEP)
	check(not panic.is_active(person),"A pedestrian clear of the lane keeps walking")
	var listener = person.get_meta("portrait").listener
	check(listener.checking() and listener.target().is_equal_approx(car.position+Vector3.UP*1.18),"A near miss earns a glance without a scream")
	person.set_meta("walk_velocity",Vector3.LEFT*2.2)
	panic.advance(game,STEP)
	check(panic.is_active(person),"Prediction includes pedestrians crossing into the lane")
	lane(-10.0,9.0)
	panic.advance(game,STEP)
	check(panic.is_active(person),"Pedestrians see reversing vehicles approaching")
	lane(16.0,-14.0,0.31)
	var parked: Node3D = game.cars[2]
	parked.position = Vector3(2.2,0,-14.0)
	parked.rotation = Vector3.ZERO
	parked.show()
	for i in 42:
		panic.advance(game,STEP)
	check(person.position.x < -1.4,"A parked car on the near side redirects the escape")
	parked.hide()

func maneuvers() -> void:
	var volume := 0
	for speed: float in [8.0,17.0,24.0]:
		for rate: float in [30.0,60.0,120.0]:
			lane(speed,-2.53-speed*0.78,-0.36)
			for step in int(0.80*rate):
				panic.advance(game,1.0/rate)
				car.position.z -= speed/rate
			if person.position.x < -1.4:
				volume += 1
	check(volume==9,"Escapes work at three approach speeds at 30, 60 and 120 Hz")
	lane(16.0,-15.0,-0.28)
	friend.show()
	friend.position = Vector3(0.43,0,-15.0)
	friend.set_meta("walk_velocity",Vector3.ZERO)
	for i in 48:
		panic.advance(game,STEP)
	check(person.position.x < -1.4 and friend.position.x > 1.4,"A pair crossing the road can separate to opposite sides")
	lane(20.0,-7.0)
	panic.advance(game,STEP)
	panic.reset(person)
	check(not panic.is_active(person) and not person.has_meta("shout_at"),"Returning an actor to the island pool clears reactions")

func drive() -> void:
	lane(16.0,-14.0)
	game.player.position = car.position
	for i in 18:
		game._process(STEP)
	check(panic.is_active(person) and panic.active[person].pose.influence > 0.25,"A live approach raises arms and triggers flight")
	var voiced := false
	for voice: AudioStreamPlayer3D in panic._voices:
		if voice.stream and voice.position.distance_to(person.position)<2.0 and voice.volume_db>-20.0:
			voiced = true
	check(voiced and person.has_meta("shout_at"),"The frightened pedestrian voices a spatial cry")
	var at := person.position
	game.paused = true
	game._process(0.20)
	game.paused = false
	check(person.position == at,"Pause freezes the escape")
	for i in 86:
		game._process(STEP)
	check(absf(person.position.x)>1.7 and car.position.z < -16.5 and not game.injuries.is_active(person),"A pedestrian with time to react clears the moving car")
	check(not panic.is_active(person),"Ordinary navigation resumes after the threat passes")
	lane(22.0,-3.33)
	for i in 4:
		game._process(STEP)
	check(not panic.is_active(person) and game.injuries.is_active(person) and person.has_meta("shout_at"),"A point-blank impact preempts the dodge and still triggers a cry")

func test() -> void:
	if not Driver.isolated_profile():
		quit(2)
		return
	seed(408)
	game = Driver.new()
	root.add_child(game)
	game.set_process(false)
	game._start_run(true)
	panic = game.panic
	game.player.hide()
	person = game.people[0]
	friend = game.people[1]
	car = game.cars[0]
	game.current_car = car
	for walker: Node3D in game.people:
		walker.hide()
	for other: Node3D in game.vehicle_obstacles:
		other.hide()
	person.show()
	car.show()
	predictions()
	maneuvers()
	drive()
	game.queue_free()
	await process_frame
	await create_timer(0.35).timeout
	if failures==0:
		print("PASS panic")
	quit(failures)
