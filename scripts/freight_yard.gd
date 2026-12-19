extends Node3D

const TILE := Vector2i(-4, -2)
const ROAD := Vector3(-80.5, 0, -34.5)
const WIND_POLE := Vector3(-5.75, 0, 4.9)
const AUDIT_DESK := Vector3(-2.55, 0, 2.15)
const SCANS := [Vector3(-82.5, 0, -34.9), Vector3(-80.5, 0, -36.8), Vector3(-78.5, 0, -32.2)]
const MANIFESTS := ["A: Twelve sealed drums of normal air. Verified by weight.", "B: A crate of spare echoes. Invoice notes: do not open twice.", "C: Nothing to declare. Contents: forty-seven things to declare."]
const CONTAINER_LABELS := ["AIR FREIGHT", "PLEASE STACK\nSIDEWAYS", "NOTHING TO\nDECLARE"]
const RECHECK_MANIFESTS := ["A: One shipment of air. The packing list is two pages longer than the cargo.", "B: Keep upright. Turning this crate sideways voids its warranty and the laws of gravity.", "C: Empty. Customs asked us to declare how empty, but ran out of forms."]
const SILENCE_MANIFESTS := [
	"A: Declared silent. Tested at %d dB with the doors shut. Listed cause: bubble wrap marked DO NOT POP.",
	"B: Declared audible. Tested at %d dB. Listed cause: the packing tape is telling everyone it's under pressure.",
	"C: Declared silent. Tested at %d dB. The inspector wrote 'no comment' and meant it."
]
const SOUND_LEVELS := [86, 44, 0]
const AUDIT_SUMMARIES := [
	["12 drums of air", "Spare echoes", "47 things to declare"],
	["One shipment of air", "Keep upright", "Empty"]
]
var scanned: Dictionary = {}
var finished := false
var rechecking := false
var recheck_complete := false
var certificate_stamped := false
var silence_audit := 0
var desk_stamp: Node3D
var stamp_motion: Tween
var certificate_label: Label3D
var inspection: Label3D
var scan_labels: Array[Label3D] = []
var scan_stencils: Array[Label3D] = []
var scan_lamps: Array[MeshInstance3D] = []
var scan_lamp_materials: Array[Material] = []
var sound_displays: Array[Label3D] = []
var palette: Dictionary = {}
var wind_sock: Node3D
var pavement: MeshInstance3D
var inspection_stamps: Array[Label3D] = []
var loading_lights: Array[SpotLight3D] = []
var fan_audio: AudioStreamPlayer3D
var fan_rotor: Node3D
var rotor_speed := 14.0
var inspection_ribbon: Node3D
var fan_service := 0
var fan_tag: Label3D
var switch_lamp: MeshInstance3D
var switch_lamp_materials: Array[Material] = []
var replacement_filter: Node3D

func build(city: Node3D) -> void:
	pavement = city.block(self, Vector3(0, 0.16, 0), Vector3(13.8, 0.05, 13.8), Color("5b5b54"))
	pavement.material_override = city.lot_asphalt
	var yellow := Color("d5a757")
	for z in range(-6, 7, 2):
		for x: float in [-1.82, 1.82]:
			city._road_paint(self, Vector3(x, 0.191, z), Vector3(0.12, 0.015, 1.2), yellow)
	for x: float in [-1.42, 1.42]:
		for z: float in [-5.85, 5.85]:
			var stripe: MeshInstance3D = city._road_paint(self, Vector3(x, 0.191, z), Vector3(0.94, 0.015, 0.11), yellow)
			stripe.rotation.y = 0.42 * signf(x * z)
	_box(city, Vector3(-4.25, 1.22, -1.8), Color("92604b"), "A", CONTAINER_LABELS[0])
	_box(city, Vector3(-4.25, 3.52, -1.8), Color("557876"), "B", CONTAINER_LABELS[1])
	_box(city, Vector3(4.25, 1.22, 1.8), Color("685d73"), "C", CONTAINER_LABELS[2])
	_add_stamp(city, Vector3(4.25, 1.13, 4.025), "DECLARATION\nAMENDED")
	_add_stamp(city, Vector3(-4.25, 3.43, 0.425), "KEEP\nUPRIGHT")
	var company_panel := Vector3(-2.878, 3.53, -1.28)
	var company_paint := Color("273c38")
	city.block(self, company_panel, Vector3(0.031, 0.48, 2.42), company_paint).material_override = city._street_enamel(company_paint)
	var company: Label3D = city._sign(self, "SUSPICIOUS FREIGHT", company_panel + Vector3.RIGHT * 0.019, 38, Color("f5deb8"))
	company.rotation.y = PI * 0.5
	company.pixel_size = 0.0048
	company.outline_size = 1
	city.lettering.mount(company, 84.0)
	_build_wind_sock(city)
	_build_audit_desk(city)
	fan_audio = AudioStreamPlayer3D.new()
	fan_audio.position = Vector3(-4.25, 4.70, -1.8)
	fan_audio.volume_db = -22.0
	fan_audio.unit_size = 5.0
	fan_audio.max_distance = 19.0
	add_child(fan_audio)
	_build_fan(city)
	_add_loading_light(city, Vector3(-4.25, 4.10, 0.44), Vector3(-1.0, 0.0, -1.0))
	_add_loading_light(city, Vector3(4.25, 2.45, 3.98), Vector3(2.1, 0.0, 2.1))

	inspection = Label3D.new()
	inspection.text = "FREIGHT AUDIT [G]"
	inspection.position = Vector3.UP * 1.85
	inspection.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	inspection.font_size = 35
	inspection.pixel_size = 0.006
	inspection.outline_size = 8
	inspection.modulate = Color("f0bc77")
	inspection.visibility_range_end = 24.0
	add_child(inspection)
	scan_lamp_materials.assign([
		city.material(Color("393e3e")),
		city.material(Color("eeb76a"), true),
		city.material(Color("86d5a5"), true),
	])
	for index in SCANS.size():
		var offset: Vector3 = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT][index]
		var pad := to_local(SCANS[index])
		_build_scan_pad(city, pad, index)
		var stand := pad + offset * 0.85
		_build_scan_stand(city, stand, -offset, index)
		var marker := Label3D.new()
		marker.position = stand + Vector3.UP * 1.12
		marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		marker.font_size = 28
		marker.pixel_size = 0.006
		marker.modulate = Color("f0bc77")
		marker.visibility_range_end = 16.0
		add_child(marker)
		scan_labels.append(marker)
	refresh_markers()

func _build_scan_pad(city: Node3D, at: Vector3, index: int) -> void:
	var paint := Color("d7ad63")
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			city._road_paint(self, at + Vector3(x * 0.39, 0.19, z * 0.49), Vector3(0.26, 0.012, 0.045), paint)
			city._road_paint(self, at + Vector3(x * 0.50, 0.19, z * 0.36), Vector3(0.045, 0.012, 0.24), paint)
	var stencil: Label3D = city._sign(self, String.chr(65 + index), at + Vector3.UP * 0.209, 32, paint)
	stencil.rotation.x = -PI / 2.0
	stencil.pixel_size = 0.006
	stencil.outline_size = 0
	stencil.visibility_range_end = 16.0
	scan_stencils.append(stencil)

func _build_scan_stand(city: Node3D, at: Vector3, reader_direction: Vector3, index: int) -> void:
	var stand := Node3D.new()
	stand.position = at
	stand.rotation.y = atan2(reader_direction.x, reader_direction.z)
	add_child(stand)
	city.obstacle(stand, Vector3.ZERO, Vector2(0.35, 0.34))
	city.register_camera_prop(stand, Vector3.UP * 0.53, Vector3(0.35, 0.71, 0.34))
	city._prop_shadow(stand, Vector3.UP * 0.189, Vector2(0.48, 0.46))
	var steel := Color("626969")
	var enamel: Material = city._street_enamel(steel, 0.68, 0.55)
	city.block(stand, Vector3.UP * 0.24, Vector3(0.35, 0.12, 0.34), steel).material_override = enamel
	city.block(stand, Vector3.UP * 0.52, Vector3(0.11, 0.57, 0.11), steel).material_override = enamel
	var tray := Node3D.new()
	tray.position.y = 0.83
	tray.rotation.x = 0.23
	stand.add_child(tray)
	city.block(tray, Vector3.ZERO, Vector3(0.35, 0.07, 0.28), steel).material_override = enamel
	city.block(tray, Vector3(0, 0.044, 0.069), Vector3(0.25, 0.012, 0.115), Color("dfcc9d")).material_override = city.newsprint
	var bezel := Color("243434")
	city.block(tray, Vector3(0, 0.048, -0.062), Vector3(0.27, 0.022, 0.111), bezel).material_override = city._street_enamel(bezel, 0.26)
	var lamp: MeshInstance3D = city.block(tray, Vector3(0.132, 0.059, 0.036), Vector3(0.025, 0.013, 0.032), bezel, false)
	lamp.set_meta("dynamic_material", true)
	scan_lamps.append(lamp)
	var display: Label3D = city._sign(tray, "", Vector3(0, 0.061, -0.062), 39, Color("c2f6c2"))
	display.rotation.x = -PI / 2.0
	display.pixel_size = 0.0015
	display.outline_size = 0
	display.shaded = false
	sound_displays.append(display)
	var legend: Label3D = city._sign(stand, String.chr(65 + index), Vector3(0, 0.71, 0.061), 34, Color("f0bc77"))
	legend.pixel_size = 0.004

func _build_audit_desk(city: Node3D) -> void:
	var steel := Color("596865")
	var timber := Color("897053")
	city.obstacle(self, AUDIT_DESK, Vector2(1.38, 0.70))
	city.register_camera_prop(self, AUDIT_DESK + Vector3.UP, Vector3(1.38, 0.10, 0.70))
	city._prop_shadow(self, AUDIT_DESK + Vector3.UP * 0.188, Vector2(1.58, 0.88))
	for side: float in [-1.0, 1.0]:
		var leg := AUDIT_DESK + Vector3(side * 0.58, 0.60, 0)
		city.block(self, leg, Vector3(0.13, 0.82, 0.60), steel).material_override = city._street_enamel(steel)
	city.block(self, AUDIT_DESK + Vector3.UP, Vector3(1.38, 0.10, 0.70), timber).material_override = city.timber(timber)
	city.block(self, AUDIT_DESK + Vector3(-0.32, 1.06, 0.04), Vector3(0.34, 0.016, 0.25), Color("d7c393"), false).material_override = city.newsprint
	var notice: Label3D = city._sign(self, "PAPERWORK MUST REMAIN UPRIGHT\nESPECIALLY UNDER QUESTIONING", AUDIT_DESK + Vector3(0, 0.90, 0.36), 24, Color("efdfbd"))
	notice.pixel_size = 0.003
	certificate_label = city._sign(self, "CERTIFIED UPRIGHT", AUDIT_DESK + Vector3(-0.32, 1.071, 0.04), 25, Color("8d3028"))
	certificate_label.rotation.x = -PI / 2.0
	certificate_label.pixel_size = 0.001
	certificate_label.outline_size = 0
	desk_stamp = Node3D.new()
	desk_stamp.position = AUDIT_DESK + Vector3(0.29, 1.055, 0.02)
	add_child(desk_stamp)
	city.block(desk_stamp, Vector3.UP * 0.025, Vector3(0.22, 0.05, 0.15), steel).material_override = city._street_enamel(steel)
	city.block(desk_stamp, Vector3.UP * 0.10, Vector3(0.10, 0.13, 0.10), timber).material_override = city.timber(timber)
	replacement_filter = Node3D.new()
	add_child(replacement_filter)
	var frame := Color("697173")
	city.block(replacement_filter, Vector3.ZERO, Vector3(0.35, 0.05, 0.25), frame).material_override = city._street_enamel(frame)
	for pleat in 9:
		var ridge := Vector3((pleat - 4) * 0.032, 0.031, 0.0)
		city.block(replacement_filter, ridge, Vector3(0.017, 0.018, 0.21), Color("d5c7a7"), false).material_override = city.newsprint

func _add_loading_light(city: Node3D, at: Vector3, aim: Vector3) -> void:
	var steel := Color("4a4b46")
	city.block(self, at, Vector3(0.45, 0.16, 0.27), steel).material_override = city._street_enamel(steel)
	var lens: MeshInstance3D = city.block(self, at + Vector3.DOWN * 0.09, Vector3(0.37, 0.02, 0.22), Color("b7ab91"), false)
	lens.set_meta("dynamic_material", true)
	city.lamp_lenses.append(lens)
	var lamp := SpotLight3D.new()
	lamp.position = at + Vector3.DOWN * 0.12
	lamp.light_color = Color("ffd199")
	lamp.light_energy = 1.35
	lamp.spot_range = 9.0
	lamp.spot_angle = 43.0
	lamp.visible = city.night
	add_child(lamp)
	lamp.look_at(to_global(aim))
	loading_lights.append(lamp)

func _build_fan(city: Node3D) -> void:
	var steel := Color("697577")
	var housing := fan_audio.position + Vector3.BACK * 0.50
	city.block(self, housing, Vector3(1.25, 0.70, 0.68), steel).material_override = city._street_enamel(steel)
	var opening := MeshInstance3D.new()
	var recess := CylinderMesh.new()
	recess.top_radius = 0.30
	recess.bottom_radius = 0.30
	recess.height = 0.024
	opening.mesh = recess
	opening.material_override = city.material(Color("24292a"))
	opening.rotation.x = PI / 2.0
	opening.position = housing + Vector3.BACK * 0.35
	add_child(opening)
	fan_rotor = Node3D.new()
	fan_rotor.position = housing + Vector3.BACK * 0.38
	add_child(fan_rotor)
	for blade in 5:
		var angle := blade * TAU / 5.0
		var offset := Vector3(cos(angle), sin(angle), 0) * 0.13
		var fin: MeshInstance3D = city.block(fan_rotor, offset, Vector3(0.23, 0.064, 0.026), steel, false)
		fin.set_meta("dynamic_material", true)
		fin.rotation.z = angle + 0.20
	for bar in range(-2, 3):
		city.block(self, housing + Vector3(bar * 0.10, 0, 0.42), Vector3(0.017, 0.48, 0.025), steel, false)
	inspection_ribbon = Node3D.new()
	inspection_ribbon.position = housing + Vector3(0.19, -0.12, 0.44)
	add_child(inspection_ribbon)
	var ribbon_color := Color("d5a657")
	for band in 4:
		var tint := ribbon_color if band % 2 == 0 else Color("604335")
		var strip: MeshInstance3D = city.block(inspection_ribbon, Vector3.BACK * (0.07 + band * 0.14), Vector3(0.12, 0.017, 0.141), tint, false)
		strip.material_override = city._canvas(tint)
		strip.set_meta("dynamic_material", true)

func _build_wind_sock(city: Node3D) -> void:
	var steel := Color("565e60")
	city.obstacle(self, WIND_POLE, Vector2(0.42, 0.42))
	city.register_camera_prop(self, WIND_POLE + Vector3.UP * 1.88, Vector3(0.15, 3.43, 0.15))
	city.block(self, WIND_POLE + Vector3.UP * 0.24, Vector3(0.42, 0.19, 0.42), steel)
	city.block(self, WIND_POLE + Vector3.UP * 1.88, Vector3(0.11, 3.43, 0.11), steel).material_override = city._street_enamel(steel)
	var placard: Label3D = city._sign(self, "OFFICIAL BREEZE\nDO NOT INHALE", WIND_POLE + Vector3(0, 1.32, 0.10), 25, Color("ead3a2"))
	placard.pixel_size = 0.0032
	var tag := WIND_POLE + Vector3(0, 0.99, 0.07)
	city.block(self, tag, Vector3(0.31, 0.22, 0.028), Color("bc9b67"), false).material_override = city.newsprint
	var maintenance: Label3D = city._sign(self, "FAN SERVICE\nRECORD [G]", tag + Vector3.BACK * 0.016, 24, Color("3a3228"))
	maintenance.pixel_size = 0.0021
	maintenance.outline_size = 0
	fan_tag = maintenance
	var panel := WIND_POLE + Vector3(0, 1.61, 0.08)
	city.block(self, panel, Vector3(0.29, 0.22, 0.13), steel).material_override = city._street_enamel(steel)
	city.block(self, panel + Vector3(-0.063, 0, 0.076), Vector3(0.055, 0.10, 0.031), Color("383e3e"))
	switch_lamp = city.block(self, panel + Vector3(0.068, 0.028, 0.075), Vector3(0.052, 0.042, 0.026), Color("82d69c"), false)
	switch_lamp.set_meta("dynamic_material", true)
	for tint: Color in [Color("82d69c"), Color("f07260"), Color("f5b456")]:
		switch_lamp_materials.append(city.material(tint, true))
	wind_sock = city.build_windsock(self, WIND_POLE + Vector3.UP * 3.54, 1.0)

func update_wind(city: Node3D, wind: Vector3, time: float, delta: float) -> void:
	var target_speed := 0.0 if fan_service == 1 or fan_service == 2 else 14.0
	rotor_speed = move_toward(rotor_speed, target_speed, delta * 22.0)
	fan_rotor.rotation.z = fposmod(fan_rotor.rotation.z + rotor_speed * delta, TAU)
	var airflow := rotor_speed / 14.0
	inspection_ribbon.rotation.x = lerpf(PI / 2.0, 0.13 + sin(time * 14.0) * 0.10, airflow)
	inspection_ribbon.rotation.y = sin(time * 10.0) * 0.09 * airflow
	city.pose_windsock(wind_sock, wind, time)

func listen_to_fan(at: Vector3, suspended: bool) -> void:
	if suspended or rotor_speed <= 0.05 or fan_audio.global_position.distance_squared_to(at) >= 19.0 * 19.0:
		fan_audio.stop()
		return
	var fraction := clampf(rotor_speed / 14.0, 0.0, 1.0)
	fan_audio.pitch_scale = lerpf(0.48, 1.0, fraction)
	fan_audio.volume_db = lerpf(-52.0, -22.0, fraction)
	if fan_audio.stream == null:
		fan_audio.stream = _fan_loop()
	if not fan_audio.playing:
		fan_audio.play()

func _fan_loop() -> AudioStreamWAV:
	const RATE := 16000
	const FRAMES := RATE * 2
	var pcm := PackedByteArray()
	pcm.resize(FRAMES * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 193
	var air := 0.0
	for i in FRAMES:
		var t := float(i) / RATE
		air = lerpf(air, rng.randf_range(-1.0, 1.0), 0.14)
		var envelope := minf(1.0, float(mini(i, FRAMES - 1 - i)) / 140.0)
		var hum := sin(TAU * 58.0 * t) * 0.22 + sin(TAU * 116.0 * t) * 0.075
		var blades := (0.55 + 0.45 * cos(TAU * 17.0 * t)) * air
		pcm.encode_s16(i * 2, roundi((hum + blades * 0.62) * envelope * 22000.0))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	clip.data = pcm
	clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
	clip.loop_end = FRAMES
	return clip

func audit_target() -> Vector3:
	if recheck_complete and not certificate_stamped:
		return certificate_spot()
	if finished and not rechecking and silence_audit != 1:
		return ROAD
	for i in SCANS.size():
		if not scanned.has(i):
			return SCANS[i]
	return ROAD

func certificate_spot() -> Vector3:
	return to_global(AUDIT_DESK + Vector3.BACK * 0.92)

func _press_stamp(game: Node3D) -> void:
	if stamp_motion != null:
		stamp_motion.kill()
	var rest := AUDIT_DESK + Vector3(0.29, 1.055, 0.02)
	var paper := AUDIT_DESK + Vector3(-0.32, 1.065, 0.04)
	stamp_motion = desk_stamp.create_tween()
	stamp_motion.tween_property(desk_stamp, "position", paper + Vector3.UP * 0.20, 0.18)
	stamp_motion.tween_property(desk_stamp, "position", paper, 0.08)
	stamp_motion.tween_callback(game.sound.impact.bind(0.12))
	stamp_motion.tween_property(desk_stamp, "position", rest + Vector3.UP * 0.17, 0.18)
	stamp_motion.tween_property(desk_stamp, "position", rest, 0.09)

func refresh_markers() -> void:
	switch_lamp.material_override = switch_lamp_materials[fan_service % 3]
	fan_tag.text = ["FAN SERVICE\nSTART [G]", "FAN OFF\nGET FILTER", "FILTER READY\nRESTART [G]", "FAN RUNNING\nLOG [G]"][fan_service]
	if fan_service != 2:
		if replacement_filter.get_parent() != self:
			replacement_filter.reparent(self, false)
		replacement_filter.position = AUDIT_DESK + Vector3(0.35, 1.067, -0.10)
		replacement_filter.visible = fan_service == 1
	certificate_label.visible = certificate_stamped
	inspection_stamps[0].visible = finished
	inspection_stamps[1].visible = recheck_complete
	for i in scan_labels.size():
		var letter := String.chr(65 + i)
		var audit_active := not finished or rechecking or silence_audit == 1
		scan_labels[i].visible = audit_active
		scan_stencils[i].modulate = Color("9fcbad") if audit_active and scanned.has(i) else Color("d7ad63")
		var lamp_state := 0
		if audit_active:
			lamp_state = 2 if scanned.has(i) else 1
		scan_lamps[i].material_override = scan_lamp_materials[lamp_state]
		scan_labels[i].text = "%s · READ" % letter if scanned.has(i) else "%s [G]" % letter
		scan_labels[i].modulate = Color("9fcbad") if scanned.has(i) else Color("f0bc77")
		if silence_audit == 0:
			sound_displays[i].text = "OFF"
		elif scanned.has(i):
			sound_displays[i].text = "%d dB" % SOUND_LEVELS[i]
		else:
			sound_displays[i].text = "— dB"
	if certificate_stamped and silence_audit == 0:
		inspection.text = "SILENCE AUDIT [G]"
	elif finished and not rechecking and silence_audit != 1:
		inspection.text = "AUDIT COMPLETE" if recheck_complete else "FOLLOW-UP AUDIT [G]"
	elif scanned.size() == SCANS.size():
		inspection.text = "REVIEW EVIDENCE [G]\nFLAG AT THE MATCHING STAND"
	else:
		inspection.text = "FREIGHT AUDIT [G]"

func _add_stamp(city: Node3D, at: Vector3, words: String) -> void:
	var stamp: Label3D = city._sign(self, words, at, 30, Color("f6b27e"))
	stamp.rotation.z = -0.13
	stamp.pixel_size = 0.005
	stamp.outline_size = 3
	stamp.visibility_range_end = 26.0
	inspection_stamps.append(stamp)

func _box(city: Node3D, center: Vector3, color: Color, number: String, cargo: String) -> void:
	var size := Vector3(2.72, 2.29, 4.25)
	var bounds_center := center + Vector3.BACK * 0.05
	var bounds_size := size + Vector3.BACK * 0.10
	city.register_camera_prop(self, bounds_center, bounds_size)
	if center.y < 2.0:
		city.obstacle(self, bounds_center, Vector2(bounds_size.x, bounds_size.z))
	if not palette.has(color):
		var metal := ShaderMaterial.new()
		metal.shader = preload("res://scripts/container_steel.gdshader")
		metal.set_shader_parameter("paint", color)
		metal.set_shader_parameter("surface_grit", preload("res://assets/asphalt_07_Diffuse.jpg"))
		palette[color] = metal
	city.block(self, center, size, color).material_override = palette[color]
	var frame := Color("a29a86")
	var dark := Color("413d37")
	city.block(self, center + Vector3(0, 0, 2.13), Vector3(0.032, 2.18, 0.018), dark)
	for rail: float in [-1.09, 1.09]:
		city.block(self, center + Vector3(0, rail, 2.148), Vector3(2.68, 0.11, 0.060), dark).material_override = city._street_enamel(dark)
	for side: float in [-1.0, 1.0]:
		city.block(self, center + Vector3(side * 1.29, 0, 2.14), Vector3(0.10, 2.24, 0.10), frame)
		city.block(self, center + Vector3(side * 0.44, 0, 2.17), Vector3(0.049, 1.81, 0.05), frame)
		city.block(self, center + Vector3(side * 0.44, -0.21, 2.18), Vector3(0.28, 0.065, 0.05), frame)
		for hinge: float in [-0.79, 0.76]:
			city.block(self, center + Vector3(side * 1.13, hinge, 2.16), Vector3(0.28, 0.11, 0.065), frame).material_override = city._street_enamel(frame)
		for corner: float in [-1.05, 1.05]:
			city.block(self, center + Vector3(side * 1.26, corner, 2.18), Vector3(0.19, 0.16, 0.059), frame)
			city.block(self, center + Vector3(side * 1.26, corner, 2.212), Vector3(0.084, 0.052, 0.008), dark)
	var cargo_at := center + Vector3(0, 0.52, 2.155)
	var enamel := Color("353a33")
	city.block(self, cargo_at, Vector3(0.77, 0.46, 0.052), enamel).material_override = city._street_enamel(enamel)
	var heading: Label3D = city._sign(self, "CARGO %s" % number, cargo_at + Vector3(0, 0.136, 0.031), 24, Color("ebbf79"))
	heading.pixel_size = 0.0032
	heading.outline_size = 0
	var manifest: Label3D = city._sign(self, cargo, cargo_at + Vector3(0, -0.064, 0.031), 25, Color("f2e2bb"))
	manifest.pixel_size = 0.0039
	manifest.outline_size = 0
	var placard: Label3D = city._sign(self, "MAX GROSS\nASK ACCOUNTING", center + Vector3(0.82, -0.50, 2.17), 18, Color("e5d4ad"))
	placard.pixel_size = 0.0025
	placard.outline_size = 0


func fan_switch_spot() -> Vector3:
	return to_global(WIND_POLE + Vector3.BACK * 0.82)

func fan_service_target() -> Vector3:
	return certificate_spot() if fan_service == 1 else fan_switch_spot()

func sync_carried_filter(player: Node3D) -> void:
	if fan_service == 2 and replacement_filter.get_parent() != player:
		replacement_filter.reparent(player, false)
		replacement_filter.position = Vector3(0, 0.99, -0.36)
		replacement_filter.show()

func interact(game: Node3D, at: Vector3) -> bool:
	var fan_tag_spot := fan_switch_spot()
	if at.distance_squared_to(fan_tag_spot) < 0.49 and game._street_visible(at, fan_tag_spot):
		match fan_service:
			0:
				fan_service = 1
				refresh_markers()
				game._save_side_progress()
				game.message("FAN OFF — Press G beside the audit desk for a replacement filter.", 5.0)
			1:
				game.message("FAN OFF — The replacement filter is at the audit desk.", 4.0)
			2:
				fan_service = 3
				refresh_markers()
				game.score += 400
				game.wallet.award("Freight yard",88,"freight_yard-400")
				game.sound.cue(true)
				game._save_side_progress()
				game.message("FAN BACK ON +400 — Old filter transferred to Human Resources.", 5.0)
			3:
				game.message("FAN SERVICE RECORD\nFilter changed. Old filter requested a transfer to Human Resources.", 5.0)
		return true
	var stamp_spot := certificate_spot()
	if fan_service == 1 and at.distance_squared_to(stamp_spot) < 0.49 and game._street_visible(at, stamp_spot):
		fan_service = 2
		refresh_markers()
		sync_carried_filter(game.player)
		game._save_side_progress()
		game.message("FILTER PICKED UP — Return to the windsock and press G to fit it and restart the fan.", 5.0)
		return true
	if recheck_complete and at.distance_squared_to(stamp_spot) < 0.49 and game._street_visible(at, stamp_spot):
		_press_stamp(game)
		if not certificate_stamped:
			certificate_stamped = true
			refresh_markers()
			game.score += 300
			game.wallet.award("Freight yard",66,"freight_yard-300")
			game.sound.cue(true)
			game._save_side_progress()
			game.message("CERTIFIED UPRIGHT +300 — Freight sticker unlocked. Press B in a car.", 4.5)
		else:
			game.message("CERTIFIED UPRIGHT — Valid until somebody turns the form sideways.", 4.0)
		return true
	if at.distance_squared_to(ROAD) > 28.0:
		return false
	if certificate_stamped and silence_audit == 0 and at.distance_squared_to(ROAD) < 1.0:
		silence_audit = 1
		scanned.clear()
		refresh_markers()
		game._save_side_progress()
		game.message("SILENCE AUDIT — Read the three sound reports and flag the shipment falsely declared silent.", 5.0)
		return true
	if finished and not rechecking and silence_audit != 1:
		if not recheck_complete and at.distance_squared_to(ROAD) < 1.0:
			rechecking = true
			scanned.clear()
			refresh_markers()
			game._save_side_progress()
			game.message("FOLLOW-UP AUDIT — The containers are back. Apparently the paperwork missed you.", 4.0)
			return true
		game.message("AUDIT CLOSED — the paperwork is now the suspicious cargo.", 3.0)
		return true
	var nearest := -1
	var distance := 2.25
	for i in SCANS.size():
		var gap := at.distance_squared_to(SCANS[i])
		if gap < distance and game._street_visible(at, SCANS[i]):
			nearest = i
			distance = gap
	if nearest < 0:
		if at.distance_squared_to(ROAD) < 1.0 and scanned.size() == SCANS.size():
			if silence_audit == 1:
				game.message("SILENCE AUDIT · EVIDENCE\nA  Silent → %d dB\nB  Audible → %d dB\nC  Silent → %d dB" % SOUND_LEVELS, 8.0)
				return true
			var summaries: Array = AUDIT_SUMMARIES[int(rechecking)]
			var report := "FREIGHT AUDIT · EVIDENCE"
			for i in SCANS.size():
				report += "\n%s  %s → %s" % [String.chr(65 + i), CONTAINER_LABELS[i], summaries[i]]
			game.message(report, 9.0)
			return true
		game.message("SILENCE AUDIT — Read all three reports before flagging a shipment." if silence_audit == 1 else "FREIGHT AUDIT — read the three manifests, then flag the one that contradicts its label.", 4.5)
		return true
	if scanned.size() < SCANS.size():
		scanned[nearest] = true
		var evidence := RECHECK_MANIFESTS if rechecking else MANIFESTS
		var report: String = SILENCE_MANIFESTS[nearest] % SOUND_LEVELS[nearest] if silence_audit == 1 else evidence[nearest]
		game.message("CONTAINER %s\n%s" % [CONTAINER_LABELS[nearest].replace("\n", " "), report], 4.5)
		refresh_markers()
		game._save_side_progress()
		return true
	if silence_audit == 1:
		if nearest != 0:
			game.message("FLAG REJECTED — The report agrees with the declaration.", 3.5)
			return true
		silence_audit = 2
		game.score += 1000
		game.wallet.award("Freight yard",220,"freight_yard-1000")
		game.sound.cue(true)
		refresh_markers()
		game._save_side_progress()
		game.message("SILENCE AUDIT COMPLETE +1000 — The bubble wrap has exercised its right to remain silent.", 5.0)
		return true
	if rechecking:
		if nearest != 1:
			game.message("FLAG REJECTED — This label matches the manifest. Even the empty box has an alibi.", 3.5)
			return true
		rechecking = false
		recheck_complete = true
		game.score += 1100
		game.wallet.award("Freight yard",242,"freight_yard-1100")
		game.sound.cue(true)
		refresh_markers()
		game._save_side_progress()
		game.message("FOLLOW-UP COMPLETE +1100 — Press G beside the audit desk to stamp your certificate.", 5.0)
		return true
	if nearest != 2:
		game.message("FLAG REJECTED — the echoes have proper paperwork. They said so twice." if nearest == 1 else "FLAG REJECTED — the air passed its weigh-in.", 3.5)
		return true
	finished = true
	game.score += 900
	game.wallet.award("Freight yard",198,"freight_yard-900")
	game._save_side_progress()
	game.sound.cue(true)
	refresh_markers()
	game.message("AUDIT COMPLETE +900 — Nothing to Declare has amended its statement.", 4.0)
	return true

