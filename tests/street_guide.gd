extends SceneTree

class Driver extends "res://tests/test_driver.gd":
	var stick := false
	var strike := false
	var look := false
	func pressed(key: Key, button: JoyButton = JOY_BUTTON_INVALID) -> bool:
		return (button == JOY_BUTTON_LEFT_STICK and stick) or (button == JOY_BUTTON_RIGHT_STICK and look) or keys.has(key)
	func axis(id: JoyAxis) -> float:
		return 1.0 if strike and id == JOY_AXIS_TRIGGER_RIGHT else 0.0

var g: Driver
var failed := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if ok:
		print("OK ", detail)
	else:
		failed += 1
		push_error(detail)

func button(index: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.pressed = true
	event.button_index = index
	g._input(event)
	g._unhandled_input(event)

func press(key: Key) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = key
	g._input(event)
	g._unhandled_input(event)

func step(t: float) -> void:
	for i in roundi(t * 60.0):
		g._process(1.0 / 60.0)

func test_deli() -> void:
	g.campaign.live = true
	g.campaign.logbook.start()
	g.replay_delivery = -1
	g.stick = false
	g.current_car = null
	g.boarding.finish()
	g.player.show()
	g.player.position = Vector3(102.212, 0, 117.631)
	var shop: Dictionary = g.stores._near()
	check(shop.get("title") == "SILENT BUT DELI", "Inside the deli doorway's interaction range")
	var out: Vector3 = shop.get("normal", Vector3.FORWARD)
	var car := g.player_car
	car.position = g.player.position + out * 2.45
	car.rotation.y = PI * .5
	car.show()
	g.player.look_at(car.position)
	g.stores.outside(.03)
	check(g.nearby_car() == car and g.stores.facing_vehicle(car), "Facing a reachable car outside the deli")
	press(KEY_E)
	check(g.current_car == car and not g.stores.inside, "E boards the car at the deli door")
	g.boarding.finish()
	g.current_car = null
	g.player.show()
	g.player.position = Vector3(102.212, 0, 117.631)
	g.player.look_at(g.player.position - out)
	check(g.nearby_car() == car and not g.stores.facing_vehicle(car), "Same parked car remains reachable while facing the deli")
	button(JOY_BUTTON_Y)
	check(g.stores.inside and not g.current_car, "Turn back to the deli and Triangle enters the shop")

func run() -> void:
	if not Driver.isolated_profile():
		quit(1)
		return
	seed(798)
	g = Driver.new()
	root.add_child(g)
	g.set_process(false)
	var guide: RefCounted = g.street_guide
	var ui: Control = g.game_interface
	g._start_run(true)
	step(0.3)
	check(guide.tag.visible and guide.key.text == "E" and guide.subject == g.cars[0] and g.hud.text.contains("tap X"), "The opening view teaches both actions without pausing")
	check(guide.action.text == "GET IN" and g.player_car == g.cars[0], "The starter car belongs to the player")
	var score := g.score
	press(KEY_E)
	step(1.1)
	check(g.current_car == g.player_car and not g.pursuit.active and not guide.tag.visible, "Driving your own car does not summon a patrol")
	check(g.score == score and g.heat == 0.0 and not g.player_car.has_meta("stolen") and g.pursuit.pending == 0., "No theft points, witnesses or wanted level")
	g.pursuit.report(g, 1.3)
	step(0.3)
	check(g.pursuit.bearing.visible and g.pursuit.tag.text.contains(" yd ") and g.pursuit.search < 0.36,"The closest patrol shows its bearing and range")
	check(ui.meter_labels[1].text.begins_with("FART") and g.pursuit.tag.text.ends_with("1 PATROL"), "Heat level and patrol count have distinct labels")
	check(not ui.radio_card.get_rect().intersects(g.banner.get_rect()), "Radio and car notices have separate space")
	g.pursuit.reset(g)
	g.heat = 0.0
	for i in 90:
		if not g.boarding.active:break
		step(1./30.)
	check(not g.boarding.active,"Camera settles into drive before a manual look back")
	var angle: float = g.current_car.rotation.y
	g.keys = [KEY_T]
	step(0.1)
	check(g.rear_view and g.hud.text.contains("Release T") and g.camera.position.z < g.current_car.position.z and g.current_car.rotation.y == angle, "Hold T to see behind without turning the car")
	g.keys.clear()
	step(0.1)
	check(not g.rear_view and g.camera.position.z>g.current_car.position.z, "Release restores the forward view immediately")
	g.look=true
	button(JOY_BUTTON_RIGHT_STICK)
	step(0.1)
	check(not g.rear_view and g.view_yaw==0.0,"A brief R3 press still centres the camera")
	step(0.14)
	check(g.rear_view and g.camera.position.z < g.current_car.position.z, "Hold R3 to check the patrol behind you")
	g.look=false
	step(0.1)
	press(KEY_H)
	g.keys = [KEY_H]
	step(0.57)
	check(g.heat == 0.0 and g.hud.text.contains("START POLICE CHASE"), "A short honk previews its consequence")
	g.keys.clear()
	step(1.55)
	check(g.heat == 0.0 and not guide.horn_car, "Release to cancel or honk normally")
	g.stick = true
	button(JOY_BUTTON_LEFT_STICK)
	step(0.6)
	g._toggle_pause()
	var held: float = guide.held
	step(1.2)
	check(guide.held == held and not g.pursuit.active, "Pausing freezes the horn challenge")
	g._toggle_pause()
	step(1.0)
	check(g.pursuit.active and g.pursuit.count > 0 and g.sound.last_riff == &"sousaphone", "A held controller horn launches the pursuit with a tuba")
	step(1.5)
	check(g.heat < 2.55, "One long press gives one challenge")
	g.stick = false
	step(0.1)
	if not g.current_car:
		g.interact()
	press(KEY_H)
	g.keys = [KEY_H]
	step(1.5)
	check(g.heat >= 2.55, "A second deliberate blast raises the stakes")
	g.keys.clear()
	g.reset_after_loss(false)
	step(0.24)
	check(not guide.horn_car and not g.pursuit.active, "Reset retires the challenge")
	g.terrain.begin_step()
	g.player.position = Vector3.ZERO
	g.player.rotation = Vector3.ZERO
	for p in g.people:
		p.position = Vector3(8,0,-23)
	var opponent: Node3D = g.people[0]
	opponent.position = Vector3(0,0,-1.29)
	opponent.set_meta("flee",0.0)
	g.panic.reset(opponent)
	g.terrain.finish_step(g)
	g.using_pad = true
	g.update_camera(1.0)
	g.message_time = 0.0
	step(0.15)
	check(guide.tag.visible and guide.subject == opponent and guide.key.text == "R2" and guide.action.text == "FIGHT", "The exact eligible rival gets the controller prompt")
	g.strike = true
	step(0.25)
	check(g.boxing.rival == opponent and not guide.tag.visible and g.hud.text.contains("R1"), "Trigger starts the bout and reveals the combo")
	g.strike = false
	g.boxing.reset()
	g.pursuit.reset(g)
	g.heat = 0.0
	g.player.position = g.cars[0].position + Vector3.LEFT * 2.1
	step(0.15)
	check(guide.action.text == "GET IN", "Your car is still yours after a reset")
	g.heat = 1.75
	button(JOY_BUTTON_Y)
	check(g.current_car == g.player_car and g.heat == 1.75 and not g.player_car.has_meta("stolen"), "Controller entry preserves existing heat without adding theft")
	g.heat = 0.
	g.replay_delivery = g.SILENCE_ROUTE
	g.stick = true
	button(JOY_BUTTON_LEFT_STICK)
	check(not guide.horn_car, "A mission horn does not arm a chase")
	test_deli()
	await g.finish_playback()
	g.queue_free()
	await process_frame
	await create_timer(0.3).timeout
	if not failed:
		print("PASS street_guide")
	quit(failed)
