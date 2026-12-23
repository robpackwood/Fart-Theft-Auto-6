extends SceneTree

const Driver := preload("res://tests/test_driver.gd")
const Units := preload("res://scripts/units.gd")
const TICK := 1.0 / 30
var game: Node3D
var failures := 0

func _initialize() -> void:
	call_deferred("test")

func check(ok: bool, label: String) -> void:
	if ok:
		print("OK ", label)
	else:
		failures += 1
		push_error("FAIL %s at %s, mission %d" % [label, game.player.position, game.mission])

func sim(keys: Array, seconds: float) -> void:
	game.keys = keys
	for i in roundi(seconds / TICK):
		game._process(TICK)

func test() -> void:
	if not Driver.isolated_profile():
		quit(2)
		return
	seed(672)
	game = Driver.new()
	root.add_child(game)
	game.set_process(false)
	game._start_run(false)
	var ui = game.game_interface
	ui.update_dashboard("Downtown","Puff St","Test",26.8224,"")
	check(ui.speed_unit.text=="mph" and ui.velocity_label.text=="060" and ui.direction_label.text=="D",
		"60 mph appears on the dashboard at 26.8224 m/s")
	ui.update_dashboard("Downtown","Puff St","Test",-4.4704,"")
	check(ui.velocity_label.text=="010" and ui.direction_label.text=="R",
		"Reverse displays a positive speed with the R indicator")
	check(Units.distance(91.44)=="100 yd" and Units.distance(1609.344)=="1760 yd" and Units.distance(INF)=="",
		"Short and long routes use yards and empty destinations stay blank")
	check(Units.remaining(.1)=="1 yd" and Units.remaining(-.1)=="0 yd",
		"Race countdowns reach zero only after the line")
	ui.update_dashboard("","","",0.,"")
	var mouse:=InputEventMouseMotion.new()
	mouse.relative=Vector2(121,-56)
	game._center_view()
	var initial:float=game.view_yaw
	game._input(mouse)
	check(absf(game.view_yaw-initial)>.5 and game.view_tilt<-.1 and game.look_hold>1.,"Mouse movement alone orbits the street camera")
	var orbit:float=game.view_yaw
	game._toggle_pause()
	game._input(mouse)
	check(is_equal_approx(game.view_yaw,orbit) and not game._mouse_look_active(),"Pause releases the pointer without moving the camera")
	game._toggle_pause()
	var center:=InputEventMouseButton.new()
	center.pressed=true
	center.button_index=MOUSE_BUTTON_MIDDLE
	game._unhandled_input(center)
	check(is_equal_approx(game.view_yaw,initial) and game.view_tilt==0. and game.look_hold==0.,"Middle click centers the camera")
	var jump := InputEventKey.new()
	jump.keycode = KEY_SPACE
	jump.pressed = true
	game._unhandled_input(jump)
	sim([KEY_W], 0.4)
	check(game.jump_height > 1.5 and game.gas == 84.0, "Fart jump spends gas and lifts the hero")
	check(game.player.position.z < game.START.z - 3.0, "Fart jump boosts forward speed")
	game._unhandled_input(jump)
	check(game.gas == 84.0, "Cannot jump twice in midair")
	sim([], 0.6)
	check(game.jump_height == 0.0 and game.jump_time == 0.0, "Land back on the street")
	game.wedding.restore()
	sim([KEY_W], 1.15)
	game.toot()
	sim([KEY_S], 1.1)
	game.interact()
	for frame in 100:
		if not game.boarding.active:break
		sim([], TICK)
	check(not game.boarding.active, "Settle into the driver seat before accelerating")
	sim([], 0.2)
	check(game.current_car == game.cars[0] and game.mission == 2, "Walk to the mic, turn back and enter the wedding car")
	mouse.screen_relative=Vector2(-100,50)
	game._input(mouse)
	check(is_equal_approx(game.view_yaw,.5) and is_equal_approx(game.view_tilt,.15),"Driving uses unscaled mouse movement")
	game.rear_view=true
	game._input(mouse)
	check(is_equal_approx(game.view_yaw,.5),"Rear view holds the driving camera")
	game.rear_view=false
	game._unhandled_input(center)
	sim([KEY_W], 1.25)
	game.toot()
	game.honk()
	sim([KEY_W, KEY_A], 0.15)
	sim([KEY_W, KEY_D], 0.15)
	sim([KEY_W], 1.4)
	check(game.player.position.z < -20.0 and game.cars[0].get_meta("speed") > 10.0, "Accelerate and steer during pursuit")

	# Start each drive at the real retry point. No teleporting through gates.
	game.wedding.checkpoint = 3
	game.wedding.restore()
	sim([KEY_W], 2.30)
	sim([KEY_SPACE], 0.82)
	check(game.mission == 4 and game.wedding._parked(game.wedding.PICKUP), "Handbrake stop at the groom")
	game.wedding.checkpoint = 8
	game.wedding.restore()
	sim([KEY_W], 2.28)
	check(game.wedding.progress == 1 and game.wedding.race_started, "Cross the first gate before the turn")
	sim([KEY_A, KEY_SPACE], 0.46)
	sim([KEY_W], 6.5)
	check(game.mission == 9 and game.wedding.checkpoint == 9, "Corner and clear all five gates on keyboard")
	verify_handling()
	verify_contacts()
	# This suite runs the full drive in a single frame. Stop the engine
	# before removing the player so the dummy mixer can release the loop.
	game.sound.suspend()
	await process_frame
	await create_timer(0.3).timeout
	game.queue_free()
	await process_frame
	await create_timer(0.25).timeout
	if failures == 0:
		print("PASS drive")
	quit(failures)

const Dynamics := preload("res://scripts/driving_dynamics.gd")

func _handling_run(spec: Dictionary, grip: float) -> RefCounted:
	var drive := Dynamics.new()
	drive.handling = spec
	drive.grip = grip
	drive.throttle = 1.0
	for frame in 90:
		drive.advance(1.0/90.0)
	return drive

func _braking_distance(model: RefCounted) -> float:
	model.throttle = 0.0
	model.brake = 1.0
	model.speed = 20.0
	var path := 0.0
	for frame in 190:
		model.advance(1.0/90.0)
		if model.speed <= 0.0:
			break
		path += model.speed/90.0
	return path

func verify_handling() -> void:
	var dry := _handling_run(game.SEDAN,1.0)
	var wet := _handling_run(game.SEDAN,0.70)
	var wagon := _handling_run(game.WAGON,1.0)
	check(dry.speed>14.0 and wagon.speed<dry.speed and wet.speed<dry.speed,"Wagon weight and wet roads reduce launch acceleration")
	check(dry.pitch>0.01,"Suspension shifts weight to the rear under power")
	var stopping := _braking_distance(dry)
	var slick := _braking_distance(wet)
	check(stopping>7.5 and stopping<8.5 and slick>1.3*stopping,"Wet roads extend braking distance at equal approach speed")
	check(dry.pitch<0.0 and dry.speed==0.0,"Braking pitches the nose down and stops before reverse")
	for frame in 24:
		dry.advance(1.0/90.0)
	check(dry.speed<0.0,"Holding the brake after stopping selects reverse")
	var turn := _handling_run(game.SEDAN,1.0)
	turn.speed = 25.0
	turn.steering = -1.0
	turn.handbrake = true
	turn.throttle = 0.0
	for frame in 42:
		turn.advance(1.0/90.0)
	check(turn.slip_angle>0.35 and turn.bank<0.0 and turn.yaw_rate>2.0,"Handbrake rotation leaves lateral momentum and body roll")
	turn.steering = 0.0
	turn.handbrake = false
	for frame in 60:
		turn.advance(1.0/90.0)
	check(absf(turn.slip_angle)<0.02 and absf(turn.bank)<0.02,"Tires regain grip and springs settle after a slide")
	var wall := Dynamics.new()
	wall.velocity = Vector3(5.0,0.0,-17.0)
	wall.resolve(Vector3.LEFT,Vector3.ZERO,Vector3(1,0,-2),0.0)
	check(wall.velocity.x<0.0 and wall.velocity.z<-14.0 and wall.yaw_rate>0.0,"A glancing impact deflects the normal, preserves tangential motion and applies torque")

func verify_contacts() -> void:
	game.wedding.checkpoint = 3
	game.wedding.restore()
	var car: Node3D = game.current_car
	var drive: RefCounted = game.vehicle_effects.control(car)
	# Isolate an otherwise empty lane and simulate a single long frame.
	var traffic: Node3D = game.traffic[0]
	traffic.position = Vector3(0.0,0.0,-10.0)
	traffic.rotation = Vector3.ZERO
	traffic.set_meta("wake_velocity",Vector3.ZERO)
	traffic.set_meta("collision_kick",Vector3.ZERO)
	var lane: Array[Node3D] = [car,traffic]
	game.vehicle_obstacles = lane
	car.position = Vector3.ZERO
	car.rotation = Vector3.ZERO
	car.set_meta("speed",25.0)
	var walkers: Array[Node3D] = []
	drive.drive(game,car,walkers,0.34)
	var kick: Vector3 = traffic.get_meta("wake_velocity")
	check(drive.hardest>18.0 and game.rollovers.is_active(traffic) and kick.z< -6.0 and drive.spark_point.z> -7.9 and drive.spark_point.z< -7.4 and car.position.z> -7.0,"Long frame finds the bumper and transfers momentum to a rolling car")
	game.rollovers.reset(traffic)
	var walker: Node3D = game.people[0]
	walker.position = Vector3(0.0,0.0,-4.5)
	walkers.append(walker)
	car.position = Vector3.ZERO
	car.set_meta("speed",20.0)
	drive.drive(game,car,walkers,0.18)
	check(not drive.yielded and game.injuries.is_active(walker) and drive.speed>14.0 and drive.hardest==0.0 and car.position.z< -2.9,"A fast strike injures the walker without treating them like a wall")
	game.injuries.reset(walker)
	car.position = Vector3.ZERO
	walker.position = Vector3(0,0,-3.0)
	car.set_meta("speed",2.3)
	drive.drive(game,car,walkers,0.25)
	check(drive.yielded and drive.speed==0.0 and not game.injuries.is_active(walker) and car.position.z> -0.28,"At walking speed a pedestrian still stops the driver safely")
	# Curved movement under different frame cadences uses the same small steps.
	var paths: Array[Vector3] = []
	for rate in [30,60,120]:
		game.vehicle_effects.release_driver(car)
		drive = game.vehicle_effects.control(car)
		car.position = Vector3.ZERO
		car.rotation = Vector3.ZERO
		car.set_meta("speed",9.0)
		drive.throttle = 1.0
		drive.steering = 0.55
		walkers.clear()
		for frame in int(rate*0.4):
			drive.drive(game,car,walkers,1.0/rate)
		paths.append(car.position)
	check(paths[0].distance_to(paths[2])<0.08 and paths[1].distance_to(paths[2])<0.08,"Turn path stays within 8 cm at 30, 60 and 120 Hz")
	var suspension: RefCounted = game.vehicle_effects.suspension
	suspension.pose(car,game.city,drive,TICK,game.wedding.props.cake,null,true)
	var inside := 0.0
	var outside := 0.0
	for wheel: Node3D in suspension.wheels:
		if wheel.position.z < 0.0:
			if wheel.position.x > 0.0:
				inside = absf(wheel.rotation.y)
			else:
				outside = absf(wheel.rotation.y)
	check(inside>outside and outside>0.15,"Inside wheel takes the tighter steering angle")
	game.vehicle_effects.release_driver(car)
	check(car.get_meta("body_roll")==0.0 and car.get_meta("yaw_rate")==0.0,"Leaving a car clears its suspension and momentum state")
