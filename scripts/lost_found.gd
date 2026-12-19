extends Node3D

const DESK := Vector3(69, 0, 5)
const COUNTER := DESK + Vector3(3.75, 0, 0)
const CACHE := [Vector3(69, 0, 18), Vector3(92, 0, 23), Vector3(92, 0, 0)]
const ITEMS := ["A fog machine labeled 'for personal use.'", "One left shoe, still trying to get away.", "A jar marked EMERGENCY BREEZE. Do not shake."]
var step := -1
var paid := false
var sign: Label3D
var counter_status: Label3D
var claim_ledger: Label3D
var pickups: Array[Node3D] = []

func build(city: Node3D) -> void:
	var kiosk := Node3D.new()
	kiosk.name = "LostPropertyKiosk"
	kiosk.position = DESK + Vector3(5.0, 0, 0)
	add_child(kiosk)
	var trim := Color("617477")
	var enamel: Material = city._street_enamel(trim, 0.42, 0.44)
	var wood := Color("927457")
	var timber: Material = city.timber(wood)
	city.block(kiosk, Vector3(0, 0.62, 0), Vector3(1.25, 1.12, 1.88), wood).material_override = timber
	city.block(kiosk, Vector3(0, 1.24, 0), Vector3(1.42, 0.16, 2.05), trim).material_override = enamel
	city.block(kiosk, Vector3(0, 2.06, 0), Vector3(1.48, 0.13, 2.18), trim).material_override = enamel
	var fascia := Color("354748")
	city.block(kiosk, Vector3(-0.748, 1.99, 0), Vector3(0.075, 0.27, 2.06), fascia).material_override = city._street_enamel(fascia)
	var heading: Label3D = city._sign(kiosk, "LOST PROPERTY", Vector3(-0.791, 2.0, 0), 34, Color("f0ddbc"))
	heading.rotation.y = -PI * 0.5
	heading.pixel_size = 0.0037
	heading.outline_size = 1
	var paper := Color("d5c29a")
	city.block(kiosk, Vector3(-0.63, 0.87, 0), Vector3(0.017, 0.34, 1.41), paper, false).material_override = city.newsprint
	counter_status = city._sign(kiosk, "", Vector3(-0.645, 0.87, 0), 26, Color("392f2a"))
	counter_status.rotation.y = -PI * 0.5
	counter_status.pixel_size = 0.003
	counter_status.outline_size = 0
	counter_status.visibility_range_end = 15.0
	var ledger_at := Vector3(-0.38, 1.331, -0.50)
	city.block(kiosk, ledger_at, Vector3(0.43, 0.022, 0.58), wood).material_override = timber
	city.block(kiosk, ledger_at + Vector3.UP * 0.014, Vector3(0.37, 0.008, 0.53), paper, false).material_override = city.newsprint
	city.block(kiosk, ledger_at + Vector3(-0.17, 0.022, 0), Vector3(0.052, 0.018, 0.21), trim, false).material_override = enamel
	claim_ledger = city._sign(kiosk, "", ledger_at + Vector3.UP * 0.021, 23, Color("392f2a"))
	claim_ledger.rotation = Vector3(-PI * 0.5, -PI * 0.5, 0)
	claim_ledger.pixel_size = 0.0011
	claim_ledger.outline_size = 0
	claim_ledger.visibility_range_end = 6.0
	for z: float in [-0.86, 0.86]:
		city.block(kiosk, Vector3(0.48, 1.63, z), Vector3(0.12, 0.76, 0.12), trim).material_override = enamel
	city.obstacle(kiosk, Vector3.ZERO, Vector2(1.25, 1.88))
	city.register_camera_prop(kiosk, Vector3.UP * 0.74, Vector3(1.42, 1.18, 2.05))
	city.register_camera_prop(kiosk, Vector3.UP * 2.04, Vector3(1.55, 0.29, 2.18))
	city._prop_shadow(kiosk, Vector3.UP * 0.161, Vector2(1.69, 2.29))
	sign = Label3D.new()
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.font_size = 34
	sign.pixel_size = 0.006
	sign.outline_size = 8
	sign.modulate = Color("f5bdde")
	sign.visibility_range_end = 34
	add_child(sign)
	_build_pickups(city)
	refresh()

func _build_pickups(city: Node3D) -> void:
	for point: Vector3 in CACHE:
		var pickup := Node3D.new()
		pickup.position = point + Vector3.UP * 0.44
		add_child(pickup)
		pickups.append(pickup)
	var fog := pickups[0]
	fog.name = "PersonalFogMachine"
	var paint := Color("70637c")
	var violet: Material = city._street_enamel(paint, 0.42, 0.46)
	var steel := Color("383c42")
	var enamel: Material = city._street_enamel(steel)
	city.block(fog, Vector3.ZERO, Vector3(0.56, 0.25, 0.36), paint).material_override = violet
	for side: float in [-1.0, 1.0]:
		city.block(fog, Vector3(side * 0.17, 0.153, 0), Vector3(0.044, 0.075, 0.045), steel).material_override = enamel
	city.block(fog, Vector3.UP * 0.187, Vector3(0.36, 0.04, 0.055), steel).material_override = enamel
	for slit in range(-2, 3):
		city.block(fog, Vector3(slit * 0.071, -0.045, 0.183), Vector3(0.049, 0.020, 0.012), steel).material_override = enamel
	_pickup_label(city, fog, "PERSONAL FOG", Vector3(0, 0.042, 0.19), 0.0019)

	var shoe := pickups[1]
	shoe.name = "RunawayLeftShoe"
	var sole := Color("e4ceb3")
	var canvas := Color("984e50")
	var oval := SphereMesh.new()
	_pickup_piece(shoe, oval, city.timber(sole), Vector3(0, -0.08, 0.03), Vector3(0.29, 0.10, 0.61))
	_pickup_piece(shoe, oval, city._canvas(canvas), Vector3(0, 0.006, 0.08), Vector3(0.26, 0.17, 0.49))
	_pickup_piece(shoe, oval, city._canvas(canvas), Vector3(0, 0.065, -0.15), Vector3(0.23, 0.26, 0.23))
	_pickup_piece(shoe, oval, city.material(steel), Vector3(0, 0.16, -0.16), Vector3(0.14, 0.06, 0.16))
	for lace in range(3):
		city.block(shoe, Vector3(0, 0.087, -0.034 + lace * 0.046), Vector3(0.15, 0.014, 0.017), sole, false)

	var jar := pickups[2]
	jar.name = "EmergencyBreezeJar"
	var cylinder := CylinderMesh.new()
	cylinder.height = 1.0
	var glass: Material = city.material(Color("79a69b"))
	var lid: Material = city._street_enamel(Color("ad9564"), 0.40, 0.72)
	_pickup_piece(jar, cylinder, glass, Vector3.ZERO, Vector3(0.34, 0.34, 0.34))
	_pickup_piece(jar, cylinder, lid, Vector3.UP * 0.189, Vector3(0.35, 0.065, 0.35))
	city.block(jar, Vector3(0, 0, 0.167), Vector3(0.26, 0.13, 0.014), Color("e6ce9b"), false).material_override = city.newsprint
	var label := _pickup_label(city, jar, "EMERGENCY\nBREEZE", Vector3(0, 0, 0.177), 0.00145)
	label.modulate = Color("362c23")

func _pickup_piece(parent: Node3D, mesh: Mesh, finish: Material, at: Vector3, size: Vector3) -> void:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = finish
	piece.position = at
	piece.scale = size
	parent.add_child(piece)

func _pickup_label(city: Node3D, parent: Node3D, words: String, at: Vector3, pixel_size: float) -> Label3D:
	var label: Label3D = city._sign(parent, words, at, 23, Color("f0ddbc"))
	label.pixel_size = pixel_size
	label.outline_size = 0
	return label

func refresh() -> void:
	var at := DESK if at_desk_stage() else waypoint()
	sign.position = at + Vector3.UP * 1.85
	sign.text = "LOST AND FOUND [G]" if step < 0 else ("RETURN ITEMS [G]" if step == CACHE.size() else "MISSING ITEM %d / 3 [G]" % (step + 1))
	for index in pickups.size():
		pickups[index].visible = index == step
	var entries := PackedStringArray(["CLAIM LEDGER"])
	var labels := ["PERSONAL FOG", "LEFT SHOE", "EMERGENCY BREEZE"]
	for index in labels.size():
		entries.append(("[X] " if index < step else "[ ] ") + labels[index])
	claim_ledger.text = "\n".join(entries)
	if step < 0:
		counter_status.text = "CLAIMS OPEN [G]\nDIGNITY EXCLUDED"
	elif step == CACHE.size():
		counter_status.text = "RETURN ITEMS [G]\nOWNER MAY DENY KNOWLEDGE"
	else:
		counter_status.text = "%d OF %d ITEMS FOUND\nOWNERS STILL DENY EVERYTHING" % [step, CACHE.size()]

func at_desk_stage() -> bool:
	return step < 0 or step == CACHE.size()

func waypoint() -> Vector3:
	return COUNTER if at_desk_stage() else CACHE[step]

func route_status() -> String:
	if step < 0:
		return "Returned · replay available" if paid else "Start at counter"
	if step == CACHE.size():
		return "Return 3 items"
	return "Find item %d/%d" % [step + 1, CACHE.size()]

func restore_progress(reward_paid: bool, saved_step: Variant) -> void:
	paid = reward_paid
	step = saved_step if saved_step is int and saved_step >= -1 and saved_step <= CACHE.size() else -1
	refresh()

func interact(game: Node3D, at: Vector3) -> bool:
	var target := sign.position - Vector3.UP * 1.85
	var at_counter: bool = at_desk_stage() and at.distance_squared_to(COUNTER) <= 0.64 and game._street_visible(at, COUNTER)
	if not at_counter and (at.distance_squared_to(target) > 6.25 or not game._street_visible(at, target)):
		return false
	if step < 0:
		step = 0
		game.message("LOST AND FOUND — Three owners came forward. None wants to be named.", 4.0)
	elif step < CACHE.size():
		game.message(ITEMS[step], 4.0)
		step += 1
	else:
		step = -1
		if not paid:
			paid = true
			game.score += 800
			game.wallet.award("Lost property",176,"lost_found-800")
			game.sound.cue(true)
			game.message("RETURNED +800 — These items are somebody else's problem again.", 4.0)
		else:
			game.message("RETURNED — The fog machine has asked for a permanent address.", 4.0)
	refresh()
	game._save_side_progress()
	return true

