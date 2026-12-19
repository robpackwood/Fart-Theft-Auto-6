extends Node3D

const COLOR := Color("f5be81")
const MENU := ["The Silent Slider", "The Double Trouble", "The Emergency Crate"]
const MENU_TAGLINES := ["NOW WITH ALIBI", "SECOND SLIDER HAS A LAWYER", "OPEN IN CASE OF PRESSURE"]
const RECEIPTS := [
	"THE SILENT SLIDER — Your receipt has waived its right to remain silent.",
	"THE DOUBLE TROUBLE — Two sliders, one very nervous passenger.",
	"THE EMERGENCY CRATE — In case of pressure, break wind."
]
const REORDER_RECEIPTS := [
	[
		"SILENT SLIDER — No onions, extra plausible deniability.",
		"SILENT SLIDER — Your napkins have signed a nondisclosure agreement."
	],
	[
		"DOUBLE TROUBLE — The second slider is listed as a co-defendant.",
		"DOUBLE TROUBLE — One for you and one for whoever rolls the window down first."
	],
	[
		"EMERGENCY CRATE — The handle is rated for groceries and mild regret.",
		"EMERGENCY CRATE — Keep upright. The arrows are legally binding."
	]
]
var stops: Array[Vector3] = []
var ordered: Dictionary = {}
var next_receipt: Dictionary = {}

func unordered_stops() -> Array[Vector3]:
	var remaining: Array[Vector3] = []
	for index in stops.size():
		if not ordered.has(index):
			remaining.append(stops[index])
	return remaining

func collection_complete() -> bool:
	return not stops.is_empty() and ordered.size() == stops.size()

func build_bay(city: Node3D, lot: Node3D) -> void:
	var booth := Node3D.new()
	booth.name = "DriveThroughBooth"
	booth.position = Vector3(6.24, 0, 0)
	lot.add_child(booth)
	var post := Vector3(0.07, 0.74, -1.74)
	var post_color := Color("4b5357")
	var base_size := Vector3(0.43, 1.48, 0.52)
	city.block(booth, post, base_size, post_color).material_override = city._street_enamel(post_color)
	city.obstacle(booth, post, Vector2(base_size.x, base_size.z))
	city.register_camera_prop(booth, post, base_size)
	var housing := Color("263e70")
	city.block(booth, post + Vector3(0, 0.77, 0), Vector3(0.35, 0.44, 0.61), housing).material_override = city._street_enamel(housing)
	for slot in 5:
		city.block(booth, post + Vector3(0.18, 0.63 + slot * 0.045, 0), Vector3(0.018, 0.022, 0.38), Color("262c30")).material_override = city._street_enamel(Color("262c30"))
	for side: float in [-0.72, 0.72]:
		city._road_paint(booth, Vector3(1.75, 0.017, side), Vector3(2.1, 0.016, 0.075), COLOR)
		var chevron: MeshInstance3D = city._road_paint(booth, Vector3(2.47, 0.017, side * 0.46), Vector3(0.57, 0.016, 0.065), COLOR)
		chevron.rotation.y = deg_to_rad(32.0) * signf(side)
	var stop := booth.global_position + Vector3(4.4, 0, 0)
	var menu_index := stops.size() % MENU.size()
	stops.append(stop)
	_build_menu_sign(city, booth, Vector3(0.13, 1.97, -1.74), menu_index)
	var sign := Label3D.new()
	sign.position = Vector3(0, 3.38, -1.74)
	sign.text = "DRIVE-THROUGH [G]"
	sign.font_size = 35
	sign.pixel_size = 0.006
	sign.outline_size = 7
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.modulate = COLOR
	sign.visibility_range_end = 28.0
	booth.add_child(sign)

func _build_menu_sign(city: Node3D, booth: Node3D, at: Vector3, menu_index: int) -> void:
	var ink := Color("203969")
	var cream := Color("f0d9a7")
	var casing := Vector3(0.17, 0.64, 1.64)
	city.block(booth, at, casing, ink).material_override = city._street_enamel(ink)
	city.register_camera_prop(booth, at, casing)
	city.block(booth, at + Vector3.RIGHT * 0.086, Vector3(0.012, 0.53, 1.52), cream).material_override = city._street_enamel(cream, 0.28, 0.03)
	var nameplate: Label3D = city._sign(booth, MENU[menu_index].to_upper(), at + Vector3(0.096, 0.09, 0), 30, ink)
	nameplate.name = "MenuName"
	nameplate.rotation.y = PI * 0.5
	nameplate.pixel_size = 0.0037
	nameplate.outline_size = 0
	var tagline: Label3D = city._sign(booth, MENU_TAGLINES[menu_index], at + Vector3(0.096, -0.09, 0), 25, Color("693d31"))
	tagline.rotation.y = PI * 0.5
	tagline.pixel_size = 0.0027
	tagline.outline_size = 0

func interact(game: Node3D, car: Node3D) -> bool:
	if car == null:
		return false
	for index in stops.size():
		if car.position.distance_squared_to(stops[index]) > 6.25:
			continue
		if absf(float(car.get_meta("speed", 0.0))) > 2.0:
			game.message("DRIVE-THROUGH — Please stop. Your order cannot merge at that speed.", 3.0)
			return true
		if game.campaign.live and not game.wallet.order(12,0,"Drive-through"):
			game.message("Drive-through $12. Take a paid shift inside at the counter.",2.8)
			return true
		game.gas = 100.0
		var menu_index := index % MENU.size()
		var note: String
		var bonus := 0
		if not ordered.has(index):
			ordered[index] = true
			bonus = 125
			game.score += bonus
			note = RECEIPTS[menu_index]
			game.sound.cue(true)
			game.destination_map.sync_drive_throughs()
			if collection_complete():
				game.message("SLIDER MILES GOLD sticker unlocked. Press B in a car.", 5.0)
			game._save_side_progress()
		else:
			var variants: Array = REORDER_RECEIPTS[menu_index]
			var receipt: int = next_receipt.get(index, 0)
			note = variants[receipt]
			next_receipt[index] = (receipt + 1) % variants.size()
		game.game_interface.show_receipt(index + 1, MENU[menu_index], note.get_slice(" — ", 1), bonus)
		return true
	return false
