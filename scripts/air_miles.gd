extends Node3D

const PICKUP := Vector3(0, 0, 28)
const DESTINATION := Vector3(46, 0, 46)
const EXPRESS_DESTINATION := Vector3(69, 0, 23)
const NIGHT_SHIFT_DESTINATION := Vector3(23, 0, -46)
const LOST_PROPERTY_DESTINATION := Vector3(-46, 0, 46)
const MUSEUM_DESTINATION := Vector3(23, 0, 8)
const PARKING_DESTINATION := Vector3(-23, 0, 16)
const CLAIM_KIOSK := LOST_PROPERTY_DESTINATION + Vector3(5.5, 0, 5.9)
const CLAIM_READING_SPOT := CLAIM_KIOSK + Vector3.BACK * 0.98
const CLAIM_LOG := [
	"One purple umbrella. Opened indoors to deflect a fart. It worked. The fart’s still in there.",
	"One pair of pants. Last seen flying north. Please call if the owner lands separately.",
	"One jar labeled DO NOT OPEN. We opened it. We miss the way things were.",
	"One fart from the 07. It’s been here two days and it’s starting to learn words."
]
var claim_log_page := 0
const PLANT_DISPLAY := NIGHT_SHIFT_DESTINATION + Vector3(5.35, 0, 6.15)
const PLANT_LOG := [
	"11 PM    Farted at my desk. The ficus dropped a leaf.",
	"1 AM    Farted again. The ficus scooted six inches toward the window.",
	"4 AM    PFFFFFFT. That was the ficus. Smelled like fertilizer. Fair enough."
]
var plant_log_page := 0
const DROP_OFFS := [DESTINATION, EXPRESS_DESTINATION, NIGHT_SHIFT_DESTINATION, LOST_PROPERTY_DESTINATION, MUSEUM_DESTINATION, PARKING_DESTINATION]
const FARE_NAMES := ["AIR MILES", "AIR MILES EXPRESS", "AIR MILES NIGHT SHIFT", "AIR MILES LOST PROPERTY", "AIR MILES MUSEUM", "AIR MILES DRIVING SCHOOL"]
const FARE_TIMES := [48.0, 40.0, 45.0, 44.0, 42.0, 44.0]
const BASE_FARES := [450, 540, 480, 490, 520, 470]
const BAY_NAMES := ["AIR MILES", "EXPRESS", "NIGHT SHIFT", "LOST PROPERTY", "MUSEUM", "DRIVING SCHOOL"]
const RIDERS := ["Dot", "Roy", "Sol", "Bea", "Dr. Kim", "Mrs. Price"]
const REQUESTS := [
	"DOT    Blue marker. I’ve got a cake on my lap. One fart and the icing slides right off.",
	"ROY    Express stop! My bus runs on farts. I’m bringing the fuel.",
	"SOL    Night shift. I’m the guard who got out-farted by a houseplant.",
	"BEA    Lost Property. I caught a fart in my umbrella and left it on the bus.",
	"DR. KIM    Museum, please. Today’s lecture is on gravity. Why do farts rise and pants fall?",
	"MRS. PRICE    Driving school. Remember, one foot on the gas. Both cheeks off it.",
]
const TOOT_LINES := [
	"DOT    My vanilla frosting just turned pistachio!",
	"ROY    Save some for the bus! That was worth three stops!",
	"SOL    That’s exactly how the ficus challenged me.",
	"BEA    Quick, give me something to catch it in!",
	"DR. KIM    It’s rising! How are your pants?",
	"MRS. PRICE    A toot at a four-way stop means YOU go last.",
]
const CRASH_LINES := [
	"DOT    My icing just wrote a word I can’t put on a birthday cake!",
	"ROY    Easy! You nearly knocked the gas out of me.",
	"SOL    Oof. That shook a little toot loose.",
	"BEA    My teeth! Shut the vents before they whistle!",
	"DR. KIM    My pants fell first. Someone write that down.",
	"MRS. PRICE    That was the curb. The squeak was me.",
]
# First-time fares call back into the station after drop-off.
const CALL_INS := [
	"DOT    The cake got here. The birthday boy wished for a pony. I told him to stop pointing at the driver.",
	"ROY ON THE 07    Thank my cab driver for me. And the beans. I just got forty miles to the fart.",
	"SOL ON NIGHTS    The ficus won again. I’m down to my last pair of pants. It still has fifty leaves.",
	"BEA    Thanks for getting me to my umbrella. I popped it open. Roy, I think your fart just came home.",
	"DR. KIM    My cab ride proved that hot air rises. It also gets stuck in the sunroof.",
	"MRS. PRICE    Attention, students. The fart pedal is a joke. Please stop looking for it.",
]
const COLOR := Color("85d8ed")
const CLEAN_TIP := 150
const BAY_RADIUS_SQUARED := 16.0
const MAX_HANDOFF_SPEED := 2.0
const LOW_PATIENCE := 8.0
const LOW_PATIENCE_LINES := [
	"The icing’s sliding!",
	"My tank’s about to blow!",
	"The ficus is rumbling!",
	"Don’t open it!",
	"My pants are slipping!",
	"Step on the OTHER gas!",
]
const CLEAN_RIDE_LINES := [
	"Have a cream puff. Emphasis on puff.",
	"How’d you go so far on zero farts?",
	"Wish my ficus had your self-control.",
	"That’s what I call a breeze!",
	"A perfect control group.",
	"Full marks for cheek control.",
]
const CROWDED_EXIT_LINES := [
	"Leave room for the door. This cake’s three tiers tall.",
	"Give me room to get out. I’m about to refuel!",
	"Give me room to get out. I need a running start.",
	"Room for the door, dear. That umbrella could go off!",
	"Give the door room. My pants are stuck in it.",
	"Leave room for the door. Page six. Big picture of a door.",
]
const MAX_FARE := 1026 + CLEAN_TIP
const WAITING_SPOT := PICKUP + Vector3(3.5, 0, 0)
var fare_car: Node3D
var city: Node3D
var dropoff := DESTINATION
var fare_index := 0
var requested_fare := -1
var patience := 0.0
var clean_ride := true
var boarding_left := 0.0
var completed := 0
var best_fare := 0
var fare_records: Dictionary[int, int] = {}
var earned_smooth_tip := false
var marker: Label3D
var passenger_model: Node3D
var departing_passenger: Node3D
var departure_direction := Vector3.ZERO
var departure_left := 0.0
var waiting_passengers: Array[Node3D] = []
var bay_labels: Dictionary = {}
var bay_glow: MeshInstance3D
var bay_glow_material := ShaderMaterial.new()

func build(game: Node3D) -> void:
	city = game.city
	_build_plant_display(game.city)
	_build_claim_kiosk(game.city)
	var bay_names := {PICKUP: "PICKUP"}
	for i in DROP_OFFS.size():
		bay_names[DROP_OFFS[i]] = BAY_NAMES[i]
	for point: Vector3 in bay_names:
		for side: float in [-1.0, 1.0]:
			game.city._road_paint(self, point + Vector3(side * 1.48, 0.028, 0), Vector3(0.13, 0.014, 4.85), COLOR)
			for end: float in [-1.0, 1.0]:
				game.city._road_paint(self, point + Vector3(side * 1.13, 0.029, end * 2.36), Vector3(0.78, 0.014, 0.14), COLOR)
		var stencil: Label3D = game.city._sign(self, bay_names[point], point + Vector3(0, 0.044, 1.45), 40, COLOR)
		stencil.rotation.x = -PI / 2.0
		stencil.pixel_size = 0.010
		stencil.outline_size = 0
		stencil.visibility_range_end = 38.0
		bay_labels[point] = stencil
	var pool := PlaneMesh.new()
	pool.size = Vector2(3.6, 5.8)
	bay_glow_material.shader = preload("res://scripts/taxi_bay_glow.gdshader")
	bay_glow = MeshInstance3D.new()
	bay_glow.mesh = pool
	bay_glow.material_override = bay_glow_material
	bay_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bay_glow.hide()
	add_child(bay_glow)
	marker = Label3D.new()
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.font_size = 37
	marker.pixel_size = 0.007
	marker.outline_size = 8
	marker.modulate = COLOR
	marker.visibility_range_end = 45.0
	add_child(marker)
	for jacket: Color in [COLOR, Color("c59053"), Color("a08bb9"), Color("6d8b62"), Color("946b5a"), Color("557b83")]:
		var guest := Node3D.new()
		add_child(guest)
		guest.position = WAITING_SPOT
		guest.rotation.y = PI / 2.0
		game.art.person(guest, jacket, 4 + waiting_passengers.size())
		waiting_passengers.append(guest)
	_add_passenger_badge(waiting_passengers[DROP_OFFS.find(LOST_PROPERTY_DESTINATION)], "ClaimTicket", "CLAIM\n004", Color("d7c89f"))
	_add_passenger_badge(waiting_passengers[DROP_OFFS.find(MUSEUM_DESTINATION)], "GravityLecturePass", "GRAVITY\nGUEST SPEAKER", Color("edd6a0"))
	_add_passenger_badge(waiting_passengers[DROP_OFFS.find(PARKING_DESTINATION)], "DrivingInstructorCard", "INSTRUCTOR\nDUAL CONTROLS", Color("b6d6d2"))
	# Include the badges on the chest in the same distance switch.
	for i in waiting_passengers.size():
		game.art.street_performer(waiting_passengers[i], 4 + i)
	_reset()

func _add_passenger_badge(passenger: Node3D, item_name: String, words: String, paper: Color) -> void:
	var ticket := Node3D.new()
	ticket.name = item_name
	ticket.position = Vector3(-0.11, 1.04, -0.19)
	ticket.rotation = Vector3(0, PI, -0.14)
	passenger.add_child(ticket)
	var skeleton := passenger.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var chest := BoneAttachment3D.new()
	chest.name = item_name + "Mount"
	chest.bone_name = "Spine2"
	skeleton.add_child(chest)
	chest.on_skeleton_update()
	ticket.reparent(chest, true)
	var width := 0.12 if item_name == "ClaimTicket" else 0.16
	city.block(ticket, Vector3.ZERO, Vector3(width, 0.078, 0.009), paper, false).material_override = city.newsprint
	var clip := Color("6f746a")
	city.block(ticket, Vector3(0, 0.034, 0.005), Vector3(0.026, 0.018, 0.007), clip, false).material_override = city._street_enamel(clip)
	var serial: Label3D = city._sign(ticket, words, Vector3.BACK * 0.006, 23, Color("554538"))
	serial.pixel_size = 0.00075
	serial.outline_size = 0

func _build_claim_kiosk(city: Node3D) -> void:
	var kiosk := Node3D.new()
	kiosk.name = "LostPropertyKiosk"
	kiosk.position = CLAIM_KIOSK
	add_child(kiosk)
	var green := Color("426758")
	var trim := Color("343e3d")
	city.obstacle(kiosk, Vector3.ZERO, Vector2(1.1, 0.68))
	city.register_camera_prop(kiosk, Vector3.UP * 0.70, Vector3(1.10, 1.27, 0.68))
	city.block(kiosk, Vector3.UP * 0.70, Vector3(1.04, 1.12, 0.63), green).material_override = city._street_enamel(green)
	city.block(kiosk, Vector3.UP * 1.29, Vector3(1.10, 0.10, 0.68), trim).material_override = city._street_enamel(trim)
	city.block(kiosk, Vector3(0, 0.83, 0.325), Vector3(0.75, 0.12, 0.033), trim)
	var sign: Label3D = city._sign(kiosk, "LOST PROPERTY\nFARTS HELD 24H", Vector3(0, 1.08, 0.323), 26, Color("f3ddac"))
	sign.pixel_size = 0.0025
	sign.outline_size = 1
	var prompt: Label3D = city._sign(kiosk, "READ CLAIM LOG  [G]", Vector3(0, 1.55, 0.28), 28, COLOR)
	prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	prompt.pixel_size = 0.004
	prompt.visibility_range_end = 12.0
	var shelf := Node3D.new()
	shelf.name = "ClaimShelf"
	shelf.position = Vector3(0, 1.34, 0)
	kiosk.add_child(shelf)
	var canvas := Color("ae8756")
	var cloth: Material = city.timber(canvas)
	city.block(shelf, Vector3(-0.26, 0.065, -0.04), Vector3(0.25, 0.13, 0.19), canvas).material_override = cloth
	city.block(shelf, Vector3(-0.26, 0.141, -0.04), Vector3(0.13, 0.035, 0.035), trim)
	var umbrella := Color("62466d")
	var finish: Material = city._street_enamel(umbrella)
	city.block(shelf, Vector3(0.22, 0.047, 0.095), Vector3(0.37, 0.075, 0.078), umbrella).material_override = finish
	city.block(shelf, Vector3(0.438, 0.047, 0.095), Vector3(0.074, 0.036, 0.034), trim)
	var tag: Label3D = city._sign(shelf, "UNCLAIMED", Vector3(0.22, 0.067, 0.137), 20, Color("f3ddac"))
	tag.pixel_size = 0.0012
	tag.outline_size = 0
	var lamp_at := Vector3(0, 1.25, 0.43)
	city.block(kiosk, lamp_at, Vector3(0.28, 0.075, 0.22), trim).material_override = city._street_enamel(trim)
	var lens: MeshInstance3D = city.block(kiosk, lamp_at + Vector3.DOWN * 0.042, Vector3(0.22, 0.014, 0.15), Color("b7ab91"), false)
	city.lamp_lenses.append(lens)
	var light := OmniLight3D.new()
	light.name = "ClaimSlotLight"
	light.position = lamp_at + Vector3(0, -0.10, 0.14)
	light.light_color = Color("ffe1ad")
	light.light_energy = 0.55
	light.omni_range = 2.6
	light.visible = city.night
	kiosk.add_child(light)
	city.time_changed.connect(light.set_visible)

func read_claim_notice(game: Node3D, at: Vector3) -> bool:
	if at.distance_squared_to(CLAIM_READING_SPOT) > 0.64 or not game._street_visible(at, CLAIM_READING_SPOT):
		return false
	game.message("LOST PROPERTY LOG  %d/%d\n%s" % [claim_log_page + 1, CLAIM_LOG.size(), CLAIM_LOG[claim_log_page]], 6.0)
	claim_log_page = (claim_log_page + 1) % CLAIM_LOG.size()
	return true

func _build_plant_display(city: Node3D) -> void:
	var display := Node3D.new()
	display.position = PLANT_DISPLAY
	add_child(display)
	var ceramic := Color("94664e")
	var soil := Color("514333")
	city.block(display, Vector3.UP * 0.37, Vector3(0.69, 0.45, 0.72), ceramic).material_override = city._street_enamel(ceramic)
	city.block(display, Vector3.UP * 0.59, Vector3(0.74, 0.07, 0.77), soil)
	city.obstacle(display, Vector3.ZERO, Vector2(0.74, 0.77))
	city._prop_shadow(display, Vector3.UP * 0.16, Vector2(0.89, 0.91))
	city._tree_trunk(display, Vector3.UP * 0.60, 0.29)
	city._canopy(display, Vector3.UP * 0.57, 0.32)
	var plaque: Label3D = city._sign(display, "FICUS SECURITY\nREAD LOG [G]", Vector3(0, 0.42, 0.365), 24, Color("f3ddac"))
	plaque.pixel_size = 0.0021
	plaque.outline_size = 1

func read_plant_log(game: Node3D, at: Vector3) -> bool:
	var reading_spot := PLANT_DISPLAY + Vector3.BACK * 0.95
	if at.distance_squared_to(reading_spot) > 1.0 or not game._street_visible(at, reading_spot):
		return false
	game.message("FICUS SECURITY LOG    %d/%d\n%s" % [plant_log_page + 1, PLANT_LOG.size(), PLANT_LOG[plant_log_page]], 5.0)
	plant_log_page = (plant_log_page + 1) % PLANT_LOG.size()
	return true

func _reset() -> void:
	bay_glow_material.set_shader_parameter("status", 0)
	marker.modulate = COLOR
	fare_car = null
	patience = 0.0
	boarding_left = 0.0
	clean_ride = true
	marker.position = PICKUP + Vector3.UP * 2.0
	marker.text = "AIR MILES • PICKUP  [G]"
	refresh_waiting_passenger()
	_update_bay_labels()

func refresh_waiting_passenger() -> void:
	if fare_car != null:
		return
	var next := next_fare()
	passenger_model = waiting_passengers[next]
	if departing_passenger == passenger_model:
		departing_passenger = null
	passenger_model.position = WAITING_SPOT
	for guest in waiting_passengers:
		guest.visible = guest == passenger_model or guest == departing_passenger
	marker.text = FARE_NAMES[next] + " • PICKUP  [G]"

func next_fare() -> int:
	return requested_fare if requested_fare >= 0 else completed % DROP_OFFS.size()

func open_dispatch(game: Node3D) -> void:
	if fare_car != null:
		return
	var choices: Array[String] = ["AUTOMATIC ROTATION"]
	for index in FARE_NAMES.size():
		var copy := "Best %d" % int(fare_records[index]) if fare_records.has(index) else "%ds · New" % int(FARE_TIMES[index])
		choices.append("%s   ·   %s   ·   %s" % [RIDERS[index], BAY_NAMES[index], copy])
	var hint := "%d/%d routes on record · Choose next fare" % [fare_records.size(), FARE_NAMES.size()]
	game.game_interface.open_choice("AIR MILES DISPATCH", hint, choices, requested_fare + 1,
		func(index: int) -> void:
			requested_fare = index - 1
			refresh_waiting_passenger()
			game.destination_map._set_pin(game.destination_map.AIR_MILES, PICKUP)
			game.message("NEXT FARE · %s\nStop at the pickup bay and press G." % FARE_NAMES[next_fare()], 4.0)
	)

func destination() -> Vector3:
	return PICKUP if fare_car == null else dropoff

func dashboard_status() -> String:
	var tip := "SMOOTH TIP +%d AVAILABLE" % CLEAN_TIP if clean_ride else "SMOOTH TIP LOST"
	return "%s  ·  PATIENCE %.1fs\n%s\n%s" % [FARE_NAMES[fare_index], patience, city.intersection_name(dropoff), tip]

func restore_records(saved: Variant) -> void:
	fare_records.clear()
	if not saved is Dictionary:
		return
	for index in FARE_NAMES.size():
		var result: Variant = saved.get(index)
		if result is int and result >= BASE_FARES[index] and result <= BASE_FARES[index] + roundi(FARE_TIMES[index] * 12.0) + CLEAN_TIP:
			fare_records[index] = result

func interact(game: Node3D, car: Node3D) -> bool:
	if car == null:
		return false
	var target := destination()
	if car.position.distance_squared_to(target) > BAY_RADIUS_SQUARED:
		return false
	if fare_car != null and car != fare_car:
		return false
	if absf(float(car.get_meta("speed", 0.0))) > MAX_HANDOFF_SPEED:
		game.message("Stop in the bay. The doors come with you.", 3.0)
		return true
	if fare_car == null:
		fare_car = car
		fare_index = next_fare()
		dropoff = DROP_OFFS[fare_index]
		patience = FARE_TIMES[fare_index]
		marker.position = dropoff + Vector3.UP * 2.0
		_update_dropoff_marker(game)
		boarding_left = 0.65
		_update_bay_labels()
		game.message(REQUESTS[fare_index], 4.0)
	else:
		var exit_point: Vector3 = game.city.car_exit_point(car, game.vehicle_obstacles, game.people)
		if not exit_point.is_finite():
			game.message(RIDERS[fare_index].to_upper() + "    " + CROWDED_EXIT_LINES[fare_index], 3.0)
			return true
		var fare := int(BASE_FARES[fare_index]) + roundi(patience * 12.0)
		var review := "%s    +%d" % [_review(), fare]
		if clean_ride:
			fare += CLEAN_TIP
			review += "\nTIP +%d    %s" % [CLEAN_TIP, CLEAN_RIDE_LINES[fare_index]]
			if not earned_smooth_tip:
				earned_smooth_tip = true
				review += "\nAir Miles sticker unlocked [B]"
		var first_route := not fare_records.has(fare_index)
		if first_route:
			game.radio.queue_bulletin(CALL_INS[fare_index])
		fare_records[fare_index] = maxi(fare, fare_records.get(fare_index, 0))
		var route_bonus := 700 if first_route and fare_records.size() == FARE_NAMES.size() else 0
		game.score += fare + route_bonus
		game.wallet.award("Air Miles",clampi(roundi(fare*.21),65,375)+roundi(route_bonus*.2))
		best_fare = maxi(best_fare, fare)
		completed += 1
		requested_fare = -1
		game._save_side_progress()
		game.sound.cue(true)
		if route_bonus > 0:
			review += "\nALL SIX RIDERS  +700"
		game.message(review, 5.8 if clean_ride or route_bonus > 0 else 4.0)
		if departing_passenger != null:
			departing_passenger.hide()
		departing_passenger = passenger_model
		departing_passenger.position = exit_point
		departure_direction = car.position.direction_to(exit_point)
		departing_passenger.rotation.y = atan2(-departure_direction.x, -departure_direction.z)
		departure_left = 1.3
		_reset()
	return true

func _update_bay_labels() -> void:
	bay_glow.position = destination() + Vector3.UP * 0.019
	for point: Vector3 in bay_labels:
		var stencil: Label3D = bay_labels[point]
		stencil.modulate = COLOR if point == destination() else COLOR.darkened(0.58)

func _review() -> String:
	if dropoff == MUSEUM_DESTINATION:
		return "FIVE STARS    Quick, get my fart under a microscope!" if patience >= 25.0 else "THREE STARS    My sample’s gone stale."
	if dropoff == PARKING_DESTINATION:
		return "FIVE STARS    You passed! Now I can pass gas." if patience >= 25.0 else "THREE STARS    We missed the lesson on rear-end collisions."
	if dropoff == LOST_PROPERTY_DESTINATION:
		return "FIVE STARS    My umbrella! It’s still floating!" if patience >= 26.0 else "THREE STARS    They opened it. Poor things."
	if dropoff == NIGHT_SHIFT_DESTINATION:
		return "FIVE STARS    Round two, you leafy little fart!" if patience >= 26.0 else "THREE STARS    The ficus has a head start. I smell it."
	if dropoff == EXPRESS_DESTINATION:
		if patience >= 27.0:
			return "FIVE STARS    Full tank! Stand back, I’m the pump."
		if patience >= 13.0:
			return "FOUR STARS    Just enough gas left for the express."
		return "TWO STARS    I leaked half a tank back there."
	if patience >= 36.0:
		return "FIVE STARS    All 80 candles still lit. Your turn, Grandpa!"
	if patience >= 22.0:
		return "FOUR STARS    Only lost one candle. I’ll tell him he’s 79."
	if patience >= 8.0:
		return "THREE STARS    The buttercream’s making noises."
	return "TWO STARS    Tell them it’s a pineapple upside-down cake."

func update(game: Node3D, delta: float, car: Node3D) -> void:
	bay_glow.visible = game.city.night or fare_car != null
	bay_glow_material.set_shader_parameter("night", game.city.night)
	bay_glow_material.set_shader_parameter("wet", game.city.wet)
	if departing_passenger != null:
		_update_departure(game, delta)
	if fare_car == null:
		var approaching := car != null and car.position.distance_squared_to(PICKUP) < 25.0
		var stand_at := WAITING_SPOT + Vector3.BACK * 0.72 if approaching else WAITING_SPOT
		var previous := passenger_model.position
		var motion := previous.move_toward(stand_at, 1.25 * delta) - previous
		_passenger_step(game, passenger_model, motion)
		var pace:=passenger_model.position.distance_to(previous)/maxf(.001,delta)
		game.art.animate(passenger_model, 0.46 if pace>.04 else 0.0, pace)
		if approaching:
			var facing := car.position - passenger_model.position
			passenger_model.rotation.y = lerp_angle(passenger_model.rotation.y, atan2(-facing.x, -facing.z), minf(1.0, delta * 5.0))
		return
	if car != fare_car:
		fail(game, "RIDE CANCELLED    “Wait, am I driving?”")
		return
	if boarding_left > 0.0:
		_update_boarding(game, delta, car)
	_spend_patience(game, delta)
	_update_dropoff_marker(game)
	if patience == 0.0:
		fail(game, "OUT OF TIME    %s is walking. Try again at the pickup bay." % RIDERS[fare_index])

func _update_dropoff_marker(game: Node3D) -> void:
	var bay: Label3D = bay_labels[dropoff]
	var action := "DROP-OFF"
	var status := 0
	if fare_car.position.distance_squared_to(dropoff) <= BAY_RADIUS_SQUARED:
		if absf(float(fare_car.get_meta("speed", 0.0))) > MAX_HANDOFF_SPEED:
			action = "STOP IN BAY"
			status = 1
		elif game.city.car_exit_point(fare_car, game.vehicle_obstacles, game.people).is_finite():
			action = "DROP OFF  [G]"
			status = 2
		else:
			action = "LEAVE ROOM TO EXIT"
			status = 1
	bay_glow_material.set_shader_parameter("status", status)
	var running_late := patience <= LOW_PATIENCE
	marker.modulate = Color("ffb17f") if running_late else COLOR
	var timer := "LOW PATIENCE · %.1fs" % patience if running_late else "%.1fs" % patience
	marker.text = "%s · %s\n%s" % [bay.text, action, timer]
	if running_late:
		marker.text += "\n" + LOW_PATIENCE_LINES[fare_index]

func _update_departure(game: Node3D, delta: float) -> void:
	departure_left -= delta
	if departure_left <= 0.0:
		departing_passenger.hide()
		departing_passenger = null
		return
	var previous := departing_passenger.position
	var motion := departure_direction * delta * 1.35
	_passenger_step(game, departing_passenger, motion)
	var pace:=departing_passenger.position.distance_to(previous)/maxf(.001,delta)
	game.art.animate(departing_passenger, 0.46 if pace>.04 else 0.0, pace)

func _update_boarding(game: Node3D, delta: float, car: Node3D) -> void:
	boarding_left = maxf(0.0, boarding_left - delta)
	if boarding_left == 0.0 or absf(float(car.get_meta("speed", 0.0))) > 2.0:
		boarding_left = 0.0
		passenger_model.hide()
		return
	var side := signf(car.to_local(passenger_model.position).x)
	var door := car.to_global(Vector3(side * 1.45, 0.0, 0.65))
	var start := passenger_model.position
	var step := start.move_toward(door, delta * 2.8) - start
	_passenger_step(game, passenger_model, step)
	var travel := passenger_model.position - start
	if travel.length_squared() > 0.00001:
		passenger_model.rotation.y = atan2(-travel.x, -travel.z)
	var pace:=travel.length()/maxf(.001,delta)
	game.art.animate(passenger_model, .8 if pace>1.84 else (.46 if pace>.04 else 0.), pace)

func _passenger_step(game: Node3D, passenger: Node3D, motion: Vector3) -> void:
	var before := passenger.position
	var at := before
	var steps := maxi(1, ceili(motion.length() / 0.18))
	var step := motion / float(steps)
	for i in steps:
		var next: Vector3 = game.city.slide(at, step, 0.35, game.vehicle_obstacles)
		if not game._crowd_clear(passenger, at, next):
			break
		at = next
	passenger.position = at
	game.wet_footsteps.step(passenger, before, game.city)

func penalty(game: Node3D, seconds: float, words: String) -> void:
	if fare_car == null:
		return
	clean_ride = false
	_spend_patience(game, seconds)
	if patience == 0.0:
		fail(game, "ONE STAR    %s is walking. Try again at the pickup bay." % RIDERS[fare_index])
	else:
		game.message("%s\nPATIENCE  −%ds" % [words, roundi(seconds)], 3.1)

func _spend_patience(game: Node3D, seconds: float) -> void:
	var previous := patience
	patience = maxf(0.0, patience - seconds)
	if previous > LOW_PATIENCE and patience <= LOW_PATIENCE and patience > 0.0:
		game.sound.fare_warning.play()

func fail(game: Node3D, words: String) -> void:
	if fare_car == null:
		return
	_reset()
	game.message(words, 3.2)


