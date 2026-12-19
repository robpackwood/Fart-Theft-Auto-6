extends Node3D

const STOPS := [Vector3(5.7, 0, 18), Vector3(28.7, 0, 39), Vector3(51.7, 0, 18)]
const STOP_NAMES := ["Bean Street", "Breeze Exchange", "Last Stop"]
const LIMIT := 38.0
const RETURN_LIMIT := 34.0
const STOP_OFFSET := Vector3(-1.35, 0, 0)
const INTACT_BONUS := 200
const POSTERS := ["FART POWERED\nROUTE 07", "PASS GAS\nRIDE FREE", "EXIT THROUGH\nTHE REAR"]
const NOTES := [
	"ROY    The bus is out of farts! Run my timetable to Breeze Exchange.\nStop on foot and press G.",
	"ROY    Take it to Last Stop. I just gave every passenger a bean burrito.",
	"DELIVERED    BRRRRAAAP! The bus is moving. It’s in the air, Roy."
]
const SERVICE_NOTICES := [
	"Next bus in five minutes. Roy’s had four burritos. Give him a chance to digest.",
	"A single toot buys a one-way ride. Two toots buy a return. Three and you can drive.",
	"Passengers may exit at the rear. Farts must remain on board. We need those to get back."
]
const TIMETABLE_READER := Vector3(-0.82, 0, 0.64)
const DEPARTURES := ["07 · FIVE MINUTES", "07 · BENCH TRANSFER", "07 · DEPOT ONLY"]
const RETURN_NOTES := [
	"BEA    Roy owes me a refund. Get my complaint signed at Breeze Exchange.\nStop on foot and press G.",
	"SIGNED    File it at Bean Street. Did Roy overcharge her?",
	"BEA’S COMPLAINT    “I paid with a ten-second fart. I want eight seconds back.”"
]
var stage := 0
var returning := false
var remaining := 0.0
var best_ms := -1
var wet_best_ms := -1
var started_wet := false
var weather_changed := false
var parcel_damaged := false
var marker: Label3D
var return_marker: Label3D
var parcel: Node3D
var complaint_parcel: Node3D
var parcel_cardboard := ShaderMaterial.new()
var complaint_cardboard := ShaderMaterial.new()
var arrival_displays: Array[Label3D] = []
var notice_prompts: Array[Label3D] = []
var notices_logged := 0
var arrival_clock := 0.0

func build(city: Node3D) -> void:
	for i in STOPS.size():
		var shelter := Node3D.new()
		shelter.name = "Route07Stop%d" % (i + 1)
		shelter.position = STOPS[i]
		add_child(shelter)
		var steel := Color("485456")
		var back := Vector3(0.64, 1.15, 0)
		city.block(shelter, back, Vector3(0.10, 2.22, 2.53), steel).material_override = city._street_enamel(steel)
		city.obstacle(shelter, back, Vector2(0.10, 2.53))
		city.register_camera_prop(shelter, back, Vector3(0.10, 2.22, 2.53))
		var roof := Color("326f72")
		city.block(shelter, Vector3(0.12, 2.36, 0), Vector3(1.36, 0.13, 2.85), roof).material_override = city._street_enamel(roof)
		city.register_camera_prop(shelter, Vector3(0.12, 2.36, 0), Vector3(1.36, 0.13, 2.85))
		for z: float in [-1.22, 1.22]:
			var post := Vector3(-0.48, 1.15, z)
			city.block(shelter, post, Vector3(0.085, 2.29, 0.085), steel)
			city.obstacle(shelter, post, Vector2(0.085, 0.085))
			city.register_camera_prop(shelter, post, Vector3(0.085, 2.29, 0.085))
		var seat := Vector3(0.31, 0.51, 0)
		var wood := Color("907359")
		var seat_finish: Material = city.timber(wood)
		for plank in 3:
			city.block(shelter, seat + Vector3.RIGHT * (plank - 1) * 0.159, Vector3(0.152, 0.11, 1.71), wood).material_override = seat_finish
		var bracket_finish: Material = city._street_enamel(steel, 0.45, 0.55)
		for z: float in [-0.58, 0.58]:
			var bracket: MeshInstance3D = city.block(shelter, Vector3(0.34, 0.36, z), Vector3(0.32, 0.052, 0.070), steel)
			bracket.rotation.z = 0.60
			bracket.material_override = bracket_finish
			city.block(shelter, Vector3(0.51, 0.38, z), Vector3(0.07, 0.21, 0.104), steel).material_override = bracket_finish
			city.block(shelter, Vector3(0.16, 0.568, z), Vector3(0.027, 0.009, 0.027), steel, false).material_override = bracket_finish
		city.obstacle(shelter, seat, Vector2(0.47, 1.71))
		city.register_camera_prop(shelter, seat, Vector3(0.47, 0.11, 1.71))
		city.block(shelter, Vector3(-0.54, 2.23, 0), Vector3(0.10, 0.24, 2.48), roof)
		var badge_color := Color("c89a54")
		city.block(shelter, Vector3(-0.597, 2.23, -0.96), Vector3(0.025, 0.19, 0.34), badge_color, false).material_override = city._street_enamel(badge_color)
		var badge: Label3D = city._sign(shelter, "07", Vector3(-0.614, 2.23, -0.96), 30, Color("263831"))
		badge.rotation.y = -PI / 2.0
		badge.pixel_size = 0.0048
		badge.outline_size = 0
		var nameplate: Label3D = city._sign(shelter, STOP_NAMES[i], Vector3(-0.595, 2.23, 0.18), 30, Color("e9efda"))
		nameplate.rotation.y = -PI / 2.0
		nameplate.pixel_size = 0.0047
		var display_at := Vector3(0.56, 2.04, 0.63)
		var display_case := Color("202a2a")
		city.block(shelter, display_at, Vector3(0.061, 0.20, 1.02), display_case, false).material_override = city._street_enamel(display_case)
		var glass := Color("101817")
		city.block(shelter, display_at + Vector3.LEFT * 0.032, Vector3(0.009, 0.155, 0.95), glass, false).material_override = city._street_enamel(glass)
		var arrival: Label3D = city._sign(shelter, "07 · 5 MIN", display_at + Vector3.LEFT * 0.039, 25, Color("ffcf73"))
		arrival.rotation.y = -PI / 2.0
		arrival.pixel_size = 0.0037
		arrival.outline_size = 0
		arrival_displays.append(arrival)
		city.block(shelter, Vector3(0.571, 1.46, -0.62), Vector3(0.065, 0.79, 0.82), Color("263831"))
		city.block(shelter, Vector3(0.534, 1.46, -0.62), Vector3(0.018, 0.71, 0.74), Color("d7c394"))
		var poster: Label3D = city._sign(shelter, POSTERS[i], Vector3(0.522, 1.46, -0.62), 24, Color("35413b"))
		poster.rotation.y = -PI / 2.0
		poster.pixel_size = 0.003
		poster.outline_size = 0
		var timetable := Vector3(0.535, 1.46, 0.63)
		city.block(shelter, timetable, Vector3(0.024, 0.72, 0.74), Color("d7c394")).material_override = city.newsprint
		var departures: Label3D = city._sign(shelter, "DEPARTURES\n" + DEPARTURES[i], timetable + Vector3(-0.016, 0.095, 0), 26, Color("263831"))
		departures.rotation.y = -PI / 2.0
		departures.pixel_size = 0.0026
		departures.outline_size = 0
		var strip_color := Color("294a46")
		var strip := timetable + Vector3(-0.017, -0.20, 0)
		city.block(shelter, strip, Vector3(0.008, 0.115, 0.68), strip_color, false).material_override = city._street_enamel(strip_color)
		var read_prompt: Label3D = city._sign(shelter, "READ TIMETABLE [G]", strip + Vector3.LEFT * 0.006, 24, Color("fff0cc"))
		read_prompt.rotation.y = -PI / 2.0
		read_prompt.pixel_size = 0.0028
		read_prompt.outline_size = 0
		notice_prompts.append(read_prompt)
		_build_route_strip(city, shelter, i)
		var fixture := Color("465459")
		city.block(shelter, timetable + Vector3(-0.42, 0.84, 0), Vector3(0.17, 0.06, 0.43), fixture, false).material_override = city._street_enamel(fixture)
		var lamp := SpotLight3D.new()
		lamp.name = "TimetableLamp"
		lamp.position = timetable + Vector3(-0.42, 0.80, 0)
		lamp.light_color = Color("ffe7bc")
		lamp.light_energy = 1.6
		lamp.spot_range = 1.45
		lamp.spot_angle = 49.0
		shelter.add_child(lamp)
		lamp.look_at(departures.global_position)
		lamp.visible = city.night
		city.time_changed.connect(lamp.set_visible)
	marker = Label3D.new()
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.pixel_size = 0.006
	marker.font_size = 34
	marker.outline_size = 8
	marker.modulate = Color("b9de80")
	marker.visibility_range_end = 36.0
	add_child(marker)
	return_marker = marker.duplicate()
	return_marker.text = "RETURN TO SENDER [G]"
	return_marker.position = return_pickup() + Vector3.UP * 1.65
	add_child(return_marker)
	parcel = _build_parcel(city, parcel_cardboard, Color("b49469"), Color("8f754e"), "URGENT\nYESTERDAY")
	parcel.name = "TimetableParcel"
	complaint_parcel = _build_parcel(city, complaint_cardboard, Color("819184"), Color("9b4940"), "FILE IN\nTRIPLICATE")
	complaint_parcel.name = "ComplaintParcel"
	reset()

func _build_route_strip(city: Node3D, shelter: Node3D, current: int) -> void:
	var at := Vector3(0.541, 0.932, 0.63)
	var dark := Color("273e3d")
	var route_color := Color("b8d6b8")
	var ink: Material = city._street_enamel(dark, 0.42, 0.44)
	city.block(shelter, at, Vector3(0.028, 0.252, 0.75), dark).material_override = ink
	city.block(shelter, at + Vector3(-0.017, -0.026, 0), Vector3(0.009, 0.010, 0.46), route_color).material_override = city._street_enamel(route_color)
	var title: Label3D = city._sign(shelter, "ROUTE 07 · YOU ARE STILL HERE", at + Vector3(-0.025, 0.072, 0), 22, Color("e9efda"))
	title.rotation.y = -PI / 2.0
	title.pixel_size = 0.0016
	title.outline_size = 0
	for station in STOPS.size():
		var offset := (station - 1) * 0.23
		var tint := Color("ffcf73") if station == current else route_color
		city.block(shelter, at + Vector3(-0.024, -0.026, offset), Vector3(0.014, 0.049, 0.049), tint, false, station == current)
		var number: Label3D = city._sign(shelter, "%02d" % (station + 1), at + Vector3(-0.031, -0.084, offset), 21, tint)
		number.name = "RouteBadge%d" % (station + 1)
		number.rotation.y = -PI / 2.0
		number.pixel_size = 0.0015
		number.outline_size = 0

func _build_parcel(city: Node3D, finish: ShaderMaterial, cardboard: Color, tape: Color, wording: String) -> Node3D:
	var box := Node3D.new()
	add_child(box)
	finish.shader = preload("res://scripts/courier_cardboard.gdshader")
	finish.set_shader_parameter("cardboard", cardboard)
	city.block(box, Vector3.ZERO, Vector3(0.43, 0.17, 0.29), cardboard).material_override = finish
	city.block(box, Vector3(0, 0.088, 0), Vector3(0.083, 0.005, 0.29), tape, false).material_override = city._canvas(tape)
	for side: float in [-1.0, 1.0]:
		city.block(box, Vector3(0, 0.044, side * 0.146), Vector3(0.083, 0.085, 0.005), tape, false).material_override = city._canvas(tape)
	var tag: Label3D = city._sign(box, wording, Vector3(0.114, 0.094, 0), 24, Color("45382d"))
	tag.pixel_size = 0.00125
	tag.outline_size = 0
	tag.rotation.x = -PI / 2.0
	city.block(box, Vector3(0.114, 0.088, 0), Vector3(0.143, 0.006, 0.105), Color("e4d2a7"), false).material_override = city.newsprint
	return box

func target() -> Vector3:
	return STOPS[stop_index()] + STOP_OFFSET

func stop_index() -> int:
	return STOPS.size() - 1 - stage if returning else stage

func return_pickup() -> Vector3:
	return STOPS.back() + STOP_OFFSET

func return_available() -> bool:
	return best_ms >= 0 or wet_best_ms >= 0

func unread_notices() -> Array[Vector3]:
	var points: Array[Vector3] = []
	for index in STOPS.size():
		if not (notices_logged & (1 << index)):
			points.append(STOPS[index] + TIMETABLE_READER)
	return points

func restore_notices(value: Variant) -> void:
	notices_logged = clampi(value, 0, (1 << STOPS.size()) - 1) if return_available() and value is int else 0
	_refresh_notice_prompts()

func _refresh_notice_prompts() -> void:
	for index in notice_prompts.size():
		notice_prompts[index].text = "NOTICE LOGGED [G]" if notices_logged & (1 << index) else "READ TIMETABLE [G]"

func refresh() -> void:
	marker.position = target() + Vector3.UP * 1.65
	marker.text = "LATE AGAIN COURIER [G]" if stage == 0 else "%s [G]\n%.1fs" % [STOP_NAMES[stop_index()], remaining]
	return_marker.visible = stage == 0 and return_available()
	complaint_parcel.visible = return_marker.visible or returning
	if stage > 0 and parcel_damaged:
		marker.text += " · DENTED"

func interact(game: Node3D, at: Vector3) -> bool:
	if stage == 0:
		for i in STOPS.size():
			var reader: Vector3 = STOPS[i] + TIMETABLE_READER
			if at.distance_squared_to(reader) < 0.14 and game._street_visible(at, reader, 0.15):
				_read_service_notice(game, i)
				return true
	var starting_return := stage == 0 and return_available() and at.distance_squared_to(return_pickup()) <= 5.76
	var destination := return_pickup() if starting_return else target()
	if at.distance_squared_to(destination) > 5.76 or not game._street_visible(at, destination):
		return false
	if stage == 0:
		returning = starting_return
		remaining = RETURN_LIMIT if returning else LIMIT
		parcel_damaged = false
		started_wet = game.city.wet
		weather_changed = false
	var caption: String = RETURN_NOTES[stage] if returning else NOTES[stage]
	stage += 1
	if stage == STOPS.size():
		var fare := (600 if returning else 700) + roundi(remaining * 12.0)
		if not parcel_damaged:
			fare += INTACT_BONUS
			caption += "\nINTACT PARCEL +%d" % INTACT_BONUS
			caption += "    •    TOTAL +%d" % fare
		else:
			caption += "\nDENTED PARCEL    +%d" % fare
		game.score += fare
		game.wallet.award("Bus courier",roundi(fare*.23))
		var elapsed_ms := roundi((LIMIT - remaining) * 1000.0)
		var first_delivery := best_ms < 0 and wet_best_ms < 0
		var record := wet_best_ms if started_wet else best_ms
		if returning:
			game.radio.queue_bulletin("ROY ON THE 07   Bea, your refund’s ready. Bring a jar. Or that umbrella.")
		elif weather_changed or started_wet != game.city.wet:
			caption += "\nWeather changed. Time unranked."
		elif record < 0 or elapsed_ms < record:
			if started_wet:
				wet_best_ms = elapsed_ms
			else:
				best_ms = elapsed_ms
			caption += "\nNEW BEST %.2fs (%s)" % [elapsed_ms / 1000.0, "Wet" if started_wet else "Dry"]
			game._save_side_progress()
			if first_delivery:
				caption += "    •    Courier sticker [B]"
		reset()
	else:
		_sync_parcel(game)
		refresh()
	game.message(caption, 5.5 if stage == 0 else 4.0)
	game.sound.cue(true)
	return true

func _read_service_notice(game: Node3D, index: int) -> void:
	var copy := "%s · SERVICE NOTICE\n%s" % [STOP_NAMES[index].to_upper(), SERVICE_NOTICES[index]]
	var flag := 1 << index
	if return_available() and not (notices_logged & flag):
		notices_logged |= flag
		_refresh_notice_prompts()
		var unread := unread_notices()
		if unread.is_empty():
			game.score += 400
			game.sound.cue(true)
			copy += "\nTIMETABLE AUDIT +400 — You arrived at all three stops. Route 07 is asking how."
		else:
			copy += "\nTIMETABLE AUDIT %d/%d" % [STOPS.size() - unread.size(), STOPS.size()]
		game.destination_map.sync_transit_notices()
		game._save_side_progress()
	game.message(copy, 5.5)

func update(game: Node3D, delta: float) -> void:
	arrival_clock = fposmod(arrival_clock + delta, 15.0)
	var arrival_text: String = ["07 · 5 MIN", "07 · 4 MIN", "07 · 5 MIN AGAIN"][int(arrival_clock / 5.0)]
	for display in arrival_displays:
		if display.text != arrival_text:
			display.text = arrival_text
	if stage == 0:
		return
	_sync_parcel(game)
	remaining -= delta
	if remaining <= 0.0:
		var expired := "Your complaint has expired. Pick up a new one at Last Stop." if returning else "Time’s up. Try again at Bean Street. Roy’s still there."
		reset()
		game.message(expired, 3.0)
	else:
		refresh()

func _sync_parcel(game: Node3D) -> void:
	var car: Node3D = game.current_car
	var carrier: Node3D = car if car != null else game.player
	var package := complaint_parcel if returning else parcel
	if package.get_parent() == carrier:
		return
	package.reparent(carrier, false)
	if car == null:
		package.position = Vector3(0, 1.01, -0.34)
	else:
		package.position = Vector3(-0.33, 1.54, 0.23) if car.has_meta("wagon") else Vector3(-0.33, 1.49, 0.21)

func report_impact(car: Node3D) -> void:
	if stage > 0 and car != null:
		parcel_damaged = true
		var package := complaint_parcel if returning else parcel
		var finish := complaint_cardboard if returning else parcel_cardboard
		package.rotation.z = 0.18
		finish.set_shader_parameter("damaged", true)
		refresh()

func reset() -> void:
	stage = 0
	returning = false
	remaining = 0.0
	for package: Node3D in [parcel, complaint_parcel]:
		if package.get_parent() != self:
			package.reparent(self, false)
		package.rotation = Vector3.ZERO
	var seat := Vector3(0.31, 0.655, 0.35)
	parcel.position = STOPS[0] + seat
	complaint_parcel.position = STOPS.back() + seat
	parcel_cardboard.set_shader_parameter("damaged", false)
	complaint_cardboard.set_shader_parameter("damaged", false)
	refresh()

func flag_weather_change() -> void:
	if stage > 0:
		weather_changed = true

