extends Node3D

const DEPOT := Vector3(-80.5, 0, -34.5)
const DELIVERY := Vector3(-46, 0, -23)
const TINT := Color("e5ac72")
var delivery_car: Node3D
var condition := 100
var delivered := 0
var marker: Label3D
var crate := Node3D.new()
var wood := ShaderMaterial.new()
var seal: Label3D
const STAND := DEPOT + Vector3(4.6, 0, -3.0)

func build(city: Node3D) -> void:
	wood.shader = preload("res://scripts/cargo_wood.gdshader")
	add_child(crate)
	city.block(crate, Vector3.ZERO, Vector3(0.86, 0.46, 0.64), Color("987253")).material_override = wood
	for x: float in [-0.33, 0.33]:
		for z: float in [-0.33, 0.33]:
			city.block(crate, Vector3(x, 0, z), Vector3(0.075, 0.48, 0.038), Color("635648"))
	for x: float in [-0.36, 0.36]:
		city.block(crate, Vector3(x, 0.247, 0), Vector3(0.09, 0.035, 0.68), Color("61574c"))
	city._sign(crate, "LOOSE AIR", Vector3(0, 0, 0.35), 18, Color("ffe0ab"))
	seal = city._sign(crate, "SEALED", Vector3(0, -0.15, 0.351), 22, Color("ffe0ab"))
	seal.pixel_size = 0.0026
	seal.outline_size = 1
	city.block(self, STAND + Vector3.UP * 0.20, Vector3(1.16, 0.40, 0.91), Color("5a5e5c"))
	city.obstacle(self, STAND, Vector2(1.16, 0.91))
	for point in [DEPOT, DELIVERY]:
		for side: float in [-1.0, 1.0]:
			city._road_paint(self, point + Vector3(side * 1.52, 0.025, 0), Vector3(0.12, 0.014, 4.85), TINT)
	marker = Label3D.new()
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.font_size = 34
	marker.pixel_size = 0.006
	marker.outline_size = 8
	marker.modulate = TINT
	marker.visibility_range_end = 39.0
	add_child(marker)
	refresh()

func destination() -> Vector3:
	return DEPOT if delivery_car == null else DELIVERY

func refresh() -> void:
	var carrier := self if delivery_car == null else delivery_car
	if crate.get_parent() != carrier:
		crate.reparent(carrier, false)
	crate.position = STAND + Vector3.UP * 0.64 if delivery_car == null else Vector3(0, 1.78, 0.30)
	crate.rotation = Vector3.ZERO if delivery_car == null else Vector3(0, 0, deg_to_rad(float(100 - condition) * 0.20))
	wood.set_shader_parameter("damage", 0.0 if delivery_car == null else 1.0 - float(condition) / 100.0)
	var intact := delivery_car == null or condition == 100
	seal.text = "SEALED" if intact else ("LEAKING" if condition < 45 else "DENTED")
	seal.modulate = Color("ffe0ab") if intact else Color("ff9b80")
	marker.modulate = seal.modulate if delivery_car != null else TINT
	marker.position = destination() + Vector3.UP * 2.35
	marker.text = "FRAGILE AIR PICKUP [G]" if delivery_car == null else "FRAGILE AIR [G] • CRATE %d%%" % condition

func interact(game: Node3D, car: Node3D) -> bool:
	if car == null or car.position.distance_squared_to(destination()) > 12.25:
		return false
	if absf(float(car.get_meta("speed", 0.0))) > 2.0:
		game.message("WAREHOUSE — Stop first. The paperwork can't keep up.", 3.0)
		return true
	if delivery_car == null:
		delivery_car = car
		condition = 100
		game.message("FRAGILE AIR — Please deliver one crate of loose atmosphere.", 4.0)
	elif car == delivery_car:
		delivered += 1
		var pay := 300 + condition * 7
		var note := "The air arrived in one piece." if condition >= 80 else "Some assembly required. It used to be air."
		if condition == 100:
			pay += 250
			note = "SEALED BONUS +250. All atmosphere present and accounted for."
		game.score += pay
		game.wallet.award("Fragile Air",roundi(pay*.25))
		game.sound.cue(true)
		game.message("DELIVERED +%d — %s" % [pay, note], 4.0)
		delivery_car = null
	refresh()
	return true

func impact(game: Node3D, force: float) -> void:
	if delivery_car == null:
		return
	condition = maxi(0, condition - roundi(14.0 + 29.0 * force))
	if condition == 0:
		cancel(game, "DELIVERY CANCELLED — the atmosphere has escaped into the atmosphere.")
	else:
		refresh()
		game.message("CRATE %d%% — the contents are now slightly out of breath." % condition, 3.0)

func cancel(game: Node3D, words: String) -> void:
	if delivery_car == null:
		return
	delivery_car = null
	refresh()
	game.message(words, 3.4)

