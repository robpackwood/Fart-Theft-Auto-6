extends SceneTree

const Driver := preload("res://tests/test_driver.gd")
const Change := preload("res://scripts/story_change.gd")
var g: Driver
var car: Node3D
var cab: Node3D
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if ok:print("OK ", label)
	else:
		failures += 1
		push_error(label)

func empty() -> bool:
	cab._process(.02)
	return not (g.passenger or car.get_meta("occupied") or cab.passenger.visible)

func get_in() -> void:
	g.player.position = car.position + Vector3.LEFT * 1.57
	g._change_vehicle()
	g.boarding.finish()
	check(g.current_car == car and g.heat == 0., "Enter own car without a chase")

func stop() -> void:
	car.position = g.curb_pickup.STOP
	car.set_meta("speed", .0)
	g.player.position = car.position

func run() -> void:
	if not Driver.isolated_profile():
		quit(2)
		return
	seed(842)
	g = Driver.new()
	root.add_child(g)
	g.set_process(false)
	car = g.player_car
	cab = car.get_node("Cockpit")
	var pickup := g.curb_pickup
	g._start_run(true)
	check(empty() and car == g.cars[0] and car.has_meta("bean_01"), "Parked BEAN-01 starts empty")
	get_in()
	check(empty() and not pickup.active, "Free roam has no rider or marker")
	g._change_vehicle()
	g.boarding.finish()
	check(empty() and not g.current_car, "No rider left behind")
	Change.arrive(g, "classic", 1)
	check(empty() and not pickup.active, "No ride before Classic beat two")
	get_in()
	check(g.mission == 2 and empty() and pickup.waiting(), "Entering starts pickup, not hot box")
	check(g.delivery_marker.visible and g.destination_map.mission_stop() == pickup.STOP, "GPS leads to pickup")
	var first := pickup.actor
	check(first.position.distance_to(pickup.CURB) < .01, "Wait at the fountain until the blue car arrives")
	g.toot()
	check(g.cabin == 0. and g.hot_box_time == 0., "No progress before pickup")
	g.pursuit.reset(g)
	g.heat = .0
	g.fart_cooldown = .0
	stop()
	car.rotation.y = PI
	for i in 70:pickup.advance(g,.04)
	check(empty() and not pickup.opening, "Passenger stays on the curb when the car faces away")
	car.rotation.y = .0
	car.set_meta("speed", 4.)
	for i in 70:pickup.advance(g,.04)
	check(empty() and not pickup.opening and pickup.waiting(), "A drive-by cannot board")
	stop()
	for i in 70:
		pickup.advance(g,.04)
		if pickup.opening:break
	check(pickup.opening and g.boarding.door.side == 1. and not cab.has_meta("door_moving"), "Only passenger door opens")
	car.set_meta("speed", 3.)
	pickup.advance(g,.04)
	check(empty() and not g.boarding.door.vehicle and pickup.waiting(), "Pulling off cancels the door")
	stop()
	for i in 88:g._process(.04)
	cab._process(.02)
	check(g.passenger and cab.passenger.visible and not first.visible and not g.boarding.door.vehicle, "Walk, board and shut the door")
	check(not g.delivery_marker.visible and not g.destination_map.has_pin(), "Clear only the pickup route")
	g.toot()
	check(g.cabin > 12. and g.hot_box_time == .0, "Actual gas in the sealed cabin but no time while parked")
	g.pursuit.reset(g)
	g.heat = .0
	g.hot_box_time = 1.8
	g._change_vehicle()
	g.boarding.finish()
	check(empty() and g.hot_box_time == .0 and g.cabin == .0, "Exit ends the ride")
	get_in()
	check(first == pickup.actor and pickup.waiting() and empty(), "Return for another pickup without duplicating the actor")
	Change.release(g, "classic")
	check(empty() and not pickup.active and not g.delivery_marker.visible, "Suspend clears the rider")
	Change.arrive(g, "classic", 2)
	check(g.current_car == car and empty() and pickup.waiting(), "Existing beat-two save returns before pickup")
	stop()
	for i in 84:g._process(.04)
	g.cabin = 100.
	g._process(.025)
	check(empty() and g.mission == 1 and not pickup.active, "Escaped passenger never respawns in the car")
	get_in()
	stop()
	for i in 84:g._process(.04)
	g.reset_after_loss(false)
	check(empty() and g.mission == 1 and not pickup.active, "Loss resets to an empty car")
	g.destination_map._set_pin("Custom", Vector3(23.,0.,23.))
	get_in()
	stop()
	for i in 86:g._process(.04)
	check(g.passenger and g.destination_map.destination_name == "Custom", "Keep a player's map pin")
	g.cabin = 54.
	car.set_meta("speed", 7.)
	g.hot_box_time = 3.
	g.heat = .8
	g.update_car(.02,Vector2.ZERO)
	check(g.mission == 2 and g.passenger, "Lose heat before completion")
	g.heat = .0
	var score := g.score
	g.update_car(.02,Vector2.ZERO)
	check(g.mission == 3 and empty() and not pickup.active and g.score >= score+1000, "Complete Dutch Oven and clear the cabin")
	Change.arrive(g,"wedding",2)
	check(g.passenger and g.current_car == car and not pickup.active, "Keep the wedding story guest")
	Change.release(g,"wedding")
	check(empty(), "No wedding rider in free roam")
	await g.stop_title_audio()
	g.queue_free()
	await process_frame
	await create_timer(.35).timeout
	if not failures:print("PASS curb_pickup")
	quit(failures)
