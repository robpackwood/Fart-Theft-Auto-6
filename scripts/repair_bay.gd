extends Node3D

const ObjectValues := preload("res://scripts/object_values.gd")

const BAY := Vector3(23, 0, 33)
const COLOR := Color("efa86d")
const PAINT_JOBS := ["Factory Alibi", "Fast Excuse Stripes", "Two-Tone Testimony"]
const INSPECTION_QUIPS := [
	"The factory denies recognizing its own work.",
	"The inspector clocked the parked stripes at 60.",
	"Both tones gave the same statement. Suspiciously consistent."
]
var inspection_complete := false
var inspection_stamp: Label3D

func build(city: Node3D) -> void:
	var steel := Color("5c615f")
	for z: float in [-2.1, 2.1]:
		var side := Vector3(3.73, 0.8, z)
		var post_size := Vector3(0.14, 1.6, 0.14)
		city.block(self, side, post_size, steel).material_override = city._street_enamel(steel)
		city.obstacle(self, side, Vector2(0.18, 0.18))
		city.register_camera_prop(self, side, post_size)
		city._road_paint(self, Vector3(1.58, 0.028, z), Vector3(2.5, 0.014, 0.10), COLOR)
	for x: float in [-1.58, 1.58]:
		city._road_paint(self, Vector3(x, 0.029, 0), Vector3(0.10, 0.014, 4.30), COLOR)
	var fascia := Color("374e4b")
	city.block(self, Vector3(3.73, 1.74, 0), Vector3(0.16, 0.36, 4.34), fascia).material_override = city._street_enamel(fascia)
	var board: Label3D = city._sign(self, "DENT & DENIAL   ·   WE SAW NOTHING", Vector3(3.637, 1.74, 0), 32, Color("f0ddb1"))
	board.rotation.y = -PI / 2.0
	board.pixel_size = 0.004
	city.lettering.mount(board, 79.0)
	_build_paint_display(city)
	_build_inspection_plate(city)
	var sign := Label3D.new()
	sign.position = Vector3(2.2, 2.83, 0)
	sign.text = "DENT AND DENIAL\nREPAIR [G] · SEDAN PAINT [L]\nUPGRADES [U] OR PAUSE → GARAGE"
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.font_size = 38
	sign.pixel_size = 0.006
	sign.outline_size = 8
	sign.modulate = COLOR
	sign.visibility_range_end = 30
	add_child(sign)

func _build_inspection_plate(city: Node3D) -> void:
	var at := Vector3(3.57, 1.23, 2.10)
	var backing := Color("3e4647")
	var stock := Color("d3bd8f")
	var size := Vector3(0.24, 0.45, 0.58)
	city.block(self, at, size, backing).material_override = city._street_enamel(backing)
	city.obstacle(self, at, Vector2(size.x, size.z))
	city.register_camera_prop(self, at, size)
	var face: MeshInstance3D = city.block(self, at + Vector3.LEFT * 0.124, Vector3(0.012, 0.38, 0.50), stock, false)
	face.material_override = city.newsprint
	var header: Label3D = city._sign(self, "COSMETIC INSPECTION", at + Vector3(-0.133, 0.106, 0), 24, Color("3e4647"))
	header.rotation.y = -PI / 2.0
	header.pixel_size = 0.00165
	header.outline_size = 0
	inspection_stamp = city._sign(self, "", at + Vector3(-0.134, -0.065, 0), 28, Color("8d3128"))
	inspection_stamp.name = "CosmeticInspectionStamp"
	inspection_stamp.rotation.y = -PI / 2.0
	inspection_stamp.pixel_size = 0.0017
	inspection_stamp.outline_size = 0
	refresh_inspection_plate()

func refresh_inspection_plate() -> void:
	inspection_stamp.text = "PASSED\nVISUALLY PLAUSIBLE" if inspection_complete else "AWAITING\nA GOOD ALIBI"

func _build_paint_display(city: Node3D) -> void:
	var at := Vector3(3.73, 2.18, 0)
	var bounds := Vector3(0.155, 0.51, 4.34)
	var dark := Color("292c39")
	city.block(self, at, bounds, dark).material_override = city._street_enamel(dark)
	city.register_camera_prop(self, at, bounds)
	for side: float in [-1.0, 1.0]:
		_build_display_light(city, at + Vector3(-0.36, 0.35, side * 1.05), dark)
	var paint := Color("728eaa")
	var accent := Color("cbb688")
	for i in PAINT_JOBS.size():
		var swatch := at + Vector3(-0.094, 0.077, (i - 1) * 1.39)
		city.block(self, swatch, Vector3(0.027, 0.226, 1.15), paint, false).material_override = city._street_enamel(paint, 0.20, 0.58)
		if i == 1:
			for side: float in [-1.0, 1.0]:
				city.block(self, swatch + Vector3(-0.016, 0, side * 0.115), Vector3(0.006, 0.226, 0.084), dark, false).material_override = city._street_enamel(dark)
		elif i == 2:
			city.block(self, swatch + Vector3(-0.016, -0.061, 0), Vector3(0.006, 0.104, 1.15), dark, false).material_override = city._street_enamel(dark)
			city.block(self, swatch + Vector3(-0.020, -0.012, 0), Vector3(0.006, 0.021, 1.15), accent, false).material_override = city._street_enamel(accent)
		var caption: Label3D = city._sign(self, PAINT_JOBS[i], swatch + Vector3(-0.025, -0.228, 0), 25, Color("ffe5b2"))
		caption.name = "PaintSample%d" % i
		caption.rotation.y = -PI / 2.0
		caption.pixel_size = 0.0034
		caption.outline_size = 0

func _build_display_light(city: Node3D, at: Vector3, housing: Color) -> void:
	var shade := Vector3(0.48, 0.075, 0.24)
	city.block(self, at + Vector3.RIGHT * 0.13, shade, housing).material_override = city._street_enamel(housing, 0.42, 0.55)
	city.register_camera_prop(self, at + Vector3.RIGHT * 0.13, shade)
	var glass := Color("ffe2a8")
	var diffuser: MeshInstance3D = city.block(self, at + Vector3.DOWN * 0.047, Vector3(0.15, 0.016, 0.19), glass, false)
	diffuser.set_meta("dynamic_material", true)
	var lamp := SpotLight3D.new()
	lamp.name = "PaintDisplayLamp"
	lamp.position = at + Vector3.DOWN * 0.069
	lamp.light_color = glass
	lamp.light_energy = 1.45
	lamp.spot_range = 1.65
	lamp.spot_angle = 62.0
	add_child(lamp)
	lamp.look_at(to_global(at + Vector3(0.34, -0.52, 0)))
	var update_light := func(night: bool) -> void:
		lamp.visible = night
		diffuser.material_override = city.material(glass, night)
	city.time_changed.connect(update_light)
	update_light.call(city.night)

func interact(game: Node3D, car: Node3D) -> bool:
	if car == null or car.position.distance_squared_to(BAY) > 10.0:
		return false
	if absf(float(car.get_meta("speed", 0.0))) > 2.0:
		game.message("Stop first. That noise is the repair shop asking for a minute.", 3.0)
		return true
	var severity: float = game.bodywork.severity(car)
	if severity <= 0.0:
		var certificate := _inspect_cosmetics(game, car)
		game.message(certificate if not certificate.is_empty() else "No dents to fix. We can add one if you miss the attention.", 5.0 if not certificate.is_empty() else 3.0)
		return true
	game.bodywork.restore(car)
	car.set_meta("repair_bay_serviced", true)
	game.sound.cue(true)
	var reply := "REPAIRED — Dents pulled. Glass replaced. We still can’t get that smell out."
	var certificate := _inspect_cosmetics(game, car)
	if not certificate.is_empty():
		reply += "\n" + certificate
	game.message(reply, 6.0 if not certificate.is_empty() else 3.5)
	return true

func _inspect_cosmetics(game: Node3D, car: Node3D) -> String:
	if inspection_complete or not car.has_meta("custom_livery") or not car.has_meta("repair_bay_serviced"):
		return ""
	inspection_complete = true
	refresh_inspection_plate()
	game.score += 450
	game.wallet.award("Body shop",99,"repair_bay-450")
	game._save_side_progress()
	var paint_index: int = car.get_meta("custom_livery")
	return "COSMETIC INSPECTION PASSED +450\n" + INSPECTION_QUIPS[paint_index]

func repaint(game: Node3D, car: Node3D) -> void:
	if car == null or car.position.distance_squared_to(BAY) > 10.0:
		return
	if absf(float(car.get_meta("speed", 0.0))) > 2.0:
		game.message("Stop first. We charge extra for painting in motion.", 3.0)
		return
	if car.has_meta("wagon"):
		game.message("The wagon won't fit in the paint booth. It has requested a second opinion.", 3.5)
		return
	var mesh: MeshInstance3D = car.get_meta("cabin_glass")
	var previous: int = ObjectValues.read(mesh, "sedan_livery")
	var index := (previous + 1) % PAINT_JOBS.size()
	preload("res://scripts/road_deposits.gd").clean(car)
	apply_paint(car, index)
	game.sound.cue(true)
	game.message("PAINTED · %s\nThe shop now lists your old paint job as a clerical error." % PAINT_JOBS[index], 4.0)
	game._save_side_progress()

func apply_paint(car: Node3D, index: int) -> void:
	if car.has_meta("wagon") or index < 0 or index >= PAINT_JOBS.size():
		return
	var mesh: MeshInstance3D = car.get_meta("cabin_glass")
	ObjectValues.write(mesh, "sedan_livery", index)
	var distant := car.get_node_or_null("StreetBody") as MeshInstance3D
	if distant:
		ObjectValues.write(distant, "sedan_livery", index)
	preload("res://scripts/far_vehicle.gd").decorate(car,index)
	car.set_meta("custom_livery", index)
