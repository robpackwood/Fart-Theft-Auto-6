extends Node3D

const ObjectValues := preload("res://scripts/object_values.gd")

const Units := preload("res://scripts/units.gd")

const CYAN := Color("45d9f2")
const LIME := Color("b7f53a")
const NAVY := Color("17233b")
const CREAM := Color("fff1d5")
const CORAL := Color("ff785f")

const START := Vector3(0, 0, 6)
const POLICE_START := Vector3(0, 0, -22)
const GRID_CELL := 2.3

var city := preload("res://scripts/city.gd").new()
const Attention := preload("res://scripts/citizen_attention.gd")
var art := preload("res://scripts/actor_art.gd").new(city)
var sound := preload("res://scripts/game_audio.gd").new()
const TOKENS := [Vector3(11.5, 0, -5.7), Vector3(57.5, 0, -28.7), Vector3(-80.5, 0, 63.3), Vector3(92, 0, 57.5), Vector3(0, 0, 101)]
var tokens: Array[Node3D] = []
var collected := 0
var reviewed: Dictionary = {}
var draft_editions: Dictionary = {}
var review_signs: Dictionary = {}
var bench_prompt: Label3D
var garden_talk_prompt: Label3D
var critic_reward_earned := false
var drains_inspected := 0
const POSTCARD_DELIVERY := "Eventually Express"
const POSTCARD_DROP := Vector3(-86.8, 0, 102.0)
const POSTCARD_CURB := Vector3(-89.55, 0, 102.0)
var postcard_state := 0
var postcard_handoff: Label3D
var delivered_postcard: Node3D
const DRAIN_REPORTS := [
	"The storm drain is rated for rain. Soup requires a permit, a ladle, and a convincing explanation.",
	"Inspection found one noodle. The drain denies it was served with bread.",
	"Final report filed. The city has classified chowder as a solid."
]
const DRAIN_BULLETIN := "PUBLIC WORKS · CHOWDER NOTICE\nChowder now counts as a solid. Please put leftovers in the bin.\nThe noodle remains in municipal custody."
const DRAIN_FOLLOW_UPS := [
	"This drain has applied for a transfer to a quieter puddle.",
	"The noodle requested a lawyer. Public Works assigned it a fork.",
	"Chowder can appeal once it proves it can stand on its own."
]
const LEGACY_REVIEW_COUNT := 10
const REVIEW_SPOTS := {
	Vector3(-3.5, 0, 12): "BEAN THERE — Five stars. I could hear my espresso thinking.",
	Vector3(23, 0, 15): "GAS CITY TRANSIT — The bus was late. The smell arrived early.",
	Vector3(-46, 0, 23): "EXHAUSTED AUTO — Mechanic says the noise is coming from the driver.",
	Vector3(69, 0, -41): "GRAND ARCADE — They banned the fog machine and invited me anyway.",
	Vector3(-69, 0, 69): "FREIGHT OFFICE — Contents marked fragile. Staff marked nauseous.",
	Vector3(34.5, 0, 3.4): "MUSEUM OF BAD SCIENCE — The gift shop sells empty jars at full price. Ask about the loan forms after the tour.",
	Vector3(-34.5, 0, -3.5): "SILENT BUT DEADLY — I stayed for the encore. The exit was downwind.",
	Vector3(38, 0, 46): "BREEZE MARKET — The vendor promised locally sourced air. I watched them refill it.",
	Vector3(23, 0, 38): "DENT & DENIAL — The receipt says 'pre-existing feelings.' The bumper looks great.",
	Vector3(-80.5, 0, -26): "SUSPICIOUS FREIGHT — The auditor told me to read the labels. One of them took that personally.",
	Vector3(0, 0, -58): "NORTH GAS CITY WEATHER DESK — Forecast called for a light breeze. It showed up carrying furniture.",
	Vector3(57.5, 0, 23): "CURBSIDE PERMIT OFFICE — I applied to stand here. They told me to take a seat.",
	Vector3(-46, 0, -78): "CITY ROAD CREW — They filled the pothole. Now it charges rent.",
	Vector3(69, 0, 82): "SOUTH GAS CITY LOST PROPERTY — Someone turned in a second wind. I’m still waiting for my first.",
	Vector3(-92, 0, -56): "PARKING APPEALS — I proved my car was somewhere else. They mailed the other street a ticket.",
	Vector3(92, 0, 34): "MUNICIPAL CLOCK REPAIR — They said to come back at five. Which of the clocks am I supposed to believe?",
	Vector3(46, 0, -103): "NORTH END LAUNDRETTE — The dryer has a lint setting and a geological setting.",
	Vector3(-23, 0, 102): "DEPARTMENT OF DEAD ENDS — The receptionist told me to go straight until my expectations met reality.",
	Vector3(-92, 0, 101): "LAST STOP UMBRELLAS — Lifetime warranty. The umbrella has already made its peace.",
	Vector3(97, 0, -103): "NORTH EDGE POST OFFICE — My postcard arrived before I did. It asked why I was taking so long.",
	Vector3(-103, 0, -92): "WEST YARD PALLET EXCHANGE — They asked if my pallet was single. I said it was seeing a forklift."
}
var traffic: Array[Node3D] = []
var next_registration := 1
const PEDESTRIAN_REACTIONS := [
	{"pause": 0.16, "speed": 2.65, "lean": 0.19, "line": "Taxi! Somewhere upwind!"},
	{"pause": 0.52, "speed": 1.55, "lean": -0.24, "line": "Wait. Is that cumin?"},
	{"pause": 0.31, "speed": 2.20, "lean": 0.28, "line": "You could have just said excuse me."}
]
var vehicle_obstacles: Array[Node3D] = []
var traffic_routes: Array[PackedVector3Array] = []
var traffic_stops: Array[int] = []
var traffic_speed: Array[float] = []
var patrol_grid := AStarGrid2D.new()
var wagon_route_grid := AStarGrid2D.new()
var wagon_wipers: Dictionary[Node3D, MeshInstance3D] = {}
var roof_tags: Dictionary[Node3D, Label3D] = {}
var wiper_cycle := 0.0
var pedestrian_route_grid := AStarGrid2D.new()
var patrol_route := PackedVector2Array()
var route_timer := 0.0
var delivery_marker: Node3D
var clothesline_swatches: Array[Node3D] = []
var forecast_office_readout: Label3D
var forecast_office_reset: Tween
var showers_readout: Label3D
var showers_reset: Tween
var fog_archive_label: Label3D
var fog_archive_reset: Tween
var rain_depot_notice: Label3D
var rain_depot_reset: Tween
var umbrella_pivot: Node3D
var umbrella_readout: Label3D
var umbrella_test: Tween
var umbrella_test_gust := 0.0
var clothesline_road_sign: Label3D
var clothesline_finish_flash: Tween
var lint_readout: Label3D
var lint_readout_reset: Tween
var sock_intake_status: Label3D
var sock_intake_reset: Tween
var spin_doctor_readout: Label3D
var spin_doctor_cycle: Tween
var spin_doctor_exam: Tween
var delivery_arrow: Label
var shop_parking_marker: Node3D
const SEDAN := {"name": "CITY SEDAN", "power": 18.0, "brakes": 25.0, "top": 25.0, "turn": 1.5}
const WAGON := {"name": "GROCERY GETAWAY", "power": 13.5, "brakes": 23.0, "top": 20.0, "turn": 1.23}
const SPORT := {"name": "BREEZE GT", "power": 23.0, "brakes": 29.0, "top": 31.0, "turn": 1.65}
var destination_map := preload("res://scripts/destination_map.gd").new()
var news_strip: Label
var best_score := 0
var record_timer := 0.0
var hot_box_fraction := 0.0
var hot_box_time := 0.0
var delivery_time := 0.0
const DELIVERY_CHECKPOINT_RADIUS := 3.15
var replay_delivery := -1
var replay_crates_intact := true
var replay_cargo: Node3D
var replay_cargo_wood := ShaderMaterial.new()
var clean_deliveries: Dictionary = {}
var delivery_bests: Dictionary = {}
var wet_delivery_bests: Dictionary = {}
var replay_splits := PackedFloat32Array()
var replay_best_splits: Dictionary[Vector2i, PackedFloat32Array] = {}

var replay_started_wet := false
var replay_weather_changed := false
var delivery_index := 0
const PERMIT_ROUTE := 11
const RETURN_ROUTE := 12
const LAUNDRY_ROUTE := 13
const FORECAST_ROUTE := 14
const SILENCE_ROUTE := 15
const ROUTES := {
	3: {"name": "CRAVE CRATE EXPRESS", "time": 48.0, "points": [Vector3(-23, 0, 13), Vector3(-23, 0, -17), Vector3(0, 0, -38)]},
	4: {"name": "FREIGHT DISTRICT RUN", "time": 62.0, "points": [Vector3(-69, 0, -23), Vector3(-92, 0, 0), Vector3(-92, 0, 46), Vector3(-69, 0, 69)]},
	6: {"name": "CROSSTOWN FINALE", "time": 84.0, "points": [Vector3(-46, 0, 69), Vector3(23, 0, 69), Vector3(69, 0, 23), Vector3(92, 0, -46), Vector3(69, 0, -92)]},
	8: {"name": "NIGHT SHIFT", "time": 68.0, "points": [Vector3(92, 0, -23), Vector3(92, 0, 46), Vector3(46, 0, 69), Vector3(0, 0, 69)]},
	PERMIT_ROUTE: {"name": "URGENT WINDOW FORMS", "time": 72.0, "points": [Vector3(23, 0, 46), Vector3(46, 0, 23), Vector3(46, 0, -23), Vector3(23, 0, -69)]},
	RETURN_ROUTE: {"name": "RETURN TO VENDOR", "time": 78.0, "points": [Vector3(-92, 0, -69), Vector3(-69, 0, -46), Vector3(-46, 0, -69), Vector3(-23, 0, -46)]},
	LAUNDRY_ROUTE: {"name": "THE SPIN CYCLE", "time": 76.0, "points": [Vector3(23, 0, 69), Vector3(69, 0, 69), Vector3(69, 0, 23), Vector3(23, 0, 23)]},
	FORECAST_ROUTE: {"name": "FORECAST TO GO", "time": 82.0, "points": [Vector3(-46, 0, -92), Vector3(0, 0, -92), Vector3(0, 0, -69), Vector3(46, 0, -69), Vector3(46, 0, -92)]},
	SILENCE_ROUTE: {"name": "SILENCE EXPRESS", "time": 76.0, "points": [Vector3(23, 0, 92), Vector3(69, 0, 92), Vector3(69, 0, 69), Vector3(92, 0, 69), Vector3(92, 0, 92)]}
}
const DELIVERY_RECEIPTS := {
	3: [
		"Room 604 ordered 48 sliders. One fork.",
		"Room 604 just called down for a match.",
		"New sign in the elevator. Max occupancy 12, or the guy in 604."
	],
	4: [
		"Forklift’s out. How much can you bench?",
		"Turns out the pallet’s empty. Just the smell has weight.",
		"They’ve bottled it. Want a sample?",
		"Sign here. Little lower. With the other end of the pen."
	],
	6: [
		"Five orders of chili. Hold the beans.",
		"The cook read that as “double the beans.”",
		"Reception’s empty. Leave it by the fern.",
		"Someone on four just opened every window.",
		"Five complaints. Six if you count the fern."
	],
	8: [
		"Overnight delivery. Don’t wake the clerk.",
		"Lift with your knees. Clench everything else.",
		"That was a floorboard, right?",
		"The clerk’s awake. So’s the next shift."
	],
	PERMIT_ROUTE: [
		"“You need a permit to open a window.”",
		"“You need all six signatures on one sheet.”",
		"“And what exactly is the emergency?”",
		"“Oh. Here. Take the whole window.”"
	],
	RETURN_ROUTE: [
		"“What seems to be wrong with the cushion?”",
		"“It’s supposed to make that noise.”",
		"“Sir, that’s not a scratch-and-sniff sticker.”",
		"“I’ll get your refund. Leave it outside.”"
	],
	LAUNDRY_ROUTE: [
		"A black sock, a white sock and a pair of shorts walk into a dryer.",
		"Twenty minutes later the black sock comes out alone.",
		"We found the white sock in the lint trap. It’s gray.",
		"The shorts are still doing time."
	],
	FORECAST_ROUTE: [
		"Rain gauge is full. It was upside down.",
		"Fog bank spotted six inches off the ground.",
		"Three umbrellas just turned inside out.",
		"That’s the fourth time the wind’s changed since lunch.",
		"False alarm. The tour bus has left the chili festival."
	],
	SILENCE_ROUTE: [
		"The clerk mouths “thank you.”",
		"You tiptoe past a roll of bubble wrap.",
		"The scale reads zero decibels.",
		"The committee applauds in sign language.",
		"The warden’s opening it now. He’s got an electric drill."
	]
}
const DELIVERY_HANDOFFS := {
	3: ["BUILDING CONCIERGE", "WITNESS NAPKIN DESK", "FREIGHT ELEVATOR"],
	4: ["FORKLIFT DISPATCH", "WAREHOUSE INTAKE", "AIR CUSHION TEST BAY", "FREIGHT SIGN-OFF"],
	6: ["RECEIPT RECEPTION", "THE CURB", "OFFICE FERN", "WINDOWS DEPARTMENT", "COMPLAINTS INTAKE"],
	8: ["GRAVEYARD CLERK", "QUIET LOADING DOCK", "BREAKFAST UNDER NDA", "MOONLIGHT DISPATCH"],
	PERMIT_ROUTE: ["INTAKE DESK", "VENTILATION COMMITTEE", "AIR INSPECTOR", "PERMIT OFFICE"],
	RETURN_ROUTE: ["RETURNS DESK", "EMPTY BOX INTAKE", "QUALITY CONTROL", "REFUND OFFICE"],
	LAUNDRY_ROUTE: ["STRAY SOCK INTAKE", "SPIN DOCTOR", "LINT WEIGH STATION", "PUBLIC CLOTHESLINE"],
	FORECAST_ROUTE: ["RAIN GAUGE DEPOT", "FOG ARCHIVE", "UMBRELLA TEST BAY", "SCATTERED SHOWERS DESK", "NORTH FORECAST OFFICE"],
	SILENCE_ROUTE: ["WHISPER DISPATCH", "QUIET ARCHIVE", "MUNICIPAL VOLUME SCALE", "INDOOR VOICE COMMITTEE", "QUIET PARK WARDEN"]
}
const FREIGHT_WAYBILL_NOTES := [
	"FORKS MUST BE PRESENT",
	"COUNT THE GAPS, TOO",
	"NO TESTING WITH TEETH",
	"PENCIL ONLY, PLEASE",
]
const NIGHT_SHIFT_WAYBILL_NOTES := [
	"RING BELL QUIETLY",
	"NO LOUD THINKING",
	"TOAST OFF THE RECORD",
	"MOON WILL NOT SIGN",
]
const SILENCE_WAYBILL_NOTES := [
	"NO BUBBLE WRAP",
	"FILE UNDER SHHH",
	"TARE WEIGHT: ONE SIGH",
	"APPROVED BY NOD",
	"RING BELL IN YOUR HEAD",
]
const DELIVERY_BULLETINS := {
	3: "FOOD DESK   Room 604 just checked out. We’ve got a crew up there counting the windows.",
	4: "PORT   You can buy the bottled version at the gift shop. Ask for Eau de Toilet.",
	6: "OFFICE NEWS   The fern’s been moved to the roof. It’s pointing at the stairs.",
	8: "LATE NEWS   Engineers found no fault in the floorboards. Dave, we know it was you.",
	PERMIT_ROUTE: "CITY HALL   For the first time in 40 years, all six inspectors agreed on something.",
	RETURN_ROUTE: "RECALL   Customers returning a whoopee cushion can stop sending us samples.",
	LAUNDRY_ROUTE: "LATE NEWS   The shorts are out on parole. They’re wearing an ankle sock.",
	FORECAST_ROUTE: "WEATHER   Clear skies ahead. Unless you’re driving behind that bus.",
	SILENCE_ROUTE: "QUIET PARK   The warden’s fired up his drill. We’ll have more as soon as we can hear it."
}
const REFUND_SIGN_OFFSET := Vector3(5.45, 0.14, 5.8)
const REFUND_READER_OFFSET := Vector3(5.45, 0.0, 6.52)
const REFUND_POLICY_SPOT := Vector3(-23, 0, -46) + REFUND_READER_OFFSET
const CLOTHESLINE_OFFSET := Vector3(5.51, 0.14, 7.05)
const CLOTHESLINE_READER := Vector3(23, 0, 23) + Vector3(4.86, 0, 7.05)
const FORECAST_OFFICE_READER := Vector3(50.78, 0, -83.6)
const CITYWIDE_DELIVERY_ROUTES := [3, 4, 6, 8]
const SURVEY_POINTS := [Vector3(11.5, 0, -5.7), Vector3(57.5, 0, -28.7), Vector3(-80.5, 0, 63.3)]
const SURVEY_SITES := ["DUCK POND", "BREEZE GARDEN", "FOUNTAIN SQUARE"]
const SURVEY_CURBS := [Vector3(11.5, 0, -2.5), Vector3(57.5, 0, -25.5), Vector3(-80.5, 0, 66.5)]
const SURVEY_NOTES := [
	"DUCK POND — The ducks declined to provide a reference sample.",
	"BREEZE GARDEN — The wind sock has requested a second opinion.",
	"FOUNTAIN SQUARE — The water passed. The air has appealed."
]
var survey_boards: Array[Label3D] = []
var garden_windsock: Node3D
const GARAGE := Vector3(-92, 0, -46)
var survey_index := 0
var published_survey_count := 0
var read_fountain_ordinances: Dictionary = {}
var field_guide: Dictionary = {}
var read_shop_notices: Dictionary[String, bool] = {}
const SEED_ERRAND := "Pending Germination"
const PLANTING_RECEIPT := "FILED IN SOIL · Three seedlings received. The weeds have retained counsel."
var seed_errand_stage := 0
var seed_packet: Node3D
var seed_stand_status: Label3D
var carried_seed_packet: Node3D
var ordinance_reading_ring: MeshInstance3D
var next_fountain_wish := 0
var fountain_wishes_filed := 0
const FOUNTAIN_WISHES := [
	"Wish received. Processing time is three to five miracles.",
	"Your wish has been forwarded to the Department of Unlikely Outcomes.",
	"Please keep your receipt in case your wish comes true twice.",
	"Your wish for fewer forms has been approved. Please initial pages four through nine.",
	"The duck has reviewed your request and eaten the supporting bread.",
	"Your wish has been granted in principle. Reality has filed an appeal.",
	"Your wish for peace and quiet has been approved. Please collect it at the brass band rehearsal.",
	"We found your lost keys. The duck refuses to say what it has been driving.",
	"Unlimited wishes are available in the staff fountain. It is currently out of water.",
	"Your wish for a raise has been forwarded to the drawbridge operator.",
]
var supervisor_wish_filed := false
var spare_breeze_stage := 0
var carried_spare_breeze: Node3D
var delivered_spare_breeze: Node3D
const WIND_APPEAL := "The Wind Appeal"
const WIND_APPEAL_SPOT := Vector3(-3.0, 0, 103.0)
const WIND_APPEAL_CURB := Vector3(-3.0, 0, 99.0)
var wind_appeal_stage := 0
var wind_appeal_sign: Label3D
var wind_appeal_copy: Node3D
var carried_appeal_copy: Node3D
var appeal_copy_stride := 0.0
var wind_appeal_sock: Node3D
var patrol_event := false
var campaign_completed := false
var handoff_status: Label3D
var inspection_time := 0.0
var inspection_index := 0
var inspection_sockets: Array[MeshInstance3D] = []
const INSPECTION_LIMIT := 55.0
const INSPECTION_NOTES := [
	"Sample sealed. The lid has asked for hazard pay.",
	"Wind direction confirmed. It was trying to leave.",
	"Lab says the sample is technically a solid argument."
]
var inspection_best := 0.0
var news_seen: Dictionary = {}
const NEWS := {
	1: "SPORTS   Three down. Fourth judge gives it a nine.",
	2: "TRAFFIC   Police are following the blue car at a very respectful distance.",
	5: "BUSINESS   The silent bean trials are over. We’ll know the results in a minute.",
	7: "GARDEN   Botanist discovers the tootlip. Smells like a rose for about a second.",
	9: "WEATHER   South wind expected at noon. Bean festival ends at eleven.",
	10: "CITY HALL   The mayor denies farting, then asks if anyone else can taste the onions."
}
const INSPECTION_STOPS := [Vector3(11.5, 0, -5.7), Vector3(23, 0, -23), Vector3(46, 0, -23), Vector3(57.5, 0, -28.7)]
const DOWNTOWN := Vector3(69, 0, -23)
const AIR_REPORT_BOARD := Vector3(74.5, 0, -16.7)
const AIR_REPORT_ACCESS := AIR_REPORT_BOARD + Vector3.LEFT
const AIR_REPORT_CURB := Vector3(71.5, 0, -16.7)
var filed_air_samples: Array[int] = []
var air_report_status: Label3D
var air_appeal_seal: Node3D
const SAMPLE_ROLES := [
	"VENTILATION", "HUMAN RESOURCES", "VISITOR SERVICES",
	"FACILITIES", "COMPLIANCE", "PUBLIC RELATIONS"
]
const SAMPLE_FINDINGS := [
	"Ventilation has requested a transfer.",
	"Human Resources is opening a window and a case.",
	"Visitor Services has downgraded the lobby to outdoors.",
	"Facilities has logged the breeze as unplanned maintenance.",
	"Compliance needs to know whether the cloud signed in.",
	"Public Relations is calling it an unsolicited release."
]
var downtown_tags := 0
var downtown_sampled: Dictionary = {}
var player: Node3D
var roadshow: Control
var view_lens: ShaderMaterial
var camera: Camera3D
var close_camera := true
var coast_clock:=preload("res://scripts/coast_clock.gd").new()
var coastal_drive := false
var coast_distance := 0.0
var coast_next := 0
var coast_elapsed := 0.0
var camera_zoom := 1.0
const StreetMotion := preload("res://scripts/street_motion.gd")
var crowd_tick := 0
var walkers_grid := preload("res://scripts/street_grid.gd").new()
var cars_grid := preload("res://scripts/street_grid.gd").new()
var walking_pass := false
var traffic_tick := 0
var fragile_air := preload("res://scripts/fragile_air.gd").new()
var air_miles := preload("res://scripts/air_miles.gd").new()
var lunch := preload("res://scripts/lunch_rush.gd").new()
var tax:=preload("res://scripts/gas_tax.gd").new()
var street_guide := preload("res://scripts/street_guide.gd").new()
var club:=preload("res://scripts/fart_club.gd").new()
var pranks:=preload("res://scripts/prank_rack.gd").new()
var boxing:=preload("res://scripts/wind_boxing.gd").new()
var pursuit:=preload("res://scripts/pursuit.gd").new()
var patrol_effects := preload("res://scripts/patrol_effects.gd").new()
var radio := preload("res://scripts/city_radio.gd").new()
var bumper_stickers := preload("res://scripts/bumper_stickers.gd").new()
var footstep_audio := preload("res://scripts/footstep_audio.gd").new()
var wet_footsteps := preload("res://scripts/wet_footsteps.gd").new()
var wallet:=preload("res://scripts/wallet.gd").new()
var nitrous:=preload("res://scripts/nitrous.gd").new()
var pushes:=preload("res://scripts/vehicle_push.gd").new()
var immersion:=preload("res://scripts/immersion.gd").new()
var boarding:=preload("res://scripts/boarding.gd").new()
var vehicle_effects := preload("res://scripts/vehicle_effects.gd").new()
var wrecks:=preload("res://scripts/wrecks.gd").new()
var rollovers := preload("res://scripts/rollovers.gd").new()
var panic := preload("res://scripts/street_panic.gd").new()
var injuries := preload("res://scripts/pedestrian_impacts.gd").new()
var bodywork := preload("res://scripts/bodywork.gd").new()
var impact_cooldown := 0.0
var horn_cooldown := 0.0
var camera_shake := 0.0
var hit_count := 0
const INSURANCE_NOTICES := [
	"The airbags didn’t go off. You did.",
	"Leave a note. Preferably a different one.",
	"Check the tires. Then your pants.",
	"That’ll buff out. The smell won’t.",
	"Insurance wants to know which end backfired.",
	"Please exchange names and air fresheners."
]
var hud: Label
var depot:=preload("res://scripts/motor_pool.gd").new()
var metro:=preload("res://scripts/skyrail.gd").new()
var backlot:=preload("res://scripts/backlot.gd").new()
var midway:=preload("res://scripts/midway.gd").new()
var carts:=preload("res://scripts/curb_dogs.gd").new()
var stores:=preload("res://scripts/counter_service.gd").new()
var campaign:=preload("res://scripts/story_director.gd").new()
var game_interface := preload("res://scripts/game_interface.gd").new()
var tootorial:Control
var banner: Label
var cars: Array[Node3D] = []
var people: Array[Node3D] = []
var clouds: Array[Node3D] = []
const Plume:=preload("res://scripts/gas_plume.gd")
const MAX_PLUMES:=18
var _plume_pool:Array[Plume]=[]
var police: Node3D
# Identity survives a respray and mission resets, independent of the driver.
var player_car: Node3D
var current_car: Node3D
var gas := 100.0
var score := 0
var heat := 0.0
var combo := 0
var combo_time := 0.0
var cabin := 0.0
var windows_open := false
var passenger := false
var curb_pickup := preload("res://scripts/curb_pickup.gd").new()
var arrest_timer := 0.0
var dash := preload("res://scripts/gas_dash.gd").new()
var street := preload("res://scripts/street_banter.gd").new()
var wedding := preload("res://scripts/wedding.gd").new()
var using_pad := false
var pad_device := 0
var view_yaw := 0.0
var view_tilt := 0.0
var look_hold := 0.0
var camera_subject: Node3D
var rear_view := false
var rear_held := 0.0
var camera_cut := false
var mission := 0
var running := false
var paused := false
var photo_tour := preload("res://scripts/photo_tour.gd").new()
var photo_mode := preload("res://scripts/photo_mode.gd").new()
var showing_help := false
var message_time := 0.0
var yield_feedback := 0.0
var yield_notice_shown := false
var yield_notice := 0
var next_crossing_tip:=.0
var next_claim:=.0
const YIELD_NOTICES := [
	"Crosswalk   •   Tap %s to honk",
	"Tap %s to clear the lane",
]
var fart_cooldown := 0.0
const JUMP_SECONDS := 0.86
var chase_roll := 0.0
var chase := preload("res://scripts/chase_camera.gd").new()
var debris := preload("res://scripts/loose_props.gd").new()
var runner := preload("res://scripts/runner.gd").new()
var jump_time := 0.0
var jump_height := 0.0
var npc_ids: Dictionary = {}
var game_time := 0.0
const QUIET_TEST_DURATION := 12.0
var quiet_test_remaining := 0.0
var quiet_test_passed := false
var next_echo_reply := 0
var echo_sample_taps := 0
var echo_calibrated := false
var terrace_mail_sent := false
var terrace_mail_flying := false
const ECHO_SAMPLE_TAPS := [3, 2, 4, 3]
const ECHO_REPLIES := [
	"Hello, hello. The second hello may take three to five business days.",
	"Can you hear me? We can hear you. We were hoping you couldn't hear us.",
	"Testing, testing. Two tests were received. Only one was budgeted.",
	"Anyone there? Anyone there? Sorry, that's all it knows."
]
var quiet_park_honk_count := 0
var quiet_park_ranger: Node3D
const QUIET_PARK_HORN_WARNINGS := [
	"Your horn has been towed. You can collect it after a minute of silence.",
	"Second warning. The muffler would roll over in its grave if it had wheels.",
	"We'll waive the fine if you mime an apology."
]
const PREVAILING_WIND := Vector3(0.45, 0, -0.15)
const Relief := preload("res://scripts/relief.gd")
var terrain:=Relief.new()
var pacing:=preload("res://scripts/frame_pacing.gd").new()
const IslandCrowds:=preload("res://scripts/island_crowds.gd")
var island_crowds:=IslandCrowds.new()
var island_traffic:=preload("res://scripts/island_traffic.gd").new()
var wind := PREVAILING_WIND

func _ready() -> void:
	if art.reflected.field:
		RenderingServer.frame_pre_draw.connect(_reflection_frame)
	get_window().title = "Fart Theft Auto 6  •  Gas City"
	if OS.has_feature("editor") or OS.has_feature("gas_metal"):
		var notes := load("res://scripts/dev_notes.gd") as GDScript
		var inbox: String = notes.local_inbox()
		if not inbox.is_empty():
			var overlay = notes.new()
			overlay.notes_dir = inbox
			add_child(overlay)
	add_child(sound)
	add_child(radio)
	add_child(vehicle_effects)
	add_child(boarding)
	add_child(nitrous)
	add_child(rollovers)
	add_child(injuries)
	add_child(panic)
	add_child(wet_footsteps)
	add_child(footstep_audio)
	add_child(debris)
	setup_inputs()
	add_child(fragile_air)
	build_city()
	photo_tour.shots.append(city.skyline_photo_target)
	photo_tour.shots.append(city.QUIET_PARK_PHOTO_TARGET)
	build_actors()
	add_child(air_miles)
	air_miles.build(self)
	add_child(campaign)
	campaign.prepare(self)
	wallet.load_career(campaign.logbook.avatar!=0)
	tax.setup(self)
	lunch.setup(self)
	wallet.apply(self)
	wallet.changed.connect(wallet.apply.bind(self))
	build_ui()
	pursuit.build_ui(self)
	boxing.setup(self)
	pranks.setup(self)
	street_guide.setup(self)
	add_child(immersion)
	immersion.build(self)
	add_child(wrecks)
	wrecks.build(self)
	_build_delivery_marker()
	_build_delivery_waybills(4, "FreightWaybill", FREIGHT_WAYBILL_NOTES)
	_build_delivery_waybills(8, "NightShiftWaybill", NIGHT_SHIFT_WAYBILL_NOTES, true)
	_build_delivery_waybills(SILENCE_ROUTE, "SilenceWaybill", SILENCE_WAYBILL_NOTES, true)
	_build_shop_parking_marker()
	_build_refund_office_sign()
	_build_public_clothesline()
	_build_spin_doctor()
	_build_lint_station()
	_build_sock_intake()
	_build_rain_gauge_depot()
	_build_fog_archive()
	_build_umbrella_bay()
	_build_showers_desk()
	_build_forecast_office()
	_build_collectibles()
	_build_reviews()
	preload("res://scripts/interaction_markers.gd").new().setup(self)
	_refresh_wishing_ledger()
	_load_record()
	coast_clock.load_best()
	_load_side_progress()
	add_child(wedding)
	wedding.setup(self)
	add_child(dash)
	campaign.build()
	stores.setup(self)
	metro.setup()
	midway.trip.setup(midway)
	if get_tree().has_meta("opening_maps"):
		get_tree().remove_meta("opening_maps")
	show_title()
	var settings := ConfigFile.new()
	var has_graphics := settings.load("user://graphics.cfg") == OK
	if has_graphics:
		pacing.restore_limit(int(settings.get_value("graphics","frame_limit",0)))
	if city.forward_lighting.active:
		if has_graphics:
			pacing.automatic=bool(settings.get_value("graphics","auto_scale",true))
			_select_quality(bool(settings.get_value("graphics","balanced",false)))
		else:
			_select_quality(false)
		get_window().size_changed.connect(_resize_world)
	add_child(island_crowds)
	island_crowds.setup(self)
	island_crowds.set_process(false)
	city.pavement_service.staff(city,art)
	city.public_works.staff(city,art)
	preload("res://scripts/street_detail.gd").prepare(city)
	city.lettering.prepare_world(self)
	add_child(preload("res://scripts/render_report.gd").new())
	if get_tree().has_meta("start_fresh_story"):
		var chosen:int=get_tree().get_meta("start_fresh_story")
		get_tree().remove_meta("start_fresh_story")
		campaign.start_as.call_deferred(chosen)
	elif get_tree().has_meta("play_after_tootorial"):
		get_tree().remove_meta("play_after_tootorial")
		game_interface.settings_panel.play_story.call_deferred()
	elif DisplayServer.get_name()!="headless":
		_prepare_streets.call_deferred()

func _prepare_streets()->void:
	var tree:=get_tree()
	if tree.current_scene!=self or tree.has_meta("streets_ready") or running:return
	if get_node("RenderReport").automatic or OS.get_cmdline_user_args().has("--skip-warmup"):return
	tree.set_meta("streets_ready",true)
	preload("res://scripts/street_warmup.gd").new().warm(self)

func _resize_world() -> void:
	if pacing.automatic:
		pacing.resize(get_viewport())

func _select_quality(balanced: bool) -> void:
	if not city.forward_lighting.active:
		return
	city.forward_lighting.set_balanced(balanced)
	city.island.set_tracing(not balanced)
	var viewport := get_viewport()
	# Reduce 3D cost independently of the dashboard on high-density Mac displays.
	viewport.msaa_3d = Viewport.MSAA_DISABLED if balanced else Viewport.MSAA_4X
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	# Keep silhouette changes close to a pixel, including on an approach
	# with a narrow lens. Balanced still retires fine geometry earlier.
	viewport.mesh_lod_threshold = 1.88 if balanced else 1.32
	pacing.reset(balanced)
	pacing.apply(viewport,city.forward_lighting)
	set_meta("quality_name","Balanced" if balanced else "High")

func _toggle_quality() -> void:
	if not city.forward_lighting.active:
		return
	_select_quality(not city.forward_lighting.balanced)
	_save_graphics()

func _toggle_scaling()->void:
	if not city.forward_lighting.active:return
	pacing.automatic=not pacing.automatic
	pacing.reset(city.forward_lighting.balanced)
	pacing.apply(get_viewport(),city.forward_lighting)
	_save_graphics()

func _save_graphics()->void:
	var settings := ConfigFile.new()
	settings.load("user://graphics.cfg")
	settings.set_value("graphics","frame_limit",pacing.limit)
	settings.set_value("graphics","auto_scale",pacing.automatic)
	settings.set_value("graphics","balanced",city.forward_lighting.balanced)
	if settings.save("user://graphics.cfg") != OK:
		push_warning("Could not save graphics quality.")

func box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	return city.block(parent, pos, size, color)

func build_city() -> void:
	add_child(city)
	city.rain_changed.connect(art.update_weather)
	city.rain_changed.connect(city.transit.flag_weather_change)
	city.build()
	city.time_changed.connect(art.update_glass_sky.unbind(1))
	art.update_glass_sky()
	city.museum.game = self
	city.museum.build_loan_stands()
	city.slalom.game = self
	city.comedy_club.build_audience(art)
	city.breeze_market.build_vendors(city, art)
	fragile_air.build(city)
	_build_survey_boards()
	_build_air_report_board()
	_build_seed_packet()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.53
	ring.outer_radius = 0.57
	ring.rings = 32
	ring.ring_segments = 8
	ordinance_reading_ring = MeshInstance3D.new()
	ordinance_reading_ring.mesh = ring
	ordinance_reading_ring.material_override = city.material(Color("cfb776"), true)
	ordinance_reading_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	city.add_child(ordinance_reading_ring)
	ordinance_reading_ring.hide()
	_build_wind_appeal_post()
	_build_inspection_sockets()
	_build_handoff_bay()
	city.build_crossing_details()
	carts.build(self)
	add_child(metro)
	metro.build(self)
	depot.stations(self)
	midway.build(self)
	backlot.build(self)
	_build_patrol_grid()

const CitizenTransfer:=preload("res://scripts/citizen_transfer.gd")

const StreetOutfit:=preload("res://scripts/street_outfit.gd")

func make_person(pos: Vector3, color: Color, index: int, everyday:=false) -> Node3D:
	var p := Node3D.new()
	p.position = pos
	p.set_meta("index", index)
	if everyday:p.set_meta("street_outfit",StreetOutfit.new(index))
	p.set_meta("flee", 0.0)
	add_child(p)
	art.person(p, color, index, city.district_name(pos))
	CitizenTransfer.new().attach(p)
	art.contact_shadow(p, Vector2(0.46, 0.43))
	people.append(p)
	return p

var far_vehicles:=preload("res://scripts/far_vehicle.gd").new()
const Fleet=preload("res://scripts/fleet.gd")

func make_car(pos: Vector3, color: Color, occupied: bool, series:=0, entrant:="") -> Node3D:
	var car := Node3D.new()
	car.position = pos
	car.set_meta("occupied", occupied)
	if entrant=="PLAYER":
		player_car=car
		car.set_meta("bean_01",true)
	elif entrant=="PATROL":
		car.set_meta("coach_index",Fleet.PATROL[series])
	if color==CORAL:series=0
	car.set_meta("series",series)
	car.set_meta("body_color",color)
	var ratio:=Fleet.length_ratio(series)
	car.set_meta("length_ratio",ratio)
	car.set_meta("handling",Fleet.SPECS[series] if series else (WAGON if color == CORAL else SEDAN))
	add_child(car)
	var registration := "GC-%03d" % next_registration
	next_registration += 1
	car.set_meta("registration_id", registration)
	if entrant in ["SID","PIP"]:car.set_meta("courier",entrant)
	if color != CORAL:
		var finish := 0 if entrant == "PLAYER" or pos == POLICE_START else posmod(next_registration - 1, 3)
		art.sedan(car, color, series+2 if series else finish)
		art.contact_shadow(car, Vector2(1.38, 2.55*ratio))
		const VANITY_PREFIXES := ["PFF", "WFT", "GAS"]
		var serial := next_registration - 1
		var plate := "%s-%03d" % [VANITY_PREFIXES[posmod(serial, VANITY_PREFIXES.size())], serial]
		if entrant == "PLAYER" or pos == POLICE_START:
			plate = "BEAN-01" if entrant == "PLAYER" else registration
		match entrant:
			"SID":plate="PU-PAY"
			"PIP":plate="INK-JET"
			"MARTY":plate="AIR-973"
		art.license_plate(car, plate, 2.30*ratio)
		art.outlets(car)
		vehicle_effects.deposits.register(car)
		art.washers.install(car)
		far_vehicles.install(car)
		cars.append(car)
		return car
	var rubber := Color("21252d")
	var steel := Color("a2adb7")
	var paint := art.vehicle_paint(color)
	var wagon := color == CORAL
	car.set_meta("wagon", wagon)
	art.estate(car,paint)
	var cabin := art.estate(car,art.car_glass)
	ObjectValues.write(cabin, "rear_defroster", true)
	car.set_meta("cabin_glass", cabin)
	box(car, Vector3(0, 1.433, 0.34), Vector3(1.13, 0.06, 1.52), color.darkened(0.24)).material_override = paint
	var roof_rack := Node3D.new()
	roof_rack.name = "WagonRoofRails"
	car.add_child(roof_rack)
	var rail_finish := city._street_enamel(steel)
	var mount_finish := city._street_enamel(rubber)
	var cargo := Node3D.new()
	cargo.name = "WagonRoofCargo"
	cargo.position = Vector3(0, 1.586, 0.325)
	roof_rack.add_child(cargo)
	var canvas := Color("68705b")
	var bag := art.shell(cargo, [
		Vector4(-0.62, 0.27, 0.021, 0.105), Vector4(-0.49, 0.36, 0.0, 0.228),
		Vector4(0.49, 0.36, 0.0, 0.228), Vector4(0.62, 0.27, 0.021, 0.105)
	], city._canvas(canvas))
	ObjectValues.write(bag, "cargo_canvas", true)
	for strap: float in [-0.43, 0.43]:
		box(cargo, Vector3(0, 0.234, strap), Vector3(0.50, 0.016, 0.045), rubber).material_override = city._canvas(rubber)
		for side: float in [-1.0, 1.0]:
			var webbing := box(cargo, Vector3(side * 0.305, 0.123, strap), Vector3(0.019, 0.248, 0.045), rubber)
			webbing.rotation.z = side * 0.49
			webbing.material_override = city._canvas(rubber)
		box(cargo, Vector3(0.11, 0.245, strap), Vector3(0.079, 0.014, 0.054), steel).material_override = rail_finish
	box(cargo, Vector3(0, 0.081, 0.627), Vector3(0.386, 0.103, 0.016), rubber).material_override = city._canvas(rubber)
	var cargo_label := city._sign(cargo, "SPARE BREEZE", Vector3(0, 0.081, 0.637), 24, CREAM)
	roof_tags[car] = cargo_label
	cargo_label.pixel_size = 0.00235
	cargo_label.outline_size = 0
	art.license_plate(car, "WGN-%02d" % (next_registration - 1), 2.15)
	var hatch := Node3D.new()
	hatch.name = "WagonRearHatch"
	car.add_child(hatch)
	var wiper_plane := Node3D.new()
	wiper_plane.position = Vector3(-0.13, 0.958, 1.759)
	wiper_plane.rotation.x = atan2(-0.67, 0.47)
	hatch.add_child(wiper_plane)
	var wiper := Node3D.new()
	wiper.name = "RearWiper"
	wiper_plane.add_child(wiper)
	wagon_wipers[wiper] = cabin
	box(wiper, Vector3(0.16, 0, 0), Vector3(0.32, 0.016, 0.023), rubber).material_override = mount_finish
	box(wiper, Vector3(0.355, 0, 0.005), Vector3(0.29, 0.025, 0.018), rubber).material_override = mount_finish
	box(wiper_plane, Vector3.ZERO, Vector3(0.053, 0.049, 0.031), rubber).material_override = mount_finish
	var badge := city._sign(hatch, "BREEZE LX", Vector3(0.38, 0.756, 2.128), 20, CREAM)
	badge.pixel_size = 0.0015
	badge.outline_size = 0
	badge.visibility_range_end = 21.0
	var tire := CylinderMesh.new()
	tire.top_radius = 0.38
	tire.bottom_radius = 0.38
	tire.height = 0.33
	tire.radial_segments = 48
	var axles: Array[Node3D] = []
	var door_trim := Node3D.new()
	door_trim.name = "WagonDoorTrim"
	car.add_child(door_trim)
	var lenses := Node3D.new()
	lenses.name = "WagonLampHousings"
	car.add_child(lenses)
	var front_lens := ShaderMaterial.new()
	front_lens.shader = preload("res://scripts/signal_lens.gdshader")
	front_lens.set_shader_parameter("tint", Color("fff1c8"))
	car.set_meta("front_lens", front_lens)
	var rear_lens := front_lens.duplicate() as ShaderMaterial
	rear_lens.set_shader_parameter("tint", Color("e24738"))
	rear_lens.set_shader_parameter("fluted_tail", true)
	car.set_meta("rear_lens", rear_lens)
	var center_brake := rear_lens.duplicate() as ShaderMaterial
	rear_lens.set_shader_parameter("split_tail", true)
	car.set_meta("center_brake_lens", center_brake)
	var brake_bar := city.block(lenses, Vector3(0, 1.328, 1.283), Vector3(0.31, 0.038, 0.013), CORAL, false)
	brake_bar.name = "WagonCenterBrake"
	brake_bar.material_override = center_brake
	var reverse_lens := front_lens.duplicate() as ShaderMaterial
	reverse_lens.set_shader_parameter("tint", Color("e1eeff"))
	car.set_meta("reverse_lens", reverse_lens)
	var indicators: Array[ShaderMaterial] = []
	car.set_meta("indicator_lenses", indicators)
	for side: float in [-1.0, 1.0]:
		var indicator := front_lens.duplicate() as ShaderMaterial
		indicator.set_shader_parameter("tint", Color("ffac40"))
		indicators.append(indicator)
		city.block(car, Vector3(side * 0.811, 0.55, -2.163), Vector3(0.20, 0.063, 0.05), CREAM, false).material_override = indicator
		city.block(car, Vector3(side * 0.811, 0.55, 2.163), Vector3(0.20, 0.063, 0.05), CREAM, false).material_override = indicator
		var mirror := art.wagon_body.fitting(door_trim,"mirror",Vector3(side*1.043,1.105,-.48),paint) as MeshInstance3D
		mirror.name = "WagonSideMirror"
		var silver:=art.wagon_body.fitting(door_trim,"glass",Vector3(side*1.043,1.105,-.42),art.mirror_trim()) as MeshInstance3D
		ObjectValues.write(silver,"wing_frame",Vector4(.0,.0,.0,side*2.))
		art.wagon_body.fitting(lenses,"front",Vector3(side*.708,.707,-2.15),front_lens)
		art.wagon_body.fitting(lenses,"stop",Vector3(side*.708,.693,2.167),rear_lens)
		city.block(car, Vector3(side * 0.417, 0.672, 2.160), Vector3(0.125, 0.095, 0.044), CREAM, false).material_override = reverse_lens
		for axle: float in [-1.29, 1.29]:
			var steering := Node3D.new()
			steering.position = Vector3(side * 1.0, 0.37, axle)
			car.add_child(steering)
			axles.append(steering)
			var wheel := MeshInstance3D.new()
			wheel.mesh = tire
			wheel.rotation.z = PI / 2.0
			wheel.material_override = art.tire_material()
			steering.add_child(wheel)
			var hub := MeshInstance3D.new()
			hub.mesh = art.rims.build(null,art.rims.WAGON,side)
			hub.rotation.z = -PI / 2.0
			hub.scale = Vector3(1.56,1.,1.)
			wheel.add_child(hub)
	car.set_meta("axles", axles)
	art.contact_shadow(car, Vector2(1.33, 2.45))
	art.outlets(car)
	vehicle_effects.deposits.register(car)
	art.washers.install(car)
	far_vehicles.install(car)
	cars.append(car)
	return car

# The rail supports are laid out before the parking fleet exists.
const RAIL_PARKING:=[Vector3(-19.05,0.,-10.),Vector3(-19.05,0.,34.)]
func build_actors() -> void:
	player = Node3D.new()
	player.position = START
	add_child(player)
	var hero := preload("res://scripts/cartoon_hero.gd").new()
	player.add_child(hero)
	player.set_meta("cartoon_hero", hero)
	player.set_meta("clothing", hero.finish(hero.PURPLE))
	for surface: ShaderMaterial in hero.finishes.values():
		art.outfits.append(surface)
	art.outfits.append(hero.fingers)
	city.breeze_market.build_carried_jar(city, player)
	carried_appeal_copy = wind_appeal_copy.duplicate() as Node3D
	carried_appeal_copy.name = "CarriedAppealCopy"
	carried_appeal_copy.position = Vector3(-0.24, 0.94, 0.185)
	carried_appeal_copy.rotation = Vector3(0, 0, -0.19)
	player.add_child(carried_appeal_copy)
	carried_appeal_copy.hide()
	carried_seed_packet = seed_packet.duplicate() as Node3D
	carried_seed_packet.name = "CarriedSeedPacket"
	carried_seed_packet.position = Vector3(0.17, 1.10, 0.17)
	carried_seed_packet.rotation = Vector3(0, 0, 0.18)
	carried_seed_packet.scale = Vector3.ONE * 0.78
	var packet_label := carried_seed_packet.get_child(1) as Label3D
	packet_label.text = "APPEAL\nPOPPY"
	player.add_child(carried_seed_packet)
	_refresh_seed_packet()
	carried_spare_breeze = Node3D.new()
	carried_spare_breeze.name = "CarriedSpareBreeze"
	carried_spare_breeze.position = Vector3(0.29, 0.79, -0.12)
	player.add_child(carried_spare_breeze)
	var sample_color := Color("68705b")
	box(carried_spare_breeze, Vector3.ZERO, Vector3(0.16, 0.22, 0.10), sample_color).material_override = city._canvas(sample_color)
	box(carried_spare_breeze, Vector3(0, 0.096, 0), Vector3(0.17, 0.042, 0.11), NAVY).material_override = city._street_enamel(NAVY)
	var sample_label := city._sign(carried_spare_breeze, "AIR", Vector3(0, 0.002, 0.052), 22, CREAM)
	sample_label.pixel_size = 0.0017
	sample_label.outline_size = 0
	carried_spare_breeze.hide()
	delivered_spare_breeze = carried_spare_breeze.duplicate() as Node3D
	delivered_spare_breeze.name = "FountainAirSample"
	delivered_spare_breeze.position = city.wishing_spot + Vector3(-1.08, 0.80, 0.36)
	delivered_spare_breeze.rotation.y = PI / 2.0
	city.add_child(delivered_spare_breeze)
	var bracket := Color("756d57")
	var bracket_finish := city._street_enamel(bracket, 0.53, 0.62)
	box(delivered_spare_breeze, Vector3(0, -0.133, 0), Vector3(0.23, 0.055, 0.17), bracket).material_override = bracket_finish
	box(delivered_spare_breeze, Vector3(0, -0.185, 0.06), Vector3(0.23, 0.096, 0.035), bracket).material_override = bracket_finish
	var receipt_color := Color("344b42")
	box(delivered_spare_breeze, Vector3(0, -0.079, 0.075), Vector3(0.29, 0.078, 0.025), receipt_color).material_override = city._street_enamel(receipt_color)
	var receipt := city._sign(delivered_spare_breeze, "AIR RECEIVED", Vector3(0, -0.079, 0.091), 24, CREAM)
	receipt.pixel_size = 0.0025
	receipt.outline_size = 1
	_refresh_spare_breeze()
	art.contact_shadow(player, Vector2(0.47, 0.44))
	for n in 64:
		var x := float((n * 17 + 7) % 218) - 109.0
		var z := float((n * 31 + 13) % 218) - 109.0
		if n < 4:
			x = [-3.0, -1.0, 1.0, 3.0][n]
			z = [-2.0, -3.0, -2.0, -3.0][n]
		if n >= 4:
			x = snappedf(x, 23.0) + (3.5 if n % 2 == 0 else -3.5)
		make_person(Vector3(x, 0, z), [CORAL, CYAN, Color("eac65a"), Color("79936a")][n % 4], n, n>=14)
	for i in 6:
		var resident := make_person(Vector3(67.3 + float(i % 3) * 1.65, 0, -26.0 + float(i / 3) * 5.0), Color("8b725e"), 64 + i)
		var sign := _mission_sample_sign(resident, SAMPLE_ROLES[i])
		resident.set_meta("sample_finding", SAMPLE_FINDINGS[i])
		resident.set_meta("sample_sign", sign)
	_build_garden_walkers()
	_build_quiet_park_ranger()
	make_car(Vector3(2.55, 0, 5), Color("0f8dff"), false, 0, "PLAYER")
	make_car(RAIL_PARKING[0], CORAL, false)
	make_car(Vector3(26.95, 0, 11), Color("f1bb28"), false,2)
	make_car(Vector3(49.95, 0, 79), Color("bdc8ca"), false,1).set_meta("handling", SPORT)
	make_car(Vector3(-65.05, 0, 36), Color("889772"), false,3)
	make_car(Vector3(95.95, 0, -56), CORAL, false)
	make_car(Vector3(-88.05, 0, -59), Color("6aa2a8"), false,4)
	police = make_car(POLICE_START, Color("edf0f4"), false, 0, "PATROL")
	police.visible = false
	police.add_child(patrol_effects)
	_build_traffic()
	island_traffic.setup(self)
	island_traffic.set_process(false)
	# Register the red coupe first so sticker saves retain their original
	# serials. Keep it last in the selection order used by the showroom.
	var classic:=make_car(Vector3(26.95,0,-12),Color("ef3922"),false,1)
	cars.pop_back()
	var spots:=[Vector3(-42.05,0.,11.),Vector3(72.95,0.,-33.),RAIL_PARKING[1],Vector3(49.95,0.,-11.),Vector3(-72.95,0.,-34.)]
	for i in spots.size():
		var id:=i+5
		make_car(spots[i],Color(Fleet.COLORS[id]),false,id)
	cars.append(classic)
	vehicle_obstacles.assign(cars + traffic)
	pursuit.setup(self)
	island_traffic.add_through_routes()
	preload("res://scripts/consignment.gd").dispatch(traffic)
	depot.setup()
	preload("res://scripts/footpaths.gd").new().setup(self)
	# Keep AI and collision running beyond the visible street. Set per-part
	# draw ranges once, preserving the artist's closer LOD cutoffs.
	for actor: Node3D in vehicle_obstacles + people:
		var far_limit := 74.0 if actor in vehicle_obstacles else 48.0
		for part: GeometryInstance3D in actor.find_children("*", "GeometryInstance3D", true, false):
			if far_limit==48.:
				IslandCrowds.set_distance(part,city.forward_lighting.active)
			elif part.visibility_range_end == 0.0 and part.visibility_range_begin < far_limit:
				part.visibility_range_end = far_limit
				part.visibility_range_end_margin = 3.0
	# Prepare the shared floor assemblies before the first rollover.
	for vehicle:Node3D in vehicle_obstacles:
		rollovers.underbody.attach(vehicle,vehicle.has_meta("wagon")).hide()
	for actor:Node3D in people:
		island_crowds.distant.install(actor,city.forward_lighting.active)
	camera = Camera3D.new()
	camera.current = true
	camera.far = 3600.0
	add_child(camera)
	var pass_mesh := MeshInstance3D.new()
	pass_mesh.name = "StreetLens"
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 2.0
	pass_mesh.mesh = quad
	pass_mesh.extra_cull_margin = 12.0
	pass_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pass_mesh.ignore_occlusion_culling = true
	var lens := ShaderMaterial.new()
	view_lens = lens
	lens.shader = preload("res://scripts/street_lens.gdshader")
	lens.render_priority = -125
	pass_mesh.material_override = lens
	camera.add_child(pass_mesh)
	var sync := func(_changed: bool) -> void:
		lens.set_shader_parameter("after_dark", float(city.night))
		lens.set_shader_parameter("evening", float(city.golden_hour and not city.night))
		lens.set_shader_parameter("rain", float(city.wet))
		if city.forward_lighting.active:
			return
		lens.set_shader_parameter("blockers", city.street_shadows.atlas)
	city.time_changed.connect(sync)
	city.rain_changed.connect(sync.bind(false))
	sync.call(false)
	update_camera(1.0)

func build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(photo_mode)
	photo_mode.camera = camera
	photo_mode.interface = layer
	add_child(photo_tour)
	photo_tour.game = self
	photo_mode.tour = photo_tour
	photo_mode.photo_saved.connect(photo_tour.accept)
	var photo_layer := CanvasLayer.new()
	add_child(photo_layer)
	photo_mode.build_guide(photo_layer)
	var toast := Label.new()
	toast.position = Vector2(48, 44)
	var stock := StyleBoxFlat.new()
	stock.bg_color = Color("110f23d4")
	stock.border_color = Color("ffca3b")
	stock.border_width_left = 4
	stock.content_margin_left = 16
	stock.content_margin_right = 16
	stock.content_margin_top = 8
	stock.content_margin_bottom = 8
	toast.add_theme_stylebox_override("normal",stock)
	toast.add_theme_font_override("font",preload("res://scripts/press.gd").typeface(false))
	toast.add_theme_color_override("font_color",Color("fff6df"))
	toast.minimum_size_changed.connect(toast.reset_size)
	toast.add_theme_font_size_override("font_size", 19)
	toast.add_theme_color_override("font_outline_color", NAVY)
	toast.add_theme_constant_override("outline_size", 2)
	photo_layer.add_child(toast)
	toast.hide()
	photo_mode.toast = toast
	add_child(layer)
	layer.add_child(game_interface)
	game_interface.build(self)
	var interface_root: Control = game_interface.gameplay
	interface_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var map_card: Panel = game_interface.frame(interface_root,Rect2(38,487,194,194), Color("18112c"),Color("18112c"),97,0)
	map_card.name = "Compass"
	map_card.scale = Vector2.ONE * 0.82
	var mask: Panel = game_interface.frame(map_card,Rect2(6,6,182,182),Color.WHITE,Color.WHITE,91,0)
	mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	var map := preload("res://scripts/city_map.gd").new()
	map.name = "Minimap"
	map.game = self
	mask.add_child(map)
	map.build_wind_indicator(map_card, game_interface)
	interface_root.move_child(game_interface.district_label.get_parent(),-1)
	news_strip = Label.new()
	news_strip.position = Vector2(248, 695)
	news_strip.add_theme_font_size_override("font_size", 15)
	news_strip.add_theme_color_override("font_color", Color("ffe1a4"))
	news_strip.add_theme_color_override("font_shadow_color", NAVY)
	news_strip.add_theme_constant_override("shadow_offset_x", 2)
	news_strip.add_theme_constant_override("shadow_offset_y", 2)
	interface_root.add_child(news_strip)
	hud = Label.new()
	hud.position = Vector2(24, 22)
	hud.size.x = 520
	hud.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud.add_theme_font_override("font",preload("res://scripts/press.gd").typeface(false))
	hud.add_theme_font_size_override("font_size", 17)
	hud.add_theme_color_override("font_color", CREAM)
	var mission_style: StyleBoxFlat = game_interface.style(Color("18112cf2"), Color("53f8da"), 2, 0)
	mission_style.border_width_left = 5
	mission_style.content_margin_left = 13.0
	mission_style.content_margin_right = 13.0
	mission_style.content_margin_top = 9.0
	mission_style.content_margin_bottom = 9.0
	hud.add_theme_stylebox_override("normal", mission_style)
	hud.add_theme_constant_override("line_spacing", 5)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interface_root.add_child(hud)
	banner = Label.new()
	banner.set_anchors_preset(Control.PRESET_TOP_LEFT)
	banner.position = Vector2(246, 132)
	banner.custom_minimum_size = Vector2(788, 0)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	banner.add_theme_font_size_override("font_size", 19)
	banner.add_theme_color_override("font_color", CREAM)
	banner.add_theme_color_override("font_outline_color", Color("211530"))
	banner.add_theme_constant_override("outline_size", 2)
	banner.add_theme_font_override("font",preload("res://scripts/press.gd").typeface(false))
	var notification_style: StyleBoxFlat = game_interface.style(Color("0e1326ef"),Color("ffcc4c"),7,0)
	notification_style.border_width_left = 4
	notification_style.shadow_color=Color("080d1a50")
	notification_style.shadow_size=3
	notification_style.shadow_offset=Vector2(0,2)
	notification_style.content_margin_left = 20.0
	notification_style.content_margin_right = 20.0
	notification_style.content_margin_top = 9.0
	notification_style.content_margin_bottom = 9.0
	banner.add_theme_stylebox_override("normal", notification_style)
	interface_root.add_child(banner)
	banner.hide()
	delivery_arrow = Label.new()
	delivery_arrow.position = Vector2(1040, 240)
	delivery_arrow.size.x = 188
	delivery_arrow.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	delivery_arrow.add_theme_font_size_override("font_size", 15)
	delivery_arrow.add_theme_color_override("font_color", LIME)
	delivery_arrow.add_theme_color_override("font_shadow_color", NAVY)
	delivery_arrow.add_theme_constant_override("shadow_offset_x", 2)
	delivery_arrow.add_theme_constant_override("shadow_offset_y", 2)
	interface_root.add_child(delivery_arrow)
	interface_root.add_child(destination_map)
	destination_map.build(self)
	game_interface.build_overlays(self)

func show_title() -> void:
	running = false
	paused = false
	game_interface.pause_screen.hide()
	game_interface.close_choice()
	sound.suspend()
	game_interface.gameplay.hide()
	game_interface.show_menu()

func pressed(key: Key, button: JoyButton = JOY_BUTTON_INVALID) -> bool:
	if Input.is_key_pressed(key):
		return true
	return button != JOY_BUTTON_INVALID and Input.is_joy_button_pressed(pad_device, button)

func axis(axis_id: JoyAxis) -> float:
	var v := Input.get_joy_axis(pad_device, axis_id)
	return v if absf(v) > 0.18 else 0.0

func setup_inputs() -> void:
	# Input is polled so keyboard and a connected PlayStation controller work together.
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var confirm := InputEventJoypadButton.new()
	confirm.device = -1
	confirm.button_index = JOY_BUTTON_A
	if not InputMap.action_has_event("ui_accept", confirm):
		InputMap.action_add_event("ui_accept", confirm)

func _street_suspended() -> bool:
	return (not running or paused or wrecks.dead or stores.inside or campaign.frozen()
		or immersion.active or destination_map.visible or photo_mode.active
		or game_interface.choice_overlay.visible or club.active or dash.active
		or campaign.race.modal() or campaign.tank.active or campaign.finale.active
		or campaign.odd_jobs.active or wedding.ui.completed or lunch.serving
		or coast_clock.open() or (lunch.shift and lunch.shift.visible))

func _mouse_look_active() -> bool:
	if leaving_run or stores.passage.active or get_tree().paused:
		return false
	if game_interface.settings_panel.visible or game_interface.shop.visible or campaign.music.visible:
		return false
	if stores.inside:
		return running and not paused and not wrecks.dead and stores.can_look_around()
	if is_instance_valid(roadshow) and roadshow.live:
		return false
	if backlot.job.active and backlot.job.stage >= 2:
		return false
	return not _street_suspended()

func _sync_mouse_mode() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var capture := get_window().has_focus() and _mouse_look_active()
	var mode := Input.MOUSE_MODE_CAPTURED if capture else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != mode:
		Input.mouse_mode = mode

func _reflection_frame()->void:
	if is_inside_tree():art.reflected.refresh(self)

func _process(delta: float) -> void:
	if boarding.active and not boarding.valid():boarding.finish()
	_sync_mouse_mode()
	var hold_effects := _street_suspended()
	if metro.audio.size() and hold_effects:
		metro.pause(true)
		depot.pause()
	if backlot.job.trick and backlot.job.trick.hot:backlot.job.trick.pause(hold_effects)
	if not running or metro.ride.active or campaign.tank.active or campaign.finale.active or campaign.odd_jobs.active:
		if sound.events.audible:sound.events.silence()
	else:sound.events.pause(hold_effects)
	if wrecks.dead:
		wrecks.recover_step(delta)
		return
	if not wrecks.fires.is_empty():wrecks.pause(hold_effects)
	bench_prompt.hide()
	garden_talk_prompt.hide()
	if not running:
		return
	if stores.passage.active:
		stores.passage.advance(delta)
		return
	if stores.inside:
		if not campaign.shifts.playing and not paused:
			city.advance_clock(delta)
			_forecast(delta,true)
			sound.rain(city.wet,true,false,city.weather.rain,true)
			if city.weather.lightning(city,delta):sound.thunder(true,city.weather.strike_gap)
		stores.tick(delta)
		return
	if campaign.frozen():
		campaign.frame(delta)
		return
	if is_instance_valid(roadshow) and roadshow.live:
		roadshow.frame(delta)
		if roadshow.live:
			wedding.tour.show_art.tick(roadshow.clock,0.44)
			city.update_weather(camera,wind)
			return
	if wedding.ui.completed:
		sound.suspend()
		return
	if photo_mode.active:
		photo_mode.update(self, delta)
		var eye:=camera.position
		city.island.ocean.shipping.track(eye,city.island.inland(Vector2(eye.x,eye.z)),game_time)
		city.update_weather(camera, wind, 0.0)
		art.update_surface_weather(delta)
	var indoors:bool=lunch.shift!=null and lunch.shift.visible
	if indoors:lunch.shift.step(delta)
	var suspended:=indoors or paused or coast_clock.open() or destination_map.visible or photo_mode.active or game_interface.choice_overlay.visible
	pacing.sample(self,suspended)
	immersion.freeze(suspended)
	if nitrous.surge.stream_paused!=suspended:nitrous.surge.stream_paused=suspended
	if suspended:
		sound.suspend()
		sound.rain(city.wet, current_car != null and not windows_open, true)
		city.listen_to_fountains(player.position, true)
		city.freight_yard.listen_to_fan(player.position, true)
		city.signals.listen(player.position, true)
		radio.update(self, delta, current_car != null, true)
		pursuit.pause(true)
		return
	if tootorial:
		tootorial.advance(delta)
		return
	if campaign.odd_jobs.active:
		campaign.odd_jobs.step_frame(delta)
		return
	if campaign.tank.active:
		campaign.tank.step_frame(delta)
		return
	if campaign.finale.active:
		campaign.finale.step(delta)
		return
	if campaign.race.modal():
		campaign.race.step_menu(delta)
		return
	if club.active:
		club.step(delta)
		return
	wet_footsteps.advance(delta,city.wet)
	if lunch.serving:
		lunch.serve(delta)
		return
	if dash.active:
		dash.step(delta)
		return
	# Street time is independent of the weather and its manual lock.
	# Races stage their own light, and Night Shift must stay dark.
	if not campaign.race.active and not has_meta("render_benchmark") and not (delivery_time > 0.0 and (mission == 8 or replay_delivery == 8)):
		city.advance_clock(delta)
	if immersion.active:
		if coastal_drive:coast_elapsed+=delta
		immersion.tick(self,delta)
		return
	boarding.prepare()
	delta=wrecks.stretch(delta)
	art.motion_rate=wrecks.scale_time
	terrain.begin_step()
	# The pools compare distances and spawn on the same planar street grid as AI.
	metro.advance(delta)
	midway.advance(delta)
	backlot.advance(delta)
	depot.step()
	island_traffic._process(delta)
	island_crowds._process(delta)
	city.street_objects.advance(self,delta)
	rollovers.advance(self,delta)
	pushes.step(self,delta)
	vehicle_effects.advance(delta)
	injuries.advance(self,delta)
	_update_traffic(delta)
	if metro.ride.active or midway.trip.active:
		_passenger_frame(delta)
		return
	if campaign.race.active:campaign.race.steer(delta)
	_update_collectibles(delta)
	_forecast(delta)
	sound.rain(city.wet, current_car != null and not windows_open, false,city.weather.rain)
	if city.update_storm(delta):
		sound.thunder(current_car != null and not windows_open,city.weather.strike_gap)
	city.listen_to_fountains(player.position, false)
	art.update_surface_weather(delta)
	_update_wagon_wipers(delta)
	_update_roof_tags()
	city.signals.listen(player.position, current_car != null)
	radio.update(self, delta, current_car != null, false)
	game_time += delta
	RenderingServer.global_shader_parameter_set("gas_portrait_time",game_time)
	Attention.now=game_time
	Attention.subject=(current_car.global_position+Vector3.UP*1.18 if current_car else player.global_position+Vector3.UP*1.578)
	if coastal_drive: _coast_step(delta)
	_update_wind()
	debris.advance(delta,city,wind)
	side_save_timer -= delta
	if side_save_timer <= 0.0:
		side_save_timer = 2.0
		_save_side_progress()
	horn_cooldown = maxf(0.0, horn_cooldown - delta)
	impact_cooldown = maxf(0.0, impact_cooldown - delta)
	record_timer = maxf(0.0, record_timer - delta)
	fart_cooldown = maxf(0.0, fart_cooldown - delta)
	combo_time = maxf(0.0, combo_time - delta)
	if combo_time == 0.0:
		combo = 0
	game_interface.tick_radio(delta)
	message_time = maxf(0.0, message_time - delta)
	if banner.visible:banner.modulate.a=smoothstep(.0,.21,message_time)
	if message_time == 0.0:
		banner.text = ""
		banner.hide()
	var move := Vector2(float(pressed(KEY_D)) - float(pressed(KEY_A)) + axis(JOY_AXIS_LEFT_X), float(pressed(KEY_S)) - float(pressed(KEY_W)) + axis(JOY_AXIS_LEFT_Y)).limit_length()
	_orbit_input(delta)
	panic.advance(self,delta)
	var mobility:=pranks.control(delta)
	if backlot.job.active:mobility*=backlot.job.mobility()
	var driven_car := current_car
	var drive_start := current_car.position if current_car != null else Vector3.INF
	if boarding.locking():
		stores.walking=Vector2.ZERO
		if current_car:player.position=current_car.position
	elif campaign.race.active and campaign.race.freezing>.0:
		player.position=current_car.position
	elif current_car == null:
		_move_on_foot(move.rotated(-view_yaw-boxing.angle*boxing.camera_weight)*mobility, delta)
	else:
		update_car(delta, move)
		if immersion.active:
			terrain.finish_step(self)
			vehicle_effects.road_effects(self,delta)
			immersion.tick(self,0.)
			return
	boxing.tick(self,delta)
	bodywork.advance(self, delta)
	_update_bench_prompt()
	_update_garden_talk_prompt()
	_update_ordinance_reading_ring()
	update_camera(delta)
	boxing.frame_bout(self,delta)
	pranks.step(delta)
	city.update_weather(camera, wind)
	city.pavement_service.attend(city,camera,game_time)
	city.public_works.attend(city,camera,game_time)
	city.freight_yard.update_wind(city, wind, game_time, delta)
	city.pose_windsock(wind_appeal_sock, wind, game_time)
	city.pose_windsock(garden_windsock, wind, game_time)
	city.update_terrace_wind(wind, game_time)
	city.pose_pond_duck(game_time)
	city.flock.tick(city,player.position,not current_car,delta,game_time)
	city.pose_garden_flowers(wind, game_time)
	_pose_clothesline(wind, game_time)
	_pose_test_umbrella(wind, game_time)
	city.freight_yard.listen_to_fan(player.position, false)
	update_people(delta)
	update_clouds(delta)
	_update_quiet_park_test(delta)
	if tax.active:tax.tick(delta,drive_start if current_car==driven_car else Vector3.INF)
	if lunch.active:lunch.tick(delta)
	stores.outside(delta)
	street_guide.tick(self,delta)
	update_police(delta)
	update_deliveries(delta, drive_start if current_car == driven_car else Vector3.INF)
	if not wedding.active:
		if mission == 2:
			if passenger:curb_pickup.finish_door(self, delta)
			else:curb_pickup.advance(self, delta)
		_update_late_missions()
		_update_inspection(delta)
		_update_news()
	wedding.tick(delta, drive_start if current_car == driven_car else Vector3.INF)
	if campaign.live:campaign.tick(delta)
	city.museum.update(delta)
	city.slalom.update(delta, current_car)
	air_miles.update(self, delta, current_car)
	if fragile_air.delivery_car != null and current_car != fragile_air.delivery_car:
		fragile_air.cancel(self, "DELIVERY CANCELLED — the crate has declined to walk.")
	city.transit.update(self, delta)
	if current_car != null:
		_update_headlights(current_car)
	if current_car != null and passenger:
		if _hot_box_active():
			hot_box_fraction += delta * 15.0 * _hot_box_multiplier()
			var earned := int(hot_box_fraction)
			score += earned
			hot_box_fraction -= earned
			if not wedding.active and mission == 2:
				hot_box_time += delta
		if cabin >= 100.0 and wedding.active:
			windows_open = true
			_release_window_vapor()
			cabin = 50.0
			message("FLO    Crack a window! My earrings are melting." if wedding.tour_active else "JULES    I can chew the air! I'm opening a window!", 2.0)
		elif cabin >= 100.0:
			passenger = false
			if mission == 2:
				_reset_cyan_car()
			message("PASSENGER ESCAPED! One-star review: 'The air had texture.'", 3.5)
		else:
			cabin = maxf(0.0, cabin - delta * (18.0 if windows_open else 2.5))
	if current_car != null:
		var sealed:=campaign.alibi.active and campaign.alibi.car==current_car
		_sync_cabin_glass(current_car, campaign.alibi.pressure*.0078 if sealed else cabin * 0.01 if passenger else 0.0)
	sound.mix_for(self,delta)
	terrain.finish_step(self)
	vehicle_effects.road_effects(self,delta)
	wrecks.advance(delta)
	if wrecks.dead:return
	boarding.advance(delta)
	street_guide.project(self)
	nitrous.pose(self)
	city.island.ocean.track(self)
	update_hud()
	stores.walk_in()
	metro.ride.street_hint()
	midway.trip.hint()

func _forecast(dt:float,indoors:=false)->void:
	# Hold the surface and visibility during events with recorded split times.
	var in_event:=campaign.race.active or campaign.finale.active or lunch.active or delivery_time>.0 or inspection_time>.0 or coastal_drive or has_meta("render_benchmark")
	city.weather.tick(city,camera,dt,not in_event,indoors)

func _passenger_frame(delta:float)->void:
	_forecast(delta)
	game_time+=delta
	RenderingServer.global_shader_parameter_set("gas_portrait_time",game_time)
	Attention.now=game_time
	Attention.subject=player.global_position+Vector3.UP*1.578
	_update_wind()
	debris.advance(delta,city,wind)
	art.update_surface_weather(delta)
	_update_wagon_wipers(delta)
	panic.advance(self,delta)
	bodywork.advance(self,delta)
	update_people(delta)
	update_clouds(delta)
	var move:=Vector2(float(pressed(KEY_D))-float(pressed(KEY_A))+axis(JOY_AXIS_LEFT_X),float(pressed(KEY_S))-float(pressed(KEY_W))+axis(JOY_AXIS_LEFT_Y)).limit_length()
	if midway.trip.active:
		midway.trip.tick(delta)
		sound.mix_for(self,delta)
	else:metro.ride.tick(move,delta)
	city.update_weather(camera,wind)
	city.pavement_service.attend(city,camera,game_time)
	city.public_works.attend(city,camera,game_time)
	if city.rain_sheets and metro.ride.active:city.rain_sheets.hide()
	if city.update_storm(delta):sound.thunder(metro.ride.aboard,city.weather.strike_gap)
	sound.rain(city.wet,metro.ride.aboard,false,city.weather.rain)
	terrain.finish_step(self)
	vehicle_effects.road_effects(self,delta)
	wrecks.advance(delta)
	city.island.ocean.track(self)

func sprint_cost() -> float:
	return 3.0 if wallet.has_kit("tailor") else runner.BURST_COST

func prepare_sprint(move:Vector2, dt:float) -> bool:
	runner.burst = maxf(0.0, runner.burst - dt)
	if not pressed(KEY_SHIFT,JOY_BUTTON_LEFT_STICK) or move.length_squared() <= 0.04:
		runner.winded = false
		runner.rest = runner.rest + dt if fart_cooldown <= 0.0 and not runner.flight else 0.0
		if runner.rest > 2.0 and gas < 16.0:
			gas = minf(16.0, gas + dt * 3.2)
		return false
	runner.rest = 0.0
	if runner.burst > 0.0 or gas >= sprint_cost():return true
	if not runner.winded:
		runner.winded = true
		var hint := "Out of gas   •   Release sprint to recover"
		if campaign.odd_jobs.active:campaign.odd_jobs.deck.notice(hint,Color("ffc871"),1.5)
		elif metro.ride.active:metro.ride.hud.alert(hint)
		else:message(hint+" or use bean paste",2.0)
	return false

# Charge only after collision resolution, once per burst. Sprinting must
# never trigger mission actions, collect points or spend the F cooldown.
func spend_sprint(walked:float, dt:float) -> bool:
	if runner.burst > 0.0 or walked <= dt * 0.1 or gas < sprint_cost():return false
	runner.burst = runner.BURST_SECONDS
	gas -= sprint_cost()
	sound.sprint_puff()
	return true

func _sprint_puff(moved: Vector3) -> void:
	var rear := -moved.normalized()
	var puff := acquire_cloud()
	puff.visual_only = true
	puff.strength = 0.55
	puff.release_velocity = rear * 1.9
	puff.position = player.position - moved
	puff.drift(0.0, Vector3.ZERO, city, camera)
	if quiet_test_remaining > 0.0:
		_fail_quiet_park_test("The warden heard your sprint. Jog through the park.")

func _move_on_foot(move: Vector2, delta: float) -> void:
	stores.walking=move
	var sprinting := dash.active or prepare_sprint(move,delta)
	var player_before := player.position
	var previous := jump_time
	var surface: int = city.foot_surface(player_before)
	var grip := 1.0 if dash.active else (0.76 if city.wet else 0.91 if surface == 1 else 1.0)
	var motion := runner.travel(move,sprinting,dash.active,grip,delta,previous)
	if dash.active:
		player.position += motion
		player.position.x = clampf(player.position.x, -3.12, 3.12)
	else:
		var gradient:=Relief.gradient(Vector2(player.position.x,player.position.z))
		if not runner.flight and gradient.length_squared()>.00001:
			motion*=clampf(1.0-0.72*gradient.dot(Vector2(motion.x,motion.z).normalized()),.77,1.10)
		player.position = _player_walk(player.position,motion)
	var pavement: float = maxf(0.0, city.wet_footstep_height(player.position)-0.023)
	runner.resolve(motion,player.position-player_before,pavement,delta)
	jump_time = maxf(0.00001, previous-delta) if runner.flight else 0.0
	jump_height = maxf(0.0,runner.height-pavement)
	if previous > 0.67 and jump_time <= 0.67:
		wedding.props.gas_burst(player.position, Vector3.UP * 0.32)
	var walked := player.position.distance_to(player_before)
	if not dash.active and sprinting and previous <= 0.0 and spend_sprint(walked,delta):
		_sprint_puff(player.position-player_before)
	city.breeze_market.update_satchel_motion(walked, delta)
	_update_appeal_copy_motion(walked, delta)
	if runner.contact:
		surface = city.foot_surface(player.position)
		if surface == 0 and pavement > 0.07:
			surface = 4 if city.wet else 3
		footstep_audio.contact(surface,runner.speed,runner.left,runner.impact)
		wet_footsteps.contact(player,city,runner.left,runner.impact,runner.speed,runner.phase)
		if runner.impact > 4.0:
			camera_shake = maxf(camera_shake,0.024)
	if runner.speed > 0.24 and (fart_cooldown < 0.22 or runner.flight):
		var direction := runner.velocity
		if direction.length_squared() > 0.09:
			var difference := angle_difference(player.rotation.y,atan2(-direction.x,-direction.z))
			player.rotation.y += clampf(difference,-delta*16.5,delta*16.5)
	art.animate(player,clampf(runner.speed/runner.RUN,0.0,1.0))
	var hero: Node3D = player.get_meta("cartoon_hero")
	hero.position.y += jump_height

func _start_tour() -> void:
	if running:
		return
	running = true
	game_interface.title_screen.hide()
	game_interface.gameplay.show()
	wedding.begin_tour()
	if mission == 0 and DisplayServer.get_name() != "headless":
		roadshow = preload("res://scripts/roadshow.gd").new()
		roadshow.begin(self)

func _start_club() -> void:
	if running:return
	_start_run(true)
	club.start(self)

func _start_dash() -> void:
	if running:
		return
	running = true
	game_interface.title_screen.hide()
	game_interface.gameplay.show()
	mission = 10
	dash.begin()

# A direct entry into free roam. Each section of the coastal drive
# counts once and in order. Leaving the loop never locks out city jobs.
func _start_island() -> void:
	if running: return
	_start_run(true)
	_enter_island()

func _enter_island()->void:
	var start:Vector2=city.island.shore(0.048,37.35)
	var ahead:Vector2=city.island.shore(0.036,37.35)
	var car:Node3D=cars[0]
	car.position=Vector3(start.x,0,start.y)
	car.rotation.y=atan2(start.x-ahead.x,start.y-ahead.y)
	car.set_meta("occupied",false)
	player.position=car.position
	interact()
	# A time trial spawns the driver already seated at the start line.
	boarding.finish()
	close_camera=true
	if current_car==car:coast_clock.begin(self)
	update_camera(1.0)
	update_hud()

func _coast_step(delta:float) -> void:
	coast_clock.tick(self,delta)

func start_tootorial() -> void:
	if running or leaving_run:return
	tootorial=preload("res://scripts/tootorial.gd").new()
	game_interface.gameplay.add_child(tootorial)
	wallet.read_only=true
	_start_run(true)
	tootorial.begin(self)

func _start_run(free_roam: bool, classic := false, resume := false) -> void:
	city.flock.unfollow()
	boarding.finish()
	stores.passage.finish()
	if running:
		return
	running = true
	game_interface.title_screen.hide()
	game_interface.gameplay.show()
	mission = 10 if free_roam else 0
	if free_roam:
		update_hud()
	elif classic:
		message("Classic run    •    Fart near three pedestrians.", 3.0)
	else:
		wedding.begin(resume)

func can_tow()->bool:
	return current_car!=null and not current_car.has_meta("burning") and not immersion.active and heat<=0. and absf(current_car.get_meta("speed",0.))<2.

func request_tow()->void:
	if not can_tow():return
	terrain.begin_step()
	var before:=current_car.position
	var foot:=preload("res://scripts/roadside.gd").tow(self,current_car,before)
	if foot.is_finite():
		_hide_headlights(current_car)
		current_car.set_meta("speed",0.)
		current_car.set_meta("tire_sample",current_car.position)
		pushes.reset(current_car)
		player.position=current_car.position
		_center_view()
		update_camera(1.)
		message("TOOT & TOW    You're clear! We work for tips and air fresheners.",3.4)
	else:message("TOOT & TOW    No safe drop-off nearby.",2.)
	terrain.finish_step(self)

func _retry_beat() -> void:
	if campaign.odd_jobs.active:
		_toggle_pause()
		campaign.odd_jobs.retry()
	elif campaign.tank.active:
		_toggle_pause()
		campaign.tank.reset(campaign.logbook.step_for("tank"))
	elif campaign.finale.active:
		_toggle_pause()
		if campaign.finale.phase<campaign.finale.CODA:campaign.finale.ready_room()
	elif campaign.race.active:
		_toggle_pause()
		campaign.race.again()
	elif club.active:
		_toggle_pause()
		club.leave()
	elif dash.active:
		_toggle_pause()
		dash.begin()
	elif wedding.active:
		_toggle_pause()
		wedding.restore()
	elif lunch.active:
		_toggle_pause()
		lunch.restore("Fresh pot. The last one had a dent in the soup.")
	elif tax.active and not tax.on_mic:
		_toggle_pause()
		tax.restore("Checkpoint restored. The tape is safe.")
	elif club.allowed(self,true):
		_toggle_pause()
		club.start(self)
	elif coast_clock.permitted(self):
		_toggle_pause()
		coast_clock.show_board(self)
	elif can_tow():
		_toggle_pause()
		request_tow()

var leaving_run := false

func _return_title() -> void:
	if leaving_run:
		return
	leaving_run = true
	set_process_input(false)
	set_process_unhandled_input(false)
	paused = true
	sound.suspend()
	_save_side_progress(true)
	record_timer = 0
	_save_record()
	game_interface.show_loading()
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
	get_tree().reload_current_scene.call_deferred()

# Handle captured movement before any HUD controls can consume it. Recheck the
# active view in case a menu opened earlier in the same batch of events.
func _mouse_look(event: InputEventMouseMotion) -> bool:
	if DisplayServer.get_name() != "headless" and (Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or not get_window().has_focus()):
		return false
	if not _mouse_look_active():
		return false
	# Screen deltas keep sensitivity independent of the viewport stretch.
	var motion := event.screen_relative if event.screen_relative != Vector2.ZERO else event.relative
	if motion.is_zero_approx():
		return true
	using_pad = false
	if stores.inside:
		stores._look(motion * .006)
	elif metro.ride.active:
		metro.ride.mouse_look(motion)
	elif midway.trip.active:
		midway.trip._look(motion.x * .0041, motion.y * .0032)
	elif not rear_view:
		var aiming := (event.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0 and pranks.available() and pranks.selected() != 0
		view_yaw = wrapf(view_yaw - motion.x * .005, -PI, PI)
		view_tilt = clampf(view_tilt + motion.y * .003, -.64 if aiming else -.67, .72 if aiming else .96)
		look_hold = 1.45
	return true

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and _mouse_look(event):
		get_viewport().set_input_as_handled()
		return
	if wrecks.dead:
		get_viewport().set_input_as_handled()
		return
	if (event is InputEventJoypadButton and event.pressed) or (event is InputEventJoypadMotion and absf(event.axis_value)>0.22):
		pad_device = event.device
		using_pad = true
	elif event is InputEventKey and event.pressed:
		using_pad = false
	if tootorial:
		if game_interface.settings_panel.visible:
			game_interface.settings_panel.handle(event)
		elif tootorial.handle(event):
			get_viewport().set_input_as_handled()
		return
	if stores.passage.active and (event is InputEventKey or event is InputEventJoypadButton) and event.is_pressed() and not event.is_echo():
		var skip:bool=(event is InputEventKey and event.keycode in [KEY_E,KEY_ENTER,KEY_SPACE,KEY_ESCAPE]) or (event is InputEventJoypadButton and event.button_index in [JOY_BUTTON_A,JOY_BUTTON_Y,JOY_BUTTON_B])
		if event is InputEventKey and event.keycode in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_SHIFT]:return
		stores.passage.finish()
		if skip:
			get_viewport().set_input_as_handled()
			return
	if (metro.ride.active or midway.trip.active) and not paused:
		if midway.trip.active:midway.trip.handle(event)
		else:metro.ride.handle(event)
		get_viewport().set_input_as_handled()
		return
	if stores.inside:
		stores.handle(event)
		get_viewport().set_input_as_handled()
		return
	if destination_map.visible and destination_map.atlas and destination_map.atlas.visible:
		destination_map.atlas.handle(event)
		get_viewport().set_input_as_handled()
		return
	if campaign.input(event):
		get_viewport().set_input_as_handled()
		return
	if lunch.shift and lunch.shift.visible:
		lunch.shift.handle(event)
		get_viewport().set_input_as_handled()
		return
	if lunch.board and lunch.board.visible:lunch.board.refresh_controls()
	if game_interface.settings_panel.visible:
		game_interface.settings_panel.handle(event)
		return
	if running and wedding.ui and wedding.ui.completed and not paused:
		if event.is_action_pressed("ui_accept") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_A):
			wedding.ui.dismiss()
			get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if tootorial:return
	if wrecks.dead:return
	if stores.inside or campaign.frozen():return
	if destination_map.visible and destination_map.atlas and destination_map.atlas.visible:return
	if lunch.shift and lunch.shift.visible:return
	if game_interface.shop.visible:
		game_interface.shop.handle(event)
		return
	if game_interface.settings_panel.visible:
		game_interface.settings_panel.handle(event)
		return
	if event is InputEventKey and (not event.pressed or event.echo):
		return
	if event is InputEventJoypadButton and not event.pressed:
		return
	if running and wedding.ui.completed:
		return
	if is_instance_valid(roadshow) and roadshow.live:
		if (event is InputEventKey or event is InputEventJoypadButton
				or (event is InputEventMouseButton and event.pressed)):
			roadshow.finish()
			if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
				return
	if not running:
		if event is InputEventKey and event.keycode == KEY_Q and city.forward_lighting.active and game_interface.title_screen.visible and not (event.ctrl_pressed or event.meta_pressed or event.alt_pressed):
			_toggle_quality()
			get_viewport().set_input_as_handled()
			return
		return
	if coast_clock.open():
		if event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.button_index in [JOY_BUTTON_B,JOY_BUTTON_START]):
			coast_clock.board.close()
			get_viewport().set_input_as_handled()
		return
	if game_interface.choice_overlay.visible:
		if event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.button_index==JOY_BUTTON_B):
			game_interface.close_choice()
			get_viewport().set_input_as_handled()
		return
	if club.active:
		club.handle(event)
		return
	if lunch.serving:
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
			lunch.skip()
			get_viewport().set_input_as_handled()
		return
	var photo_key: bool = event is InputEventKey and event.keycode == KEY_P
	var photo_button: bool = event is InputEventJoypadButton and event.button_index == JOY_BUTTON_DPAD_DOWN
	if running and not paused and not destination_map.visible and (photo_key or photo_button):
		photo_mode.toggle(self)
		get_viewport().set_input_as_handled()
		return
	if photo_mode.active:
		if photo_mode.taking:return
		if event is InputEventKey and event.keycode in [KEY_F12,KEY_ENTER,KEY_KP_ENTER]:
			photo_mode.capture()
		elif event.is_action_pressed("ui_cancel"):
			photo_mode.toggle(self)
		elif event is InputEventJoypadButton:
			match event.button_index:
				JOY_BUTTON_LEFT_STICK: photo_mode.double_exposure(self)
				JOY_BUTTON_BACK: photo_mode.plume(self)
				JOY_BUTTON_RIGHT_STICK: photo_mode.guides()
				JOY_BUTTON_LEFT_SHOULDER: city.toggle_rain(camera)
				JOY_BUTTON_DPAD_UP: city.weather.cycle(city,camera)
				JOY_BUTTON_RIGHT_SHOULDER: photo_mode.cycle_light(self)
				JOY_BUTTON_Y: photo_mode.close_up(self)
				JOY_BUTTON_DPAD_LEFT: photo_mode.emote(-1)
				JOY_BUTTON_DPAD_RIGHT: photo_mode.emote(1)
				JOY_BUTTON_A: photo_mode.capture()
				JOY_BUTTON_B: photo_mode.toggle(self)
				JOY_BUTTON_X:
					if not photo_mode.taking:
						photo_mode.cycle_lens()
		elif event is InputEventKey and not photo_mode.taking:
			match event.keycode:
				KEY_B: photo_mode.double_exposure(self)
				KEY_F: photo_mode.plume(self)
				KEY_H: photo_mode.guides()
				KEY_C: photo_mode.close_up(self)
				KEY_Q: photo_mode.emote(-1)
				KEY_E: photo_mode.emote(1)
				KEY_L: photo_mode.cycle_lens()
				KEY_N: city.change_time()
				KEY_K: city.toggle_golden_hour()
				KEY_R:
					if event.shift_pressed:city.weather.cycle(city,camera)
					else:city.toggle_rain(camera)
		return
	if dash.active:
		if (event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_START)) and not dash.finished:
			_toggle_pause()
		elif not paused:
			dash.handle(event)
		return
	if immersion.active:
		if event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.button_index==JOY_BUTTON_START):_toggle_pause()
		return
	var map_key: bool = event is InputEventKey and event.keycode == KEY_M
	var map_button: bool = event is InputEventJoypadButton and event.button_index == JOY_BUTTON_DPAD_UP and not destination_map.visible
	if running and not paused and (map_key or map_button):
		if destination_map.visible:
			destination_map.hide()
		else:
			destination_map.browse()
		get_viewport().set_input_as_handled()
		return
	if destination_map.visible:
		if event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_B):
			if destination_map.in_directory:destination_map.close_directory()
			else:destination_map.hide()
		return
	if event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_START):
		if running:
			_toggle_pause()
		return
	if not running or paused:
		return
	if pranks.input(event):return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_MIDDLE and not rear_view and _mouse_look_active():
			_center_view()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera_zoom = minf(1.4, camera_zoom + 0.08)
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera_zoom = maxf(0.72, camera_zoom - 0.08)
	if event is InputEventKey:
		match event.keycode:
			KEY_X:
				if not current_car:
					if boxing._can(self):boxing.request()
					elif wedding.active or tax.active:street_guide.missed(self)
			KEY_U: game_interface.shop.open(true)
			KEY_F: toot()
			KEY_SPACE:
				if not current_car:
					toot(true)
			KEY_Q: refill()
			KEY_1: message("BEAN PASTE   •   "+use_packet()+"   /   %d left"%wallet.packets,1.95)
			KEY_E: interact()
			KEY_C: vent()
			KEY_F1: toggle_help()
			KEY_N: city.change_time()
			KEY_K:
				city.toggle_golden_hour()
				message("Golden hour" if city.golden_hour else "Daylight", 1.35)
			KEY_R:
				if event.shift_pressed:
					city.weather.cycle(city,camera)
					message("ISLAND WEATHER    /    "+city.weather.caption(),2.6)
					return
				city.toggle_rain(camera)
				message("Rain   •   Wet roads" if city.wet else "Rain cleared", 1.6)
			KEY_F7:
				injuries.set_blood(not injuries.effects.blood)
				message("Blood effects on" if injuries.effects.blood else "Blood effects off",2.2)
			KEY_H: honk()
			KEY_B:
				if event.shift_pressed:
					bumper_stickers.open_picker(self, current_car)
				else:
					bumper_stickers.cycle(self, current_car)
			KEY_L: city.repair_bay.repaint(self, current_car)
			KEY_PERIOD:
				if game_interface.theme_on:game_interface.theme_player.skip(self)
			KEY_J:
				if current_car != null:
					radio.toggle(self)
			KEY_BRACKETLEFT,KEY_BRACKETRIGHT:
				if current_car:radio.tune(self,-1 if event.keycode==KEY_BRACKETLEFT else 1)
			KEY_V:
				close_camera = not close_camera
				camera_zoom = 1.0
			KEY_G: read_review()
	elif event is InputEventJoypadButton:
		match event.button_index:
			JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT:
				if current_car:radio.tune(self,-1 if event.button_index==JOY_BUTTON_DPAD_LEFT else 1)
			JOY_BUTTON_LEFT_STICK: honk()
			JOY_BUTTON_RIGHT_STICK: _center_view()
			JOY_BUTTON_LEFT_SHOULDER: read_review()
			JOY_BUTTON_RIGHT_SHOULDER: toot()
			JOY_BUTTON_A:
				if not current_car:
					toot(true)
			JOY_BUTTON_X: refill()
			JOY_BUTTON_Y: interact()
			JOY_BUTTON_B: vent()
			JOY_BUTTON_BACK:
				if not campaign.live:toggle_help()

# Button events arrive between simulation steps, while the visible models
# are on the hills. Run interactions on the same street plan as normal AI.
func _street_action(action:Callable) -> void:
	var raised:=not terrain.planar
	if raised:terrain.begin_step()
	action.call()
	if raised:terrain.finish_step(self)

func toot(jumping := false) -> void:
	_street_action(_emit_gas.bind(jumping))

func _emit_gas(jumping:bool) -> void:
	if jump_time > 0.0 or wedding.intercept("F"):
		return
	if fart_cooldown > 0.0:
		return
	var cost := 16.0 if jumping else 8.0
	if gas < cost:
		if jumping and gas >= 8.0:
			message("Need 16% gas to jump. Still enough for a little squeak!", 2.0)
		else:
			message("Let the beans kick in." if wedding.active else "Out of gas! Use paste in your phone or order at a counter.", 2.0)
		return
	sound.let_rip(self, jumping)
	if current_car and not jumping:radio.answer(self,false)
	gas -= cost
	if current_car:nitrous.arm(self)
	if jumping:
		jump_time = JUMP_SECONDS
		sound.launch()
		camera_shake = 0.12
	fart_cooldown = 0.55
	var source := current_car if current_car != null else player
	city.shopfronts.dill.call_out(source.position,false)
	if not current_car and not campaign.odd_jobs.active:city.flock.reply(player.position,game_time)
	# Back up to a live mic or camera for the gag. Otherwise follow the actor's hips.
	if not current_car and wedding.active and mission in [0, 5] and wedding.target.is_finite():
		var toward: Vector3 = wedding.target - player.position
		if toward.length_squared() > 0.001 and toward.length() <= (3.75 if mission == 0 else 3.0):
			player.rotation.y = atan2(toward.x, toward.z)
	if campaign.copies.active:campaign.copies.toot(jumping)
	if tax.active:tax.toot(jumping)
	if lunch.active:lunch.toot()
	if not current_car:
		boxing.toot(self,jumping)
		midway.fight.toot()
		if backlot.job.active:backlot.job.toot(jumping)
	var direct_hit:=campaign.alibi.active and campaign.alibi.toot()
	if not direct_hit and not current_car:direct_hit=pursuit.dust(self)
	var rear := source.global_basis.z
	var p := source.position + rear * (2.3*float(current_car.get_meta("length_ratio",1.)) if current_car else 0.48)
	var cloud := acquire_cloud()
	cloud.release_velocity = rear * (0.55 if current_car else 1.35)
	if current_car:
		cloud.release_velocity -= rear * clampf(float(current_car.get_meta("speed",0))*0.20,-2.0,4.8)
	elif not (wedding.active and mission in [0,5]):
		cloud.release_velocity += runner.velocity * 0.26
	if jumping:
		cloud.strength = 1.4
		cloud.release_velocity *= 1.9
	cloud.position = p if _street_visible(source.position, p) and city.clear_at(p, 0.0) else source.position
	cloud.drift(0.0,Vector3.ZERO,city,camera)
	if tootorial:return
	if current_car != null:
		if passenger:
			cabin = minf(100.0, cabin + (18.0 if windows_open else 38.0))
			if not wedding.active:
				var comment: String = street.passenger(self)
				if not comment.is_empty():
					game_interface.overheard("PASSENGER", comment,current_car)
	if dash.active:
		return
	if not tax.active or tax.stage==1 and current_car:wedding.on_toot()
	if not current_car:
		city.comedy_club.mic_toot(self, player.position)
	var reach := 5.8 if jumping else 4.0
	if not current_car and wallet.has_kit("pranks"):reach *= 1.25
	for person in people:
		if person.position.distance_to(cloud.position) < reach and _street_visible(cloud.position, person.position):
			expose(person, cloud.position, true)
	if (heat > 0.0 or current_car != null) and not wedding.active and not direct_hit:
		pursuit.incident(self,.22,source.position,"NOISE REPORT")
	_inspection_toot()
	air_miles.penalty(self, 7.0, air_miles.TOOT_LINES[air_miles.fare_index])
	if quiet_test_remaining > 0.0:
		_fail_quiet_park_test("The warden heard that. The pavement is willing to testify.")

func _mission_sample_sign(person: Node3D, role: String) -> Label3D:
	var sign := city._sign(person, "AIR SAMPLE\n" + role, Vector3.UP * 2.30, 26, LIME)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.pixel_size = 0.005
	sign.visibility_range_end = 18.0
	sign.hide()
	return sign

func expose(person: Node3D, source := Vector3.INF, direct := false) -> void:
	if person==boxing.rival or person==boxing.challenger or dash.active or injuries.is_active(person):
		return
	var id: int = person.get_meta("index")
	if wedding.active and mission == 0 and id < 4:
		return
	var sample := not wedding.active and mission == 5 and person.has_meta("sample_sign") and not downtown_sampled.has(id)
	if sample:
		downtown_sampled[id] = true
		downtown_tags += 1
		var sign: Label3D = person.get_meta("sample_sign")
		sign.hide()
		if downtown_tags >= 3:
			mission = 6
			delivery_marker.hide()
			score += 1000
			filed_air_samples.clear()
			for sampled_id: int in downtown_sampled:
				filed_air_samples.append(sampled_id - 64)
			_refresh_air_report_board()
			_save_side_progress()
			radio.queue_bulletin("DOWNTOWN AIR QUALITY: %s The full report is on the east sidewalk." % person.get_meta("sample_finding"))
			message("DOWNTOWN AIR QUALITY COMPLETE — refill for the finale.\nReport posted on the east sidewalk.", 4.5)
		else:
			message("DOWNTOWN SAMPLE %d/3 — %s" % [downtown_tags, person.get_meta("sample_finding")], 3.0)
	if npc_ids.has(id) and not sample:
		if direct:
			_street_reply(person, "fart")
		return
	npc_ids[id] = true
	combo = mini(5, combo + 1)
	combo_time = 6.0
	if not wedding.active and combo in [3, 5]:
		wedding.ui.pop("TRIPLE RIP!" if combo == 3 else "FARTNADO!")
	score += 100 * combo
	if not wedding.active:
		pursuit.incident(self,.38,person.position,"BAD AIR")
	person.set_meta("flee", 3.0)
	var origin := source if source.is_finite() else player.position
	var away := person.position - origin
	away.y = 0.0
	person.set_meta("flee_direction", away.normalized() if away.length_squared() > 0.0025 else Vector3.FORWARD.rotated(Vector3.UP, id * 2.4))
	var profile: Dictionary = PEDESTRIAN_REACTIONS[id % PEDESTRIAN_REACTIONS.size()]
	art.react(person, id)
	if not wedding.active or id >= 4:
		_street_reply(person, "fart")
	person.set_meta("flinch",float(profile.lean))
	var impulse: Vector3 = person.get_meta("flee_direction")
	person.set_meta("walk_velocity",impulse*(2.7 if direct else 1.35))
	if not wedding.active and mission == 0 and npc_ids.size() >= 3:
		if current_car == player_car:
			mission = 2
			curb_pickup.begin(self)
		else:
			mission = 1
			message("Get in your blue car by the start!", 3.0)

# A regular packet takes the starting reserve to full effectiveness.
const START_RESERVE:=25.
const READY_GAS:=65.

func preparation()->float:
	return clampf(inverse_lerp(START_RESERVE,READY_GAS,gas),.0,1.)

func use_packet()->String:
	if not running or paused or immersion.active or dash.active or club.active or campaign.finale.active or campaign.race.modal() or lunch.serving:
		return "Save it for the street"
	if gas>=99.99:return "Gas full"
	if wallet.packets<=0:return "Earn paste on jobs"
	if not wallet.order(0,-1,""):return "Can’t save"
	gas=minf(100.,gas+wallet.packet_gain())
	sound.refill()
	return "Gas   %d%%"%roundi(gas)

func refill() -> void:
	if midway.fight.active:
		midway.fight.sample()
		return
	if midway.crowd.eat() or carts.order(self):return
	if not current_car and stores.enter():return
	if lunch.eat():return
	var pos := current_car.position if current_car != null else player.position
	for restaurant in city.restaurants:
		if restaurant.distance_to(pos) < 10.0:
			var castle:=city.castle_stops.has(restaurant)
			var brand:String=city.restaurants[restaurant]
			if campaign.live and not ROUTES.has(mission) and replay_delivery<0:
				if not current_car:
					message("Walk through the front door and order at the counter.",2.)
					return
				if absf(current_car.get_meta("speed",0.))>2.:
					message("Stop for curb service. Full tank $12.",2.)
					return
				if not wallet.order(12,0,brand):
					message("Full tank $12. Earn cash inside at the counter.",2.5)
					return
			gas = 100.0
			sound.refill()
			if mission == 10 and replay_delivery >= 0 and delivery_time <= 0.0 and inspection_time <= 0.0:
				if current_car == null:
					message("REFILLED — bring a car for the crate. It refuses to ride piggyback.", 3.0)
					return
				_start_delivery(replay_delivery)
				destination_map.follow_delivery_replay()
				return
			if not wedding.active and ROUTES.has(mission) and delivery_time <= 0.0:
				_start_delivery(mission)
			else:
				var inspect:bool=not campaign.live or (destination_map.destination_name==destination_map.AIR_INSPECTION and campaign.logbook.active=="")
				if mission == 10 and inspection_time == 0.0 and delivery_time <= 0.0 and castle and inspect:
					inspection_index = 0
					inspection_time = INSPECTION_LIMIT
					_refresh_inspection_sockets()
					_mark_inspection_stop()
					if campaign.live:destination_map.follow_delivery_replay()
					message("DEPARTMENT OF AIR — provide four samples. Your nose is the paperwork.", 4.0)
				else:
					const REFILL_RECEIPTS := [
						"“You want that to go?”   “In about ten minutes.”",
						"Napkins, ketchup, spare underwear. You’re all set.",
						"Drive-through only. We’re still airing out the dining room."
					]
					var index := posmod(roundi(restaurant.x / city.BLOCK) + roundi(restaurant.z / city.BLOCK) * 2, REFILL_RECEIPTS.size())
					var receipt:String="We cut the pizza. You cut the cheese." if brand=="PIZZA BUTT" else REFILL_RECEIPTS[index]
					message(brand+" · GAS TANK FULL\n" + receipt, 4.0)
			return
	message("Find Pizza Butt, Slider Palace or Taco Hut on the shop map.", 2.0)

func interact() -> void:
	boarding.finish()
	if backlot.job.active:
		_street_action(backlot.job.pick)
		return
	if midway.trip.enter() or metro.ride.enter() or stores.enter(false, true):return
	_street_action(_change_vehicle)

var street_keys:=preload("res://scripts/street_keys.gd").new()
var door_blocked := false

func nearby_car() -> Node3D:
	var nearest: Node3D
	var distance := 4.0
	door_blocked = false
	for car in vehicle_obstacles:
		if not car.visible or rollovers.is_active(car) or car.has_meta("burning") or car.has_meta("courier") or car.has_meta("leaving_garage"):
			continue
		var d := car.position.distance_to(player.position)
		if d < distance:
			if not city.clear_car_access(car.position, player.position, vehicle_obstacles, car):
				door_blocked = true
				continue
			nearest = car
			distance = d
	return nearest

func _change_vehicle() -> void:
	if campaign.race.active or midway.fight.active:return
	if boxing.rob(self):return
	if jump_time > 0.0 or tax.on_mic:
		return
	if current_car != null:
		if absf(float(current_car.get_meta("speed", 0.0))) > 2.0 and not current_car.has_meta("burning"):
			message("Stop first. Your shoes don't have brakes.", 2.0)
			return
		var exit_point: Vector3 = city.car_exit_point(current_car, vehicle_obstacles, people,true)
		if current_car.has_meta("burning") and exit_point==Vector3.INF:
			exit_point=wrecks.escape(current_car)
		if exit_point == Vector3.INF:
			message("Can't open the doors. Even the car wants to leave.", 2.0)
			return
		street_guide.cancel()
		if current_car.has_meta("burning"):
			var momentum:Vector3=-current_car.basis.z*float(current_car.get_meta("speed",0.))
			current_car.set_meta("speed",.0)
			_hide_headlights(current_car)
			if momentum.length()>1.:pushes.strike(self,current_car,momentum,current_car.position)
		else:_hide_headlights(current_car)
		curb_pickup.cancel(self)
		current_car.set_meta("occupied", false)
		passenger = false
		if not boarding.begin(current_car,exit_point,false):
			sound.collisions.cue(&"open",exit_point+Vector3.UP*.9,-12.3)
		player.position = exit_point
		current_car = null
		radio.disembark(self)
		cabin = 0.0
		player.visible = true
		_update_ordinance_reading_ring()
		return
	var nearest := nearby_car()
	if campaign.alibi.active and campaign.alibi.car.visible and not campaign.alibi.car.has_meta("burning") and not rollovers.is_active(campaign.alibi.car):
		var job_car:=campaign.alibi.car
		if job_car.position.distance_squared_to(player.position)<16. and city.clear_car_access(job_car.position,player.position,vehicle_obstacles,job_car):nearest=job_car
	if campaign.alibi.active and campaign.alibi.entry_blocked(nearest):return
	if nearest == null:
		message("Can't reach the car from here. Try the other side." if door_blocked else "Get closer to a car. Triangle / E to get in.", 2.0)
		return
	runner.reset()
	current_car = nearest
	radio.board(self)
	if not boarding.begin(nearest,player.position,true):
		sound.collisions.cue(&"close",player.position+Vector3.UP*.9,-12.8,.93 if nearest.has_meta("wagon") else 1.)
	pushes.reset(current_car)
	_update_ordinance_reading_ring()
	yield_feedback = 0.0
	yield_notice_shown = false
	passenger = false
	current_car.set_meta("occupied", false)
	current_car.set_meta("speed", 0.0)
	hot_box_fraction = 0.0
	player.visible = false
	cabin = 0.0
	windows_open = false
	if wedding.active and nearest == player_car:
		wedding.seat_guest()
		return
	if nearest != player_car and not nearest.has_meta("stolen"):
		var patrol:=nearest.has_meta("patrol")
		if nearest in traffic or patrol:street_keys.take(self,nearest)
		else:
			nearest.set_meta("stolen",true)
			pursuit.incident(self,1.2,current_car.position,"CAR THEFT",passenger)
		score += 500
		message("The siren’s yours. The paperwork’s theirs.    "+("[L3]" if using_pad else "[H]")+"  Siren    +500" if patrol else "Borrowed indefinitely.   +500",2.3)
	if campaign.alibi.active:campaign.alibi.entered()
	if not wedding.active and mission in [1, 2] and nearest == player_car:
		mission = 2
		curb_pickup.begin(self)

func vent() -> void:
	_street_action(_windows)

func _windows() -> void:
	if not current_car and boxing.rival:
		boxing.dodge(self)
		return
	if current_car == null:
		message("Already outside.", 1.8)
		return
	windows_open = not windows_open
	if campaign.alibi.active and current_car==campaign.alibi.car:
		campaign.alibi.window()
		return
	if windows_open and passenger and cabin > 12.0:
		_release_window_vapor()
	message("Windows open   •   Airing out" if windows_open and cabin>12. else ("Windows open" if windows_open else "Windows closed"), 1.3)

func _release_window_vapor() -> void:
	var car := current_car
	var center := car.position
	var wake := car.global_basis.z * clampf(float(car.get_meta("speed", 0.0)) * 0.17, -3.0, 3.0)
	for side: float in [-1.0, 1.0]:
		var outward := car.global_basis.x * side
		var mouth := center + outward * (city.vehicle_half_width(car) + 0.11)
		if not city.clear_at(mouth, 0.0) or not city.prop_path_clear(center, mouth, 0.0):
			continue
		var vapor := acquire_cloud()
		vapor.position = mouth + Vector3.UP * 0.79
		vapor.visual_only = true
		vapor.strength = lerpf(0.32, 0.84, cabin * 0.01)
		vapor.release_velocity = outward * 1.65 + wake
		vapor.scale = Vector3.ONE * 0.64
		vapor.drift(0.0, Vector3.ZERO, city, camera)

func toggle_help() -> void:
	if not paused:
		showing_help=true
		_toggle_pause()
		game_interface.settings_panel.controls(true)

func update_car(delta: float, _move: Vector2) -> void:
	if delta <= 0.0:
		return
	var drive := vehicle_effects.control(current_car)
	var previous_speed: float = current_car.get_meta("speed",0.0)
	drive.throttle = 1.0 if pressed(KEY_W) else maxf(0.0,axis(JOY_AXIS_TRIGGER_RIGHT))
	drive.brake = 1.0 if pressed(KEY_S) else maxf(0.0,axis(JOY_AXIS_TRIGGER_LEFT))
	drive.steering = clampf(float(pressed(KEY_D))-float(pressed(KEY_A))+axis(JOY_AXIS_LEFT_X),-1.0,1.0)
	drive.handbrake = pressed(KEY_SPACE,JOY_BUTTON_A)
	if current_car.has_meta("burning"):
		drive.throttle=.0
		drive.brake=.0
		drive.handbrake=true
		drive.boost=.0
	else:drive.boost = nitrous.update(self,drive,delta)
	if wedding.active and mission in [2,8] and previous_speed > 0.0:
		_clear_lane()
	var before := current_car.position
	var reach := maxf(absf(previous_speed)+delta*38.0,1.0)*delta+3.4
	var walkers: Array[Node3D] = []
	for person in people:
		if person.visible and person.position.distance_squared_to(before) < reach*reach and not injuries.is_active(person):
			walkers.append(person)
	for guest: Node3D in air_miles.waiting_passengers:
		if guest.visible and guest.position.distance_squared_to(before) < reach*reach:
			walkers.append(guest)
	current_car.set_meta("driving_into_water",true)
	drive.drive(self,current_car,walkers,delta)
	current_car.remove_meta("driving_into_water")
	if immersion.try_enter(self,drive.velocity):
		wrecks.interrupt()
		return
	wedding.steer = drive.rack
	var after := current_car.position
	_update_yield_feedback(drive.yielded,delta)
	var braking := drive.handbrake or (drive.brake>0.15 and previous_speed>0.0) or (drive.throttle>0.15 and previous_speed<0.0)
	vehicle_effects.brake_lamps(current_car,yield_feedback>0.0 or braking)
	vehicle_effects.reverse_lamps(current_car,drive.speed < -0.1,city.night)
	if drive.hardest >= 7.0:
		_report_impact(drive.hardest,drive.spark_dir,drive.spark_point)
	vehicle_effects.suspension.pose(current_car,city,drive,delta,wedding.props.cake,replay_cargo,replay_crates_intact)
	var speed_over_ground := before.distance_to(after)/delta
	var film:float=city.tyre_water(after)
	var wet_speed:=speed_over_ground if film>.0 else .0
	var sliding := speed_over_ground>5.0 and drive.tire_slip>0.52
	vehicle_effects.update_trail(current_car,before,after,film>.0,sliding and (not city.wet or film>.0),camera,wet_speed,film)
	sound.wet_tires(wet_speed,sliding,not windows_open,delta)
	city.parking_exam.observe_drive(current_car,before,after,-current_car.basis.z)
	player.position = after
	if not wedding.active and mission == 2 and current_car == player_car and heat < 0.4 and passenger and hot_box_time >= 3.0:
		curb_pickup.cancel(self)
		mission = 3
		score += 1000
		wallet.award("Dutch oven",220,"classic-2")
		message("GETAWAY COMPLETE — refuel to start Crave Crate Express. +1000", 5.0)

# Keep orbit in the character's world frame when walking and in the
# car's frame when driving. Moving the right stick never steers the wheels.
func _center_view() -> void:
	view_yaw = 0.0 if current_car else player.rotation.y
	view_tilt = 0.0
	look_hold = 0.0

func _orbit_input(delta: float) -> void:
	var subject := current_car if current_car else player
	if subject != camera_subject:
		camera_subject = subject
		view_yaw = 0.0
		view_tilt = 0.0
		look_hold = 0.0
	var was_rear := rear_view
	rear_held = rear_held+delta if current_car and pressed(KEY_T,JOY_BUTTON_RIGHT_STICK) else 0.0
	rear_view = rear_held > 0.0 and (pressed(KEY_T) or rear_held > 0.18)
	camera_cut = rear_view != was_rear
	if rear_view:
		return
	var stick := Vector2(axis(JOY_AXIS_RIGHT_X),axis(JOY_AXIS_RIGHT_Y)).limit_length()
	var power := clampf((stick.length()-0.18)/0.82,0.0,1.0)
	if power>0.0:
		var look := stick.normalized()*lerpf(power,power*power,0.58)
		view_yaw = wrapf(view_yaw-look.x*3.12*delta,-PI,PI)
		view_tilt = clampf(view_tilt+look.y*1.74*delta,-0.67,0.96)
		look_hold = 1.45
	else:
		look_hold = maxf(0.0,look_hold-delta)
		if current_car and look_hold <= 0.0 and absf(current_car.get_meta("speed",0.0))>3.0:
			view_yaw = rotate_toward(view_yaw,0.0,delta*2.75)
			view_tilt = move_toward(view_tilt,0.0,delta*1.45)

func update_camera(delta: float) -> void:
	if camera == null:
		return
	if backlot.job.active and backlot.job.film(delta):return
	var target := current_car if current_car != null else player
	var anchor := target.position
	if not terrain.poses.has(target):anchor.y+=Relief.ground(anchor)
	var offset := Vector3(0, 7.4, 11.3)
	var focus_height := 1.58
	var pace := absf(float(current_car.get_meta("speed", 0.0))) if current_car else 0.0
	var azimuth := view_yaw
	var tilt := view_tilt
	if current_car:
		chase.track(current_car,anchor,close_camera,view_yaw,view_tilt,nitrous.power,wrecks.framing,delta)
		offset = chase.boom
		focus_height = chase.lens.value.z
		camera.fov = chase.lens.value.x
		azimuth = chase.orbit.value.x
		tilt = chase.orbit.value.y
	else:
		chase.release()
		var fov := 56.0 if close_camera else 65.0
		camera.fov = lerpf(camera.fov, fov + 7.5 * nitrous.power + 7.*wrecks.framing, minf(delta * 6.0, 1.0))
		if close_camera:
			offset = Vector3(1.24, 2.78, 7.65)
			if absf(carts.shoulder)>.014:
				offset=offset.lerp(Vector3(2.27*signf(carts.shoulder),2.381,4.062),absf(carts.shoulder))
			focus_height = 1.52
	# Keep the whole balloon on screen as the player approaches the last mic.
	if wedding.tour_active and (mission == 5 or not wedding.ending.is_empty()) and not current_car:
		var approach := clampf((14.0 - player.position.distance_to(wedding.tour.FINAL)) / 10.0, 0, 1)
		focus_height = lerpf(focus_height, 2.75, approach)
		offset = offset.lerp(Vector3(0,4.1,9.1), approach)
	if wrecks.framing>0. and current_car and not rear_view:
		var swing:=wrecks.framing
		offset+=current_car.basis.x*2.1*swing*wrecks.bend
		focus_height+=swing*.58
	offset = Vector3.UP * focus_height + (offset - Vector3.UP * focus_height) * camera_zoom
	var focus := anchor + Vector3.UP * focus_height
	if close_camera and not current_car:
		focus += Vector3.RIGHT.rotated(Vector3.UP,view_yaw)*(0.65*offset.x/1.24)
		focus.y += jump_height * 0.30
	elif current_car:
		focus += chase.aim
	if not current_car and pranks.raised>0.:
		var aiming:=pranks.raised
		var boom:=Vector3(.82,2.5,6.03).lerp(Vector3(.72,1.84,3.44),pranks.tight)
		var side:=Vector3.RIGHT.rotated(Vector3.UP,view_yaw)
		focus=focus.lerp(anchor+Vector3.UP*1.49+side*.68,aiming)
		offset=offset.lerp(boom,aiming)
	if not current_car and boxing.camera_weight>0.:
		var w:=smoothstep(0.,1.,boxing.camera_weight)
		var compose:Vector3=boxing.center*w
		focus=focus.lerp(anchor+Vector3.UP*1.08,w)+compose
		anchor+=compose
		focus_height=lerpf(focus_height,1.08,w)
		offset=offset.lerp(Vector3(0,1.91,4.08*camera_zoom+boxing.center.length()*.7).rotated(Vector3.UP,boxing.angle),w)
	if rear_view and current_car:
		offset = Vector3.UP*(4.1+minf(0.55,pace*0.02)) - current_car.global_basis.z*7.9
		focus = anchor + Vector3.UP*1.48 + current_car.global_basis.z*1.4
	elif absf(azimuth)+absf(tilt)>0.0001:
		var centered := Vector3.UP*focus_height
		var boom := (offset-centered).rotated(Vector3.UP,azimuth)
		var flat := Vector3(boom.x,0.0,boom.z)
		var radius := boom.length()
		var elevation := clampf(atan2(boom.y,flat.length())+tilt,asin((0.43-focus_height)/radius),1.21)
		offset = centered+radius*(flat.normalized()*cos(elevation)+Vector3.UP*sin(elevation))
	view_lens.set_shader_parameter("rush", minf(1.0, nitrous.power + maxf(pace - 19.0, 0.0) * 0.02))
	# Follow the pitch of the road, including when orbiting a hillside.
	offset.y+=Relief.ground(anchor+offset)-Relief.ground(anchor)
	var ideal := anchor + offset
	var desired: Vector3 = city.camera_clearance(focus, ideal, vehicle_obstacles, current_car)
	# Backing up to a wall leaves too little horizontal room to see the
	# trunk. Gain height on the same side before trying the opposite view.
	if current_car and not desired.is_equal_approx(ideal):
		var flat := Vector3(offset.x, .0, offset.z).normalized()
		var gap := flat.dot(desired-anchor)
		if gap<4.12:
			var raise_by := smoothstep(.0,1.9,4.12-gap)
			var lift := lerpf(desired.y-anchor.y,maxf(offset.y,5.91),raise_by)
			var over := anchor+flat*maxf(1.12,gap-.17*raise_by)+Vector3.UP*lift
			var lifted: Vector3 = city.camera_clearance(focus,over,vehicle_obstacles,current_car)
			if lifted.distance_squared_to(focus)>desired.distance_squared_to(focus):
				desired=lifted
	if current_car == null and desired.distance_to(focus) < 4.8-1.74*boxing.camera_weight-2.67*pranks.raised-1.77*absf(carts.shoulder):
		# Rise over low obstructions before allowing the camera to cross the player.
		for rise in [3.0, 5.5]:
			var lifted: Vector3 = city.camera_clearance(focus, anchor + offset * 0.5 + Vector3.UP * rise, vehicle_obstacles)
			if lifted.distance_squared_to(focus) > desired.distance_squared_to(focus):
				desired = lifted
	if desired.distance_to(focus) < 3.0:
		var horizontal := Vector3(offset.x, 0, offset.z)
		if close_camera and current_car != null:
			var shoulder := current_car.global_basis.x * 4.65
			for side: float in [-1.0, 1.0]:
				var flank := anchor + horizontal * 0.55 + shoulder * side + Vector3.UP * offset.y
				var clear_flank: Vector3 = city.camera_clearance(focus, flank, vehicle_obstacles, current_car)
				if clear_flank.distance_squared_to(focus) > desired.distance_squared_to(focus):
					desired = clear_flank
		if desired.distance_to(focus) < 3.0:
			var alternate: Vector3 = city.camera_clearance(focus, anchor - horizontal + Vector3.UP * offset.y, vehicle_obstacles, current_car)
			if alternate.distance_squared_to(focus) > desired.distance_squared_to(focus):
				desired = alternate
		if current_car == null and desired.distance_squared_to(focus) < 9.0:
			for side: float in [-1.0, 1.0]:
				var shoulder := Vector3(side * horizontal.length() * 0.72, offset.y, 0.0)
				var flank: Vector3 = city.camera_clearance(focus, anchor + shoulder, vehicle_obstacles, current_car)
				if flank.distance_squared_to(focus) > desired.distance_squared_to(focus):
					desired = flank
	# Check both the target and the smoothed path during a right-stick
	# orbit. The moving show stage is absent from the street camera index.
	var stage_art: Node3D = wedding.tour.show_art if wedding.tour_active and not current_car else null
	var at_show: bool = stage_art != null and stage_art.stage.is_visible_in_tree() and focus.distance_squared_to(stage_art.stage.global_position) < 625.0
	if at_show:
		desired = stage_art.clear_orbit(focus, desired)
	var blended := desired
	if current_car:
		blended = chase.recover(ideal,desired,focus,delta,camera_cut or rear_view)
	elif not camera_cut:
		blended = camera.position.lerp(desired, 1.0 - exp(-delta*12.0))
	var safe_blend: Vector3 = city.camera_clearance(focus, blended, vehicle_obstacles, current_car)
	# When switching sides, the interpolated ray can hit the same obstruction
	# again and pin the camera against the character.
	if safe_blend.distance_squared_to(focus) < 4.0 and desired.distance_squared_to(focus) >= 9.0:
		safe_blend = desired
	if at_show:
		safe_blend = stage_art.clear_orbit(focus, safe_blend)
	safe_blend.y=maxf(safe_blend.y,Relief.ground(safe_blend)+0.39)
	if current_car:chase.correction = safe_blend-ideal
	camera.position = safe_blend
	if camera.position.distance_squared_to(focus) > 0.001:
		camera.look_at(focus, Vector3.UP)
		if current_car:
			chase_roll = .0 if rear_view else chase.bank
		else:
			chase_roll = lerpf(chase_roll,.0,1.0-exp(-delta*5.5))
		camera.rotate_object_local(Vector3.BACK,chase_roll+wrecks.framing*wrecks.bend*.067)
	camera_shake = move_toward(camera_shake, 0.0, 2.6 * delta)
	camera.h_offset = camera_shake * sin(game_time * 104.0)
	camera.v_offset = camera_shake * cos(game_time * 91.0) * 0.61
	if current_car == null:
		camera.v_offset -= runner.compression*0.32
	if wedding.active and wedding.ui:
		wedding.ui._point_at(wedding.target)

func _update_yield_feedback(yielded: bool, delta: float) -> void:
	if not yielded:
		yield_feedback = maxf(0.0, yield_feedback - delta)
		if yield_feedback == 0.0:
			yield_notice_shown = false
		return
	yield_feedback = 0.65
	if wedding.active and not yield_notice_shown and message_time <= 0.0:
		message("Honk to clear the lane  [%s]" % ("L3" if using_pad else "H"), 1.8)
		yield_notice_shown = true
	elif not wedding.active and not yield_notice_shown and message_time <= 0.0:
		if game_time<next_crossing_tip or radio.on_air() or pursuit.active or campaign.race.active:return
		next_crossing_tip=game_time+42.
		message(YIELD_NOTICES[yield_notice] % ("L3" if using_pad else "H"), 1.65)
		yield_notice = (yield_notice + 1) % YIELD_NOTICES.size()
		yield_notice_shown = true

func _update_wagon_wipers(delta: float) -> void:
	art.washers.step(self,delta)
	var target := 0.0
	var clearing := 0.0
	if city.wet:
		wiper_cycle = fposmod(wiper_cycle + delta*(.49+.67*city.weather.rain), 3.2)
		var sweep := minf(wiper_cycle / 1.55, 1.0)
		target = sin(sweep * PI) * 1.74
		clearing = 1.0 - smoothstep(0.85, 3.2, wiper_cycle)
	else:
		wiper_cycle = 0.0
	for wiper in wagon_wipers:
		wiper.rotation.z = move_toward(wiper.rotation.z, target, delta * 4.4)
		var covered_angle := wiper.rotation.z if wiper_cycle < 0.775 else 1.74
		ObjectValues.write(wagon_wipers[wiper], "wiper_clearance", Vector2(covered_angle, clearing))

func _build_garden_walkers() -> void:
	var reactions := [
		"I came here for fresh air. I'll be asking the ducks for a refund.",
		"I wished for a breeze. I should have specified the source.",
		"Can the poppies file a class-action appeal?"
	]
	var jackets := [Color("b29352"), Color("8e7db3"), Color("ad6656")]
	var greetings := [
		"The duck is on the payroll. I'm on a six-month trial.",
		"I wished for a corner office. They gave me a corner of the garden.",
		"The poppies are here on appeal. I'm here on my lunch break."
	]
	var rainy_greetings := [
		"The duck calls this a dry spell. We have different contracts.",
		"The fountain is accepting wishes by rain check.",
		"The poppies asked for water. The city sent the whole forecast."
	]
	var gusty_greetings := [
		"The duck's gone downwind. It says that's still working remotely.",
		"I wished for a breeze, singular. The fountain didn't read the form.",
		"The wind blew away the NO PICKING sign. The poppies are reviewing their options.",
	]
	var sunset_greetings := [
		"The duck has approved the sunset. We were waiting on its signature.",
		"The fountain takes wishes until dusk. After that, the water goes home.",
		"I asked for a golden hour. The city gave me forty minutes and a receipt.",
	]
	var followups := [
		"The duck turned down a promotion. It would have meant less time on the water.",
		"Try a wish at the fountain. The duck reviews requests in the order it feels like.",
		"Read the plant labels. The lavender has a longer appeals process than my parking ticket."
	]
	var night_greetings := [
		"I'm covering the duck's night shift. The duck is also here, supervising.",
		"I made an after-hours wish. The fountain put it in the overnight puddle.",
		"The plant labels are still open. The plants have stopped taking questions."
	]
	var supervisor_greetings := [
		"Puddle Supervisor! The duck wants to know if you'll validate its swimming.",
		"Congratulations on the promotion. Can you approve my wish for a smaller queue?",
		"Please supervise the puddle by the poppies. It keeps expanding without a permit."
	]
	for i in city.PLAZAS.size():
		var tile: Vector2i = city.PLAZAS[i]
		var center := Vector3(tile.x + 0.5, 0, tile.y + 0.5) * city.BLOCK
		var route := PackedVector3Array([
			center + Vector3(-2.38, 0, -2.42), center + Vector3(2.42, 0, -2.42),
			center + Vector3(2.42, 0, 1.28), center + Vector3(1.72, 0, 1.72),
			center + Vector3(1.28, 0, 2.42), center + Vector3(-2.38, 0, 2.42)
		])
		var walker := make_person(route[0], jackets[i], people.size())
		var jacket_material: ShaderMaterial = walker.get_meta("clothing")
		jacket_material.set_shader_parameter("garden_badge", true)
		walker.set_meta("garden_route", route)
		walker.set_meta("garden_corner", 1)
		walker.set_meta("garden_reaction", reactions[i])
		walker.set_meta("garden_greeting", greetings[i])
		walker.set_meta("garden_followup", followups[i])
		walker.set_meta("garden_night_greeting", night_greetings[i])
		walker.set_meta("garden_supervisor_greeting", supervisor_greetings[i])
		walker.set_meta("garden_rain_greeting", rainy_greetings[i])
		walker.set_meta("garden_gust_greeting", gusty_greetings[i])
		walker.set_meta("garden_sunset_greeting", sunset_greetings[i])
		if i == 2:
			walker.set_meta("garden_planted_greeting", "The poppies have taken root. Their lawyer says they'll be staying put.")

func _build_quiet_park_ranger() -> void:
	var entrance: Vector3 = city.QUIET_PARK_ENTRANCE
	var route := PackedVector3Array([
		entrance + Vector3(-1.79, 0.0, 2.9),
		entrance + Vector3(1.79, 0.0, 2.9),
		entrance + Vector3(1.79, 0.0, 8.85),
		entrance + Vector3(-1.79, 0.0, 8.85),
	])
	var ranger := make_person(route[0], Color("799c65"), people.size())
	ranger.name = "QuietParkRanger"
	quiet_park_ranger = ranger
	var uniform: ShaderMaterial = ranger.get_meta("clothing")
	uniform.set_shader_parameter("quiet_park_uniform", true)
	ranger.set_meta("garden_route", route)
	ranger.set_meta("garden_corner", 1)
	ranger.set_meta("garden_greeting", "I'm the noise warden. Most days I just put a finger to my lips and hope somebody notices.")
	ranger.set_meta("garden_followup", "You can read the muffler dedication with G. Please read it in your head.")
	ranger.set_meta("garden_rain_greeting", "I wrote the rain a warning. It washed the ink off before signing.")
	ranger.set_meta("garden_gust_greeting", "I'd tell the wind to keep it down, but I don't want it coming back.")
	ranger.set_meta("garden_sunset_greeting", "We asked for a quiet sunset. The sky went pink without making a sound. Model citizen.")
	ranger.set_meta("garden_night_greeting", "After dark we relax the rules. Even the crickets are allowed one encore.")
	ranger.set_meta("garden_reaction", "That's a noise violation with a second offense for lingering!")

func update_people(frame_time: float) -> void:
	# Spread distant AI over six frames, retaining elapsed time and full-rate
	# collisions close to the camera, player or a lingering cloud.
	crowd_tick += 1
	walkers_grid.begin(people)
	cars_grid.begin(vehicle_obstacles)
	walking_pass = true
	for index in people.size():
		var person := people[index]
		var transfer:CitizenTransfer=person.get_meta("shoulder_transfer")
		if person==boxing.rival or person==boxing.challenger or injuries.is_active(person) or panic.is_active(person):
			transfer.clear()
			if transfer.carry:transfer.carry.rest()
			continue
		var gap := person.position.distance_squared_to(player.position)
		var delta: float = frame_time + person.get_meta("deferred_move", 0.0)
		var near: bool = gap < 26.0 * 26.0 or person.get_meta("flee", 0.0) > 0.0
		if not near and (crowd_tick + index) % 6 != 0 and delta < 0.18:
			person.set_meta("deferred_move", delta)
			continue
		person.set_meta("deferred_move", 0.0)
		var animation: AnimationPlayer = person.get_meta("animation")
		animation.active = person.position.distance_squared_to(camera.position)<54.*54.
		var on_stage:=wedding.active and mission == 0 and int(person.get_meta("index")) < 4
		transfer.follow(person,animation,delta,near and not on_stage and not person.has_meta("reaction") and person.get_meta("flee",.0)<=.0)
		if transfer.carry:transfer.carry.follow(person,animation,delta,game_time)
		if on_stage:
			if wedding.tour_active:
				var mic: Vector3 = wedding.tour.MIC
				var audience_focus := mic + (player.position - mic).limit_length(1.2)
				var direction := person.position - audience_focus
				person.rotation.y = lerp_angle(person.rotation.y, atan2(direction.x, direction.z), 1.0 - exp(-delta * 6.0))
			else:
				person.rotation.y = PI
			art.animate(person, 0.0)
			continue
		var flee: float = person.get_meta("flee")
		var before := person.position
		var intent := Vector3.ZERO
		var route: PackedVector3Array = person.get_meta("island_route", person.get_meta("garden_route", PackedVector3Array()))
		if flee <= 0.0 and float(person.get_meta("garden_talk_until", 0.0)) > game_time:
			var facing := player.position - before
			if facing.length_squared() > 0.01:
				person.rotation.y = lerp_angle(person.rotation.y, atan2(-facing.x, -facing.z), minf(1.0, delta * 11.0))
			art.animate(person, 0.0)
			continue
		if flee > 0.0:
			person.set_meta("flee", maxf(0.0, flee - delta))
			var id: int = person.get_meta("index")
			var profile: Dictionary = PEDESTRIAN_REACTIONS[id % PEDESTRIAN_REACTIONS.size()]
			var away: Vector3 = person.get_meta("flee_direction", Vector3.ZERO)
			if flee > 3.0 - profile.pause:
				var flinch: float = person.get_meta("flinch",0.0)
				person.rotation.z = lerpf(person.rotation.z,flinch,1.0-exp(-delta*16.0))
				var recoil: Vector3 = person.get_meta("walk_velocity",Vector3.ZERO)
				var next_speed := recoil*exp(-delta*8.0)
				person.position = _pedestrian_step(before,(recoil-next_speed)/8.0,person)
				walkers_grid.moved(person, before)
				person.set_meta("walk_velocity",next_speed)
				var toward := -away
				person.rotation.y = lerp_angle(person.rotation.y, atan2(-toward.x, -toward.z), minf(1.0, delta * 9.0))
				art.animate(person, 0.0)
				continue
			person.rotation.z = move_toward(person.rotation.z, 0.0, delta * 0.68)
			intent = away * delta * float(profile.speed)
			if not route.is_empty():
				intent = _garden_walk(person, route, delta * 2.0)
		else:
			person.rotation.z = move_toward(person.rotation.z, 0.0, delta)
			if not route.is_empty():
				intent = _garden_walk(person, route, delta * 0.94)
			else:
				intent = _sidewalk_intent(person,delta) * delta
			if city.signals.pedestrian_waits(before, intent):
				person.set_meta("walk_velocity",Vector3.ZERO)
				art.animate(person, 0.0)
				continue
		var desired := intent/maxf(delta,0.001)
		var path = person.get_meta("street_walk") if person.has_meta("street_walk") else null
		var at_crossing: bool = path != null and path.on_zebra() and flee <= .0
		if at_crossing and not path.crossing:
			person.set_meta("walk_velocity",Vector3.ZERO)
			art.animate(person,.0)
			continue
		if near and route.is_empty() and not at_crossing:
			desired = StreetMotion.personal_space(person,walkers_grid.around(before,1.71),player if current_car == null else null,desired)
		var pace: Vector3 = person.get_meta("walk_velocity",Vector3.ZERO)
		pace = pace.move_toward(desired,delta * (7.2 if flee > 0 else 4.7) * (0.78 if city.wet else 1.0))
		intent = pace*delta
		if not route.is_empty() and flee <= 0.0:
			intent = intent.limit_length(desired.length()*delta)
		person.position = _pedestrian_step(before, intent, person)
		walkers_grid.moved(person, before)
		person.set_meta("walk_velocity",(person.position-before)/maxf(0.001,delta))
		if person.position.distance_squared_to(player.position) < 400.0:
			wet_footsteps.step(person, before, city)
		var moved := person.position - before
		if moved.length_squared() <= intent.length_squared() * 0.03:
			art.animate(person, 0.0)
		else:
			var meters_second := moved.length()/maxf(delta,0.001)
			art.animate(person, 0.8 if flee > 0.0 else 0.42, meters_second)
			person.rotation.y = lerp_angle(person.rotation.y, atan2(-moved.x, -moved.z), minf(1.0, delta * 11.0))

	walking_pass = false

func _sidewalk_intent(person: Node3D, delta: float) -> Vector3:
	if person.has_meta("street_walk"):
		return person.get_meta("street_walk").step(person,delta)
	var id: int = person.get_meta("index")
	var phase := game_time * 0.72 + float(id)
	var along := sin(phase) * (0.96 + 0.11 * posmod(id, 5))
	var across := cos(phase) * 0.18
	# Orient the idle walk along whichever street runs closest to this pedestrian.
	var position := person.position
	var block: float = city.BLOCK
	var gap_x := absf(position.x - snappedf(position.x, block))
	var gap_z := absf(position.z - snappedf(position.z, block))
	return Vector3(along, 0, across) if gap_z < gap_x else Vector3(across, 0, along)

func _garden_walk(person: Node3D, route: PackedVector3Array, distance: float) -> Vector3:
	var corner: int = person.get_meta("garden_corner")
	var fleeing: bool = person.get_meta("flee") > 0.0
	if not fleeing and game_time < float(person.get_meta("garden_pause_until", 0.0)):
		return Vector3.ZERO
	if person.position.distance_squared_to(route[corner]) < 0.0004:
		corner = (corner + 1) % route.size()
		person.set_meta("garden_corner", corner)
		if corner == 3 and not fleeing:
			person.set_meta("garden_pause_until", game_time + 1.4)
			return Vector3.ZERO
	return person.position.move_toward(route[corner], distance) - person.position

func _pedestrian_step(at: Vector3, motion: Vector3, walker: Node3D = null) -> Vector3:
	var local := cars_grid.around(at, 5.0 + motion.length()) if walking_pass else vehicle_obstacles
	var direct: Vector3 = city.slide(at, motion, 0.35, local)
	if at.distance_squared_to(direct) >= motion.length_squared() * 0.3 and _crowd_clear(walker, at, direct):
		return direct
	var left_motion := motion.rotated(Vector3.UP, PI / 3.0)
	var right_motion := motion.rotated(Vector3.UP, -PI / 3.0)
	var left: Vector3 = city.slide(at, left_motion, 0.35, local) if not city.signals.pedestrian_waits(at, left_motion) else at
	var right: Vector3 = city.slide(at, right_motion, 0.35, local) if not city.signals.pedestrian_waits(at, right_motion) else at
	if not _crowd_clear(walker, at, left):
		left = at
	if not _crowd_clear(walker, at, right):
		right = at
	return left if at.distance_squared_to(left) >= at.distance_squared_to(right) else right

func _player_walk(at: Vector3, motion: Vector3) -> Vector3:
	var steps := maxi(1, ceili(motion.length() / 0.18))
	var step := motion / float(steps)
	for i in steps:
		for axis_motion: Vector3 in [Vector3(step.x, 0, 0), Vector3(0, 0, step.z)]:
			var next: Vector3 = city.slide(at, axis_motion, 0.42, vehicle_obstacles)
			if _crowd_clear(player, at, next):
				at = next
	return at

func _crowd_clear(walker: Node3D, from: Vector3, to: Vector3) -> bool:
	if walker == null or from.is_equal_approx(to):
		return true
	if current_car == null and _crowd_blocks(player, walker, from, to):
		return false
	if walker==player or walker.has_meta("foot_patrol"):
		for u in pursuit.team:
			if _crowd_blocks(u.officer,walker,from,to):return false
	if midway.crowd.blocks(walker,from,to):return false
	if campaign.alibi.active and _crowd_blocks(campaign.alibi.guard,walker,from,to):return false
	if _crowd_blocks(air_miles.passenger_model, walker, from, to):
		return false
	if _crowd_blocks(air_miles.departing_passenger, walker, from, to):
		return false
	var local := walkers_grid.around(to, 0.59) if walking_pass else people
	for neighbor in local:
		if neighbor.position.distance_squared_to(to) < 0.58*0.58 and _crowd_blocks(neighbor, walker, from, to):
			return false
	return true

func _crowd_blocks(neighbor: Node3D, walker: Node3D, from: Vector3, to: Vector3) -> bool:
	if neighbor == null or neighbor == walker or not neighbor.visible or injuries.is_active(neighbor):
		return false
	var gap := neighbor.position.distance_squared_to(to)
	return gap < 0.58 * 0.58 and gap < neighbor.position.distance_squared_to(from)

func _update_wind() -> void:
	wind = city.weather.wind(PREVAILING_WIND,game_time)
	preload("res://scripts/portrait.gd").breeze=wind

# A vented window can release two billows every tap. Reclaim the
# oldest cosmetic release first so rapid venting never cancels a gag.
func acquire_cloud()->Plume:
	var cloud:Plume
	if not _plume_pool.is_empty():
		cloud=_plume_pool.pop_back()
	elif clouds.size()>=MAX_PLUMES:
		var index:=0
		for i in clouds.size():
			if clouds[i].visual_only:
				index=i
				break
		cloud=clouds.pop_at(index)
		terrain.poses.erase(cloud)
	else:
		cloud=Plume.new()
		add_child(cloud)
	cloud.restart()
	clouds.append(cloud)
	return cloud

func clear_clouds()->void:
	for cloud in clouds:
		_recycle_cloud(cloud)
	clouds.clear()

func _recycle_cloud(cloud:Node3D)->void:
	terrain.poses.erase(cloud)
	cloud.hide()
	_plume_pool.append(cloud)

func update_clouds(delta: float) -> void:
	for i in range(clouds.size() - 1, -1, -1):
		var cloud := clouds[i]
		var wake := _traffic_wake_at(cloud.position,cloud)
		cloud.drift(delta, wind + wake, city, camera, (1.8 if cloud.visual_only else 1.0) + minf(wake.length() * 0.45, 1.8))
		if cloud.life <= 0.0:
			clouds.remove_at(i)
			_recycle_cloud(cloud)
			continue
		if cloud.visual_only:
			continue
		for person in people:
			if person.position.distance_to(cloud.position) < 2.1 - 0.52*smoothstep(0.88,1.92,cloud.lift) and _street_visible(cloud.position, person.position):
				expose(person, cloud.position)

func _traffic_wake_at(point: Vector3, plume:Plume=null) -> Vector3:
	const REACH := 4.2
	var wake := Vector3.ZERO
	if current_car:
		var flow := -current_car.global_basis.z * float(current_car.get_meta("speed",0.0))
		var behind:=current_car.position-flow.normalized()*2.6
		var distance := point.distance_to(behind)
		if distance < REACH and _street_visible(current_car.position,point):
			wake += flow * (1.0-distance/REACH)*0.34
			if plume:plume.slipstream(point-behind,flow,1.-distance/REACH)
	for car in traffic:
		var velocity: Vector3 = car.get_meta("wake_velocity", Vector3.ZERO)
		if velocity.length_squared() < 0.25:
			continue
		var behind := car.position - velocity.normalized() * 1.5
		var distance := point.distance_to(behind)
		if distance < REACH and _street_visible(car.position, point):
			wake += velocity * (1.0 - distance / REACH) * 0.65
			if plume:plume.slipstream(point-behind,velocity,1.-distance/REACH)
	return wake.limit_length(5.0)

func _build_patrol_grid() -> void:
	_build_clearance_grid(patrol_grid, 1.05)
	_build_clearance_grid(wagon_route_grid, city.WAGON_HALF_WIDTH)
	_build_clearance_grid(pedestrian_route_grid, 0.42)
	# Share the full road grid before the first chase or route request.
	city.island.routes()

func _build_clearance_grid(grid: AStarGrid2D, clearance: float) -> void:
	grid.region = Rect2i(-51, -51, 103, 103)
	grid.cell_size = Vector2.ONE * GRID_CELL
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in range(-51, 52):
		for z in range(-51, 52):
			if not city.clear_at(Vector3(x * GRID_CELL, 0, z * GRID_CELL), clearance):
				grid.set_point_solid(Vector2i(x, z))

func _patrol_cell(point: Vector3, grid: AStarGrid2D = null) -> Vector2i:
	if grid == null: grid=patrol_grid
	var planar := Vector2(point.x,point.z)/grid.cell_size
	var near := Vector2i(planar.round()).clamp(grid.region.position,grid.region.end-Vector2i.ONE)
	var best := near
	var best_distance := INF
	var steps := 7 if grid == city.island.coast_grid else 2
	for x in range(-steps,steps+1):
		for z in range(-steps,steps+1):
			var cell := near+Vector2i(x,z)
			if not grid.region.has_point(cell) or grid.is_point_solid(cell): continue
			var distance := Vector2(cell).distance_squared_to(planar)
			if distance<best_distance:
				best=cell
				best_distance=distance
	return best

func crosses_island(a: Vector3, b: Vector3) -> bool:
	return maxf(maxf(absf(a.x),absf(a.z)),maxf(absf(b.x),absf(b.z)))>119.0

func update_police(delta:float)->void:
	pursuit.step(self,delta)

func _street_visible(origin: Vector3, destination: Vector3, spacing := 1.0) -> bool:
	if not city.prop_path_clear(origin, destination, 0.0, true):
		return false
	var samples := maxi(1, ceili(origin.distance_to(destination) / spacing))
	for i in range(1, samples):
		if not city.clear_at(origin.lerp(destination, float(i) / samples), 0.0):
			return false
	return true

func reset_jump() -> void:
	runner.reset()
	jump_time = 0.0
	jump_height = 0.0
	art.animate(player, 0.0)

func arrest() -> void:
	var cleared:=wallet.confiscate()
	reset_after_loss(false)
	if not cleared:message(wallet.error,4.)

func reset_after_loss(sank:bool,reason:="") -> void:
	wrecks.interrupt()
	pranks.clear()
	street_guide.cancel()
	boxing.reset()
	pursuit.reset(self)
	reset_jump()
	windows_open=false
	runner.reset()
	if backlot.job.active:
		backlot.job.recover()
		return
	if midway.fight.active:
		midway.fight.recover()
		return
	if campaign.alibi.active:
		campaign.alibi.recover(sank,reason)
		return
	if campaign.shifts.active:
		campaign.shifts.restore()
		return
	if campaign.race.active:
		campaign.race.recover(sank)
		return
	if lunch.active:
		lunch.restore(reason if not reason.is_empty() else "SUNK! We said soup of the day, not soup of the bay." if sank else "BUSTED! The police took the chili as evidence.")
		return
	if tax.active:
		tax.restore(reason if not reason.is_empty() else "SUNK! The tape got a little warped." if sank else "BUSTED! Back at the last checkpoint.")
		return
	if wedding.active:
		wedding.restore(reason if not reason.is_empty() else "SUNK!    Back at the checkpoint. Even the fish held their noses." if sank else "Caught!   Back at the last checkpoint.")
		return
	fragile_air.cancel(self, "" if sank else "DELIVERY CANCELLED — the crate is now evidence.")
	city.transit.reset()
	air_miles.fail(self, "RIDE CANCELLED — ferry service unavailable." if sank else "RIDE CANCELLED — the police are taking over your booking.")
	if current_car != null:
		_hide_headlights(current_car)
	if not sank:message("BUSTED   /   Offshore stash saved 75%   •   −200 points" if wallet.has_kit("tower") else "BUSTED   /   Cash confiscated   •   −200 points", 3.2)
	heat = 0.0
	combo = 0
	combo_time = 0
	if not sank:score = maxi(0, score - 200)
	current_car = null
	player.visible = true
	player.position = START
	rollovers.reset(police)
	police.position = POLICE_START
	police.visible = false
	arrest_timer = 0
	gas = maxf(gas, 30.0)
	if mission == 9:
		patrol_event = false
	if inspection_time > 0.0:
		inspection_time = 0.0
		_refresh_inspection_sockets()
		delivery_marker.hide()
	cabin = 0.0
	if mission == 2:
		_reset_cyan_car()
	if delivery_time > 0.0:
		delivery_time = 0.0
		delivery_marker.hide()

func _hot_box_active() -> bool:
	return current_car != null and passenger and cabin > 12.0 and absf(float(current_car.get_meta("speed", 0.0))) > 5.0

func _hot_box_multiplier() -> float:
	return 1.0 + cabin / 50.0

func update_hud() -> void:
	city.parking_exam.update_guidance(current_car)
	for id in range(64, 70):
		var sign: Label3D = people[id].get_meta("sample_sign")
		sign.visible = not wedding.active and mission == 5 and not downtown_sampled.has(id)
	if campaign.race.active:
		delivery_arrow.text=""
	elif (tax.active or wedding.active or lunch.active or campaign.copies.active or campaign.alibi.active) and destination_map.destination_name == destination_map.ACTIVE_MISSION:
		delivery_arrow.text = ""
		if destination_map.has_pin():
			destination_map.refresh_route(player.position)
	else:
		delivery_arrow.text = destination_map.guidance(player.position) if destination_map.has_pin() else ""
	_update_shop_parking_marker()
	var stage := "CROP DUSTER   Fart near 3 people  %d / 3" % mini(npc_ids.size(), 3)
	match -1 if wedding.active else mission:
		1:
			stage = "DUTCH OVEN   Get in your blue car by the start"
		2:
			if current_car != player_car:
				stage = "DUTCH OVEN   Get back in your blue car"
			elif not passenger:
				stage = "DUTCH OVEN   " + curb_pickup.prompt
				if curb_pickup.waiting():
					_show_objective_arrow("PICKUP")
			else:
				stage = "DUTCH OVEN   Fart in the car and drive  %.1f / 3 sec" % minf(hot_box_time, 3.0)
				if heat >= 0.4:stage += "   •   Lose the police"
		3, 4, 6, 8:
			var route: Dictionary = ROUTES[mission]
			stage = "%s   Refill at a Slider Palace to start" % route.name
			if delivery_time > 0.0:
				_show_objective_arrow("CHECKPOINT")
				stage = "%s   %d/%d   •   %.1f sec\nNEXT · %s · %s" % [route.name, delivery_index + 1, route.points.size(), delivery_time, DELIVERY_HANDOFFS[mission][delivery_index], city.intersection_name(delivery_marker.position)]
		5:
			stage = "AIR SAMPLES   Fart near the marked people   %d / 3" % downtown_tags
			delivery_marker.position = _nearest_downtown_sample()
			_show_objective_arrow("AIR SAMPLE")
		7:
			stage = "PARK SURVEY   Visit the gardens on foot   %d / 3" % survey_index
			_show_objective_arrow(SURVEY_SITES[survey_index])
		9:
			stage = "GARAGE HANDOFF   " + _handoff_instruction()
			_show_objective_arrow("GARAGE")
		10:
			stage = street_guide.caption(self)
			if campaign.shifts.active:stage=campaign.shifts.caption()
			if campaign.nearby and campaign.gps!="" and not pursuit.active:
				stage="[%s]   Start   /   %s     •     %s Phone"%["R3" if using_pad else "Enter",campaign.Book.title(campaign.gps),campaign.phone_key()]
			if coastal_drive and current_car and not destination_map.has_pin() and street_guide.held <= 0.18 and not pursuit.active:
				stage=coast_clock.caption(self)
			elif coastal_drive and not current_car and not destination_map.has_pin():
				stage+="\nIsland Drive    •    Get in a car to continue"
			if replay_delivery >= 0:
				var replay: Dictionary = ROUTES[replay_delivery]
				stage = "%s   Refill at a Slider Palace to start" % replay.name
				if delivery_time > 0.0:
					stage = "%s   %d/%d   •   %.1f sec" % [replay.name, delivery_index + 1, replay.points.size(), delivery_time]
					stage += "\nNEXT · " + DELIVERY_HANDOFFS[replay_delivery][delivery_index]
					stage += "\nCARGO INTACT · +500 AT FINISH" if replay_crates_intact else "\nCARGO DAMAGED · BONUS LOST"
					if replay_weather_changed:
						stage += "\nWEATHER CHANGED · RECORD PAUSED"
					elif not replay_splits.is_empty():
						stage += "\nLAST " + _replay_split_text(replay_delivery, delivery_index - 1, replay_splits[-1])
					if replay_cargo != null and replay_cargo.get_parent() != current_car:
						stage += " · RETURN TO CARGO CAR"
					_show_objective_arrow("CARGO CAR" if replay_cargo != null and replay_cargo.get_parent() != current_car else "CHECKPOINT")
			if inspection_best > 0.0 and replay_delivery < 0:
				stage += "   BEST %.1fs" % inspection_best
			if inspection_time > 0.0:
				stage = "AIR INSPECTION   Sample %d / 4   •   %.1f sec   •   F on foot" % [inspection_index + 1, inspection_time]
				_show_objective_arrow("AIR SAMPLE")
	if city.breeze_market.delivery_state == 1 and destination_map.destination_name == city.breeze_market.DELIVERY_NAME:
		stage += "\nBOTTLED BREEZE · Deliver on foot to North End Laundrette [G]"
	if destination_map.destination_name == POSTCARD_DELIVERY and postcard_state < 2:
		var postal_stop := "Pick up at North Edge Post" if postcard_state == 0 else "Deliver on foot to Last Stop Umbrellas"
		stage += "\nEVENTUALLY EXPRESS · %s [G]" % postal_stop
	if destination_map.destination_name == WIND_APPEAL and wind_appeal_stage < 3:
		stage += "\nWIND APPEAL · %s [G]" % wind_appeal_objective()
	if destination_map.destination_name == SEED_ERRAND and seed_errand_stage < 2:
		stage += "\nPENDING GERMINATION · %s [G]" % seed_errand_objective()
	if destination_map.destination_name == destination_map.FOUNTAIN_ORDINANCES:
		stage += "\nFOUNTAIN ORDINANCES · %d/%d read · Read on foot [G]" % [read_fountain_ordinances.size(), city.fountain_notices.size()]
	if destination_map.destination_name == city.QUIET_PARK_NAME and quiet_test_remaining <= 0.0:
		if current_car != null:
			stage += "\nQUIET PARK · Park outside, then continue on foot"
		elif quiet_test_passed:
			stage += "\nQUIET PARK · Read the muffler dedication [G]"
		else:
			stage += "\nQUIET PARK · Take the Quiet Test at the park sign [G]"
	if destination_map.destination_name == destination_map.FIELD_GUIDE:
		var plant_entry: String = city.garden_plant_labels.get(destination_map.destination, "")
		if not plant_entry.is_empty():
			stage += "\nFIELD GUIDE · %d/%d · %s [G]" % [field_guide.size(), city.garden_plant_labels.size(), plant_entry.get_slice("\n", 0).capitalize()]
	var model := ""
	var velocity := 0.0
	var fare := ""
	if current_car != null:
		var handling: Dictionary = current_car.get_meta("handling", SEDAN)
		model = "Fart Cart" if current_car==lunch.cart else handling.name
		velocity = float(current_car.get_meta("speed", 0.0))
		if current_car == air_miles.fare_car:
			fare = air_miles.dashboard_status()
	game_interface.update_dashboard(city.district_name(player.position), city.intersection_name(player.position), model, velocity, fare)
	game_interface.update_stats(score, maxi(best_score, score), maxi(1, combo), gas, heat, cabin)
	game_interface.update_hot_box(not wedding.active and _hot_box_active(), _hot_box_multiplier())
	hud.visible = not wedding.active and not tax.active and not lunch.active
	if campaign.race.active:
		hud.hide()
		delivery_arrow.text=""
	if backlot.job.active:
		hud.hide()
		delivery_arrow.text=""
		backlot.job.guide()
	if midway.fight.active:
		hud.hide()
		delivery_arrow.text=""
		midway.fight.guide()
	if campaign.alibi.active:
		hud.hide()
		campaign.alibi.guide()
	if campaign.copies.active:
		hud.hide()
		campaign.copies.guide()
	if campaign.live and campaign.alert.guide():
		hud.hide()
		delivery_arrow.text=""
	if lunch.active:lunch.guide()
	if tax.active:tax.guide()
	game_interface.set_mode(wedding.active, current_car != null, passenger, heat)
	if campaign.race.active:campaign.race.board.refresh()
	hud.text = stage + ("\nTOKENS  %d / %d" % [collected, TOKENS.size()] if collected or mission < 10 else "")
	if boxing.card.visible:
		boxing.card.position.y = maxf(84., hud.position.y + hud.size.y + 8.) if hud.visible else (111. if midway.fight.active else 84.)
	if banner.visible:
		var notice_width := minf(notice_measure,588. if boxing.card.visible else 700. if pursuit.card.visible else 788.)
		if banner.custom_minimum_size.x != notice_width:
			banner.custom_minimum_size.x = notice_width
			banner.position.x = (1280. - notice_width) * .5
			banner.reset_size()
	_save_record()
	if wedding.ui:
		wedding.ui.call_card_visible(not showing_help and not destination_map.visible)

func _toggle_pause() -> void:
	if tootorial:
		tootorial.toggle_pause()
		return
	paused = not paused
	if metro.ride.active:metro.ride.layer.visible=not paused
	if midway.trip.active:midway.trip.layer.visible=not paused
	if campaign.odd_jobs.active:campaign.odd_jobs.pause(paused)
	if campaign.tank.active:campaign.tank.pause(paused)
	if campaign.finale.active:campaign.finale.pause(paused)
	if paused and campaign.bonus.version:campaign.bonus.halt()
	if club.active:
		club.show.process_mode=Node.PROCESS_MODE_DISABLED if paused else Node.PROCESS_MODE_INHERIT
	if immersion.active:game_interface.gameplay.visible=paused
	game_interface.show_pause(paused)

var notice_measure:=788.

func message(words: String, duration: float = 2.0) -> void:
	message_time = duration
	# Fit a short toast once, avoiding a full-width banner for a two-word cue.
	var font:=banner.get_theme_font("font")
	notice_measure=180.
	for row in words.split("\n"):
		notice_measure=maxf(notice_measure,ceilf(font.get_string_size(row,HORIZONTAL_ALIGNMENT_LEFT,-1.,19).x)+56.)
	notice_measure=minf(788.,notice_measure)
	banner.custom_minimum_size.x=notice_measure
	banner.position.x=(1280.-notice_measure)*.5
	banner.modulate.a=1.
	banner.text = words
	banner.reset_size()
	banner.show()
	banner.add_theme_color_override("font_color", CREAM)

func radio_message(words: String, duration: float = 4.3) -> void:
	game_interface.show_radio(words, duration)


func _reset_cyan_car() -> void:
	rollovers.reset(cars[0])
	_hide_headlights(cars[0])
	if current_car == cars[0]:
		current_car = null
		player.visible = true
		player.position = START
	cars[0].position = Vector3(2.55, 0, 5)
	cars[0].rotation = Vector3.ZERO
	cars[0].set_meta("speed", 0.0)
	curb_pickup.cancel(self)
	cars[0].set_meta("occupied", false)
	passenger = false
	hot_box_time = 0.0
	cabin = 0.0
	mission = 1

func _build_refund_office_sign() -> void:
	var signpost := Node3D.new()
	signpost.name = "RefundOfficeSign"
	var stop: Vector3 = ROUTES[RETURN_ROUTE].points[-1]
	signpost.position = stop + REFUND_SIGN_OFFSET
	city.add_child(signpost)
	var green := Color("365d51")
	var paint := city._street_enamel(green)
	var footing := Color("7a8075")
	city.block(signpost, Vector3.UP * 0.042, Vector3(0.20, 0.084, 0.20), footing).material_override = city.masonry_material(footing, true)
	city.block(signpost, Vector3(0, 0.57, 0), Vector3(0.09, 1.14, 0.09), green).material_override = paint
	city.block(signpost, Vector3(0, 1.28, 0), Vector3(0.82, 0.30, 0.08), green).material_override = paint
	city.obstacle(signpost, Vector3.ZERO, Vector2(0.82, 0.17))
	city.obstacle(signpost, Vector3.ZERO, Vector2(0.20, 0.20))
	var lamp_color := Color("46534c")
	var lamp_finish := city._street_enamel(lamp_color)
	var docket_finish := city._street_enamel(Color("535750"), 1.3, 0.58)
	var slot_finish := city._street_enamel(Color("202824"), 0.4, 0.20)
	for side: float in [-1.0, 1.0]:
		var label := city._sign(signpost, "REFUND OFFICE\nPOLICY [G]" if side > 0.0 else "REFUND OFFICE\nALLOW 3–5 BREEZES", Vector3(0, 1.28, side * 0.047), 27, CREAM)
		label.rotation.y = PI if side < 0.0 else 0.0
		label.pixel_size = 0.0024
		label.outline_size = 1
		city.block(signpost, Vector3(0, 1.452, side * 0.067), Vector3(0.34, 0.043, 0.13), lamp_color).material_override = lamp_finish
		var lamp := SpotLight3D.new()
		lamp.position = Vector3(0, 1.425, side * 0.18)
		lamp.light_color = Color("ffe1ab")
		lamp.light_energy = 0.36
		lamp.spot_range = 0.68
		lamp.spot_angle = 58.0
		signpost.add_child(lamp)
		lamp.look_at(label.global_position)
		lamp.visible = city.night
		city.time_changed.connect(lamp.set_visible)
		city.block(signpost, Vector3(0, 1.015, side * 0.050), Vector3(0.33, 0.17, 0.055), lamp_color).material_override = docket_finish
		city.block(signpost, Vector3(0, 1.047, side * 0.079), Vector3(0.25, 0.021, 0.007), green).material_override = slot_finish
		var docket := city._sign(signpost, "AIR RECEIPTS", Vector3(0, 0.995, side * 0.081), 20, CREAM)
		docket.rotation.y = PI if side < 0.0 else 0.0
		docket.pixel_size = 0.0013
		docket.outline_size = 0

func _build_public_clothesline() -> void:
	var landmark := Node3D.new()
	landmark.name = "PublicClothesline"
	var stop: Vector3 = ROUTES[LAUNDRY_ROUTE].points[-1]
	landmark.position = stop + CLOTHESLINE_OFFSET
	landmark.rotation.y = PI / 2.0
	city.add_child(landmark)
	var green := Color("345653")
	var iron := city._street_enamel(green, 0.68, 0.56)
	var hemp := Color("ab9774")
	var rope := city._canvas(hemp)
	for side: float in [-1.0, 1.0]:
		var post_at := Vector3.RIGHT * side * 1.04
		city.block(landmark, post_at + Vector3.UP * 0.055, Vector3(0.24, 0.11, 0.24), green).material_override = city.masonry_material(Color("777e70"), true)
		city.block(landmark, post_at + Vector3.UP * 1.0, Vector3(0.075, 2.0, 0.075), green).material_override = iron
	city.obstacle(landmark, Vector3.ZERO, Vector2(2.32, 0.24))
	city.register_camera_prop(landmark, Vector3.UP * 2.07, Vector3(1.82, 0.34, 0.38))
	city.block(landmark, Vector3.UP * 1.69, Vector3(2.08, 0.016, 0.016), hemp).material_override = rope
	var fabrics := [Color("d4ba77"), Color("c78172"), Color("8da89b")]
	for i in fabrics.size():
		var swatch_at := Vector3((i - 1) * 0.55, 1.44, 0)
		var hanger := Node3D.new()
		hanger.position = swatch_at + Vector3.UP * 0.25
		landmark.add_child(hanger)
		clothesline_swatches.append(hanger)
		var cloth := city.block(hanger, Vector3.DOWN * 0.25, Vector3(0.42, 0.50, 0.019), fabrics[i])
		cloth.material_override = city._canvas(fabrics[i])
		for edge: float in [-1.0, 1.0]:
			city.block(landmark, swatch_at + Vector3(edge * 0.14, 0.249, 0), Vector3(0.04, 0.074, 0.043), hemp).material_override = rope
	city.block(landmark, Vector3.UP * 2.04, Vector3(1.82, 0.28, 0.065), green).material_override = iron
	for side: float in [-1.0, 1.0]:
		var subtitle := "READ NOTICE [G]" if side < 0.0 else "WIND PERMIT PENDING"
		var title := city._sign(landmark, "PUBLIC CLOTHESLINE\n" + subtitle, Vector3(0, 2.04, side * 0.045), 42, CREAM)
		title.rotation.y = PI if side < 0.0 else 0.0
		title.pixel_size = 0.003
		title.outline_size = 2
		if side > 0.0:
			clothesline_road_sign = title
		var hood := city.block(landmark, Vector3(0, 2.19, side * 0.105), Vector3(0.52, 0.066, 0.17), green)
		hood.material_override = iron
		var lens := city.block(landmark, Vector3(0, 2.153, side * 0.145), Vector3(0.42, 0.012, 0.072), CREAM, false, true)
		var lamp := SpotLight3D.new()
		lamp.position = Vector3(0, 2.14, side * 0.185)
		lamp.light_color = Color("ffe4bc")
		lamp.light_energy = 0.95
		lamp.spot_range = 1.36
		lamp.spot_angle = 66.0
		landmark.add_child(lamp)
		lamp.look_at(landmark.to_global(Vector3(0, 1.79, side * 0.025)))
		lamp.visible = city.night
		lens.visible = city.night
		city.time_changed.connect(lamp.set_visible)
		city.time_changed.connect(lens.set_visible)

func _announce_clothesline_handoff() -> void:
	if clothesline_finish_flash != null and clothesline_finish_flash.is_valid():
		clothesline_finish_flash.kill()
	var status := "LAUNDRY CLEARED TO AIR" if replay_crates_intact else "CHECK FOR STRAY SOCKS"
	clothesline_road_sign.text = "PUBLIC CLOTHESLINE\n" + status
	clothesline_road_sign.modulate = Color("c5e3ad") if replay_crates_intact else Color("ffd185")
	clothesline_finish_flash = clothesline_road_sign.create_tween()
	clothesline_finish_flash.tween_interval(8.0)
	clothesline_finish_flash.tween_callback(func() -> void:
		clothesline_road_sign.text = "PUBLIC CLOTHESLINE\nWIND PERMIT PENDING"
		clothesline_road_sign.modulate = CREAM
	)

func _pose_clothesline(breeze: Vector3, seconds: float) -> void:
	for i in clothesline_swatches.size():
		var hanger := clothesline_swatches[i]
		var crosswind := clampf(breeze.dot(hanger.get_parent_node_3d().global_basis.z), -1.2, 1.2)
		var flutter := sin(seconds * (3.0 + i * 0.45) + i * 1.7) * absf(crosswind) * 0.13
		hanger.rotation.x = (-crosswind * 0.39 + flutter) * (0.58 if city.wet else 1.0)

func _build_spin_doctor() -> void:
	var display := Node3D.new()
	display.name = "SpinDoctor"
	var stop: Vector3 = ROUTES[LAUNDRY_ROUTE].points[1]
	display.position = stop + Vector3(5.45, 0.14, 6.45)
	display.rotation.y = -PI / 2.0
	city.add_child(display)
	var cream := Color("b8ad94")
	var enamel := city._street_enamel(cream, 0.78, 0.46)
	var blue := Color("305865")
	var trim := city._street_enamel(blue, 0.51, 0.51)
	city.block(display, Vector3.UP * 0.59, Vector3(0.84, 1.18, 0.63), cream).material_override = enamel
	city.obstacle(display, Vector3.ZERO, Vector2(0.90, 0.72))
	city.register_camera_prop(display, Vector3(0, 0.59, 0.036), Vector3(0.84, 1.18, 0.702))
	city.block(display, Vector3(0, 1.02, 0.322), Vector3(0.81, 0.20, 0.035), blue).material_override = trim
	var label := city._sign(display, "SPIN DOCTOR", Vector3(0, 1.02, 0.345), 32, CREAM)
	label.pixel_size = 0.0028
	label.outline_size = 1
	var door := CylinderMesh.new()
	door.top_radius = 0.27
	door.bottom_radius = 0.27
	door.height = 0.045
	var bezel := MeshInstance3D.new()
	bezel.mesh = door
	bezel.position = Vector3(0, 0.61, 0.33)
	bezel.rotation.x = PI / 2.0
	bezel.material_override = trim
	display.add_child(bezel)
	var glass := MeshInstance3D.new()
	glass.mesh = door
	glass.scale = Vector3(0.78, 0.35, 0.78)
	glass.position.y = 0.024
	glass.material_override = city._street_enamel(Color("1f353d"), 0.16, 0.34)
	bezel.add_child(glass)
	var drum := Node3D.new()
	drum.name = "SpinDoctorDrum"
	drum.position = Vector3(0, 0.61, 0.371)
	display.add_child(drum)
	var drum_trim := city._street_enamel(Color("778f91"), 0.35, 0.65)
	for index in 6:
		var angle := index * TAU / 6.0
		var rib := city.block(drum, Vector3(cos(angle), sin(angle), 0) * 0.153, Vector3(0.063, 0.018, 0.009), blue, false)
		rib.rotation.z = angle
		rib.material_override = drum_trim
	var yarn := Color("d8a678")
	var sock_finish := city._canvas(yarn)
	city.block(drum, Vector3(0.018, 0.035, 0.012), Vector3(0.075, 0.12, 0.013), yarn, false).material_override = sock_finish
	city.block(drum, Vector3(-0.022, -0.025, 0.012), Vector3(0.15, 0.062, 0.013), yarn, false).material_override = sock_finish
	spin_doctor_cycle = drum.create_tween().set_loops()
	spin_doctor_cycle.tween_property(drum, "rotation:z", -TAU, 3.2).from(0.0)
	var panel := Color("213638")
	city.block(display, Vector3(0, 0.19, 0.324), Vector3(0.66, 0.112, 0.025), panel).material_override = city._street_enamel(panel, 0.25)
	spin_doctor_readout = city._sign(display, "TUMBLE-INS PREFERRED", Vector3(0, 0.19, 0.345), 32, CREAM)
	spin_doctor_readout.pixel_size = 0.0016
	spin_doctor_readout.outline_size = 1

func _run_spin_doctor_exam() -> void:
	if spin_doctor_exam != null and spin_doctor_exam.is_valid():
		spin_doctor_exam.kill()
	spin_doctor_cycle.set_speed_scale(3.0)
	spin_doctor_readout.text = "CHECKING FOR A MATCH…"
	spin_doctor_readout.modulate = Color("cddfeb")
	var diagnosis := "CHRONIC SINGLE SOCK" if replay_crates_intact else "PATIENT LEFT THE DRUM"
	spin_doctor_exam = spin_doctor_readout.create_tween()
	spin_doctor_exam.tween_interval(1.5)
	spin_doctor_exam.tween_callback(func() -> void:
		spin_doctor_cycle.set_speed_scale(1.0)
		spin_doctor_readout.text = diagnosis
		spin_doctor_readout.modulate = Color("c5e3ad") if diagnosis == "CHRONIC SINGLE SOCK" else Color("ffd185")
	)
	spin_doctor_exam.tween_interval(5.5)
	spin_doctor_exam.tween_callback(func() -> void:
		spin_doctor_readout.text = "TUMBLE-INS PREFERRED"
		spin_doctor_readout.modulate = CREAM
	)

func _build_lint_station() -> void:
	var station := Node3D.new()
	station.name = "LintWeighStation"
	var stop: Vector3 = ROUTES[LAUNDRY_ROUTE].points[2]
	station.position = stop + Vector3(5.53, 0.14, 7.4)
	station.rotation.y = -PI / 2.0
	city.add_child(station)
	var green := Color("496563")
	var enamel := city._street_enamel(green, 0.72, 0.53)
	var steel := Color("969488")
	var tray := city._street_enamel(steel, 0.44, 0.72)
	var platform := Vector3(0, 0.11, 0.24)
	city.block(station, platform, Vector3(0.72, 0.16, 0.54), green).material_override = enamel
	city.obstacle(station, platform, Vector2(0.72, 0.54))
	city.block(station, platform + Vector3.UP * 0.09, Vector3(0.67, 0.035, 0.48), steel).material_override = tray
	for grip in 5:
		city.block(station, platform + Vector3((grip - 2) * 0.12, 0.111, 0), Vector3(0.023, 0.012, 0.43), green).material_override = enamel
	city.block(station, Vector3(0, 0.042, -0.07), Vector3(0.31, 0.084, 0.26), steel).material_override = tray
	for side: float in [-1.0, 1.0]:
		city.block(station, Vector3(side * 0.102, 0.093, -0.07), Vector3(0.035, 0.019, 0.036), green).material_override = enamel
	city.block(station, Vector3.UP * 0.60, Vector3(0.095, 1.16, 0.11), steel).material_override = tray
	city.block(station, Vector3.UP * 1.18, Vector3(0.86, 0.34, 0.14), green).material_override = enamel
	city.obstacle(station, Vector3.ZERO, Vector2(0.86, 0.15))
	city.register_camera_prop(station, Vector3.UP * 1.18, Vector3(0.86, 0.34, 0.18))
	city.obstacle(station, Vector3(0, 0, -0.07), Vector2(0.31, 0.26))
	var sign := city._sign(station, "LINT WEIGH STATION", Vector3(0, 1.262, 0.077), 34, CREAM)
	sign.pixel_size = 0.0021
	sign.outline_size = 1
	var screen_at := Vector3(0, 1.126, 0.078)
	city.block(station, screen_at, Vector3(0.68, 0.107, 0.016), Color("253c37")).material_override = city._street_enamel(Color("253c37"), 0.25)
	lint_readout = city._sign(station, "0.00 kg  ·  READY", screen_at + Vector3.BACK * 0.011, 28, Color("c5e3ad"))
	lint_readout.pixel_size = 0.0018
	lint_readout.outline_size = 0

func _weigh_lint() -> void:
	if lint_readout_reset != null and lint_readout_reset.is_valid():
		lint_readout_reset.kill()
	lint_readout.text = "0.01 kg · EMOTIONALLY HEAVY" if replay_crates_intact else "0.00 kg · LINT ESCAPED"
	lint_readout_reset = lint_readout.create_tween()
	lint_readout_reset.tween_interval(7.0)
	lint_readout_reset.tween_callback(func() -> void: lint_readout.text = "0.00 kg  ·  READY")

func _build_sock_intake() -> void:
	var intake := Node3D.new()
	intake.name = "StraySockIntake"
	var stop: Vector3 = ROUTES[LAUNDRY_ROUTE].points[0]
	intake.position = stop + Vector3(5.51, 0.14, 7.05)
	intake.rotation.y = -PI / 2.0
	city.add_child(intake)
	var burgundy := Color("754858")
	var enamel := city._street_enamel(burgundy, 0.66, 0.48)
	var steel := Color("99917c")
	var trim := city._street_enamel(steel, 0.52, 0.64)
	var footing := Color("787c70")
	city.block(intake, Vector3.UP * 0.055, Vector3(0.87, 0.11, 0.61), footing).material_override = city.masonry_material(footing, true)
	city.block(intake, Vector3.UP * 0.64, Vector3(0.77, 1.09, 0.52), burgundy).material_override = enamel
	city.block(intake, Vector3.UP * 1.19, Vector3(0.84, 0.095, 0.59), burgundy).material_override = enamel
	city.obstacle(intake, Vector3.ZERO, Vector2(0.87, 0.61))
	city.register_camera_prop(intake, Vector3.UP * 0.67, Vector3(0.84, 1.14, 0.63))
	city.block(intake, Vector3(0, 0.81, 0.274), Vector3(0.56, 0.12, 0.036), steel).material_override = trim
	var shade := Color("242528")
	city.block(intake, Vector3(0, 0.822, 0.295), Vector3(0.47, 0.047, 0.012), shade).material_override = city._street_enamel(shade, 0.2)
	city.block(intake, Vector3(0, 0.77, 0.303), Vector3(0.56, 0.023, 0.065), steel).material_override = trim
	var title := city._sign(intake, "STRAY SOCK INTAKE", Vector3(0, 1.01, 0.268), 34, CREAM)
	title.pixel_size = 0.002
	title.outline_size = 1
	var rules := city._sign(intake, "SINGLES ONLY\nPAIRS MUST APPLY SEPARATELY", Vector3(0, 0.54, 0.268), 24, CREAM)
	rules.pixel_size = 0.0017
	rules.outline_size = 1
	var status_at := Vector3(0, 0.34, 0.27)
	city.block(intake, status_at, Vector3(0.58, 0.085, 0.018), shade).material_override = city._street_enamel(shade, 0.2)
	sock_intake_status = city._sign(intake, "READY FOR SOCKS", status_at + Vector3.BACK * 0.013, 25, CREAM)
	sock_intake_status.pixel_size = 0.0018
	sock_intake_status.outline_size = 0
	for side: float in [-1.0, 1.0]:
		city.block(intake, Vector3(side * 0.31, 0.25, 0.266), Vector3(0.04, 0.06, 0.019), steel).material_override = trim

func _accept_stray_socks() -> void:
	if sock_intake_reset != null and sock_intake_reset.is_valid():
		sock_intake_reset.kill()
	sock_intake_status.text = "SOCKS IN CUSTODY" if replay_crates_intact else "ONE SOCK AT LARGE"
	sock_intake_status.modulate = Color("c5e3ad") if replay_crates_intact else Color("ffd185")
	sock_intake_reset = sock_intake_status.create_tween()
	sock_intake_reset.tween_interval(7.0)
	sock_intake_reset.tween_callback(func() -> void:
		sock_intake_status.text = "READY FOR SOCKS"
		sock_intake_status.modulate = CREAM
	)

func _build_rain_gauge_depot() -> void:
	var depot := Node3D.new()
	depot.name = "RainGaugeDepot"
	var stop: Vector3 = ROUTES[FORECAST_ROUTE].points[0]
	depot.position = stop + Vector3(5.5, 0.14, 7.15)
	depot.rotation.y = -PI / 2.0
	city.add_child(depot)
	var blue := Color("355b6b")
	var steel := Color("a3a89c")
	var enamel := city._street_enamel(blue, 0.63, 0.48)
	var hardware := city._street_enamel(steel, 0.32, 0.65)
	var footing := Color("7e8374")
	city.block(depot, Vector3.UP * 0.06, Vector3(1.14, 0.12, 0.49), footing).material_override = city.masonry_material(footing, true)
	city.block(depot, Vector3.UP * 0.67, Vector3(0.98, 1.15, 0.36), blue).material_override = enamel
	city.obstacle(depot, Vector3.ZERO, Vector2(1.18, 0.55))
	city.register_camera_prop(depot, Vector3.UP * 0.67, Vector3(0.98, 1.15, 0.45))
	var levels: Array[MeshInstance3D] = []
	var water := Color("69b4cd")
	var water_finish := city._street_enamel(water, 0.0, 0.12)
	for gauge_index in 3:
		var x := (gauge_index - 1) * 0.27
		city.block(depot, Vector3(x, 0.69, 0.191), Vector3(0.115, 0.52, 0.022), steel).material_override = hardware
		var tube := Color("3c656e")
		city.block(depot, Vector3(x, 0.70, 0.208), Vector3(0.076, 0.44, 0.019), tube).material_override = city._street_enamel(tube, 0.12, 0.12)
		var level := city.block(depot, Vector3(x, 0.49, 0.219), Vector3(0.067, 0.018, 0.005), water, false)
		level.material_override = water_finish
		levels.append(level)
		for tick in 5:
			city.block(depot, Vector3(x + 0.018, 0.53 + tick * 0.082, 0.221), Vector3(0.034, 0.009, 0.008), steel, false).material_override = hardware
		var funnel := CylinderMesh.new()
		funnel.top_radius = 0.073
		funnel.bottom_radius = 0.042
		funnel.height = 0.075
		var rim := MeshInstance3D.new()
		rim.mesh = funnel
		rim.position = Vector3(x, 0.977, 0.16)
		rim.material_override = hardware
		depot.add_child(rim)
	var title := city._sign(depot, "RAIN GAUGE DEPOT", Vector3(0, 1.12, 0.192), 34, CREAM)
	title.pixel_size = 0.0025
	title.outline_size = 1
	rain_depot_notice = city._sign(depot, "", Vector3(0, 0.31, 0.191), 26, CREAM)
	rain_depot_notice.pixel_size = 0.00155
	rain_depot_notice.outline_size = 1
	var update_gauges := func() -> void:
		for index in levels.size():
			var height := 0.24 + index * 0.055 if city.wet else 0.018
			levels[index].scale.y = height
			levels[index].position.y = 0.48 + height * 0.5
		_refresh_rain_depot_notice()
	update_gauges.call()
	city.rain_changed.connect(update_gauges)

func _refresh_rain_depot_notice() -> void:
	if rain_depot_reset != null and rain_depot_reset.is_running():
		return
	rain_depot_notice.text = "DRIZZLE PAPERWORK IN PROGRESS" if city.wet else "DRIZZLE ACCEPTED BY APPOINTMENT"
	rain_depot_notice.modulate = CREAM

func _log_gauge_delivery() -> void:
	if rain_depot_reset != null and rain_depot_reset.is_valid():
		rain_depot_reset.kill()
	rain_depot_notice.text = "GAUGES SIGNED IN" if replay_crates_intact else "GAUGES ARRIVED PRE-SPLASHED"
	rain_depot_notice.modulate = Color("c5e3ad") if replay_crates_intact else Color("ffd185")
	rain_depot_reset = rain_depot_notice.create_tween()
	rain_depot_reset.tween_interval(6.0)
	rain_depot_reset.tween_callback(func() -> void:
		rain_depot_reset = null
		_refresh_rain_depot_notice()
	)

func _build_fog_archive() -> void:
	var archive := Node3D.new()
	archive.name = "FogArchive"
	var stop: Vector3 = ROUTES[FORECAST_ROUTE].points[1]
	archive.position = stop + Vector3(5.48, 0.14, 8.85)
	archive.rotation.y = -PI / 2.0
	city.add_child(archive)
	var slate := Color("4a5c64")
	var steel := Color("a8a597")
	var cabinet := city._street_enamel(slate, 0.72, 0.49)
	var hardware := city._street_enamel(steel, 0.41, 0.68)
	city.block(archive, Vector3.UP * 0.68, Vector3(1.03, 1.36, 0.49), slate).material_override = cabinet
	city.obstacle(archive, Vector3.ZERO, Vector2(1.08, 0.62))
	city.register_camera_prop(archive, Vector3.UP * 0.68, Vector3(1.03, 1.36, 0.57))
	var files := ["TODAY / PENDING", "YESTERDAY / MISSING", "THURSDAY / LOW VISIBILITY"]
	for row in files.size():
		var y := 0.28 + row * 0.29
		city.block(archive, Vector3(0, y, 0.248), Vector3(0.91, 0.25, 0.026), slate).material_override = cabinet
		city.block(archive, Vector3(-0.29, y, 0.273), Vector3(0.15, 0.034, 0.039), steel).material_override = hardware
		city.block(archive, Vector3(0.12, y, 0.267), Vector3(0.53, 0.093, 0.01), CREAM, false).material_override = city.newsprint
		var label := city._sign(archive, files[row], Vector3(0.12, y, 0.276), 24, Color("26343a"))
		label.pixel_size = 0.00145
		label.outline_size = 0
		if row == 0:
			fog_archive_label = label
	_refresh_fog_archive()
	city.rain_changed.connect(_refresh_fog_archive)
	var title := city._sign(archive, "FOG ARCHIVE\nFILES MAY BE HARD TO FIND", Vector3(0, 1.19, 0.253), 30, CREAM)
	title.pixel_size = 0.00195
	title.outline_size = 1

func _refresh_fog_archive() -> void:
	if fog_archive_reset != null and fog_archive_reset.is_running():
		return
	fog_archive_label.text = "TODAY / FILED DAMP" if city.wet else "TODAY / PENDING"
	fog_archive_label.modulate = Color("326373") if city.wet else Color("26343a")

func _file_fog_delivery() -> void:
	if fog_archive_reset != null and fog_archive_reset.is_valid():
		fog_archive_reset.kill()
	fog_archive_label.text = "FOG / FILED IN FULL" if replay_crates_intact else "FOG / LEFT NO TRACE"
	fog_archive_label.modulate = Color("294f41") if replay_crates_intact else Color("753d28")
	fog_archive_reset = fog_archive_label.create_tween()
	fog_archive_reset.tween_interval(6.0)
	fog_archive_reset.tween_callback(func() -> void:
		fog_archive_reset = null
		_refresh_fog_archive()
	)

func _build_umbrella_bay() -> void:
	var bay := Node3D.new()
	bay.name = "UmbrellaTestBay"
	var stop: Vector3 = ROUTES[FORECAST_ROUTE].points[2]
	bay.position = stop + Vector3(5.65, 0.14, 8.4)
	bay.rotation.y = -PI / 2.0
	city.add_child(bay)
	var blue := Color("345660")
	var metal := city._street_enamel(blue, 0.66, 0.52)
	var footing := Color("81877a")
	city.block(bay, Vector3.UP * 0.075, Vector3(0.86, 0.15, 0.74), footing).material_override = city.masonry_material(footing, true)
	var fixture := city.street_objects.register(bay,&"canopy",&"fabric",26.0,0.68,Vector3(1.12,1.98,1.12))
	city.obstacle(bay, Vector3.ZERO, Vector2(0.86, 0.74),fixture)
	city.register_camera_prop(bay, Vector3.UP * 1.73, Vector3(1.12, 0.38, 1.12),fixture)
	city.block(bay, Vector3.UP * 0.85, Vector3(0.075, 1.6, 0.075), blue).material_override = metal
	var canopy := CylinderMesh.new()
	canopy.top_radius = 0.055
	canopy.bottom_radius = 0.56
	canopy.height = 0.29
	canopy.radial_segments = 8
	canopy.rings = 0
	var fabric := MeshInstance3D.new()
	umbrella_pivot = Node3D.new()
	umbrella_pivot.name = "CanopyPivot"
	umbrella_pivot.position.y = 1.62
	bay.add_child(umbrella_pivot)
	fabric.mesh = canopy
	fabric.position.y = 0.11
	fabric.material_override = city._canvas(Color("ac674e"))
	umbrella_pivot.add_child(fabric)
	var seam_color := Color("d09669")
	var seam_finish := city._canvas(seam_color)
	for panel in 8:
		var angle := panel * TAU / 8.0
		var radial := Vector3(cos(angle), 0, sin(angle))
		var crown := radial * 0.055 + Vector3.UP * 0.266
		var hem := radial * 0.558 - Vector3.UP * 0.026
		var seam := city.block(umbrella_pivot, (crown + hem) * 0.5, Vector3(0.012, 0.012, crown.distance_to(hem)), seam_color, false)
		seam.look_at(umbrella_pivot.to_global(hem))
		seam.material_override = seam_finish
	city.block(umbrella_pivot, Vector3.UP * 0.291, Vector3(0.065, 0.072, 0.065), blue).material_override = metal
	city.block(bay, Vector3(0, 1.08, 0.065), Vector3(0.75, 0.32, 0.09), blue).material_override = metal
	umbrella_readout = city._sign(bay, "UMBRELLA TEST BAY\nGUSTS ARE BILLABLE", Vector3(0, 1.08, 0.118), 29, CREAM)
	umbrella_readout.pixel_size = 0.0022
	umbrella_readout.outline_size = 1

func _pose_test_umbrella(breeze: Vector3, seconds: float) -> void:
	var local_wind := umbrella_pivot.get_parent_node_3d().global_basis.inverse() * breeze
	local_wind.x += umbrella_test_gust * sin(seconds * 12.0)
	var lean := Vector2(local_wind.x, local_wind.z).limit_length(1.2)
	var gust := 0.16 + sin(seconds * 4.6) * 0.037
	umbrella_pivot.rotation = Vector3(lean.y * gust, 0.0, -lean.x * gust)

func _run_umbrella_test() -> void:
	if umbrella_test != null and umbrella_test.is_valid():
		umbrella_test.kill()
	umbrella_test_gust = 1.1
	umbrella_readout.text = "UMBRELLA TEST BAY\nBILLING THE WIND"
	var result := "GUST APPROVED" if replay_crates_intact else "GUST DISPUTES CHARGE"
	umbrella_test = umbrella_readout.create_tween()
	umbrella_test.tween_property(self, "umbrella_test_gust", 0.0, 1.4)
	umbrella_test.tween_callback(func() -> void: umbrella_readout.text = "UMBRELLA TEST BAY\n" + result)
	umbrella_test.tween_interval(5.0)
	umbrella_test.tween_callback(func() -> void: umbrella_readout.text = "UMBRELLA TEST BAY\nGUSTS ARE BILLABLE")

func _build_showers_desk() -> void:
	var desk := Node3D.new()
	desk.name = "ScatteredShowersDesk"
	var stop: Vector3 = ROUTES[FORECAST_ROUTE].points[3]
	desk.position = stop + Vector3(5.55, 0.14, 8.4)
	desk.rotation.y = -PI / 2.0
	city.add_child(desk)
	var blue := Color("426371")
	var cabinet := city._street_enamel(blue, 0.64, 0.49)
	var trim := Color("9ba9a3")
	var trim_finish := city._street_enamel(trim, 0.37, 0.60)
	city.block(desk, Vector3.UP * 0.46, Vector3(0.98, 0.92, 0.56), blue).material_override = cabinet
	city.block(desk, Vector3.UP * 0.93, Vector3(1.10, 0.09, 0.65), trim).material_override = trim_finish
	city.obstacle(desk, Vector3.ZERO, Vector2(1.10, 0.65))
	city.register_camera_prop(desk, Vector3.UP * 0.48, Vector3(1.10, 0.97, 0.65))
	city.register_camera_prop(desk, Vector3(0, 1.13, -0.15), Vector3(1.06, 0.35, 0.31))
	city.block(desk, Vector3(0, 1.13, -0.15), Vector3(1.06, 0.35, 0.27), blue).material_override = cabinet
	var screen := Color("1b323b")
	city.block(desk, Vector3(0, 1.13, -0.004), Vector3(0.94, 0.26, 0.025), screen).material_override = city._street_enamel(screen, 0.2)
	showers_readout = city._sign(desk, "", Vector3(0, 1.13, 0.018), 31, CREAM)
	showers_readout.name = "ShowersReadout"
	showers_readout.pixel_size = 0.0018
	showers_readout.outline_size = 1
	_refresh_showers_readout()
	city.rain_changed.connect(_refresh_showers_readout)
	for side: float in [-1.0, 1.0]:
		city.block(desk, Vector3(side * 0.38, 0.53, 0.286), Vector3(0.035, 0.55, 0.012), trim).material_override = trim_finish

func _refresh_showers_readout() -> void:
	if showers_reset != null and showers_reset.is_running():
		return
	showers_readout.text = "SCATTERED SHOWERS\nPLEASE FORM A SINGLE CLOUD" if city.wet else "SCATTERED SHOWERS\nCURRENTLY MISPLACED"
	showers_readout.modulate = Color("abd8e7") if city.wet else CREAM

func _log_showers_handoff() -> void:
	if showers_reset != null and showers_reset.is_valid():
		showers_reset.kill()
	var status := "CLOUDS ACCOUNTED FOR" if replay_crates_intact else "ONE CLOUD UNACCOUNTED FOR"
	showers_readout.text = "SCATTERED SHOWERS\n" + status
	showers_readout.modulate = Color("c5e3ad") if replay_crates_intact else Color("ffd185")
	showers_reset = showers_readout.create_tween()
	showers_reset.tween_interval(6.0)
	showers_reset.tween_callback(func() -> void:
		showers_reset = null
		_refresh_showers_readout()
	)

func _build_forecast_office() -> void:
	var office := Node3D.new()
	office.name = "NorthForecastOffice"
	var stop: Vector3 = ROUTES[FORECAST_ROUTE].points[-1]
	office.position = stop + Vector3(5.55, 0.14, 8.4)
	office.rotation.y = -PI / 2.0
	city.add_child(office)
	var blue := Color("3c596a")
	var brass := Color("a99367")
	var enamel := city._street_enamel(blue, 0.59, 0.46)
	var trim := city._street_enamel(brass, 0.43, 0.58)
	city.block(office, Vector3.UP * 0.065, Vector3(1.06, 0.13, 0.54), blue).material_override = city.masonry_material(Color("858a81"), true)
	city.obstacle(office, Vector3.ZERO, Vector2(1.10, 0.56))
	city.register_camera_prop(office, Vector3.UP * 1.35, Vector3(1.09, 0.47, 0.16))
	for side: float in [-1.0, 1.0]:
		city.block(office, Vector3(side * 0.39, 0.68, 0), Vector3(0.08, 1.24, 0.10), blue).material_override = enamel
		city.block(office, Vector3(side * 0.39, 1.35, 0.082), Vector3(0.048, 0.048, 0.019), brass).material_override = trim
	city.block(office, Vector3.UP * 1.35, Vector3(1.09, 0.47, 0.15), blue).material_override = enamel
	city.block(office, Vector3(0, 1.578, 0.028), Vector3(1.17, 0.056, 0.26), brass).material_override = trim
	var title := city._sign(office, "NORTH FORECAST OFFICE", Vector3(0, 1.453, 0.083), 35, CREAM)
	title.pixel_size = 0.0021
	title.outline_size = 1
	var screen := Color("1e3139")
	city.block(office, Vector3(0, 1.255, 0.08), Vector3(0.9, 0.12, 0.019), screen).material_override = city._street_enamel(screen, 0.2)
	forecast_office_readout = city._sign(office, "TOMORROW PENDING [G]", Vector3(0, 1.255, 0.096), 31, CREAM)
	forecast_office_readout.pixel_size = 0.00185
	forecast_office_readout.outline_size = 1
	var lens := city.block(office, Vector3(0, 1.545, 0.123), Vector3(0.61, 0.015, 0.049), CREAM, false, true)
	var lamp := SpotLight3D.new()
	lamp.position = Vector3(0, 1.522, 0.168)
	lamp.light_color = Color("ffe3b0")
	lamp.light_energy = 0.72
	lamp.spot_range = 0.76
	lamp.spot_angle = 68.0
	office.add_child(lamp)
	lamp.look_at(office.to_global(Vector3(0, 1.28, 0.078)))
	lens.visible = city.night
	lamp.visible = city.night
	city.time_changed.connect(lens.set_visible)
	city.time_changed.connect(lamp.set_visible)

func _file_forecast() -> void:
	if forecast_office_reset != null and forecast_office_reset.is_valid():
		forecast_office_reset.kill()
	forecast_office_readout.text = "TOMORROW FILED" if replay_crates_intact else "OUTLOOK LEAKING"
	forecast_office_readout.modulate = Color("c5e3ad") if replay_crates_intact else Color("ffd185")
	forecast_office_reset = forecast_office_readout.create_tween()
	forecast_office_reset.tween_interval(8.0)
	forecast_office_reset.tween_callback(func() -> void:
		forecast_office_readout.text = "TOMORROW PENDING [G]"
		forecast_office_readout.modulate = CREAM
	)

func _build_shop_parking_marker() -> void:
	shop_parking_marker = Node3D.new()
	shop_parking_marker.name = "ShopParkingMarker"
	add_child(shop_parking_marker)
	var gold := Color("ffdf70")
	for end: float in [-1.0, 1.0]:
		for side: float in [-1.0, 1.0]:
			var corner := Vector3(end * 2.43, 0.033, side * 1.09)
			var lane_mark: MeshInstance3D = city.block(shop_parking_marker, corner + Vector3(-end * 0.33, 0, 0), Vector3(0.73, 0.012, 0.072), gold, false, true)
			var end_mark: MeshInstance3D = city.block(shop_parking_marker, corner + Vector3(0, 0, -side * 0.24), Vector3(0.072, 0.012, 0.55), gold, false, true)
			for mark: MeshInstance3D in [lane_mark, end_mark]:
				mark.visibility_range_end = 120.0
				mark.visibility_range_end_margin = 8.0
	var caption: Label3D = city._sign(shop_parking_marker, "SHOP PARKING", Vector3.UP * 1.75, 33, gold)
	caption.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	caption.pixel_size = 0.005
	city.lettering.mount(caption, 86.0)
	shop_parking_marker.hide()

func _update_shop_parking_marker() -> void:
	shop_parking_marker.visible = current_car != null and destination_map.destination.is_finite() and destination_map._is_shop_destination()
	if shop_parking_marker.visible:
		shop_parking_marker.position = destination_map._route_target()

func _build_delivery_waybills(route: int, prefix: String, notes: Array, lit := false) -> void:
	const CORNERS := [Vector3(5.55, 0, 6.55), Vector3(-5.55, 0, 6.55), Vector3(5.55, 0, -6.55), Vector3(-5.55, 0, -6.55)]
	var points: Array = ROUTES[route].points
	var edge := Color("343e40")
	var accent := Color("82bdcb") if lit else Color("c28846")
	var plate := Color("344154") if lit else Color("455c61")
	var plate_finish: Material = city._street_enamel(plate, 0.44, 0.42)
	var edge_finish: Material = city._street_enamel(edge, 0.39, 0.52)
	for index in points.size():
		var junction: Vector3 = points[index]
		for offset: Vector3 in CORNERS:
			var spot := junction + offset
			var inward := spot.direction_to(junction)
			if not city.clear_at(spot, 0.66) or not city.clear_at(spot + inward * 0.87, 0.42):
				continue
			var signpost := Node3D.new()
			signpost.name = "%s%d" % [prefix, index + 1]
			signpost.position = spot
			signpost.rotation.y = atan2(inward.x, inward.z)
			add_child(signpost)
			city.obstacle(signpost, Vector3.ZERO, Vector2(0.36, 0.32))
			city.register_camera_prop(signpost, Vector3.UP * 1.48, Vector3(0.99, 0.52, 0.10))
			city._prop_shadow(signpost, Vector3.UP * 0.161, Vector2(0.42, 0.40))
			city.block(signpost, Vector3.UP * 0.202, Vector3(0.36, 0.084, 0.32), edge).material_override = edge_finish
			city.block(signpost, Vector3.UP * 0.82, Vector3(0.09, 1.31, 0.09), edge).material_override = edge_finish
			city.block(signpost, Vector3.UP * 1.48, Vector3(0.99, 0.52, 0.10), plate).material_override = plate_finish
			city.block(signpost, Vector3(0, 1.687, 0.055), Vector3(0.91, 0.045, 0.009), accent, false).material_override = city._street_enamel(accent)
			var text := "%02d   %s\n%s" % [index + 1, DELIVERY_HANDOFFS[route][index], notes[index]]
			var face: Label3D = city._sign(signpost, text, Vector3(0, 1.46, 0.059), 25, CREAM)
			var width := 1.0
			for line in text.split("\n"):
				width = maxf(width, ThemeDB.fallback_font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, face.font_size).x)
			face.pixel_size = minf(0.0031, 0.88 / width)
			face.outline_size = 1
			face.visibility_range_end = 30.0
			if lit:
				_add_waybill_light(signpost, face, edge_finish)
			break

func _add_waybill_light(signpost: Node3D, face: Label3D, housing: Material) -> void:
	var hood := city.block(signpost, Vector3(0, 1.74, 0.084), Vector3(0.73, 0.07, 0.16), Color("343e40"))
	hood.material_override = housing
	var lamp := OmniLight3D.new()
	lamp.name = "ReadingLight"
	lamp.position = Vector3(0, 1.69, 0.26)
	lamp.light_color = Color("bbecff")
	lamp.light_energy = 0.75
	lamp.omni_range = 1.05
	lamp.visible = city.night
	face.shaded = not city.night
	signpost.add_child(lamp)
	city.time_changed.connect(func(night: bool) -> void:
		lamp.visible = night
		face.shaded = not night
	)

func _build_delivery_marker() -> void:
	delivery_marker = Node3D.new()
	add_child(delivery_marker)
	var ring := MeshInstance3D.new()
	ring.name = "DeliveryInnerRing"
	var mesh := TorusMesh.new()
	mesh.inner_radius = 2.25
	mesh.outer_radius = 2.55
	ring.mesh = mesh
	ring.position.y = 0.18
	ring.material_override = city.material(LIME, true)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	delivery_marker.add_child(ring)
	var boundary := MeshInstance3D.new()
	boundary.name = "DeliveryBoundary"
	var boundary_mesh := TorusMesh.new()
	boundary_mesh.inner_radius = DELIVERY_CHECKPOINT_RADIUS - 0.11
	boundary_mesh.outer_radius = DELIVERY_CHECKPOINT_RADIUS
	boundary.mesh = boundary_mesh
	boundary.position.y = 0.18
	boundary.material_override = ring.material_override
	boundary.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	delivery_marker.add_child(boundary)
	for segment in 4:
		var angle := segment * PI / 2.0
		var direction := Vector3(sin(angle), 0, cos(angle))
		var approach := city.block(boundary, direction * (DELIVERY_CHECKPOINT_RADIUS - 0.31), Vector3(0.42, 0.025, 0.09), LIME, false, true)
		approach.rotation.y = angle
		var tip := city.block(boundary, direction * (DELIVERY_CHECKPOINT_RADIUS - 0.22), Vector3(0.22, 0.025, 0.09), LIME, false, true)
		tip.rotation.y = angle
	boundary.hide()
	var label := Label3D.new()
	label.name = "ObjectiveLabel"
	label.text = "CHECKPOINT"
	label.position.y = 2.0
	label.font_size = 34
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = LIME
	label.no_depth_test = true
	delivery_marker.add_child(label)
	delivery_marker.hide()

func _start_delivery(route_id: int) -> void:
	replay_splits.clear()
	const DISPATCH_NOTES := {
		3: "Who orders four dozen sliders for one hotel room?",
		4: "They sent a forklift for a crate marked LIGHT AIR.",
		6: "Hot lunch for a very small office.",
		8: "They’ve got a light sleeper on the graveyard shift.",
		PERMIT_ROUTE: "Somebody in Records had the special. Get that window open.",
		RETURN_ROUTE: "One defective whoopee cushion. Get your money back.",
		LAUNDRY_ROUTE: "Last load before closing. Check the pockets.",
		FORECAST_ROUTE: "They’re getting some strange readings up north.",
		SILENCE_ROUTE: "Five stops. Honking or collisions will spoil the silence."
	}
	var route: Dictionary = ROUTES[route_id]
	if route_id == 8 and not city.night:
		city.change_time()
	delivery_time = route.time
	delivery_index = 0
	replay_crates_intact = true
	if mission == 10:
		_mount_replay_cargo()
	replay_started_wet = city.wet
	replay_weather_changed = false
	_late_marker(route.points[0], _delivery_stop_text(route_id))
	_refresh_delivery_boundary(false)
	message("%s — drive through each checkpoint!\n%s" % [route.name, DISPATCH_NOTES[route_id]], 4.5)

func abandon_delivery_replay() -> void:
	if mission != 10 or delivery_time <= 0.0:
		return
	delivery_time = 0.0
	delivery_index = 0
	replay_delivery = -1
	_remove_replay_cargo()
	delivery_marker.hide()
	message("DELIVERY RETURNED TO SENDER — the crate is declining to comment.", 3.2)

func update_deliveries(delta: float, drive_start := Vector3.INF) -> void:
	if replay_cargo != null:
		if mission != 10 or delivery_time <= 0.0:
			_remove_replay_cargo()
	if delivery_time <= 0.0:
		return
	if mission == 10 and city.wet != replay_started_wet:
		replay_weather_changed = true
	delivery_time = maxf(0.0, delivery_time - delta)
	if delivery_time == 0.0:
		_remove_replay_cargo()
		delivery_marker.hide()
		message("DELIVERY WINDOW CLOSED — refill for another run.", 3.0)
		return
	if current_car == null:
		return
	var nearest := current_car.position
	if drive_start.is_finite() and not drive_start.is_equal_approx(nearest):
		nearest = Geometry3D.get_closest_point_to_segment(delivery_marker.position, drive_start, nearest)
	if nearest.distance_squared_to(delivery_marker.position) > DELIVERY_CHECKPOINT_RADIUS * DELIVERY_CHECKPOINT_RADIUS:
		return
	if mission == 10 and (replay_cargo == null or replay_cargo.get_parent() != current_car):
		if message_time <= 0.0:
			message("WRONG CAR — the delivery crate is still on your first roof.", 3.0)
		return
	var route_id := replay_delivery if mission == 10 else mission
	var route: Dictionary = ROUTES[route_id]
	var final_stop: bool = delivery_index == route.points.size() - 1
	var receipt: String = DELIVERY_RECEIPTS[route_id][delivery_index]
	if mission == 10:
		var split := float(route.time) - delivery_time
		replay_splits.append(split)
		if not final_stop:
			receipt += "\n" + _replay_split_text(route_id, delivery_index, split)
	if route_id == LAUNDRY_ROUTE:
		match delivery_index:
			0: _accept_stray_socks()
			1: _run_spin_doctor_exam()
			2: _weigh_lint()
			3: _announce_clothesline_handoff()
	elif route_id == FORECAST_ROUTE:
		if delivery_index == 0:
			_log_gauge_delivery()
		elif delivery_index == 1:
			_file_fog_delivery()
		elif delivery_index == 2:
			_run_umbrella_test()
		elif delivery_index == 3:
			_log_showers_handoff()
		if final_stop:
			_file_forecast()
	var confirmation := "DELIVERED" if final_stop else "+350"
	if final_stop and mission == 10:
		confirmation += "\nINTACT CARGO +500" if replay_crates_intact else "\nCARGO DAMAGED"
	_checkpoint_flash(delivery_marker.position, final_stop, confirmation)
	sound.cue(true)
	delivery_index += 1
	score += 350
	if delivery_index == route.points.size():
		score += 1000 + int(delivery_time) * 20
		wallet.award("Delivery",250+mini(200,int(delivery_time)*3)+(75 if mission==10 and replay_crates_intact else 0))
		var elapsed := float(route.time) - delivery_time
		delivery_time = 0.0
		delivery_marker.hide()
		if mission == 10:
			_remove_replay_cargo()
			replay_delivery = -1
			var records := wet_delivery_bests if replay_started_wet else delivery_bests
			var previous: float = records.get(route_id, INF)
			var new_best := not replay_weather_changed and elapsed > 0.0 and elapsed < previous
			var completed_set := false
			if new_best:
				var already_unlocked := has_citywide_delivery_sticker()
				records[route_id] = elapsed
				replay_best_splits[Vector2i(route_id, int(replay_started_wet))] = replay_splits.duplicate()
				completed_set = not already_unlocked and has_citywide_delivery_sticker()
				_save_side_progress()
			var result := " · WET" if replay_started_wet else " · DRY"
			if replay_weather_changed:
				result = " · WEATHER CHANGED"
				receipt += "\nTime kept off the record. The sky changed lanes."
			elif new_best and not is_finite(previous):
				result += " · FIRST RECORD"
			elif new_best:
				result += " · NEW BEST"
				receipt += "\n%.1fs faster than your previous best." % (previous - elapsed)
			elif is_finite(previous):
				receipt += "\nPrevious best %.1fs." % previous
			if completed_set:
				receipt += "\nCitywide Delivery sticker unlocked. Press B in a car."
			if replay_crates_intact:
				score += 500
				if route_id == PERMIT_ROUTE:
					receipt += "\nINTACT CARGO +500 — every form arrived flat. The committee is suspicious."
				else:
					receipt += "\nINTACT CARGO +500 — even the packing peanuts are filing a positive review."
				if not clean_deliveries.has(route_id):
					clean_deliveries[route_id] = true
					radio.queue_bulletin(DELIVERY_BULLETINS[route_id])
					if route_id == PERMIT_ROUTE:
						receipt += "\nApproved to Vent sticker unlocked. Press B in a car."
					elif route_id == RETURN_ROUTE:
						receipt += "\nRefund Pending sticker unlocked. Press B in a car."
					elif route_id == LAUNDRY_ROUTE:
						receipt += "\nSock Witness Protection sticker unlocked. Press B in a car."
					elif route_id == FORECAST_ROUTE:
						receipt += "\nTomorrow Arrived Intact sticker unlocked. Press B in a car."
					elif route_id == SILENCE_ROUTE:
						receipt += "\nShipped in Silence sticker unlocked. Press B in a car."
					_save_side_progress()
			else:
				var damage_note := "The packing peanuts have filed a complaint."
				match route_id:
					PERMIT_ROUTE:
						damage_note = "The forms arrived creased. Please submit an application to unfold them."
					FORECAST_ROUTE:
						damage_note = "Tomorrow arrived with a chance of yesterday. The office is mopping up."
					SILENCE_ROUTE:
						damage_note = "The crate arrived with a rattle. The warden has classified it as a percussion instrument."
				receipt += "\nCARGO DAMAGED · No intact cargo bonus.\n" + damage_note
			message("REPLAY COMPLETE · %.1fs%s\n%s" % [elapsed, result, receipt], 5.0)
			return
		radio.queue_bulletin(DELIVERY_BULLETINS[route_id])
		mission += 1
		match mission:
			4:
				message("ORDERS DELIVERED — refill for the Freight District Run.", 5.0)
			5:
				_late_marker(_nearest_downtown_sample(), "AIR SAMPLE")
				message("FREIGHT RUN COMPLETE — head downtown and tag 3 people.", 5.0)
			7:
				_late_marker(SURVEY_POINTS[0], SURVEY_SITES[0])
				message("CROSSTOWN COMPLETE — survey the three gardens on foot.", 5.0)
			9:
				_late_marker(GARAGE, "GARAGE")
				message("NIGHT SHIFT COMPLETE — bring a car to the garage.", 5.0)
		message(banner.text+"\n"+receipt,message_time)
	else:
		delivery_marker.position = route.points[delivery_index]
		_marker_text(_delivery_stop_text(route_id))
		_refresh_delivery_boundary(delivery_index == route.points.size() - 1)
		message("+350  %s" % receipt, 2.3)

func _replay_split_text(route_id: int, checkpoint: int, elapsed: float) -> String:
	if replay_weather_changed:
		return "SPLIT %.1fs · WEATHER CHANGED" % elapsed
	var previous: PackedFloat32Array = replay_best_splits.get(Vector2i(route_id, int(replay_started_wet)), PackedFloat32Array())
	if checkpoint >= previous.size():
		return "SPLIT %.1fs" % elapsed
	var gap := elapsed - previous[checkpoint]
	if absf(gap) < 0.05:
		return "SPLIT %.1fs · ON BEST PACE" % elapsed
	return "SPLIT %.1fs · %.1fs %s" % [elapsed, absf(gap), "AHEAD" if gap < 0.0 else "BEHIND"]

func _refresh_delivery_boundary(final_stop: bool) -> void:
	var boundary := delivery_marker.get_node("DeliveryBoundary") as MeshInstance3D
	var color := _delivery_checkpoint_color(final_stop)
	boundary.material_override = city.material(color, true)
	var inner := delivery_marker.get_node("DeliveryInnerRing") as MeshInstance3D
	inner.material_override = boundary.material_override
	for marker: MeshInstance3D in boundary.get_children():
		marker.material_override = boundary.material_override
	var label := delivery_marker.get_node("ObjectiveLabel") as Label3D
	label.modulate = color
	label.pixel_size = 0.008 if final_stop else 0.005
	boundary.show()

func _delivery_checkpoint_color(final_stop: bool) -> Color:
	if mission == 10 and replay_delivery == SILENCE_ROUTE:
		if not replay_crates_intact:
			return Color("ffa48a")
		return Color("ffe2a6") if final_stop else Color("86dfd1")
	return Color("ffc565") if final_stop else LIME

func _delivery_stop_text(route_id: int) -> String:
	var total: int = ROUTES[route_id].points.size()
	var progress := "FINAL STOP %d/%d" % [total, total] if delivery_index == total - 1 else "STOP %d/%d" % [delivery_index + 1, total]
	return DELIVERY_HANDOFFS[route_id][delivery_index] + "\n" + progress

func _mount_replay_cargo() -> void:
	if current_car == null or replay_cargo != null:
		return
	replay_cargo = Node3D.new()
	replay_cargo.name = "ReplayCargo"
	current_car.add_child(replay_cargo)
	var permits := replay_delivery == PERMIT_ROUTE
	replay_cargo_wood.shader = preload("res://scripts/cargo_wood.gdshader")
	replay_cargo_wood.set_shader_parameter("damage", 0.0 if replay_crates_intact else 0.85)
	replay_cargo_wood.set_shader_parameter("permit_case", permits)
	replay_cargo_wood.set_shader_parameter("return_crate", replay_delivery == RETURN_ROUTE)
	var laundry := replay_delivery == LAUNDRY_ROUTE
	var forecast := replay_delivery == FORECAST_ROUTE
	var silence := replay_delivery == SILENCE_ROUTE
	replay_cargo_wood.set_shader_parameter("laundry_hamper", laundry)
	replay_cargo_wood.set_shader_parameter("forecast_case", forecast)
	replay_cargo_wood.set_shader_parameter("silence_case", silence)
	replay_cargo.rotation.z = 0.0 if replay_crates_intact else 0.13
	city.block(replay_cargo, Vector3.ZERO, Vector3(1.03, 0.38, 0.64), Color("976744")).material_override = replay_cargo_wood
	var webbing := Color("564d3c")
	var buckle := Color("a39a84")
	var webbing_finish := city._canvas(webbing)
	var buckle_finish := city._street_enamel(buckle, 0.38, 0.68)
	for x: float in [-0.40, 0.40]:
		city.block(replay_cargo, Vector3(x, 0.198, 0.003), Vector3(0.075, 0.028, 0.69), webbing).material_override = webbing_finish
		city.block(replay_cargo, Vector3(x, -0.017, 0.325), Vector3(0.075, 0.35, 0.014), webbing).material_override = webbing_finish
		city.block(replay_cargo, Vector3(x, -0.065, 0.339), Vector3(0.097, 0.067, 0.020), buckle).material_override = buckle_finish
		city.block(replay_cargo, Vector3(x, -0.065, 0.351), Vector3(0.055, 0.028, 0.008), webbing).material_override = webbing_finish
		if permits:
			city.block(replay_cargo, Vector3(x, 0.13, 0.326), Vector3(0.081, 0.091, 0.033), Color("ad9264"))
	const CARGO_WARNINGS := {
		3: "DO NOT STACK SLIDERS",
		4: "LIFT WITH REGRET",
		6: "RECEIPT ON BOARD",
		8: "PLEASE DO NOT WAKE",
		PERMIT_ROUTE: "FORMS • KEEP CLOSED",
		RETURN_ROUTE: "AIR NOT INCLUDED",
		LAUNDRY_ROUTE: "SOCKS MAY SEPARATE",
		FORECAST_ROUTE: "OPEN IN CLEAR SKIES",
		SILENCE_ROUTE: "SILENCE · DO NOT HONK"
	}
	var words: String = CARGO_WARNINGS[replay_delivery]
	var stencil := city._sign(replay_cargo, words, Vector3(0, 0, 0.326), 24, CREAM)
	stencil.pixel_size = 0.00245
	stencil.outline_size = 0
	var tag_ink := Color("30332d")
	var tag_at := Vector3(0, -0.104, 0.326)
	city.block(replay_cargo, tag_at, Vector3(0.56, 0.082, 0.008), CREAM, false).material_override = city.newsprint
	var route_tag := city._sign(replay_cargo, ROUTES[replay_delivery].name, tag_at + Vector3.BACK * 0.006, 22, tag_ink)
	route_tag.name = "ReplayRouteTag"
	route_tag.pixel_size = 0.00165
	route_tag.outline_size = 0
	if replay_delivery == RETURN_ROUTE:
		for side: float in [-1.0, 1.0]:
			var marking := city._sign(replay_cargo, "RETURN EMPTY", Vector3(side * 0.519, 0.016, 0), 24, CREAM)
			marking.rotation.y = side * PI / 2.0
			marking.pixel_size = 0.0023
			marking.outline_size = 1
	if laundry:
		for side: float in [-1.0, 1.0]:
			var handle := Vector3(side * 0.525, 0.044, 0)
			for end: float in [-1.0, 1.0]:
				city.block(replay_cargo, handle + Vector3.BACK * end * 0.112, Vector3(0.036, 0.065, 0.044), buckle).material_override = buckle_finish
			city.block(replay_cargo, handle + Vector3.RIGHT * side * 0.021, Vector3(0.032, 0.035, 0.23), webbing).material_override = webbing_finish
	if forecast:
		var gasket := Color("25343c")
		var gasket_finish := city._street_enamel(gasket, 0.22, 0.0)
		for side: float in [-1.0, 1.0]:
			city.block(replay_cargo, Vector3(side * 0.518, 0.107, 0), Vector3(0.012, 0.024, 0.64), gasket).material_override = gasket_finish
			city.block(replay_cargo, Vector3(side * 0.305, 0.108, 0.331), Vector3(0.064, 0.093, 0.024), buckle).material_override = buckle_finish
			city.block(replay_cargo, Vector3(side * 0.305, 0.093, 0.347), Vector3(0.043, 0.043, 0.011), gasket).material_override = gasket_finish
			var seal := city._sign(replay_cargo, "FORECAST SEALED", Vector3(side * 0.526, 0.012, 0), 24, CREAM)
			seal.rotation.y = side * PI / 2.0
			seal.pixel_size = 0.002
			seal.outline_size = 1
	if silence:
		var seal := city._sign(replay_cargo, "PACKED IN A WHISPER", Vector3(0, 0.191, 0), 26, CREAM)
		seal.rotation.x = -PI / 2.0
		seal.pixel_size = 0.003
		seal.outline_size = 1
	var damage_words := "FORECAST LEAK" if forecast else ("SILENCE LEAK" if silence else "INSPECT ON ARRIVAL")
	var damage_stamp := city._sign(replay_cargo, damage_words, Vector3(0, 0.10, 0.331), 22, Color("ffd185"))
	damage_stamp.name = "DamageStamp"
	damage_stamp.pixel_size = 0.0021
	damage_stamp.outline_size = 2
	damage_stamp.visible = not replay_crates_intact
	var wagon: bool = current_car.has_meta("wagon")
	var roof_bag := current_car.get_node_or_null("WagonRoofRails/WagonRoofCargo") as Node3D
	if roof_bag != null:
		roof_bag.hide()
	replay_cargo.position = Vector3(0, 1.66 if wagon else 1.72, 0.27 if wagon else -0.52)
	replay_cargo.show()

func _remove_replay_cargo() -> void:
	if replay_cargo != null:
		var roof_bag := replay_cargo.get_parent().get_node_or_null("WagonRoofRails/WagonRoofCargo") as Node3D
		if roof_bag != null:
			roof_bag.show()
		replay_cargo.hide()
		replay_cargo.queue_free()
		replay_cargo = null

func _load_record() -> void:
	var record := ConfigFile.new()
	if record.load("user://gas-city.cfg") == OK:
		best_score = maxi(0, int(record.get_value("records", "score", 0)))

func _save_record() -> void:
	if tootorial:return
	if score <= best_score or record_timer > 0.0:
		return
	record_timer = 2.0
	var record := ConfigFile.new()
	record.set_value("records", "score", score)
	if record.save("user://gas-city.cfg") == OK:
		best_score = score

func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_EXIT_TREE]:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	if what==NOTIFICATION_WM_CLOSE_REQUEST and has_meta("reset_in_progress"):return
	if what==NOTIFICATION_WM_CLOSE_REQUEST and tootorial:return
	if what == NOTIFICATION_WM_CLOSE_REQUEST and has_meta("render_benchmark"):
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		_save_side_progress(true)
	if what == NOTIFICATION_WM_CLOSE_REQUEST and score > best_score:
		var record := ConfigFile.new()
		record.set_value("records", "score", score)
		record.save("user://gas-city.cfg")






func _checkpoint_flash(at: Vector3, final_stop: bool, words: String) -> void:
	var flash := MeshInstance3D.new()
	flash.name = "CheckpointFlash"
	flash.mesh = delivery_marker.get_node("DeliveryBoundary").mesh
	flash.position = at + Vector3.UP * 0.19
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var silence := mission == 10 and replay_delivery == SILENCE_ROUTE
	var color := _delivery_checkpoint_color(final_stop) if silence else (city.GOLD if final_stop else LIME)
	flash.material_override = city.material(color, true)
	add_child(flash)
	var clearance := 1.95 if final_stop else 1.75
	var confirmation := city._sign(flash, words, Vector3.UP * clearance, 38, color)
	confirmation.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	confirmation.pixel_size = 0.0046
	confirmation.outline_size = 6
	confirmation.top_level = true
	confirmation.global_position = at + Vector3.UP * clearance
	var pulse := flash.create_tween().set_parallel()
	pulse.tween_property(flash, "scale", Vector3(1.39, 0.64, 1.39), 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	pulse.tween_property(flash, "transparency", 1.0, 0.38)
	pulse.tween_property(confirmation, "position:y", confirmation.position.y + 0.95, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	pulse.tween_property(confirmation, "modulate:a", 0.0, 0.36).set_delay(0.52)
	pulse.tween_property(confirmation, "outline_modulate:a", 0.0, 0.36).set_delay(0.52)
	pulse.chain().tween_callback(flash.queue_free)

func _marker_text(words: String) -> void:
	var label: Label3D = delivery_marker.get_node("ObjectiveLabel")
	label.text = words

func _nearest_downtown_sample() -> Vector3:
	var target := DOWNTOWN
	var best := INF
	for id in range(64, 70):
		if downtown_sampled.has(id):
			continue
		var point := people[id].position
		var gap := player.position.distance_squared_to(point)
		if gap < best:
			best = gap
			target = point
	return target

func active_mission_target() -> Vector3:
	if mission == 10 and delivery_time > 0.0 and replay_cargo != null:
		var carrier := replay_cargo.get_parent() as Node3D
		if carrier != current_car:
			# Leave the route endpoint beside the car so the player can approach on foot.
			for offset: Vector3 in [Vector3.RIGHT * 2.1, Vector3.LEFT * 2.1, Vector3.BACK * 2.9, Vector3.FORWARD * 2.9]:
				var approach := carrier.transform * offset
				if city.clear_car_access(carrier.position, approach, vehicle_obstacles, carrier):
					return approach
			return carrier.position
	return delivery_marker.position

func _show_objective_arrow(words: String) -> void:
	var at := current_car.position if current_car != null else player.position
	var offset := active_mission_target() - at
	delivery_arrow.text = "%s %s  %s" % [destination_map.direction_arrow(offset), words, Units.distance(offset.length())]



func _build_traffic() -> void:
	var palettes := [Color("8e4d42"), Color("71838a"), Color("b9b0a0"), Color("41485a")]
	for i in 12:
		var left := float(i % 4 - 4) * 46.0 + 115.0
		var top := floorf(float(i) / 4.0) * 69.0 - 115.0
		var right := left + 46.0
		var bottom := top + 46.0
		var path := PackedVector3Array([
			Vector3(left + 1.55, 0, top + 1.55),
			Vector3(right - 1.55, 0, top + 1.55),
			Vector3(right - 1.55, 0, bottom - 1.55),
			Vector3(left + 1.55, 0, bottom - 1.55)
		])
		var paint: Color = CORAL if i in [7, 11] else palettes[i % palettes.size()]
		var type_id:int=[6,4,1,8,3,5,2,0,7,9,1,0][i]
		if type_id>0:paint=Color(Fleet.COLORS[type_id])
		var car := make_car(path[0].lerp(path[1], 0.16 + (i % 3) * 0.23), paint, false,type_id)
		car.rotation.y = -PI / 2.0
		cars.pop_back()
		traffic.append(car)
		traffic_routes.append(path)
		traffic_stops.append(1)
		traffic_speed.append(4.0 + float(i % 4) * 0.68)

# A vehicle can be hit from the side independently of its cruise control.
# Feed the shove through the usual swept contacts, losing grip on wet roads.
func _carry_impulse(car: Node3D, walkers: Array[Node3D], delta: float) -> void:
	var kick: Vector3 = car.get_meta("collision_kick",Vector3.ZERO)
	if kick.length_squared() < 0.0001:
		return
	var before := car.position
	var grip: float = city.road_grip()
	var next := kick.move_toward(Vector3.ZERO,delta*6.85*grip)
	var motion := (kick+next)*0.5*delta
	var hit:={}
	car.position = city.slide_car(car,motion,vehicle_obstacles,walkers,hit)
	var travel := car.position-before
	if not hit.has("person"):pushes.secondary(self,car,hit.get("vehicle"),motion,travel,kick)
	if absf(travel.x) < absf(motion.x)*0.8:
		next.x *= -0.18
	if absf(travel.z) < absf(motion.z)*0.8:
		next.z *= -0.18
	car.set_meta("collision_kick",next)
	var spin:=float(car.get_meta("kick_spin",0.))
	if absf(spin)>.001:
		city.turn_car(car,clampf(spin*delta,-.16,.16),vehicle_obstacles,walkers)
		car.set_meta("kick_spin",move_toward(spin,0.,delta*2.8*grip))

const CoastLanes := preload("res://scripts/coast_lanes.gd")

func _update_traffic(frame_time: float) -> void:
	traffic_tick += 1
	walkers_grid.begin(people)
	cars_grid.begin(vehicle_obstacles)
	city.signals.update(city, frame_time)
	for i in traffic.size():
		var car := traffic[i]
		if rollovers.is_active(car) or car==current_car or car.has_meta("burning"):
			continue
		if car.has_meta("stolen"):
			street_keys.return_slot(self,i,car)
			continue
		var nearby := car.position.distance_squared_to(player.position) < 32.0 * 32.0
		var delta: float = frame_time + car.get_meta("deferred_drive", 0.0)
		if not nearby and (traffic_tick + i) % 4 != 0 and delta < 0.11:
			car.set_meta("deferred_drive", delta)
			continue
		car.set_meta("deferred_drive", 0.0)
		car.set_meta("wake_velocity", Vector3.ZERO)
		vehicle_effects.running_lamps(car, city.night, nearby)
		var coastal := car.has_meta("coast_route")
		var route := traffic_routes[i]
		var stop := traffic_stops[i]
		if coastal:
			stop = CoastLanes.advance(car.position,route,stop)
			traffic_stops[i] = stop
		var target := route[stop]
		var offset := target - car.position
		var incoming := target - route[posmod(stop - 1, route.size())]
		var following := route[(stop + 1) % route.size()] - target
		var turn_side := signf(following.cross(incoming).y)
		var signal_side := turn_side if not coastal and nearby and offset.length_squared() < 81.0 else 0.0
		var coast_shift:=island_traffic.coast.give_room(self,car,delta) if coastal else 0.
		if coast_shift>.02:
			signal_side=1. if car.get_meta("coast_until",-1.)>game_time else -1.
		vehicle_effects.turn_signal(car, signal_side, fposmod(game_time + i * 0.13, 0.76) < 0.40)
		incoming = incoming.normalized()
		following = following.normalized()
		if car.has_meta("riverside_route") and absf(incoming.x)>0.99:
			target=city.island.RiversidePark.turn_target(car.position,target,incoming,following)
			offset=target-car.position
		if not coastal and (-offset).dot(following) >= StreetMotion.RADIUS - 0.10:
			traffic_stops[i] = (traffic_stops[i] + 1) % route.size()
			car.remove_meta("tire_sample")
			continue
		var direction := CoastLanes.steer(car.position-incoming.cross(Vector3.UP)*coast_shift,route,stop,traffic_speed[i]) if coastal else StreetMotion.route_direction(car.position,target,incoming,following)
		var ahead := car.position + direction * 3.1
		var signal_speed: float = 1.0 if coastal else city.signals.red_approach_speed(car.position, ahead)
		var local := cars_grid.around(car.position, 15.0)
		var turning := not coastal and offset.length_squared()<8.5*8.5
		var queue_room := _traffic_queue_room(car,direction,local,target,incoming if turning else Vector3.ZERO,following)
		if pursuit.active and queue_room>0.0:
			queue_room=pursuit.crossing_room(car,direction,queue_room)
		var clear := signal_speed > 0.0 and queue_room > 0.0
		var walkers: Array[Node3D] = []
		for person: Node3D in walkers_grid.around(car.position,6.0):
			if person.visible and person.position.distance_squared_to(car.position) < 36.0 and not injuries.is_active(person):
				walkers.append(person)
		if current_car == null and player.position.distance_squared_to(car.position) < 36.0:
			walkers.append(player)
		for guest: Node3D in air_miles.waiting_passengers:
			if guest.visible and guest.position.distance_squared_to(car.position) < 36.0:
				walkers.append(guest)
		var clearance := city.vehicle_half_width(car) + 0.61
		for walker: Node3D in walkers:
			var crossing: Vector3 = walker.get_meta("walk_velocity",Vector3.ZERO)
			if walker == player:
				crossing = runner.velocity
			if _traffic_crossing_blocked(car.position,direction,walker.position,clearance) or _traffic_crossing_blocked(car.position,direction,walker.position+0.55*crossing,clearance):
				var range_left := (walker.position-car.position).dot(direction)-3.1
				queue_room = minf(queue_room,maxf(0.0,range_left))
				clear = false
		var previous := car.position
		_carry_impulse(car,walkers,delta)
		# A collision can push the vehicle beyond the original search.
		if previous.distance_squared_to(car.position) > 4.0 or delta > 0.30:
			local = vehicle_obstacles
		var turn := angle_difference(car.rotation.y, atan2(-direction.x, -direction.z))
		var cruise := traffic_speed[i] * signal_speed if clear else 0.0
		var distance_to_bend := offset.dot(incoming)
		var grip: float = city.road_grip()
		var corner_limit := sqrt(3.25*grip*StreetMotion.RADIUS)
		var corner_speed := traffic_speed[i] if coastal else lerpf(corner_limit,traffic_speed[i],smoothstep(3.2,8.5,distance_to_bend))
		var before_speed := float(car.get_meta("road_speed",0.0))
		var pace := StreetMotion.approach(car,minf(cruise,corner_speed),queue_room,grip,delta)
		if absf(turn) > 0.0001:
			var angle := delta*(0.43+pace*0.42)
			city.turn_car(car,clampf(turn,-angle,angle),local,walkers)
		var forward := -car.transform.basis.z
		var advance := minf(0.5*(before_speed+pace)*delta,queue_room)
		if advance > 0.0:
			# Do not keep creeping through a red light on the last few centimetres.
			if signal_speed == 0.0:
				advance = minf(advance,maxf(0.0,car.position.distance_to(car.position.snapped(Vector3(23,1,23)))-7.15))
			car.position = city.slide_car(car,forward*advance,local if advance < 5.0 else vehicle_obstacles,walkers)
		cars_grid.moved(car, previous)
		var displacement := car.position - previous
		if displacement.length_squared() < advance*advance*0.5:
			pace = minf(pace,displacement.length()/maxf(delta,0.001))
		car.set_meta("road_speed",pace)
		var steer := clampf(-turn*1.9,-1.0,1.0)
		_animate_wheels(car,displacement.dot(forward),steer,delta)
		if nearby and car.has_node("Cockpit"):
			car.get_node("Cockpit").traffic_pose(-steer,pace,delta)
		vehicle_effects.brake_lamps(car,not clear or pace < before_speed-0.008 or queue_room < 0.5)
		if delta > 0.0:
			car.set_meta("wake_velocity",displacement/delta)
		var film:float=city.tyre_water(car.position) if nearby and delta>.0 else .0
		if film>.0:
			vehicle_effects.update_trail(car,previous,car.position,true,false,camera,displacement.length()/delta,film)
		else:
			car.remove_meta("tire_sample")

func _traffic_crossing_blocked(origin: Vector3, direction: Vector3, pedestrian: Vector3, clearance := 1.65) -> bool:
	var offset := pedestrian - origin
	var along := offset.dot(direction)
	return along > 0.0 and along < 6.6 and (offset - direction * along).length_squared() < clearance * clearance

func _traffic_queue_room(car: Node3D, direction: Vector3, obstacles: Array[Node3D],
		corner:=Vector3.ZERO, incoming:=Vector3.ZERO, outgoing:=Vector3.ZERO) -> float:
	var room := INF
	var across := Vector3.UP.cross(direction)
	for other in obstacles:
		if other == car or not other.visible:
			continue
		var separation := other.position - car.position
		var along := separation.dot(direction)
		if along <= 0.0 or along > 13.0:
			continue
		var sideways := absf(separation.dot(across))
		var basis := other.transform.basis
		var width := city.vehicle_half_width(other)
		var length := city.vehicle_rear_extent(other)
		var lateral_extent := absf(basis.x.dot(across)) * width + absf(basis.z.dot(across)) * length
		if sideways < lateral_extent + city.vehicle_half_width(car):
			# A straight projection cuts across the opposing lane midway
			# through a turn. Exclude only stationary/parallel traffic past
			# the bend, allowing for the swept outer corner of the bonnet.
			# slide_car and turn_car still check the full physical shape.
			if incoming != Vector3.ZERO and absf(basis.z.dot(outgoing))>.97:
				var off := other.position-corner
				var across_road := absf(basis.x.dot(incoming))*width+absf(basis.z.dot(incoming))*length
				if off.dot(outgoing)>length and off.dot(incoming)>across_road+city.vehicle_half_width(car)+.66:
					continue
			var forward_extent := absf(basis.x.dot(direction)) * width + absf(basis.z.dot(direction)) * length
			room = minf(room, maxf(0.0, along - forward_extent - city.vehicle_front_extent(car) - 0.65))
	return room


func _build_collectibles() -> void:
	var medallion := CylinderMesh.new()
	medallion.top_radius = 0.34
	medallion.bottom_radius = 0.34
	medallion.height = 0.13
	medallion.radial_segments = 64
	var metal := ShaderMaterial.new()
	metal.shader = preload("res://scripts/token_brass.gdshader")
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		metal.set_shader_parameter("finish_die_strike",load("res://assets/detail/die_strike.res"))
	for i in TOKENS.size():
		var token := Node3D.new()
		token.position = TOKENS[i]
		add_child(token)
		var spinner := Node3D.new()
		spinner.position.y = 1.0
		token.add_child(spinner)
		var face := MeshInstance3D.new()
		face.mesh = medallion
		face.rotation.x = PI / 2.0
		face.material_override = metal
		spinner.add_child(face)
		for side: float in [-1.0, 1.0]:
			var stamp := city._sign(spinner, "GC\n%02d" % (i + 1), Vector3(0, 0, side * 0.068), 33, Color("ffedd0"))
			stamp.pixel_size = 0.0042
			stamp.outline_size = 4
			stamp.outline_modulate = Color("784c2c")
			stamp.rotation.y = PI if side < 0.0 else 0.0
		var label := Label3D.new()
		label.text = "CITY TOKEN"
		label.position.y = 1.7
		label.font_size = 29
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate = Color("ffcc78")
		token.add_child(label)
		tokens.append(token)

func _update_collectibles(delta: float) -> void:
	for token in tokens:
		if not token.visible:
			continue
		token.get_child(0).rotate_y(delta * 2.2)
		if player.position.distance_squared_to(token.position) <= 4.0:
			token.hide()
			collected += 1
			destination_map.sync_tokens()
			score += 400
			wallet.award("Loose change",35,"coin-%d"%tokens.find(token))
			sound.token(collected)
			if collected == tokens.size():
				score += 1500
				wallet.award("City collector",360,"city-collector")
				message("CITY COLLECTOR +1900 — I Brake for Loose Change sticker unlocked. Press B in a car.", 4.0)
				_save_side_progress()
			else:
				message("CITY TOKEN  %d / %d   +400" % [collected, tokens.size()], 2.1)


func _update_headlights(car: Node3D) -> void:
	vehicle_effects.set_running_lenses(car, city.night)
	var lights := car.get_node_or_null("Headlights") as Node3D
	if lights == null:
		if not city.night:
			return
		lights = Node3D.new()
		lights.name = "Headlights"
		car.add_child(lights)
		for side: float in [-1.0, 1.0]:
			var beam := SpotLight3D.new()
			preload("res://scripts/lamp_mounts.gd").configure(beam,Fleet.design(car),side)
			var power:Vector4=car.get_meta("lamp_power",Vector4.ONE)
			beam.light_energy = 1.55*(power.x if side<.0 else power.y)
			lights.add_child(beam)
	lights.visible = city.night

func _hide_headlights(car: Node3D) -> void:
	depot.release(car)
	if car==nitrous.car:nitrous.cut()
	vehicle_effects.release_driver(car,true)
	_sync_cabin_glass(car, 0.0)
	vehicle_effects.set_running_lenses(car, false)
	vehicle_effects.brake_lamps(car, false)
	vehicle_effects.reverse_lamps(car, false)
	var lights := car.get_node_or_null("Headlights") as Node3D
	if lights != null:
		lights.hide()

func _sync_cabin_glass(car: Node3D, density: float) -> void:
	var glass: MeshInstance3D = car.get_meta("cabin_glass")
	ObjectValues.write(glass, "cabin_density", density)


func _late_marker(point: Vector3, words: String) -> void:
	delivery_marker.get_node("DeliveryBoundary").hide()
	delivery_marker.get_node("DeliveryInnerRing").material_override = city.material(LIME, true)
	var label := delivery_marker.get_node("ObjectiveLabel") as Label3D
	label.modulate = LIME
	label.pixel_size = 0.005
	delivery_marker.position = point
	_marker_text(words)
	delivery_marker.show()

func _build_handoff_bay() -> void:
	var enamel := Color("5b6869")
	var trim := Color("374344")
	var finish: Material = city._street_enamel(enamel)
	for side: float in [-1.0, 1.0]:
		var post := GARAGE + Vector3(side * 3.32, 0, -2.9)
		city.obstacle(city, post, Vector2(0.38, 0.38))
		city.register_camera_prop(city, post + Vector3.UP * 1.43, Vector3(0.38, 2.86, 0.38))
		city._prop_shadow(city, post + Vector3.UP * 0.021, Vector2(0.69, 0.66))
		city.block(city, post + Vector3.UP * 1.43, Vector3(0.38, 2.86, 0.38), enamel).material_override = finish
		for stripe in 3:
			var hazard := trim if stripe == 1 else Color("ca9b52")
			city.block(city, post + Vector3.UP * (0.38 + stripe * 0.14), Vector3(0.392, 0.14, 0.392), hazard, false).material_override = city._street_enamel(hazard)
		city._road_paint(city, GARAGE + Vector3(side * 1.48, 0.028, 0), Vector3(0.11, 0.015, 4.88), city.GOLD)
	city._road_paint(city, GARAGE + Vector3(0, 0.028, -2.39), Vector3(2.92, 0.015, 0.11), city.GOLD)
	var stencil := city._sign(city, "STOP\nKEYS ONLY", GARAGE + Vector3(0, 0.05, -1.72), 36, Color("cfac6f"))
	stencil.rotation.x = -PI * 0.5
	stencil.pixel_size = 0.006
	stencil.outline_size = 0
	var beam := GARAGE + Vector3(0, 2.95, -2.9)
	city.register_camera_prop(city, beam, Vector3(7.02, 0.42, 0.38))
	city.block(city, beam, Vector3(7.02, 0.42, 0.38), enamel).material_override = finish
	var lens := city.block(city, beam + Vector3(0, -0.225, 0), Vector3(2.28, 0.035, 0.22), city.GOLD, false, true)
	var light := SpotLight3D.new()
	light.name = "HandoffBayLight"
	light.position = beam + Vector3(0, -0.27, 0.14)
	light.light_color = Color("ffd399")
	light.light_energy = 2.55
	light.spot_range = 7.0
	light.spot_angle = 46.0
	city.add_child(light)
	light.look_at(GARAGE + Vector3.FORWARD * 0.9)
	var sign := city._sign(city, "FARTIN' MARTIN'S\nGAS  •  OIL  •  AIR FRESHENERS", beam + Vector3.BACK * 0.196, 29, CREAM)
	sign.pixel_size = 0.0042
	city.lettering.mount(sign, 115.0)
	var reverse := city._sign(city, sign.text, beam + Vector3.FORWARD * 0.196, 29, CREAM)
	reverse.rotation.y = PI
	reverse.pixel_size = sign.pixel_size
	city.lettering.mount(reverse, 115.0)
	var day_lens: Material = city.material(Color("a3997c"))
	var night_lens: Material = city.material(city.GOLD, true)
	var set_night := func(night: bool) -> void:
		light.visible = night
		lens.material_override = night_lens if night else day_lens
		sign.shaded = not night
		reverse.shaded = not night
	city.time_changed.connect(set_night)
	set_night.call(city.night)
	handoff_status = city._sign(city, "", beam + Vector3(0, -0.42, 0.21), 28, CREAM)
	handoff_status.pixel_size = 0.0041
	handoff_status.visibility_range_end = 32.0
	handoff_status.hide()

func _handoff_instruction() -> String:
	if not patrol_event:
		return "Drive to the marked garage"
	if heat >= 0.1:
		return "Lose the patrol"
	if current_car == null:
		return "Bring a car"
	if current_car.position.distance_squared_to(GARAGE) >= 3.4 * 3.4:
		return "Pull into the painted bay"
	return "Come to a stop"

func _refresh_handoff_sign() -> void:
	handoff_status.visible = mission >= 9
	if wedding.active and mission == 9:
		handoff_status.text = "LOSE THE PATROL" if heat > 0 else "PARK HERE FOR THE WEDDING"
		handoff_status.modulate = CORAL if heat > 0 else CREAM
		return
	if mission == 10:
		handoff_status.text = "HANDOFF COMPLETE"
		handoff_status.modulate = LIME
	elif mission == 9:
		handoff_status.text = _handoff_instruction().to_upper()
		handoff_status.modulate = CORAL if patrol_event and heat >= 0.1 else CREAM

func _build_survey_boards() -> void:
	var enamel := Color("526a59")
	var trim := Color("293d35")
	for i in SURVEY_POINTS.size():
		var point: Vector3 = SURVEY_POINTS[i]
		var stand := point + Vector3(1.35, 0, -0.30)
		city.obstacle(city, stand, Vector2(0.34, 0.36))
		city.block(city, stand + Vector3.UP * 0.22, Vector3(0.34, 0.13, 0.36), Color("837b68")).material_override = city.park_paving
		city.block(city, stand + Vector3.UP * 0.65, Vector3(0.10, 0.80, 0.10), enamel).material_override = city._street_enamel(enamel)
		var face := Node3D.new()
		city.add_child(face)
		face.position = stand
		face.rotation.y = (point - stand).signed_angle_to(Vector3.BACK, Vector3.DOWN)
		city.block(face, Vector3.UP * 1.045, Vector3(0.78, 0.29, 0.10), enamel).material_override = city._street_enamel(enamel)
		city.block(face, Vector3(0, 1.016, 0.051), Vector3(0.69, 0.099, 0.012), trim).material_override = city._street_enamel(trim)
		var site := city._sign(face, SURVEY_SITES[i], Vector3(0, 1.108, 0.055), 24, CREAM)
		site.pixel_size = 0.0028
		site.outline_size = 0
		var label := city._sign(face, "AIR SURVEY [G]", Vector3(0, 1.016, 0.060), 23, Color("f3cf93"))
		label.pixel_size = 0.0027
		label.outline_size = 0
		survey_boards.append(label)
		_build_survey_lamp(face, trim)
		if SURVEY_SITES[i] == "DUCK POND":
			_build_duck_finial(face)
		if SURVEY_SITES[i] == "BREEZE GARDEN":
			city.block(city, stand + Vector3.UP * 1.51, Vector3(0.056, 0.82, 0.056), enamel).material_override = city._street_enamel(enamel)
			garden_windsock = city.build_windsock(city, stand + Vector3.UP * 1.92, 0.62)
			city.pose_windsock(garden_windsock, wind, game_time)
		if SURVEY_SITES[i] == "FOUNTAIN SQUARE":
			_build_fountain_finial(face)

func _build_survey_lamp(board: Node3D, trim: Color) -> void:
	city.block(board, Vector3(0, 1.195, 0.067), Vector3(0.52, 0.023, 0.10), trim).material_override = city._street_enamel(trim)
	var lamp := SpotLight3D.new()
	lamp.name = "SurveyLamp"
	lamp.position = Vector3(0, 1.18, 0.23)
	lamp.light_color = Color("ffe1ad")
	lamp.light_energy = 0.55
	lamp.spot_range = 0.85
	lamp.spot_angle = 57.0
	board.add_child(lamp)
	lamp.look_at(board.to_global(Vector3(0, 1.05, 0.055)))
	lamp.visible = city.night
	city.time_changed.connect(lamp.set_visible)

func _build_fountain_finial(board: Node3D) -> void:
	var fountain := Node3D.new()
	fountain.name = "FountainFinial"
	fountain.position.y = 1.19
	board.add_child(fountain)
	var bronze := Color("65857e")
	var finish := city._street_enamel(bronze, 0.65, 0.6)
	var basin := CylinderMesh.new()
	basin.top_radius = 0.16
	basin.bottom_radius = 0.07
	basin.height = 0.076
	var bowl := MeshInstance3D.new()
	bowl.mesh = basin
	bowl.scale.z = 0.64
	bowl.position.y = 0.074
	bowl.material_override = finish
	fountain.add_child(bowl)
	city.block(fountain, Vector3.UP * 0.024, Vector3(0.16, 0.048, 0.10), bronze).material_override = finish
	var drop_mesh := SphereMesh.new()
	var water := Color("769eac")
	for offset: Vector2 in [Vector2(-0.082, 0.169), Vector2(0, 0.22), Vector2(0.082, 0.169)]:
		var drop := MeshInstance3D.new()
		drop.mesh = drop_mesh
		drop.position = Vector3(offset.x, offset.y, 0)
		drop.scale = Vector3(0.035, 0.058, 0.022)
		drop.rotation.z = -offset.x * 4.0
		drop.material_override = city._street_enamel(water)
		fountain.add_child(drop)

func _build_duck_finial(board: Node3D) -> void:
	var duck := Node3D.new()
	duck.name = "DuckFinial"
	duck.position.y = 1.19
	board.add_child(duck)
	var bronze := Color("9e7950")
	var patina := city._street_enamel(bronze, 0.65, 0.66)
	city.block(duck, Vector3.UP * 0.012, Vector3(0.32, 0.024, 0.10), bronze).material_override = patina
	var bead := SphereMesh.new()
	for shape: Vector4 in [Vector4(-0.05, 0.095, 0.30, 0.16), Vector4(0.09, 0.20, 0.115, 0.12)]:
		var piece := MeshInstance3D.new()
		piece.mesh = bead
		piece.position = Vector3(shape.x, shape.y, 0)
		piece.scale = Vector3(shape.z, shape.w, 0.10)
		piece.material_override = patina
		duck.add_child(piece)
	city.block(duck, Vector3(0.163, 0.182, 0), Vector3(0.087, 0.030, 0.073), bronze).material_override = patina
	city.block(duck, Vector3(0.109, 0.217, 0.05), Vector3(0.014, 0.014, 0.009), Color("302c22"))

func _refresh_survey_boards() -> void:
	for i in survey_boards.size():
		var filed := i < published_survey_count
		survey_boards[i].text = "SURVEY FILED [G]" if filed else "AIR SURVEY [G]"
		survey_boards[i].modulate = Color("c3e7b2") if filed else Color("f3cf93")

func _build_air_report_board() -> void:
	var enamel := Color("48645d")
	var finish := city._street_enamel(enamel)
	city.obstacle(city, AIR_REPORT_BOARD, Vector2(0.30, 0.79))
	city.block(city, AIR_REPORT_BOARD + Vector3.UP * 0.53, Vector3(0.12, 1.06, 0.12), enamel).material_override = finish
	city.block(city, AIR_REPORT_BOARD + Vector3.UP * 1.08, Vector3(0.09, 0.31, 0.79), enamel).material_override = finish
	var sign := city._sign(city, "AIR QUALITY REPORT", AIR_REPORT_BOARD + Vector3(-0.05, 1.139, 0), 27, CREAM)
	sign.rotation.y = -PI / 2.0
	sign.pixel_size = 0.0028
	sign.outline_size = 0
	var plate := Color("293c38")
	city.block(city, AIR_REPORT_BOARD + Vector3(-0.047, 1.025, 0), Vector3(0.012, 0.115, 0.66), plate).material_override = city._street_enamel(plate)
	air_report_status = city._sign(city, "", AIR_REPORT_BOARD + Vector3(-0.055, 1.025, 0), 25, CREAM)
	air_report_status.rotation.y = sign.rotation.y
	air_report_status.pixel_size = 0.0026
	air_report_status.outline_size = 0
	city.block(city, AIR_REPORT_BOARD + Vector3(-0.088, 1.238, 0), Vector3(0.11, 0.035, 0.61), plate).material_override = city._street_enamel(plate)
	var lamp := SpotLight3D.new()
	lamp.name = "AirReportLamp"
	lamp.position = AIR_REPORT_BOARD + Vector3(-0.23, 1.235, 0)
	lamp.light_color = Color("ffe3ac")
	lamp.light_energy = 0.75
	lamp.spot_range = 0.96
	lamp.spot_angle = 57.0
	city.add_child(lamp)
	lamp.look_at(AIR_REPORT_BOARD + Vector3(-0.04, 1.02, 0))
	lamp.visible = city.night
	city.time_changed.connect(lamp.set_visible)
	air_appeal_seal = Node3D.new()
	air_appeal_seal.position = AIR_REPORT_BOARD + Vector3(-0.057, 1.078, 0.325)
	air_appeal_seal.rotation.y = -PI / 2.0
	city.add_child(air_appeal_seal)
	var seal := CylinderMesh.new()
	seal.top_radius = 0.047
	seal.bottom_radius = 0.047
	seal.height = 0.008
	var disk := MeshInstance3D.new()
	disk.mesh = seal
	disk.rotation.x = PI / 2.0
	disk.material_override = city._street_enamel(Color("9b704b"), 0.45, 0.58)
	air_appeal_seal.add_child(disk)
	var seal_text := city._sign(air_appeal_seal, "FILED", Vector3.BACK * 0.005, 20, Color("2e332c"))
	seal_text.pixel_size = 0.00086
	seal_text.outline_size = 0
	_refresh_air_report_board()

func _refresh_air_report_board() -> void:
	air_appeal_seal.visible = wind_appeal_stage == 3
	var filed := not filed_air_samples.is_empty()
	air_report_status.text = "REPORT FILED [G]" if filed else "PENDING [G]"
	air_report_status.modulate = Color("c3e7b2") if filed else Color("f3cf93")
	match wind_appeal_stage:
		0:
			if published_survey_count == SURVEY_POINTS.size():
				air_report_status.text = "NEW APPEAL [G]"
				air_report_status.modulate = Color("f3cf93")
		2:
			air_report_status.text = "FILE APPEAL [G]"
			air_report_status.modulate = Color("f3cf93")
		3:
			air_report_status.text = "APPEAL FILED [G]"
			air_report_status.modulate = Color("c3e7b2")

func _build_wind_appeal_post() -> void:
	var bay := Node3D.new()
	bay.name = "WindAppealBay"
	bay.position = WIND_APPEAL_CURB
	city.add_child(bay)
	var paint := Color("d5bd82")
	for end: float in [-1.0, 1.0]:
		city._road_paint(bay, Vector3(end * 2.63, 0.008, 0), Vector3(0.09, 0.018, 2.64), paint)
		city._road_paint(bay, Vector3(end * 2.27, 0.009, -1.32), Vector3(0.72, 0.018, 0.09), paint)
	var bay_label := city._sign(bay, "APPEALS", Vector3(0, 0.025, -1.30), 28, paint)
	bay_label.rotation.x = -PI / 2.0
	bay_label.pixel_size = 0.006
	bay_label.outline_size = 0
	var post := WIND_APPEAL_SPOT + Vector3.BACK
	var green := Color("567268")
	var enamel := city._street_enamel(green)
	city.obstacle(city, post, Vector2(0.48, 0.38))
	city.block(city, post + Vector3.UP * 0.50, Vector3(0.11, 1.0, 0.12), green).material_override = enamel
	city.block(city, post + Vector3.UP * 0.94, Vector3(0.70, 0.28, 0.08), green).material_override = enamel
	city.block(city, post + Vector3.UP * 1.32, Vector3(0.054, 0.66, 0.054), green).material_override = enamel
	wind_appeal_sock = city.build_windsock(city, post + Vector3.UP * 1.65, 0.43)
	city.pose_windsock(wind_appeal_sock, wind, game_time)
	wind_appeal_sign = city._sign(city, "", post + Vector3(0, 0.94, -0.045), 24, CREAM)
	wind_appeal_sign.rotation.y = PI
	wind_appeal_sign.pixel_size = 0.0025
	city.block(city, post + Vector3(0, 1.09, -0.075), Vector3(0.55, 0.028, 0.11), green).material_override = enamel
	var mailbox_lamp := SpotLight3D.new()
	mailbox_lamp.name = "WindAppealLamp"
	mailbox_lamp.position = post + Vector3(0, 1.10, -0.25)
	mailbox_lamp.light_color = Color("ffe6b7")
	mailbox_lamp.light_energy = 0.72
	mailbox_lamp.spot_range = 0.95
	mailbox_lamp.spot_angle = 55.0
	city.add_child(mailbox_lamp)
	mailbox_lamp.look_at(post + Vector3(0, 0.88, -0.045))
	mailbox_lamp.visible = city.night
	city.time_changed.connect(mailbox_lamp.set_visible)
	var steel := Color("77726a")
	var holder_finish := city._street_enamel(steel)
	var holder := Node3D.new()
	holder.name = "WindAppealDocumentHolder"
	holder.position = post + Vector3(0, 0.67, -0.031)
	city.add_child(holder)
	city.block(holder, Vector3.ZERO, Vector3(0.27, 0.25, 0.06), steel).material_override = holder_finish
	for side: float in [-1.0, 1.0]:
		city.block(holder, Vector3(side * 0.13, 0.02, -0.055), Vector3(0.022, 0.24, 0.10), steel).material_override = holder_finish
	var hood := city.block(holder, Vector3(0, 0.151, -0.06), Vector3(0.31, 0.026, 0.15), green)
	hood.rotation.x = -0.17
	hood.material_override = enamel
	city.block(holder, Vector3(0, -0.086, -0.077), Vector3(0.27, 0.034, 0.033), steel).material_override = holder_finish
	wind_appeal_copy = Node3D.new()
	wind_appeal_copy.position = post + Vector3(0, 0.70, -0.069)
	wind_appeal_copy.rotation = Vector3(0, PI, 0.07)
	city.add_child(wind_appeal_copy)
	var page := city.block(wind_appeal_copy, Vector3.ZERO, Vector3(0.199, 0.202, 0.009), Color("e3d5b3"), false)
	page.material_override = city.newsprint
	var heading := city._sign(wind_appeal_copy, "FORM W-IND", Vector3(0, 0.067, 0.006), 19, Color("392d22"))
	heading.pixel_size = 0.0012
	heading.outline_size = 0
	var stamp := city._sign(wind_appeal_copy, "URGENT\nISH", Vector3(0, -0.013, 0.006), 24, Color("913f36"))
	stamp.pixel_size = 0.0018
	stamp.outline_size = 0
	_refresh_wind_appeal_post()

func _refresh_wind_appeal_post() -> void:
	var status: String = ["COPY PENDING [G]", "COLLECT COPY [G]", "COPY CHECKED OUT [G]", "APPEAL FILED [G]"][wind_appeal_stage]
	wind_appeal_sign.text = "WIND APPEALS\n" + status
	wind_appeal_copy.visible = wind_appeal_stage == 1
	if carried_appeal_copy != null:
		carried_appeal_copy.visible = wind_appeal_stage == 2
		if not carried_appeal_copy.visible:
			appeal_copy_stride = 0.0
			carried_appeal_copy.rotation.z = -0.19

func _update_appeal_copy_motion(distance: float, delta: float) -> void:
	if not carried_appeal_copy.visible:
		return
	appeal_copy_stride = fposmod(appeal_copy_stride + distance * 7.0, TAU)
	var effort := clampf(distance / maxf(delta * 5.0, 0.001), 0.0, 1.0)
	var tilt := -0.19 + sin(appeal_copy_stride) * 0.13 * effort
	carried_appeal_copy.rotation.z = lerpf(carried_appeal_copy.rotation.z, tilt, 1.0 - exp(-14.0 * delta))

func wind_appeal_target() -> Vector3:
	return WIND_APPEAL_SPOT if wind_appeal_stage == 1 else AIR_REPORT_ACCESS

func wind_appeal_objective() -> String:
	return ["Read the downtown notice", "Collect the South Gas City field copy", "File the copy downtown", "Complete"][wind_appeal_stage]

func _advance_wind_appeal() -> bool:
	if current_car != null or published_survey_count < SURVEY_POINTS.size() or wind_appeal_stage == 3:
		return false
	var target := wind_appeal_target()
	if player.position.distance_squared_to(target) >= 0.65 or not _street_visible(player.position, target, 0.15):
		return false
	wind_appeal_stage += 1
	_refresh_wind_appeal_post()
	_refresh_air_report_board()
	match wind_appeal_stage:
		1:
			message("THE WIND APPEAL\nFountain Square's air has appealed. Check the field copy on South Gas City's outer sidewalk.", 6.0)
		2:
			city.flash_interaction("WindAppealPickupCue", "FIELD COPY COLLECTED", WIND_APPEAL_SPOT + Vector3(0, 1.34, 0.65), CREAM)
			sound.cue(true)
			message("FIELD COPY COLLECTED\nThe wind refused to sign. It did turn every page. Return to Downtown to file it.", 6.0)
		3:
			score += 600
			wallet.award("Wind appeal",155,"wind-appeal")
			city.flash_interaction("WindAppealFiledCue", "APPEAL FILED  +600", AIR_REPORT_ACCESS + Vector3(0.64, 1.38, 0), Color("cef0ab"))
			sound.cue(true)
			radio.queue_bulletin("CITY DESK: The wind won its appeal. Asked for comment, it blew past our reporter.")
			message("WIND APPEAL FILED  +600\nDecision upheld. The air is free to go wherever it was going anyway.\nCLEARED TO DRIFT sticker unlocked. Press B in a car.", 6.0)
	if wind_appeal_stage < 3:
		destination_map._set_pin(WIND_APPEAL, wind_appeal_target())
	elif destination_map.destination_name == WIND_APPEAL:
		destination_map._set_pin("", Vector3.INF)
	_save_side_progress()
	return true

func _update_late_missions() -> void:
	_refresh_handoff_sign()
	if mission == 7 and current_car == null and player.position.distance_to(delivery_marker.position) < 2.8:
		var finding: String = SURVEY_NOTES[survey_index]
		survey_index += 1
		published_survey_count = maxi(published_survey_count, survey_index)
		_refresh_survey_boards()
		_refresh_air_report_board()
		_save_side_progress()
		score += 300
		sound.cue(true)
		if survey_index < SURVEY_POINTS.size():
			_late_marker(SURVEY_POINTS[survey_index], SURVEY_SITES[survey_index])
			message("%s  +300" % finding, 3.5)
		else:
			mission = 8
			wallet.award("Park survey",210,"classic-7")
			delivery_marker.hide()
			var follow_up := "\nNew appeal at the Downtown Air Quality Report board." if wind_appeal_stage == 0 else ""
			message("%s  +300\nSURVEY COMPLETE — refill to start the Night Shift.%s" % [finding, follow_up], 5.5)
	if mission != 9 or current_car == null:
		return
	var distance := current_car.position.distance_to(GARAGE)
	if distance <= 34.0 and not patrol_event:
		patrol_event = true
		heat = maxf(heat, 2.0)
		route_timer = 0.0
		message("PATROL ALERT — lose them before parking at the garage.", 4.0)
		_refresh_handoff_sign()
		return
	var speed: float = current_car.get_meta("speed", 0.0)
	if patrol_event and distance < 3.4 and heat < 0.1 and absf(speed) <= 2.0:
		mission = 10
		campaign.finish("classic")
		campaign_completed = true
		score += 2600
		wallet.award("Garage handoff",625,"classic-9")
		delivery_marker.hide()
		sound.cue(true)
		message("GARAGE HANDOFF COMPLETE   •   Survey delivered\nPress B in a car for the Keys Only sticker.", 5.0)
		_save_side_progress()
		_refresh_handoff_sign()




func _street_reply(person: Node3D, action: String) -> void:
	if wedding.call_left > 0.0 or dash.active:
		return
	var words: String = street.reply(self, person, action)
	if not words.is_empty():
		var spoken:float=game_interface.overheard(street.speaker(person).to_upper(), words,person)
		if spoken<=0. and person.has_meta("portrait"):
			person.get_meta("portrait").listener.speak(words,clampf(words.length()/20.,1.8,2.8))
		if action == "fart" and person.has_meta("clothing"):
			var cloth: ShaderMaterial = person.get_meta("clothing")
			if person.has_meta("grimace_motion"):
				var last_motion:Tween=person.get_meta("grimace_motion")
				if last_motion and last_motion.is_valid():last_motion.kill()
			var motion:=person.create_tween()
			person.set_meta("grimace_motion",motion)
			motion.tween_method(func(value: float) -> void: cloth.set_shader_parameter("grimace",value), 1.0, 0.0, 1.25)

func _reaction(person: Node3D, words: String, grimace := false) -> float:
	if grimace:
		if game_time < float(get_meta("next_quip", 0.0)):
			return 0.0
		set_meta("next_quip", game_time + 1.4)
	var caption:=person.get_node_or_null("ReactionCaption") as Label3D
	if not caption:
		caption=Label3D.new()
		caption.name="ReactionCaption"
		caption.font_size=38
		caption.outline_size=8
		caption.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		caption.width=540.
		caption.visibility_range_end=19.
		if city.forward_lighting.active:city.lettering.filter_label(caption)
		person.add_child(caption)
	else:
		clear_reaction(person)
	caption.position.y=2.35
	caption.text=words
	caption.pixel_size=.0058
	caption.modulate=CREAM
	caption.show()
	var fade:=caption.create_tween()
	caption.set_meta("fade",fade)
	var spoken:float=sound.voices.nearby(self,"RESIDENT",words,person)
	var reading_time := maxf(spoken,clampf(words.length() / 22.0, 1.8, 3.4))
	if spoken<=0. and person.has_meta("portrait"):
		person.get_meta("portrait").listener.speak(words,reading_time)
	var fade_time := 0.35
	var clothing: ShaderMaterial = person.get_meta("clothing", null) if person.has_meta("clothing") else null
	fade.tween_interval(reading_time)
	if clothing != null:
		clothing.set_shader_parameter("grimace", 1.0 if grimace else 0.0)
		if grimace:
			fade.parallel().tween_method(func(weight: float) -> void: clothing.set_shader_parameter("grimace", weight), 1.0, 0.0, 1.1)
	fade.tween_property(caption, "modulate:a", 0.0, fade_time)
	fade.tween_callback(caption.hide)
	return reading_time + fade_time

func clear_reaction(person:Node3D)->void:
	preload("res://scripts/witness_call.gd").clear(person)
	if person.has_meta("portrait"):
		var face:MeshInstance3D=person.get_meta("portrait")
		face.listener.reset(face)
	var caption:=person.get_node_or_null("ReactionCaption") as Label3D
	if caption:
		var fade:Tween=caption.get_meta("fade")
		if fade and fade.is_valid():fade.kill()
		caption.hide()
	if person.has_meta("grimace_motion"):
		var motion:Tween=person.get_meta("grimace_motion")
		if motion and motion.is_valid():motion.kill()
		person.remove_meta("grimace_motion")
	if person.has_meta("clothing"):
		person.get_meta("clothing").set_shader_parameter("grimace",0.)


func abandon_inspection() -> void:
	if inspection_time <= 0.0:
		return
	inspection_time = 0.0
	inspection_index = 0
	_refresh_inspection_sockets()
	delivery_marker.hide()
	message("INSPECTION WITHDRAWN — pick Air inspection on the map to retry.", 3.2)

func _update_inspection(delta: float) -> void:
	if inspection_time <= 0.0:
		return
	inspection_time = maxf(0.0, inspection_time - delta)
	if inspection_time == 0.0:
		_refresh_inspection_sockets()
		delivery_marker.hide()
		message("INSPECTION EXPIRED — report says 'inconclusive, yet personal.'", 3.0)

func _inspection_toot() -> void:
	if inspection_time <= 0.0 or current_car != null or player.position.distance_to(delivery_marker.position) > 3.5:
		return
	if not _street_visible(player.position, delivery_marker.position, 0.16):
		message("SAMPLE BLOCKED — the wall has declined to forward your paperwork.", 2.8)
		return
	inspection_index += 1
	score += 450
	if inspection_index == INSPECTION_STOPS.size():
		var elapsed := maxf(0.01, INSPECTION_LIMIT - inspection_time)
		var first_pass := inspection_best == 0.0
		var record := first_pass or elapsed < inspection_best
		inspection_time = 0.0
		delivery_marker.hide()
		score += 1750
		wallet.award("Inspection",420)
		if record:
			inspection_best = elapsed
			_save_side_progress()
		var result := "Air Quality Is Relative sticker unlocked. Press B in a car." if first_pass else "The city has declared air a renewable grievance."
		message("INSPECTION PASSED · %.1fs%s\n%s" % [elapsed, " · NEW BEST" if record else "", result], 4.5)
	else:
		_mark_inspection_stop()
		message("%s  +450" % INSPECTION_NOTES[inspection_index - 1], 2.8)
	_refresh_inspection_sockets()

func _mark_inspection_stop() -> void:
	_late_marker(INSPECTION_STOPS[inspection_index], "AIR SAMPLE %02d\nF ON FOOT" % (inspection_index + 1))

func _build_inspection_sockets() -> void:
	var rim := TorusMesh.new()
	rim.inner_radius = 0.34
	rim.outer_radius = 0.43
	var lid := CylinderMesh.new()
	lid.top_radius = 0.36
	lid.bottom_radius = 0.36
	lid.height = 0.018
	var steel := Color("576661")
	var alloy: Material = city._street_enamel(steel, 0.61, 0.61)
	var recess := Color("252c2b")
	var recess_finish: Material = city._street_enamel(recess, 0.54, 0.24)
	var paint := Color("d7c58d")
	for i in INSPECTION_STOPS.size():
		var point: Vector3 = INSPECTION_STOPS[i]
		var height := 0.024 if i == 1 or i == 2 else 0.168
		var socket := MeshInstance3D.new()
		socket.mesh = lid
		socket.position = point + Vector3.UP * height
		socket.material_override = alloy
		city.add_child(socket)
		var ring := MeshInstance3D.new()
		ring.mesh = rim
		ring.position = socket.position
		ring.scale.y = 0.24
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		city.add_child(ring)
		inspection_sockets.append(ring)
		for slot in range(-2, 3):
			var width := 0.36 - absf(slot) * 0.036
			city.block(city, socket.position + Vector3(0, 0.010, slot * 0.074), Vector3(width, 0.003, 0.020), recess, false).material_override = recess_finish
		for side: float in [-1.0, 1.0]:
			city.block(city, socket.position + Vector3(side * 0.268, 0.011, 0), Vector3(0.038, 0.005, 0.038), recess, false).material_override = recess_finish
			city._road_paint(city, point + Vector3(side * 0.55, height - 0.001, 0), Vector3(0.054, 0.004, 0.60), paint)
		var stencil := city._sign(city, "AIR %02d\nNO SOUP" % (i + 1), point + Vector3(0, height + 0.008, 0.67), 28, paint)
		stencil.rotation.x = -PI * 0.5
		stencil.pixel_size = 0.004
		stencil.outline_size = 0
		stencil.visibility_range_end = 12.0
	_refresh_inspection_sockets()

func _refresh_inspection_sockets() -> void:
	for i in inspection_sockets.size():
		var active := inspection_time > 0.0 and i == inspection_index
		var sampled := inspection_time > 0.0 and i < inspection_index
		var color := LIME if active else (Color("64bcb4") if sampled else Color("6d785e"))
		inspection_sockets[i].material_override = city.material(color, active or sampled)




func _build_reviews() -> void:
	postcard_handoff = city._sign(self, "EVENTUALLY EXPRESS\nHAND OVER POSTCARD [G]", POSTCARD_DROP + Vector3.UP * 1.48, 30, CREAM)
	postcard_handoff.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	postcard_handoff.pixel_size = 0.004
	postcard_handoff.visibility_range_end = 11.0
	postcard_handoff.hide()
	delivered_postcard = Node3D.new()
	delivered_postcard.position = Vector3(0, 0.083, 0.009)
	delivered_postcard.rotation.x = -0.23
	city.get_node("LastStopUmbrellas/PostcardHolder").add_child(delivered_postcard)
	city.block(delivered_postcard, Vector3.ZERO, Vector3(0.20, 0.13, 0.007), Color("e8d9b0"), false)
	var stamp := city.block(delivered_postcard, Vector3(0.064, 0.035, 0.005), Vector3(0.039, 0.038, 0.002), Color("a45d51"), false)
	stamp.rotation.z = 0.15
	for tower in 5:
		var rooftop: float = [0.018, 0.029, 0.023, 0.035, 0.016][tower]
		city.block(delivered_postcard, Vector3(-0.079 + tower * 0.032, -0.044 + rooftop * 0.5, 0.005),
			Vector3(0.024, rooftop, 0.002), Color("69827b"), false)
	for stroke in 3:
		var mark := city.block(delivered_postcard, Vector3(0.058, 0.026 + stroke * 0.009, 0.008),
			Vector3(0.071, 0.002, 0.001), Color("654941"), false)
		mark.rotation.z = -0.12
	var heading := city._sign(delivered_postcard, "WISH YOU\nWERE HERE", Vector3(-0.019, -0.008, 0.006), 25, NAVY)
	heading.pixel_size = 0.00082
	heading.outline_size = 0
	_refresh_postcard_display()
	bench_prompt = city._sign(self, "READ PLAQUE  [G]", Vector3.ZERO, 30, Color("e9cf9c"))
	bench_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bench_prompt.pixel_size = 0.004
	bench_prompt.hide()
	garden_talk_prompt = city._sign(self, "TALK [G / L1]", Vector3.ZERO, 29, CREAM)
	garden_talk_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	garden_talk_prompt.pixel_size = 0.0038
	garden_talk_prompt.hide()
	var badge_mesh := QuadMesh.new()
	badge_mesh.size = Vector2(0.38, 0.38)
	var badge_material := StandardMaterial3D.new()
	badge_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	badge_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	badge_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for point: Vector3 in REVIEW_SPOTS:
		var sign := Label3D.new()
		sign.position = point + Vector3.UP * 1.8
		review_signs[point] = sign
		if point == city.comedy_club.CURB + Vector3.FORWARD:
			city.comedy_club.street_review_marker = sign
		sign.font_size = 35
		sign.pixel_size = 0.007
		sign.outline_size = 8
		sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sign.visibility_range_end = 20.0
		add_child(sign)
		var badge := MeshInstance3D.new()
		badge.name = "ReviewBadge"
		badge.mesh = badge_mesh
		badge.position = Vector3.DOWN * 0.44
		badge.visibility_range_end = sign.visibility_range_end
		badge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		badge.material_override = badge_material.duplicate()
		sign.add_child(badge)
		_refresh_review(point)

func _refresh_review(point: Vector3) -> void:
	var sign: Label3D = review_signs[point]
	var read := reviewed.has(point)
	var caption: String = REVIEW_SPOTS[point]
	var venue := caption.get_slice(" — ", 0)
	var action := "✓  REVIEW READ  [G]" if read else "★  READ REVIEW  [G]"
	sign.text = "%s\n%s" % [venue, action]
	sign.modulate = Color("9db6aa") if read else Color("ffc777")
	var badge: MeshInstance3D = sign.get_node("ReviewBadge")
	var badge_material: StandardMaterial3D = badge.material_override
	badge_material.albedo_texture = preload("res://assets/review_read.svg") if read else preload("res://assets/review_unread.svg")

func _animate_review_reward(point: Vector3) -> void:
	var sign: Label3D = review_signs[point]
	var badge: MeshInstance3D = sign.get_node("ReviewBadge")
	badge.scale = Vector3.ONE * 1.45
	var reward := city._sign(self, "+250", badge.global_position + Vector3.UP * 0.15, 36, Color("ffc777"))
	reward.name = "ReviewReward"
	reward.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	reward.pixel_size = 0.005
	var animation := reward.create_tween().set_parallel()
	animation.tween_property(badge, "scale", Vector3.ONE, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	animation.tween_property(reward, "position:y", reward.position.y + 0.85, 0.75)
	animation.tween_property(reward, "modulate:a", 0.0, 0.40).set_delay(0.35)
	animation.chain().tween_callback(reward.queue_free)

func _build_seed_packet() -> void:
	var bay := Node3D.new()
	bay.name = "SeedPickupBay"
	bay.position = city.wishing_curb
	city.add_child(bay)
	var paint := Color("b4c38f")
	for end: float in [-1.0, 1.0]:
		city._road_paint(bay, Vector3(0, 0.008, end * 2.60), Vector3(2.60, 0.018, 0.085), paint)
		city._road_paint(bay, Vector3(1.30, 0.009, end * 2.23), Vector3(0.085, 0.018, 0.74), paint)
	var marking := city._sign(bay, "PARKS", Vector3(0, 0.025, -2.08), 26, paint)
	marking.rotation.x = -PI / 2.0
	marking.pixel_size = 0.0055
	marking.outline_size = 0
	var stand := seed_errand_target() + Vector3.BACK * 0.92
	var green := Color("50614d")
	city.obstacle(city, stand, Vector2(0.32, 0.24))
	city.block(city, stand + Vector3.UP * 0.38, Vector3(0.08, 0.76, 0.08), green).material_override = city._street_enamel(green)
	city.block(city, stand + Vector3.UP * 0.76, Vector3(0.32, 0.03, 0.24), green).material_override = city._street_enamel(green)
	var canopy := Node3D.new()
	canopy.name = "SeedStandCanopy"
	canopy.position = stand
	city.add_child(canopy)
	var metal := city._street_enamel(green, 0.48, 0.40)
	for side: float in [-0.14, 0.14]:
		city.block(canopy, Vector3(side, 0.935, 0.085), Vector3(0.027, 0.36, 0.027), green).material_override = metal
	var roof := city.block(canopy, Vector3(0, 1.115, -0.024), Vector3(0.39, 0.035, 0.32), green)
	roof.rotation.x = -0.12
	roof.material_override = metal
	var trim_color := Color("303c34")
	var trim := city._street_enamel(trim_color, 0.62, 0.26)
	for edge: float in [-0.184, 0.184]:
		city.block(roof, Vector3(edge, -0.006, 0), Vector3(0.022, 0.03, 0.324), trim_color).material_override = trim
	city.block(canopy, Vector3(0, 1.084, -0.13), Vector3(0.122, 0.031, 0.069), trim_color).material_override = trim
	var lens := StandardMaterial3D.new()
	lens.albedo_color = Color("e7d5b4")
	lens.roughness = 0.38
	lens.emission = Color("ffc771")
	lens.emission_energy_multiplier = 0.6
	lens.emission_enabled = city.night
	city.block(canopy, Vector3(0, 1.065, -0.13), Vector3(0.104, 0.014, 0.051), CREAM).material_override = lens
	var lamp := SpotLight3D.new()
	lamp.name = "SeedStandLamp"
	lamp.position = Vector3(0, 1.065, -0.147)
	lamp.light_color = Color("ffe2a8")
	lamp.light_energy = 0.47
	lamp.spot_range = 0.75
	lamp.spot_angle = 42.0
	canopy.add_child(lamp)
	lamp.look_at(stand + Vector3(0, 0.72, -0.064))
	lamp.visible = city.night
	city.time_changed.connect(lamp.set_visible)
	city.time_changed.connect(func(is_night: bool) -> void: lens.emission_enabled = is_night)
	var face := Color("35463b")
	city.block(city, stand + Vector3(0, 0.59, -0.09), Vector3(0.42, 0.112, 0.045), face).material_override = city._street_enamel(face)
	seed_stand_status = city._sign(city, "", stand + Vector3(0, 0.59, -0.116), 23, CREAM)
	seed_stand_status.rotation.y = PI
	seed_stand_status.pixel_size = 0.0021
	seed_stand_status.outline_size = 0
	var plaque := city.block(canopy, Vector3(0, 0.454, -0.06), Vector3(0.35, 0.10, 0.018), face)
	plaque.material_override = metal
	var motto := city._sign(canopy, "NO CASH VALUE\nSOME SLUG VALUE", Vector3(0, 0.454, -0.071), 22, CREAM)
	motto.rotation.y = PI
	motto.pixel_size = 0.00165
	motto.outline_size = 0
	seed_packet = Node3D.new()
	seed_packet.position = stand + Vector3.UP * 0.89
	seed_packet.rotation.y = PI
	city.add_child(seed_packet)
	city.block(seed_packet, Vector3.ZERO, Vector3(0.18, 0.21, 0.018), CREAM).material_override = city.newsprint
	var label := city._sign(seed_packet, "SEEDS\nPENDING [G]", Vector3.BACK * 0.012, 23, NAVY)
	label.pixel_size = 0.00135
	label.outline_size = 0
	_refresh_seed_packet()

func _refresh_seed_packet() -> void:
	seed_packet.visible = seed_errand_stage == 0 and field_guide.size() == city.garden_plant_labels.size()
	seed_stand_status.text = ["FIELD GUIDE REQUIRED", "SEEDS IN TRANSIT", "SEEDS DELIVERED"][seed_errand_stage]
	if seed_packet.visible:
		seed_stand_status.text = "COLLECT SEEDS [G]"
	seed_stand_status.modulate = Color("c3e7b2") if seed_errand_stage == 2 else CREAM
	city.delivered_poppy.visible = seed_errand_stage == 2
	if carried_seed_packet != null:
		carried_seed_packet.visible = seed_errand_stage == 1

func seed_errand_target() -> Vector3:
	return city.poppy_spot if seed_errand_stage >= 1 else _seed_pickup_spot()

func _seed_pickup_spot() -> Vector3:
	return city.wishing_spot + Vector3.BACK * 1.2

func seed_errand_objective() -> String:
	return ["Collect seeds at Breeze Garden", "Deliver seeds to Fountain Square", "Complete · Revisit the planter"][seed_errand_stage]

func _advance_seed_errand() -> bool:
	if current_car != null or seed_errand_stage >= 2 or field_guide.size() != city.garden_plant_labels.size():
		return false
	var target := seed_errand_target()
	if player.position.distance_squared_to(target) >= 0.49 or not _street_visible(player.position, target, 0.15):
		return false
	if seed_errand_stage == 1 and city.poppy_planter_overlaps(player.position, 0.42):
		message("Step toward the Appeal Poppy label to leave room for the planter.", 3.0)
		return true
	seed_errand_stage += 1
	_refresh_seed_packet()
	if seed_errand_stage == 1:
		destination_map._set_pin(SEED_ERRAND, seed_errand_target())
		city.flash_interaction("SeedPickupCue", "SEEDS COLLECTED", seed_packet.position + Vector3.UP * 0.42, CREAM)
		message("PENDING GERMINATION\nTake these seeds to the Appeal Poppy label at Fountain Square. The packet has already requested an extension.", 6.0)
	else:
		score += 500
		city.flash_interaction("SeedDeliveryCue", "PLANTED  +500", city.delivered_poppy.global_position + Vector3.UP * 0.55, Color("cef0ab"))
		radio.queue_bulletin("PARKS DESK: Three Appeal Poppies have taken root at Fountain Square. The weeds have requested a continuance.")
		if destination_map.destination_name == SEED_ERRAND:
			destination_map._set_pin("", Vector3.INF)
		message("SEEDS DELIVERED  +500\nApplication planted. Please allow six to eight weeds.", 6.0)
	sound.cue(true)
	_save_side_progress()
	return true

func _fail_quiet_park_test(reason: String) -> void:
	quiet_test_remaining = 0.0
	game_interface.update_quiet_test(0.0, QUIET_TEST_DURATION)
	city.quiet_park_trial_sign.text = "RETAKE THE QUIET TEST [G]"
	message("QUIET TEST FAILED · " + reason, 4.0)

func _update_quiet_park_test(delta: float) -> void:
	if quiet_test_remaining <= 0.0:
		return
	var center := Vector3(103.5, 0, 103.5)
	var offset := (player.position - center).abs()
	if current_car != null or maxf(offset.x, offset.z) > 7.0:
		_fail_quiet_park_test("Leaving quietly still counts as leaving.")
		return
	var previous_seconds := ceili(quiet_test_remaining)
	quiet_test_remaining = maxf(0.0, quiet_test_remaining - delta)
	game_interface.update_quiet_test(quiet_test_remaining, QUIET_TEST_DURATION)
	if quiet_test_remaining == 0.0:
		quiet_test_passed = true
		score += 250
		sound.cue(true)
		city.quiet_park_trial_sign.text = "CERTIFICATE PRINTED QUIETLY"
		destination_map.sync_quiet_park()
		message("CERTIFIED QUIET  +250 · Your certificate will arrive in an unmarked whisper.\nI BRAKE QUIETLY sticker unlocked. Press B in a car.", 6.0)
		radio.queue_bulletin("PARKS DESK: Someone passed the quiet test. We won't be making a fuss about it.")
		_save_side_progress()
	elif ceili(quiet_test_remaining) != previous_seconds:
		city.quiet_park_trial_sign.text = "QUIET TEST · %d SECONDS" % ceili(quiet_test_remaining)

func read_review() -> void:
	if lunch.interact():return
	if current_car == null and player.position.distance_squared_to(city.OVERLOOK_VIEWER) < 0.56 and _street_visible(player.position, city.OVERLOOK_VIEWER, 0.15):
		photo_mode.open_overlook(self)
		return
	if current_car == null and player.position.distance_squared_to(city.OVERLOOK_READER) < 0.65 and _street_visible(player.position, city.OVERLOOK_READER, 0.15):
		var notice := "LAST BREEZE OVERLOOK · VIEWING PERMIT\nThe skyline may be admired for up to five minutes. After that, please file a loitering extension."
		if city.wet:
			notice += "\nUnder rain rules, anything you can't see is still technically on the tour."
		message(notice, 6.0)
		return
	if current_car == null:
		if player.position.distance_squared_to(city.TERRACE_MAIL_READER) < 0.49 and _street_visible(player.position, city.TERRACE_MAIL_READER, 0.15):
			_open_terrace_airmail()
			return
		if player.position.distance_squared_to(city.NORTH_TERRACE_READER) < 0.64 and _street_visible(player.position, city.NORTH_TERRACE_READER, 0.15):
			var advisory := "Hold on to hats, receipts, and any opinions you aren't prepared to lose."
			if city.wet:
				advisory = "Umbrellas turned inside out may be returned to their original mood at the Echo Station."
			message("NORTH WIND TERRACE · VISITOR ADVISORY\n" + advisory, 5.0)
			return
		if player.position.distance_squared_to(city.ECHO_STATION_READER) < 0.49 and _street_visible(player.position, city.ECHO_STATION_READER, 0.15):
			echo_sample_taps = ECHO_SAMPLE_TAPS[next_echo_reply]
			var interval: float = sound.echo_test(next_echo_reply, echo_sample_taps)
			city.pulse_echo_station(echo_sample_taps, interval)
			message("MUNICIPAL ECHO STATION\n" + ECHO_REPLIES[next_echo_reply], 5.0)
			next_echo_reply = (next_echo_reply + 1) % ECHO_REPLIES.size()
			return
		if player.position.distance_squared_to(city.ECHO_CALIBRATION_READER) < 0.49 and _street_visible(player.position, city.ECHO_CALIBRATION_READER, 0.15):
			_open_echo_calibration()
			return
		if player.position.distance_squared_to(city.HUSHWEED_READER) < 0.36 and _street_visible(player.position, city.HUSHWEED_READER, 0.15):
			var note := "Thrives on awkward silences. Overwatering may cause polite applause."
			if city.wet:
				note = "The flowers enjoy the rain. They're just being very quiet about it."
			message("HUSHWEED · PARK GARDENER'S NOTE\n" + note, 5.0)
			return
		if player.position.distance_squared_to(city.QUIET_PARK_TRIAL) < 0.49 and _street_visible(player.position, city.QUIET_PARK_TRIAL, 0.15):
			if quiet_test_passed:
				message("CERTIFIED QUIET · The city asks that you celebrate internally.", 3.0)
			elif quiet_test_remaining <= 0.0:
				quiet_test_remaining = QUIET_TEST_DURATION
				game_interface.update_quiet_test(quiet_test_remaining, QUIET_TEST_DURATION)
				city.quiet_park_trial_sign.text = "QUIET TEST · %d SECONDS" % int(QUIET_TEST_DURATION)
				message("QUIET TEST · Stay in the park for %d seconds without tooting." % int(QUIET_TEST_DURATION), 4.0)
			return
		if player.position.distance_squared_to(city.QUIET_PARK_READER) < 0.49 and _street_visible(player.position, city.QUIET_PARK_READER, 0.15):
			var dedication := "The city observed a minute of silence. The muffler made it to forty-seven seconds."
			if city.wet:
				dedication += "\nRain is exempt from the noise ordinance. Puddles are on probation."
			message("THE UNKNOWN MUFFLER · DEDICATION\n" + dedication, 6.0)
			return
		if player.position.distance_squared_to(FORECAST_OFFICE_READER) <= 0.36 and _street_visible(player.position, FORECAST_OFFICE_READER, 0.12):
			var outlook := "Dry through tomorrow. Clouds may appeal by noon."
			if city.wet:
				outlook = "Rain until further notice. The notice is currently drying."
			if clean_deliveries.has(FORECAST_ROUTE):
				outlook += "\nTomorrow arrived sealed. Please open it in the morning."
			message("NORTH FORECAST OFFICE · PUBLIC OUTLOOK\n" + outlook, 6.0)
			return
		if player.position.distance_squared_to(CLOTHESLINE_READER) <= 0.36 and _street_visible(player.position, CLOTHESLINE_READER, 0.12):
			var notice := "Maximum two socks per resident. Unmatched socks count as dependents."
			if city.wet:
				notice = "Line closed for drying. The rain is welcome to hang up its own laundry."
			if clean_deliveries.has(LAUNDRY_ROUTE):
				notice += "\nYour hamper passed inspection. One sock has appealed the result."
			message("PUBLIC CLOTHESLINE · NOTICE\n" + notice, 6.0)
			return
		var reader := REFUND_POLICY_SPOT
		if player.position.distance_squared_to(reader) <= 0.36 and _street_visible(player.position, reader, 0.12):
			var policy := "Allow three to five business breezes. Keep the original air in its original packaging."
			if city.wet:
				policy += "\nWet receipts must be hung out to dry. The clothesline is awaiting a permit."
			else:
				policy += "\nFeed air receipts into the slot one at a thyme. Herbs are considered packing material."
			if clean_deliveries.has(RETURN_ROUTE):
				policy += "\nYour refund is pending. The clerk is waiting for the wind to sign."
			message("REFUND OFFICE · RETURN POLICY\n" + policy, 6.0)
			return
	if _advance_wind_appeal():
		return
	if _advance_seed_errand():
		return
	if current_car == null and player.position.distance_squared_to(_seed_pickup_spot()) < 0.49 and _street_visible(player.position, _seed_pickup_spot(), 0.15):
		var notice: String = [
			"Read the three Public Gardens Field Guide labels to qualify for a seed packet.",
			"The seeds are signed out. If you're holding them, please proceed to Fountain Square.",
			"Seeds delivered to Fountain Square. The stand has been promoted to a waiting room."
		][seed_errand_stage]
		message("BREEZE GARDEN · SEED STAND\n" + notice, 5.5)
		return
	if current_car == null:
		for at: Vector3 in city.garden_plant_labels:
			if player.position.distance_squared_to(at) < 0.49 and _street_visible(player.position, at, 0.15):
				var entry: String = city.garden_plant_labels[at]
				if at == city.poppy_spot and seed_errand_stage == 2:
					entry += "\n" + PLANTING_RECEIPT
				if not field_guide.has(at):
					field_guide[at] = true
					city.mark_plant_logged(at, true)
					var complete := field_guide.size() == city.garden_plant_labels.size()
					_refresh_seed_packet()
					var reward := 350 if complete else 100
					score += reward
					sound.cue(true)
					var plant_sign: Label3D = city.garden_plant_signs[at]
					var cue := "FIELD GUIDE COMPLETE" if complete else "PLANT LOGGED"
					city.flash_interaction("FieldGuideLogCue", "%s  +%d" % [cue, reward], plant_sign.global_position + Vector3(0.1, 0.25, 0), Color("cef0ab"))
					entry += "\nFIELD GUIDE COMPLETE  +350 · Certified to look at plants.\nCERTIFIED PLANT LOOKER sticker unlocked. Press B in a car." if complete else "\nFIELD GUIDE  %d/%d  +100" % [field_guide.size(), city.garden_plant_labels.size()]
					if complete and seed_errand_stage == 0:
						entry += "\nPending Germination is available in Destinations."
					if complete and read_fountain_ordinances.size() == city.fountain_notices.size():
						entry += "\nLICENSED TO LOITER sticker unlocked. The benches have been notified."
					destination_map.sync_field_guide()
					_save_side_progress()
				else:
					entry += "\nGROUNDSKEEPER'S NOTE · " + city.garden_field_notes[at]
				message(entry, 5.5)
				return
	if current_car == null and player.position.distance_squared_to(city.wishing_spot) < 0.60 and _street_visible(player.position, city.wishing_spot, 0.15):
		if spare_breeze_stage == 1:
			spare_breeze_stage = 2
			_refresh_spare_breeze()
			if destination_map.destination_name == destination_map.SPARE_BREEZE:
				destination_map._set_pin("", Vector3.INF)
			score += 250
			sound.cue(true)
			city.flash_interaction("SpareBreezeDeliveryCue", "BREEZE DELIVERED  +250", city.wishing_spot + Vector3.UP, CREAM)
			radio.queue_bulletin("PARKS DESK: Breeze Garden has received an emergency shipment of air. The city says it will reimburse the postage, but only if the envelope is still inflated.")
			_save_side_progress()
			message("SPARE BREEZE DELIVERED  +250\nThe fountain is back on speaking terms with the wind.\nAIR DELIVERED FLAT sticker unlocked. Press B in a car.", 6.0)
			return
		city.toss_wishing_coin(next_fountain_wish)
		var reply: String = FOUNTAIN_WISHES[next_fountain_wish]
		if not supervisor_wish_filed and read_fountain_ordinances.size() == city.fountain_notices.size():
			supervisor_wish_filed = true
			reply = "Puddle Supervisor, your wish has been fast-tracked. The duck has moved it to the top of the same pile."
			city.flash_interaction("SupervisorWishCue", "PRIORITY WISH FILED", city.wishing_spot + Vector3(-0.9, 1.05, 0), Color("f4da9b"))
		else:
			next_fountain_wish = (next_fountain_wish + 1) % FOUNTAIN_WISHES.size()
			if fountain_wishes_filed < FOUNTAIN_WISHES.size():
				fountain_wishes_filed += 1
				if fountain_wishes_filed == FOUNTAIN_WISHES.size():
					score += 350
					sound.cue(true)
					reply += "\nCLAIMS BOOK FULL +350 · The duck stamps it PENDING FOREVER."
				else:
					reply += "\nWISHES FILED  %d / %d" % [fountain_wishes_filed, FOUNTAIN_WISHES.size()]
				_refresh_wishing_ledger()
				_save_side_progress()
		if city.wet:
			reply += "\nRain delay. The fountain is processing walk-ins."
		if city.night:
			reply += "\nAfter-hours deposit. A night clerk will dream about it."
		message("BREEZE GARDEN · WISHING FOUNTAIN\n" + reply, 5.0)
		return
	if current_car == null:
		for at: Vector3 in city.fountain_notices:
			if player.position.distance_squared_to(at) < 0.60 and _street_visible(player.position, at, 0.15):
				var progress := ""
				if not read_fountain_ordinances.has(at):
					read_fountain_ordinances[at] = true
					city.mark_fountain_ordinance(at, true)
					destination_map.sync_fountain_ordinances()
					var complete := read_fountain_ordinances.size() == city.fountain_notices.size()
					score += 400 if complete else 100
					sound.cue(true)
					progress = "\nALL THREE FOUND  +400 · You are now qualified to supervise a puddle.\nPUDDLE SUPERVISOR sticker unlocked. Press B in a car." if complete else "\nFOUNTAIN ORDINANCES  %d/3  +100" % read_fountain_ordinances.size()
					if complete:
						radio.queue_bulletin("PARKS DESK: Gas City has certified a new puddle supervisor. The fountains have asked who supervises the supervisor.")
						if field_guide.size() == city.garden_plant_labels.size():
							progress += "\nLICENSED TO LOITER sticker unlocked. The benches have been notified."
					var plaque: Label3D = city.fountain_notice_labels[at]
					var stamp := "PUDDLE SUPERVISOR  +400" if complete else "ORDINANCE FILED  +100"
					city.flash_interaction("FountainOrdinanceStamp", stamp, plaque.global_position + Vector3(0, 0.34, 0.20), Color("cef0ab"))
					_save_side_progress()
					var ordinance := city.FOUNTAIN_ORDINANCES.find(city.fountain_notices[at])
					var reply: String = city.FOUNTAIN_ORDINANCE_REPLIES[ordinance]
					if ordinance == 0:
						city.flash_interaction("DuckExemptionCue", reply, Vector3.UP * 0.35, CREAM, city.pond_duck, 1.65)
					else:
						city.flash_interaction("FountainOrdinanceReply", reply, plaque.global_position + Vector3(0, 0.63, 0.20), CREAM, null, 1.65)
				message("PUBLIC GARDENS · FOUNTAIN ORDINANCE\n" + str(city.fountain_notices[at]) + progress, 5.5)
				return
	if current_car == null and player.position.distance_squared_to(WIND_APPEAL_SPOT) < 0.65 and _street_visible(player.position, WIND_APPEAL_SPOT, 0.15):
		var notice: String = [
			"Field copies are released after the Park Survey. Please hold all gusts until then.",
			"Field copy ready.",
			"Your field copy is due downtown. Do not return it to the wind.",
			"Case closed. The windsock will continue to monitor the situation from both sides."
		][wind_appeal_stage]
		message("SOUTH GAS CITY · WIND APPEALS\n" + notice, 5.5)
		return
	if current_car == null:
		for i in SURVEY_POINTS.size():
			var point: Vector3 = SURVEY_POINTS[i]
			if player.position.distance_squared_to(point) < 0.65 and _street_visible(player.position, point, 0.15):
				var finding: String = SURVEY_NOTES[i] if i < published_survey_count else SURVEY_SITES[i] + " — Survey pending. Please leave the air where you found it."
				message(finding, 5.5)
				return
	if current_car == null and player.position.distance_squared_to(AIR_REPORT_ACCESS) < 0.65 and _street_visible(player.position, AIR_REPORT_ACCESS, 0.15):
		var report := "DOWNTOWN AIR QUALITY · PUBLIC COPY"
		if filed_air_samples.is_empty():
			report += "\nPending. Please refrain from making your own findings."
		for sample_index: int in filed_air_samples:
			report += "\n%s — %s" % [SAMPLE_ROLES[sample_index], SAMPLE_FINDINGS[sample_index]]
		if wind_appeal_stage == 3:
			report += "\nAppeal filed. The air was released on its own recognizance."
		message(report, 8.0)
		return
	if current_car == null and _read_drain_report():
		return
	if current_car == null and air_miles.read_claim_notice(self, player.position):
		return
	if current_car == null and air_miles.read_plant_log(self, player.position):
		return
	if current_car == null and _read_evening_draft():
		return
	if current_car == null and city.museum.collect_loan(player.position):
		return
	if fragile_air.interact(self, current_car):
		return
	if current_car == null and city.breeze_market.interact(self, player.position):
		return
	if current_car == null and city.freight_yard.interact(self, player.position):
		return
	if current_car == null and city.lost_found.interact(self, player.position):
		if city.lost_found.step < 0:
			destination_map.finish_lost_property()
		return
	if city.parking_exam.interact(self, current_car):
		return
	if current_car == null and city.parking_exam.inspect_meter(self, player.position):
		return
	if city.drive_through.interact(self, current_car):
		return
	if city.repair_bay.interact(self, current_car):
		return
	if current_car == null and city.public_art.visit(self, player.position):
		return
	if current_car == null and city.transit.interact(self, player.position):
		return
	if air_miles.interact(self, current_car):
		return
	if current_car != null and city.slalom.try_start(current_car):
		return
	if current_car == null and city.comedy_club.perform(self, player.position):
		return
	if current_car == null and city.comedy_club.open_bill(self, player.position):
		return
	if current_car == null and city.park_notices.read(self, player.position):
		return
	if current_car == null and city.museum.visit(player.position):
		return
	if current_car == null and player.position.distance_squared_to(city.NORTH_POST_NOTICE) <= 0.33 and _street_visible(player.position, city.NORTH_POST_NOTICE, 0.15):
		if postcard_state == 0:
			postcard_state = 1
			_refresh_postcard_display()
			city.flash_postcard_pickup()
			sound.cue(true)
			destination_map._set_pin(POSTCARD_DELIVERY, POSTCARD_DROP)
			_save_side_progress()
		message("NORTH EDGE POST · COLLECTION NOTICE\nLetters picked up eventually. Postcards may leave whenever they feel ready." + ("\nTake this one to Last Stop Umbrellas." if postcard_state == 1 else ""), 6.0)
		return
	if current_car == null and postcard_state != 0 and player.position.distance_squared_to(POSTCARD_DROP) <= 0.56 and _street_visible(player.position, POSTCARD_DROP, 0.15):
		if postcard_state == 2:
			message("POSTCARD FROM NORTH EDGE\nWish you were here. If you're reading this, travel time has officially beaten postage.\n" + _umbrella_warranty_clause(), 6.0)
			return
		postcard_state = 2
		_refresh_postcard_display()
		city.flash_postcard_delivery()
		score += 450
		sound.cue(true)
		if destination_map.destination_name == POSTCARD_DELIVERY:
			destination_map._set_pin("", Vector3.INF)
		message("EVENTUALLY EXPRESS  +450\nThe postcard says it wishes you were here. The umbrella stand says you already are.\nPOSTED EVENTUALLY sticker unlocked. Press B in a car.", 6.0)
		_save_side_progress()
		return
	if current_car == null and player.position.distance_squared_to(city.PALLET_NOTICE) <= 0.36 and _street_visible(player.position, city.PALLET_NOTICE, 0.15):
		message("WEST YARD CLASSIFIEDS\nSingle pallet seeks long-term lifting partner. Must be able to pick me up.", 5.0)
		return
	if current_car == null and player.position.distance_squared_to(city.PALLET_RETURNS) <= 0.36 and _street_visible(player.position, city.PALLET_RETURNS, 0.15):
		message("WEST YARD RETURNS\nWe accept pallets with emotional baggage. Please remove any actual baggage first.", 5.0)
		return
	var point := _nearby_review()
	if point != Vector3.INF:
		var caption: String = REVIEW_SPOTS[point]
		if not reviewed.has(point):
			reviewed[point] = true
			_refresh_review(point)
			_animate_review_reward(point)
			destination_map.sync_reviews()
			score += 250
			sound.cue(true)
			if reviewed.size() == REVIEW_SPOTS.size():
				if not critic_reward_earned:
					score += 1000
					critic_reward_earned = true
					caption += "\n+1,000 — Public Nuisance Critic sticker unlocked. Press B in a car."
				else:
					caption += "\nAll local reviews collected."
			_save_side_progress()
		message(caption, 6.0)
		return
	if current_car == null and _read_bench_plaque():
		return
	if current_car == null and _read_shop_notice():
		return
	if current_car == null and player.position.distance_squared_to(city.UMBRELLA_WARRANTY_SPOT) <= 0.81 and _street_visible(player.position, city.UMBRELLA_WARRANTY_SPOT, 0.15):
		message("LAST STOP UMBRELLAS · WARRANTY\n" + _umbrella_warranty_clause(), 5.0)
		return
	if current_car == null and _talk_to_garden_visitor():
		return
	if _read_spare_breeze_tag():
		return
	message("Read a review at a gold star, a bench plaque, or an Evening Draft rack.", 2.2)

func _read_shop_notice() -> bool:
	for at: Vector3 in city.shop_notices:
		if player.position.distance_squared_to(at) <= 0.49 and _street_visible(player.position, at, 0.15):
			var notice: String = city.shop_notices[at]
			var shop := notice.get_slice(" · ", 0)
			if not read_shop_notices.has(shop):
				read_shop_notices[shop] = true
				score += 50
				var total: int = city.shop_notice_locations.size()
				if read_shop_notices.size() == total:
					score += 500
					notice += "\nWINDOW SHOPPER COMPLETE +550 — You never had to buy anything.\nI READ THE FINE PRINT sticker unlocked. Press B in a car."
				else:
					notice += "\nWINDOW SHOPPER  %d/%d  +50" % [read_shop_notices.size(), total]
				destination_map.sync_shop_notices()
				_save_side_progress()
			message(notice, 6.0)
			return true
	return false

func _umbrella_warranty_clause() -> String:
	var clause := "Today's rainfall has been classified as weather. Keep your receipt dry." if city.wet else "Warranty void if opened indoors, outdoors, or while considering either."
	if city.night:
		clause += "\nAfter-hours claims may be submitted to the nearest puddle."
	return clause

func _readable_roof_tag() -> Label3D:
	if current_car != null:
		return null
	for wagon in roof_tags:
		if not wagon.visible or absf(wagon.get_meta("speed", 0.0)) > 0.25:
			continue
		var reader := wagon.to_local(player.global_position)
		if absf(reader.x) > 1.25 or reader.z < 2.18 or reader.z > 3.55:
			continue
		var tag_approach := wagon.to_global(Vector3(0, reader.y, 2.30))
		if not _street_visible(player.global_position, tag_approach, 0.15):
			continue
		return roof_tags[wagon]
	return null

func _update_roof_tags() -> void:
	var readable := _readable_roof_tag()
	for label: Label3D in roof_tags.values():
		var words := "SPARE BREEZE\nREAD TAG [G]" if label == readable else "SPARE BREEZE"
		if label.text != words:
			label.text = words

func _read_spare_breeze_tag() -> bool:
	if _readable_roof_tag() == null:
		return false
	var advice := "Emergency fresh air. Open downwind. Contents may have settled into a light draft."
	if city.wet:
		advice = "If the breeze gets wet, hang it out to dry in a different breeze."
	if spare_breeze_stage == 0:
		spare_breeze_stage = 1
		_refresh_spare_breeze()
		advice += "\nSample collected. Take it to the Breeze Garden wishing fountain and press G on foot."
		destination_map._set_pin(destination_map.SPARE_BREEZE, city.wishing_spot)
		_save_side_progress()
	elif spare_breeze_stage == 1:
		advice += "\nSample in transit to the Breeze Garden wishing fountain."
	else:
		advice += "\nDelivery acknowledged. Please give the bag a moment to catch its breath."
	message("SPARE BREEZE · ROOF BAG\n" + advice, 5.0)
	return true

func _refresh_wishing_ledger() -> void:
	var count := "FILED %02d / %02d" % [fountain_wishes_filed, FOUNTAIN_WISHES.size()]
	city.wishing_ledger.text = "CLAIMS BOOK\n" + count if fountain_wishes_filed < FOUNTAIN_WISHES.size() else "CLAIMS BOOK CLOSED\nPENDING FOREVER"

func _refresh_spare_breeze() -> void:
	carried_spare_breeze.visible = spare_breeze_stage == 1
	delivered_spare_breeze.visible = spare_breeze_stage == 2
	city.wishing_sign.text = "DELIVER AIR [G]" if spare_breeze_stage == 1 else "MAKE A WISH [G]"

func _nearby_garden_visitor() -> Node3D:
	var nearest: Node3D
	var best := 2.2 * 2.2
	for visitor: Node3D in people:
		if not visitor.visible or injuries.is_active(visitor) or not visitor.has_meta("garden_greeting") or visitor.get_meta("flee", 0.0) > 0.0:
			continue
		var gap := player.position.distance_squared_to(visitor.position)
		if gap < best and _street_visible(player.position, visitor.position, 0.15):
			best = gap
			nearest = visitor
	return nearest

func _update_garden_talk_prompt() -> void:
	if current_car != null or bench_prompt.visible:
		return
	var visitor := _nearby_garden_visitor()
	if visitor != null and (not visitor.has_node("ReactionCaption") or not visitor.get_node("ReactionCaption").visible):
		garden_talk_prompt.position = visitor.position + Vector3.UP * 2.14
		garden_talk_prompt.show()

func _talk_to_garden_visitor() -> bool:
	var nearest := _nearby_garden_visitor()
	if nearest == null:
		return false
	garden_talk_prompt.hide()
	var greeting_key := "garden_greeting"
	if city.wet and wind.length_squared() > 0.40:
		greeting_key = "garden_gust_greeting"
	elif city.wet:
		greeting_key = "garden_rain_greeting"
	elif seed_errand_stage == 2 and nearest.has_meta("garden_planted_greeting"):
		greeting_key = "garden_planted_greeting"
	elif city.night:
		greeting_key = "garden_night_greeting"
	elif nearest.has_meta("garden_supervisor_greeting") and read_fountain_ordinances.size() == city.fountain_notices.size() and not nearest.get_meta("garden_heard_supervisor", false):
		greeting_key = "garden_supervisor_greeting"
		nearest.set_meta("garden_heard_supervisor", true)
	elif city.golden_hour:
		greeting_key = "garden_sunset_greeting"
	else:
		if nearest.get_meta("garden_heard_intro", false):
			greeting_key = "garden_followup"
		nearest.set_meta("garden_heard_intro", greeting_key == "garden_greeting")
	var caption_duration := _reaction(nearest, str(nearest.get_meta(greeting_key)))
	nearest.set_meta("garden_talk_until", game_time + caption_duration)
	return true

func _open_terrace_airmail() -> void:
	if terrace_mail_flying:
		message("PAPER AIR MAIL · The letter is still arguing with the wind.", 3.0)
		return
	var dial: String = city.terrace_wind_label.text
	game_interface.open_choice("PAPER AIR MAIL", "Wind %s. Aim for the brass ring." % dial, [
		"Aim left (west)", "Aim straight", "Aim right (east)"
	], 1, _launch_terrace_letter)

func _launch_terrace_letter(option: int) -> void:
	var aim := float(option - 1) * 1.45
	var crosswind := wind.x * 2.95
	var landing: Vector3 = city.TERRACE_MAIL_LANDING + Vector3.RIGHT * (aim + crosswind)
	var launch: Vector3 = city.TERRACE_MAIL_LANDING + Vector3(0, 1.10, 6.0)
	var letter := _build_terrace_paper_plane(launch)
	city.terrace_airmail_ring.material_override = city.terrace_airmail_brass
	terrace_mail_flying = true
	var flight := create_tween()
	flight.tween_method(func(t: float) -> void:
		letter.position = launch.lerp(landing, t) + Vector3.UP * sin(PI * t) * 1.12
		letter.position.x += crosswind * (t * t - t)
		var heading := -atan2(aim + 2.0 * crosswind * t, 6.0)
		letter.rotation = Vector3(0.23 - t * 0.47, heading, sin(t * TAU) * 0.30)
	, 0.0, 1.0, 1.75)
	flight.tween_callback(func() -> void:
		terrace_mail_flying = false
		var delivered: bool = absf(aim + crosswind) <= city.TERRACE_MAIL_RING_RADIUS
		city.show_terrace_airmail_result(landing, delivered)
		if not delivered:
			message("PAPER AIR MAIL · Missed the ring. The wind marked it 'wrong address.'", 4.0)
		elif not terrace_mail_sent:
			terrace_mail_sent = true
			score += 400
			sound.cue(true)
			message("AIR MAIL DELIVERED  +400 · Your letter arrived without an envelope or an excuse.", 5.0)
			_save_side_progress()
		else:
			message("AIR MAIL DELIVERED · The wind stamped it 'already received.'", 4.0)
	)
	flight.tween_interval(0.8)
	flight.tween_callback(letter.queue_free)

func _build_terrace_paper_plane(launch: Vector3) -> MeshInstance3D:
	var letter := MeshInstance3D.new()
	letter.name = "TerracePaperPlane"
	letter.position = launch
	letter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mesh := ArrayMesh.new()
	for side: float in [-1.0, 1.0]:
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var nose := Vector3(0, 0.015, -0.34)
		var wing := Vector3(side * 0.29, 0.062, 0.21)
		var tail := Vector3(side * 0.021, -0.014, 0.16)
		for vertex: Vector3 in [nose, wing, tail, nose, tail, wing]:
			surface.add_vertex(vertex)
		surface.generate_normals()
		surface.set_material(city.material(CREAM if side < 0.0 else CREAM.darkened(0.13)))
		surface.commit(mesh)
	letter.mesh = mesh
	add_child(letter)
	return letter

func _open_echo_calibration() -> void:
	if echo_calibrated:
		message("ECHO CALIBRATION FILED · Retesting only repeats the paperwork.", 4.0)
	elif echo_sample_taps == 0:
		message("ECHO CALIBRATION · Request a test at the speaker first. Count the tones or the flashes.", 5.0)
	else:
		game_interface.open_choice("ECHO CALIBRATION", "How many tones or flashes were in the last test?", [
			"One", "Two", "Three", "Four"
		], 0, _file_echo_calibration)

func _file_echo_calibration(answer: int) -> void:
	if echo_calibrated:
		return
	if answer + 1 != echo_sample_taps:
		message("REPORT RETURNED · Count the last test. The city sends a different sample each time.", 4.5)
		return
	echo_calibrated = true
	score += 300
	sound.cue(true)
	city.echo_calibration_sign.text = "CALIBRATION\nFILED"
	message("ECHO CALIBRATION FILED  +300 · %d tones received. Accounting will reimburse %d." % [echo_sample_taps, echo_sample_taps - 1], 5.0)
	_save_side_progress()

func _refresh_postcard_display() -> void:
	postcard_handoff.visible = postcard_state == 1
	delivered_postcard.visible = postcard_state == 2
	city.postcard_status_plate.text = ["POSTCARD READY [G]", "POSTCARD IN TRANSIT", "DELIVERY CONFIRMED"][postcard_state]

func _read_bench_plaque() -> bool:
	var nearest := _nearby_bench_plaque()
	if nearest == Vector3.INF:
		return false
	message("BENCH PLAQUE\n" + city.bench_plaques[nearest], 4.0)
	return true

func _update_ordinance_reading_ring() -> void:
	var at := destination_map.destination
	if drains_inspected >= city.DRAIN_INSPECTIONS.size():
		var ring: MeshInstance3D = city.active_drain_ring
		ring.visible = current_car == null and destination_map.destination_name in city.DRAIN_FOLLOW_UP_TITLES
		if ring.visible:
			ring.position = at + Vector3.UP * 0.04
	ordinance_reading_ring.visible = current_car == null and destination_map.destination_name == destination_map.FOUNTAIN_ORDINANCES and player.position.distance_squared_to(at) < 12.0 * 12.0
	if ordinance_reading_ring.visible:
		ordinance_reading_ring.position = at + Vector3.UP * 0.159

func _update_bench_prompt() -> void:
	if current_car != null:
		return
	var spot := _nearby_bench_plaque()
	if spot != Vector3.INF:
		bench_prompt.position = spot + Vector3(0, 1.23, -0.45)
		bench_prompt.show()

func _nearby_bench_plaque() -> Vector3:
	var nearest := Vector3.INF
	var best_distance := 0.81
	for spot: Vector3 in city.bench_plaques:
		var distance := player.position.distance_squared_to(spot)
		if distance <= best_distance and _street_visible(player.position, spot, 0.15):
			nearest = spot
			best_distance = distance
	return nearest

func _nearby_review() -> Vector3:
	var nearest := Vector3.INF
	var best_distance := 16.0
	for point: Vector3 in REVIEW_SPOTS:
		var distance := player.position.distance_squared_to(point)
		if distance <= best_distance and _street_visible(player.position, point, 0.15):
			nearest = point
			best_distance = distance
	return nearest

func _read_drain_report() -> bool:
	for i in city.DRAIN_INSPECTIONS.size():
		var point: Vector3 = city.DRAIN_INSPECTIONS[i]
		if player.position.distance_squared_to(point) > 1.0 or not _street_visible(player.position, point):
			continue
		if drains_inspected >= city.DRAIN_INSPECTIONS.size():
			message(DRAIN_BULLETIN + "\n" + DRAIN_FOLLOW_UPS[i], 6.0)
			return true
		if i > drains_inspected:
			var next_stop: Vector3 = city.DRAIN_INSPECTIONS[drains_inspected]
			message("PUBLIC WORKS — The forms are numbered for a reason.\nInspect drain %d at %s first." % [drains_inspected + 1, city.intersection_name(next_stop)], 4.0)
			return true
		var report: String = DRAIN_REPORTS[i]
		if i == drains_inspected:
			drains_inspected += 1
			city.update_drain_markers(drains_inspected)
			destination_map.sync_drain_inspection()
			city.flash_drain_report(i)
			sound.cue(true)
			if drains_inspected == city.DRAIN_INSPECTIONS.size():
				score += 650
				radio.queue_bulletin("PUBLIC WORKS: The drain inspector has filed a final report. The city is bracing for an appeal from the chowder.")
				report += "\nINSPECTION COMPLETE  +650\nNo Soup in the Drain sticker unlocked. Press B in a car.\nThree follow-up notices are now in Destinations."
			_save_side_progress()
		if drains_inspected < city.DRAIN_INSPECTIONS.size():
			var next_stop: Vector3 = city.DRAIN_INSPECTIONS[drains_inspected]
			report += "\nNEXT · %s" % city.intersection_name(next_stop)
		message("PUBLIC WORKS  %d/%d\n%s" % [drains_inspected, city.DRAIN_INSPECTIONS.size(), report], 7.0 if drains_inspected == city.DRAIN_INSPECTIONS.size() else 5.0)
		return true
	return false

func draft_article(edition: int) -> String:
	var article: Array = city.DRAFT_EDITIONS[edition]
	return "%s\n%s\nISSUE %02d / %02d" % [String(article[0]).replace("\n", " "), article[1], edition + 1, city.DRAFT_EDITIONS.size()]

func has_draft_sticker() -> bool:
	return draft_editions.size() >= 12

func _read_evening_draft() -> bool:
	for spot: Vector3 in city.draft_reading_spots:
		if player.position.distance_squared_to(spot) > 0.42 or not _street_visible(player.position, spot, 0.12):
			continue
		var edition: int = city.draft_reading_spots[spot]
		var caption := draft_article(edition)
		if not draft_editions.has(edition):
			var had_sticker := has_draft_sticker()
			draft_editions[edition] = true
			city.update_draft_prompts(draft_editions)
			destination_map.sync_draft()
			var complete := draft_editions.size() == city.DRAFT_EDITIONS.size()
			var got_second_sticker := draft_editions.size() == city.DRAFT_STICKER_ISSUES
			if complete:
				radio.queue_bulletin("THE EVENING DRAFT: A reader has collected every issue. Our circulation department would like to meet its entire audience.")
			var reward := 1200 if complete else (850 if got_second_sticker else 150)
			score += reward
			caption += "\nTHE EVENING DRAFT  %d/%d  +%d" % [draft_editions.size(), city.DRAFT_EDITIONS.size(), reward]
			if not had_sticker and has_draft_sticker():
				caption += "\nFIT TO AIR OUT sticker unlocked. Press B in a car."
			if got_second_sticker:
				caption += "\nALL THE NEWS THAT FARTS sticker unlocked. Press B in a car."
			sound.cue(true)
			_save_side_progress()
		message(caption, 6.0)
		return true
	return false




func _update_news() -> void:
	# No unrelated ticker across a phone call, radio skit or live objective.
	if current_car or radio.on_air() or campaign.live or message_time>.0 or pursuit.active or (game_interface.local_timer and game_interface.local_timer.is_valid()):
		news_strip.text=""
		return
	if mission==10 and not campaign_completed:return
	if not NEWS.has(mission) or news_seen.has(mission):
		return
	news_seen[mission] = true
	news_strip.text = NEWS[mission]
	news_strip.modulate.a = 1.0
	var ticker := news_strip.create_tween()
	if news_strip.has_meta("ticker"):
		var previous: Tween = news_strip.get_meta("ticker")
		previous.kill()
	news_strip.set_meta("ticker", ticker)
	ticker.tween_interval(7.0)
	ticker.tween_property(news_strip, "modulate:a", 0.0, 0.8)








func _damage_replay_cargo(reason: String) -> bool:
	if replay_crates_intact and mission == 10 and delivery_time > 0.0 and replay_cargo != null and replay_cargo.get_parent() == current_car:
		replay_crates_intact = false
		replay_cargo_wood.set_shader_parameter("damage", 0.85)
		replay_cargo.rotation.z = 0.13
		replay_cargo.get_node("DamageStamp").show()
		if replay_delivery == SILENCE_ROUTE:
			_refresh_delivery_boundary(delivery_index == ROUTES[SILENCE_ROUTE].points.size() - 1)
		message("CARGO DAMAGED · +500 BONUS LOST\n" + reason, 3.5)
		return true
	return false

func _report_impact(speed: float, motion: Vector3, stopped_at: Vector3) -> void:
	city.transit.report_impact(current_car)
	var cargo_damaged := _damage_replay_cargo("Check the straps on the roof.")
	if impact_cooldown > 0.0:
		return
	impact_cooldown = 1.1
	var strength := clampf((speed - 5.0) / 20.0, 0.0, 1.0)
	camera_shake = 0.16 + strength * 0.31
	var direction := motion.normalized()
	_impact_sparks(stopped_at + Vector3.UP * 0.48, -direction)
	wedding.impact()
	if not cargo_damaged and not wedding.active and not pursuit.active and message_time<=.0 and not radio.on_air() and game_time>=next_claim and not campaign.race.active:
		next_claim=game_time+30.
		message(INSURANCE_NOTICES[hit_count % INSURANCE_NOTICES.size()], 2.25)
	air_miles.penalty(self, 10.0, air_miles.CRASH_LINES[air_miles.fare_index])
	fragile_air.impact(self, strength)
	hit_count += 1

func _impact_sparks(at: Vector3, away: Vector3) -> void:
	vehicle_effects.spark_shower(at,away,camera.quaternion)

func _clear_lane() -> void:
	var from := current_car.position
	var forward := -current_car.global_basis.z
	for walker in people:
		if injuries.is_active(walker):
			continue
		var side := current_car.global_basis.x
		var delta := walker.position - from
		if float(walker.get_meta("flee", 0.0)) <= 0.0 and delta.length_squared() < 144.0 and forward.dot(delta) > 0.0 and absf(side.dot(delta)) < 2.3:
			walker.set_meta("flee", 2.8)
			walker.set_meta("flee_direction", side if side.dot(delta) >= 0.0 else -side)

func honk() -> void:
	if wedding.intercept("H"):
		return
	if current_car != null:street_guide.horn(self)
	if current_car == null or horn_cooldown > 0.0:
		return
	if current_car.has_meta("patrol") and depot.toggle():
		horn_cooldown=.26
		return
	horn_cooldown = 1.25
	sound.horn(current_car)
	city.shopfronts.dill.call_out(current_car.position,true)
	radio.answer(self,true)
	island_traffic.coast.ask(self)
	immersion.echo.ask(self)
	if campaign.bonus.version:campaign.bonus.toot_back()
	if campaign.copies.active:campaign.copies.horn()
	if tax.active:tax.horn()
	if lunch.active:lunch.horn()
	if replay_delivery == SILENCE_ROUTE and _damage_replay_cargo("The silence has left the crate."):
		return
	var from := current_car.position
	var bay_offset: Vector3 = (from - city.QUIET_PARK_CURB).abs()
	if bay_offset.x <= city.QUIET_PARK_BAY_HALF_SIZE.x and bay_offset.z <= city.QUIET_PARK_BAY_HALF_SIZE.y:
		var warning: String = QUIET_PARK_HORN_WARNINGS[quiet_park_honk_count]
		quiet_park_honk_count = (quiet_park_honk_count + 1) % QUIET_PARK_HORN_WARNINGS.size()
		message("QUIET PARK NOISE WARNING\n" + warning, 4.0)
		if quiet_park_ranger.get_meta("flee", 0.0) <= 0.0:
			quiet_park_ranger.set_meta("garden_talk_until", game_time + _reaction(quiet_park_ranger, warning))
		return
	var forward := -current_car.transform.basis.z
	var nearest: Node3D
	var distance := 81.0
	_clear_lane()
	for person in people:
		if injuries.is_active(person):
			continue
		var offset := person.position - from
		var gap := offset.length_squared()
		if gap < distance and forward.dot(offset.normalized()) > 0.37 and _street_visible(from, person.position):
			nearest = person
			distance = gap
	if nearest != null:
		_street_reply(nearest, "horn")

		return
	for car in traffic:
		if rollovers.is_active(car):
			continue
		var offset := car.position - from
		if offset.length_squared() < 100.0 and forward.dot(offset.normalized()) > 0.60 and _street_visible(from, car.position):
			_street_reply(car, "driver")
			return







const SIDE_SAVE := "user://side-progress.cfg"
var side_save_timer := 2.0
var saved_side_progress: Dictionary = {}
var saved_minute := city.START_MINUTE

func _side_progress() -> Dictionary:
	var found: Array[int] = []
	for i in tokens.size():
		if not tokens[i].visible:
			found.append(i)
	var stickers := {}
	var liveries := {}
	for car in cars:
		var index: int = car.get_meta("sticker", -1)
		if index >= 0:
			stickers[car.get_meta("registration_id")] = index
		if car.has_meta("custom_livery"):
			liveries[car.get_meta("registration_id")] = car.get_meta("custom_livery")
	return {
		"stickers": stickers,
		"quiet_test_passed": quiet_test_passed,
		"echo_calibrated": echo_calibrated,
		"terrace_mail_sent": terrace_mail_sent,
		"liveries": liveries,
		"cosmetic_inspection": city.repair_bay.inspection_complete,
		"campaign_completed": campaign_completed,
		"filed_air_samples": filed_air_samples.duplicate(),
		"published_survey_count": published_survey_count,
		"read_fountain_ordinances": read_fountain_ordinances.keys(),
		"field_guide": field_guide.keys(),
		"shop_notices": read_shop_notices.keys(),
		"seed_errand_stage": seed_errand_stage,
		"spare_breeze_stage": spare_breeze_stage,
		"fountain_wishes_filed": fountain_wishes_filed,
		"wind_appeal_stage": wind_appeal_stage,
		"inspection_best": inspection_best,
		"delivery_bests": delivery_bests.duplicate(),
		"wet_delivery_bests": wet_delivery_bests.duplicate(),
		"replay_best_splits": replay_best_splits.duplicate(),
		"clean_deliveries": clean_deliveries.keys(),
		"tokens": found,
		"reviews": reviewed.keys(),
		"critic_reward_earned": critic_reward_earned,
		"drains_inspected": drains_inspected,
		"draft_editions": draft_editions.keys(),
		"notices": city.park_notices.filed.keys(),
		"orders": city.drive_through.ordered.keys(),
		"museum": city.museum.completed,
		"museum_loans": city.museum.loan_complete,
		"museum_loan_index": city.museum.loan_index,
		"museum_quiz_step": city.museum.quiz_step,
		"comedy": city.comedy_club.scored,
		"comedy_line": city.comedy_club.line,
		"comedy_show_slot": city.comedy_club.encore_sets,
		"comedy_transit_set_completed": city.comedy_club.transit_set_completed,
		"art": city.public_art.credited,
		"parking": city.parking_exam.passed,
		"reverse_parking": city.parking_exam.reverse_passed,
		"parking_meter_checks": city.parking_exam.meter_checks,
		"market": city.breeze_market.completed,
		"market_order": city.breeze_market.order,
		"market_started": city.breeze_market.active,
		"postcard_delivery": postcard_state,
		"market_delivery": city.breeze_market.delivery_state,
		"freight": city.freight_yard.finished,
		"freight_manifests": city.freight_yard.scanned.keys(),
		"freight_rechecking": city.freight_yard.rechecking,
		"freight_recheck_complete": city.freight_yard.recheck_complete,
		"freight_certificate": city.freight_yard.certificate_stamped,
		"freight_silence_audit": city.freight_yard.silence_audit,
		"freight_fan_service": city.freight_yard.fan_service,
		"lost_found": city.lost_found.paid,
		"lost_found_step": city.lost_found.step,
		"photos": photo_tour.index,
		"crates": fragile_air.delivered,
		"rides": air_miles.completed,
		"best_fare": air_miles.best_fare,
		"air_miles_route_records": air_miles.fare_records.duplicate(),
		"earned_smooth_tip": air_miles.earned_smooth_tip,
		"courier_best_ms": city.transit.best_ms,
		"courier_wet_best_ms": city.transit.wet_best_ms,
		"transit_notices": city.transit.notices_logged,
		"slalom_dry": city.slalom.best,
		"slalom_wet": city.slalom.wet_best
	}

func _save_side_progress(leaving := false) -> void:
	if tootorial:return
	var values := _side_progress()
	var minute := int(city.clock_minutes)
	# Save time on a regular save, at the hour or on exit. Do not rewrite
	# the activities file every time the clock label changes.
	var clock_due := minute != saved_minute if leaving else minute / 60 != saved_minute / 60
	if values == saved_side_progress and not clock_due:
		return
	var file := ConfigFile.new()
	file.set_value("activities", "minute", minute)
	for key in values:
		file.set_value("activities", key, values[key])
	if file.save(SIDE_SAVE) == OK:
		saved_side_progress = values
		saved_minute = minute

func _load_side_progress() -> void:
	var file := ConfigFile.new()
	if file.load(SIDE_SAVE) == OK:
		var minute: Variant = file.get_value("activities", "minute", city.START_MINUTE)
		if minute is int and minute >= 0 and minute < 1440:
			saved_minute = minute
			city.set_clock(minute)
		quiet_test_passed = file.get_value("activities", "quiet_test_passed", false) == true
		if quiet_test_passed:
			city.quiet_park_trial_sign.text = "CERTIFICATE PRINTED QUIETLY"
		echo_calibrated = file.get_value("activities", "echo_calibrated", false) == true
		if echo_calibrated:
			city.echo_calibration_sign.text = "CALIBRATION\nFILED"
		terrace_mail_sent = file.get_value("activities", "terrace_mail_sent", false) == true
		var saved_seed_stage: Variant = file.get_value("activities", "seed_errand_stage", 0)
		seed_errand_stage = clampi(saved_seed_stage, 0, 2) if saved_seed_stage is int else 0
		var saved_breeze: Variant = file.get_value("activities", "spare_breeze_stage", 0)
		spare_breeze_stage = clampi(saved_breeze, 0, 2) if saved_breeze is int else 0
		var saved_wishes: Variant = file.get_value("activities", "fountain_wishes_filed", 0)
		fountain_wishes_filed = clampi(saved_wishes, 0, FOUNTAIN_WISHES.size()) if saved_wishes is int else 0
		next_fountain_wish = fountain_wishes_filed % FOUNTAIN_WISHES.size()
		_refresh_wishing_ledger()
		_refresh_spare_breeze()
		field_guide.clear()
		for at: Variant in _saved_list(file, "field_guide"):
			if city.garden_plant_labels.has(at):
				field_guide[at] = true
		for at: Vector3 in city.garden_plant_labels:
			city.mark_plant_logged(at, field_guide.has(at))
		read_shop_notices.clear()
		for shop: Variant in _saved_list(file, "shop_notices"):
			if shop is String and city.shop_notice_locations.has(shop):
				read_shop_notices[shop] = true
		_refresh_seed_packet()
		read_fountain_ordinances.clear()
		for at: Variant in _saved_list(file, "read_fountain_ordinances"):
			if city.fountain_notices.has(at):
				read_fountain_ordinances[at] = true
		for at: Vector3 in city.fountain_notices:
			city.mark_fountain_ordinance(at, read_fountain_ordinances.has(at))
		var saved_survey_count: Variant = file.get_value("activities", "published_survey_count", 0)
		published_survey_count = clampi(saved_survey_count, 0, SURVEY_POINTS.size()) if saved_survey_count is int else 0
		var saved_appeal: Variant = file.get_value("activities", "wind_appeal_stage", 0)
		wind_appeal_stage = clampi(saved_appeal, 0, 3) if saved_appeal is int else 0
		_refresh_wind_appeal_post()
		_refresh_survey_boards()
		filed_air_samples.clear()
		for sample_index: Variant in _saved_list(file, "filed_air_samples"):
			if sample_index is int and sample_index >= 0 and sample_index < SAMPLE_ROLES.size() and not filed_air_samples.has(sample_index):
				filed_air_samples.append(sample_index)
		_refresh_air_report_board()
		var saved_postcard: Variant = file.get_value("activities", "postcard_delivery", 0)
		postcard_state = clampi(saved_postcard, 0, 2) if saved_postcard is int else 0
		_refresh_postcard_display()
		collected = 0
		var found: Array = _saved_list(file, "tokens")
		for i in tokens.size():
			tokens[i].visible = not found.has(i)
			collected += int(not tokens[i].visible)
		destination_map.sync_tokens()
		reviewed.clear()
		for point in _saved_list(file, "reviews"):
			if point == Vector3(92, 0, -103):
				point = city.NORTH_POST_REVIEW
			if REVIEW_SPOTS.has(point):
				reviewed[point] = true
		var legacy_reward := REVIEW_SPOTS.keys().slice(0, LEGACY_REVIEW_COUNT).all(
			func(point: Vector3) -> bool: return reviewed.has(point)
		)
		critic_reward_earned = file.get_value("activities", "critic_reward_earned", legacy_reward) == true
		var saved_drains: Variant = file.get_value("activities", "drains_inspected", 0)
		drains_inspected = clampi(saved_drains, 0, city.DRAIN_INSPECTIONS.size()) if saved_drains is int else 0
		city.update_drain_markers(drains_inspected)
		for point: Vector3 in REVIEW_SPOTS:
			_refresh_review(point)
		destination_map.sync_reviews()
		draft_editions.clear()
		for edition in _saved_list(file, "draft_editions"):
			if edition is int and edition >= 0 and edition < city.DRAFT_EDITIONS.size():
				draft_editions[edition] = true
		city.update_draft_prompts(draft_editions)
		destination_map.sync_draft()
		city.park_notices.filed.clear()
		var notices := _saved_list(file, "notices")
		for i in city.park_notices.notices.size():
			if notices.has(i):
				city.park_notices.filed[i] = true
				city.park_notices.notices[i].text = "MINUTES FILED  [G]"
		destination_map.sync_notices()
		city.drive_through.ordered.clear()
		for index in _saved_list(file, "orders"):
			if index is int and index >= 0 and index < city.drive_through.stops.size():
				city.drive_through.ordered[index] = true
		city.museum.completed = file.get_value("activities", "museum", false) == true
		city.museum.restore_loan(
			file.get_value("activities", "museum_loans", false) == true,
			file.get_value("activities", "museum_loan_index", -1),
			file.get_value("activities", "museum_quiz_step", -1)
		)
		city.comedy_club.transit_set_completed = file.get_value("activities", "comedy_transit_set_completed", false) == true
		city.comedy_club.restore_progress(
			file.get_value("activities", "comedy", false) == true,
			file.get_value("activities", "comedy_line", 0),
			file.get_value("activities", "comedy_show_slot", 0)
		)
		city.public_art.credited = file.get_value("activities", "art", false) == true
		city.parking_exam.passed = file.get_value("activities", "parking", false) == true
		city.parking_exam.reverse_passed = city.parking_exam.passed and file.get_value("activities", "reverse_parking", false) == true
		city.parking_exam.refresh_sign()
		city.parking_exam.restore_meter_audit(file.get_value("activities", "parking_meter_checks", 0))
		city.breeze_market.restore(
			file.get_value("activities", "market", false) == true,
			file.get_value("activities", "market_order", 0),
			file.get_value("activities", "market_started", false) == true
		)
		destination_map.sync_market()
		var saved_market_delivery: Variant = file.get_value("activities", "market_delivery", 0)
		city.breeze_market.delivery_state = clampi(saved_market_delivery, 0, 2) if city.breeze_market.completed and saved_market_delivery is int else 0
		city.breeze_market.refresh_delivery_sign()
		destination_map.sync_market_delivery()
		city.freight_yard.finished = file.get_value("activities", "freight", false) == true
		city.freight_yard.recheck_complete = city.freight_yard.finished and file.get_value("activities", "freight_recheck_complete", false) == true
		city.freight_yard.rechecking = city.freight_yard.finished and not city.freight_yard.recheck_complete and file.get_value("activities", "freight_rechecking", false) == true
		city.freight_yard.certificate_stamped = city.freight_yard.recheck_complete and file.get_value("activities", "freight_certificate", false) == true
		var silence_audit: Variant = file.get_value("activities", "freight_silence_audit", 0)
		city.freight_yard.silence_audit = clampi(silence_audit, 0, 2) if city.freight_yard.certificate_stamped and silence_audit is int else 0
		var fan_service: Variant = file.get_value("activities", "freight_fan_service", 0)
		city.freight_yard.fan_service = clampi(fan_service, 0, 3) if fan_service is int else 0
		city.freight_yard.scanned.clear()
		for scan in _saved_list(file, "freight_manifests"):
			if scan is int and scan >= 0 and scan < city.freight_yard.SCANS.size():
				city.freight_yard.scanned[scan] = true
		city.freight_yard.refresh_markers()
		city.freight_yard.sync_carried_filter(player)
		city.lost_found.restore_progress(
			file.get_value("activities", "lost_found", false) == true,
			file.get_value("activities", "lost_found_step", -1)
		)
		var photos: Variant = file.get_value("activities", "photos", 0)
		photo_tour.index = clampi(photos, 0, photo_tour.shots.size()) if photos is int else 0
		var crates: Variant = file.get_value("activities", "crates", 0)
		fragile_air.delivered = maxi(0, crates) if crates is int else 0
		var rides: Variant = file.get_value("activities", "rides", 0)
		air_miles.completed = maxi(0, rides) if rides is int else 0
		air_miles.refresh_waiting_passenger()
		var fare: Variant = file.get_value("activities", "best_fare", 0)
		air_miles.best_fare = clampi(fare, 0, air_miles.MAX_FARE) if fare is int else 0
		air_miles.restore_records(file.get_value("activities", "air_miles_route_records", {}))
		air_miles.earned_smooth_tip = file.get_value("activities", "earned_smooth_tip", false) == true or air_miles.best_fare > air_miles.MAX_FARE - air_miles.CLEAN_TIP
		var courier_best: Variant = file.get_value("activities", "courier_best_ms", -1)
		city.transit.best_ms = courier_best if courier_best is int and courier_best >= 0 and courier_best <= roundi(city.transit.LIMIT * 1000.0) else -1
		var wet_courier_best: Variant = file.get_value("activities", "courier_wet_best_ms", -1)
		city.transit.wet_best_ms = wet_courier_best if wet_courier_best is int and wet_courier_best >= 0 and wet_courier_best <= roundi(city.transit.LIMIT * 1000.0) else -1
		city.transit.restore_notices(file.get_value("activities", "transit_notices", 0))
		destination_map.sync_transit_notices()
		city.transit.refresh()
		city.slalom.best = _saved_slalom_time(file, "slalom_dry")
		city.slalom.wet_best = _saved_slalom_time(file, "slalom_wet")
		campaign_completed = file.get_value("activities", "campaign_completed", false) == true
		var saved_inspection: Variant = file.get_value("activities", "inspection_best", 0.0)
		inspection_best = float(saved_inspection) if (saved_inspection is float or saved_inspection is int) and saved_inspection > 0.0 and saved_inspection <= INSPECTION_LIMIT else 0.0
		delivery_bests = _read_delivery_bests(file, "delivery_bests")
		wet_delivery_bests = _read_delivery_bests(file, "wet_delivery_bests")
		_load_replay_splits(file)
		clean_deliveries.clear()
		for route_id in _saved_list(file, "clean_deliveries"):
			if route_id is int and ROUTES.has(route_id):
				clean_deliveries[route_id] = true
		var stickers: Variant = file.get_value("activities", "stickers", {})
		var liveries: Variant = file.get_value("activities", "liveries", {})
		city.repair_bay.inspection_complete = file.get_value("activities", "cosmetic_inspection", false) == true
		city.repair_bay.refresh_inspection_plate()
		var unlocked := bumper_stickers.unlocked(self)
		for car in cars:
			var registration: String = car.get_meta("registration_id")
			var index: Variant = stickers.get(registration, -1) if stickers is Dictionary else -1
			bumper_stickers.apply(city, car, index if index is int and unlocked.has(index) else -1)
			var livery: Variant = liveries.get(registration, -1) if liveries is Dictionary else -1
			if livery is int:
				city.repair_bay.apply_paint(car, livery)
	saved_side_progress = _side_progress()

func _saved_slalom_time(file: ConfigFile, key: String) -> float:
	var value: Variant = file.get_value("activities", key, 0.0)
	return float(value) if (value is float or value is int) and value > 0.0 and value <= 36.0 else 0.0

func has_citywide_delivery_sticker() -> bool:
	for route_id: int in CITYWIDE_DELIVERY_ROUTES:
		if not delivery_bests.has(route_id) and not wet_delivery_bests.has(route_id):
			return false
	return true

func completed_replays() -> int:
	var count := 0
	for route_id: int in ROUTES:
		count += int(delivery_bests.has(route_id) or wet_delivery_bests.has(route_id))
	return count

func _read_delivery_bests(file: ConfigFile, key: String) -> Dictionary:
	var saved: Variant = file.get_value("activities", key, {})
	var records := {}
	if saved is Dictionary:
		for route_id: int in ROUTES:
			var elapsed: Variant = saved.get(route_id, 0.0)
			if (elapsed is float or elapsed is int) and elapsed > 0.0 and elapsed <= ROUTES[route_id].time:
				records[route_id] = float(elapsed)
	return records

func _load_replay_splits(file: ConfigFile) -> void:
	replay_best_splits.clear()
	var saved: Variant = file.get_value("activities", "replay_best_splits", {})
	if not saved is Dictionary:
		return
	for key: Variant in saved:
		if not key is Vector2i or key.y < 0 or key.y > 1:
			continue
		var records := wet_delivery_bests if key.y == 1 else delivery_bests
		if not records.has(key.x):
			continue
		var splits: Variant = saved[key]
		if not splits is PackedFloat32Array or splits.size() != ROUTES[key.x].points.size():
			continue
		var previous := 0.0
		var valid := true
		for elapsed: float in splits:
			if not is_finite(elapsed) or elapsed < previous:
				valid = false
				break
			previous = elapsed
		if valid and is_equal_approx(previous, records[key.x]):
			replay_best_splits[key] = splits

func _saved_list(file: ConfigFile, key: String) -> Array:
	var value: Variant = file.get_value("activities", key, [])
	return value if value is Array else []











func _animate_wheels(car: Node3D, traveled: float, steer: float, delta: float) -> void:
	if not car.has_meta("axles"):
		return
	if vehicle_effects.follow_road(self,car,traveled,-steer,delta):return
	var axles: Array[Node3D] = car.get_meta("axles")
	for pivot in axles:
		if pivot.position.z < 0.0:
			pivot.rotation.y = move_toward(pivot.rotation.y, -steer * 0.42, delta * 4.0)
		var wheel: Node3D = pivot.get_child(0)
		wheel.rotate_object_local(wheel.get_meta("roll_axis", Vector3.UP), traveled / float(wheel.get_meta("roll_radius", 0.38)))
