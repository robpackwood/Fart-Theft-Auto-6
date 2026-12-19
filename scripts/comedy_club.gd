extends Node3D

const TILE := Vector2i(-2, -1)
const MIC := Vector3(-34.5, 0, -10.3)
const CURB := Vector3(-34.5, 0, -2.5)
# Each beat pairs a setup with its punch line. Weather has an alternate rainy take.
const SET := [
	["I farted on a first date. Blamed her dog.", "She said, “Buster died six months ago.”"],
	["Then a little ghost floated up between us.", "PFFFT!  “Okay, THAT one was me.”"],
	["Buster still visits every time I eat beans.", "He can sit, stay and roll the windows down."],
]
const LATE_SET := [
	["I got trapped in a lift with a ventriloquist.", "Somebody farted. The dummy said, “Pardon me.”"],
	["I said, “Wow! And your lips never moved!”", "He said, “Neither did my hand.”"],
	["We got out on the next floor.", "The little guy stayed in there, waving a newspaper."],
]
const ENCORE := [
	["Mom recorded my first fart. Tiny little poot.", "It’s still her ringtone."],
	["Right in the middle of church…", "PFFFT!  Grandma hissed, “Answer it!”"],
	["Mom held up her phone. “It’s on silent.”", "Grandma whispered, “In that case, excuse me.”"],
]
const MATINEE := [
	["My nephew put a whoopee cushion on Grandma’s chair.", "It burst. No fart. Poor kid cried."],
	["Grandma took one look at his little face.", "BRRRAAAP!  She did it herself. With eye contact."],
	["Now he takes her to school for show and tell.", "She does the show. He tells everyone to get out."],
]
const CITY_SERVICES := [
	["I farted by the duck pond. Sounded just like a quack.", "Six ducklings lined up behind me."],
	["I bent over to tie my shoe.", "PFFFT!  They all turned left."],
	["I ordered duck feed. The delivery guy asked my name.", "Six little voices went, “Mama!”"],
]
const DRIVER_ED := [
	["My instructor said, “Ease off the gas.”", "I held it in for three whole seconds."],
	["She made me pull over at a meter.", "I fed it a quarter. The guy in the next car yelled, “Feed HIM a cork!”"],
	["That cork cost me ninety-nine bucks for a tow.", "BRRRAAP!  Shot it clean through the back tire."],
]
const TRANSIT_SET := [
	["I had two bowls of chili before I caught the 07.", "The bus was late. My fart was right on time."],
	["One little toot and I had a bench to myself.", "PFFFFT.  Make that two benches."],
	["Roy saw me and flipped the sign to DEPOT ONLY.", "That’s the first time I’ve seen a bus hold its breath."],
]
const REFUND_SET := [
	["I bought underwear that filters farts.", "First toot came straight out the neck of my shirt."],
	["I asked for my money back. The clerk said, “Prove it.”", "PFFFT!  Blew my bow tie clean off."],
	["They gave me store credit. I bought a scarf.", "Now I whistle through my sleeves."],
]
const WEATHER_SET := [
	["I farted during the morning forecast.", "My green cloud showed up on the radar.", "PFFFT!  The radar picked up a wet front."],
	["The weatherman sold me an $18 umbrella.", "One good fart and I was two blocks from home.", "My fart blew it inside out. Now I own a birdbath."],
	["How do they predict my next three farts?", "The weather guy’s got a copy of my lunch receipt.", "Same way they predict rain. Badly. Where’s that umbrella?"],
]
const PERMIT_SET := [
	["I needed a permit to play my wind instrument.", "“Where is it?”  “I’m sitting on it.”"],
	["They asked me to play a little jazz.", "PFF. PFF. PFFFFFFFT.  A little toot in B flat."],
	["I split my pants on the high C.", "Turns out a full moon needs a separate permit."],
]
const PERMIT_STAMPS := ["WIND INSTRUMENT", "B FLAT", "PANTS SPLIT\nPERMIT REVOKED"]
const LOST_PROPERTY_SET := [
	["Lost Property called. “Sir, we found your fart.”", "“Where?”  “Still in the elevator.”"],
	["“Can you describe your fart, sir?”", "“Low rumble. Hint of garlic. Squeaks at the end.”"],
	["I heard a little squeak in the background.", "“Hurry, sir. It’s getting off on EVERY floor.”"],
]
const LOST_PROPERTY_FILES := ["ELEVATOR FART", "HINT OF GARLIC", "ALL FLOORS"]
const SHOW_TITLES := ["OPENING SET", "LATE SHOW", "ENCORE", "MATINEE", "CITY SERVICES", "DRIVER ED", "MISSED CONNECTIONS", "NO CASH REFUNDS", "SCATTERED PUNCHLINES", "PERMIT TO PUNCH", "CLAIM TICKET"]
const SHOW_JOKES := [SET, LATE_SET, ENCORE, MATINEE, CITY_SERVICES, DRIVER_ED, TRANSIT_SET, REFUND_SET, WEATHER_SET, PERMIT_SET, LOST_PROPERTY_SET]

var city: Node3D
var marquee_bulbs: Array[MeshInstance3D] = []
var marquee_title: Label3D
var show_board: Label3D
var entrance_bill: Label3D
var entrance_controls: Label3D
var bill_light: SpotLight3D
var marker: Label3D
var line := 0
var scored := false
var encore_sets := 0
var transit_set_completed := false
var audience: Array[Node3D] = []
var reaction: Tween
var delivery: Tween
var mic_count := 0
var next_improv := 0.0
var stage_prop: Node3D
var street_review_marker: Label3D
var crowd_caption: Label3D
var applause: AudioStreamPlayer3D
var crowd_clips: Array[AudioStreamWAV] = []
var vocal_clips: Array[AudioStreamWAV] = []

func build() -> void:
	var brick := Color("76564c")
	var wood := Color("534138")
	var velvet := Color("783c4e")
	var metal := Color("37363d")
	_build_entrance(velvet, metal)
	city.block(self, Vector3(0, 0.025, 0), Vector3(14.4, 0.11, 14.4), wood, false).material_override = city.timber(wood)
	for index in 17:
		city.block(self, Vector3((index - 8) * 0.72, 0.086, 0), Vector3(0.024, 0.009, 13.5), metal, false)
	var masonry: Material = city.masonry_material(brick, false)
	add_solid(Vector3(0, 1.4, -5.94), Vector3(12.5, 2.8, 0.49), brick).material_override = masonry
	var upholstery := ShaderMaterial.new()
	upholstery.shader = preload("res://scripts/stage_velvet.gdshader")
	upholstery.set_shader_parameter("fabric", velvet)
	var walnut: Material = city.timber(wood)
	for side: float in [-1.0, 1.0]:
		add_solid(Vector3(side * 6.1, 1.0, -2.26), Vector3(0.38, 2.0, 7.34), brick).material_override = masonry
		var cap: MeshInstance3D = city.block(self, Vector3(side * 6.1, 2.025, -2.26), Vector3(0.46, 0.075, 7.34), metal)
		cap.material_override = city.masonry_material(Color("8e8580"), true)
		for z: float in [-0.3, 2.2, 4.65]:
			_build_bench(Vector3(side * 3.37, 0.08, z), wood, velvet, walnut, upholstery)
	var rug: MeshInstance3D = city.block(self, Vector3(0, 0.082, -1.3), Vector3(5.6, 0.015, 5.95), velvet, false)
	rug.material_override = upholstery
	for side: float in [-1.0, 1.0]:
		var binding := Color("a16a51")
		city.block(self, Vector3(side * 2.74, 0.093, -1.3), Vector3(0.035, 0.008, 5.86), binding, false)
		city.block(self, Vector3(0, 0.093, -1.3 + side * 2.93), Vector3(5.52, 0.008, 0.035), binding, false)
	var curtain := ShaderMaterial.new()
	curtain.shader = preload("res://scripts/stage_velvet.gdshader")
	curtain.set_shader_parameter("fabric", velvet)
	for i in range(-8, 9):
		city.block(self, Vector3(i * 0.43, 1.23, -5.57), Vector3(0.30, 2.1, 0.12), velvet).material_override = curtain
	var marquee := Vector3(0, 2.42, -5.49)
	var enamel := Color("583743")
	city.block(self, marquee, Vector3(5.4, 0.54, 0.15), enamel).material_override = city._street_enamel(enamel)
	marquee_title = city._sign(self, "SILENT BUT DEADLY", marquee + Vector3.BACK * 0.085, 50, Color("ffd7a1"))
	marquee_title.pixel_size = 0.008
	city.lettering.mount(marquee_title, 134.0)
	for x in range(-6, 7):
		for y: float in [-0.21, 0.21]:
			var bulb: MeshInstance3D = city.block(self, marquee + Vector3(x * 0.41, y, 0.081), Vector3(0.055, 0.055, 0.03), Color("bc946d"), false)
			bulb.set_meta("dynamic_material", true)
			marquee_bulbs.append(bulb)
	update_marquee(city.night)
	var house_rule: Label3D = city._sign(self, "TWO TOOT MINIMUM\nONE OPEN WINDOW", Vector3(-4.6, 1.52, -5.60), 31, Color("ebc3ad"))
	house_rule.pixel_size = 0.004
	var board_at := Vector3(4.55, 1.58, -5.65)
	var frame: MeshInstance3D = city.block(self, board_at, Vector3(2.62, 1.16, 0.12), wood)
	frame.material_override = city.timber(wood)
	var chalkboard: MeshInstance3D = city.block(self, board_at + Vector3.BACK * 0.061, Vector3(2.48, 1.02, 0.025), metal)
	chalkboard.material_override = city._street_enamel(Color("283732"))
	var board_title: Label3D = city._sign(self, "TONIGHT'S BILL", board_at + Vector3(0, 0.33, 0.08), 38, Color("f1d0a3"))
	board_title.pixel_size = 0.004
	show_board = city._sign(self, "", board_at + Vector3(0, -0.05, 0.08), 37, Color("f6e7cb"))
	show_board.pixel_size = 0.004
	for side: float in [-1.0, 1.0]:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(side * 2.7, 2.8, 0)
		lamp.light_color = Color("f5a788")
		lamp.light_energy = 0.72
		lamp.omni_range = 6.8
		add_child(lamp)
	var at := to_local(MIC)
	applause = AudioStreamPlayer3D.new()
	applause.position = Vector3(0, 1.05, 2.1)
	applause.max_distance = 22.0
	applause.unit_size = 4.0
	applause.volume_db = -14.0
	add_child(applause)
	_build_microphone(at, metal)
	marker = Label3D.new()
	marker.position = at + Vector3.UP * 1.77
	marker.text = "OPEN MIC  [G]"
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.outline_size = 8
	marker.pixel_size = 0.006
	marker.font_size = 40
	marker.modulate = Color("ffa8b9")
	marker.visibility_range_end = 25.0
	add_child(marker)
	refresh_show_board()

func _build_microphone(at: Vector3, metal: Color) -> void:
	var stand := at + Vector3.FORWARD * 0.31
	var enamel: Material = city._street_enamel(metal)
	city.obstacle(self, stand, Vector2(0.37, 0.34))
	city.block(self, stand + Vector3.UP * 0.103, Vector3(0.37, 0.035, 0.34), metal).material_override = enamel
	city.block(self, stand + Vector3.UP * 0.132, Vector3(0.22, 0.024, 0.20), metal).material_override = enamel
	for side: float in [-1.0, 1.0]:
		for end: float in [-1.0, 1.0]:
			var screw := stand + Vector3(side * 0.147, 0.123, end * 0.13)
			city.block(self, screw, Vector3(0.022, 0.008, 0.022), Color("92938e")).material_override = city._street_enamel(Color("92938e"), 0.38, 0.55)
	city.block(self, stand + Vector3.UP * 0.54, Vector3(0.045, 0.90, 0.045), metal).material_override = enamel
	city.block(self, stand + Vector3.UP * 0.78, Vector3(0.065, 0.07, 0.065), Color("ad845c"))
	var mic := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.048
	capsule.height = 0.18
	mic.mesh = capsule
	mic.material_override = enamel
	mic.position = stand + Vector3.UP * 1.01
	mic.rotation.x = PI * 0.36
	add_child(mic)
	for grille in 4:
		var ring := MeshInstance3D.new()
		var band := CylinderMesh.new()
		band.top_radius = 0.047
		band.bottom_radius = 0.047
		band.height = 0.006
		ring.mesh = band
		ring.position.y = 0.005 + grille * 0.011
		ring.material_override = city.material(Color("99999a"))
		mic.add_child(ring)
	var spotlight := SpotLight3D.new()
	spotlight.position = at + Vector3(0, 3.1, 1.75)
	spotlight.light_color = Color("ffdcaa")
	spotlight.light_energy = 1.7
	spotlight.spot_range = 5.0
	spotlight.spot_angle = 26.0
	add_child(spotlight)
	spotlight.look_at(to_global(stand + Vector3.UP * 0.65))

func _build_bench(at: Vector3, wood: Color, velvet: Color, walnut: Material, upholstery: Material) -> void:
	city.obstacle(self, at + Vector3.BACK * 0.04, Vector2(1.67, 0.67))
	for x: float in [-0.72, 0.72]:
		city.block(self, at + Vector3(x, 0.18, 0.0), Vector3(0.16, 0.36, 0.53), wood).material_override = walnut
	city.block(self, at + Vector3.UP * 0.34, Vector3(1.67, 0.13, 0.59), wood).material_override = walnut
	for x: float in [-0.55, 0.0, 0.55]:
		city.block(self, at + Vector3(x, 0.43, -0.035), Vector3(0.534, 0.10, 0.49), velvet).material_override = upholstery
		city.block(self, at + Vector3(x, 0.62, 0.26), Vector3(0.534, 0.39, 0.15), velvet).material_override = upholstery
		city.block(self, at + Vector3(x, 0.66, 0.177), Vector3(0.033, 0.033, 0.018), Color("ad845c"))
	var plaque: Label3D = city._sign(self, "SPLASH ZONE" if at.z < 0.0 else "NO HECKLING ON CREDIT", at + Vector3(0, 0.35, -0.301), 32, Color("f2cc99"))
	plaque.pixel_size = 0.0018
	plaque.rotation.y = PI

func _build_entrance(velvet: Color, metal: Color) -> void:
	const GATE_Z := 6.55
	for side: float in [-1.0, 1.0]:
		var foot := Vector3(side * 2.55, 0.18, GATE_Z)
		add_solid(foot, Vector3(0.48, 0.32, 0.48), metal)
		var post: MeshInstance3D = city.block(self, foot + Vector3.UP * 1.33, Vector3(0.22, 2.45, 0.22), metal)
		post.material_override = city._street_enamel(metal)
		for height: float in [0.42, 2.51]:
			city.block(self, Vector3(foot.x, height, GATE_Z), Vector3(0.27, 0.11, 0.27), Color("ad845c"))
	var canvas := ShaderMaterial.new()
	canvas.shader = preload("res://scripts/stage_velvet.gdshader")
	canvas.set_shader_parameter("fabric", velvet)
	for panel in range(-5, 6):
		var strip: MeshInstance3D = city.block(self, Vector3(panel * 0.49, 2.87, GATE_Z - 0.18), Vector3(0.482, 0.09, 1.12), velvet)
		strip.rotation.x = 0.13
		strip.material_override = canvas
	var fascia: MeshInstance3D = city.block(self, Vector3(0, 2.75, GATE_Z + 0.31), Vector3(5.4, 0.36, 0.16), metal)
	fascia.material_override = city._street_enamel(metal)
	var notice: Label3D = city._sign(self, "OPEN MIC  •  JOKES [G]   FART SOLOS [F]", Vector3(0, 2.75, GATE_Z + 0.4), 34, Color("ffd7a1"))
	notice.pixel_size = 0.005
	var bill_at := Vector3(2.55, 1.38, GATE_Z + 0.15)
	city.block(self, bill_at, Vector3(0.81, 0.47, 0.072), metal).material_override = city._street_enamel(metal)
	var paper := Color("c6a77f")
	city.block(self, bill_at + Vector3.BACK * 0.038, Vector3(0.74, 0.40, 0.012), paper, false).material_override = city.newsprint
	entrance_bill = city._sign(self, "", bill_at + Vector3.BACK * 0.047, 29, Color("382923"))
	entrance_bill.pixel_size = 0.0030
	entrance_bill.outline_size = 0
	var enamel_strip := Color("382923")
	city.block(self, bill_at + Vector3(0, -0.153, 0.047), Vector3(0.70, 0.084, 0.008), enamel_strip, false).material_override = city._street_enamel(enamel_strip)
	entrance_controls = city._sign(self, "", bill_at + Vector3(0, -0.153, 0.053), 25, Color("fff0cd"))
	entrance_controls.pixel_size = 0.0033
	entrance_controls.outline_size = 0
	city.block(self, bill_at + Vector3(0, 0.29, 0.13), Vector3(0.34, 0.063, 0.14), metal).material_override = city._street_enamel(metal)
	bill_light = SpotLight3D.new()
	bill_light.position = bill_at + Vector3(0, 0.24, 0.25)
	bill_light.light_color = Color("ffe2b6")
	bill_light.light_energy = 1.25
	bill_light.spot_range = 0.90
	bill_light.spot_angle = 63.0
	add_child(bill_light)
	bill_light.look_at(entrance_bill.global_position)

func update_marquee(night: bool) -> void:
	marquee_title.shaded = not night
	bill_light.visible = night
	for bulb in marquee_bulbs:
		bulb.material_override = city.material(Color("ffd4a2") if night else Color("bc946d"), night)

func _show_index() -> int:
	# The optional opening replay follows the original ten saved encore slots.
	return (1 + encore_sets) % SHOW_TITLES.size() if scored else 0

func show_title() -> String:
	return SHOW_TITLES[_show_index()]

func refresh_show_board() -> void:
	show_board.text = "%s\n%d OF %d JOKES TOLD" % [show_title(), line, SET.size()]
	entrance_bill.text = "%s\n%d/%d JOKES TOLD" % [show_title(), line, SET.size()]
	entrance_controls.text = "CHOOSE SET [G]" if scored and line == 0 else "FINISH SET AT MIC"
	if is_instance_valid(street_review_marker):
		street_review_marker.visible = not is_instance_valid(stage_prop)
	if is_instance_valid(stage_prop):
		marker.text = "BIT IN PROGRESS"
	elif delivery != null and delivery.is_running():
		marker.text = "PUNCH LINE  [G]"
	else:
		marker.text = "OPEN MIC  [G]" if line == 0 else "NEXT JOKE  [G]"

func _finish_stage_prop() -> void:
	stage_prop.queue_free()
	stage_prop = null
	refresh_show_board()

func restore_progress(opening_complete: bool, saved_line: Variant, saved_slot: Variant) -> void:
	scored = opening_complete
	line = clampi(saved_line, 0, SET.size() - 1) if saved_line is int else 0
	encore_sets = clampi(saved_slot, 0, SHOW_TITLES.size() - 1) if scored and saved_slot is int else 0
	refresh_show_board()

func open_bill(game: Node3D, at: Vector3) -> bool:
	var reader := entrance_bill.global_position + Vector3.BACK * 0.48
	reader.y = at.y
	if at.distance_squared_to(reader) > 0.81 or not game._street_visible(at, reader, 0.15):
		return false
	if not scored or line != 0 or is_instance_valid(stage_prop):
		game.message("Finish the current set at the mic before changing the bill.", 4.0)
		return true
	var bill := SHOW_TITLES.slice(1)
	bill.append("REPLAY OPENING SET")
	game.game_interface.open_choice("SILENT BUT DEADLY", "Choose a set", bill, encore_sets, func(index: int) -> void: select_show(game, index))
	return true

func select_show(game: Node3D, slot: int) -> void:
	if not scored or line != 0 or is_instance_valid(stage_prop) or slot < 0 or slot >= SHOW_TITLES.size():
		return
	encore_sets = slot
	refresh_show_board()
	game._save_side_progress()
	game.message("NOW PLAYING · " + show_title(), 4.0)

func build_audience(art: RefCounted) -> void:
	var jackets := [Color("726988"), Color("4f796f"), Color("b67558"), Color("657a96")]
	for i in jackets.size():
		var guest := Node3D.new()
		var side := -1.0 if i % 2 == 0 else 1.0
		guest.position = Vector3(side * 3.37, 0.08, 1.16 + floorf(i * 0.5) * 2.43)
		add_child(guest)
		guest.look_at(MIC + Vector3.UP * 0.08)
		art.person(guest, jackets[i], i + 5)
		art.street_performer(guest, i + 5)
		city.obstacle(self, guest.position, Vector2(0.37, 0.34))
		audience.append(guest)
	crowd_caption = city._sign(self, "", Vector3(3.37, 2.05, 1.16), 36, Color("ffe0b6"))
	crowd_caption.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	crowd_caption.pixel_size = 0.0045
	crowd_caption.visibility_range_end = 20.0
	crowd_caption.hide()

func _stage_bit(show: int) -> void:
	if SHOW_JOKES[show] == CITY_SERVICES and line == 2:
		_float_air_parcel()
	if SHOW_JOKES[show] == DRIVER_ED:
		match line:
			0: _show_instructor_stopwatch()
			1: _show_parking_tip()
			2: _tow_the_satnav()
	if SHOW_JOKES[show] == TRANSIT_SET:
		match line:
			0: _show_bus_countdown()
			1: _show_bench_transfer()
			2: _show_depot_detour()
	if SHOW_JOKES[show] == REFUND_SET and line == 2:
		_blow_away_refund()
	if SHOW_JOKES[show] == WEATHER_SET:
		match line:
			0: _misfile_stage_fog()
			1: _bill_the_stage_gust()
			2: _queue_stage_clouds()
	if SHOW_JOKES[show] == PERMIT_SET:
		_stamp_stage_permit(line)
	if SHOW_JOKES[show] == LOST_PROPERTY_SET:
		_open_stage_file(line)
	# Props face the comic by default. Turn the lettering out toward the audience.
	if is_instance_valid(stage_prop):
		stage_prop.rotation.y = PI

func mic_toot(game: Node3D, at: Vector3) -> void:
	# A little crowd work for players who use the wrong end of the mic.
	# Never advance the set, replace a punch line or interrupt a stage prop.
	if at.distance_squared_to(MIC) > 5.76 or game.game_time < next_improv:
		return
	if delivery != null or is_instance_valid(stage_prop) or not game._street_visible(at, MIC):
		return
	const HECKLES := [
		["Wrong end!", "SOUND GUY    Try the end of you with the teeth."],
		["HOW?!", "SOUND GUY    I unplugged the mic. How are you getting louder?"],
		["Encore!", "BACK ROW    Do it again! This time from the other cheek!"],
	]
	var beat := mic_count % HECKLES.size()
	var gag: Array = HECKLES[beat]
	if scored and beat == 2:
		gag = ["BUSTER!", "BUSTER    I came all the way back from the dead to tell you that one stinks."]
		_haunt_stage()
	_react(0, beat, gag[0])
	if game.message_time <= 0.0:
		game.message(gag[1], 3.1)
	mic_count += 1
	next_improv = game.game_time + 3.3

func _react(show: int, beat: int, heckle := "") -> void:
	var captions := ["Oof.", "Scattered laughter", "Applause"]
	if show == 0 and heckle.is_empty():
		captions = ["Oh no.", "BUSTER!", "Good boy!"]
		if beat == 1:
			_haunt_stage()
	elif SHOW_JOKES[show] == ENCORE:
		captions = ["Ring ring!", "Hello?", "Amen!"]
	elif SHOW_JOKES[show] == CITY_SERVICES:
		captions = ["Quack!", "Left turn!", "Mama!"]
	var vocal := beat < 2
	if reaction != null:
		reaction.kill()
	reaction = create_tween().set_parallel()
	crowd_caption.text = captions[beat] if heckle.is_empty() else heckle
	crowd_caption.modulate.a = 1.0
	crowd_caption.show()
	reaction.tween_property(crowd_caption, "modulate:a", 0.0, 0.45).set_delay(1.5)
	for i in audience.size():
		var guest := audience[i]
		var lean := -0.11 - 0.043 * posmod(i + beat, 3)
		guest.rotation.x = -lean if beat == 0 else lean
		if SHOW_JOKES[show] == CITY_SERVICES and beat == 2:
			guest.rotation.x = 0.21 + i * 0.025
		reaction.tween_property(guest, "rotation:x", 0.0, 0.54 + i * 0.08).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	reaction.chain().tween_callback(crowd_caption.hide)
	if crowd_clips.is_empty():
		for claps in [1, 5, 17]:
			crowd_clips.append(_make_claps(claps))
	if vocal_clips.is_empty():
		vocal_clips.append(_make_crowd_voice(false))
		vocal_clips.append(_make_crowd_voice(true))
	applause.stream = vocal_clips[beat] if vocal else crowd_clips[beat]
	applause.play()

func _pup_part(parent: Node3D, surface: Mesh, at: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = surface
	part.material_override = city.material(tint, true)
	part.position = at
	part.scale = size
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part

func _haunt_stage() -> void:
	# The ghost only materializes on the punch line, beside the mic.
	var pup := Node3D.new()
	pup.name = "GoodBoy"
	pup.position = to_local(MIC) + Vector3(1.58, 0.28, -0.66)
	pup.rotation.y = -0.25
	add_child(pup)
	var ball := SphereMesh.new()
	ball.rings = 8
	ball.radial_segments = 16
	const FUR := Color("87e6ea")
	const SPOTS := Color("478bb7")
	const WHITE := Color("e1ffff")
	const INK := Color("241c43")
	const GOLD := Color("ffd15d")
	_pup_part(pup, ball, Vector3(0, -0.32, 0), Vector3(0.46, 0.56, 0.39), FUR)
	_pup_part(pup, ball, Vector3(0, -0.22, 0), Vector3(0.52, 0.14, 0.45), Color("ff5684"))
	_pup_part(pup, ball, Vector3(0, -0.32, 0.24), Vector3(0.12, 0.12, 0.04), GOLD)
	var head := Node3D.new()
	pup.add_child(head)
	_pup_part(head, ball, Vector3.ZERO, Vector3(0.72, 0.61, 0.57), FUR)
	_pup_part(head, ball, Vector3(-0.147, 0.067, 0.18), Vector3(0.31, 0.36, 0.16), SPOTS)
	_pup_part(head, ball, Vector3(0, -0.145, 0.32), Vector3(0.14, 0.19, 0.07), Color("ff7493"))
	for side: float in [-1.0, 1.0]:
		var ear := _pup_part(head, ball, Vector3(side * 0.33, 0.02, 0), Vector3(0.26, 0.54, 0.19), SPOTS)
		ear.rotation.z = side * 0.34
		_pup_part(head, ball, Vector3(side * 0.13, 0.05, 0.26), Vector3(0.082, 0.124, 0.064), INK)
		_pup_part(head, ball, Vector3(side * 0.13, 0.075, 0.29), Vector3.ONE * 0.025, WHITE)
		_pup_part(head, ball, Vector3(side * 0.087, -0.069, 0.29), Vector3(0.246, 0.217, 0.206), WHITE)
		_pup_part(pup, ball, Vector3(side * 0.225, -0.42, 0.126), Vector3(0.178, 0.22, 0.166), WHITE)
	_pup_part(head, ball, Vector3(0, 0.003, 0.383), Vector3(0.164, 0.105, 0.105), INK)
	var halo := TorusMesh.new()
	halo.inner_radius = 0.203
	halo.outer_radius = 0.243
	var ring := _pup_part(head, halo, Vector3.UP * 0.441, Vector3.ONE, GOLD)
	ring.rotation.z = 0.12
	var apparition := pup.create_tween().set_parallel()
	apparition.tween_property(pup, "position:y", 1.84, 0.50).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	apparition.tween_property(pup, "scale", Vector3.ONE, 0.34).from(Vector3.ONE * 0.03)
	apparition.tween_property(head, "rotation:z", -0.24, 0.22).set_delay(0.48)
	apparition.chain().tween_property(pup, "position:y", 1.65, 0.72).set_trans(Tween.TRANS_SINE)
	apparition.chain().tween_property(head, "rotation:z", 0.23, 0.28)
	apparition.chain().tween_property(pup, "position:y", 2.95, 0.52).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	apparition.parallel().tween_property(pup, "scale", Vector3.ONE * 0.01, 0.42).set_delay(0.10)
	apparition.chain().tween_callback(pup.queue_free)

func _float_air_parcel() -> void:
	var parcel := Node3D.new()
	stage_prop = parcel
	parcel.name = "AirParcel"
	parcel.position = Vector3(0, 1.85, 3.65)
	add_child(parcel)
	var tracking: Label3D = city._sign(parcel, "FOR MAMA DUCK", Vector3.UP * 0.31, 33, Color("ffe0b6"))
	tracking.name = "AirParcelTracking"
	tracking.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tracking.pixel_size = 0.0042
	var carton := Node3D.new()
	parcel.add_child(carton)
	var kraft := Color("b99870")
	city.block(carton, Vector3.ZERO, Vector3(0.28, 0.15, 0.20), kraft, false).material_override = city.newsprint
	city.block(carton, Vector3.UP * 0.077, Vector3(0.064, 0.009, 0.20), Color("d7b77f"), false)
	var label: Label3D = city._sign(carton, "DUCK FEED", Vector3.FORWARD * 0.103, 24, Color("312b24"))
	label.rotation.y = PI
	label.pixel_size = 0.0022
	label.outline_size = 0
	var drift := parcel.create_tween().set_parallel()
	drift.tween_property(parcel, "position", Vector3(0.38, 2.72, 3.78), 1.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	drift.tween_property(carton, "rotation", Vector3(0.20, 0.65, -0.30), 1.35)
	drift.tween_property(carton, "scale", Vector3.ZERO, 0.32).set_delay(1.03)
	drift.tween_property(tracking, "modulate:a", 0.0, 0.32).set_delay(1.03)
	drift.chain().tween_callback(_finish_stage_prop)

func _show_depot_detour() -> void:
	var signboard := Node3D.new()
	stage_prop = signboard
	signboard.name = "DepotDetour"
	signboard.position = Vector3(-1.15, 2.05, 4.1)
	add_child(signboard)
	var casing := Color("324446")
	city.block(signboard, Vector3.ZERO, Vector3(1.16, 0.40, 0.115), casing, false).material_override = city._street_enamel(casing)
	var display: Label3D = city._sign(signboard, "LAST STOP", Vector3.FORWARD * 0.071, 32, Color("ffd48a"))
	display.rotation.y = PI
	display.pixel_size = 0.0037
	display.outline_size = 1
	var bezel := Color("192320")
	city.block(signboard, Vector3.FORWARD * 0.061, Vector3(1.08, 0.326, 0.014), bezel, false).material_override = city._street_enamel(bezel)
	var amber := Color("cda459")
	for x: float in [-0.54, 0.54]:
		city.block(signboard, Vector3(x, 0.164, -0.067), Vector3(0.024, 0.024, 0.013), amber, false).material_override = city.material(amber, true)
	var detour := signboard.create_tween()
	detour.tween_property(signboard, "position:x", 0.0, 0.52).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	detour.tween_interval(0.42)
	detour.tween_callback(func() -> void: display.text = "BUS SAYS NO\nNEXT STOP: DEPOT")
	detour.tween_interval(1.0)
	detour.tween_property(signboard, "position:x", 2.6, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	detour.tween_callback(_finish_stage_prop)

func _show_bench_transfer() -> void:
	var ticket := Node3D.new()
	stage_prop = ticket
	ticket.name = "BenchTransfer"
	ticket.position = Vector3(-1.05, 1.9, 4.0)
	add_child(ticket)
	var paper := Color("d1b67b")
	city.block(ticket, Vector3.ZERO, Vector3(1.22, 0.42, 0.035), paper, false).material_override = city.newsprint
	var stamp: Label3D = city._sign(ticket, "TRANSFER\nBENCH A → BENCH B", Vector3.FORWARD * 0.022, 30, Color("40291f"))
	stamp.rotation.y = PI
	stamp.pixel_size = 0.0042
	stamp.outline_size = 0
	var ink := Color("684837")
	for y: float in [-0.177, 0.177]:
		city.block(ticket, Vector3(0, y, -0.020), Vector3(1.12, 0.014, 0.006), ink, false)
	for edge: float in [-0.55, 0.55]:
		for hole in 5:
			city.block(ticket, Vector3(edge, (hole - 2) * 0.055, -0.021), Vector3(0.013, 0.023, 0.008), ink, false)
	var transfer := ticket.create_tween()
	transfer.tween_property(ticket, "position:x", 0.85, 0.62).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	transfer.tween_interval(1.35)
	transfer.tween_property(ticket, "scale", Vector3.ZERO, 0.22)
	transfer.tween_callback(_finish_stage_prop)

func _show_bus_countdown() -> void:
	var board := Node3D.new()
	stage_prop = board
	board.name = "BusArrivalBoard"
	board.position = Vector3(-0.95, 1.9, 4.0)
	add_child(board)
	var casing := Color("273b3a")
	city.block(board, Vector3.ZERO, Vector3(1.13, 0.37, 0.10), casing, false).material_override = city._street_enamel(casing)
	var display: Label3D = city._sign(board, "NEXT BUS\n5 MIN", Vector3.FORWARD * 0.054, 30, Color("ffcf73"))
	display.rotation.y = PI
	display.pixel_size = 0.0036
	display.outline_size = 1
	var countdown := board.create_tween()
	countdown.tween_interval(0.5)
	countdown.tween_callback(func() -> void: display.text = "NEXT BUS\n4 MIN")
	countdown.tween_interval(0.45)
	countdown.tween_callback(func() -> void: display.text = "NEXT BUS\n5 MIN. STILL.")
	countdown.tween_interval(1.1)
	countdown.tween_callback(_finish_stage_prop)

func _show_instructor_stopwatch() -> void:
	var watch := Node3D.new()
	stage_prop = watch
	watch.name = "InstructorStopwatch"
	watch.position = Vector3(1.12, 1.76, 3.7)
	add_child(watch)
	var rim := CylinderMesh.new()
	rim.top_radius = 0.27
	rim.bottom_radius = 0.27
	rim.height = 0.08
	var body := MeshInstance3D.new()
	body.mesh = rim
	body.rotation.x = PI / 2.0
	body.material_override = city._street_enamel(Color("424c57"), 0.42, 0.6)
	watch.add_child(body)
	city.block(watch, Vector3.UP * 0.28, Vector3(0.105, 0.076, 0.067), Color("aa9365"), false)
	var display: Label3D = city._sign(watch, "00:00\nCURB TIME", Vector3.FORWARD * 0.046, 29, Color("ffe096"))
	display.rotation.y = PI
	display.pixel_size = 0.0032
	display.outline_size = 1
	var timer := watch.create_tween()
	timer.tween_method(func(seconds: int) -> void: display.text = "00:0%d\nCURB TIME" % seconds, 0, 3, 1.2)
	timer.tween_interval(0.65)
	timer.tween_property(watch, "scale", Vector3.ZERO, 0.22)
	timer.tween_callback(_finish_stage_prop)

func _show_parking_tip() -> void:
	var meter := Node3D.new()
	stage_prop = meter
	meter.name = "ParkingTip"
	meter.position = Vector3(-1.05, 1.48, 3.7)
	add_child(meter)
	var steel := Color("65746f")
	var enamel: Material = city._street_enamel(steel)
	city.block(meter, Vector3.DOWN * 0.23, Vector3(0.07, 0.40, 0.08), steel, false).material_override = enamel
	city.block(meter, Vector3.ZERO, Vector3(0.84, 0.36, 0.13), steel, false).material_override = enamel
	var display: Label3D = city._sign(meter, "ADD A TIP?\n18%  20%  NEW BUMPER", Vector3.FORWARD * 0.075, 28, Color("fff1bf"))
	display.rotation.y = PI
	display.pixel_size = 0.0027
	display.outline_size = 1
	var face := Color("1b2926")
	city.block(meter, Vector3.FORWARD * 0.069, Vector3(0.79, 0.30, 0.008), face, false).material_override = city._street_enamel(face)
	var tip := meter.create_tween()
	tip.tween_property(meter, "position:y", 1.88, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tip.tween_interval(1.6)
	tip.tween_property(meter, "scale", Vector3.ZERO, 0.22)
	tip.tween_callback(_finish_stage_prop)

func _tow_the_satnav() -> void:
	var meter := Node3D.new()
	stage_prop = meter
	meter.name = "TowFare"
	meter.position = Vector3(-1.25, 1.76, 4.2)
	add_child(meter)
	var casing := Color("3c414b")
	city.block(meter, Vector3.ZERO, Vector3(0.86, 0.29, 0.10), casing, false).material_override = city._street_enamel(casing)
	var display: Label3D = city._sign(meter, "ARRIVED\nTOW FARE: $0", Vector3.FORWARD * 0.054, 28, Color("ffe096"))
	display.rotation.y = PI
	display.pixel_size = 0.0034
	display.outline_size = 1
	var screen := Color("151c1c")
	city.block(meter, Vector3.FORWARD * 0.052, Vector3(0.76, 0.244, 0.006), screen, false).material_override = city._street_enamel(screen, 0.24, 0.12)
	for side: float in [-1.0, 1.0]:
		city.block(meter, Vector3(side * 0.397, 0.095, -0.056), Vector3(0.021, 0.021, 0.014), Color("cda459"), false).material_override = city.material(Color("cda459"), true)
	display.position.z = -0.060
	var tow := meter.create_tween().set_parallel()
	tow.tween_property(meter, "position:x", 0.0, 1.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tow.tween_method(func(fare: int) -> void: display.text = "ARRIVED\nTOW FARE: $%d" % fare, 0, 99, 1.65)
	tow.chain().tween_interval(0.7)
	tow.chain().tween_property(meter, "position:x", 2.2, 0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tow.chain().tween_callback(_finish_stage_prop)

func _blow_away_refund() -> void:
	var voucher := Node3D.new()
	voucher.name = "BreezeVoucher"
	voucher.position = Vector3(-0.9, 1.7, 3.72)
	add_child(voucher)
	stage_prop = voucher
	var paper := Color("d6ca9c")
	var stock: MeshInstance3D = city.block(voucher, Vector3.ZERO, Vector3(0.69, 0.29, 0.009), paper, false)
	stock.material_override = city._street_enamel(paper, 0.6, 0.0)
	var label: Label3D = city._sign(voucher, "STORE CREDIT\nONE SCARF", Vector3.FORWARD * 0.006, 27, Color("36413c"))
	label.rotation.y = PI
	label.pixel_size = 0.0027
	label.outline_size = 0
	var wind := voucher.create_tween()
	wind.tween_interval(0.82)
	wind.tween_property(voucher, "position", Vector3(2.15, 2.12, 3.55), 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	wind.parallel().tween_property(voucher, "rotation:z", -1.36, 0.9)
	wind.parallel().tween_property(voucher, "scale", Vector3.ONE * 0.2, 0.38).set_delay(0.52)
	wind.tween_callback(_finish_stage_prop)

func _misfile_stage_fog() -> void:
	var file := Node3D.new()
	file.name = "MissingFogFile"
	file.position = Vector3(-0.84, 1.82, 3.72)
	add_child(file)
	stage_prop = file
	var stock := Color("c9a874")
	var cover: Material = city._canvas(stock)
	var folder: MeshInstance3D = city.block(file, Vector3.ZERO, Vector3(0.67, 0.36, 0.026), stock, false)
	folder.material_override = cover
	var tab: MeshInstance3D = city.block(file, Vector3(-0.21, 0.197, 0), Vector3(0.22, 0.065, 0.025), stock, false)
	tab.material_override = cover
	var label: Label3D = city._sign(file, "CHANNEL SIX\nDENSE FOG", Vector3.FORWARD * 0.017, 30, Color("3c4b54"))
	label.rotation.y = PI
	label.pixel_size = 0.00255
	label.outline_size = 0
	var drift := file.create_tween()
	drift.tween_property(file, "position:x", 0.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	drift.tween_interval(0.85)
	drift.tween_property(folder, "transparency", 1.0, 0.38)
	drift.parallel().tween_property(tab, "transparency", 1.0, 0.38)
	drift.parallel().tween_property(label, "modulate:a", 0.0, 0.38)
	drift.parallel().tween_property(file, "position:y", 2.2, 0.38)
	drift.tween_callback(_finish_stage_prop)

func _bill_the_stage_gust() -> void:
	var prop := Node3D.new()
	prop.name = "GustInvoice"
	prop.position = Vector3(0, 1.83, 3.72)
	add_child(prop)
	stage_prop = prop
	var brass := Color("af9368")
	var shaft: MeshInstance3D = city.block(prop, Vector3.UP * 0.16, Vector3(0.032, 0.64, 0.032), brass, false)
	shaft.material_override = city._street_enamel(brass, 0.35, 0.58)
	var canopy := CylinderMesh.new()
	canopy.top_radius = 0.024
	canopy.bottom_radius = 0.29
	canopy.height = 0.18
	canopy.radial_segments = 8
	var cloth := MeshInstance3D.new()
	cloth.mesh = canopy
	cloth.position.y = 0.43
	cloth.material_override = city._canvas(Color("ad6754"))
	prop.add_child(cloth)
	var stock := Color("e4c796")
	var invoice: MeshInstance3D = city.block(prop, Vector3(0, 0, -0.06), Vector3(0.72, 0.31, 0.013), stock, false)
	invoice.material_override = city._canvas(stock)
	var label: Label3D = city._sign(prop, "GUST SURCHARGE\n$0.00", Vector3(0, 0, -0.071), 30, Color("25323b"))
	label.rotation.y = PI
	label.pixel_size = 0.0027
	label.outline_size = 0
	var gust := prop.create_tween().set_parallel()
	gust.tween_property(prop, "rotation:z", 0.37, 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	gust.tween_method(func(cost: int) -> void: label.text = "GUST SURCHARGE\n$%d.00" % cost, 0, 18, 0.65)
	gust.chain().tween_interval(0.65)
	gust.chain().tween_property(prop, "position:x", 2.2, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	gust.chain().tween_callback(_finish_stage_prop)

func _queue_stage_clouds() -> void:
	var queue := Node3D.new()
	queue.name = "ShowersQueue"
	queue.position = Vector3(0, 1.98, 3.72)
	add_child(queue)
	stage_prop = queue
	var puff := SphereMesh.new()
	puff.radial_segments = 16
	puff.rings = 8
	var wool: Material = city._canvas(Color("8aabb8"))
	var ticket_stock := Color("ebc583")
	var entrance := queue.create_tween().set_parallel()
	for index in 3:
		var cloud := Node3D.new()
		var lane := (index - 1) * 0.59
		cloud.position = Vector3(lane + 1.8, 0.32, 0)
		queue.add_child(cloud)
		for lobe: Vector3 in [Vector3(-0.13, 0, 0), Vector3(0, 0.10, 0), Vector3(0.14, 0, 0)]:
			var felt := MeshInstance3D.new()
			felt.mesh = puff
			felt.position = lobe
			felt.scale = Vector3(0.30, 0.24, 0.14)
			felt.material_override = wool
			cloud.add_child(felt)
		var ticket_at := Vector3(0, -0.12, -0.096)
		city.block(cloud, ticket_at, Vector3(0.21, 0.104, 0.012), ticket_stock, false).material_override = city._canvas(ticket_stock)
		var ticket: Label3D = city._sign(cloud, "A%02d" % (index + 1), ticket_at + Vector3.FORWARD * 0.008, 27, Color("394a51"))
		ticket.rotation.y = PI
		ticket.outline_size = 0
		ticket.pixel_size = 0.002
		entrance.tween_property(cloud, "position", Vector3(lane, 0, 0), 0.55).set_delay(index * 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	entrance.chain().tween_interval(0.62)
	entrance.chain().tween_property(queue, "position:y", 3.12, 0.5)
	entrance.chain().tween_callback(_finish_stage_prop)

func _stamp_stage_permit(joke: int) -> void:
	var permit := Node3D.new()
	permit.name = "StagePermit"
	permit.position = Vector3(0, 1.92, 3.72)
	add_child(permit)
	stage_prop = permit
	var stock := Color("d2bf8f")
	city.block(permit, Vector3.ZERO, Vector3(0.86, 0.49, 0.016), stock, false).material_override = city._canvas(stock)
	var header: Label3D = city._sign(permit, "CITY PERMIT  %03d" % (joke + 1), Vector3(0, 0.15, -0.012), 32, Color("334944"))
	header.rotation.y = PI
	header.outline_size = 0
	header.pixel_size = 0.0029
	var stamp: Label3D = city._sign(permit, PERMIT_STAMPS[joke], Vector3(0, -0.058, -0.013), 33, Color("882b27"))
	stamp.rotation = Vector3(0, PI, 0.11)
	stamp.outline_size = 0
	stamp.pixel_size = 0.00285
	stamp.scale = Vector3.ONE * 1.6
	stamp.hide()
	var review := permit.create_tween()
	review.tween_interval(0.48)
	review.tween_callback(stamp.show)
	review.tween_property(stamp, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	review.tween_interval(1.3)
	review.tween_property(permit, "position:y", 3.1, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	review.tween_callback(_finish_stage_prop)

func _open_stage_file(joke: int) -> void:
	var cabinet := Node3D.new()
	cabinet.name = "StageLostProperty"
	cabinet.position = Vector3(0, 1.74, 3.72)
	add_child(cabinet)
	stage_prop = cabinet
	var steel := Color("576e6b")
	var casing: Material = city._street_enamel(steel, 0.38, 0.52)
	city.block(cabinet, Vector3(0, 0.01, 0.07), Vector3(0.79, 0.40, 0.31), steel, false).material_override = casing
	var drawer := Node3D.new()
	drawer.name = "ClaimDrawer"
	cabinet.add_child(drawer)
	city.block(drawer, Vector3(0, -0.045, -0.045), Vector3(0.71, 0.085, 0.21), steel, false).material_override = casing
	city.block(drawer, Vector3(0, -0.055, -0.157), Vector3(0.73, 0.17, 0.035), steel, false).material_override = casing
	var brass := Color("b5a06d")
	city.block(drawer, Vector3(0, -0.096, -0.187), Vector3(0.17, 0.023, 0.035), brass, false).material_override = city._street_enamel(brass, 0.37, 0.63)
	var file: MeshInstance3D = city.block(drawer, Vector3(0, 0.102, -0.143), Vector3(0.70, 0.18, 0.014), Color("d7c093"), false)
	file.material_override = city.newsprint
	var caption: Label3D = city._sign(drawer, LOST_PROPERTY_FILES[joke], Vector3(0, 0.10, -0.153), 32, Color("302a2a"))
	caption.rotation.y = PI
	caption.outline_size = 0
	caption.pixel_size = 0.0019
	file.hide()
	caption.hide()
	var action := cabinet.create_tween()
	action.tween_property(drawer, "position:z", -0.28, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	action.tween_callback(file.show)
	action.tween_callback(caption.show)
	action.tween_interval(1.55)
	action.tween_callback(file.hide)
	action.tween_callback(caption.hide)
	action.tween_property(drawer, "position:z", 0.0, 0.26)
	action.tween_callback(_finish_stage_prop)

func _make_crowd_voice(laughter: bool) -> AudioStreamWAV:
	const RATE := 22050
	const DURATION := 0.8
	var pcm := PackedByteArray()
	var frames := roundi(RATE * DURATION)
	pcm.resize(frames * 2)
	for frame in frames:
		var t := float(frame) / RATE
		var mix := 0.0
		for guest in 3:
			var local_time := t - guest * 0.037
			if local_time <= 0.0:
				continue
			var envelope := smoothstep(0.0, 0.05, local_time) * (1.0 - smoothstep(0.32, 0.69, local_time))
			var pitch := 114.0 + 29.0 * guest + (48.0 if laughter else 0.0)
			var phase := TAU * (pitch * local_time - 31.0 * local_time * local_time)
			var voice := sin(phase) * 0.44 + sin(phase * 2.0) * 0.35 + sin(phase * 4.0) * 0.21
			var pulses := pow(maxf(0.0, sin(local_time * TAU * (5.0 + guest * 0.24))), 1.4) if laughter else 1.0
			mix += voice * envelope * pulses
		pcm.encode_s16(frame * 2, roundi(mix * 2100.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = pcm
	return stream

func _make_claps(claps: int) -> AudioStreamWAV:
	const RATE := 22050
	var frames := roundi(RATE * (0.30 + claps * 0.038))
	var samples := PackedFloat32Array()
	samples.resize(frames)
	var rng := RandomNumberGenerator.new()
	rng.seed = 731 + claps
	for clap in claps:
		var onset := roundi(RATE * (0.055 + clap * 0.036 + rng.randf_range(0.0, 0.045)))
		var gain := rng.randf_range(0.27, 0.61)
		var body := 0.0
		for frame in 1900:
			var t := float(frame) / RATE
			var noise := rng.randf_range(-1.0, 1.0)
			body = lerpf(body, noise, 0.22)
			var attack := minf(1.0, t * 1400.0)
			samples[onset + frame] += (noise * 0.32 + body * 0.68) * attack * exp(-t * 82.0) * gain
	var pcm := PackedByteArray()
	pcm.resize(frames * 2)
	for frame in frames:
		pcm.encode_s16(frame * 2, roundi(clampf(samples[frame], -1.0, 1.0) * 30000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = pcm
	return stream

func add_solid(at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	city.obstacle(self, at, Vector2(size.x, size.z))
	city.register_camera_prop(self, at, size)
	return city.block(self, at, size, color)

func perform(game: Node3D, at: Vector3) -> bool:
	if at.distance_squared_to(MIC) > 5.76 or not game._street_visible(at, MIC):
		return false
	if delivery != null and delivery.is_running():
		delivery.custom_step(2.0)
		return true
	if is_instance_valid(stage_prop):
		return true
	var show := _show_index()
	var beat := line
	var bit: Array = SHOW_JOKES[show][beat]
	var setup: String = bit[0]
	var punch: String = bit[2 if bit.size() == 3 and city.wet else 1]
	var response: String = setup + "\n" + punch
	if SHOW_JOKES[show] == TRANSIT_SET and line == SET.size() - 1 and not transit_set_completed:
		transit_set_completed = true
		response += "\nMY BUS IS STILL DUE sticker unlocked. Press B in a car."
	if not scored and line == SET.size() - 1:
		response += "\nOPENING SET  +750    •    Choose your next set at the gate."
	game.message(setup, 5.0)
	_stage_bit(show)
	# Allow a beat before the reveal. Leave higher-priority messages alone.
	delivery = create_tween()
	delivery.tween_interval(clampf(setup.length() / 36.0, 0.85, 1.55))
	delivery.tween_callback(func() -> void:
		delivery = null
		if game.banner.text == setup:
			game.message(response, 4.8)
			if SHOW_JOKES[show] == PERMIT_SET and beat == 1:
				game.sound.song_toot()
				# Take the song's C down a whole step for the B-flat gag.
				game.sound.wind_player.pitch_scale = pow(2.0, -2.0 / 12.0)
			elif punch.begins_with("PFF") or punch.begins_with("BRR"):
				game.sound.cue(false)
			_react(show, beat)
		refresh_show_board()
	)
	line += 1
	if line == SET.size():
		if SHOW_JOKES[show] == PERMIT_SET:
			game.radio.queue_bulletin("The city just banned jazz farts at the club. A sad day for fans of the toot solo.")
		if SHOW_JOKES[show] == LOST_PROPERTY_SET:
			game.radio.queue_bulletin("Lost Property needs help trapping a runaway elevator fart. Bring garlic bread. It’s after the butter.")
		line = 0
		if scored:
			encore_sets = 0 if show == 0 else (encore_sets + 1) % (SHOW_TITLES.size() - 1)
		else:
			game.score += 750
			game.wallet.award("Club set",165)
			scored = true
			game.sound.cue(true)
	refresh_show_board()
	game._save_side_progress()
	return true
