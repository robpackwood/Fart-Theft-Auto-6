extends Node3D

const BAY := Vector3(-14.1, 0, 10.9)
const TILE := Vector2i(-1, 0)
const COLOR := Color("e7ac83")
const PRACTICE_STOPS := [Vector3(0.08, 0, 2.72), Vector3(2.76, 0, 2.72)]
const METER_REPORTS := [
	"Meter 01 counted three minutes while it was out of order. It calls those consulting hours.",
	"Meter 02 charged a coin for making change. It has classified the missing change as a tip.",
]
enum Alignment { ROLLING, ANGLED, OFF_CENTER, ALIGNED }
var concrete := ShaderMaterial.new()
var passed := false
var reverse_passed := false
var reverse_car: Node3D
var reverse_distance := 0.0
var sign: Label3D
var guide_lamp: MeshInstance3D
var lamp_finishes: Array[Material] = []
var meter_prompts: Array[Label3D] = []
var meter_checks := 0

func _cast_piece(at: Vector3, key: String) -> void:
	var part := MeshInstance3D.new()
	part.name = key
	part.mesh = preload("res://assets/detail/curbs.res").get_meta(key)
	part.material_override = concrete
	part.position = at
	add_child(part, true)

func build(city: Node3D) -> void:
	concrete.shader = preload("res://scripts/parking_concrete.gdshader")
	preload("res://scripts/surface_library.gd").pavers(concrete)
	concrete.set_shader_parameter("aggregate", preload("res://assets/materials/gravel_concrete_03_diff.jpg"))
	concrete.set_shader_parameter("wet", city.wet)
	city.block(self, Vector3(0, 0.17, 0), Vector3(13.8, 0.06, 13.8), Color("464748")).material_override = city.lot_asphalt
	var curb := Vector3(4.6, 0.31, 0)
	_cast_piece(curb, "divider")
	city.obstacle(self, curb, Vector2(0.48, 10.7))
	city.register_camera_prop(self, curb, Vector3(0.48, 0.34, 10.7))
	for index in 4:
		city._road_paint(self, Vector3(-3.94 + index * 2.68, 0.207, 0), Vector3(0.095, 0.012, 5.3), COLOR)
	_build_practice_bays(city)
	var target := to_local(BAY)
	for side: float in [-1.0, 1.0]:
		city._road_paint(self, Vector3(target.x, 0.208, target.z + side * 2.34), Vector3(2.58, 0.014, 0.11), COLOR)
		city._road_paint(self, Vector3(target.x, 0.208, target.z + side * 1.80), Vector3(0.12, 0.014, 0.38), COLOR)
		for stripe in range(-1, 2):
			city._road_paint(self, target + Vector3(side * 1.25, 0.208, stripe * 1.17), Vector3(0.075, 0.014, 0.50), COLOR)
	var board := Vector3(4.6, 1.28, -2.8)
	var steel := Color("556665")
	city.block(self, Vector3(board.x, 0.76, board.z), Vector3(0.12, 1.24, 0.12), steel)
	city.block(self, board, Vector3(0.11, 0.54, 1.36), steel).material_override = city._street_enamel(steel)
	city.register_camera_prop(self, board, Vector3(0.11, 0.54, 1.36))
	var instructions: Label3D = city._sign(self, "OFFICIAL EXAM BAY\nPLEASE FAIL FORWARD", board - Vector3.RIGHT * 0.061, 25, Color("f4dcad"))
	instructions.rotation.y = -PI / 2.0
	instructions.pixel_size = 0.004
	lamp_finishes.assign([
		city.material(Color("4a514e")),
		city.material(Color("ffc679"), true),
		city.material(Color("9cf1b8"), true),
	])
	guide_lamp = city.block(self, board + Vector3(-0.063, 0.17, 0.54), Vector3(0.027, 0.056, 0.087), steel, false)
	guide_lamp.set_meta("dynamic_material", true)
	sign = Label3D.new()
	sign.position = to_local(BAY) + Vector3.UP * 2.0
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.font_size = 34
	sign.pixel_size = 0.007
	sign.outline_size = 8
	sign.modulate = COLOR
	sign.visibility_range_end = 27
	add_child(sign)
	refresh_sign()
	_refresh_meters()

func _build_practice_bays(city: Node3D) -> void:
	const METER_NOTES := ["TIME COUNTS\nWHILE ARGUING", "NO CHANGE\nOF HEART"]
	var green := Color("4d6662")
	var enamel: Material = city._street_enamel(green, 0.51, 0.56)
	for index in PRACTICE_STOPS.size():
		var stop: Vector3 = PRACTICE_STOPS[index]
		var body := stop + Vector3.UP * 0.295
		city.obstacle(self, stop, Vector2(1.78, 0.30))
		_cast_piece(body, "wheel_stop")
		city._prop_shadow(self, stop + Vector3.UP * 0.202, Vector2(1.93, 0.44))
		var meter := stop + Vector3.BACK * 0.62
		city.obstacle(self, meter, Vector2(0.21, 0.21))
		city.register_camera_prop(self, meter + Vector3.UP * 0.89, Vector3(0.34, 1.24, 0.24))
		city.block(self, meter + Vector3.UP * 0.65, Vector3(0.15, 0.89, 0.15), green).material_override = enamel
		city.block(self, meter + Vector3.UP * 1.24, Vector3(0.34, 0.27, 0.21), green).material_override = enamel
		city.block(self, meter + Vector3(0, 1.25, -0.11), Vector3(0.25, 0.18, 0.018), Color("243035"))
		var notice: Label3D = city._sign(self, METER_NOTES[index], meter + Vector3(0, 1.25, -0.122), 23, Color("f4dcad"))
		notice.rotation.y = PI
		notice.pixel_size = 0.0013
		notice.outline_size = 0
		notice.visibility_range_end = 12.0
		var prompt: Label3D = city._sign(self, "", meter + Vector3.UP * 1.56, 23, Color("f4dcad"))
		prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		prompt.pixel_size = 0.0038
		prompt.visibility_range_end = 7.0
		meter_prompts.append(prompt)

func _refresh_meters() -> void:
	for index in meter_prompts.size():
		var prompt := meter_prompts[index]
		prompt.visible = reverse_passed
		prompt.text = "SLIP FILED" if meter_checks & (1 << index) else "CHECK METER [G]"

func meter_audit_complete() -> bool:
	return meter_checks == (1 << PRACTICE_STOPS.size()) - 1

func restore_meter_audit(progress: Variant) -> void:
	meter_checks = clampi(progress, 0, (1 << PRACTICE_STOPS.size()) - 1) if reverse_passed and progress is int else 0
	_refresh_meters()

func inspect_meter(game: Node3D, at: Vector3) -> bool:
	if not reverse_passed:
		return false
	for index in PRACTICE_STOPS.size():
		var step_at := to_global(PRACTICE_STOPS[index] + Vector3.FORWARD * 0.74)
		if at.distance_squared_to(step_at) > 0.81 or not game._street_visible(at, step_at, 0.15):
			continue
		var flag := 1 << index
		if meter_checks & flag:
			game.message(METER_REPORTS[index] + "\nThe slip is already on file.", 5.0)
			return true
		meter_checks |= flag
		_refresh_meters()
		if meter_audit_complete():
			game.score += 350
			game.wallet.award("Parking exam",77,"parking_exam-350")
			game.sound.cue(true)
			game.message(METER_REPORTS[index] + "\nMETER AUDIT COMPLETE +350\nThe city has fined both meters for standing around.", 6.0)
		else:
			game.message(METER_REPORTS[index] + "\nMETER AUDIT 1 / 2", 5.0)
		game._save_side_progress()
		return true
	return false

func refresh_sign() -> void:
	var copy := "PARKING EXAM [G]\nSTOP BETWEEN THE LINES"
	if reverse_passed:
		copy = "PARKING EXAM\nBACKING CERTIFIED"
	elif passed:
		copy = "REVERSE EXAM [G]\nBACK IN AND STOP"
	_set_guidance(copy, 0)

func update_guidance(car: Node3D) -> void:
	if car == null or reverse_passed or car.position.distance_squared_to(BAY) > 12.25:
		refresh_sign()
		return
	var heading := "REVERSE EXAM" if passed else "PARKING EXAM"
	var state := _alignment(car)
	var copy: String = ["COME TO A STOP", "STRAIGHTEN THE CAR", "CENTER BETWEEN LINES", "ALIGNED · PRESS G"][state]
	var ready := state == Alignment.ALIGNED
	if ready and passed and not _backed_in(car):
		copy = "PULL OUT AND BACK IN"
		ready = false
	_set_guidance(heading + "\n" + copy, 2 if ready else 1)

func _set_guidance(copy: String, lamp: int) -> void:
	if sign.text != copy:
		sign.text = copy
	if guide_lamp.material_override != lamp_finishes[lamp]:
		guide_lamp.material_override = lamp_finishes[lamp]

func _alignment(car: Node3D) -> Alignment:
	if absf(float(car.get_meta("speed", 0.0))) > 1.0:
		return Alignment.ROLLING
	if absf(cos(car.rotation.y)) < 0.94:
		return Alignment.ANGLED
	var offset := car.position - BAY
	if absf(offset.x) > 0.50 or absf(offset.z) > 0.92:
		return Alignment.OFF_CENTER
	return Alignment.ALIGNED

func _backed_in(car: Node3D) -> bool:
	return reverse_car == car and reverse_distance >= 1.4

func observe_drive(car: Node3D, before: Vector3, after: Vector3, forward: Vector3) -> void:
	if not passed or reverse_passed:
		return
	if car != reverse_car:
		reverse_car = car
		reverse_distance = 0.0
	if after.distance_squared_to(BAY) > 36.0:
		reverse_distance = 0.0
		return
	var travel := (after - before).dot(forward)
	if travel > 0.001:
		reverse_distance = 0.0
	elif travel < 0.0:
		reverse_distance -= travel

func interact(game: Node3D, car: Node3D) -> bool:
	if car == null or car.position.distance_squared_to(BAY) > 12.25:
		return false
	var state := _alignment(car)
	if state == Alignment.ROLLING:
		game.message("EXAMINER — A rolling stop is just a stop with commitment issues.", 3.2)
		return true
	if state == Alignment.ANGLED:
		game.message("EXAMINER — Straighten the car. Diagonal parking is an elective.", 3.5)
		return true
	if state == Alignment.OFF_CENTER:
		game.message("EXAMINER — Center the car in the marked bay. The lines are not a suggestion box.", 3.5)
		return true
	if not passed:
		passed = true
		game.score += 600
		game.wallet.award("Parking exam",132,"parking_exam-600")
		game.sound.cue(true)
		game.message("PASS +600 — Your car is now legally qualified to stand still.\nNext test: back into the bay, stop, and press G.", 5.0)
		refresh_sign()
		game._save_side_progress()
	elif not reverse_passed and _backed_in(car):
		reverse_passed = true
		game.score += 450
		game.wallet.award("Parking exam",99,"parking_exam-450")
		game.sound.cue(true)
		game.message("REVERSE PASS +450 — Your instructor is proud to see you going nowhere backwards.\nOn foot, press G by each practice meter to audit its charges.", 5.2)
		refresh_sign()
		_refresh_meters()
		game._save_side_progress()
	elif not reverse_passed:
		game.message("REVERSE EXAM — Pull out, back into the bay, and stop. The examiner accepts progress in either direction.", 4.6)
	else:
		game.message("Already certified. The lines remember you fondly.", 3.0)
	return true

