extends RefCounted

const TEXTS := ["MY OTHER CAR IS A FAN", "BAD SCIENCE GRADUATE", "FREIGHT WITH FEELINGS", "STOPPED WITH HONORS", "PUBLIC NUISANCE CRITIC", "I BRAKE FOR LOOSE CHANGE", "KEYS ONLY. NO QUESTIONS.", "AIR QUALITY IS RELATIVE", "DELIVERED. DO NOT SNIFF.", "I OUTRAN THE BUS SCHEDULE", "COFFEE ARRIVED INTACT", "CERTIFIED UPRIGHT", "APPROVED TO VENT", "NO SOUP IN THE DRAIN", "OUTSIDE DELIVERED", "FIT TO AIR OUT", "POSTED EVENTUALLY", "CLEARED TO DRIFT", "PUDDLE SUPERVISOR", "CERTIFIED PLANT LOOKER", "LICENSED TO LOITER", "AIR DELIVERED FLAT", "MY BUS IS STILL DUE", "ALL THE NEWS THAT FARTS", "REFUND PENDING", "SOCK WITNESS PROTECTION", "TOMORROW ARRIVED INTACT", "I BRAKE FOR GOOD LIGHT", "SLIDER MILES GOLD", "I READ THE FINE PRINT", "CUSHION APPROVED", "I BRAKE QUIETLY", "SHIPPED IN SILENCE", "FART À LA CARTE", "WIND CHAMP", "I LAPPED MY OWN FART", "FREE AS THE WIND", "SOLID GOLD GAS", "SILENT BUT GUILTY", "I POWER YOUR TOASTER", "I BRAKE FOR ROACHES", "I BROKE THE WIND"]
const COLORS := [Color("355a66"), Color("78553f"), Color("596144"), Color("775369"), Color("583747"), Color("796136"), Color("3d5862"), Color("425e45"), Color("674939"), Color("405742"), Color("394e78"), Color("75503f"), Color("426453"), Color("596a49"), Color("416e66"), Color("813e45"), Color("405e75"), Color("48645d"), Color("41637b"), Color("516542"), Color("635f3b"), Color("45695d"), Color("344d67"), Color("754432"), Color("3d6058"), Color("73475e"), Color("34576f"), Color("694c36"), Color("274b88"), Color("56366e"), Color("66374d"), Color("355948"), Color("2d493f"), Color("b91b31"), Color("122645"), Color("11324a"),Color("243357"),Color("81192b"), Color("173b41"), Color("852039"), Color("356316"), Color("124575")]
const COURIER_STICKER := 9
const AIR_MILES_STICKER := 10
const PERMIT_STICKER := 12
const DRAIN_STICKER := 13
const BREEZE_STICKER := 14
const DRAFT_STICKER := 15
const POSTCARD_STICKER := 16
const APPEAL_STICKER := 17
const FOUNTAIN_STICKER := 18
const FIELD_GUIDE_STICKER := 19
const GARDEN_STICKER := 20
const SPARE_BREEZE_STICKER := 21
const COMEDY_TRANSIT_STICKER := 22
const DRAFT_COMPLETE_STICKER := 23
const RETURN_STICKER := 24
const LAUNDRY_STICKER := 25
const FORECAST_STICKER := 26
const PHOTO_TOUR_STICKER := 27
const DRIVE_THROUGH_STICKER := 28
const WINDOW_SHOPPER_STICKER := 29
const CURATOR_QUIZ_STICKER := 30
const QUIET_TEST_STICKER := 31
const SILENCE_EXPRESS_STICKER := 32
const LUNCH_STICKER := 33
const CHAMP_STICKER := 34
const COAST_STICKER := 35
const WIND_STICKER := 36
const GOLD_STICKER := 37
const HEIST_STICKER := 38
const WATT_STICKER := 39
const PEST_STICKER := 40
const WEATHER_CAM_STICKER := 41
const JOB_STICKERS := {"heist":HEIST_STICKER, "watt":WATT_STICKER, "pest":PEST_STICKER, "forecast":WEATHER_CAM_STICKER}
var vinyl_materials: Dictionary = {}

func cycle(game: Node3D, car: Node3D) -> void:
	if car == null:
		return
	var available := unlocked(game)
	var next := available.find(int(car.get_meta("sticker", -1))) + 1
	_equip(game, car, -1 if next >= available.size() else available[next])

func open_picker(game: Node3D, car: Node3D) -> void:
	if car == null:
		return
	var available := unlocked(game)
	var choices: Array[String] = ["NO STICKER"]
	for index in available:
		choices.append(TEXTS[index])
	var selected := available.find(int(car.get_meta("sticker", -1))) + 1
	game.game_interface.open_choice("BUMPER STICKERS", "%d unlocked" % available.size(), choices, selected,
		func(index: int) -> void: _equip(game, car, -1 if index == 0 else available[index - 1]))

func _equip(game: Node3D, car: Node3D, index: int) -> void:
	apply(game.city, car, index)
	if index < 0:
		game.message("STICKER REMOVED — the bumper asked for a clean record.", 2.6)
	else:
		game.message(TEXTS[index], 2.6)
	game._save_side_progress()

func unlocked(game: Node3D) -> Array[int]:
	var available: Array[int] = [0]
	if game.city.museum.completed:
		available.append(1)
	if game.city.freight_yard.finished:
		available.append(2)
	if game.city.parking_exam.passed:
		available.append(3)
	if game.critic_reward_earned:
		available.append(4)
	if game.collected == game.TOKENS.size():
		available.append(5)
	if game.campaign_completed:
		available.append(6)
	if game.inspection_best > 0.0:
		available.append(7)
	if game.has_citywide_delivery_sticker():
		available.append(8)
	if game.city.transit.best_ms >= 0 or game.city.transit.wet_best_ms >= 0:
		available.append(COURIER_STICKER)
	if game.air_miles.earned_smooth_tip:
		available.append(AIR_MILES_STICKER)
	if game.city.freight_yard.certificate_stamped:
		available.append(11)
	if game.clean_deliveries.has(game.PERMIT_ROUTE):
		available.append(PERMIT_STICKER)
	if game.drains_inspected == game.city.DRAIN_INSPECTIONS.size():
		available.append(DRAIN_STICKER)
	if game.city.breeze_market.delivery_state == 2:
		available.append(BREEZE_STICKER)
	if game.has_draft_sticker():
		available.append(DRAFT_STICKER)
	if game.postcard_state == 2:
		available.append(POSTCARD_STICKER)
	if game.wind_appeal_stage == 3:
		available.append(APPEAL_STICKER)
	if game.read_fountain_ordinances.size() == game.city.FOUNTAIN_ORDINANCES.size():
		available.append(FOUNTAIN_STICKER)
	if not game.city.garden_plant_labels.is_empty() and game.field_guide.size() == game.city.garden_plant_labels.size():
		available.append(FIELD_GUIDE_STICKER)
	if available.has(FOUNTAIN_STICKER) and available.has(FIELD_GUIDE_STICKER):
		available.append(GARDEN_STICKER)
	if game.spare_breeze_stage == 2:
		available.append(SPARE_BREEZE_STICKER)
	if game.city.comedy_club.transit_set_completed:
		available.append(COMEDY_TRANSIT_STICKER)
	if game.draft_editions.size() >= game.city.DRAFT_STICKER_ISSUES:
		available.append(DRAFT_COMPLETE_STICKER)
	if game.clean_deliveries.has(game.RETURN_ROUTE):
		available.append(RETURN_STICKER)
	if game.clean_deliveries.has(game.LAUNDRY_ROUTE):
		available.append(LAUNDRY_STICKER)
	if game.clean_deliveries.has(game.FORECAST_ROUTE):
		available.append(FORECAST_STICKER)
	if game.photo_tour.index >= game.photo_tour.STICKER_STOP_COUNT:
		available.append(PHOTO_TOUR_STICKER)
	if game.city.drive_through.collection_complete():
		available.append(DRIVE_THROUGH_STICKER)
	if not game.city.shop_notice_locations.is_empty() and game.read_shop_notices.size() == game.city.shop_notice_locations.size():
		available.append(WINDOW_SHOPPER_STICKER)
	if game.city.museum.quiz_step == game.city.museum.QUIZ_QUESTIONS.size():
		available.append(CURATOR_QUIZ_STICKER)
	if game.quiet_test_passed:
		available.append(QUIET_TEST_STICKER)
	if game.clean_deliveries.has(game.SILENCE_ROUTE):
		available.append(SILENCE_EXPRESS_STICKER)
	if game.lunch.gold.count(true)==3:available.append(LUNCH_STICKER)
	if game.wallet.completed.has("club-round-2"):available.append(CHAMP_STICKER)
	if not game.coast_clock.record.is_empty():available.append(COAST_STICKER)
	if "end1" in game.campaign.logbook.messages:available.append(WIND_STICKER)
	if "end2" in game.campaign.logbook.messages:available.append(GOLD_STICKER)
	for id in JOB_STICKERS:
		if game.campaign.logbook.done.has(id):available.append(JOB_STICKERS[id])
	return available

func apply(city: Node3D, car: Node3D, index: int) -> void:
	var previous := car.get_node_or_null("BumperSticker")
	if previous != null:
		car.remove_child(previous)
		previous.queue_free()
	car.set_meta("sticker", index)
	if index < 0:
		return
	var mount := Node3D.new()
	mount.name = "BumperSticker"
	# Fit below the plate at the crown of each bumper. The short
	# off-roader has a recessed tailgate below the spare wheel.
	var id:int = car.get_meta("series",0)
	var high:float = [.463,.321,.317,.46,.46,.533,.373,.602,.468,.579][id]
	var rear := 2.28*float(car.get_meta("length_ratio",1.))
	var offset := .08 if id in [6,7,9] else .043
	mount.position = Vector3(0,high,rear+offset-(.21 if id==6 else 0.))
	if id in [3,4]:mount.position = Vector3(0,.46,2.31)
	if car.has_meta("wagon"):mount.position = Vector3(0,.467,2.185)
	car.add_child(mount)
	if not vinyl_materials.has(index):
		var vinyl := ShaderMaterial.new()
		vinyl.shader = preload("res://scripts/bumper_vinyl.gdshader")
		vinyl.set_shader_parameter("ink", COLORS[index])
		vinyl.set_shader_parameter("garden_permit", index == GARDEN_STICKER)
		vinyl.set_shader_parameter("air_shipping_label", index == SPARE_BREEZE_STICKER)
		vinyl.set_shader_parameter("transit_display", index == COMEDY_TRANSIT_STICKER)
		vinyl.set_shader_parameter("newspaper", index == DRAFT_COMPLETE_STICKER)
		vinyl.set_shader_parameter("return_label", index == RETURN_STICKER)
		vinyl.set_shader_parameter("laundry_label", index == LAUNDRY_STICKER)
		vinyl.set_shader_parameter("forecast_label", index == FORECAST_STICKER)
		vinyl.set_shader_parameter("photo_label", index == PHOTO_TOUR_STICKER)
		vinyl.set_shader_parameter("shop_window_label", index == WINDOW_SHOPPER_STICKER)
		vinyl.set_shader_parameter("silence_label", index == SILENCE_EXPRESS_STICKER)
		vinyl.set_shader_parameter("lunch_label",index==LUNCH_STICKER)
		vinyl.set_shader_parameter("title_belt",index==CHAMP_STICKER)
		vinyl.set_shader_parameter("coast_label",index==COAST_STICKER)
		vinyl.set_shader_parameter("single",index-35 if index in [WIND_STICKER,GOLD_STICKER] else 0)
		vinyl.set_shader_parameter("odd_job",maxi(0,index-GOLD_STICKER))
		vinyl_materials[index] = vinyl
	city.block(mount, Vector3.ZERO, Vector3(0.76, 0.117, 0.010), COLORS[index], false).material_override = vinyl_materials[index]
	var words: Label3D = city._sign(mount, TEXTS[index], Vector3(0, 0, 0.007), 24, Color("fff4d8"))
	words.outline_size = 0
	words.pixel_size = 0.0017
	if index in JOB_STICKERS.values():
		words.position.x=.035
		words.font=city.boulevard.display_font()
		var extent:=words.font.get_string_size(words.text,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x
		words.pixel_size=minf(.00207,.578/maxf(1.,extent))
		words.modulate=Color("ffefd3")
	if index in [WIND_STICKER,GOLD_STICKER]:
		words.position.x=.034
		words.font=city.boulevard.display_font()
		words.pixel_size=.00212
		words.modulate=Color("feefbf")
	if index==COAST_STICKER:
		words.font=city.boulevard.display_font()
		words.pixel_size=.00172
		words.modulate=Color("feea8d")
	if index == CHAMP_STICKER:
		words.font=city.boulevard.display_font()
		words.pixel_size=.00234
		words.modulate=Color("ffdb88")
	if index == LUNCH_STICKER:
		words.position.x = .041
		words.font = city.boulevard.display_font()
		words.pixel_size = .00216
	if index == PHOTO_TOUR_STICKER:
		words.position.x = 0.048
	if index == WINDOW_SHOPPER_STICKER:
		words.position.x = 0.052
		words.pixel_size = 0.00146
	if index == LAUNDRY_STICKER or index == FORECAST_STICKER:
		words.pixel_size = 0.00145
	if index == SILENCE_EXPRESS_STICKER:
		words.position.x = 0.045
		words.pixel_size = 0.00155
	if index == GARDEN_STICKER:
		words.position.x = 0.042
		var seal: Label3D = city._sign(mount, "GC", Vector3(-0.29, 0, 0.007), 21, Color("34341d"))
		seal.outline_size = 0
		seal.pixel_size = 0.0014
	elif index == SPARE_BREEZE_STICKER:
		words.position.x = 0.057
	elif index == COMEDY_TRANSIT_STICKER:
		words.position.x = 0.045
		words.modulate = Color("ffce75")
		var route_number: Label3D = city._sign(mount, "05", Vector3(-0.29, 0, 0.007), 22, Color("ffce75"))
		route_number.pixel_size = 0.0017
		route_number.outline_size = 0
	elif index == CURATOR_QUIZ_STICKER:
		words.position.x = 0.045
		var seal: Label3D = city._sign(mount, "A+", Vector3(-0.28, 0, 0.007), 23, Color("ffbc83"))
		seal.rotation.z = -0.10
		seal.pixel_size = 0.0018
		seal.outline_size = 0
