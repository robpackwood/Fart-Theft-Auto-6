extends Node3D

const TILE := Vector2i(1, 0)
const DESK := Vector3(34.5, 0, 6.6)
const STATIONS := [Vector3(31.2, 0, 10.6), Vector3(37.8, 0, 10.6), Vector3(34.5, 0, 16.6)]
const EXHIBITS := ["Airtight Alibi", "The Silent Era", "The Original Whoopee"]
const QUIPS := [
	"Dr. Kim bottled a fart at the mayor’s inauguration. We’ve had three offers for the jar. All from the mayor.",
	"The mayor blames this horn for the PFFFFFT. Blow as hard as you like. Somebody stuffed a sock in it.",
	"Then he blamed the whoopee cushion. Trouble is, the mayor was standing up."
]
const DISPLAY_NOTES := ["OPEN BY COURT ORDER", "SILENT SINCE 1963", "EXHIBIT C"]

var city: Node3D
var game: Node3D
var placard: Label3D
var exhibit_index := -1
var cooldown := 0.0
var completed := false
var artifacts: Array[MeshInstance3D] = []
var exhibit_lamps: Array[MeshInstance3D] = []
var exhibit_lamp_finishes: Array[Material] = []
var demonstrations: Dictionary = {}
const LOAN_STOPS := [Vector3(27.15, 0, -17), Vector3(50.15, 0, 29), Vector3(73.15, 0, 3.15)]
const LOAN_DESK := DESK + Vector3(2.6, 0, 0)
const LOAN_NOTES := [
	"LOAN 1    Keep the mayor away from the lid. That’s our only copy of the fart.",
	"LOAN 2    Keep the horn in a soundproof box. That sock could pop out at any moment.",
	"LOAN 3    The cushion needs its own seat. The last senator to sit on it got a standing ovation.\nReturn to the loan desk."
]
const LOAN_FORM_TAGS := ["KEEP SEALED", "SOUNDPROOF BOX", "RESERVED SEAT"]
const QUIZ_QUESTIONS := [
	"Which exhibit travels in a soundproof box, just in case?",
	"Which exhibit has a lid the mayor would love to get his hands on?",
	"Which exhibit needs a seat of its own?",
]
const QUIZ_ANSWERS := [1, 0, 2]
var loan_index := -1
var loan_complete := false
var quiz_step := -1
var loan_marker: Label3D
var loan_flags: Array[Label3D] = []
var loan_forms: Array[Node3D] = []
var loan_lamps: Array[MeshInstance3D] = []
var quiz_desk: Node3D
var quiz_desk_copy: Label3D
var quiz_certificate: Node3D

func build() -> void:
	var roof := Color("524745")
	var brick := Color("87694f")
	var brick_finish: Material = city.masonry_material(brick, false)
	var brass := Color("a78044")
	var stone := Color("938b7e")
	var plinth: Material = city.masonry_material(stone, true)
	var plaque_color := Color("3c403e")
	var plaque_finish: Material = city._street_enamel(plaque_color, 0.38, 0.48)
	exhibit_lamp_finishes.assign([
		city.material(Color("66583e")),
		city.material(Color("ffcb71"), true),
		city.material(Color("8dd5b4"), true),
	])
	city.block(self, Vector3(0, 0.12, 0), Vector3(13.8, 0.19, 13.8), stone).material_override = city.park_paving
	for x in range(-6, 7):
		city.block(self, Vector3(x, 0.22, 0), Vector3(0.025, 0.01, 13.6), roof, false)
	for z in range(-6, 7):
		city.block(self, Vector3(0, 0.223, z), Vector3(13.6, 0.01, 0.025), roof, false)
	for x: float in [-5.5, 5.5]:
		solid(Vector3(x, 1.76, -0.25), Vector3(0.49, 3.1, 0.45), brick).material_override = brick_finish
		solid(Vector3(x, 1.76, 4.75), Vector3(0.49, 3.1, 0.45), brick).material_override = brick_finish
		city.block(self, Vector3(x, 3.2, 2.25), Vector3(0.8, 0.24, 5.8), roof)
	solid(Vector3(0, 1.28, 5.9), Vector3(10.9, 2.14, 0.52), brick).material_override = brick_finish
	for i in EXHIBITS.size():
		var center: Vector3 = [Vector3(-3.3, 0, 1.0), Vector3(3.3, 0, 1.0), Vector3(1.65, 0, 3.65)][i]
		solid(center + Vector3.UP * 0.60, Vector3(1.16, 0.74, 1.14), stone).material_override = plinth
		city._prop_shadow(self, center + Vector3.UP * 0.224, Vector2(1.45, 1.41))
		city.block(self, center + Vector3.UP * 1.03, Vector3(1.25, 0.13, 1.22), brass).material_override = city._street_enamel(brass)
		var front := -1.0 if i < 2 else 1.0
		var plaque_at := center + Vector3(0, 0.66, front * 0.581)
		city.block(self, plaque_at, Vector3(0.94, 0.23, 0.032), plaque_color).material_override = plaque_finish
		var copy := "%02d  %s\n%s" % [i + 1, EXHIBITS[i].to_upper(), DISPLAY_NOTES[i]]
		var caption: Label3D = city._sign(self, copy, plaque_at + Vector3.BACK * front * 0.018, 24, Color("f7dfa8"))
		caption.pixel_size = 0.00265
		caption.outline_size = 1
		if i < 2:
			caption.rotation.y = PI
		var lamp: MeshInstance3D = city.block(self, plaque_at + Vector3(0, 0.15, front * 0.017), Vector3(0.16, 0.028, 0.018), brass, false)
		lamp.material_override = exhibit_lamp_finishes[0]
		lamp.set_meta("dynamic_material", true)
		exhibit_lamps.append(lamp)
		_build_artifact(i, center + Vector3.UP * 1.10, brass)
	city.block(self, Vector3(0, 3.35, 5.0), Vector3(11.8, 0.21, 1.5), roof)
	var entrance: Label3D = city._sign(self, "GAS CITY MUSEUM OF BAD SCIENCE", Vector3(0, 3.09, 4.2), 34, Color("f3d5a0"))
	entrance.rotation.y = PI
	city.lettering.mount(entrance, 133.0)
	placard = Label3D.new()
	placard.position = to_local(DESK) + Vector3.UP * 1.65
	placard.text = "MUSEUM TOUR  [G]"
	placard.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	placard.font_size = 36
	placard.pixel_size = 0.007
	placard.modulate = Color("ffc777")
	placard.visibility_range_end = 23.0
	add_child(placard)
	loan_marker = placard.duplicate() as Label3D
	loan_marker.modulate = Color("c8ed9d")
	add_child(loan_marker)
	_build_quiz_desk()
	refresh_loan()

func _build_quiz_desk() -> void:
	quiz_desk = Node3D.new()
	quiz_desk.name = "CuratorCheckIn"
	quiz_desk.position = to_local(LOAN_DESK + Vector3.BACK * 1.12)
	add_child(quiz_desk)
	var teal := Color("465e5c")
	var finish: Material = city._street_enamel(teal, 0.55, 0.52)
	var wood := Color("87684d")
	var timber: Material = city.timber(wood)
	city.obstacle(quiz_desk, Vector3.ZERO, Vector2(0.85, 0.50))
	city.register_camera_prop(quiz_desk, Vector3.UP * 0.70, Vector3(0.88, 0.99, 0.54))
	city._prop_shadow(quiz_desk, Vector3.UP * 0.224, Vector2(0.99, 0.63))
	city.block(quiz_desk, Vector3.UP * 0.28, Vector3(0.85, 0.11, 0.50), teal).material_override = finish
	city.block(quiz_desk, Vector3.UP * 0.63, Vector3(0.63, 0.68, 0.43), wood).material_override = timber
	city.block(quiz_desk, Vector3.UP * 1.02, Vector3(0.88, 0.11, 0.54), teal).material_override = finish
	city.block(quiz_desk, Vector3(0, 0.73, -0.217), Vector3(0.61, 0.23, 0.019), teal).material_override = finish
	quiz_desk_copy = city._sign(quiz_desk, "", Vector3(0, 0.73, -0.231), 25, Color("f2d9a5"))
	quiz_desk_copy.rotation.y = PI
	quiz_desk_copy.pixel_size = 0.0021
	quiz_desk_copy.outline_size = 0
	quiz_certificate = Node3D.new()
	quiz_certificate.name = "PeerReviewedCertificate"
	quiz_certificate.position = Vector3(0, 1.20, -0.080)
	quiz_desk.add_child(quiz_certificate)
	var brass := Color("aa905d")
	city.block(quiz_certificate, Vector3.ZERO, Vector3(0.51, 0.25, 0.065), brass).material_override = city._street_enamel(brass, 0.41, 0.62)
	city.block(quiz_certificate, Vector3.FORWARD * 0.035, Vector3(0.455, 0.20, 0.008), Color("dfca9b"), false).material_override = city.newsprint
	var certificate: Label3D = city._sign(quiz_certificate, "PEER REVIEWED\nBY THE CUSHION", Vector3.FORWARD * 0.042, 25, Color("602a34"))
	certificate.rotation.y = PI
	certificate.pixel_size = 0.0017
	certificate.outline_size = 0

func build_loan_stands() -> void:
	var green := Color("426554")
	var enamel: Material = city._street_enamel(green, 0.48, 0.42)
	var dark := Color("24312b")
	var brass := Color("a99560")
	var brass_finish: Material = city._street_enamel(brass, 0.54, 0.65)
	for i in LOAN_STOPS.size():
		var at := to_local(LOAN_STOPS[i] + Vector3.RIGHT * 1.1)
		city.obstacle(self, at, Vector2(0.46, 0.46))
		city.register_camera_prop(self, at + Vector3.UP * 0.97, Vector3(0.47, 0.49, 0.63))
		city._prop_shadow(self, at + Vector3.UP * 0.161, Vector2(0.64, 0.66))
		city.block(self, at + Vector3.UP * 0.25, Vector3(0.46, 0.18, 0.46), Color("736c60")).material_override = city.park_paving
		city.block(self, at + Vector3.UP * 0.64, Vector3(0.20, 0.70, 0.26), green).material_override = enamel
		city.block(self, at + Vector3.UP * 1.01, Vector3(0.41, 0.28, 0.62), green).material_override = enamel
		city.block(self, at + Vector3(-0.211, 1.05, 0), Vector3(0.018, 0.036, 0.39), dark)
		city.block(self, at + Vector3(-0.212, 0.907, 0), Vector3(0.018, 0.055, 0.52), dark)
		for side: float in [-1.0, 1.0]:
			city.block(self, at + Vector3(-0.224, 0.96, side * 0.265), Vector3(0.016, 0.025, 0.029), brass, false).material_override = brass_finish
		var form := Node3D.new()
		form.position = at + Vector3(-0.055, 1.157, 0)
		add_child(form)
		city.block(form, Vector3.ZERO, Vector3(0.26, 0.012, 0.46), Color("e1cc9d"), false).material_override = city.newsprint
		city.block(form, Vector3(0.107, 0.012, 0), Vector3(0.038, 0.025, 0.18), brass).material_override = brass_finish
		var tag: Label3D = city._sign(form, LOAN_FORM_TAGS[i], Vector3(0, 0.008, 0), 23, Color("302b25"))
		tag.rotation = Vector3(-PI * 0.5, -PI * 0.5, 0)
		tag.pixel_size = 0.00115
		tag.outline_size = 0
		loan_forms.append(form)
		var lamp: MeshInstance3D = city.block(self, at + Vector3(-0.224, 1.10, 0.24), Vector3(0.024, 0.034, 0.047), brass, false)
		loan_lamps.append(lamp)
		var flag: Label3D = city._sign(self, "FORM %02d" % (i + 1), at + Vector3(-0.22, 0.96, 0), 20, Color("f6e0ad"))
		flag.rotation.y = -PI / 2.0
		flag.pixel_size = 0.0032
		flag.outline_size = 0
		loan_flags.append(flag)
	refresh_loan()

func loan_target() -> Vector3:
	if loan_index >= 0 and loan_index < LOAN_STOPS.size():
		return LOAN_STOPS[loan_index]
	return LOAN_DESK

func loan_status() -> String:
	if loan_complete:
		return "Filed"
	if loan_index == LOAN_STOPS.size():
		return "Return to museum"
	return "%d/%d forms" % [maxi(loan_index, 0), LOAN_STOPS.size()]

func restore_loan(filed: bool, saved_index: Variant, saved_quiz: Variant = -1) -> void:
	loan_complete = completed and filed
	loan_index = -1
	if loan_complete:
		loan_index = LOAN_STOPS.size() + 1
	elif completed and saved_index is int:
		loan_index = clampi(saved_index, -1, LOAN_STOPS.size())
	quiz_step = clampi(saved_quiz, -1, QUIZ_QUESTIONS.size()) if loan_complete and saved_quiz is int else -1
	refresh_loan()
	game.destination_map.sync_museum_loan()

func refresh_loan() -> void:
	var passed := quiz_step == QUIZ_QUESTIONS.size()
	quiz_certificate.visible = passed
	if passed:
		quiz_desk_copy.text = "QUIZ PASSED"
	elif quiz_step >= 0:
		quiz_desk_copy.text = "CURATOR'S QUIZ\nCLUE %d / %d" % [quiz_step + 1, QUIZ_QUESTIONS.size()]
	elif loan_complete:
		quiz_desk_copy.text = "CURATOR'S QUIZ\nCHECK IN [G]"
	else:
		quiz_desk_copy.text = "LOAN DESK\nNO MAYORS"
	for i in loan_flags.size():
		var filed := loan_complete or loan_index > i
		var active := completed and loan_index == i
		loan_flags[i].text = "FILED" if filed else "FORM %02d" % (i + 1)
		loan_forms[i].visible = not filed
		loan_lamps[i].material_override = exhibit_lamp_finishes[2 if filed else (1 if active else 0)]
	loan_marker.visible = completed and quiz_step < QUIZ_QUESTIONS.size()
	loan_marker.global_position = loan_target() + Vector3.UP * 1.55
	if loan_complete:
		loan_marker.text = "CURATOR'S QUIZ [G]" if quiz_step < 0 else "REPEAT CLUE [G]"
	elif loan_index < 0:
		loan_marker.text = "MUSEUM LOAN FORMS [G]"
	elif loan_index < LOAN_STOPS.size():
		loan_marker.text = "LOAN FORM %d / %d [G]" % [loan_index + 1, LOAN_STOPS.size()]
	else:
		loan_marker.text = "FILE LOAN FORMS [G]"

func collect_loan(at: Vector3) -> bool:
	if loan_complete:
		return _interact_quiz(at)
	if not completed or exhibit_index >= 0:
		return false
	var target := loan_target()
	if at.distance_squared_to(target) > 2.25 or not game._street_visible(at, target):
		return false
	if loan_index < 0:
		game.message("MUSEUM LOANS    Collect three insurance forms and bring them back here.\nThe mayor’s asked to borrow the evidence.", 5.0)
	elif loan_index < LOAN_STOPS.size():
		game.message(LOAN_NOTES[loan_index], 4.5)
	else:
		loan_complete = true
		game.score += 850
		game.wallet.award("Museum",187,"museum-850")
		game.sound.cue(true)
		game.message("LOANS APPROVED  +850    He’s sent a shredder to pick them up.\nPress G here for the curator’s quiz.", 5.5)
	loan_index += 1
	refresh_loan()
	game.destination_map.sync_museum_loan()
	game._save_side_progress()
	return true

func _interact_quiz(at: Vector3) -> bool:
	if quiz_step >= QUIZ_QUESTIONS.size() or exhibit_index >= 0:
		return false
	var desk := loan_target()
	if at.distance_squared_to(desk) <= 1.25 and game._street_visible(at, desk, 0.15):
		if quiz_step < 0:
			quiz_step = 0
			refresh_loan()
			game._save_side_progress()
		_show_quiz_clue("Answer by pressing G at an exhibit.")
		return true
	if quiz_step < 0:
		return false
	for index in STATIONS.size():
		if at.distance_squared_to(STATIONS[index]) > 1.96 or not game._street_visible(at, STATIONS[index], 0.15):
			continue
		if index != QUIZ_ANSWERS[quiz_step]:
			_show_quiz_clue("Dr. Kim rejected your guess. Try another exhibit [G].")
			return true
		_demonstrate(index)
		quiz_step += 1
		if quiz_step == QUIZ_QUESTIONS.size():
			game.score += 650
			game.wallet.award("Museum",143,"museum-650")
			game.sound.cue(true)
			game.message("CURATOR’S QUIZ PASSED  +650\nYour work was peer-reviewed by the cushion. Two toots up!\nCUSHION APPROVED sticker unlocked [B]", 6.0)
			game.radio.queue_bulletin("DR. KIM   The mayor has a third explanation. He says it was the dog. Sir, that dog’s been dead six months.")
		else:
			_show_quiz_clue("Correct. Find the next exhibit [G].")
		refresh_loan()
		game._save_side_progress()
		return true
	return false

func _show_quiz_clue(note: String) -> void:
	game.message("CURATOR'S QUIZ · %d/%d\n%s\n%s" % [quiz_step + 1, QUIZ_QUESTIONS.size(), QUIZ_QUESTIONS[quiz_step], note], 7.0)

func _build_artifact(index: int, at: Vector3, brass: Color) -> void:
	var artifact := MeshInstance3D.new()
	artifact.name = ["AlibiJar", "SilentHorn", "WhoopeeCushion"][index]
	add_child(artifact)
	var metal: Material = city._street_enamel(brass, 0.38, 0.72)
	match index:
		0:
			var jar := CylinderMesh.new()
			jar.top_radius = 0.24
			jar.bottom_radius = 0.26
			jar.height = 0.46
			artifact.mesh = jar
			artifact.position = at + Vector3.UP * 0.23
			var glass := StandardMaterial3D.new()
			glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			glass.albedo_color = Color("8bc1b496")
			glass.roughness = 0.18
			artifact.material_override = glass
			var lid := CylinderMesh.new()
			lid.top_radius = 0.247
			lid.bottom_radius = 0.253
			lid.height = 0.062
			lid.radial_segments = 32
			_artifact_piece(artifact, lid, metal, Vector3.UP * 0.253)
			var label_at := Vector3(0, -0.013, -0.256)
			city.block(artifact, label_at, Vector3(0.26, 0.115, 0.012), Color("dbc49a"), false).material_override = city.newsprint
			var seal: Label3D = city._sign(artifact, "ALIBI 06\nDO NOT SHAKE", label_at + Vector3.FORWARD * 0.009, 22, Color("302321"))
			seal.rotation.y = PI
			seal.pixel_size = 0.00125
			seal.outline_size = 0
		1:
			var horn := CylinderMesh.new()
			horn.top_radius = 0.35
			horn.bottom_radius = 0.09
			horn.height = 0.65
			horn.cap_top = false
			artifact.mesh = horn
			artifact.position = at + Vector3.UP * 0.36
			artifact.rotation.z = -0.65
			artifact.material_override = metal
			var rim := TorusMesh.new()
			rim.inner_radius = 0.319
			rim.outer_radius = 0.358
			_artifact_piece(artifact, rim, metal, Vector3.UP * 0.323)
			var recess := CylinderMesh.new()
			recess.top_radius = 0.29
			recess.bottom_radius = 0.06
			recess.height = 0.47
			var dark := Color("473824")
			_artifact_piece(artifact, recess, city._street_enamel(dark, 0.36, 0.45), Vector3.DOWN * 0.023)
		2:
			var cushion := SphereMesh.new()
			cushion.radius = 0.42
			cushion.height = 0.19
			artifact.mesh = cushion
			artifact.position = at + Vector3.UP * 0.11
			artifact.material_override = city._street_enamel(Color("ad5d63"), 0.28, 0.0)
			var seam := TorusMesh.new()
			seam.inner_radius = 0.394
			seam.outer_radius = 0.425
			var seam_finish: Material = city._street_enamel(Color("783b46"), 0.13, 0.0)
			_artifact_piece(artifact, seam, seam_finish, Vector3.ZERO)
			city.block(artifact, Vector3(0, -0.03, 0.41), Vector3(0.16, 0.07, 0.29), Color("8e4854")).material_override = seam_finish
			var print_mark: Label3D = city._sign(artifact, "POOT!", Vector3.UP * 0.103, 41, Color("f0c2a6"))
			print_mark.rotation = Vector3(-PI * 0.5, 0, 0)
			print_mark.pixel_size = 0.0031
			print_mark.outline_size = 0
	artifacts.append(artifact)

func _artifact_piece(parent: Node3D, mesh: Mesh, finish: Material, at: Vector3) -> void:
	var detail := MeshInstance3D.new()
	detail.mesh = mesh
	detail.material_override = finish
	detail.position = at
	parent.add_child(detail)

func _demonstrate(index: int) -> void:
	var artifact := artifacts[index]
	if demonstrations.has(index):
		demonstrations[index].kill()
	artifact.scale = Vector3.ONE
	var motion := create_tween()
	demonstrations[index] = motion
	match index:
		0:
			artifact.rotation.y = 0.0
			motion.tween_property(artifact, "rotation:y", TAU, 0.65).set_trans(Tween.TRANS_SINE)
			game.sound.cue(true)
		1:
			artifact.rotation.z = -0.65
			motion.tween_property(artifact, "rotation:z", -0.92, 0.18)
			motion.tween_property(artifact, "rotation:z", -0.65, 0.32).set_trans(Tween.TRANS_BOUNCE)
		2:
			motion.tween_property(artifact, "scale", Vector3(1.11, 0.34, 1.11), 0.09)
			motion.tween_property(artifact, "scale", Vector3.ONE, 0.49).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			game.sound.cue(false)

func solid(at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	city.obstacle(self, at, Vector2(size.x, size.z))
	city.register_camera_prop(self, at, size)
	return city.block(self, at, size, color)

func _refresh_exhibit_lamps() -> void:
	for i in exhibit_lamps.size():
		var state := 0
		if exhibit_index >= 0:
			state = 1 if exhibit_index == i else (2 if exhibit_index > i else 0)
		exhibit_lamps[i].material_override = exhibit_lamp_finishes[state]

func update(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	placard.text = "MUSEUM TOUR  [G]" if exhibit_index < 0 else "%s  [G]" % EXHIBITS[exhibit_index]
	var target: Vector3 = DESK if exhibit_index < 0 else STATIONS[exhibit_index]
	placard.global_position = target + Vector3.UP * 1.65

func visit(at: Vector3) -> bool:
	if quiz_step >= 0 and quiz_step < QUIZ_QUESTIONS.size():
		return false
	if exhibit_index < 0:
		if at.distance_squared_to(DESK) > 9.0:
			return false
		if cooldown > 0.0:
			game.message("Give us a second to reinflate the evidence.", 2.3)
			return true
		exhibit_index = 0
		_refresh_exhibit_lamps()
		game.message("WHO DEALT IT?    A fart mystery in three parts.\nInspect each exhibit [G]. Listen carefully.", 4.0)
		return true
	if at.distance_squared_to(STATIONS[exhibit_index]) > 6.25:
		return false
	var joke: String = QUIPS[exhibit_index]
	_demonstrate(exhibit_index)
	exhibit_index += 1
	if exhibit_index == STATIONS.size():
		exhibit_index = -1
		cooldown = 8.0
		var reward := ""
		if not completed:
			game.score += 900
			game.wallet.award("Museum",198,"museum-900")
			reward = "  +900"
			completed = true
			refresh_loan()
		game.message(joke + "\nTOUR COMPLETE" + reward, 5.5)
	else:
		game.message(joke, 5.5)
	_refresh_exhibit_lamps()
	return true

