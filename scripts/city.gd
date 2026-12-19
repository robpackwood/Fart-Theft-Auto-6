extends Node3D

signal rain_changed
signal time_changed(is_night: bool)

const ROAD := Color("444d69")
const CURB := Color("d2bbab")
const TRIM := Color("292945")
const GLASS := Color("458ba1")
const GOLD := Color("ffc345")
const CREAM := Color("fff0ce")
const TEAL := Color("239c90")
const BLOCK := 23.0
const STORM_DRAIN_OFFSET := Vector2(3.91, 7.28)
const DRAIN_NOTICE := Vector3(3.91, 0, -84.72)
const DRAIN_INSPECTIONS := [DRAIN_NOTICE, Vector3(-42.09, 0, -38.72), Vector3(72.91, 0, 76.28)]
const DRAIN_FOLLOW_UP_TITLES := ["Puddle Transfer", "Noodle Counsel", "Chowder Appeal"]
var drain_markers: Array[Label3D] = []
var drain_status_plates: Array[Label3D] = []
var bench_plaques: Dictionary[Vector3, String] = {}
var active_drain_ring: MeshInstance3D
const CROSSING_OFFSET := 4.15
const CROSSING_STRIPE := Vector3(0.46, 0.02, 1.35)
const HALF_CITY := 5
const LIMIT := HALF_CITY * BLOCK + 5.0
const NORTH_TERRACE_NAME := "North Wind Terrace"
const NORTH_TERRACE_TILE := Vector2i(-5, -6)
const NORTH_TERRACE_BOUNDS := Rect2(-110.1, -132.3, 13.2, 14.4)
const NORTH_TERRACE_ENTRANCE := Vector3(-103.5, 0.0, -117.1)
const NORTH_TERRACE_READER := Vector3(-103.5, 0.0, -131.0)
const TERRACE_MAIL_READER := Vector3(-101.95, 0.0, -121.60)
const TERRACE_MAIL_LANDING := Vector3(-103.5, 0.17, -129.35)
const TERRACE_MAIL_RING_RADIUS := 0.75

const PLAZAS := [Vector2i(0, -1), Vector2i(2, -2), Vector2i(-4, 2)]
const OVERLOOK_TILE := Vector2i(-5, 4)
const ECHO_STATION_TILE := Vector2i(-5, -5)
const ECHO_STATION_NAME := "Municipal Echo Station"
const ECHO_STATION_READER := Vector3(-101.9, 0.0, -109.78)
const ECHO_CALIBRATION_READER := Vector3(-105.65, 0.0, -109.78)
const QUIET_PARK_TILE := Vector2i(4, 4)
const QUIET_PARK_NAME := "Municipal Quiet Park"
const QUIET_PARK_CURB := Vector3(103.5, 0.0, 95.05)
const QUIET_PARK_BAY_HALF_SIZE := Vector2(2.68, 1.13)
const QUIET_PARK_ENTRANCE := Vector3(103.5, 0.0, 98.0)
const QUIET_PARK_READER := Vector3(103.5, 0.0, 104.1)
const HUSHWEED_READER := Vector3(100.08, 0.0, 99.88)
const QUIET_PARK_TRIAL := Vector3(103.5, 0.0, 107.25)
const QUIET_PARK_PHOTO_SPOT := Vector3(103.5, 0.0, 100.15)
const QUIET_PARK_PHOTO_TARGET := Vector3(103.5, 1.24, 104.90)
const OVERLOOK_READER := Vector3(-105.50, 0, 99.70)
const OVERLOOK_VIEWER := Vector3(-102.02, 0, 106.10)
const OVERLOOK_NAME := "Last Breeze Overlook"
const FOUNTAIN_ORDINANCES := [
	"Ducks are exempt from the no-wading rule. Inflatable ducks must apply in person.",
	"Coins are accepted as wishes. The fountain does not give change or guarantees.",
	"Please keep all bubbles below the rim. Appeals may be filed after they pop."
]
const FOUNTAIN_ORDINANCE_REPLIES := [
	"QUACK. I HAVE A PERMIT.",
	"YOUR WISH IS IN THE QUEUE.",
	"BUBBLE APPEAL: DISMISSED WITH A POP."
]
var wishing_spot := Vector3.INF
var wishing_curb := Vector3.INF
var wishing_splash: AudioStreamWAV
var wishing_sign: Label3D
var wishing_ledger: Label3D
var _wishing_coin_brass := ShaderMaterial.new()
var fountain_notices: Dictionary = {}
var fountain_notice_curbs: Dictionary[Vector3, Vector3] = {}
var fountain_notice_labels: Dictionary[Vector3, Label3D] = {}
var fill: DirectionalLight3D
var sun: DirectionalLight3D
var atmosphere: Environment
var skyline: ProceduralSkyMaterial
var skyline_buildings := ShaderMaterial.new()
var outer_terrain := ShaderMaterial.new()
var island := preload("res://scripts/island.gd").new()
var cloud_layer_material := ShaderMaterial.new()
var street_shadows := preload("res://scripts/street_shadows.gd").new()
var forward_lighting := preload("res://scripts/forward_lighting.gd").new()
var street_surfaces: Array = []
var boulevard := preload("res://scripts/boulevard.gd").new(self)
var seaside := preload("res://scripts/seaside.gd").new()
var storm_countdown := 16.0
var flash_left := 0.0
var thunder_delay := 0.0
var night := false
var golden_hour := false
var quiet_park_trial_sign: Label3D
var echo_station_indicator: MeshInstance3D
var echo_station_pulse: Tween
var echo_calibration_sign: Label3D
var terrace_windsock: Node3D
var terrace_wind_label: Label3D
var terrace_airmail_ring: MeshInstance3D
var terrace_airmail_brass: ShaderMaterial
var fountain_audio: Array[AudioStreamPlayer3D] = []
var fountain_sprays: Array[CPUParticles3D] = []
var pond_duck: Node3D
var garden_flower_beds: Array[MultiMeshInstance3D] = []
var garden_plant_labels: Dictionary[Vector3, String] = {}
var garden_field_notes: Dictionary[Vector3, String] = {}
var garden_plant_signs: Dictionary[Vector3, Label3D] = {}
var garden_plant_colors: Dictionary[Vector3, Color] = {}
var garden_plant_curbs: Dictionary[Vector3, Vector3] = {}
var poppy_spot := Vector3.INF
const POPPY_PLANTER_SIZE := Vector3(0.37, 0.18, 0.32)
var delivered_poppy: Node3D
var delivered_poppy_stems: Array[Node3D] = []
var duck_basin: MeshInstance3D
var lamp_pools: Array[GeometryInstance3D] = []
var lamp_lenses: Array[GeometryInstance3D] = []
var lamp_plane := PlaneMesh.new()
var prop_shadow_plane := PlaneMesh.new()
var prop_shadow_material := ShaderMaterial.new()
var lamp_pool_material := ShaderMaterial.new()
var street_lights: Array[OmniLight3D] = []
var fountain_lamps: Array[MeshInstance3D] = []
var fountain_lights: Array[OmniLight3D] = []
const CAR_PROBES := [-1.47, -0.74, 0.0, 0.74, 1.47]
const CAR_RADIUS := 0.93
const WAGON_HALF_WIDTH := 1.17
var comedy_club := preload("res://scripts/comedy_club.gd").new()
var slalom := preload("res://scripts/slalom.gd").new()
var park_notices := preload("res://scripts/park_notices.gd").new()
var public_art := preload("res://scripts/public_art.gd").new()
var signals := preload("res://scripts/traffic_signals.gd").new()
var parking_exam := preload("res://scripts/parking_exam.gd").new()
var drive_through := preload("res://scripts/drive_through.gd").new()
var repair_bay := preload("res://scripts/repair_bay.gd").new()
var breeze_market := preload("res://scripts/breeze_market.gd").new()
var freight_yard := preload("res://scripts/freight_yard.gd").new()
var lost_found := preload("res://scripts/lost_found.gd").new()
var transit := preload("res://scripts/transit_courier.gd").new()
var museum := preload("res://scripts/museum.gd").new()
var leaves := preload("res://scripts/leaf_sprays.gd").new()
var branch_mesh := CylinderMesh.new()
var bark := ShaderMaterial.new()
var planter_soil := ShaderMaterial.new()
var shop_glass: Array[ShaderMaterial] = []
var neon_signs: Array[Label3D] = []
var billboard_panels: Dictionary = {}
var billboard_letters: Array[Label3D] = []
var restaurant_signs: Array[Label3D] = []
var directory := preload("res://scripts/shop_directory.gd").new()
var shop_nameplates: Array[Label3D] = []
var shop_notices: Dictionary[Vector3, String] = {}
var skyline_photo_target := Vector3.INF
var overlook_viewer_prompt: Label3D
const SKYLINE_PHOTO_CURB := Vector3(37.25, 0, -47.0)
var shop_notice_locations: Dictionary[String, Array] = {}
var shop_sign_panels: Array[MeshInstance3D] = []
var restaurant_lights: Array[OmniLight3D] = []
var awning_materials: Dictionary = {}
var awning_valances: Dictionary = {}
var timber_materials: Dictionary = {}
var street_enamels: Dictionary = {}
var paint_materials: Dictionary = {}
var roof_materials: Dictionary = {}
var tower_tops: Dictionary = {}
var plates:Dictionary[Vector2i,Dictionary]={}
var tower_beacon := ShaderMaterial.new()
var crown_lenses:Array[ShaderMaterial]=[]
var tower_glass: Dictionary[Vector2i,ShaderMaterial] = {}
var tower_trim: Dictionary[Material,bool] = {}
var street_signs: Array[Node3D] = []
const AVENUES := ["Crosswind Ave", "Breeze Ave", "Draft Ave", "Bean Ave", "Gust Ave", "Whiff Ave", "Vent Ave", "Crave Ave", "Tailwind Ave"]
const STREETS := ["Sniff St", "Clove St", "Aftertaste St", "Hush St", "Puff St", "Ozone St", "Muffle St", "Rumble St", "Burp St"]
var camera_roofs: Dictionary = {}
# Sidewalk props are much smaller than a full 23 m block. Query probes against
# a finer spatial index so an empty lane never scans every chair in the lot.
const PROP_CELL := 3.0
const NO_PROPS := []
var street_objects := preload("res://scripts/street_objects.gd").new()
var obstacles: Dictionary = {}
var road_clearance := preload("res://scripts/road_clearance.gd").new()
var angled_obstacles: Dictionary = {}
var camera_props: Dictionary[Vector2i, Array] = {}
var shopfronts:=preload("res://scripts/shopfront_set.gd").new()
var shops_open:Array[Dictionary]=[]
var other_shops:Array[Dictionary]=[]
# Keep mission counters and collectible windows at fixed, reachable lots.
const ANCHORS:=[
	Vector2i(-1,-1),Vector2i(-2,-3),Vector2i(0,-2),Vector2i(-2,1),
	Vector2i(-2,0),Vector2i(2,3),Vector2i(4,0),Vector2i(2,-1),
	Vector2i(2,0),Vector2i(2,-3),Vector2i(-3,-1),Vector2i(-4,-3),
	Vector2i(-3,1),Vector2i(-3,-2)]
var independent_count:=0
var lighthouse_entry:=Vector3.INF
var castle_stops:Array[Vector3]=[]
var restaurants: Array[Vector3] = []
var _materials: Dictionary = {}
const FacadeBatches := preload("res://scripts/facade_batches.gd")
var facade_batches := FacadeBatches.new()
var fittings := preload("res://scripts/street_fittings.gd").new()
var _cube := BoxMesh.new()
var park_paving := ShaderMaterial.new()
var sidewalk := ShaderMaterial.new()
var facade_sidewalk: ShaderMaterial
var sidewalk_tiles: Dictionary = {}
var tactile_paving := ShaderMaterial.new()
var park_grass := ShaderMaterial.new()
var _glass := ShaderMaterial.new()
var _fountain_water := ShaderMaterial.new()
var _rng := RandomNumberGenerator.new()
var weather:=preload("res://scripts/island_weather.gd").new()
var wet := false
var asphalt := ShaderMaterial.new()
var lot_asphalt: ShaderMaterial
var storm_grate := ShaderMaterial.new()
var utility_cover := ShaderMaterial.new()
var rain_sheets: Node3D
var rain_material := ShaderMaterial.new()
var _asphalt := preload("res://scripts/asphalt.gdshader")
var _masonry := preload("res://scripts/masonry.gdshader")
var _facade_materials: Dictionary = {}
const DutchOven := preload("res://scripts/dutch_oven.gd")
const Frontage := preload("res://scripts/frontage.gd")
var _frontage := Frontage.new()
var lettering := preload("res://scripts/lettering.gd").new()

func _process(_delta: float) -> void:
	lettering.update(get_viewport().get_camera_3d())

func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	# A city can be used for spatial queries before its district scenes are built.
	for district: Node in [comedy_club, slalom, park_notices, public_art, signals,
			parking_exam, drive_through, repair_bay, breeze_market, freight_yard,
			lost_found, transit, museum]:
		if is_instance_valid(district) and district.get_parent() == null:
			district.free()

func build() -> void:
	newsprint.shader = preload("res://scripts/newsprint.gdshader")
	tower_beacon.shader = preload("res://scripts/tower_beacon.gdshader")
	branch_mesh.radial_segments = 9
	branch_mesh.rings = 1
	branch_mesh.top_radius = 0.30
	branch_mesh.bottom_radius = 0.50
	branch_mesh.height = 1.0
	bark.shader = preload("res://scripts/tree_bark.gdshader")
	bark.set_shader_parameter("grain", preload("res://assets/materials/bark_brown_02_diff.jpg"))
	bark.set_shader_parameter("relief",preload("res://assets/materials/bark_brown_02_nor_gl.jpg"))
	sidewalk.shader = preload("res://scripts/sidewalk.gdshader")
	sidewalk.set_shader_parameter("pebble", preload("res://assets/asphalt_07_Diffuse.jpg"))
	sidewalk.set_shader_parameter("concrete", preload("res://assets/materials/gravel_concrete_03_diff.jpg"))
	sidewalk.set_shader_parameter("concrete_normal", preload("res://assets/materials/gravel_concrete_03_nor_gl.jpg"))
	sidewalk.set_shader_parameter("concrete_arm", preload("res://assets/materials/gravel_concrete_03_arm.jpg"))
	sidewalk.set_shader_parameter("concrete_height", preload("res://assets/materials/gravel_concrete_03_height.jpg"))
	sidewalk.set_shader_parameter("cement_fines", preload("res://assets/materials/white_stucco_02_diff.jpg"))
	sidewalk.set_shader_parameter("cement_normal", preload("res://assets/materials/white_stucco_02_nor_gl.jpg"))
	facade_sidewalk = sidewalk.duplicate() as ShaderMaterial
	facade_sidewalk.set_shader_parameter("facade_shade", true)
	_fountain_water.shader = preload("res://scripts/fountain_water.gdshader")
	for surface in [park_paving, park_grass]:
		surface.shader = preload("res://scripts/park_surface.gdshader")
		surface.set_shader_parameter("paving", preload("res://assets/concrete_tile_facade_Diffuse.jpg"))
	park_paving.set_shader_parameter("paving_normal", preload("res://assets/concrete_tile_facade_nor_gl.jpg"))
	park_paving.set_shader_parameter("paving_arm", preload("res://assets/materials/concrete_tile_facade_arm.jpg"))
	park_paving.set_shader_parameter("paving_height", preload("res://assets/materials/concrete_tile_facade_height.jpg"))
	park_grass.set_shader_parameter("grass", true)
	park_grass.set_shader_parameter("paving", preload("res://assets/materials/leafy_grass_diff.jpg"))
	park_grass.set_shader_parameter("paving_normal",preload("res://assets/materials/leafy_grass_nor_gl.jpg"))
	park_grass.set_shader_parameter("soil", preload("res://assets/materials/brown_mud_leaves_01_diff.jpg"))
	for stock in 5:
		var display := ShaderMaterial.new()
		display.shader = preload("res://scripts/shop_window.gdshader")
		display.set_shader_parameter("stock_layout", float(stock % 3) if stock<4 else 3.)
		display.set_shader_parameter("open_at_night", stock >= 3)
		shop_glass.append(display)
	_glass.shader = preload("res://scripts/window_glass.gdshader")
	_rng.seed = 604
	add_child(park_notices)
	add_child(drive_through)
	add_child(repair_bay)
	repair_bay.position = repair_bay.BAY
	repair_bay.build(self)
	add_child(lost_found)
	lost_found.build(self)
	add_child(transit)
	transit.build(self)
	add_child(signals)
	signals.build(self)
	boulevard.crossing_panels(signals)
	lamp_plane.size = Vector2(6.4, 4.1)
	prop_shadow_material.shader = preload("res://scripts/contact_shadow.gdshader")
	lamp_pool_material.shader = preload("res://scripts/lamplight.gdshader")
	leaves.build()
	planter_soil.shader = preload("res://scripts/planter_soil.gdshader")
	planter_soil.set_shader_parameter("aggregate", preload("res://assets/materials/brown_mud_leaves_01_diff.jpg"))
	planter_soil.set_shader_parameter("soil_bump", preload("res://assets/materials/brown_mud_leaves_01_nor_gl.jpg"))
	planter_soil.set_shader_parameter("wet", wet)
	_build_lighting()
	_build_junction_details()
	_build_street_names()
	var ground := block(self, Vector3(0, -0.13, 0), Vector3(239.4, 0.24, 239.4), ROAD)
	asphalt.shader = _asphalt
	asphalt.set_shader_parameter("storm_drain_offset", STORM_DRAIN_OFFSET)
	asphalt.set_shader_parameter("street_photo", preload("res://assets/asphalt_07_Diffuse.jpg"))
	asphalt.set_shader_parameter("street_normal", preload("res://assets/asphalt_07_nor_gl.jpg"))
	asphalt.set_shader_parameter("street_arm", preload("res://assets/materials/asphalt_07_arm.jpg"))
	asphalt.set_shader_parameter("street_height", preload("res://assets/materials/asphalt_07_height.jpg"))
	asphalt.set_shader_parameter("resurfaced", preload("res://assets/materials/asphalt_03_diff.jpg"))
	asphalt.set_shader_parameter("resurfaced_normal", preload("res://assets/materials/asphalt_03_nor_gl.jpg"))
	lot_asphalt = asphalt.duplicate() as ShaderMaterial
	lot_asphalt.set_shader_parameter("paved_lot", true)
	ground.material_override = asphalt
	preload("res://scripts/road_markings.gd").new(self).mount(self)
	facade_batches.begin(self)
	for x in range(-HALF_CITY, HALF_CITY):
		for z in range(-HALF_CITY, HALF_CITY):
			_build_lot(x, z)
	facade_batches.finish(self)
	_build_north_terrace()
	island.trace_core()
	# Keep the original distribution while giving every new edition a physical rack.
	for lot: Node in get_children():
		if draft_reading_spots.size() >= DRAFT_EDITIONS.size():
			break
		if not lot is Node3D or not lot.has_meta("city_lot"):
			continue
		var rack_offset := Vector3(-1.7, 0, 5.95)
		var rack_at: Vector3 = lot.to_global(rack_offset)
		if clear_at(rack_at, 0.47) and clear_at(rack_at + Vector3.BACK * 1.2, 0.42):
			_newsstand(lot, draft_reading_spots.size(), rack_offset)
	_build_utility_covers()
	_build_umbrella_stand()
	_build_post_box()
	_build_pallet_exchange()
	boulevard.broadcast_blimp()
	road_clearance.bake(self)
	# Only opaque building cores are occluders. They are slightly inset, so
	# balconies, windows, and the roofline can never hide their own detail.
	for mass in street_shadows.volumes:
		if mass.size.x < 8.5 or mass.size.z < 8.5 or mass.size.y < 1.0:
			continue
		var wall := OccluderInstance3D.new()
		var core := BoxOccluder3D.new()
		core.size = Vector3(8.86, mass.size.y - 0.81, 8.86)
		wall.occluder = core
		wall.position = mass.get_center() - Vector3.UP * 0.22
		add_child(wall)

const PALLET_NOTICE := Vector3(-103, 0, -87.8)
const PALLET_RETURNS := Vector3(-103, 0, -85.8)

func _build_pallet_exchange() -> void:
	var display := Node3D.new()
	display.name = "WestYardPalletExchange"
	display.position = Vector3(-103, 0.14, -86.8)
	add_child(display)
	obstacle(display, Vector3.ZERO, Vector2(1.04, 0.84))
	var wood := Color("856449")
	for tier in 3:
		var height := 0.055 + tier * 0.14
		for rail: float in [-0.33, 0.0, 0.33]:
			block(display, Vector3(rail, height, 0), Vector3(0.085, 0.11, 0.80), wood).material_override = timber(wood)
		for slat in 4:
			var stain := wood.lightened(float(slat % 2) * 0.06)
			block(display, Vector3(0, height + 0.07, (slat - 1.5) * 0.21),
				Vector3(1.04, 0.05, 0.133), stain).material_override = timber(stain)
	var enamel := Color("5a5246")
	block(display, Vector3(0, 0.27, -0.414), Vector3(0.72, 0.23, 0.012), enamel).material_override = _static_enamel(enamel)
	var placard := _sign(display, "PALLET EXCHANGE\nSINGLES WELCOME [G]", Vector3(0, 0.27, -0.422), 28, CREAM)
	placard.rotation.y = PI
	placard.pixel_size = 0.0022
	placard.outline_size = 0
	var green := Color("46564b")
	block(display, Vector3(0, 0.27, 0.418), Vector3(0.72, 0.23, 0.004), green).material_override = _static_enamel(green)
	var returns := _sign(display, "PALLET RETURNS\nEMOTIONAL BAGGAGE [G]", Vector3(0, 0.27, 0.422), 28, CREAM)
	returns.pixel_size = 0.0022
	returns.outline_size = 0

const NORTH_POST_REVIEW := Vector3(97.0, 0, -103)
const NORTH_POST_NOTICE := Vector3(98.1, 0, -102.1)
const NORTH_POST_CURB := Vector3(94.5, 0, -102.1)
var postcard_status_plate: Label3D

func flash_postcard_pickup() -> void:
	flash_interaction("PostcardPickupCue", "✉  COLLECTED", NORTH_POST_NOTICE + Vector3(0, 1.20, -0.64), Color("f4da9b"))

func flash_postcard_delivery() -> void:
	flash_interaction("PostcardDeliveryCue", "✓  DELIVERED  +450", UMBRELLA_WARRANTY_SPOT + Vector3(0, 1.44, -0.64), Color("cef0ab"))

func flash_interaction(node_name: String, words: String, at: Vector3, tint: Color, anchor: Node3D = null, hold := 0.40) -> void:
	var slip := _sign(anchor if anchor != null else self, words, at, 34, tint)
	slip.name = node_name
	slip.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	slip.pixel_size = 0.0038
	var animation := slip.create_tween().set_parallel()
	animation.tween_property(slip, "position:y", at.y + 0.45, hold + 0.36)
	animation.tween_property(slip, "modulate:a", 0.0, 0.36).set_delay(hold)
	animation.chain().tween_callback(slip.queue_free)

func _build_post_box() -> void:
	var post := Node3D.new()
	post.name = "NorthEdgePostBox"
	post.position = NORTH_POST_REVIEW + Vector3(1.10, 0.14, 0)
	add_child(post)
	obstacle(post, Vector3.ZERO, Vector2(0.65, 0.54))
	var enamel := Color("405e75")
	var finish := _street_enamel(enamel)
	block(post, Vector3.UP * 0.45, Vector3(0.61, 0.90, 0.49), enamel).material_override = finish
	var base := Color("323c44")
	block(post, Vector3(0, -0.025, 0), Vector3(0.65, 0.23, 0.54), base).material_override = _static_enamel(base)
	block(post, Vector3.UP * 0.93, Vector3(0.65, 0.12, 0.54), enamel).material_override = finish
	var steel := Color("83817b")
	var hardware := _static_enamel(steel)
	block(post, Vector3(0, 0.72, 0.249), Vector3(0.42, 0.10, 0.021), steel).material_override = hardware
	block(post, Vector3(0, 0.72, 0.261), Vector3(0.34, 0.040, 0.008), Color("252a2c"))
	block(post, Vector3(0, 0.774, 0.258), Vector3(0.44, 0.022, 0.024), enamel).material_override = finish
	var door := Color("364e60")
	block(post, Vector3(0, 0.365, 0.247), Vector3(0.52, 0.44, 0.006), door).material_override = _static_enamel(door)
	for height: float in [0.24, 0.50]:
		block(post, Vector3(-0.257, height, 0.258), Vector3(0.037, 0.059, 0.022), steel).material_override = hardware
	block(post, Vector3(0.224, 0.36, 0.255), Vector3(0.026, 0.047, 0.019), steel).material_override = hardware
	var instruction := _sign(post, "LETTERS ONLY\nCOMPLAINTS NEED A STAMP", Vector3(0, 0.075, 0.273), 24, Color("cbd7db"))
	instruction.pixel_size = 0.0015
	instruction.outline_size = 0
	var label := _sign(post, "NORTH EDGE POST\nNEXT COLLECTION: EVENTUALLY [G]", Vector3(0, 0.47, 0.256), 24, CREAM)
	label.pixel_size = 0.0016
	label.outline_size = 0
	postcard_status_plate = _sign(post, "", Vector3(0, 0.29, 0.256), 24, Color("f4da9b"))
	postcard_status_plate.pixel_size = 0.00165
	postcard_status_plate.outline_size = 0

const UMBRELLA_WARRANTY_SPOT := Vector3(-86.8, 0, 102.0)

func _build_umbrella_stand() -> void:
	var stand := Node3D.new()
	stand.name = "LastStopUmbrellas"
	stand.position = Vector3(-86.8, 0.14, 101.0)
	add_child(stand)
	var enamel := Color("394e61")
	var finish := _street_enamel(enamel)
	var cart := street_objects.register(stand,&"stand",&"wood",38.0,0.85,Vector3(0.94,1.06,0.58))
	obstacle(stand, Vector3.ZERO, Vector2(0.92, 0.58),cart)
	block(stand, Vector3.UP * 0.21, Vector3(0.92, 0.42, 0.58), enamel).material_override = finish
	var oak := Color("896649")
	block(stand, Vector3.UP * 0.439, Vector3(0.92, 0.038, 0.58), oak).material_override = timber(oak)
	var metal := Color("72746f")
	var hardware := _static_enamel(metal)
	for side: float in [-0.43, 0.43]:
		block(stand, Vector3(side, 0.205, 0.285), Vector3(0.035, 0.378, 0.010), metal).material_override = hardware
	var price := _sign(stand, "WIND SOLD SEPARATELY", Vector3(0, 0.542, 0.271), 24, CREAM)
	price.pixel_size = 0.00165
	price.outline_size = 0
	block(stand, Vector3(0, 0.542, 0.247), Vector3(0.50, 0.09, 0.035), enamel).material_override = finish
	var card_holder := Node3D.new()
	card_holder.name = "PostcardHolder"
	card_holder.position = Vector3(0.30, 0.458, 0.09)
	stand.add_child(card_holder)
	block(card_holder, Vector3.UP * 0.010, Vector3(0.25, 0.020, 0.12), oak).material_override = timber(oak)
	block(card_holder, Vector3(0, 0.032, 0.030), Vector3(0.23, 0.024, 0.014), metal).material_override = hardware
	block(card_holder, Vector3(0, 0.041, -0.026), Vector3(0.23, 0.042, 0.014), metal).material_override = hardware
	block(stand, Vector3(0, 0.81, 0.13), Vector3(0.06, 0.91, 0.06), enamel).material_override = finish
	block(stand, Vector3(0, 1.20, 0.13), Vector3(0.92, 0.32, 0.055), enamel).material_override = finish
	var label := _sign(stand, "LAST STOP\nUMBRELLAS", Vector3(0, 1.20, 0.162), 32, CREAM)
	label.pixel_size = 0.0035
	label.outline_size = 0
	var warranty := _sign(stand, "COVERS RAIN\nEXCLUDES WEATHER [G]", Vector3(0, 0.22, 0.294), 25, CREAM)
	var plate := Color("263746")
	block(stand, Vector3(0, 0.22, 0.288), Vector3(0.70, 0.19, 0.018), plate).material_override = _static_enamel(plate)
	warranty.position.z = 0.300
	for side: float in [-0.33, 0.33]:
		block(stand, Vector3(side, 0.22, 0.298), Vector3(0.016, 0.016, 0.005), metal, false).material_override = hardware
	warranty.pixel_size = 0.0022
	warranty.outline_size = 0
	rain_changed.connect(func() -> void:
		warranty.text = "RAIN IN PROGRESS\nKEEP RECEIPT DRY [G]" if wet else "COVERS RAIN\nEXCLUDES WEATHER [G]"
	)
	var warranty_light := SpotLight3D.new()
	warranty_light.position = Vector3(0, 0.52, 0.53)
	warranty_light.light_color = Color("ffe2ad")
	warranty_light.light_energy = 0.42
	warranty_light.spot_range = 0.86
	warranty_light.spot_angle = 53.0
	stand.add_child(warranty_light)
	warranty_light.look_at(warranty.global_position)
	warranty_light.visible = night
	time_changed.connect(warranty_light.set_visible)
	var canopy := CylinderMesh.new()
	canopy.radial_segments = 8
	canopy.top_radius = 0.035
	canopy.bottom_radius = 0.26
	canopy.height = 0.12
	canopy.cap_bottom = false
	var display := MeshInstance3D.new()
	display.mesh = canopy
	display.position = Vector3(0, 1.48, 0)
	display.material_override = _canvas(Color("974d47"))
	stand.add_child(display)
	var seam := Color("c58a72")
	var seam_finish := _canvas(seam)
	for i in 8:
		var direction := Vector3(cos(i * TAU / 8.0), 0, sin(i * TAU / 8.0))
		var crown := direction * canopy.top_radius + Vector3.UP * 0.061
		var edge := direction * canopy.bottom_radius - Vector3.UP * 0.058
		var rib := block(display, (crown + edge) * 0.5, Vector3(0.006, 0.006, crown.distance_to(edge)), seam, false)
		rib.look_at(display.to_global(edge))
		rib.material_override = seam_finish
		block(display, edge - Vector3.UP * 0.006, Vector3(0.013, 0.018, 0.013), metal, false).material_override = hardware
	for index in 3:
		var folded := CylinderMesh.new()
		folded.top_radius = 0.051
		folded.bottom_radius = 0.017
		folded.height = 0.54
		var umbrella := MeshInstance3D.new()
		umbrella.mesh = folded
		umbrella.position = Vector3((index - 1) * 0.22, 0.60, -0.09)
		umbrella.rotation.z = (index - 1) * 0.15
		umbrella.material_override = _canvas([Color("974d47"), Color("575d7b"), Color("a88852")][index])
		stand.add_child(umbrella)
		var grip := Color("46372b")
		block(umbrella, Vector3(0, 0.293, 0), Vector3(0.029, 0.080, 0.031), grip).material_override = timber(grip)
		block(umbrella, Vector3(0, 0.326, 0.024), Vector3(0.029, 0.023, 0.056), grip).material_override = timber(grip)
		var strap := Color("353641")
		block(umbrella, Vector3(0, 0.055, 0.031), Vector3(0.050, 0.023, 0.012), strap).material_override = _canvas(strap)
		block(umbrella, Vector3(0.015, 0.055, 0.038), Vector3(0.012, 0.012, 0.005), metal).material_override = hardware

func material(color: Color, glowing := false) -> Material:
	if color == GLASS:
		return _glass
	var key := Vector4(color.r, color.g, color.b, float(glowing))
	if not _materials.has(key):
		var surface := ShaderMaterial.new()
		surface.shader = preload("res://scripts/street_material.gdshader")
		surface.set_shader_parameter("tint", color)
		surface.set_shader_parameter("grain_map", preload("res://assets/concrete_tile_facade_Diffuse.jpg"))
		surface.set_shader_parameter("luminous", glowing)
		surface.set_shader_parameter("metallic_amount", 0.30 if color == TRIM else 0.0)
		_materials[key] = surface
	return _materials[key]

func block(parent: Node3D, pos: Vector3, size: Vector3, color: Color, shadow := true, glowing := false) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = _cube
	piece.material_override = material(color, glowing)
	piece.position = pos
	piece.scale = size
	if not shadow:
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(piece)
	return piece

func _build_lighting() -> void:
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-27, -162, 0)
	add_child(sun)
	skyline = ProceduralSkyMaterial.new()
	var sky := Sky.new()
	# A soft sky bounce opposite the sun, separate from the static ambient
	# floor, brings out the eyes and the detail on the shaded side of the car.
	fill = DirectionalLight3D.new()
	fill.name = "SkyBounce"
	fill.rotation_degrees = Vector3(-44, 40, 0)
	fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(fill)
	cloud_layer_material.shader = preload("res://scripts/cloud_layer.gdshader")
	sky.sky_material = cloud_layer_material
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	atmosphere = Environment.new()
	atmosphere.sky = sky
	atmosphere.background_mode = Environment.BG_SKY
	atmosphere.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	atmosphere.adjustment_enabled = true
	atmosphere.adjustment_saturation = 0.935
	atmosphere.adjustment_contrast = 1.02
	atmosphere.fog_enabled = true
	atmosphere.fog_sky_affect = 0.0
	forward_lighting.configure(self)

	var world := WorldEnvironment.new()
	world.environment = atmosphere
	add_child(world)
	island.build(self)
	_apply_sky_light(false)

func _build_lot(x: int, z: int) -> void:
	var lot := Node3D.new()
	lot.position = Vector3((x + 0.5) * BLOCK, 0, (z + 0.5) * BLOCK)
	add_child(lot)
	if Vector2i(x, z) == comedy_club.TILE:
		comedy_club.city = self
		lot.add_child(comedy_club)
		comedy_club.build()
		_batch_lot(comedy_club)
		return
	var pavement := block(lot, Vector3(0, 0.065, 0), Vector3(14, 0.15, 14), CURB)
	sidewalk_tiles[Vector2i(x, z)] = true
	pavement.material_override = sidewalk
	pavement.set_meta("dynamic_material", true)
	if Vector2i(x, z) == OVERLOOK_TILE:
		_build_overlook(lot)
		_batch_lot(lot)
		return
	if Vector2i(x, z) == QUIET_PARK_TILE:
		_build_quiet_park(lot)
		_batch_lot(lot)
		return
	if Vector2i(x, z) == breeze_market.TILE:
		lot.add_child(breeze_market)
		breeze_market.build(self)
		_batch_lot(breeze_market)
		return
	if Vector2i(x, z) == freight_yard.TILE:
		lot.add_child(freight_yard)
		freight_yard.build(self)
		_batch_lot(freight_yard)
		return
	if Vector2i(x, z) == parking_exam.TILE:
		lot.add_child(parking_exam)
		parking_exam.build(self)
		_batch_lot(parking_exam)
		return
	if Vector2i(x, z) == public_art.TILE:
		lot.add_child(public_art)
		public_art.build(self)
		_batch_lot(public_art)
		return
	if Vector2i(x, z) == slalom.TILE:
		slalom.city = self
		lot.add_child(slalom)
		slalom.build()
		_batch_lot(slalom)
		return
	if Vector2i(x, z) == museum.TILE:
		museum.city = self
		lot.add_child(museum)
		museum.build()
		_batch_lot(museum)
		return
	if Vector2i(x, z) in PLAZAS:
		_build_plaza(lot)
		_batch_lot(lot)
		return
	var restaurant := (x + z) % 3 == 0
	pavement.material_override = facade_sidewalk
	pavement.remove_meta("dynamic_material")
	var downtown := x >= 2 and z <= 0
	var industrial := x <= -3 and z <= 1
	var floor_count := 1 if restaurant else _rng.randi_range(2, 4)
	if not restaurant and downtown:
		floor_count += 3
	elif not restaurant and industrial:
		floor_count = 2
	var height := 1.3 + floor_count * 1.55
	var tile := Vector2i(x, z)
	var kitchen := tile == DutchOven.TILE
	var tower := downtown and not restaurant and posmod(x - z, 2) == 0
	camera_roofs[tile] = height + (2.6 if downtown and not restaurant and not tower else 1.12)
	var plan := _frontage.style(tile, downtown, industrial, restaurant)
	var historic := plan in [Frontage.BRICK, Frontage.MANSARD]
	var paint := 0 if restaurant else _rng.randi_range(0, 3)
	var wall: Color = [Color("d28764"), Color("dfbc83"), Color("76b4aa"), Color("99aeb9")][paint]
	var finish := "stucco"
	match plan:
		Frontage.DINER:
			finish = "tile"
			wall = Color("eddfc5")
		Frontage.OFFICE:
			finish = "precast"
			wall = [Color("738698"), Color("749c99"), Color("b3b0a5")][posmod(x - z, 3)]
		Frontage.MILL, Frontage.BRICK:
			finish = "factory" if paint % 2 == 0 or industrial else "brick"
			wall = [Color("985542"), Color("b5684f"), Color("ac7c5b"), Color("8b584d")][paint]
		Frontage.RESORT:
			if kitchen:
				finish = "brick"
				wall = Color("ba6445")
			elif tile == Vector2i(-1, -1):
				finish = "factory"
				wall = Color("be6d54")
			elif tile == Vector2i(0, -2):
				wall = Color("6eafa6")
	if tower:
		var design := _tower_style(tile)
		wall = design[0]
		finish = "factory" if design[5] == 1 else "precast"
	var taco:=restaurant and posmod(x-z,2)==1
	var trade:=(15 if taco else 14) if restaurant else 16 if kitchen else 10+posmod(x+5*z,4) if industrial else 6+posmod(x+5*z,4) if downtown else posmod(x+5*z,6)
	var independent:bool=trade<14 and tile!=ANCHORS[trade]
	var open_plan:bool=not independent and shopfronts.JOBS.has(trade)
	if taco:wall=Color("cf9d72")
	var trim := Color("592781") if taco else Color("2c5381") if restaurant else Color("353c42")
	var lift:=2.19 if open_plan else .0
	var building := block(lot, Vector3(0, (height+lift)*.5+.14, 0), Vector3(9, height-lift, 9), wall)
	# The shader receives the actual bay grid. A walk-in store has a raised
	# wall base but shares the same upper-window pitch as a closed shop.
	var grid:=Vector4(1. if downtown else 0.,0.,0.,float(plan+1))
	if tower:
		grid.y=_tower_style(tile)[4]
		grid.z=_tower_style(tile)[5]
	building.material_override = _wall_finish(wall, finish, grid)
	if open_plan:
		for side in [-1.,1.]:
			block(lot,Vector3(side*4.39,1.235,0),Vector3(.22,2.19,9),wall).material_override=building.material_override
			# Keep a real opening behind each shop window. The street batch
			# supplies distant stock and the occupied room supplies live glass.
			for frame:Vector4 in [Vector4(2.655,.34,3.69,.4),Vector4(2.655,2.229,3.69,.202),
					Vector4(.915,1.334,.21,1.588),Vector4(4.317,1.334,.366,1.588)]:
				block(lot,Vector3(side*frame.x,frame.y,4.34),Vector3(frame.z,frame.w,.32),wall).material_override=building.material_override
		block(lot,Vector3(0,1.235,-4.39),Vector3(8.56,2.19,.22),wall).material_override=building.material_override
	_frontage.build(lot, plan, floor_count, height)
	var number := (x + HALF_CITY + 1) * 100 + (z + HALF_CITY) * 8 + 11
	var address := _sign(lot, str(number), _frontage.address_position(plan), 32, CREAM)
	address.font = boulevard.display_font()
	address.pixel_size = 0.004
	address.outline_size = 0
	lettering.mount(address, 40.0)
	if plan == Frontage.MANSARD:
		var top := height + 1.81
		camera_roofs[tile] = top
		street_shadows.box(lot.position + Vector3.UP * (top * 0.5), Vector3(8.95, top, 8.95))
	street_shadows.box(lot.position + Vector3.UP * (height * 0.5), Vector3(9.44, height + 0.75, 9.44))
	_roof(lot, height, trim, downtown and not restaurant and not tower, restaurant)
	if tower:
		var levels := 3 + posmod(x + z, 4)
		tower_tops[tile] = _stepped_tower(lot, tile, height, levels, building.material_override)
		street_shadows.box(lot.position + Vector3.UP * (tower_tops[tile] * 0.5), Vector3(6.25, tower_tops[tile], 6.25))
	var extra:=3+posmod(x+z,4) if tower else 0
	plates[tile]={
		"floors":floor_count+extra,"podium":floor_count,
		"base":lot.position,"size":Vector3(9.,0,9.),"upper":Vector3(6.15,0,6.15),
		"setback":Vector3.ZERO,"finish":posmod(x*11+z,16),
		"style":2 if downtown else 0 if industrial else 1,
		"pitch":1.55,"tower":tower,"shaft":height+.34
	}
	for facing in 4:
		var facade := Node3D.new()
		facade.rotation.y = facing * PI / 2.0
		lot.add_child(facade)
		for row in floor_count:
			for bay in [-2.95, 0.0, 2.95]:
				# Keep the random stream stable when the sign replaces a window.
				_rng.randf()
				if facing==0 and row==0:continue
				if bay == 0.0 and (row == 0 or (row == 1 and facing == 0)):
					continue
				var height_at := 1.21 + row * 1.55
				var display := row == 0 and (restaurant or not industrial)
				var frame_width := 2.04 if display else (2.17 if downtown and row > 0 else 1.76)
				block(facade, Vector3(bay, height_at, 4.51), Vector3(frame_width, 1.22, 0.08), TRIM, false)
				var pane := block(facade, Vector3(bay, height_at, 4.57), Vector3(frame_width - 0.16, 1.075, 0.05), GLASS, false)
				if display:
					var laundry := not independent and not downtown and posmod(x + z * 5, 6) in [0, 2]
					pane.material_override = shop_glass[4 if kitchen else 3 if restaurant else (2 if laundry else posmod(hash(tile), 2))]
				elif tower:
					pane.material_override = tower_glass[tile]
				block(facade, Vector3(bay, height_at, 4.61), Vector3(0.07, 1.03, 0.04), TRIM, false)
				var sill := Vector3(bay, height_at - 0.62, 4.64)
				block(facade, sill, Vector3(1.9, 0.08, 0.31), wall, false)
				if row == 0:
					obstacle(facade, sill, Vector2(1.9, 0.31))
		if facing==0:continue
		block(facade, Vector3(0, 0.98, 4.615), Vector3(1.27, 1.72, 0.13), TRIM)
		obstacle(facade, Vector3(0, 0.59, 4.64), Vector2(1.9, 0.31))
		block(facade, Vector3(0, 1.24, 4.69), Vector3(1.05, 1.03, 0.07), GLASS)
		if facing != 0:
			block(facade, Vector3(0, 1.16, 4.74), Vector3(0.75, 0.063, 0.08), Color("97948a"))
		obstacle(facade, Vector3(0, 0.98, 4.64), Vector2(1.27, 0.28))
		block(facade, Vector3(0, 0.18, 4.83), Vector3(1.56, 0.13, 0.66), CURB)
		block(facade, Vector3(0, 2.11, 4.77), Vector3(8.7, 0.16, 0.73), trim)
		if restaurant:
			var fascia := trim if taco else Color("213b70")
			block(facade, Vector3(0, 2.54, 4.58), Vector3(3.80, 0.53, 0.13), fascia).material_override = _static_enamel(fascia)
			var badge := Color("fff0c8")
			block(facade, Vector3(-1.54, 2.52, 4.652), Vector3(0.31, 0.14, 0.018), badge, false)
			for i in (0 if taco else 3):
				block(facade, Vector3(-1.54 + (i - 1) * 0.117, 2.632, 4.652), Vector3(0.076, 0.09, 0.018), badge, false)
			var diner := _sign(facade, "TACO BELL" if taco else "WHITE CASTLE", Vector3(0.20, 2.54, 4.664), 48, Color("fff0d6"))
			diner.font = boulevard.display_font()
			diner.pixel_size = minf(0.0071, 2.88 / diner.font.get_string_size(diner.text, HORIZONTAL_ALIGNMENT_LEFT, -1, diner.font_size).x)
			diner.outline_size = 1
			lettering.mount(diner, 169.0)
			restaurant_signs.append(diner)
			if not taco:
				for column in range(-4, 5):
					block(facade, Vector3(column * 0.98, height + 0.55, 4.42), Vector3(0.57, 0.57, 0.7), wall)
	if restaurant:
		var light := OmniLight3D.new()
		light.position = Vector3(0, 2.21, 5.21)
		light.light_color = Color("ee79ff" if taco else "89d8cf")
		light.light_energy = 0.56
		light.omni_range = 4.7
		light.visible = night
		lot.add_child(light)
		restaurant_lights.append(light)
		var brand:="TACO BELL" if taco else "WHITE CASTLE"
		shopfronts.put(self,lot,trade,brand)
		var place:=lot.position + Vector3(0,0,6.1)
		restaurants.append(place)
		directory.register(brand,"BEAN BURRITOS  •  GAS + PASTE" if taco else "SLIDERS  •  GAS + PASTE",Vector2(place.x,place.z),Vector2.DOWN)
		if not taco:
			castle_stops.append(place)
			_frontage.blade(lot, "diner", Color("213b70"))
			if posmod(x - z, 4) == 0:
				drive_through.build_bay(self, lot)
			boulevard.architecture(lot, tile, height, wall, downtown, industrial, true, 0)
	elif kitchen:
		shopfronts.put(self,lot,trade,"THE DUTCH OVEN")
		DutchOven.install(self,lot)
		boulevard.architecture(lot,tile,height,wall,false,false,false,3)
	else:
		var shops := [
			["THE SPIN DOCTORS", "WE DE-TOOT\nYOUR SUIT", "Dev, your tux is ready. We got the fart out of the pants. Bring a jar if you want it back.", "DE-TOOT MY SUIT"],
			["FREQUENT FLYERS", "BEAN CLASS\nNOW BOARDING", "Crop dusting is a privilege. Wait until the drinks cart gets past you. Last time we lost a wheel.", "TOOT CLASS AIR"],
			["CLOUD NINE LAUNDRY", "AIR DRY\nAT YOUR RISK", "Someone left a fart in dryer six. We opened it and a fitted sheet climbed up the wall.", "STINK & SPIN"],
			["BEAN THERE", "BUY ONE\nLET ONE GO", "The chili comes with a little flag. Stick it in the ground at the spot where you first regret the chili.", "FARTISAN COFFEE"],
			["THE LAST STRAW", "MILKSHAKES\nEXTRA TOOT", "Whoever ordered the lactose-free shake got the regular one. We’re so sorry. We can hear you coming back.", "DAIRY AIR"],
			["DRAFT DODGERS", "FARTPROOF\nWINDOWS", "Our windows keep out 99% of farts. If you’re the one farting, we’ve made a terrible mistake.", "PANE IN THE BUTT"]
		]
		if downtown:
			shops = [
				["GAS CITY HOTEL", "TURN-DOWN\nSERVICE", "We turn down your sheets. You turn down the beans. Last night a duvet got sucked into the ceiling fan.", "THE WINDY INN"],
				["EXCHANGE TOWER", "SELL LOW\nSQUEAK HIGH", "A broker squeezed out a tiny fart on the trading floor. Three hundred people yelled SELL. He’s in charge now.", "GASDAQ"],
				["METRO OFFICES", "LIFT OUT\nOF ODOR", "To whoever farts on six and gets out on seven, your fart keeps going. I work on twelve. It knows my name.", "REAR ESTATE"],
				["GRAND ARCADE", "NO COINS\nJUST TOOTS", "Our fart-powered pinball machine is out of order. Mrs. Price got a free ball and blew it through the ceiling.", "FARTCADE"]
			]
		elif industrial:
			shops = [
				["SUSPICIOUS FREIGHT", "BOX YOUR GAS\nWE SHIP IT", "If the package smells like a fart, check the invoice. If you paid for two, there’s another one in the bubble wrap.", "AIR BISCUIT EXPRESS"],
				["DEPARTMENT OF AIR", "LICENSED\nCROP DUSTERS", "We’ve denied your crop dusting permit. The produce aisle is not a farm. Those people were buying lettuce.", "BUREAU OF TOOTS"],
				["ODOR IN THE COURT", "FREE SMELL\nCONSULTATION", "Did you smelt it? Did you dealt it? Stop answering questions. Our attorneys will be right over.", "SMELT & DELT"],
				["EXHAUSTED AUTO", "TAILPIPE\nSPECIALISTS", "Roy, your bus passed its emissions test. You didn’t. See us after lunch for a retest. Skip lunch.", "BUTT MUFFLERS"]
			]
		var shop_index := posmod(x + z * 5, shops.size())
		if independent:
			lot.set_meta("walk_in",true)
			other_shops.append({"lot":lot,"slot":independent_count})
			independent_count+=1
		else:
			_shop_sign(lot, shops[shop_index], shop_index, downtown, industrial)
		boulevard.architecture(lot, tile, height, wall, downtown, industrial, false, shop_index, historic)
	_street_furniture(lot)
	if (not industrial or restaurant) and not historic:
		var pavilion := seaside.architecture(lot, height, wall, downtown, restaurant, posmod(x * 7 + z * 3, 4))
		if pavilion:
			var center := Vector3(-0.72 if tile == Vector2i(-1, -1) else 0.0, height + 0.33 + 0.82 * pavilion, 0.94)
			var footprint := Vector3(6.28, 1.64 * pavilion, 6.28)
			register_camera_prop(lot, center, footprint)
			street_shadows.box(lot.position + center, footprint)
	_detail_frontage(lot, restaurant, industrial, downtown)
	if tile == ECHO_STATION_TILE:
		_build_echo_station(lot)
	if not restaurant:
		lot.set_meta("city_lot", true)
	if not restaurant and posmod(x - z * 2, 5) == 1:
		_newsstand(lot, draft_reading_spots.size())
	if posmod(x * 7 + z, 4) == 0:
		_billboard(lot, billboard_letters.size() / 2)
	_batch_lot(lot, true, true)

func _build_north_terrace() -> void:
	var terrace := Node3D.new()
	terrace.name = "NorthWindTerrace"
	var center := NORTH_TERRACE_BOUNDS.get_center()
	terrace.position = Vector3(center.x, 0, center.y)
	add_child(terrace)
	var deck := Color("887158")
	var deck_size := Vector3(NORTH_TERRACE_BOUNDS.size.x, 0.17, NORTH_TERRACE_BOUNDS.size.y)
	block(terrace, Vector3.UP * 0.065, deck_size, deck).material_override = timber(deck, true)
	var rail := Color("466062")
	var finish := _static_enamel(rail, 0.61, 0.52)
	for side: float in [-1.0, 1.0]:
		var edge := Vector3(side * 6.43, 0, 0)
		block(terrace, edge + Vector3.UP * 0.83, Vector3(0.15, 0.16, 14.0), rail).material_override = finish
		for z: float in [-6.92, -3.46, 0.0, 3.46, 6.92]:
			block(terrace, edge + Vector3(0, 0.56, z), Vector3(0.17, 0.82, 0.17), rail).material_override = finish
		obstacle(terrace, edge, Vector2(0.17, 14.0))
		register_camera_prop(terrace, edge + Vector3.UP * 0.59, Vector3(0.17, 0.86, 14.0))
		_bench(terrace, Vector3(side * 4.55, 0.16, -2.88), "NORTH WIND SERVICE\nPLEASE HOLD YOUR HAIR")
	var back := Vector3(0, 0.62, -6.99)
	block(terrace, back, Vector3(13.0, 0.92, 0.20), rail).material_override = finish
	obstacle(terrace, back, Vector2(13.0, 0.20))
	register_camera_prop(terrace, back, Vector3(13.0, 0.92, 0.20))
	for index in range(-4, 4):
		var post := Vector3((index + 0.5) * 1.48, 0.44, 6.25)
		block(terrace, post, Vector3(0.24, 0.61, 0.25), rail).material_override = finish
		block(terrace, post + Vector3.UP * 0.23, Vector3(0.252, 0.068, 0.262), GOLD).material_override = _static_enamel(GOLD)
		obstacle(terrace, post, Vector2(0.25, 0.26))
		register_camera_prop(terrace, post, Vector3(0.25, 0.61, 0.26))
	var board := Vector3(0, 1.37, -6.83)
	block(terrace, board, Vector3(3.24, 0.64, 0.10), rail).material_override = finish
	register_camera_prop(terrace, board, Vector3(3.24, 0.64, 0.10))
	var notice := _sign(terrace, "NORTH WIND TERRACE\nBREEZES LEAVE WITHOUT WARNING [G / L1]", board + Vector3.BACK * 0.057, 30, CREAM)
	notice.pixel_size = 0.0040
	notice.outline_size = 2
	var mast := Vector3(4.85, 0.15, -0.88)
	var mast_size := Vector3(0.16, 3.12, 0.16)
	block(terrace, mast + Vector3.UP * 1.56, mast_size, rail).material_override = finish
	block(terrace, mast + Vector3.UP * 0.09, Vector3(0.45, 0.18, 0.45), rail).material_override = finish
	obstacle(terrace, mast, Vector2(0.45, 0.45))
	register_camera_prop(terrace, mast + Vector3.UP * 1.56, mast_size)
	terrace_windsock = build_windsock(terrace, mast + Vector3.UP * 3.10, 1.2)
	var dial := mast + Vector3(0, 1.23, 0.13)
	block(terrace, dial, Vector3(1.12, 0.43, 0.14), rail).material_override = finish
	register_camera_prop(terrace, dial, Vector3(1.12, 0.43, 0.14))
	var dial_heading := _sign(terrace, "LIVE WIND · OUTBOUND", dial + Vector3(0, 0.10, 0.075), 26, CREAM)
	dial_heading.pixel_size = 0.0020
	dial_heading.outline_size = 1
	terrace_wind_label = _sign(terrace, "CALM", dial + Vector3(0, -0.065, 0.075), 32, GOLD)
	terrace_wind_label.pixel_size = 0.0028
	terrace_wind_label.outline_size = 1
	_build_terrace_airmail(terrace, finish)
	_batch_lot(terrace)

func _build_terrace_airmail(terrace: Node3D, finish: Material) -> void:
	var stand := terrace.to_local(TERRACE_MAIL_READER + Vector3(0, 0.73, -0.94))
	var metal := Color("466062")
	var stand_size := Vector3(0.72, 1.16, 0.45)
	block(terrace, stand, stand_size, metal).material_override = finish
	obstacle(terrace, stand, Vector2(stand_size.x, stand_size.z))
	register_camera_prop(terrace, stand, stand_size)
	var prompt := _sign(terrace, "PAPER AIR MAIL\nAIM A LETTER [G / L1]", stand + Vector3(0, 0.24, 0.232), 25, CREAM)
	prompt.pixel_size = 0.0020
	prompt.outline_size = 1
	var circle := TorusMesh.new()
	circle.inner_radius = TERRACE_MAIL_RING_RADIUS - 0.06
	circle.outer_radius = TERRACE_MAIL_RING_RADIUS
	circle.rings = 32
	circle.ring_segments = 8
	terrace_airmail_ring = MeshInstance3D.new()
	terrace_airmail_ring.mesh = circle
	terrace_airmail_ring.position = terrace.to_local(TERRACE_MAIL_LANDING)
	terrace_airmail_ring.scale.y = 0.06
	terrace_airmail_brass = _static_enamel(GOLD, 0.32, 0.08)
	terrace_airmail_ring.material_override = terrace_airmail_brass
	terrace_airmail_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terrace.add_child(terrace_airmail_ring)

func show_terrace_airmail_result(landing: Vector3, delivered: bool) -> void:
	var tint := Color("b5ed99") if delivered else Color("ffa68a")
	terrace_airmail_ring.material_override = material(tint, true)
	flash_interaction("AirMailLanding", "DELIVERED" if delivered else "MISSED", landing + Vector3.UP * 0.22, tint, null, 0.85)

func update_terrace_wind(wind: Vector3, seconds: float) -> void:
	const DIRECTIONS := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
	pose_windsock(terrace_windsock, wind, seconds)
	var speed := Vector2(wind.x, wind.z).length()
	var sector := posmod(roundi(atan2(wind.x, -wind.z) / (PI * 0.25)), DIRECTIONS.size())
	var reading := "CALM" if speed < 0.05 else "%s  ·  %.1f m/s" % [DIRECTIONS[sector], speed]
	if terrace_wind_label.text != reading:
		terrace_wind_label.text = reading

func _build_echo_station(lot: Node3D) -> void:
	var center := Vector3(1.6, 1.03, -5.15)
	var housing := Color("526b68")
	var frame := Color("292f36")
	var enamel := _static_enamel(housing, 0.54, 0.52)
	var trim := _static_enamel(frame, 0.62, 0.43)
	var body := Vector3(1.26, 1.48, 0.48)
	block(lot, center, body, housing).material_override = enamel
	block(lot, Vector3(center.x, 0.22, center.z), Vector3(1.14, 0.16, 0.41), frame).material_override = trim
	obstacle(lot, center, Vector2(body.x, body.z))
	register_camera_prop(lot, center, body)
	block(lot, center + Vector3(0, 0.53, -0.256), Vector3(1.08, 0.34, 0.035), frame).material_override = trim
	var title := _sign(lot, "MUNICIPAL ECHO STATION", center + Vector3(0, 0.54, -0.280), 30, CREAM)
	title.rotation.y = PI
	title.pixel_size = 0.0021
	title.outline_size = 1
	for row in 5:
		block(lot, center + Vector3(0.0, 0.13 - row * 0.065, -0.25), Vector3(0.77, 0.026, 0.024), frame).material_override = trim
	var button := Color("db9b55")
	block(lot, center + Vector3(0.44, -0.23, -0.26), Vector3(0.085, 0.080, 0.046), button).material_override = _static_enamel(button)
	echo_station_indicator = block(lot, center + Vector3(0.44, 0.18, -0.258), Vector3(0.075, 0.045, 0.04), Color("344e45"), false)
	echo_station_indicator.set_meta("dynamic_material", true)
	var instructions := _sign(lot, "REQUEST AN ECHO\nPRESS [G / L1]", center + Vector3(0.0, -0.36, -0.26), 28, CREAM)
	instructions.rotation.y = PI
	instructions.pixel_size = 0.0026
	instructions.outline_size = 1
	var console_at := Vector3(-2.15, 0.81, -5.15)
	var console_size := Vector3(0.79, 1.34, 0.37)
	block(lot, console_at, console_size, housing).material_override = enamel
	obstacle(lot, console_at, Vector2(console_size.x, console_size.z))
	register_camera_prop(lot, console_at, console_size)
	var fascia := console_at + Vector3(0, 0.38, -0.194)
	block(lot, fascia, Vector3(0.67, 0.35, 0.036), frame).material_override = trim
	echo_calibration_sign = _sign(lot, "FILE CALIBRATION\n[G / L1]", fascia + Vector3.FORWARD * 0.021, 28, CREAM)
	echo_calibration_sign.rotation.y = PI
	echo_calibration_sign.pixel_size = 0.0025
	echo_calibration_sign.outline_size = 1

func pulse_echo_station(taps: int, interval: float) -> void:
	if echo_station_pulse != null:
		echo_station_pulse.kill()
	var lit := material(Color("a8f7b5"), true)
	var idle := material(Color("344e45"))
	echo_station_indicator.material_override = lit
	echo_station_pulse = create_tween()
	for tap in taps:
		if tap > 0:
			echo_station_pulse.tween_interval(interval * 0.36)
			echo_station_pulse.tween_callback(func() -> void: echo_station_indicator.material_override = lit)
		echo_station_pulse.tween_interval(interval * 0.64)
		echo_station_pulse.tween_callback(func() -> void: echo_station_indicator.material_override = idle)

func _build_quiet_park(lot: Node3D) -> void:
	_build_quiet_park_parking(lot)
	var stone := Color("bb9473")
	var stone_finish := masonry_material(stone, false)
	for side: float in [-1.0, 1.0]:
		var bed := Vector3(side * 4.05, 0.39, 0.5)
		var size := Vector3(3.2, 0.53, 6.8)
		block(lot, bed, size, stone).material_override = stone_finish
		var soil := Color("51463c")
		block(lot, bed + Vector3.UP * 0.27, Vector3(2.95, 0.045, 6.55), soil).material_override = planter_soil
		obstacle(lot, bed, Vector2(size.x, size.z))
		register_camera_prop(lot, bed, size)
		for z: float in [-1.85, 2.4]:
			_tree(lot, Vector3(bed.x, 0.68, z))
		_garden_flowers(lot, Vector3(bed.x - side * 0.71, 0.687, 0.50), Color("b5a6d7"), 1)
		_garden_flowers(lot, Vector3(bed.x + side * 0.78, 0.687, 0.20), Color("e5c37c"), 0)
		var inscription := "DONATED ANONYMOUSLY\nTHE DONOR SAID SHHH" if side < 0.0 else "IN MEMORY OF\nTHE INDOOR VOICE"
		_bench(lot, Vector3(bed.x, 0.15, 4.5), inscription)
		var lamp_at := Vector3(side * 2.77, 0.85, 0.35)
		var housing := Color("414944")
		block(lot, lamp_at, Vector3(0.19, 0.38, 0.22), housing).material_override = _static_enamel(housing)
		var lens_at := lamp_at + Vector3(-side * 0.099, 0.075, 0)
		var lens := block(lot, lens_at, Vector3(0.012, 0.11, 0.15), Color("bc9e70"), false)
		lens.set_meta("dynamic_material", true)
		register_camera_prop(lot, lamp_at, Vector3(0.20, 0.38, 0.22))
		var path_light := OmniLight3D.new()
		path_light.name = "QuietParkPathLightWest" if side < 0.0 else "QuietParkPathLightEast"
		path_light.position = lens_at + Vector3(-side * 0.15, 0.045, 0)
		path_light.omni_range = 2.75
		path_light.light_color = Color("ffc389")
		path_light.light_energy = 0.80
		lot.add_child(path_light)
		path_light.visible = night
		time_changed.connect(path_light.set_visible)
		time_changed.connect(func(is_night: bool) -> void:
			lens.material_override = material(Color("ffd498") if is_night else Color("bc9e70"), is_night)
		)
	var horticulture := Vector3(-3.42, 0.92, -2.44)
	var plaque_color := Color("475c4b")
	var plaque_finish := _static_enamel(plaque_color)
	block(lot, horticulture + Vector3.DOWN * 0.14, Vector3(0.044, 0.27, 0.046), plaque_color).material_override = plaque_finish
	block(lot, horticulture, Vector3(0.79, 0.26, 0.045), plaque_color).material_override = plaque_finish
	var plant_label := _sign(lot, "HUSHWEED\nDOES NOT RESPOND TO SHOUTING\nREAD [G / L1]", horticulture + Vector3.FORWARD * 0.026, 25, CREAM)
	plant_label.rotation.y = PI
	plant_label.pixel_size = 0.0016
	plant_label.outline_size = 1
	register_camera_prop(lot, horticulture, Vector3(0.79, 0.26, 0.045))

	var sign_at := Vector3(0, 1.35, 4.6)
	var enamel := Color("36465a")
	var finish := _street_enamel(enamel)
	for x: float in [-1.68, 1.68]:
		block(lot, Vector3(x, 0.71, sign_at.z), Vector3(0.12, 1.12, 0.18), enamel).material_override = finish
	var sign_size := Vector3(3.65, 0.88, 0.18)
	var park_board := block(lot, sign_at, sign_size, enamel)
	park_board.name = "QuietParkSignBoard"
	park_board.material_override = finish
	park_board.set_meta("dynamic_material", true)
	park_board.set_instance_shader_parameter("street_name_plate", true)
	obstacle(lot, sign_at, Vector2(sign_size.x, sign_size.z))
	register_camera_prop(lot, sign_at, sign_size)
	var heading := _sign(lot, "MUNICIPAL QUIET PARK", sign_at + Vector3(0, 0.225, -0.096), 46, CREAM)
	lettering.mount(heading, 92.0)
	heading.rotation.y = PI
	heading.pixel_size = 0.0042
	heading.outline_size = 2
	var warning := _sign(lot, "SILENT BUT DEADLY IS STILL A VIOLATION", sign_at + Vector3(0, 0.050, -0.096), 30, CREAM)
	warning.rotation.y = PI
	warning.pixel_size = 0.0038
	warning.outline_size = 2
	var brass := Color("af915d")
	block(lot, sign_at + Vector3(0, -0.055, -0.091), Vector3(2.85, 0.012, 0.003), brass, false).material_override = _static_enamel(brass, 0.57, 0.62)
	quiet_park_trial_sign = _sign(lot, "TAKE THE QUIET TEST [G]", sign_at + Vector3.FORWARD * 0.096 + Vector3.DOWN * 0.22, 32, Color("e1ec99"))
	quiet_park_trial_sign.rotation.y = PI
	quiet_park_trial_sign.pixel_size = 0.0040
	_build_quiet_park_memorial(lot)

func _build_quiet_park_parking(lot: Node3D) -> void:
	var curb := lot.to_local(QUIET_PARK_CURB)
	var bay := Node3D.new()
	bay.name = "QuietParkParkingBay"
	bay.position = curb
	lot.add_child(bay)
	var half := QUIET_PARK_BAY_HALF_SIZE
	_road_paint(bay, Vector3(0, 0.014, half.y), Vector3(half.x * 2.0 + 0.09, 0.018, 0.09), CREAM)
	for side: float in [-1.0, 1.0]:
		_road_paint(bay, Vector3(side * half.x, 0.014, 0.0), Vector3(0.09, 0.018, half.y * 2.0), CREAM)
		_road_paint(bay, Vector3(side * (half.x - 0.38), 0.014, -half.y), Vector3(0.84, 0.018, 0.09), CREAM)

	var sign_at := curb + Vector3(3.05, 1.66, 2.25)
	var enamel := Color("38594f")
	var metal := _street_enamel(enamel)
	var post := Vector3(sign_at.x, 0.88, sign_at.z)
	block(lot, post, Vector3(0.095, 1.49, 0.11), enamel).material_override = metal
	obstacle(lot, post, Vector2(0.095, 0.11))
	register_camera_prop(lot, post, Vector3(0.095, 1.49, 0.11))
	var sign_size := Vector3(1.30, 0.61, 0.075)
	var board := block(lot, sign_at, sign_size, enamel)
	board.material_override = metal
	board.set_instance_shader_parameter("street_name_plate", true)
	board.set_meta("dynamic_material", true)
	register_camera_prop(lot, sign_at, sign_size)
	var notice := _sign(lot, "QUIET PARK PARKING\nNO HONKING\nSOUND TOWED AT OWNER'S EXPENSE", sign_at + Vector3.FORWARD * 0.042, 27, CREAM)
	notice.rotation.y = PI
	notice.pixel_size = 0.00255
	notice.outline_size = 1

func _build_quiet_park_memorial(lot: Node3D) -> void:
	var base := Vector3(0, 0.55, 2.05)
	var granite := Color("68636b")
	var granite_finish := masonry_material(granite, true)
	var bronze := Color("8a714d")
	var bronze_finish := _static_enamel(bronze, 0.68, 0.72)
	var base_size := Vector3(2.18, 0.80, 1.13)
	block(lot, base, base_size, granite).material_override = granite_finish
	block(lot, base + Vector3.UP * 0.45, Vector3(2.27, 0.13, 1.20), granite).material_override = granite_finish
	obstacle(lot, base, Vector2(2.27, 1.20))
	register_camera_prop(lot, base + Vector3.UP * 0.34, Vector3(2.27, 1.48, 1.20))
	var plaque := base + Vector3.FORWARD * 0.578
	block(lot, plaque, Vector3(1.92, 0.47, 0.035), bronze).material_override = bronze_finish
	var engraving := _sign(lot, "THE UNKNOWN MUFFLER\nIT GAVE ITS LAST RATTLE\nREAD DEDICATION [G]", plaque + Vector3.FORWARD * 0.021, 32, CREAM)
	engraving.rotation.y = PI
	engraving.pixel_size = 0.0033
	engraving.outline_size = 1
	var dedication_light := SpotLight3D.new()
	dedication_light.name = "MufflerDedicationLight"
	dedication_light.position = plaque + Vector3(0, 0.29, -0.19)
	dedication_light.light_color = Color("ffe0a2")
	dedication_light.light_energy = 1.08
	dedication_light.spot_range = 1.4
	dedication_light.spot_angle = 58.0
	lot.add_child(dedication_light)
	dedication_light.look_at(engraving.global_position)
	dedication_light.visible = night
	time_changed.connect(dedication_light.set_visible)

	for index in range(3):
		var part := MeshInstance3D.new()
		var shell := CylinderMesh.new()
		var body := index == 1
		shell.top_radius = 0.29 if body else 0.11
		shell.bottom_radius = shell.top_radius
		shell.height = 1.29 if body else 0.33
		shell.radial_segments = 24
		part.mesh = shell
		part.rotation.z = PI / 2.0
		part.position = base + Vector3((index - 1) * 0.78, 0.78, 0)
		part.material_override = bronze_finish
		lot.add_child(part)

func _build_overlook(lot: Node3D) -> void:
	var deck := Color("8d7159")
	block(lot, Vector3(0, 0.162, 0.7), Vector3(10.8, 0.035, 8.6), deck, false).material_override = timber(deck)
	var iron := Color("425456")
	var finish := _static_enamel(iron)
	for x: float in [-5.18, 0.0, 5.18]:
		block(lot, Vector3(x, 0.62, 4.79), Vector3(0.12, 0.89, 0.12), iron).material_override = finish
	for height: float in [0.48, 0.98]:
		block(lot, Vector3(0, height, 4.79), Vector3(10.49, 0.095, 0.10), iron).material_override = finish
	obstacle(lot, Vector3(0, 0, 4.79), Vector2(10.49, 0.12))
	register_camera_prop(lot, Vector3(0, 0.74, 4.79), Vector3(10.49, 0.62, 0.12))
	_bench(lot, Vector3(-3.55, 0.18, 2.65))
	_bench(lot, Vector3(3.55, 0.18, 2.65))
	var board := Vector3(-2.0, 1.25, -2.98)
	for side: float in [-1.0, 1.0]:
		var at := board + Vector3(side * 0.95, -0.54, 0)
		block(lot, at, Vector3(0.12, 1.19, 0.17), iron).material_override = finish
	block(lot, board, Vector3(2.22, 0.65, 0.20), iron).material_override = finish
	obstacle(lot, board, Vector2(2.22, 0.20))
	register_camera_prop(lot, board, Vector3(2.22, 0.65, 0.20))
	var lettering := _sign(lot, "LAST BREEZE OVERLOOK\nVIEWING PERMIT [G]", board + Vector3.FORWARD * 0.105, 29, CREAM)
	lettering.rotation.y = PI
	lettering.pixel_size = 0.0042
	lettering.outline_size = 1
	var brass := Color("ad9359")
	var scope := Vector3(1.48, 1.17, 3.48)
	block(lot, scope + Vector3.DOWN * 0.47, Vector3(0.19, 0.95, 0.18), iron).material_override = finish
	block(lot, scope + Vector3.DOWN * 0.88, Vector3(0.44, 0.14, 0.42), iron).material_override = finish
	obstacle(lot, scope, Vector2(0.44, 0.42))
	var tube := CylinderMesh.new()
	tube.top_radius = 0.13
	tube.bottom_radius = 0.17
	tube.height = 0.58
	var viewer := MeshInstance3D.new()
	viewer.mesh = tube
	viewer.position = scope
	viewer.rotation.x = PI / 2.0 - 0.12
	viewer.material_override = _static_enamel(brass, 0.42, 0.51)
	lot.add_child(viewer)
	register_camera_prop(lot, scope, Vector3(0.44, 0.40, 0.65))
	for end: float in [-1.0, 1.0]:
		var diameter := 0.35 if end < 0.0 else 0.29
		var rim := CylinderMesh.new()
		rim.top_radius = diameter * 0.5
		rim.bottom_radius = rim.top_radius
		rim.height = 0.055
		var ring := MeshInstance3D.new()
		ring.mesh = rim
		ring.material_override = _static_enamel(brass.lightened(0.23), 0.30, 0.68)
		ring.position.y = end * 0.282
		viewer.add_child(ring)
		var glass := CylinderMesh.new()
		glass.top_radius = diameter * 0.37
		glass.bottom_radius = glass.top_radius
		glass.height = 0.015
		var lens := MeshInstance3D.new()
		lens.mesh = glass
		lens.material_override = _static_enamel(Color("23454f"), 0.17, 0.67)
		lens.position.y = end * 0.314
		viewer.add_child(lens)
	overlook_viewer_prompt = _sign(lot, "USE VIEWER [G]", scope + Vector3.UP * 0.43, 28, CREAM)
	overlook_viewer_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	overlook_viewer_prompt.pixel_size = 0.0046
	overlook_viewer_prompt.visibility_range_end = 8.0

func _shop_sign(lot: Node3D, shop: Array, index: int, downtown: bool, industrial: bool) -> void:
	const SHOP_PAINT := [Color("065378"), Color("982649"), Color("662575"), Color("08704e"), Color("99412b"), Color("392683")]
	var fascia: Color = SHOP_PAINT[index]
	if industrial:
		fascia = fascia.lerp(Color("3f4243"), 0.57)
	elif downtown:
		fascia = fascia.lerp(Color("263543"), 0.37)
	var symbol: String = ["hang", "flight", "hang", "cup", "soda", "window"][index]
	_frontage.blade(lot, "office" if downtown else ("freight" if industrial else symbol), fascia)
	shopfronts.put(self,lot,index+(10 if industrial else 6 if downtown else 0),shop[3])
	var font := ThemeDB.fallback_font
	var notice := Vector3(2.54, 1.28, 4.631)
	block(lot, notice, Vector3(0.68, 0.22, 0.021), fascia, false).material_override = _static_enamel(fascia)
	var wording := String(shop[1]) + "\nREAD NOTICE [G]"
	var decal := _sign(lot, wording, notice + Vector3.BACK * 0.013, 24, Color("f3d6a0"))
	var text_width := 1.0
	for line in wording.split("\n"):
		text_width = maxf(text_width, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, decal.font_size).x)
	decal.pixel_size = minf(0.0025, 0.60 / text_width)
	decal.outline_size = 0
	lettering.mount(decal, 31.0)
	var prompt := _sign(lot, "NOTICE [G]", Vector3(1.70, 1.12, 5.75), 25, Color("f3d6a0"))
	prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	prompt.pixel_size = 0.0035
	prompt.outline_size = 4
	prompt.visibility_range_end = 3.2
	var reader := lot.to_global(Vector3(1.70, 0, 5.75))
	directory.register(shop[3],shop[1],Vector2(reader.x,reader.z),Vector2.DOWN)
	shop_notices[reader] = "%s · WINDOW NOTICE\n%s" % [shop[0], shop[2]]
	var locations: Array = shop_notice_locations.get_or_add(shop[0], [])
	locations.append(reader)

func masonry_material(wall: Color, concrete: bool) -> ShaderMaterial:
	return _wall_finish(wall, "tile" if concrete else "brick")

func _wall_finish(wall: Color, finish: String, grid:=Vector4.ZERO) -> ShaderMaterial:
	const CLADDING := {
		"brick": [preload("res://assets/brick_wall_001_Diffuse.jpg"), preload("res://assets/brick_wall_001_nor_gl.jpg"), 2.25],
		"tile": [preload("res://assets/concrete_tile_facade_Diffuse.jpg"), preload("res://assets/concrete_tile_facade_nor_gl.jpg"), 3.8],
		"factory": [preload("res://assets/materials/factory_brick_diff.jpg"), preload("res://assets/materials/factory_brick_nor_gl.jpg"), 1.5],
		"stucco": [preload("res://assets/materials/white_stucco_02_diff.jpg"), preload("res://assets/materials/white_stucco_02_nor_gl.jpg"), 1.8],
		"precast": [preload("res://assets/materials/precast_concrete_wall_diff.jpg"), preload("res://assets/materials/precast_concrete_wall_nor_gl.jpg"), 1.59]
	}
	# Measured AO, roughness and elevation centres keep distant LODs
	# consistent with the base wall tint. Scale relative to the tile size.
	const RELIEF := {
		"brick": [preload("res://assets/materials/brick_wall_001_arm.jpg"),
			preload("res://assets/materials/brick_wall_001_height.jpg"), Vector3(0.898,0.911,0.644), Vector3(1.52,2.8,1.18),0.010],
		"tile": [preload("res://assets/materials/concrete_tile_facade_arm.jpg"),
			preload("res://assets/materials/concrete_tile_facade_height.jpg"), Vector3(0.802,0.508,0.654), Vector3(1.26,3.5,1.12),0.005],
		"factory": [preload("res://assets/materials/factory_brick_arm.jpg"),
			preload("res://assets/materials/factory_brick_height.jpg"), Vector3(0.896,0.820,0.718), Vector3(1.81,0.98,1.75),0.011]
	}
	var key := [wall,finish,grid]
	if not _facade_materials.has(key):
		var masonry := ShaderMaterial.new()
		masonry.shader = _masonry
		masonry.set_shader_parameter("bay_plan",grid)
		if RELIEF.has(finish):
			var maps: Array = RELIEF[finish]
			masonry.set_shader_parameter("wall_arm", maps[0])
			masonry.set_shader_parameter("wall_height", maps[1])
			masonry.set_shader_parameter("scan_mean", maps[2])
			masonry.set_shader_parameter("scan_gain", maps[3])
			masonry.set_shader_parameter("depth_scale", maps[4])
		masonry.set_shader_parameter("wall_color", wall)
		masonry.set_shader_parameter("wall_photo", CLADDING[finish][0])
		masonry.set_shader_parameter("wall_normal", CLADDING[finish][1])
		masonry.set_shader_parameter("aggregate_normal",preload("res://assets/materials/gravel_concrete_03_nor_gl.jpg"))
		masonry.set_shader_parameter("aggregate_arm",preload("res://assets/materials/gravel_concrete_03_arm.jpg"))
		masonry.set_shader_parameter("tile_size", CLADDING[finish][2])
		masonry.set_shader_parameter("brickwork", finish in ["brick", "factory"])
		masonry.set_shader_parameter("precast", finish == "precast")
		_facade_materials[key] = masonry
	return _facade_materials[key]

func _sign(parent: Node3D, words: String, pos: Vector3, size: int, color: Color) -> Label3D:
	var sign := Label3D.new()
	sign.font = lettering.typeface
	sign.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sign.text = words
	sign.position = pos
	sign.font_size = size
	sign.pixel_size = 0.012
	sign.modulate = color
	sign.outline_size = 7
	sign.double_sided = false
	sign.visibility_range_end = 47.0
	parent.add_child(sign)
	return sign

func _street_furniture(lot: Node3D) -> void:
	var lamp_base := Vector3(-6.12, 0.235, 6.15)
	street_shadows.box(lot.to_global(lamp_base) + Vector3.UP * 1.5, Vector3(0.13, 3.1, 0.13))
	var post_finish := _static_enamel(TRIM)
	obstacle(lot, lamp_base, Vector2(0.32, 0.32))
	register_camera_prop(lot, Vector3(-6.12, 1.75, 6.15), Vector3(0.19, 3.20, 0.19))
	register_camera_prop(lot, Vector3(-6.12, 3.25, 6.58), Vector3(0.40, 0.20, 1.34))
	obstacle(lot, Vector3(5.81, 0, 5.84), Vector2(1.37, 1.38))
	block(lot, lamp_base, Vector3(0.32, 0.18, 0.32), TRIM).material_override = post_finish
	block(lot, lamp_base + Vector3.UP * 0.20, Vector3(0.20, 0.28, 0.20), TRIM).material_override = post_finish
	block(lot, Vector3(-6.12, 1.74, 6.15), Vector3(0.12, 3.2, 0.12), TRIM).material_override = post_finish
	block(lot, Vector3(-6.12, 3.28, 6.56), Vector3(0.13, 0.13, 0.92), TRIM).material_override = post_finish
	block(lot, Vector3(-6.12, 3.26, 6.99), Vector3(0.40, 0.17, 0.54), TRIM).material_override = post_finish
	var metal := Color("777b77")
	var fastener := material(metal)
	for side: float in [-1.0, 1.0]:
		block(lot, lamp_base + Vector3(side * 0.121, 0.095, -0.12), Vector3(0.034, 0.027, 0.032), metal, false).material_override = fastener
		block(lot, Vector3(-6.12 + side * 0.175, 3.16, 6.99), Vector3(0.035, 0.052, 0.47), TRIM).material_override = post_finish
	var lens := block(lot, Vector3(-6.12, 3.15, 6.99), Vector3(0.31, 0.055, 0.42), Color("b7ab91"), false)
	facade_batches.decal(lens, FacadeBatches.Kind.LENS)
	facade_batches.decal(_prop_shadow(lot, Vector3(-6.12, 0.161, 6.15), Vector2(0.52, 0.61)), FacadeBatches.Kind.SHADOW)
	facade_batches.decal(_prop_shadow(lot, Vector3(5.81, 0.161, 5.84), Vector2(1.5, 1.5)), FacadeBatches.Kind.SHADOW)
	var planter := Vector3(5.81, 0.28, 5.84)
	var stone := Color("81776a")
	var concrete := masonry_material(stone, true)
	block(lot, planter - Vector3.UP * 0.03, Vector3(1.29, 0.24, 1.30), stone).material_override = concrete
	for side: float in [-1.0, 1.0]:
		block(lot, planter + Vector3(side * 0.59, 0.12, 0), Vector3(0.19, 0.11, 1.38), stone).material_override = concrete
		block(lot, planter + Vector3(0, 0.12, side * 0.595), Vector3(0.99, 0.11, 0.19), stone).material_override = concrete
	var soil := Color("494034")
	block(lot, planter + Vector3.UP * 0.101, Vector3(1.0, 0.018, 1.01), soil, false).material_override = planter_soil
	var tile := Vector2i(floori(lot.position.x / BLOCK), floori(lot.position.z / BLOCK))
	var palm := tile.x >= -2 and posmod(tile.x - tile.y, 3) != 0
	facade_batches.decal(_prop_shadow(lot, planter + Vector3.UP * 0.116, Vector2(0.56,0.54)), FacadeBatches.Kind.SHADOW)
	seaside.plant(lot, planter + Vector3.UP * 0.109, 0.98, tile.x - tile.y)
	if palm:
		boulevard.palm(lot, Vector3(5.81, 0.385, 5.84), 0.83 + 0.064 * posmod(tile.x * 3 + tile.y, 5))
	else:
		_tree_trunk(lot, Vector3(5.81, 0.385, 5.84), 0.81)
		_canopy(lot, Vector3(5.81, 0.26, 5.84), 0.81)
	if posmod(roundi(lot.position.x / BLOCK) + roundi(lot.position.z / BLOCK) * 2, 4) == 0:
		var light := OmniLight3D.new()
		light.position = Vector3(-6.12, 3.06, 6.99)
		light.light_color = Color("ffc585")
		light.light_energy = 0.76
		light.omni_range = 10.4
		light.omni_attenuation = 1.22
		light.visible = night
		lot.add_child(light)
		street_lights.append(light)
	_add_lamp_pool(lot, Vector3(-5.40, 0.166, 5.83), Vector2(0.94, 0.67))
	_add_lamp_pool(lot, Vector3(-5.64, 0.032, 8.20), Vector2(0.92, 1.82))

func _add_lamp_pool(lot: Node3D, at: Vector3, stretch: Vector2) -> void:
	var pool := MeshInstance3D.new()
	pool.mesh = lamp_plane
	pool.material_override = lamp_pool_material
	pool.position = at
	pool.scale = Vector3(stretch.x, 1.0, stretch.y)
	pool.visible = night
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lot.add_child(pool)
	facade_batches.decal(pool, FacadeBatches.Kind.POOL)

func obstacle(parent: Node3D, at: Vector3, size: Vector2, movable = null) -> void:
	var center := parent.to_global(at)
	var origin := Vector2(center.x, center.z)
	var basis := parent.global_basis
	var x_axis := Vector2(basis.x.x, basis.x.z)
	var z_axis := Vector2(basis.z.x, basis.z.z)
	var size_on_ground := Vector2(size.x * x_axis.length(), size.y * z_axis.length())
	var half_bounds := (x_axis.abs() * size.x + z_axis.abs() * size.y) * 0.5
	var footprint := Rect2(origin - half_bounds, half_bounds * 2.0)
	var angled := not is_zero_approx(x_axis.x * x_axis.y) and not is_zero_approx(z_axis.x * z_axis.y)
	road_clearance.cover(footprint.grow(2.0 if angled else CAR_RADIUS))
	var index := angled_obstacles if angled else obstacles
	var shape: Variant = footprint
	if angled:
		var frame := Transform2D(x_axis.normalized(), z_axis.normalized(), origin)
		shape = [frame.affine_inverse(), Rect2(-size_on_ground * 0.5, size_on_ground)]
	# Index each shape in the neighboring cells that its collision margin can reach.
	var envelope := footprint.grow(2.0)
	for x in range(floori(envelope.position.x / PROP_CELL), floori(envelope.end.x / PROP_CELL) + 1):
		for z in range(floori(envelope.position.y / PROP_CELL), floori(envelope.end.y / PROP_CELL) + 1):
			var tile := Vector2i(x, z)
			if not index.has(tile):
				index[tile] = []
			index[tile].append(shape)
			if movable:
				movable.shapes.append([index[tile],shape])
	if movable:
		street_objects.place(movable,footprint)

func clear_at(point: Vector3, radius: float, entering_water:=false) -> bool:
	if maxf(absf(point.x),absf(point.z)) > LIMIT - radius:
		var tile := Vector2i(floori(point.x/BLOCK),floori(point.z/BLOCK))
		if not island.open_at(Vector2(point.x,point.z),radius,tile,entering_water):
			return false
	var lot := Vector2i(floori(point.x / BLOCK), floori(point.z / BLOCK))
	var at := Vector2(point.x, point.z)
	var cell := Vector2i(floori(at.x / PROP_CELL), floori(at.y / PROP_CELL))
	for boundary: Rect2 in obstacles.get(cell, NO_PROPS):
		if boundary.grow(radius).has_point(at):
			return false
	for shape: Array in angled_obstacles.get(cell, NO_PROPS):
		var bounds: Rect2 = shape[1]
		if bounds.grow(radius).has_point(shape[0] * at):
			return false
	if lot in PLAZAS:
		if delivered_poppy != null and delivered_poppy.visible and lot == PLAZAS[2] and poppy_planter_overlaps(point, radius):
			return false
		var middle := (Vector2(lot) + Vector2(0.5, 0.5)) * BLOCK
		return middle.distance_to(at) >= FOUNTAIN_RIM_RADIUS + radius
	if not _has_standard_building(lot):
		return true
	var bounds := _building_bounds(lot, radius)
	return at.x <= bounds.position.x or at.x >= bounds.end.x or at.y <= bounds.position.y or at.y >= bounds.end.y

func _has_standard_building(tile: Vector2i) -> bool:
	if tile.x < -HALF_CITY or tile.y < -HALF_CITY or tile.x >= HALF_CITY or tile.y >= HALF_CITY:
		return island.lots.has(tile)
	return tile != OVERLOOK_TILE and tile != NORTH_TERRACE_TILE and tile != QUIET_PARK_TILE and tile != museum.TILE and tile != slalom.TILE and tile != comedy_club.TILE and tile != public_art.TILE and tile != parking_exam.TILE and tile != freight_yard.TILE and tile != breeze_market.TILE and tile not in PLAZAS

func _building_bounds(tile: Vector2i, radius: float) -> Rect2:
	if island.lots.has(tile):
		return island.lots[tile].grow(radius)
	var center := (Vector2(tile) + Vector2(0.5, 0.5)) * BLOCK
	var extent := Vector2.ONE * (4.50 + radius)
	return Rect2(center - extent, extent * 2.0)

func poppy_planter_overlaps(point: Vector3, radius: float) -> bool:
	var offset := point - delivered_poppy.global_position
	return absf(offset.x) < POPPY_PLANTER_SIZE.x * 0.5 + radius and absf(offset.z) < POPPY_PLANTER_SIZE.z * 0.5 + radius

func slide(from: Vector3, motion: Vector3, radius: float, vehicles: Array[Node3D] = [], ignored: Node3D = null) -> Vector3:
	if motion == Vector3.ZERO:
		return from
	var result := from
	var steps := maxi(1, ceili(motion.length() / 0.45))
	var step := motion / float(steps)
	var nearby := _nearby(from, vehicles, 5.0 + motion.length())
	for index in steps:
		var x := result + Vector3(step.x, 0, 0)
		if step.x != 0.0 and _movement_clear(result, x, radius) and _vehicle_clear(result, x, radius, nearby, ignored):
			result = x
		var z := result + Vector3(0, 0, step.z)
		if step.z != 0.0 and _movement_clear(result, z, radius) and _vehicle_clear(result, z, radius, nearby, ignored):
			result = z
	return result

func _movement_clear(from: Vector3, to: Vector3, radius: float, entering_water:=false) -> bool:
	if not clear_at(to, radius, entering_water) or not _fountain_path_clear(from, to, radius):
		return false
	# Turning car probes can clip a corner even if both endpoints are clear.
	if from.x != to.x and from.z != to.z:
		var start := Vector2(from.x, from.z)
		var end := Vector2(to.x, to.z)
		var first := Vector2i((start.min(end) / BLOCK).floor())
		var last := Vector2i((start.max(end) / BLOCK).floor())
		for x in range(first.x, last.x + 1):
			for z in range(first.y, last.y + 1):
				var tile := Vector2i(x, z)
				if _has_standard_building(tile):
					var bounds := _building_bounds(tile, radius)
					if not bounds.has_point(start) and _crosses_footprint(start, end, bounds):
						return false
	return prop_path_clear(from, to, radius)

func prop_path_clear(from: Vector3, to: Vector3, radius: float, allow_destination_overlap := false) -> bool:
	if from == to:
		return true
	var start := Vector2(from.x, from.z)
	var end := Vector2(to.x, to.z)
	var first := Vector2i((start.min(end) / PROP_CELL).floor())
	var last := Vector2i((start.max(end) / PROP_CELL).floor())
	var sweep := Rect2(start, Vector2.ZERO).expand(end).grow(radius)
	for x in range(first.x, last.x + 1):
		for z in range(first.y, last.y + 1):
			var tile := Vector2i(x, z)
			for footprint: Rect2 in obstacles.get(tile, NO_PROPS):
				if not footprint.intersects(sweep, true):
					continue
				var bounds := footprint.grow(radius)
				# Allow an actor already overlapping an obstacle to move out of it.
				if not bounds.has_point(start) and not (allow_destination_overlap and bounds.has_point(end)) and _crosses_footprint(start, end, bounds):
					return false
			for shape: Array in angled_obstacles.get(tile, NO_PROPS):
				var frame: Transform2D = shape[0]
				var bounds: Rect2 = shape[1]
				bounds = bounds.grow(radius)
				var local_start := frame * start
				var local_end := frame * end
				if not bounds.has_point(local_start) and not (allow_destination_overlap and bounds.has_point(local_end)) and _crosses_footprint(local_start, local_end, bounds):
					return false
	return true

func _crosses_footprint(start: Vector2, end: Vector2, bounds: Rect2) -> bool:
	var motion := end - start
	var enter := 0.0
	var leave := 1.0
	for axis in [0, 1]:
		if is_zero_approx(motion[axis]):
			if start[axis] < bounds.position[axis] or start[axis] >= bounds.end[axis]:
				return false
			continue
		var near := (bounds.position[axis] - start[axis]) / motion[axis]
		var far := (bounds.end[axis] - start[axis]) / motion[axis]
		enter = maxf(enter, minf(near, far))
		leave = minf(leave, maxf(near, far))
		if enter >= leave:
			return false
	return true

func _fountain_path_clear(from: Vector3, to: Vector3, radius: float) -> bool:
	var tile := Vector2i(floori(to.x / BLOCK), floori(to.z / BLOCK))
	if tile not in PLAZAS or from == to:
		return true
	var center := (Vector2(tile) + Vector2(0.5, 0.5)) * BLOCK
	var start := Vector2(from.x, from.z)
	var end := Vector2(to.x, to.z)
	var rim_squared := pow(FOUNTAIN_RIM_RADIUS + radius, 2.0)
	if start.distance_squared_to(center) < rim_squared:
		return true
	var nearest := Geometry2D.get_closest_point_to_segment(center, start, end)
	return nearest.distance_squared_to(center) >= rim_squared





func _batch_lot(lot: Node3D, cull_details := true, fixed_facade := false) -> void:
	# Batch repeated facade pieces per lot, keeping separate bounds for frustum culling.
	var pieces: Array[MeshInstance3D] = []
	for child in lot.get_children():
		if child is MeshInstance3D and child.mesh == _cube and not child.has_meta("dynamic_material"):
			pieces.append(child)
		elif child is Node3D and not child.has_meta("movable_prop"):
			for item in child.get_children():
				if item is MeshInstance3D and item.mesh == _cube and not item.has_meta("dynamic_material"):
					pieces.append(item)
	var groups: Dictionary = {}
	for piece in pieces:
		var key := Vector2i(piece.material_override.get_instance_id(), piece.cast_shadow)
		if not groups.has(key):
			groups[key] = []
		groups[key].append(piece)
	var inverse := lot.global_transform.affine_inverse()
	for key in groups:
		var group: Array = groups[key]
		if fixed_facade and facade_batches.collect(self, group):
			continue
		if group.size() < 3:
			if cull_details:
				for piece: MeshInstance3D in group:
					_limit_detail(piece, piece.scale.abs())
			continue
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = _cube
		batch.instance_count = group.size()
		var largest := Vector3.ZERO
		for i in group.size():
			var piece: MeshInstance3D = group[i]
			largest = largest.max(piece.scale.abs())
			batch.set_instance_transform(i, inverse * piece.global_transform)
		var mesh := MultiMeshInstance3D.new()
		mesh.multimesh = batch
		mesh.material_override = group[0].material_override
		mesh.cast_shadow = key.y
		if cull_details:
			_limit_detail(mesh, largest)
		lot.add_child(mesh)
		for piece: MeshInstance3D in group:
			piece.free()

# Let the facade and its main silhouette carry the distant blocks. Rivets,
# trim and small shop fittings do not need draw calls across the entire map.
func _limit_detail(mesh: GeometryInstance3D, size: Vector3) -> void:
	# Keep both parts of every tower window for the full life of its wall.
	# Small, distant panes otherwise vanish at the shop-fittings cutoff.
	if tower_trim.has(mesh.material_override):
		return
	if mesh.material_override==_glass:
		mesh.visibility_range_end=198.
		mesh.visibility_range_end_margin=6.
		return
	var span := maxf(size.x, maxf(size.y, size.z))
	if span < 1.9 and mesh.visibility_range_end == 0.0:
		mesh.visibility_range_end = 60.0 + span * 44.0
		mesh.visibility_range_end_margin = mesh.visibility_range_end * 0.08



const FOUNTAIN_RIM_RADIUS := 1.95

func _build_plaza(lot: Node3D) -> void:
	park_notices.add_notice(self, lot, Vector3(3.05, 0, -5.56))
	var index := PLAZAS.find(Vector2i(floori(lot.position.x / BLOCK), floori(lot.position.z / BLOCK)))
	var blooms: Color = [Color("dac68c"), Color("9478a8"), Color("bb705d")][index]
	_build_plant_label(lot, index, blooms)
	var stone := Color("a6aaa2")
	var lawn := Color("597352")
	var plaza_paving := block(lot, Vector3(0, 0.137, 0), Vector3(13.98, 0.025, 13.98), stone)
	plaza_paving.name = "GardenPlazaPaving"
	plaza_paving.material_override = park_paving
	# Batching would discard this mesh's shader parameters.
	plaza_paving.set_meta("dynamic_material", true)
	plaza_paving.set_instance_shader_parameter("plaza_pattern", true)
	var paving_tint: Color = [Color("c59a65"), Color("8aa591"), Color("b77d69")][index]
	plaza_paving.set_instance_shader_parameter("plaza_inlay", Vector3(paving_tint.r, paving_tint.g, paving_tint.b))
	for x: float in [-4.25, 4.25]:
		for z: float in [-4.25, 4.25]:
			block(lot, Vector3(x, 0.17, z), Vector3(3.58, 0.154, 3.58), lawn).material_override = park_grass
			for edge: float in [-1.825, 1.825]:
				block(lot, Vector3(x + edge, 0.195, z), Vector3(0.10, 0.114, 3.75), stone).material_override = park_paving
				block(lot, Vector3(x, 0.195, z + edge), Vector3(3.55, 0.114, 0.10), stone).material_override = park_paving
			var tree_at := Vector3(x, 0.23, z)
			_prop_shadow(lot, Vector3(x,0.253,z),Vector2(1.61,1.5))
			if index == 0:
				obstacle(lot, tree_at, Vector2(0.25, 0.25))
				boulevard.palm(lot, tree_at, 1.31 + x * 0.025 + z * 0.042)
			else:
				_tree(lot, tree_at)
			_bench(lot, Vector3(x, 0.16, z + (1.5 if z < 0 else -1.5)))
			_garden_rail(lot, Vector3(x + signf(x) * 1.825, 0.25, z))
			_garden_flowers(lot, Vector3(x - signf(x) * 1.42, 0.25, z), blooms, index)
			# Frame the walking paths without encroaching on the fountain.
			for n in 4:
				var border := Vector3(x + signf(x) * (-1.33 + 0.89 * n), 0.25, z + signf(z) * 1.36)
				seaside.plant(lot, border, 1.04 + 0.18 * (n % 2), index + n)
				if n < 3:
					seaside.plant(lot, Vector3(x + signf(x) * 1.32, 0.25, z + signf(z) * (-1.31 + n * 0.88)), 0.92, index + n)
	var basin := CylinderMesh.new()
	basin.top_radius = 1.94
	basin.bottom_radius = 1.83
	basin.height = 0.42
	var plinth_mesh := CylinderMesh.new()
	plinth_mesh.top_radius = 1.87
	plinth_mesh.bottom_radius = FOUNTAIN_RIM_RADIUS
	plinth_mesh.height = 0.12
	var plinth := MeshInstance3D.new()
	plinth.name = "FountainPlinth"
	plinth.mesh = plinth_mesh
	plinth.position.y = 0.20
	plinth.material_override = _fountain_stone()
	lot.add_child(plinth)
	var base := MeshInstance3D.new()
	base.name = "FountainBasinStone"
	base.mesh = basin
	base.material_override = _fountain_stone()
	base.position.y = 0.38
	base.set_instance_shader_parameter("basin_masonry", true)
	var glaze: Color = [Color("52796e"), Color("9a7548"), Color("73618b")][index]
	var glaze_linear := glaze.srgb_to_linear()
	base.set_instance_shader_parameter("basin_glaze", Vector3(glaze_linear.r, glaze_linear.g, glaze_linear.b))
	lot.add_child(base)
	var rim := MeshInstance3D.new()
	rim.name = "FountainCoping"
	var coping := TorusMesh.new()
	coping.inner_radius = 1.745
	coping.outer_radius = FOUNTAIN_RIM_RADIUS
	coping.rings = 64
	coping.ring_segments = 12
	rim.mesh = coping
	rim.position.y = 0.592
	rim.material_override = base.material_override
	rim.set_instance_shader_parameter("coping_joints", true)
	lot.add_child(rim)
	var water := CylinderMesh.new()
	water.top_radius = 1.75
	water.bottom_radius = 1.75
	water.height = 0.025
	var pool := MeshInstance3D.new()
	pool.mesh = water
	pool.position.y = 0.594
	pool.material_override = _fountain_water
	pool.set_instance_shader_parameter("wishing_basin", PLAZAS[1] == Vector2i(floori(lot.position.x / BLOCK), floori(lot.position.z / BLOCK)))
	lot.add_child(pool)
	var fountain_tint: Color = [Color("8ce5d7"), Color("ffd591"), Color("d0b7ff")][index]
	var light_rgb := fountain_tint.srgb_to_linear()
	pool.set_instance_shader_parameter("night_glow", Vector3(light_rgb.r, light_rgb.g, light_rgb.b) * 0.30)
	_add_fountain_lights(lot, fountain_tint)
	_fountain_spray(lot, fountain_tint)
	block(lot, Vector3(0, 0.89, 0), Vector3(0.44, 0.83, 0.44), stone).material_override = base.material_override
	var bowl_mesh := CylinderMesh.new()
	bowl_mesh.bottom_radius = 0.24
	bowl_mesh.top_radius = 0.47
	bowl_mesh.height = 0.10
	var bowl := MeshInstance3D.new()
	bowl.name = "FountainUpperBowl"
	bowl.mesh = bowl_mesh
	bowl.position.y = 1.31
	bowl.material_override = base.material_override
	lot.add_child(bowl)
	var lip_mesh := TorusMesh.new()
	lip_mesh.inner_radius = 0.414
	lip_mesh.outer_radius = 0.474
	lip_mesh.rings = 32
	lip_mesh.ring_segments = 8
	var lip := MeshInstance3D.new()
	lip.mesh = lip_mesh
	lip.position.y = 0.059
	lip.material_override = base.material_override
	bowl.add_child(lip)
	var upper_water := CylinderMesh.new()
	upper_water.top_radius = 0.427
	upper_water.bottom_radius = 0.427
	upper_water.height = 0.012
	var surface := MeshInstance3D.new()
	surface.name = "UpperWater"
	surface.mesh = upper_water
	surface.position.y = 0.058
	surface.material_override = _fountain_water
	surface.set_instance_shader_parameter("night_glow", pool.get_instance_shader_parameter("night_glow"))
	bowl.add_child(surface)
	_add_fountain_overflow(bowl, pool, fountain_tint)
	_build_garden_entrance_sign(lot, index, paving_tint)
	if index == 0:
		duck_basin = pool
		duck_basin.set_instance_shader_parameter("duck_wake_enabled", true)
		_build_pond_duck(lot)
	var heading: String = ["DUCKS EXEMPT", "WISHES ACCEPTED", "BUBBLE LIMIT"][index]
	var bronze := Color("816542")
	var plaque_mount := Node3D.new()
	plaque_mount.name = "FountainOrdinancePlaque"
	plaque_mount.position = Vector3(0, 0.44, 1.935)
	lot.add_child(plaque_mount)
	block(plaque_mount, Vector3.ZERO, Vector3(0.59, 0.23, 0.026), bronze).material_override = _static_enamel(bronze, 0.6, 0.66)
	var inset := bronze.darkened(0.41)
	block(plaque_mount, Vector3.BACK * 0.017, Vector3(0.54, 0.184, 0.012), inset).material_override = _static_enamel(inset, 0.4, 0.47)
	for x: float in [-0.275, 0.275]:
		for y: float in [-0.098, 0.098]:
			block(plaque_mount, Vector3(x, y, 0.017), Vector3(0.015, 0.015, 0.010), bronze.lightened(0.21))
	var plaque := _sign(plaque_mount, heading + "\nREAD ORDINANCE [G]", Vector3.BACK * 0.025, 24, CREAM)
	plaque.pixel_size = 0.0022
	plaque.outline_size = 0
	var medallion := MeshInstance3D.new()
	medallion.name = "OrdinanceMedallion"
	var medal_mesh := CylinderMesh.new()
	medal_mesh.top_radius = 0.053
	medal_mesh.bottom_radius = 0.053
	medal_mesh.height = 0.018
	medallion.mesh = medal_mesh
	medallion.position = Vector3(0.222, 0.113, 0.021)
	medallion.rotation.x = PI / 2.0
	medallion.material_override = _static_enamel(bronze.lightened(0.28), 0.42, 0.68)
	plaque_mount.add_child(medallion)
	var emblem: String = ["≈", "¢", "○"][index]
	var engraving := _sign(plaque_mount, emblem, medallion.position + Vector3.BACK * 0.010, 23, inset)
	engraving.name = "OrdinanceEmblem"
	engraving.pixel_size = 0.0031
	engraving.outline_size = 0
	var reading_spot := lot.to_global(Vector3(0, 0, 2.85))
	var lamp := SpotLight3D.new()
	lamp.name = "OrdinanceLamp"
	lamp.position = Vector3(0, 0.19, 0.30)
	lamp.light_color = Color("ffdfa4")
	lamp.light_energy = 0.48
	lamp.spot_range = 0.8
	lamp.spot_angle = 48.0
	plaque_mount.add_child(lamp)
	lamp.look_at(plaque.global_position)
	lamp.visible = night
	time_changed.connect(lamp.set_visible)
	fountain_notices[reading_spot] = FOUNTAIN_ORDINANCES[index]
	fountain_notice_labels[reading_spot] = plaque
	fountain_notice_curbs[reading_spot] = lot.to_global(Vector3(0, 0, BLOCK * 0.5 - 2.5))
	if index == 1:
		wishing_spot = lot.to_global(Vector3(2.85, 0, 0))
		wishing_curb = lot.to_global(Vector3(BLOCK * 0.5 - 2.5, 0, 0))
		wishing_splash = _wishing_splash_sample()
		_build_wishing_directions(lot)
		var wish_mount := block(lot, Vector3(1.938, 0.44, 0), Vector3(0.032, 0.178, 0.49), bronze)
		wish_mount.name = "WishingFountainPlaque"
		wish_mount.material_override = _static_enamel(bronze, 0.6, 0.66)
		block(lot, Vector3(1.956, 0.44, 0), Vector3(0.009, 0.139, 0.45), inset).material_override = _static_enamel(inset, 0.4, 0.47)
		var wish_sign := _sign(lot, "MAKE A WISH [G]", Vector3(1.962, 0.44, 0), 24, CREAM)
		wishing_sign = wish_sign
		wish_sign.rotation.y = PI / 2.0
		wish_sign.pixel_size = 0.0028
		wish_sign.outline_size = 1
		var wish_lamp := SpotLight3D.new()
		wish_lamp.name = "WishingFountainSignLamp"
		wish_lamp.position = wish_sign.position + Vector3(0.32, 0.24, 0)
		wish_lamp.light_color = Color("ffe3a8")
		wish_lamp.light_energy = 0.54
		wish_lamp.spot_range = 0.85
		wish_lamp.spot_angle = 48.0
		lot.add_child(wish_lamp)
		wish_lamp.look_at(wish_sign.global_position)
		wish_lamp.visible = night
		time_changed.connect(wish_lamp.set_visible)
		wish_sign.shaded = not night
		time_changed.connect(func(is_night: bool) -> void: wish_sign.shaded = not is_night)

func _build_garden_entrance_sign(lot: Node3D, index: int, tint: Color) -> void:
	var signpost := Node3D.new()
	signpost.name = "GardenEntranceSign"
	signpost.position = Vector3(-1.86, 0.15, 6.05)
	lot.add_child(signpost)
	var post := Color("3a5148")
	var enamel := _static_enamel(post)
	for side: float in [-0.53, 0.53]:
		var foot := Vector3(side, 0, 0)
		block(signpost, foot + Vector3.UP * 0.47, Vector3(0.09, 0.94, 0.09), post).material_override = enamel
		block(signpost, foot + Vector3.UP * 0.047, Vector3(0.20, 0.094, 0.22), tint).material_override = masonry_material(tint, true)
		obstacle(signpost, foot, Vector2(0.20, 0.22))
	block(signpost, Vector3.UP * 0.88, Vector3(1.33, 0.33, 0.08), post).material_override = enamel
	block(signpost, Vector3(0, 1.036, 0.031), Vector3(1.32, 0.025, 0.032), tint).material_override = _static_enamel(tint)
	var titles := ["DUCK GARDEN", "BREEZE GARDEN", "APPEAL GARDEN"]
	var subtitles := ["DUCKS ON CITY BUSINESS", "WISHES ACCEPTED HERE", "PETALS MAY BE APPEALED"]
	var nameplate := _sign(signpost, titles[index], Vector3(0, 0.929, 0.046), 34, CREAM)
	lettering.mount(nameplate, 69.0)
	nameplate.pixel_size = 0.0038
	nameplate.outline_size = 1
	var subtitle := _sign(signpost, subtitles[index], Vector3(0, 0.805, 0.046), 22, CREAM)
	subtitle.pixel_size = 0.0026
	subtitle.outline_size = 0
	nameplate.shaded = not night
	subtitle.shaded = not night
	var exit_title := _sign(signpost, "SIDEWALK EXIT", Vector3(0, 0.929, -0.046), 34, CREAM)
	exit_title.rotation.y = PI
	exit_title.pixel_size = nameplate.pixel_size
	exit_title.outline_size = 1
	var exit_note := _sign(signpost, ["DUCKS STAY ON DUTY", "TAKE YOUR WISH WITH YOU", "APPEALS MAY FOLLOW"][index], Vector3(0, 0.805, -0.046), 22, CREAM)
	exit_note.rotation.y = PI
	exit_note.pixel_size = subtitle.pixel_size
	exit_note.outline_size = 0
	time_changed.connect(func(is_night: bool) -> void:
		nameplate.shaded = not is_night
		subtitle.shaded = not is_night
	)
	var lamp := SpotLight3D.new()
	lamp.name = "EntranceSignLamp"
	lamp.position = Vector3(0, 1.20, 0.23)
	lamp.light_color = Color("ffe4b7")
	lamp.light_energy = 0.72
	lamp.spot_range = 1.12
	lamp.spot_angle = 62.0
	signpost.add_child(lamp)
	lamp.look_at(subtitle.global_position)
	lamp.visible = night
	time_changed.connect(lamp.set_visible)

func _build_wishing_directions(lot: Node3D) -> void:
	var post := Node3D.new()
	post.name = "BreezeGardenDirections"
	post.position = Vector3(2.82, 0.15, 3.25)
	lot.add_child(post)
	obstacle(post, Vector3.ZERO, Vector2(0.24, 0.24))
	register_camera_prop(post, Vector3.UP * 0.79, Vector3(0.77, 0.57, 0.11))
	var iron := Color("496258")
	var finish := _static_enamel(iron)
	block(post, Vector3.UP * 0.46, Vector3(0.085, 0.92, 0.085), iron).material_override = finish
	var footing := Color("858980")
	block(post, Vector3.UP * 0.028, Vector3(0.24, 0.056, 0.24), footing).material_override = masonry_material(footing, true)
	block(post, Vector3.UP * 0.95, Vector3(0.77, 0.23, 0.067), iron).material_override = finish
	var directions := _sign(post, "WISHING FOUNTAIN ↑\nORDINANCE ←", Vector3(0, 0.95, 0.050), 24, CREAM)
	directions.pixel_size = 0.0025
	directions.outline_size = 1
	var service_color := Color("937848")
	var service_plate := block(post, Vector3(0, 0.756, 0.033), Vector3(0.48, 0.101, 0.041), service_color)
	service_plate.material_override = _static_enamel(service_color, 0.49, 0.53)
	var service_notice := _sign(post, "WISHES SUBJECT TO DUCK REVIEW", Vector3(0, 0.756, 0.058), 22, Color("261f19"))
	service_notice.pixel_size = 0.00118
	service_notice.outline_size = 0
	var ledger_at := Vector3(0, 0.548, 0.038)
	block(post, ledger_at, Vector3(0.52, 0.244, 0.047), iron).material_override = finish
	block(post, ledger_at + Vector3.BACK * 0.027, Vector3(0.44, 0.193, 0.009), CREAM, false).material_override = newsprint
	var clip := Color("a58d5f")
	block(post, ledger_at + Vector3(0, 0.086, 0.035), Vector3(0.15, 0.035, 0.018), clip, false).material_override = _static_enamel(clip)
	wishing_ledger = _sign(post, "", ledger_at + Vector3(0, -0.004, 0.035), 28, Color("392a24"))
	wishing_ledger.pixel_size = 0.00145
	wishing_ledger.outline_size = 0
	wishing_ledger.visibility_range_end = 10.0

func _build_pond_duck(lot: Node3D) -> void:
	pond_duck = Node3D.new()
	pond_duck.name = "PondDuck"
	lot.add_child(pond_duck)
	var feather := SphereMesh.new()
	for shape: Vector4 in [Vector4(0, 0.026, 0.40, 0.20), Vector4(0.13, 0.15, 0.16, 0.17)]:
		var piece := MeshInstance3D.new()
		piece.mesh = feather
		piece.position = Vector3(shape.x, shape.y, 0)
		piece.scale = Vector3(shape.z, shape.w, shape.w * 0.89)
		piece.material_override = _canvas(Color("b1ad91") if shape.x == 0.0 else Color("536b56"))
		pond_duck.add_child(piece)
	var neck := MeshInstance3D.new()
	neck.mesh = feather
	neck.position = Vector3(0.108, 0.094, 0)
	neck.scale = Vector3(0.134, 0.042, 0.123)
	neck.rotation.z = 0.25
	neck.material_override = _canvas(Color("dfd6b8"))
	pond_duck.add_child(neck)
	var bill := MeshInstance3D.new()
	bill.mesh = feather
	bill.position = Vector3(0.213, 0.132, 0)
	bill.scale = Vector3(0.116, 0.032, 0.078)
	bill.material_override = _static_enamel(Color("c89b55"), 0.58, 0.05)
	pond_duck.add_child(bill)
	var wing_finish := _canvas(Color("857f70"))
	var wing_patch := _canvas(Color("465487"))
	for side: float in [-1.0, 1.0]:
		var wing := MeshInstance3D.new()
		wing.mesh = feather
		wing.position = Vector3(-0.048, 0.054, side * 0.063)
		wing.scale = Vector3(0.243, 0.099, 0.065)
		wing.rotation.z = 0.13
		wing.material_override = wing_finish
		pond_duck.add_child(wing)
		var patch := MeshInstance3D.new()
		patch.mesh = feather
		patch.position = Vector3(-0.085, 0.050, side * 0.092)
		patch.scale = Vector3(0.115, 0.036, 0.018)
		patch.rotation.z = 0.16
		patch.material_override = wing_patch
		pond_duck.add_child(patch)
		var eye := MeshInstance3D.new()
		eye.mesh = feather
		eye.position = Vector3(0.158, 0.170, side * 0.063)
		eye.scale = Vector3(0.021, 0.020, 0.018)
		eye.material_override = _static_enamel(Color("262926"), 0.23, 0.0)
		pond_duck.add_child(eye)
	var permit_color := Color("a48c59")
	var permit := block(pond_duck, Vector3(0.112, 0.094, 0.072), Vector3(0.075, 0.052, 0.011), permit_color)
	permit.name = "DuckPermit"
	permit.material_override = _static_enamel(permit_color, 0.4, 0.52)
	var permit_text := _sign(pond_duck, "DUCK\n01", Vector3(0.112, 0.094, 0.079), 20, Color("302821"))
	permit_text.pixel_size = 0.00089
	permit_text.outline_size = 0
	pose_pond_duck(0.0)

func pose_pond_duck(seconds: float) -> void:
	var angle := seconds * 0.37
	pond_duck.position = Vector3(cos(angle) * 1.20, 0.64 + sin(seconds * 4.6) * 0.018, sin(angle) * 1.20)
	pond_duck.rotation.y = -angle - PI * 0.5
	duck_basin.set_instance_shader_parameter("duck_wake_pose", Vector4(pond_duck.position.x, pond_duck.position.z, -sin(angle), cos(angle)))

func toss_wishing_coin(toss_index := 0) -> void:
	const COIN_RADIUS := 0.037
	const LANDINGS := [
		Vector3(-1.82, 0.611, 0),
		Vector3(-2.03, 0.611, -0.46),
		Vector3(-1.92, 0.611, 0.52),
		Vector3(-2.29, 0.611, 0.17),
		Vector3(-2.24, 0.611, -0.75),
		Vector3(-2.31, 0.611, 0.80),
		Vector3(-2.88, 0.611, -0.98),
		Vector3(-3.19, 0.611, 0.82),
		Vector3(-3.44, 0.611, -0.57),
		Vector3(-3.58, 0.611, 0.12)
	]
	var finish_offset: Vector3 = LANDINGS[posmod(toss_index, LANDINGS.size())]
	var landing := wishing_spot + finish_offset
	var mesh := CylinderMesh.new()
	mesh.top_radius = COIN_RADIUS
	mesh.bottom_radius = COIN_RADIUS
	mesh.height = 0.008
	mesh.radial_segments = 24
	var coin := MeshInstance3D.new()
	coin.name = "WishingCoin"
	coin.mesh = mesh
	if _wishing_coin_brass.shader == null:
		_wishing_coin_brass.shader = preload("res://scripts/token_brass.gdshader")
		_wishing_coin_brass.set_shader_parameter("radius_scale", 0.34 / COIN_RADIUS)
	coin.material_override = _wishing_coin_brass
	coin.position = wishing_spot + Vector3.UP * 1.06
	add_child(coin)
	var flight := coin.create_tween()
	var apex := wishing_spot + Vector3(finish_offset.x * 0.58, 1.49, finish_offset.z * 0.58)
	flight.tween_property(coin, "position", apex, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	flight.tween_property(coin, "position", landing, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	flight.parallel().tween_property(coin, "rotation", Vector3(TAU, 0.0, TAU * 2.0), 0.32)
	flight.tween_callback(_wishing_coin_ripple.bind(landing))
	flight.tween_callback(coin.queue_free)

func _wishing_splash_sample() -> AudioStreamWAV:
	const RATE := 22050
	var samples := PackedByteArray()
	samples.resize(4096 * 2)
	var noise := RandomNumberGenerator.new()
	noise.seed = 671
	for frame in 4096:
		var time := float(frame) / RATE
		var plop := sin(TAU * (420.0 * time - 850.0 * time * time))
		var splash := 0.50 * plop * exp(-36.0 * time) + 0.27 * noise.randf_range(-1.0, 1.0) * exp(-64.0 * time)
		samples.encode_s16(frame * 2, roundi(splash * minf(time * 1200.0, 1.0) * 27000.0))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	clip.data = samples
	return clip

func _wishing_coin_ripple(at: Vector3) -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = 0.92
	ring.outer_radius = 1.0
	ring.rings = 32
	ring.ring_segments = 8
	var finish := StandardMaterial3D.new()
	finish.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	finish.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	finish.albedo_color = Color(0.68, 0.88, 0.86, 0.82)
	var ripple := MeshInstance3D.new()
	ripple.name = "WishingCoinRipple"
	ripple.mesh = ring
	ripple.material_override = finish
	ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ripple.position = at
	ripple.scale = Vector3(0.05, 0.10, 0.05)
	add_child(ripple)
	var wake_finish := finish.duplicate() as StandardMaterial3D
	wake_finish.albedo_color.a = 0.46
	var wake := MeshInstance3D.new()
	wake.name = "InnerRipple"
	wake.mesh = ring
	wake.material_override = wake_finish
	wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wake.scale = Vector3(0.36, 0.85, 0.36)
	ripple.add_child(wake)
	var splash := AudioStreamPlayer3D.new()
	splash.name = "CoinSplash"
	splash.max_distance = 9.0
	splash.volume_db = -13.0
	splash.stream = wishing_splash
	ripple.add_child(splash)
	splash.play()
	var fade := ripple.create_tween().set_parallel()
	fade.tween_property(ripple, "scale", Vector3(0.43, 0.10, 0.43), 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	fade.tween_property(wake, "scale", Vector3(0.69, 0.85, 0.69), 0.45).set_delay(0.10)
	fade.tween_property(finish, "albedo_color:a", 0.0, 0.55)
	fade.tween_property(wake_finish, "albedo_color:a", 0.0, 0.42).set_delay(0.13)
	fade.chain().tween_callback(ripple.queue_free)

func mark_fountain_ordinance(at: Vector3, read: bool) -> void:
	var plaque := fountain_notice_labels[at]
	var heading := plaque.text.get_slice("\n", 0)
	plaque.text = heading + ("\nORDINANCE READ [G]" if read else "\nREAD ORDINANCE [G]")
	plaque.modulate = Color("b9d7b0") if read else CREAM

func _build_plant_label(lot: Node3D, index: int, blooms: Color) -> void:
	var species: String = ["DUCK MARIGOLD", "BUREAUCRATIC LAVENDER", "APPEAL POPPY"][index]
	var advice: String = [
		"Deadhead after flowering. If a duck objects, ask to see its gardening permit.",
		"Thrives in full sun and partial approval. Allow six to eight weeks for the first bloom to clear committee.",
		"Water sparingly. If the petals fall, they have thirty days to appeal."
	][index]
	var at := Vector3(-2.67, 0.25, -3.51)
	var iron := Color("435748")
	var finish := _static_enamel(iron)
	obstacle(lot, at, Vector2(0.14, 0.18))
	obstacle(lot, at, Vector2(0.06, 0.61))
	block(lot, at + Vector3.UP * 0.28, Vector3(0.060, 0.56, 0.060), iron).material_override = finish
	var footing := Color("879085")
	block(lot, at + Vector3.UP * 0.018, Vector3(0.14, 0.036, 0.18), footing).material_override = masonry_material(footing, true)
	block(lot, at + Vector3.UP * 0.568, Vector3(0.045, 0.214, 0.61), iron).material_override = finish
	var enamel := Color("2d3e35")
	block(lot, at + Vector3(0.024, 0.561, 0), Vector3(0.012, 0.181, 0.57), enamel).material_override = _static_enamel(enamel)
	var color_band := block(lot, at + Vector3(0.031, 0.659, 0), Vector3(0.012, 0.026, 0.56), blooms)
	color_band.material_override = _static_enamel(blooms, 0.38, 0.19)
	var fastener_mesh := CylinderMesh.new()
	fastener_mesh.top_radius = 0.007
	fastener_mesh.bottom_radius = 0.007
	fastener_mesh.height = 0.004
	fastener_mesh.radial_segments = 8
	var steel := _static_enamel(Color("aaa99a"), 0.39, 0.68)
	for edge: float in [-0.261, 0.261]:
		var fastener := MeshInstance3D.new()
		fastener.mesh = fastener_mesh
		fastener.position = at + Vector3(0.032, 0.552, edge)
		fastener.rotation.z = PI / 2.0
		fastener.material_override = steel
		lot.add_child(fastener)
	var sign := _sign(lot, species + "\nPLANT LABEL [G]", at + Vector3(0.032, 0.579, 0), 23, CREAM)
	sign.rotation.y = PI / 2.0
	sign.pixel_size = 0.0019
	sign.outline_size = 0
	var accession := _sign(lot, ["PERMIT DUCK-01", "COMMITTEE COPY", "APPEAL EXHIBIT A"][index], at + Vector3(0.032, 0.494, 0), 23, Color("e4d5ac"))
	accession.rotation.y = sign.rotation.y
	accession.pixel_size = 0.00155
	accession.outline_size = 0
	var label_light := SpotLight3D.new()
	label_light.name = "PlantLabelLamp"
	label_light.position = at + Vector3(0.27, 0.82, 0)
	label_light.light_color = Color("ffe3ab")
	label_light.light_energy = 0.36
	label_light.spot_range = 0.72
	label_light.spot_angle = 46.0
	lot.add_child(label_light)
	label_light.look_at(sign.global_position)
	label_light.visible = night
	time_changed.connect(label_light.set_visible)
	var reading_spot := lot.to_global(Vector3(-1.83, 0, -3.51))
	garden_plant_labels[reading_spot] = species + "\n" + advice
	garden_field_notes[reading_spot] = [
		"The ducks have weeded out three unauthorized breadcrumbs.",
		"The tallest spike was promoted to acting chair. It has declined to sit.",
		"The petals won their appeal. The groundskeeper has been ordered to put them back."
	][index]
	garden_plant_signs[reading_spot] = sign
	garden_plant_colors[reading_spot] = blooms
	garden_plant_curbs[reading_spot] = lot.to_global(Vector3(-1.83, 0, -BLOCK * 0.5 + 2.5))
	if index == 2:
		poppy_spot = reading_spot
		delivered_poppy = Node3D.new()
		delivered_poppy.name = "AppealPoppySeedlings"
		delivered_poppy.position = at + Vector3(-0.33, 0, -0.42)
		lot.add_child(delivered_poppy)
		var pot := Color("905942")
		block(delivered_poppy, Vector3.UP * 0.081, Vector3(0.33, 0.162, 0.28), pot).material_override = masonry_material(pot, true)
		var rim := masonry_material(Color("ae7457"), true)
		for side: float in [-1.0, 1.0]:
			block(delivered_poppy, Vector3(0, 0.165, side * 0.146), Vector3(POPPY_PLANTER_SIZE.x, 0.03, 0.028), pot).material_override = rim
			block(delivered_poppy, Vector3(side * 0.171, 0.165, 0), Vector3(0.028, 0.03, 0.264), pot).material_override = rim
		var soil := Color("47382e")
		block(delivered_poppy, Vector3.UP * 0.159, Vector3(0.316, 0.021, 0.265), soil).material_override = planter_soil
		var petals := SphereMesh.new()
		var petal_material := material(blooms)
		var pollen_material := material(Color("432b29"))
		var leaf_material := material(Color("678848"))
		for x: float in [-0.10, 0.0, 0.10]:
			var height := 0.16 - absf(x) * 0.4
			var stalk := Node3D.new()
			stalk.position = Vector3(x, 0.19, 0)
			delivered_poppy.add_child(stalk)
			delivered_poppy_stems.append(stalk)
			var stem := block(stalk, Vector3.UP * height * 0.5, Vector3(0.012, height, 0.012), Color("526e3c"))
			stem.set_meta("dynamic_material", true)
			for direction: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
				var petal := MeshInstance3D.new()
				petal.mesh = petals
				petal.position = Vector3.UP * height + direction * 0.024
				petal.scale = Vector3(0.061, 0.023, 0.055)
				petal.material_override = petal_material
				stalk.add_child(petal)
			var center := MeshInstance3D.new()
			center.mesh = petals
			center.position.y = height + 0.011
			center.scale = Vector3(0.031, 0.013, 0.031)
			center.material_override = pollen_material
			stalk.add_child(center)
			for side: float in [-1.0, 1.0]:
				var leaf := MeshInstance3D.new()
				leaf.mesh = petals
				leaf.position = Vector3(side * 0.022, height * (0.52 + side * 0.10), 0)
				leaf.rotation.z = side * 0.36
				leaf.scale = Vector3(0.054, 0.012, 0.026)
				leaf.material_override = leaf_material
				stalk.add_child(leaf)
		var receipt := Node3D.new()
		receipt.name = "PlantingReceipt"
		receipt.position = Vector3(0.177, 0.096, 0)
		receipt.rotation.y = PI / 2.0
		delivered_poppy.add_child(receipt)
		block(receipt, Vector3.ZERO, Vector3(0.21, 0.103, 0.014), CREAM).material_override = newsprint
		var stamp := _sign(receipt, "FILED IN SOIL\nETA: 6–8 WEEDS", Vector3.BACK * 0.009, 20, Color("853c34"))
		stamp.pixel_size = 0.0013
		stamp.outline_size = 0
		var lamp := SpotLight3D.new()
		lamp.name = "PoppyPlanterLamp"
		lamp.position = Vector3(0.44, 0.56, 0)
		lamp.light_color = Color("ffe0a5")
		lamp.light_energy = 0.55
		lamp.spot_range = 1.06
		lamp.spot_angle = 40.0
		delivered_poppy.add_child(lamp)
		lamp.look_at(delivered_poppy.to_global(Vector3(0.08, 0.18, 0)))
		lamp.visible = night
		time_changed.connect(lamp.set_visible)
		delivered_poppy.hide()

func mark_plant_logged(at: Vector3, logged: bool) -> void:
	var sign := garden_plant_signs[at]
	sign.text = garden_plant_labels[at].get_slice("\n", 0) + ("\nFIELD NOTE [G]" if logged else "\nPLANT LABEL [G]")
	sign.modulate = Color("b9d7b0") if logged else CREAM

func _garden_flowers(lot: Node3D, at: Vector3, blooms: Color, species: int) -> void:
	const STEM_COUNT := 18
	var blossom := SphereMesh.new()
	blossom.radial_segments = 8
	blossom.rings = 4
	var clusters := MultiMesh.new()
	clusters.mesh = blossom
	clusters.transform_format = MultiMesh.TRANSFORM_3D
	clusters.use_colors = true
	var petals: int = [6, 4, 4][species]
	clusters.instance_count = STEM_COUNT * petals
	var centers := MultiMesh.new()
	centers.mesh = blossom
	centers.transform_format = MultiMesh.TRANSFORM_3D
	centers.instance_count = 0 if species == 1 else STEM_COUNT
	var foliage := MultiMesh.new()
	foliage.mesh = blossom
	foliage.transform_format = MultiMesh.TRANSFORM_3D
	foliage.instance_count = STEM_COUNT * 3
	for i in STEM_COUNT:
		var height := 0.095 + 0.018 * float(i % 4)
		if species == 1:
			height += 0.055
		var offset := Vector3(float(i % 3 - 1) * 0.115, height, (float(i) - 8.5) * 0.167)
		for petal in petals:
			var angle := TAU * float(petal) / petals + i * 0.41
			var spread: float = [0.039, 0.009, 0.045][species]
			var lift := petal * 0.039 if species == 1 else 0.0
			var size: Vector3 = [Vector3(0.064, 0.044, 0.057), Vector3(0.061 - petal * 0.009, 0.055, 0.061 - petal * 0.009), Vector3(0.082, 0.025, 0.065)][species]
			var pose := Transform3D(Basis(Vector3.UP, angle), offset + Vector3(cos(angle) * spread, lift, -sin(angle) * spread))
			pose.basis = pose.basis.scaled_local(size)
			var instance := i * petals + petal
			clusters.set_instance_transform(instance, pose)
			clusters.set_instance_color(instance, Color.WHITE.lerp(Color("b9a9a3"), float((i * 7 + petal) % 5) * 0.16))
		if species != 1:
			var crown := offset + Vector3.UP * (0.023 if species == 0 else 0.015)
			centers.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(0.035, 0.023, 0.035)), crown))
		var stem_height := height + (0.10 if species == 1 else 0.0)
		var stem_base := Vector3(offset.x, -0.012, offset.z)
		var stem_size := Vector3(0.018, stem_height + 0.012, 0.018)
		foliage.set_instance_transform(i * 3, Transform3D(Basis.from_scale(stem_size), stem_base + Vector3.UP * stem_size.y * 0.5))
		for leaf in 2:
			var side := float(leaf * 2 - 1)
			var tilt := Basis(Vector3.FORWARD, side * 0.86).scaled(Vector3(0.044, 0.084, 0.032))
			var position := offset + Vector3(side * 0.032, -height * 0.44, 0)
			foliage.set_instance_transform(i * 3 + leaf + 1, Transform3D(tilt, position))
	var bed := MultiMeshInstance3D.new()
	bed.name = "GardenFlowers_%d_%d" % [roundi(at.x * 100), roundi(at.z * 100)]
	bed.multimesh = clusters
	bed.material_override = material(blooms)
	bed.position = at
	lot.add_child(bed)
	var pollen := MultiMeshInstance3D.new()
	pollen.name = "FlowerCenters"
	pollen.multimesh = centers
	pollen.material_override = material(Color("ad7d3d").lerp(blooms.darkened(0.52), 0.45))
	bed.add_child(pollen)
	garden_flower_beds.append(bed)
	var stems := MultiMeshInstance3D.new()
	stems.name = "LeavesAndStems"
	stems.multimesh = foliage
	stems.material_override = material(Color("456141"))
	bed.add_child(stems)

func _garden_rail(lot: Node3D, at: Vector3) -> void:
	var rail := Node3D.new()
	rail.name = "GardenRail"
	rail.position = at
	lot.add_child(rail)
	var iron := Color("46564e")
	var finish := _static_enamel(iron, 0.54, 0.49)
	var casting := _static_enamel(iron.darkened(0.18), 0.73, 0.39)
	obstacle(rail, Vector3.ZERO, Vector2(0.12, 2.36))
	for height: float in [0.16, 0.43]:
		block(rail, Vector3.UP * height, Vector3(0.038, 0.038, 2.26), iron).material_override = finish
	var cap_mesh := SphereMesh.new()
	cap_mesh.radius = 0.047
	cap_mesh.height = 0.076
	cap_mesh.radial_segments = 10
	cap_mesh.rings = 5
	for i in 9:
		var offset := (i - 4) * 0.28
		var structural := i % 4 == 0
		var width := 0.07 if structural else 0.025
		block(rail, Vector3(0, 0.24, offset), Vector3(width, 0.48, width), iron).material_override = finish
		if structural:
			block(rail, Vector3(0, 0.015, offset), Vector3(0.12, 0.03, 0.12), iron).material_override = casting
			block(rail, Vector3(0, 0.047, offset), Vector3(0.096, 0.034, 0.096), iron).material_override = casting
			block(rail, Vector3(0, 0.453, offset), Vector3(0.088, 0.027, 0.088), iron).material_override = casting
			var cap := MeshInstance3D.new()
			cap.mesh = cap_mesh
			cap.position = Vector3(0, 0.485, offset)
			cap.material_override = finish
			rail.add_child(cap)
	var bronze := Color("a78c58")
	var inward := -signf(at.x)
	var badge := block(rail, Vector3(inward * 0.024, 0.32, 0), Vector3(0.025, 0.102, 0.19), bronze, false)
	badge.material_override = _static_enamel(bronze, 0.38, 0.65)
	var mark := _sign(rail, "GAS CITY\nPARKS", Vector3(inward * 0.038, 0.32, 0), 24, Color("332923"))
	mark.rotation.y = inward * PI / 2.0
	mark.pixel_size = 0.00083
	mark.outline_size = 0
	mark.visibility_range_end = 7.0

func _add_fountain_lights(lot: Node3D, tint: Color) -> void:
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * 1.61, 0.59, 0)
		var trim := Color("55605a")
		block(lot, at, Vector3(0.23, 0.08, 0.29), trim).material_override = _static_enamel(trim)
		var lens := block(lot, at + Vector3.UP * 0.05, Vector3(0.14, 0.03, 0.20), Color("9bbab8"), false)
		lens.set_meta("dynamic_material", true)
		lens.set_meta("night_tint", tint)
		fountain_lamps.append(lens)
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 1.15, 0)
	glow.light_color = tint
	glow.light_energy = 0.72
	glow.light_specular = 0.32
	glow.omni_range = 5.6
	glow.omni_attenuation = 1.4
	glow.visible = night
	lot.add_child(glow)
	fountain_lights.append(glow)

var fountain_stone := ShaderMaterial.new()

func _fountain_stone() -> ShaderMaterial:
	if fountain_stone.shader == null:
		fountain_stone.shader = preload("res://scripts/fountain_stone.gdshader")
		fountain_stone.set_shader_parameter("stone", preload("res://assets/concrete_tile_facade_Diffuse.jpg"))
	return fountain_stone

func _tree(parent: Node3D, at: Vector3) -> void:
	obstacle(parent, at, Vector2(0.25, 0.25))
	_tree_trunk(parent, at, 1.05)
	_canopy(parent, at, 1.05)

const TREE_PROFILES := [
	Vector3(1.0, 1.0, 1.0),
	Vector3(0.73, 1.28, 0.76),
	Vector3(1.26, 0.94, 1.14),
]

func _tree_profile(world_at: Vector3) -> int:
	return posmod(roundi(world_at.x * 3.1) + roundi(world_at.z * 5.9), TREE_PROFILES.size())

func _tree_trunk(parent: Node3D, at: Vector3, spread: float) -> void:
	var world_at := parent.to_global(at)
	var profile: Vector3 = TREE_PROFILES[_tree_profile(world_at)]
	var stem := Vector3(0.05, 1.87 * profile.y, 0.03) * spread
	var limbs:=MultiMesh.new()
	limbs.transform_format=MultiMesh.TRANSFORM_3D
	limbs.mesh=branch_mesh
	limbs.instance_count=16
	limbs.visible_instance_count=0
	for j in 6:
		var angle:=j*2.399+world_at.x
		var root:=Vector3(cos(angle)*0.33,-0.035,sin(angle)*0.33)
		_branch(limbs,at+Vector3.UP*(0.21+0.065*sin(j*3.6)),at+root,0.117*spread)
	_branch(limbs, at, at + stem, 0.23 * spread)
	register_camera_prop(parent, at + stem * 0.5, Vector3(0.28 * spread, stem.y, 0.28 * spread))
	var phase := world_at.x * 0.59 + world_at.z * 0.79
	for i in 3:
		var angle := phase + i * TAU / 3.0
		var fork := at + Vector3(0.03, 1.02 + i * 0.16, 0.02) * profile * spread
		var tip := at + Vector3(cos(angle) * 0.68, 2.04 + i * 0.09, sin(angle) * 0.68) * profile * spread
		var elbow:=fork.lerp(tip,0.59)-Vector3.UP*0.16
		_branch(limbs, fork, elbow, 0.11 * spread)
		_branch(limbs, elbow, tip, 0.073 * spread)
		_branch(limbs,elbow,tip+Vector3(sin(angle)*0.42,0.22,-cos(angle)*0.42),0.051*spread)

	var trunk:=MultiMeshInstance3D.new()
	trunk.name="Bark"
	trunk.multimesh=limbs
	trunk.material_override=bark
	trunk.visibility_range_end=275.
	trunk.visibility_range_end_margin=20.
	parent.add_child(trunk)

func _branch(limbs:MultiMesh,start:Vector3,tip:Vector3,width:float)->void:
	var basis:=Basis(Quaternion(Vector3.UP,start.direction_to(tip)))
	var size:=Vector3(width,start.distance_to(tip),width)
	var index:=limbs.visible_instance_count
	limbs.set_instance_transform(index,Transform3D(basis*Basis.from_scale(size),(start+tip)*.5))
	limbs.visible_instance_count=index+1

# Shared sprays give an open, shadow-casting crown with a single draw per tree.
func _canopy(parent: Node3D, at: Vector3, spread: float) -> void:
	var world_at := parent.to_global(at)
	var variant := _tree_profile(world_at)
	var profile: Vector3 = TREE_PROFILES[variant]
	street_shadows.box(world_at + Vector3.UP * profile.y * spread, Vector3(0.18, 2.0 * profile.y * spread, 0.18))
	street_shadows.box(world_at + Vector3.UP * 2.08 * profile.y * spread, Vector3(1.82, 1.14, 1.78) * profile * spread)
	var phase := world_at.x * 0.59 + world_at.z * 0.79
	var spray := MultiMesh.new()
	spray.transform_format = MultiMesh.TRANSFORM_3D
	spray.mesh = leaves.crowns[variant]
	spray.instance_count = 9
	for i in spray.instance_count:
		var angle := phase + float(i) * 2.39996
		var radius := (0.61 if i < 6 else 0.28) + 0.139 * sin(i * 3.31 + phase)
		var height := 1.88 + i * 0.127 + 0.126 * cos(angle * 2.4)
		var center := at + Vector3(sin(angle) * radius, height, cos(angle) * radius) * profile * spread
		var size := Vector3(1.28, 1.02, 1.31) * profile * spread * (1.0 - i * 0.024)
		var basis := Basis(Vector3.UP, angle).rotated(Vector3.RIGHT,0.17*sin(phase+i)).scaled(size)
		spray.set_instance_transform(i,Transform3D(basis,center))
	var crown := MultiMeshInstance3D.new()
	crown.name = "StreetTreeCrown"
	crown.multimesh = spray
	crown.material_override = leaves.finishes[variant]
	crown.visibility_range_end=275.
	crown.visibility_range_end_margin=20.
	parent.add_child(crown)

func _bench(owner_lot: Node3D, location: Vector3, inscription := "") -> void:
	var parent := Node3D.new()
	parent.name = "TimberBench"
	parent.position = location
	owner_lot.add_child(parent)
	var at := Vector3.ZERO
	var seat := street_objects.register(parent,&"bench",&"wood",73.0,2.65,Vector3(1.62,0.96,0.60))
	street_shadows.box(parent.to_global(at + Vector3.UP * 0.44), Vector3(1.74, 0.31, 0.49))
	street_shadows.box(parent.to_global(at + Vector3(0, 0.75, -0.24)), Vector3(1.74, 0.34, 0.10))
	const INSCRIPTIONS := [
		"IN MEMORY OF\nTHE LAST GOOD BREEZE",
		"RESERVED FOR\nPEOPLE BETWEEN EXCUSES",
		"PUBLIC SEATING\nPRIVATE REGRETS",
		"TAKE A LOAD OFF\nTHE CITY HAS ENOUGH",
		"EST. 1986\nSTILL WAITING FOR THE BUS",
		"PLEASE SIT\nWITH THE WIND",
		"SEAT RESERVED FOR\nTHE NEXT BAD IDEA",
		"NO LOITERING\nWITHOUT A SNACK",
		"IN HONOR OF\nA VERY LONG LUNCH",
		"COMPLAINTS DEPT.\nHAVE A SEAT",
		"DONATED BY\nTHE STANDING COMMITTEE",
		"WET PAINT\nEST. 1994",
		"OUT OF OFFICE\nBACK WHEN THE WIND TURNS",
		"SIT AT YOUR OWN RISK\nSTAND AT YOUR OWN PACE",
		"PHASE ONE COMPLETE\nTHE CHAIR IS NEXT",
	]
	obstacle(parent, at + Vector3.FORWARD * 0.015, Vector2(1.62, 0.60),seat)
	register_camera_prop(parent, at + Vector3(0, 0.485, 0), Vector3(1.62, 0.09, 0.53),seat)
	register_camera_prop(parent, at + Vector3(0, 0.739, -0.25), Vector3(1.62, 0.36, 0.09),seat)
	seat.shadow = _prop_shadow(parent, at + Vector3.UP * 0.009, Vector2(1.85, 0.72))
	var wood := Color("8a6348")
	var iron := Color("454c49")
	var finish := _static_enamel(iron, 0.36, 0.28)
	var fastener := _static_enamel(Color("777971"), 0.35, 0.69)
	for x: float in [-0.68, 0.68]:
		block(parent, at + Vector3(x, 0.034, 0), Vector3(0.17, 0.068, 0.49), iron).material_override = finish
		for z: float in [-0.19, 0.17]:
			block(parent, at + Vector3(x, 0.23, z), Vector3(0.085, 0.46, 0.084), iron).material_override = finish
		block(parent, at + Vector3(x, 0.71, -0.258), Vector3(0.082, 0.41, 0.079), iron).material_override = finish
		block(parent, at + Vector3(x, 0.663, -0.028), Vector3(0.091, 0.062, 0.44), iron).material_override = finish
		var arm := wood.lightened(0.12)
		block(parent, at + Vector3(x, 0.71, -0.028), Vector3(0.115, 0.037, 0.46), arm).material_override = timber(arm)
	for i in 4:
		var slat := wood.lightened(i * 0.021)
		block(parent, at + Vector3(0, 0.49, -0.21 + i * 0.14), Vector3(1.62, 0.075, 0.11), slat).material_override = timber(slat)
		block(parent, at + Vector3(0, 0.60 + i * 0.095, -0.25), Vector3(1.62, 0.071, 0.075), slat).material_override = timber(slat)
		for x: float in [-0.68, 0.68]:
			block(parent, at + Vector3(x, 0.529, -0.21 + i * 0.14), Vector3(0.021, 0.007, 0.021), iron, false).material_override = fastener
			block(parent, at + Vector3(x, 0.60 + i * 0.095, -0.209), Vector3(0.020, 0.020, 0.008), iron, false).material_override = fastener
	var brass := Color("b49b64")
	block(parent, at + Vector3(0, 0.792, -0.206), Vector3(0.40, 0.085, 0.012), brass, false).material_override = _static_enamel(brass, 0.0, 0.72)
	var pin := brass.darkened(0.36)
	for side: float in [-0.182, 0.182]:
		block(parent, at + Vector3(side, 0.792, -0.198), Vector3(0.012, 0.012, 0.005), pin, false).material_override = _static_enamel(pin, 0.42, 0.53)
	if inscription.is_empty():
		var spot := parent.to_global(at)
		inscription = INSCRIPTIONS[posmod(hash(Vector2i(roundi(spot.x * 10.0), roundi(spot.z * 10.0))), INSCRIPTIONS.size())]
	var plaque := _sign(parent, inscription, at + Vector3(0, 0.792, -0.198), 32, Color("29241a"))
	plaque.name = "BenchInscription"
	var line_width := 1.0
	var font := ThemeDB.fallback_font
	for line in inscription.split("\n"):
		line_width = maxf(line_width, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, plaque.font_size).x)
	plaque.pixel_size = minf(0.00092, 0.34 / line_width)
	plaque.outline_size = 0
	plaque.visibility_range_end = 7.0
	var reading_spot := parent.to_global(at + Vector3.BACK * 0.82)
	reading_spot.y = 0.0
	bench_plaques[reading_spot] = inscription
	street_objects.link_prompt(seat,bench_plaques,reading_spot)
	fittings.pack(parent, _cube, 154.0)

func _detail_frontage(lot: Node3D, restaurant: bool, industrial: bool, downtown: bool) -> void:
	if industrial and not restaurant:
		block(lot, Vector3(0, 0.98, 4.55), Vector3(2.14, 1.71, 0.08), TRIM)
		for i in 9:
			block(lot, Vector3(0, 0.24 + i * 0.176, 4.606), Vector3(1.98, 0.134, 0.05), TRIM).material_override = _static_enamel(Color("76746d"))
		var crate := Color("82624b")
		for x: float in [-3.2, 3.2]:
			obstacle(lot, Vector3(x, 0, 5.11), Vector2(1.21, 0.86))
			block(lot, Vector3(x, 0.52, 5.11), Vector3(1.21, 0.74, 0.86), crate).material_override = timber(crate)
			block(lot, Vector3(x, 0.51, 5.55), Vector3(1.13, 0.10, 0.035), crate.lightened(0.17))
		return
	_bench(lot, Vector3(3.1, 0.15, 5.97))
	_build_litter_bin(lot)
	var tile := Vector2i(floori(lot.position.x / BLOCK), floori(lot.position.z / BLOCK))
	var notice: String = "JOBS   [G / L1]" if tile == DutchOven.TILE else "OPEN"
	if lot.has_meta("walk_in") and tile!=DutchOven.TILE:return
	var sign_at := Vector3(-3.31, 1.50, 4.65)
	var backing := Color("2b3336")
	block(lot, sign_at - Vector3.BACK * 0.015, Vector3(0.76, 0.19, 0.020), backing, false).material_override = _static_enamel(backing)
	var shop_sign := _sign(lot, notice, sign_at, 24, Color("ff9690"))
	shop_sign.pixel_size = 0.0031
	shop_sign.outline_size = 1
	shop_sign.no_depth_test = false
	lettering.mount(shop_sign, 42.0)
	if tile == DutchOven.TILE:
		shop_sign.modulate = DutchOven.BUTTER
		shop_sign.pixel_size = .00355
	else:
		shop_sign.visible = night
		neon_signs.append(shop_sign)

func _office_entrance(lot: Node3D) -> void:
	const DIRECTORIES := [
		"CHECK-IN →\nCHECKOUT IS EMOTIONAL",
		"TRADING FLOOR →\nNO SPECULATIVE BREATHING",
		"RECEPTION →\nVENTILATION COMPLAINTS: FLOOR 6",
		"ARCADE →\nCHANGE MACHINE ACCEPTS REGRET"
	]
	var steel := Color("464f51")
	var trim := Color("8a7861")
	block(lot, Vector3(0, 2.23, 5.06), Vector3(2.92, 0.14, 1.04), steel).material_override = _static_enamel(steel)
	block(lot, Vector3(0, 2.16, 5.42), Vector3(2.78, 0.055, 0.14), trim)
	for side: float in [-1.0, 1.0]:
		block(lot, Vector3(side * 1.27, 1.47, 4.79), Vector3(0.10, 1.38, 0.20), trim)
		block(lot, Vector3(side * 0.82, 2.148, 5.16), Vector3(0.41, 0.025, 0.16), CREAM, false, true)
	var directory := _sign(lot, "LOBBY  ·  VISITORS", Vector3(0, 2.225, 5.591), 25, CREAM)
	directory.pixel_size = 0.0045
	lettering.mount(directory, 65.0)
	var tile_x := floori(lot.position.x / BLOCK)
	var tile_z := floori(lot.position.z / BLOCK)
	var notice := Vector3(1.27, 1.37, 4.909)
	block(lot, notice, Vector3(0.66, 0.29, 0.045), steel).material_override = _static_enamel(steel)
	var plaque := _sign(lot, DIRECTORIES[posmod(tile_x + tile_z * 3, DIRECTORIES.size())], notice + Vector3.BACK * 0.029, 21, CREAM)
	plaque.pixel_size = 0.0016
	plaque.outline_size = 0
	lettering.mount(plaque, 26.0)

func _street_enamel(tint: Color, paint_wear := 1.0, metal := 0.23) -> ShaderMaterial:
	return _enamel(tint, paint_wear, metal, true)

func _static_enamel(tint: Color, paint_wear := 1.0, metal := 0.23) -> ShaderMaterial:
	return _enamel(tint, paint_wear, metal, false)

func _enamel(tint: Color, paint_wear: float, metal: float, switchable: bool) -> ShaderMaterial:
	var key := [tint, paint_wear, metal, switchable]
	if not street_enamels.has(key):
		var enamel := ShaderMaterial.new()
		enamel.shader = preload("res://scripts/street_enamel.gdshader") if switchable else preload("res://scripts/static_enamel.gdshader")
		enamel.set_shader_parameter("paint", tint)
		enamel.set_shader_parameter("paint_wear", paint_wear)
		enamel.set_shader_parameter("base_metallic", metal)
		enamel.set_shader_parameter("surface_grit", preload("res://assets/asphalt_07_Diffuse.jpg"))
		enamel.set_shader_parameter("wet", wet)
		street_enamels[key] = enamel
	return street_enamels[key]

func _build_litter_bin(lot: Node3D) -> void:
	var bin := Node3D.new()
	bin.name = "LitterBin"
	bin.position = Vector3(-3.3, 0, 5.76)
	lot.add_child(bin)
	var can := street_objects.register(bin,&"bin",&"metal",17.0,0.35,Vector3(0.52,1.00,0.55))
	obstacle(bin, Vector3.ZERO, Vector2(0.52, 0.55),can)
	register_camera_prop(bin, Vector3(0, 0.56, 0), Vector3(0.52, 0.86, 0.55),can)
	var paint := Color("527573")
	var trim := Color("718580")
	var galvanized := _static_enamel(trim, 0.23, 0.64)
	var interior := Color("242c2b")
	can.shadow = _prop_shadow(lot, bin.position + Vector3.UP * 0.161, Vector2(0.69, 0.71))
	street_shadows.box(lot.to_global(bin.position + Vector3.UP * 0.58), Vector3(0.61, 0.85, 0.65))
	block(bin, Vector3(0, 0.21, 0), Vector3(0.46, 0.12, 0.45), TRIM).material_override = _static_enamel(TRIM, 0.52)
	block(bin, Vector3(0, 0.494, 0), Vector3(0.43, 0.568, 0.46), paint).material_override = _static_enamel(paint)
	# Four lid sections leave a recessed opening instead of a painted slot.
	for side: float in [-1.0, 1.0]:
		block(bin, Vector3(side * 0.214, 0.86, 0), Vector3(0.092, 0.075, 0.55), trim).material_override = galvanized
	block(bin, Vector3(0, 0.86, -0.1375), Vector3(0.336, 0.075, 0.275), trim).material_override = galvanized
	block(bin, Vector3(0, 0.86, 0.2125), Vector3(0.336, 0.075, 0.125), trim).material_override = galvanized
	block(bin, Vector3(0, 0.786, 0.075), Vector3(0.43, 0.018, 0.30), interior).material_override = _static_enamel(interior, 0.15, 0.46)
	var liner := _static_enamel(interior, 0.17, 0.42)
	for side: float in [-1.0, 1.0]:
		block(bin, Vector3(side * 0.187, 0.814, 0.075), Vector3(0.056, 0.054, 0.30), interior).material_override = liner
	block(bin, Vector3(0, 0.814, -0.033), Vector3(0.336, 0.054, 0.066), interior).material_override = liner
	block(bin, Vector3(0, 0.814, 0.188), Vector3(0.336, 0.054, 0.076), interior).material_override = liner
	block(bin, Vector3(0, 0.93, -0.16), Vector3(0.45, 0.105, 0.16), paint).material_override = _static_enamel(paint)
	for side: float in [-1.0, 1.0]:
		block(bin, Vector3(side * 0.169, 0.913, 0.085), Vector3(0.018, 0.014, 0.15), trim, false).material_override = galvanized
		block(bin, Vector3(0, 0.913, 0.085 + side * 0.071), Vector3(0.32, 0.014, 0.018), trim, false).material_override = galvanized
	block(bin, Vector3(0, 0.34, 0.233), Vector3(0.14, 0.022, 0.016), trim).material_override = galvanized
	for side: float in [-1.0, 1.0]:
		for z: float in [-0.15, -0.075, 0.0, 0.075, 0.15]:
			block(bin, Vector3(side * 0.216, 0.49, z), Vector3(0.02, 0.36, 0.021), paint, false).material_override = _static_enamel(paint)
		block(bin, Vector3(side * 0.166, 0.823, -0.245), Vector3(0.081, 0.055, 0.044), trim).material_override = galvanized
		for height: float in [0.29, 0.76]:
			block(bin, Vector3(side * 0.176, height, 0.234), Vector3(0.025, 0.025, 0.011), trim, false).material_override = galvanized
	const DECALS := ["NO HOT\nGARBAGE", "NO LOOSE\nEXCUSES", "NO SOUP\nWITHOUT LID", "NO RETURNS\nASK THE WIND", "COMPOST YOUR\nBAD IDEAS", "NO BAGGED\nEVIDENCE", "EMPTY PROMISES\nGO IN RECYCLING", "NO DUMPING\nON THE CLOCK"]
	var tile := Vector2i(floori(lot.position.x / BLOCK), floori(lot.position.z / BLOCK))
	var decal := _sign(bin, DECALS[posmod(hash(tile), DECALS.size())], Vector3(0, 0.62, 0.241), 26, Color("e0e1cd"))
	decal.name = "DisposalNotice"
	block(bin, Vector3(0, 0.62, 0.235), Vector3(0.32, 0.144, 0.008), trim, false).material_override = _static_enamel(Color("334c49"), 0.34, 0.32)
	var width := 1.0
	for line in decal.text.split("\n"):
		width = maxf(width, ThemeDB.fallback_font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, decal.font_size).x)
	decal.pixel_size = minf(0.0016, 0.29 / width)
	decal.outline_size = 2

	fittings.pack(bin, _cube, 132.0)

const DRAFT_STICKER_ISSUES := 16
const DRAFT_EDITIONS := [
	["MAYOR BLAMES DOG\nFOR GIANT FART", "The dog has asked for a lawyer. Neighbors say he was three blocks away, with his head out a window."],
	["TUBA PLAYER\nCLEARED", "The conductor heard a low B flat. Our reporter can confirm the soloist was on the toilet, two floors down."],
	["BUS RIPS ONE\nAT EVERY STOP", "Roy thought the doors ran on compressed air. Then his relief driver took over and the bus went silent."],
	["FART SOLO GETS\nSTANDING OVATION", "The orchestra thought the crowd was on its feet for the high note. Somebody had to open the windows."],
	["DOG HIRES FIRM\nSMELT & DELT", "His lawyer has the mayor’s lunch receipt. The court gasped. Then it stopped doing that."],
	["CROP DUSTER\nGROUNDED", "“I wasn’t even flying,” said the pilot. “I walked down the aisle to get my coat.”"],
	["MUSEUM ACQUIRES\nPREHISTORIC FART", "Visitors may press the red button to hear a Brontosaurus fart. Please let the windows stop rattling first."],
	["TOOT FAIRY\nVISITS GAS CITY", "“I put a fart under my pillow,” said the boy. “This morning I found a quarter and a tiny resignation letter.”"],
	["FART JOKES WIN\nBOOK PRIZE", "The judges loved the ending. One of them sat on the book and got a whole extra chapter."],
	["SILENT FART\nBREAKS RECORD", "The previous record was 43 seconds. Judges are still waiting for the new one to finish being quiet."],
	["BAKER FIRED FOR\nCUTTING CHEESE", "His defense fell apart when the jury learned they only sell bread."],
	["DUCK DENIES\nFAKING FART", "A witness heard a quack in the elevator. The duck says he has stairs at home and no reason to be downtown."],
	["FART IN A JAR\nSELLS FOR $800", "The buyer opened it to check it was real. He now owns an $800 jar."],
	["WHOOPEE CUSHION\nFACTORY CLOSES", "A spokesman blamed cheap imitations. He then stood up, made one, and sat back down."],
	["BLIMP LOW ON GAS\nREQUESTS BEANS", "All 14 passengers volunteered. The pilot says the blimp was on the ground when they started."],
	["MAYOR CALLS FOR\nMOMENT OF SILENCE", "It lasted right up until he bent over to put down the wreath."],
	["NEW FART APP\nNAMES THE CULPRIT", "It asks ‘Was that you?’ If you tap No, it turns on the front camera and asks why you’re smiling."],
	["LOCAL MAN WINS\nTOOTING CONTEST", "He played a whole symphony with his butt. The runner-up filed a protest. “He had a page turner.”"],
	["DOG CLEARED OF\nALL CHARGES", "The jury watched a video of the mayor trying to blame a folding chair. He was standing up."],
	["CORRECTION\nFROM THE EDITOR", "Yesterday we said the mayor farted in public. His office insists he passed a motion. We regret the mental image."]
]
var draft_reading_spots: Dictionary = {}
var draft_prompts: Dictionary = {}
var newsprint := ShaderMaterial.new()

func _newsstand(lot: Node3D, edition: int, rack_offset := Vector3(-5.08, 0, 5.10)) -> void:
	edition = posmod(edition, DRAFT_EDITIONS.size())
	var rack := Node3D.new()
	rack.name = "EveningDraft"
	rack.position = rack_offset
	lot.add_child(rack)
	var reading_spot := rack.global_position + Vector3.BACK * 0.96
	draft_reading_spots[reading_spot] = edition
	var news := street_objects.register(rack,&"paper_rack",&"metal",47.0,1.45,Vector3(0.74,1.13,0.55))
	obstacle(lot, rack.position, Vector2(0.74, 0.53),news)
	register_camera_prop(rack, Vector3(0, 0.6575, 0), Vector3(0.74, 1.015, 0.55),news)
	news.shadow = _prop_shadow(lot, rack.position + Vector3.UP * 0.161, Vector2(0.88, 0.67))
	street_shadows.box(lot.to_global(rack.position + Vector3.UP * 0.69), Vector3(0.76, 1.04, 0.55))
	var paint := Color("a04739")
	var enamel := _static_enamel(paint)
	var trim_finish := _static_enamel(TRIM)
	block(rack, Vector3(0, 0.22, 0), Vector3(0.74, 0.14, 0.53), TRIM).material_override = trim_finish
	block(rack, Vector3(0, 0.70, 0), Vector3(0.68, 0.86, 0.47), paint).material_override = enamel
	block(rack, Vector3(0, 1.13, 0), Vector3(0.73, 0.065, 0.53), paint).material_override = enamel
	block(rack, Vector3(0, 0.84, 0.239), Vector3(0.57, 0.38, 0.028), TRIM).material_override = trim_finish
	for side: float in [-1.0, 1.0]:
		block(rack, Vector3(side * 0.315, 0.61, 0.236), Vector3(0.024, 0.75, 0.018), TRIM).material_override = trim_finish
		block(rack, Vector3(side * 0.22, 0.63, 0.246), Vector3(0.048, 0.058, 0.018), TRIM).material_override = trim_finish
	block(rack, Vector3(0, 0.84, 0.255), Vector3(0.51, 0.32, 0.014), Color("ded0ae")).material_override = newsprint
	block(rack, Vector3(0.19, 0.58, 0.245), Vector3(0.11, 0.033, 0.040), Color("8b8980"))
	var steel := Color("85847b")
	var hinge_finish := _static_enamel(steel, 0.52, 0.63)
	for height: float in [0.71, 0.97]:
		block(rack, Vector3(-0.274, height, 0.262), Vector3(0.036, 0.064, 0.024), steel).material_override = hinge_finish
		block(rack, Vector3(-0.286, height, 0.277), Vector3(0.009, 0.049, 0.010), TRIM, false).material_override = trim_finish
	block(rack, Vector3(0.274, 0.82, 0.260), Vector3(0.027, 0.079, 0.022), steel).material_override = hinge_finish
	block(rack, Vector3(0.136, 0.556, 0.255), Vector3(0.126, 0.069, 0.026), steel).material_override = hinge_finish
	block(rack, Vector3(0.136, 0.562, 0.270), Vector3(0.052, 0.009, 0.007), TRIM, false).material_override = trim_finish
	block(rack, Vector3(0.089, 0.543, 0.270), Vector3(0.017, 0.017, 0.010), paint, false).material_override = enamel
	var masthead := _sign(rack, "THE EVENING DRAFT", Vector3(0, 0.94, 0.266), 22, Color("672a24"))
	var headline := _sign(rack, DRAFT_EDITIONS[edition][0], Vector3(0, 0.82, 0.267), 22, Color("252727"))
	for label in [masthead, headline]:
		label.pixel_size = 0.0019
		label.outline_size = 0
		lettering.mount(label, 35.0)
	var issue := _sign(rack, "ISSUE %02d  /  %02d" % [edition + 1, DRAFT_EDITIONS.size()], Vector3(0, 0.894, 0.268), 21, Color("62554a"))
	issue.name = "IssueNumber"
	issue.pixel_size = 0.00105
	issue.outline_size = 0
	lettering.mount(issue, 19.0)
	block(rack, Vector3(0, 0.708, 0.266), Vector3(0.43, 0.007, 0.005), Color("6e685c"), false)
	if edition >= 12:
		const DESKS := ["WEATHER DESK", "PARKING DESK", "COUNCIL DESK", "POND DESK", "AUDIT DESK", "BUDGET DESK", "PUBLIC WORKS", "LIBRARY DESK"]
		const INKS := [Color("3f556c"), Color("31564d"), Color("733a30"), Color("554065")]
		var desk_index := edition - 12
		var ink: Color = INKS[desk_index % INKS.size()]
		var banner_at := Vector3(0, 0.744, 0.270)
		block(rack, banner_at, Vector3(0.41, 0.040, 0.006), Color("e7d9b6"), false)
		var desk := _sign(rack, DESKS[desk_index], banner_at + Vector3.BACK * 0.005, 22, ink)
		desk.name = "EditionDesk"
		desk.pixel_size = 0.0016
		desk.outline_size = 0
		for side in [-1.0, 1.0]:
			block(rack, banner_at + Vector3(side * 0.17, 0, 0.005), Vector3(0.043, 0.005, 0.003), ink, false)
	block(rack, Vector3(0, 0.43, 0.24), Vector3(0.51, 0.16, 0.024), TRIM).material_override = trim_finish
	var sticker := _sign(rack, "25¢  •  NO FRESH AIR INSIDE", Vector3(0, 0.43, 0.255), 18, CREAM)
	sticker.pixel_size = 0.0016
	sticker.outline_size = 0
	lettering.mount(sticker, 22.0)
	var lamp_at := Vector3(0, 1.078, 0.233)
	block(rack, lamp_at, Vector3(0.28, 0.040, 0.049), TRIM).material_override = trim_finish
	var lens := block(rack, lamp_at + Vector3.DOWN * 0.022, Vector3(0.24, 0.008, 0.034), Color("b7ab91"), false)
	lens.set_meta("dynamic_material", true)
	lamp_lenses.append(lens)
	var reading_light := OmniLight3D.new()
	reading_light.name = "ReadingLight"
	reading_light.position = Vector3(0, 1.045, 0.31)
	reading_light.light_color = Color("ffe1ad")
	reading_light.light_energy = 0.36
	reading_light.omni_range = 0.84
	reading_light.visible = night
	rack.add_child(reading_light)
	time_changed.connect(reading_light.set_visible)
	var prompt := _sign(rack, "[G] READ", Vector3(0, 1.27, 0.20), 23, CREAM)
	prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	prompt.pixel_size = 0.004
	prompt.visibility_range_end = 5.0
	draft_prompts[reading_spot] = prompt
	news.label = prompt
	street_objects.link_prompt(news,draft_reading_spots,reading_spot)
	fittings.pack(rack, _cube, 138.0)
	_batch_lot(rack)

func update_draft_prompts(collected: Dictionary) -> void:
	for spot: Vector3 in draft_prompts:
		if not draft_reading_spots.has(spot):
			continue
		var prompt: Label3D = draft_prompts[spot]
		var read := collected.has(draft_reading_spots[spot])
		prompt.text = "✓  EDITION READ  [G]" if read else "[G] READ"
		prompt.modulate = Color("9db6aa") if read else CREAM

func change_time() -> void:
	night = not night
	_apply_time()
func toggle_golden_hour() -> void:
	golden_hour = not golden_hour or night
	night = false
	_apply_time()

func _apply_time() -> void:
	if not night:
		clear_vehicle_road_lights()
	comedy_club.update_marquee(night)
	for lamp in freight_yard.loading_lights:
		lamp.visible = night
	tower_beacon.set_shader_parameter("night", night)
	for edge in crown_lenses:edge.set_shader_parameter("night",night)
	for windows: ShaderMaterial in tower_glass.values():
		windows.set_shader_parameter("night", night)
	signals.update(self, 0.0)
	breeze_market.stall_lamps.visible = night
	for sign in restaurant_signs:
		sign.modulate = Color(Color("afffdf") if night else Color("e7e9d5"), sign.modulate.a)
		sign.shaded = not night
	for sign in shop_nameplates:
		sign.modulate = Color(Color("ffdda0") if night else CREAM, sign.modulate.a)
	for panel in shop_sign_panels:
		panel.set_instance_shader_parameter("shop_sign_lit", night)
	for light in restaurant_lights:
		light.visible = night
	_fountain_water.set_shader_parameter("night", night)
	for glow in fountain_lights:
		glow.visible = night
	for lens in fountain_lamps:
		lens.material_override = material(lens.get_meta("night_tint"), true) if night else material(Color("9bbab8"))
	var dusk := golden_hour and not night
	skyline_buildings.set_shader_parameter("night", night)
	_glass.set_shader_parameter("night", night)
	asphalt.set_shader_parameter("night", night)
	lot_asphalt.set_shader_parameter("night", night)
	for display in shop_glass:
		display.set_shader_parameter("night", night)
	for sign in neon_signs:
		sign.visible = night
	for panel: ShaderMaterial in billboard_panels.values():
		panel.set_shader_parameter("night", night)
	for letters in billboard_letters:
		letters.shaded = not night
	for lens in lamp_lenses:
		lens.material_override = material(GOLD, true) if night else material(Color("b7ab91"))
	for pool in lamp_pools:
		pool.visible = night
	for street_light in street_lights:
		street_light.visible = night
	sun.rotation_degrees = Vector3(-15, -168, 0) if dusk else Vector3(-27, -162, 0)
	_apply_sky_light(dusk)
	time_changed.emit(night)

func _apply_sky_light(dusk: bool) -> void:
	seaside.lighting(night, wet, dusk)
	_frontage.lighting(night, wet)
	for windows: ShaderMaterial in [_glass] + tower_glass.values():
		windows.set_shader_parameter("sunset", dusk)
		windows.set_shader_parameter("rain", wet)
	weather.lighting(self)
	var light_axis := sun.global_basis.z
	var fair:Texture2D=preload("res://assets/materials/qwantani_dusk_2_puresky.hdr") if dusk else preload("res://assets/materials/kloofendal_48d_partly_cloudy_puresky.hdr")
	var overcast:Texture2D=preload("res://assets/materials/overcast_soil_puresky.hdr")
	var plate:Texture2D=overcast if wet else fair
	# Lightning changes sun energy many times a second. Rebuild sky IBL
	# only for an actual change of panorama, time or solar direction.
	if cloud_layer_material.get_shader_parameter("plate") != plate or cloud_layer_material.get_shader_parameter("night") != night or cloud_layer_material.get_shader_parameter("sunset") != dusk:
		cloud_layer_material.set_shader_parameter("plate", plate)
		cloud_layer_material.set_shader_parameter("other_plate",fair if wet else overcast)
		cloud_layer_material.set_shader_parameter("night", night)
		cloud_layer_material.set_shader_parameter("wet", wet)
		cloud_layer_material.set_shader_parameter("horizon", skyline.sky_horizon_color)
		cloud_layer_material.set_shader_parameter("sunset", dusk)
		cloud_layer_material.set_shader_parameter("solar", light_axis)
	if forward_lighting.active:
		forward_lighting.update_weather()
	elif not street_surfaces.is_empty():
		street_shadows.apply(street_surfaces, light_axis, dusk, 0.0 if night else (0.13 if wet else 0.42))
	var shade_offset := -Vector2(light_axis.x, light_axis.z).normalized() * (1.20 if dusk else 0.74)
	facade_sidewalk.set_shader_parameter("facade_shadow_offset", shade_offset)
	facade_sidewalk.set_shader_parameter("facade_shadow_strength", 0.0 if forward_lighting.active else (0.09 if night else 0.08))
	skyline_buildings.set_shader_parameter("haze", Color("162445") if night else (Color("ab637d") if dusk else Color("4774af")))
	skyline_buildings.set_shader_parameter("horizon", skyline.sky_horizon_color)
	outer_terrain.set_shader_parameter("horizon", skyline.sky_horizon_color)
	outer_terrain.set_shader_parameter("wet", wet)
	island.river.weather(wet)
	island.ocean.weather(wet)
	outer_terrain.set_shader_parameter("night", night)




func vehicle_half_width(vehicle: Node3D) -> float:
	return WAGON_HALF_WIDTH if vehicle.has_meta("wagon") else (1.10 if vehicle.get_meta("series",0) in [6,7,9] else 1.04)

func vehicle_front_extent(vehicle:Node3D)->float:
	return 2.27*float(vehicle.get_meta("length_ratio",1.))

func vehicle_rear_extent(vehicle: Node3D) -> float:
	return 2.27 if vehicle.has_meta("wagon") else 2.34*float(vehicle.get_meta("length_ratio",1.))

func probe_span(car:Node3D)->float:
	# The probe radius stays fixed, so remove the whole change in bumper reach.
	return 1.-2.30*(1.-float(car.get_meta("length_ratio",1.)))/1.47

# Reject distant actors once for the entire swept movement. Individual probes
# still do the original rounded footprint, corner and overlap checks.
func _nearby(at: Vector3, actors: Array[Node3D], distance: float) -> Array[Node3D]:
	if actors.size() <= 2:
		return actors
	var result: Array[Node3D] = []
	var limit := distance * distance
	for actor in actors:
		if at.distance_squared_to(actor.position) <= limit:
			result.append(actor)
	return result

func _vehicle_clear(from: Vector3, next: Vector3, radius: float, vehicles: Array[Node3D], ignored: Node3D, contact:Variant=null, translating:=false) -> bool:
	for vehicle in vehicles:
		if vehicle == ignored or not vehicle.visible:
			continue
		var closest := Geometry3D.get_closest_point_to_segment(vehicle.position, from, next) if from != next else next
		if closest.distance_squared_to(vehicle.position) > 25.0:
			continue
		var at := vehicle.to_local(next)
		var prior := vehicle.to_local(from)
		var rear := vehicle_rear_extent(vehicle)
		var front := -vehicle_front_extent(vehicle)
		var side := vehicle_half_width(vehicle)
		var footprint := Rect2(-side, front, side * 2.0, rear - front)
		var start := Vector2(prior.x, prior.z)
		var end := Vector2(at.x, at.z)
		var clearance := _vehicle_footprint_distance(end, footprint) - radius
		var prior_clearance := _vehicle_footprint_distance(start, footprint) - radius
		if clearance < 0.0 and clearance <= prior_clearance + 0.0001:
			# A car can already be brushing a flat door after a shove or
			# checkpoint restore. Permit sliding along the SAME supporting
			# plane. Neither rotation nor further penetration is permitted.
			# The small tolerance absorbs the basis error at 180 degrees.
			if translating and start != end and prior_clearance < 0. and prior_clearance >= -.16 and clearance >= prior_clearance-.000002:
				var side_gap := absf(start.x)-side
				var end_gap := start.y-rear if start.y>0. else front-start.y
				var beside := start.y>=front and start.y<=rear and side_gap>=radius-.16
				var behind := absf(start.x)<=side and end_gap>=radius-.16
				if (beside and (end.x-start.x)*signf(start.x)>=-.000002) or (behind and (end.y-start.y)*signf(start.y)>=-.000002):
					continue
			if contact!=null:contact.vehicle=vehicle
			return false
		if clearance >= 0.0 and prior_clearance >= 0.0 and start != end \
				and _crosses_footprint(start, end, footprint.grow(radius)) \
				and _sweeps_vehicle_footprint(start, end, footprint, radius):
			if contact!=null:contact.vehicle=vehicle
			return false
	return true

func _vehicle_footprint_distance(point: Vector2, footprint: Rect2) -> float:
	var delta := (point - footprint.get_center()).abs() - footprint.size * 0.5
	return delta.max(Vector2.ZERO).length() + minf(maxf(delta.x, delta.y), 0.0)

func _sweeps_vehicle_footprint(from: Vector2, to: Vector2, footprint: Rect2, radius: float) -> bool:
	var across := footprint.grow_side(SIDE_LEFT, radius).grow_side(SIDE_RIGHT, radius)
	var along := footprint.grow_side(SIDE_TOP, radius).grow_side(SIDE_BOTTOM, radius)
	if _crosses_footprint(from, to, across) or _crosses_footprint(from, to, along):
		return true
	for x: float in [footprint.position.x, footprint.end.x]:
		for y: float in [footprint.position.y, footprint.end.y]:
			var corner := Vector2(x, y)
			if Geometry2D.get_closest_point_to_segment(corner, from, to).distance_squared_to(corner) < radius * radius:
				return true
	return false

func clear_car_access(from: Vector3, at: Vector3, vehicles: Array[Node3D], car: Node3D) -> bool:
	if not _vehicle_clear(from, at, 0.42, vehicles, car):
		return false
	var steps := maxi(1, ceili(from.distance_to(at) / 0.18))
	var previous := from
	for i in range(1, steps + 1):
		var point := from.lerp(at, float(i) / steps)
		if not _movement_clear(previous, point, 0.42) or not _vehicle_clear(point, point, 0.42, vehicles, car):
			return false
		previous = point
	return true



func car_exit_point(car: Node3D, vehicles: Array[Node3D], pedestrians: Array[Node3D] = [], prefer_left := false) -> Vector3:
	var offsets := [
		Vector3.RIGHT * 2.1, Vector3.LEFT * 2.1,
		Vector3(2.1, 0, -0.68), Vector3(-2.1, 0, -0.68),
		Vector3(2.1, 0, 0.68), Vector3(-2.1, 0, 0.68),
		Vector3.BACK * 2.9, Vector3.FORWARD * 2.9
	]
	for offset: Vector3 in offsets:
		if prefer_left: offset.x = -offset.x
		var candidate := car.transform * offset
		if pedestrians.any(func(person: Node3D) -> bool: return _blocks_car_exit(person, car.position, candidate)):
			continue
		if clear_car_access(car.position, candidate, vehicles, car):
			return candidate
	return Vector3.INF

func _blocks_car_exit(person: Node3D, from: Vector3, to: Vector3) -> bool:
	if not person.visible:
		return false
	var start := Vector2(from.x, from.z)
	var end := Vector2(to.x, to.z)
	var foot := Vector2(person.position.x, person.position.z)
	return Geometry2D.get_closest_point_to_segment(foot, start, end).distance_squared_to(foot) < 0.58 * 0.58

# A hit query uses exactly the same bumper probes as a clearance check.
# Only the driver needs the blocking pedestrian, once contact is bracketed.
func car_fits(at: Vector3, heading: float, vehicles: Array[Node3D], car: Node3D, previous: Vector3, walkers: Array[Node3D] = [], contact: Variant = null) -> bool:
	var axis := Vector3(sin(heading), 0, cos(heading))
	var side_offset := vehicle_half_width(car) - CAR_RADIUS
	var side := Vector3(axis.z, 0, -axis.x) * side_offset
	var prior_axis := car.transform.basis.z if at == previous else axis
	var prior_side := Vector3(prior_axis.z, 0, -prior_axis.x) * side_offset
	var span:=probe_span(car)
	var entering_water:=car.has_meta("driving_into_water")
	var road_open := false
	if road_clearance.active:
		var length: float = CAR_PROBES[-1] * absf(span)
		var reach := axis.abs() * length + side.abs()
		var prior := prior_axis.abs() * length + prior_side.abs()
		var a := (at - reach).min(previous - prior)
		var b := (at + reach).max(previous + prior)
		road_open = road_clearance.empty_sweep(Vector2(a.x,a.z), Vector2(b.x,b.z), entering_water)
		if road_open and walkers.is_empty() and (vehicles.is_empty() or (vehicles.size()==1 and vehicles[0]==car)):
			return true
	for distance: float in CAR_PROBES:
		var offset := axis * distance * span
		var prior_offset := prior_axis * distance * span
		if not road_open and not _movement_clear(previous + prior_offset, at + offset, CAR_RADIUS, entering_water):
			return false
		for sign: float in [-1.0, 1.0]:
			var edge := at + offset + sign * side
			var prior_edge := previous + prior_offset + sign * prior_side
			if not road_open and not _movement_clear(prior_edge, edge, CAR_RADIUS, entering_water):
				return false
			if not _vehicle_clear(prior_edge, edge, CAR_RADIUS, vehicles, car, contact, at!=previous):
				return false
			for walker in walkers:
				var gap := walker.position.distance_squared_to(edge)
				if gap < 1.28 * 1.28 and gap <= walker.position.distance_squared_to(prior_edge) and walker.visible and not walker.has_meta("injured"):
					if contact != null:
						contact.person = walker
						contact.point = edge + edge.direction_to(walker.position) * CAR_RADIUS
					return false
	return true

func slide_car(car: Node3D, motion: Vector3, vehicles: Array[Node3D], walkers: Array[Node3D] = [], contact:Variant=null) -> Vector3:
	var result := car.position
	if motion == Vector3.ZERO:
		return result
	# Allow a two metre margin for the outermost corner probe.
	var near_cars := _nearby(result, vehicles, 7.0 + motion.length())
	var near_walkers := _nearby(result, walkers, 3.28 + motion.length())
	var steps := maxi(1, ceili(motion.length() / 0.30))
	var step := motion / float(steps)
	for i in steps:
		var across := result + Vector3(step.x, 0, 0)
		if step.x != 0.0 and car_fits(across, car.rotation.y, near_cars, car, result, near_walkers,contact):
			result = across
		var along := result + Vector3(0, 0, step.z)
		if step.z != 0.0 and car_fits(along, car.rotation.y, near_cars, car, result, near_walkers,contact):
			result = along
	return result

func turn_car(car: Node3D, angle: float, vehicles: Array[Node3D], walkers: Array[Node3D] = []) -> void:
	if angle == 0.0:
		return
	var near_cars := _nearby(car.position, vehicles, 7.0)
	var near_walkers := _nearby(car.position, walkers, 3.28)
	var segments := maxi(1, ceili(absf(angle) / 0.09))
	for i in segments:
		var heading := car.rotation.y + angle / float(segments)
		if not car_fits(car.position, heading, near_cars, car, car.position, near_walkers):
			return
		car.rotation.y = heading


func _build_junction_details() -> void:
	const DRAIN_STENCILS := [
		"NO BEANS", "RAIN ONLY", "NO SOUP", "NO LEFTOVERS",
		"TEARS BY PERMIT", "NO GRAVY", "FOG USES STAIRS", "NO DRAMA"
	]
	storm_grate.shader = preload("res://scripts/storm_grate.gdshader")
	storm_grate.set_shader_parameter("grit", preload("res://assets/asphalt_07_Diffuse.jpg"))
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(0.54, 0.71)
	var grates := MultiMesh.new()
	grates.mesh = mesh
	grates.transform_format = MultiMesh.TRANSFORM_3D
	grates.instance_count = (HALF_CITY * 2) ** 2
	var index := 0
	var stencil_index := 0
	for x in range(-HALF_CITY, HALF_CITY):
		for z in range(-HALF_CITY, HALF_CITY):
			var center := Vector3(x * BLOCK + STORM_DRAIN_OFFSET.x, 0.014, z * BLOCK + STORM_DRAIN_OFFSET.y)
			grates.set_instance_transform(index, Transform3D(Basis.IDENTITY, center))
			if posmod(x + z * 3, 4) == 0:
				var notice: String = DRAIN_STENCILS[stencil_index % DRAIN_STENCILS.size()]
				stencil_index += 1
				var stencil := _sign(self, "DRAIN\n" + notice, center + Vector3(-0.68, 0.013, 0), 24, Color("b6ac83"))
				stencil.name = "StormDrainStencil_%d" % index
				stencil.rotation.x = -PI / 2.0
				stencil.pixel_size = 0.004
				stencil.outline_size = 0
				lettering.mount(stencil, 44.0)
			index += 1
	var grating := MultiMeshInstance3D.new()
	grating.name = "StormGrates"
	grating.multimesh = grates
	grating.material_override = storm_grate
	grating.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grating)
	for station in DRAIN_INSPECTIONS.size():
		var point: Vector3 = DRAIN_INSPECTIONS[station]
		_build_drain_board(point, station)
		var marker := _sign(self, "", point + Vector3.UP * 1.05, 29, Color("e7cf98"))
		marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		marker.pixel_size = 0.004
		marker.visibility_range_end = 10.0
		drain_markers.append(marker)
	active_drain_ring = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.60
	ring.outer_radius = 0.64
	ring.rings = 32
	ring.ring_segments = 6
	active_drain_ring.mesh = ring
	active_drain_ring.material_override = material(Color("dfb967"), true)
	active_drain_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(active_drain_ring)
	update_drain_markers(0)

func _build_utility_covers() -> void:
	utility_cover.shader = preload("res://scripts/utility_cover.gdshader")
	utility_cover.set_shader_parameter("grit", preload("res://assets/asphalt_07_Diffuse.jpg"))
	var plane := PlaneMesh.new()
	plane.size = Vector2(0.86, 0.86)
	var covers := MultiMesh.new()
	covers.mesh = plane
	covers.transform_format = MultiMesh.TRANSFORM_3D
	var positions: Array[Vector3] = []
	for x in range(-HALF_CITY, HALF_CITY):
		for z in range(-HALF_CITY, HALF_CITY):
			var point := Vector3(x * BLOCK + 1.7, 0.012, (z + 0.5) * BLOCK)
			if clear_at(point, 0.5):
				positions.append(point)
	covers.instance_count = positions.size()
	for index in positions.size():
		covers.set_instance_transform(index, Transform3D(Basis.IDENTITY, positions[index]))
	var assembly := MultiMeshInstance3D.new()
	assembly.name = "UtilityCovers"
	assembly.multimesh = covers
	assembly.material_override = utility_cover
	assembly.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(assembly)

func _build_drain_board(point: Vector3, index: int) -> void:
	var board := Node3D.new()
	board.name = "DrainNoticeBoard" if index == 0 else "DrainNoticeBoard_%d" % index
	board.position = point + Vector3(1.0, 0, -0.45)
	add_child(board)
	var trim := Color("4d5754")
	var enamel := Color("596a49")
	obstacle(board, Vector3.ZERO, Vector2(0.22, 0.22))
	obstacle(board, Vector3(0, 0, 0.035), Vector2(0.73, 0.22))
	var base := Color("74776c")
	block(board, Vector3.UP * 0.057, Vector3(0.22, 0.114, 0.22), base).material_override = masonry_material(base, true)
	block(board, Vector3.UP * 0.57, Vector3(0.12, 0.92, 0.12), trim).material_override = _static_enamel(trim)
	block(board, Vector3.UP * 1.06, Vector3(0.73, 0.46, 0.09), enamel).material_override = _static_enamel(enamel)
	var title := _sign(board, "PUBLIC WORKS\nDRAIN STATION %d" % (index + 1), Vector3(0, 1.13, 0.051), 24, CREAM)
	title.name = "StationTitle"
	title.pixel_size = 0.0028
	var rivet := _static_enamel(Color("b7ac8b"), 0.42, 0.65)
	for x: float in [-0.33, 0.33]:
		for y: float in [0.86, 1.26]:
			block(board, Vector3(x, y, 0.047), Vector3(0.019, 0.019, 0.007), trim, false).material_override = rivet
	block(board, Vector3(0, 0.922, 0.051), Vector3(0.53, 0.11, 0.019), trim).material_override = _static_enamel(trim)
	var status := _sign(board, "", Vector3(0, 0.922, 0.065), 22, CREAM)
	status.pixel_size = 0.0025
	drain_status_plates.append(status)
	var lamp_at := Vector3(0, 1.31, 0.12)
	block(board, lamp_at, Vector3(0.32, 0.056, 0.19), trim).material_override = _static_enamel(trim)
	var lens := block(board, lamp_at + Vector3.DOWN * 0.034, Vector3(0.24, 0.012, 0.12), Color("b7ab91"), false)
	lens.set_meta("dynamic_material", true)
	lamp_lenses.append(lens)
	var light := OmniLight3D.new()
	light.name = "NoticeLight"
	light.position = lamp_at + Vector3(0, -0.06, 0.14)
	light.light_color = Color("ffe1ad")
	light.light_energy = 0.38
	light.omni_range = 1.55
	light.visible = night
	board.add_child(light)
	time_changed.connect(light.set_visible)

func update_drain_markers(inspected: int) -> void:
	var complete := inspected >= DRAIN_INSPECTIONS.size()
	for i in drain_markers.size():
		var status := "FILED  [G]" if i < inspected else ("INSPECT  [G]" if i == inspected else "PENDING")
		drain_markers[i].text = "DRAIN %d/%d · %s" % [i + 1, drain_markers.size(), status]
		drain_markers[i].modulate = Color("e7cf98") if i == inspected else Color("9db6aa")
		drain_status_plates[i].text = "REPORT FILED" if i < inspected else ("NEXT INSPECTION" if i == inspected else "AWAITING INSPECTION")
		drain_status_plates[i].modulate = drain_markers[i].modulate
		if complete:
			drain_markers[i].text = DRAIN_FOLLOW_UP_TITLES[i].to_upper() + " [G]"
			drain_markers[i].modulate = Color("cef0ab")
			drain_status_plates[i].text = drain_markers[i].text
			drain_status_plates[i].modulate = Color("cef0ab")
	active_drain_ring.visible = not complete
	if active_drain_ring.visible:
		active_drain_ring.position = DRAIN_INSPECTIONS[inspected] + Vector3.UP * 0.04

func flash_drain_report(index: int) -> void:
	var stamp := _sign(self, "✓ FILED", DRAIN_INSPECTIONS[index] + Vector3.UP * 1.42, 36, Color("cef0ab"))
	stamp.name = "DrainFilingStamp"
	stamp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	stamp.pixel_size = 0.004
	var animation := stamp.create_tween().set_parallel()
	animation.tween_property(stamp, "position:y", 1.83, 0.72)
	animation.tween_property(stamp, "modulate:a", 0.0, 0.32).set_delay(0.4)
	animation.chain().tween_callback(stamp.queue_free)

func _billboard(lot: Node3D, index: int) -> void:
	const ADS := [
		["FARTISAN COFFEE", "Ground fresh. Released slowly.", "ea4259"],
		["97.3 THE DRAFT", "Top 40 farts. One guy.", "63368e"],
		["BUTT MUFFLERS", "Turn a BRAAAP into a pff.", "d86b27"],
		["SILENT BUT DEADLY", "Fart jokes. Bring a spare chair.", "8a2789"],
		["GAS CITY TRANSIT", "Roy toots. You scoot.", "087d92"],
		["DENT AND DENIAL", "Yes, it WAS the seat.", "c6294d"],
		["BREEZE MARKET", "Buy our beans. Start a band.", "219058"],
		["AIR MILES", "Our gas. Your problem.", "1466b4"],
		["DOT’S CAKES", "A puff in every pastry.", "d05382"],
		["SECOND WIND BANK", "Make a deposit. Clear a room.", "10826c"],
		["THE WINDY INN", "Free Dutch oven in every bed.", "4946a8"],
		["CROP DUSTING", "No plane? Eat beans.", "a23449"],
		["TOOT CLASS AIR", "Now boarding from the rear.", "20709d"]
	]
	var ad: Array = ADS[posmod(index, ADS.size())]
	var post := Vector3(-2.65, 0, 6.58)
	street_shadows.box(lot.to_global(post + Vector3.UP * 0.88), Vector3(0.13, 1.76, 0.13))
	street_shadows.box(lot.to_global(post + Vector3.UP * 1.88), Vector3(2.37, 0.81, 0.12))
	var finish := _static_enamel(TRIM)
	obstacle(lot, post, Vector2(0.30, 0.28))
	block(lot, post + Vector3.UP * 0.168, Vector3(0.30, 0.052, 0.28), TRIM).material_override = finish
	block(lot, post + Vector3.UP * 0.88, Vector3(0.13, 1.76, 0.13), TRIM).material_override = finish
	block(lot, post + Vector3.UP * 1.88, Vector3(2.37, 0.81, 0.12), TRIM).material_override = finish
	var fastener := Color("898277")
	for side: float in [-1.0, 1.0]:
		block(lot, post + Vector3(side * 0.108, 0.202, 0.095), Vector3(0.035, 0.016, 0.035), fastener)
		block(lot, post + Vector3(side * 0.90, 1.88, -0.074), Vector3(0.075, 0.72, 0.045), TRIM).material_override = finish
		for height: float in [1.54, 2.22]:
			block(lot, post + Vector3(side * 1.04, height, 0.087), Vector3(0.03, 0.03, 0.015), fastener)
	var panel := Color(ad[2])
	if not billboard_panels.has(panel):
		var print_material := ShaderMaterial.new()
		print_material.shader = preload("res://scripts/billboard_print.gdshader")
		print_material.set_shader_parameter("ink", panel)
		print_material.set_shader_parameter("night", night)
		print_material.set_shader_parameter("wet", wet)
		billboard_panels[panel] = print_material
	block(lot, post + Vector3(0, 1.88, 0.068), Vector3(2.28, 0.72, 0.028), panel).material_override = billboard_panels[panel]
	for side: float in [-1.0, 1.0]:
		var lamp := post + Vector3(side * 0.72, 2.30, 0.14)
		block(lot, lamp, Vector3(0.22, 0.075, 0.26), TRIM).material_override = _static_enamel(TRIM)
		var lens := block(lot, lamp + Vector3(0, -0.039, 0.06), Vector3(0.15, 0.015, 0.11), Color("b7ab91"), false)
		lens.set_meta("dynamic_material", true)
		lamp_lenses.append(lens)
	var heading := _sign(lot, ad[0], post + Vector3(0, 2.01, 0.09), 23, CREAM)
	heading.font = boulevard.display_font()
	heading.pixel_size = minf(0.0093, 2.09 / heading.font.get_string_size(heading.text, HORIZONTAL_ALIGNMENT_LEFT, -1, heading.font_size).x)
	heading.outline_size = 1
	lettering.mount(heading, 100.0)
	var slogan := _sign(lot, ad[1], post + Vector3(0, 1.77, 0.09), 11, Color("f6e2b5"))
	slogan.outline_size = 0
	lettering.mount(slogan, 82.0)
	for letters in [heading, slogan]:
		letters.shaded = not night
		billboard_letters.append(letters)





func _add_fountain_overflow(bowl: Node3D, basin: MeshInstance3D, tint: Color) -> void:
	var finish := StandardMaterial3D.new()
	finish.albedo_color = Color("b4d7d9").lerp(tint, 0.22)
	finish.roughness = 0.23
	finish.emission = tint
	finish.emission_energy_multiplier = 0.18
	finish.emission_enabled = night
	time_changed.connect(func(is_night: bool) -> void: finish.emission_enabled = is_night)
	var drop := SphereMesh.new()
	drop.radius = 0.013
	drop.height = 0.072
	drop.radial_segments = 6
	drop.rings = 3
	drop.material = finish
	var landing_fade := Curve.new()
	landing_fade.add_point(Vector2(0.0, 0.75))
	landing_fade.add_point(Vector2(0.86, 1.0))
	landing_fade.add_point(Vector2(1.0, 0.0))
	const RIM_RADIUS := 0.458
	const FALL_TIME := 0.42
	const MIN_SPEED := 0.30
	const MAX_SPEED := 0.38
	const DOWNWARD_ANGLE := 0.30
	var outward_speed := (MIN_SPEED + MAX_SPEED) * 0.5 / sqrt(1.0 + DOWNWARD_ANGLE * DOWNWARD_ANGLE)
	basin.set_instance_shader_parameter("overflow_impact_radius", RIM_RADIUS + outward_speed * FALL_TIME)
	for side: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var stream := CPUParticles3D.new()
		stream.name = "OverflowStream"
		stream.position = side * RIM_RADIUS + Vector3.UP * 0.071
		stream.amount = 19
		stream.lifetime = FALL_TIME
		stream.preprocess = stream.lifetime
		stream.direction = (side + Vector3.DOWN * DOWNWARD_ANGLE).normalized()
		stream.spread = 6.0
		stream.initial_velocity_min = MIN_SPEED
		stream.initial_velocity_max = MAX_SPEED
		stream.gravity = Vector3.DOWN * 8.5
		stream.scale_amount_curve = landing_fade
		stream.mesh = drop
		bowl.add_child(stream)

func _fountain_spray(lot: Node3D, tint: Color) -> void:
	var bronze := Color("8b704e")
	var nozzle_mesh := CylinderMesh.new()
	nozzle_mesh.bottom_radius = 0.086
	nozzle_mesh.top_radius = 0.047
	nozzle_mesh.height = 0.055
	nozzle_mesh.radial_segments = 20
	var nozzle := MeshInstance3D.new()
	nozzle.name = "FountainNozzle"
	nozzle.mesh = nozzle_mesh
	nozzle.position.y = 1.403
	nozzle.material_override = _static_enamel(bronze, 0.51, 0.68)
	lot.add_child(nozzle)
	var mouth_mesh := TorusMesh.new()
	mouth_mesh.inner_radius = 0.024
	mouth_mesh.outer_radius = 0.043
	mouth_mesh.rings = 20
	mouth_mesh.ring_segments = 8
	var mouth := MeshInstance3D.new()
	mouth.mesh = mouth_mesh
	mouth.position.y = 0.027
	mouth.material_override = _static_enamel(bronze.lightened(0.14), 0.42, 0.74)
	nozzle.add_child(mouth)
	var spray := CPUParticles3D.new()
	spray.name = "FountainSpray"
	spray.position = nozzle.position + mouth.position + Vector3.UP * 0.010
	spray.amount = 52
	spray.lifetime = 0.75
	spray.direction = Vector3.UP
	spray.spread = 27.0
	spray.initial_velocity_min = 1.65
	spray.initial_velocity_max = 2.2
	spray.gravity = Vector3(0, -8.0, 0)
	spray.scale_amount_min = 0.5
	spray.scale_amount_max = 1.0
	var droplet_size := Curve.new()
	droplet_size.add_point(Vector2(0, 0.65))
	droplet_size.add_point(Vector2(0.27, 1.0))
	droplet_size.add_point(Vector2(0.82, 0.82))
	droplet_size.add_point(Vector2(1.0, 0.04))
	spray.scale_amount_curve = droplet_size
	var drop := SphereMesh.new()
	drop.radius = 0.023
	drop.height = 0.054
	drop.radial_segments = 5
	drop.rings = 3
	var finish := StandardMaterial3D.new()
	finish.albedo_color = Color("c1e1e2").lerp(tint, 0.21)
	finish.roughness = 0.22
	finish.emission = tint
	finish.emission_energy_multiplier = 0.28
	finish.emission_enabled = night
	time_changed.connect(func(is_night: bool) -> void: finish.emission_enabled = is_night)
	drop.material = finish
	spray.mesh = drop
	spray.local_coords = false
	lot.add_child(spray)
	fountain_sprays.append(spray)
	var water := preload("res://scripts/fountain_audio.gd").new()
	water.position.y = 0.75
	lot.add_child(water)
	fountain_audio.append(water)




func pose_garden_flowers(wind: Vector3, seconds: float) -> void:
	var lean := Vector2(wind.x, wind.z).limit_length(0.9) * 0.34
	for bed in garden_flower_beds:
		var phase := bed.global_position.dot(Vector3(0.61, 0.0, 0.83))
		var gust := 0.68 + 0.32 * sin(seconds * 2.8 + phase)
		bed.basis = Basis(Vector3.RIGHT, Vector3(lean.x * gust, 1.0, lean.y * gust), Vector3.BACK)
	if delivered_poppy != null and delivered_poppy.visible:
		for i in delivered_poppy_stems.size():
			var sway := lean * (0.7 + 0.3 * sin(seconds * 3.2 + i * 0.9))
			delivered_poppy_stems[i].rotation = Vector3(sway.y, 0, -sway.x)

func update_vehicle_road_lights(car: Node3D) -> void:
	if not night or not wet:
		return
	var rear := car.global_basis.z
	var anchor := car.global_position + rear * (vehicle_rear_extent(car) - 0.13)
	var frame := Vector4(anchor.x, anchor.z, rear.x, rear.z)
	var front := car.global_position - rear * 2.12
	var strength := 0.54 if car.get_meta("braking_lens", false) else 0.25
	var reverse_strength := 0.40 if car.get_meta("reversing_lens", false) else 0.0
	var tail_health := float(car.get_meta("tail_health", 1.0))
	var headlight_health := float(car.get_meta("headlight_health", 1.0))
	for pavement: ShaderMaterial in [asphalt, lot_asphalt, outer_terrain] + paint_materials.values():
		pavement.set_shader_parameter("rear_light_frame", frame)
		pavement.set_shader_parameter("rear_light_strength", strength * tail_health)
		pavement.set_shader_parameter("reverse_light_strength", reverse_strength * tail_health)
		pavement.set_shader_parameter("headlight_origin", Vector2(front.x, front.z))
		pavement.set_shader_parameter("headlight_strength", 0.31 * headlight_health)

func clear_vehicle_road_lights() -> void:
	for pavement: ShaderMaterial in [asphalt, lot_asphalt, outer_terrain] + paint_materials.values():
		pavement.set_shader_parameter("rear_light_strength", 0.0)
		pavement.set_shader_parameter("reverse_light_strength", 0.0)
		pavement.set_shader_parameter("headlight_strength", 0.0)

func update_weather(camera: Camera3D, wind := Vector3.ZERO) -> void:
	var draft := Vector2(wind.x, wind.z)
	boulevard.wind(draft)
	for valance: ShaderMaterial in awning_valances.values():
		valance.set_shader_parameter("awning_wind", draft)
	for canopy: ShaderMaterial in leaves.finishes:
		canopy.set_shader_parameter("crown_wind", draft)
	var spray_gravity := Vector3(wind.x * 2.4, -8.0, wind.z * 2.4)
	for spray in fountain_sprays:
		if spray.gravity != spray_gravity:
			spray.gravity = spray_gravity
			_fountain_water.set_shader_parameter("spray_drift", Vector2(wind.x, wind.z).limit_length(1.5) * 0.42)
	if wet and rain_sheets != null:
		rain_sheets.global_transform = camera.global_transform
		rain_material.set_shader_parameter("wind_shear", Vector2(wind.x, wind.z) * 0.18)

func update_storm(delta: float) -> bool:
	boulevard.advance_flight(delta)
	return weather.lightning(self,delta)

func toggle_rain(camera: Camera3D) -> void:
	weather.select(self,camera,weather.BREEZE if wet else weather.STORM,false)
	weather.hold=158.

func _rain_flag(camera:Camera3D,raining:bool)->void:
	wet=raining
	signals.update(self, 0.0)
	storm_countdown = 16.0
	flash_left = 0.0
	thunder_delay = 0.0
	_apply_sky_light(golden_hour and not night)
	skyline_buildings.set_shader_parameter("wet", wet)
	rain_changed.emit()
	sidewalk.set_shader_parameter("wet", wet)
	facade_sidewalk.set_shader_parameter("wet", wet)
	tactile_paving.set_shader_parameter("wet", wet)
	for panel: ShaderMaterial in billboard_panels.values():
		panel.set_shader_parameter("wet", wet)
	park_paving.set_shader_parameter("wet", wet)
	_fountain_stone().set_shader_parameter("wet", wet)
	_fountain_water.set_shader_parameter("wet", wet)
	park_grass.set_shader_parameter("wet", wet)
	for display in shop_glass:
		display.set_shader_parameter("wet", wet)
	for canopy in leaves.finishes:
		canopy.set_shader_parameter("wet", wet)
	planter_soil.set_shader_parameter("wet", wet)
	asphalt.set_shader_parameter("wetness", float(wet))
	lot_asphalt.set_shader_parameter("wetness", float(wet))
	lamp_pool_material.set_shader_parameter("wetness", float(wet))
	storm_grate.set_shader_parameter("wet", wet)
	utility_cover.set_shader_parameter("wet", wet)
	for finish: ShaderMaterial in timber_materials.values():
		finish.set_shader_parameter("wet", wet)
	for canvas: ShaderMaterial in awning_materials.values():
		canvas.set_shader_parameter("wet", wet)
	for valance: ShaderMaterial in awning_valances.values():
		valance.set_shader_parameter("wet", wet)
	for steel: ShaderMaterial in freight_yard.palette.values():
		steel.set_shader_parameter("wet", wet)
	fittings.weather(wet)
	for enamel: ShaderMaterial in street_enamels.values():
		enamel.set_shader_parameter("wet", wet)
	for roof: ShaderMaterial in roof_materials.values():
		roof.set_shader_parameter("wet", wet)
	for facade: ShaderMaterial in _facade_materials.values():
		facade.set_shader_parameter("wet", wet)
	for paint: ShaderMaterial in paint_materials.values():
		paint.set_shader_parameter("wetness", float(wet))
	if rain_sheets == null:
		rain_sheets = Node3D.new()
		add_child(rain_sheets)
		var quad := QuadMesh.new()
		quad.size = Vector2(33.0, 25.0)
		rain_material.shader = preload("res://scripts/rain.gdshader")
		rain_material.set_shader_parameter("strength", 0.30)
		for depth in [-4.2, -9.0, -17.0, -27.0]:
			var sheet := MeshInstance3D.new()
			sheet.mesh = quad
			sheet.material_override = rain_material
			sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sheet.position.z = depth
			sheet.position.y = -1.2
			rain_sheets.add_child(sheet)
	rain_sheets.visible = wet
	update_weather(camera)

func road_grip() -> float:
	return 1.-.30*weather.film


func register_camera_prop(parent: Node3D, center: Vector3, size: Vector3, movable = null) -> void:
	var bounds := AABB(center - size * 0.5, size)
	var world_bounds: AABB = parent.global_transform * bounds
	var first := (world_bounds.position / BLOCK).floor()
	var last := (world_bounds.end / BLOCK).floor()
	var prop := [parent.global_transform.affine_inverse(), bounds]
	for x in range(int(first.x), int(last.x) + 1):
		for z in range(int(first.z), int(last.z) + 1):
			var tile := Vector2i(x, z)
			if not camera_props.has(tile):
				camera_props[tile] = []
			camera_props[tile].append(prop)
			if movable:
				movable.shapes.append([camera_props[tile],prop])

func camera_clearance(focus: Vector3, desired: Vector3, vehicles: Array[Node3D] = [], ignored: Node3D = null) -> Vector3:
	var travel := desired - focus
	var distance := travel.length()
	if is_zero_approx(distance):
		return desired
	var first := (focus.min(desired) / BLOCK).floor()
	var last := (focus.max(desired) / BLOCK).floor()
	var nearest := INF
	for x in range(int(first.x), int(last.x) + 1):
		for z in range(int(first.z), int(last.z) + 1):
			var tile := Vector2i(x, z)
			var roof: float = camera_roofs.get(tile, 0.0)
			var tower: float = tower_tops.get(tile, 0.0)
			var center := Vector3((x + 0.5) * BLOCK, 0, (z + 0.5) * BLOCK)
			nearest = minf(nearest, _camera_box_hit(focus, desired, center, 4.98, roof))
			if tower > roof:
				nearest = minf(nearest, _camera_box_hit(focus, desired, center, 3.32, tower))
			for prop: Array in camera_props.get(tile, []):
				var inverse: Transform3D = prop[0]
				var bounds: AABB = prop[1]
				var start := inverse * focus
				if bounds.has_point(start):
					continue
				var hit: Variant = bounds.intersects_segment(start, inverse * desired)
				if hit is Vector3:
					var world_hit: Vector3 = inverse.affine_inverse() * hit
					nearest = minf(nearest, focus.distance_to(world_hit))
	for vehicle in vehicles:
		if vehicle == ignored or not vehicle.visible:
			continue
		var pose:=vehicle.global_transform
		if pose.origin.x<minf(focus.x,desired.x)-3.2 or pose.origin.x>maxf(focus.x,desired.x)+3.2:continue
		if pose.origin.z<minf(focus.z,desired.z)-3.2 or pose.origin.z>maxf(focus.z,desired.z)+3.2:continue
		# During the simulation the fleet is planar. Photo mode sees the
		# finished world transforms instead, including the current road pitch.
		if absf(pose.origin.y)<.00001:
			pose.origin.y+=island.Relief.ground(pose.origin)
			if pose.origin.y>.00001:
				pose.basis=island.Relief.tangent(vehicle.rotation.y,island.Relief.gradient(Vector2(pose.origin.x,pose.origin.z)))
		if Geometry3D.get_closest_point_to_segment(pose.origin, focus, desired).distance_squared_to(pose.origin) > 10.0:
			continue
		var side := vehicle_half_width(vehicle)
		var height := 1.62 if vehicle.has_meta("wagon") else 1.45
		var front:=vehicle_front_extent(vehicle)
		if float(vehicle.get_meta("length_ratio",1.))<1.:height=1.32
		var bounds := AABB(Vector3(-side, 0.12, -front), Vector3(side * 2.0, height - 0.12, vehicle_rear_extent(vehicle) + front))
		var inverse:=pose.affine_inverse()
		var start := inverse*focus
		if bounds.has_point(start):
			continue
		var hit: Variant = bounds.intersects_segment(start, inverse*desired)
		if hit is Vector3:
			nearest = minf(nearest, focus.distance_to(pose*hit))
	if is_finite(nearest):
		return focus + travel * (maxf(0.0, nearest - 0.14) / distance)
	return desired

func _camera_box_hit(focus: Vector3, desired: Vector3, center: Vector3, half_width: float, height: float) -> float:
	if height <= 0.0:
		return INF
	var bounds := AABB(center - Vector3(half_width, 0, half_width), Vector3(half_width * 2.0, height, half_width * 2.0))
	if bounds.has_point(focus):
		return 0.0
	var hit: Variant = bounds.intersects_segment(focus, desired)
	return focus.distance_to(hit) if hit is Vector3 else INF









func _prop_shadow(parent: Node3D, at: Vector3, size: Vector2) -> MeshInstance3D:
	var patch := MeshInstance3D.new()
	patch.mesh = prop_shadow_plane
	patch.position = at
	patch.scale = Vector3(size.x, 1.0, size.y)
	patch.material_override = prop_shadow_material
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(patch)
	return patch


func _roof(lot: Node3D, height: float, trim: Color, downtown: bool, restaurant: bool) -> void:
	if not roof_materials.has(trim):
		var surface := ShaderMaterial.new()
		surface.shader = preload("res://scripts/roof_surface.gdshader")
		surface.set_shader_parameter("color", trim)
		surface.set_shader_parameter("grit", preload("res://assets/asphalt_07_Diffuse.jpg"))
		roof_materials[trim] = surface
	block(lot, Vector3(0, height + 0.22, 0), Vector3(9.6, 0.27, 9.6), trim).material_override = roof_materials[trim]
	if not restaurant:
		for side: float in [-1.0, 1.0]:
			block(lot, Vector3(side * 4.58, height + 0.51, 0), Vector3(0.25, 0.4, 9.35), trim)
			block(lot, Vector3(0, height + 0.51, side * 4.58), Vector3(9.1, 0.4, 0.25), trim)
	for x: float in [-1.72, 1.72]:
		var housing := Color("757978")
		block(lot, Vector3(x, height + 0.55, -1.32), Vector3(1.78, 0.43, 1.35), housing).material_override = _static_enamel(housing)
		block(lot, Vector3(x, height + 0.78, -1.32), Vector3(1.71, 0.052, 1.27), TRIM, false)
		for i in 6:
			block(lot, Vector3(x - 0.64 + i * 0.255, height + 0.815, -1.32), Vector3(0.073, 0.023, 1.03), CURB, false)
	block(lot, Vector3(-2.8, height + 0.69, 2.35), Vector3(0.39, 0.77, 0.4), Color("686e70"))
	block(lot, Vector3(-2.8, height + 1.06, 2.35), Vector3(0.53, 0.09, 0.54), TRIM)
	var tile := Vector2i(floori(lot.position.x / BLOCK), floori(lot.position.z / BLOCK))
	if not restaurant and not downtown and posmod(tile.x * 3 + tile.y, 4) == 0:
		_roof_water_tank(lot, Vector3(2.75, height + 0.355, 2.16), tile)
	if downtown:
		_roof_exhaust(lot, Vector3(2.55, height + 0.35, 2.58))
		block(lot, Vector3(-2.55, height + 1.38, -2.55), Vector3(0.12, 2.05, 0.12), Color("60646a"))
		block(lot, Vector3(-2.55, height + 2.21, -2.55), Vector3(1.52, 0.083, 0.083), Color("60646a"))
		block(lot, Vector3(-2.55, height + 2.47, -2.55), Vector3(0.14, 0.12, 0.14), Color("c97363"), false, true)

func _roof_water_tank(lot: Node3D, at: Vector3, tile: Vector2i) -> void:
	var tank := Node3D.new()
	tank.name = "RoofWaterTank"
	tank.position = at
	lot.add_child(tank)
	if tile == Vector2i(1, -3):
		skyline_photo_target = tank.to_global(Vector3(0, 1.48, 0.74))
	const COATINGS := [Color("697e79"), Color("867666"), Color("726985")]
	var paint: Color = COATINGS[posmod(tile.x + 2 * tile.y, COATINGS.size())]
	var steel := Color("484e51")
	var finish := _static_enamel(steel, 0.52, 0.55)
	var paint_finish := _static_enamel(paint)
	for x: float in [-0.53, 0.53]:
		for z: float in [-0.53, 0.53]:
			block(tank, Vector3(x, 0.24, z), Vector3(0.106, 0.48, 0.106), steel).material_override = finish
		block(tank, Vector3(x, 0.40, 0), Vector3(0.12, 0.13, 1.26), steel).material_override = finish
	var barrel := CylinderMesh.new()
	barrel.top_radius = 0.69
	barrel.bottom_radius = 0.69
	barrel.height = 1.03
	barrel.radial_segments = 20
	var body := MeshInstance3D.new()
	body.mesh = barrel
	body.position.y = 0.97
	body.material_override = paint_finish
	tank.add_child(body)
	var hoops := CylinderMesh.new()
	hoops.top_radius = 0.705
	hoops.bottom_radius = 0.705
	hoops.height = 0.043
	hoops.radial_segments = 20
	for height: float in [0.52, 0.77, 1.22, 1.43]:
		var band := MeshInstance3D.new()
		band.mesh = hoops
		band.position.y = height
		band.material_override = finish
		tank.add_child(band)
	var cap := CylinderMesh.new()
	cap.top_radius = 0.31
	cap.bottom_radius = 0.73
	cap.height = 0.20
	cap.radial_segments = 20
	var roof := MeshInstance3D.new()
	roof.mesh = cap
	roof.position.y = 1.55
	roof.material_override = finish
	tank.add_child(roof)
	register_camera_prop(tank, Vector3.UP * 1.02, Vector3(1.42, 1.23, 1.42))
	var plate_at := Vector3(0, 1.02, 0.701)
	block(tank, plate_at, Vector3(0.78, 0.23, 0.018), steel, false).material_override = finish
	var warning := _sign(tank, "RAIN RESERVE\nDO NOT REFILL WITH SOUP", plate_at + Vector3.BACK * 0.012, 24, CREAM)
	warning.pixel_size = 0.002
	warning.outline_size = 0
	warning.visibility_range_end = 28.0

func _roof_exhaust(lot: Node3D, at: Vector3) -> void:
	var tin := Color("718186")
	block(lot, at + Vector3(0, 0.08, 0), Vector3(1.42, 0.16, 1.18), TRIM)
	block(lot, at + Vector3(0, 0.44, 0), Vector3(1.20, 0.57, 0.96), tin).material_override = _static_enamel(tin)
	var cap := block(lot, at + Vector3(0, 0.80, 0), Vector3(1.37, 0.15, 1.13), tin)
	cap.material_override = _static_enamel(tin)
	cap.rotation.x = -0.12
	for row in 4:
		block(lot, at + Vector3(0, 0.29 + row * 0.10, 0.49), Vector3(0.96, 0.044, 0.035), TRIM, false)
	var plate := _sign(lot, "EXHAUST ONLY\nNO INTAKE OF OPINIONS", at + Vector3(0, 0.80, 0.57), 20, CREAM)
	plate.pixel_size = 0.003
	plate.visibility_range_end = 22.0



func build_windsock(parent: Node3D, at: Vector3, size: float) -> Node3D:
	var sock := Node3D.new()
	sock.position = at
	sock.scale = Vector3.ONE * size
	parent.add_child(sock)
	for stripe in 5:
		var width := 0.28 - stripe * 0.035
		var sleeve := CylinderMesh.new()
		sleeve.top_radius = width - 0.035
		sleeve.bottom_radius = width
		sleeve.height = 0.26
		sleeve.radial_segments = 16
		sleeve.rings = 3
		sleeve.cap_top = false
		sleeve.cap_bottom = false
		var part := MeshInstance3D.new()
		part.mesh = sleeve
		part.material_override = _canvas(Color("bd6745") if stripe % 2 == 0 else Color("ded3b4"))
		part.set_instance_shader_parameter("windsock", true)
		part.position.z = (stripe + 0.5) * 0.26
		part.set_instance_shader_parameter("sleeve_center", part.position.z)
		part.extra_cull_margin = 0.18
		part.rotation.x = PI / 2.0
		sock.add_child(part)
	return sock

func pose_windsock(sock: Node3D, wind: Vector3, time: float) -> void:
	var speed := Vector2(wind.x, wind.z).length()
	if speed > 0.01:
		sock.rotation.y = atan2(wind.x, wind.z)
	sock.rotation.x = lerpf(1.15, 0.14, clampf(speed / 0.7, 0.0, 1.0)) + sin(time * 5.5) * minf(speed, 0.10)
	var tension := clampf(speed / 0.7, 0.0, 1.0)
	for part: MeshInstance3D in sock.get_children():
		part.set_instance_shader_parameter("sock_motion", Vector2(tension, fposmod(time * 8.0, TAU)))

func _canvas(dye: Color) -> ShaderMaterial:
	if not awning_materials.has(dye):
		var surface := ShaderMaterial.new()
		surface.shader = preload("res://scripts/canvas_awning.gdshader")
		surface.set_shader_parameter("dye", dye)
		surface.set_shader_parameter("wet", wet)
		awning_materials[dye] = surface
	return awning_materials[dye]

func _awning_valance(dye: Color) -> ShaderMaterial:
	if not awning_valances.has(dye):
		var material := ShaderMaterial.new()
		material.shader = preload("res://scripts/awning_valance.gdshader")
		material.set_shader_parameter("dye", dye)
		material.set_shader_parameter("wet", wet)
		awning_valances[dye] = material
	return awning_valances[dye]

func _storefront_trim(lot: Node3D, restaurant: bool, downtown: bool) -> void:
	var panel := Color("756256") if not restaurant else Color("487075")
	for side: float in [-1.0, 1.0]:
		var bulkhead := Vector3(side * 2.63, 0.42, 4.82)
		block(lot, bulkhead, Vector3(2.26, 0.52, 0.30), panel)
		var coping := bulkhead + Vector3(0, 0.28, 0.068)
		obstacle(lot, bulkhead + Vector3.BACK * 0.044, Vector2(2.37, 0.388))
		block(lot, coping, Vector3(2.37, 0.09, 0.34), TRIM)
	var landing := block(lot, Vector3(0, 0.153, 5.09), Vector3(1.86, 0.028, 1.09), CURB, false)
	landing.material_override = park_paving
	if downtown and not restaurant:
		_office_entrance(lot)
		return
	const AWNING_DYES := [Color("ed3254"), Color("138f85"), Color("7439b0"), Color("f08629")]
	var tile := Vector2i(floori(lot.position.x / BLOCK), floori(lot.position.z / BLOCK))
	var dye: Color = DutchOven.RED if tile==DutchOven.TILE else Color("315ab0") if restaurant else AWNING_DYES[posmod(hash(tile), AWNING_DYES.size())]
	for i in 10:
		var stripe := CREAM if i % 2 == 0 else dye
		var x := (i - 4.5) * 0.42
		var panel_mesh := block(lot, Vector3(x, 2.24, 5.03), Vector3(0.42, 0.063, 0.92), stripe)
		panel_mesh.rotation.x = 0.21
		panel_mesh.material_override = _canvas(stripe)
		block(lot, Vector3(x, 2.07, 5.48), Vector3(0.42, 0.18, 0.055), stripe).material_override = _awning_valance(stripe)
	var trim := Color("3f4745")
	var bracket_finish := _static_enamel(trim)
	for side: float in [-1.0, 1.0]:
		var brace := block(lot, Vector3(side * 1.97, 2.00, 4.94), Vector3(0.041, 0.046, 0.81), trim)
		brace.rotation.x = -0.37
		brace.material_override = bracket_finish



func _paint_material(color: Color) -> ShaderMaterial:
	if not paint_materials.has(color):
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://scripts/road_paint.gdshader")
		paint.set_shader_parameter("tint", color)
		paint.set_shader_parameter("substrate", preload("res://assets/asphalt_07_Diffuse.jpg"))
		paint.set_shader_parameter("substrate_normal", preload("res://assets/asphalt_07_nor_gl.jpg"))
		paint_materials[color] = paint
	return paint_materials[color]

func _road_paint(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mark := block(parent, at, size, color, false)
	mark.material_override = _paint_material(color)
	return mark

func build_crossing_details() -> void:
	tactile_paving.shader = preload("res://scripts/tactile_paving.gdshader")
	tactile_paving.set_shader_parameter("aggregate", preload("res://assets/asphalt_07_Diffuse.jpg"))
	tactile_paving.set_shader_parameter("wet", wet)
	var pad := PlaneMesh.new()
	pad.size = Vector2(0.87, 0.68)
	var pads := MultiMesh.new()
	pads.mesh = pad
	pads.transform_format = MultiMesh.TRANSFORM_3D
	var pad_transforms: Array[Transform3D] = []
	for x in range(1 - HALF_CITY, HALF_CITY):
		for z in range(1 - HALF_CITY, HALF_CITY):
			var intersection := Vector3(x * BLOCK, 0, z * BLOCK)
			for direction in 4:
				var facing := Basis(Vector3.UP, direction * PI / 2.0)
				for side: float in [-1.0, 1.0]:
					var center := intersection + facing * Vector3(side * 5.53, 0.145, CROSSING_OFFSET + 0.76)
					var tile := Vector2i(floori(center.x / BLOCK), floori(center.z / BLOCK))
					if tile != comedy_club.TILE and clear_at(center, 0.55):
						if tile == breeze_market.TILE:
							center.y = 0.167
						elif tile in PLAZAS:
							center.y = 0.154
						pad_transforms.append(Transform3D(facing, center))
	pads.instance_count = pad_transforms.size()
	for i in pad_transforms.size():
		pads.set_instance_transform(i, pad_transforms[i])
	var paving := MultiMeshInstance3D.new()
	paving.name = "TactileCrossingPads"
	paving.multimesh = pads
	paving.material_override = tactile_paving
	paving.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(paving)
	street_surfaces = [asphalt, lot_asphalt, park_paving, park_grass, sidewalk, facade_sidewalk] + paint_materials.values()
	if not forward_lighting.active:
		street_shadows.apply(street_surfaces, sun.global_basis.z, false, 0.42)



# Cladding, window surrounds, mullions, reflective coating, bays and crown.
# The six office addresses retain their own materials across weather changes.
const TOWER_STYLES := {
	Vector2i(2,-4): [Color("226d65"),Color("e7ce8b"),Color("153f4a"),Color("30b897"),4,0],
	Vector2i(2,0):  [Color("cc8b46"),Color("ffdb9e"),Color("773f30"),Color("f19c55"),2,1],
	Vector2i(3,-5): [Color("ac513a"),Color("efd6b1"),Color("66372e"),Color("76b8cd"),3,2],
	Vector2i(3,-1): [Color("325484"),Color("97bed2"),Color("163659"),Color("469be7"),3,0],
	Vector2i(4,-2): [Color("26998d"),Color("e0eaca"),Color("153e4a"),Color("46d6cb"),2,2],
	Vector2i(4,0):  [Color("c05937"),Color("efa657"),Color("5f332d"),Color("ea8554"),4,1],
}

func _tower_style(tile: Vector2i) -> Array:
	return TOWER_STYLES.get(tile,TOWER_STYLES[Vector2i(3,-1)])

func _stepped_tower(lot: Node3D, tile: Vector2i, base: float, levels: int, cladding: Material) -> float:
	var design := _tower_style(tile)
	var rim: Color = design[1]
	var metal: Color = design[2]
	var bays: int = design[4]
	var crown: int = design[5]
	var glass := _glass.duplicate() as ShaderMaterial
	glass.set_shader_parameter("offices",true)
	glass.set_shader_parameter("coating",design[3])
	tower_glass[tile] = glass
	var lighting:=tower_beacon.duplicate() as ShaderMaterial
	var tone:Color=[Color("58e3d7"),Color("ffab52"),Color("ff6747"),Color("75c9ff"),Color("72ffbd"),Color("ff9167")][maxi(0,TOWER_STYLES.keys().find(tile))]
	lighting.set_shader_parameter("accent",tone)
	crown_lenses.append(lighting)
	for finish in [lighting,glass,material(rim), material(metal)]:
		tower_trim[finish] = true
	var height := float(levels) * 1.34
	var shaft := block(lot, Vector3(0, base + 0.34 + height * 0.5, 0), Vector3(6.15, height, 6.15), TRIM)
	shaft.material_override = cladding
	var pitch := 5.76 / bays
	var pane_width: float = pitch * [0.69,0.77,0.90][crown]
	var pane_height: float = [1.16,0.85,0.94][crown]
	for facing in 4:
		var facade := Node3D.new()
		facade.rotation.y = facing * PI / 2.0
		lot.add_child(facade)
		# Extruded caps sit just outside the parapet. All diffusers
		# on one tower share a single instanced draw at every distance.
		var parapet:=base+height+.4
		block(facade,Vector3(0,parapet,3.254),Vector3(6.50,.074,.038),rim,false).material_override=lighting
		if crown==1:
			for level in 3:
				var edge:=4.7-level*1.15
				block(facade,Vector3(0,parapet+.208+level*.21,edge*.5+.011),Vector3(edge,.057,.027),rim,false).material_override=lighting
		elif crown==2:
			for x in [-2.43,2.43]:
				block(facade,Vector3(x,parapet+.78,1.91),Vector3(.071,.31,.071),rim,false).material_override=lighting
		if crown == 0:
			# Fluted perimeter piers project just above the parapet.
			for column in bays+1:
				var x := pitch*(column-bays*0.5)
				block(facade,Vector3(x,base+height*0.5+0.57,3.12),Vector3(.12,height+.45,.18),rim,false)
				if column in [0,bays]:
					block(facade,Vector3(x,base+height*.5+.57,3.223),Vector3(.052,height+.41,.031),rim,false).material_override=lighting
		for floor_index in levels:
			var y := base + 1.01 + floor_index * 1.34
			if crown == 2:
				block(facade, Vector3(0,y-.59,3.12),Vector3(6.13,.092,.35),rim,false)
			for index in bays:
				var bay := pitch*(index+0.5-bays*0.5)
				block(facade,Vector3(bay,y,3.086),Vector3(pane_width+.11,pane_height+.12,.08),rim,false)
				block(facade,Vector3(bay,y,3.138),Vector3(pane_width,pane_height,.036),GLASS,false).material_override = glass
				var bar := Vector3(pane_width,.044,.026) if crown==0 else Vector3(.051,pane_height,.026)
				block(facade,Vector3(bay,y+(.24 if crown==0 else .0),3.168),bar,metal,false)
	var cap := base + height + 0.4
	block(lot, Vector3(0, cap, 0), Vector3(6.48, 0.21, 6.48), rim, false)
	if crown == 1:
		for step in 3:
			var span := 4.7-step*1.15
			block(lot,Vector3(0,cap+.21+step*.21,0),Vector3(span,.213,span),metal if step!=1 else rim,false)
	elif crown == 2:
		block(lot,Vector3(0,cap+.35,0),Vector3(3.15,.62,3.15),metal,false)
		block(lot,Vector3(0,cap+.69,0),Vector3(5.27,.12,4.0),rim,false)
	else:
		block(lot,Vector3(0,cap+.35,0),Vector3(3.1,.62,3.1),metal,false)
	block(lot, Vector3(0, cap + 0.94, 0), Vector3(0.12, 1.31, 0.12), rim)
	for side: float in [-1.0, 1.0]:
		var brace := block(lot, Vector3(side * 0.20, cap + 0.64, 0), Vector3(0.065, 0.73, 0.065), rim)
		brace.rotation.z = side * 0.57
	var lens := block(lot, Vector3(0, cap + 1.62, 0), Vector3(0.22, 0.15, 0.22), Color("c97363"), false)
	lens.material_override = tower_beacon
	return cap + 1.75




func _build_street_names() -> void:
	for x in range(1 - HALF_CITY, HALF_CITY):
		for z in range(1 - HALF_CITY, HALF_CITY):
			_build_street_sign(Vector2i(x, z))

func _build_street_sign(junction: Vector2i) -> void:
	var enamel := Color("326765")
	var silver := Color("93978c")
	var post := Node3D.new()
	post.position = Vector3(junction.x * BLOCK - 4.47, 0, junction.y * BLOCK + 4.42)
	if not signals.junctions.has(junction):
		post.position = Vector3(junction.x * BLOCK - 5.35, 0, junction.y * BLOCK + 5.35)
	add_child(post)
	street_shadows.box(post.position + Vector3.UP * 1.12, Vector3(0.13, 2.24, 0.13))
	street_shadows.box(post.position + Vector3.UP * 2.15, Vector3(1.66, 0.22, 0.07))
	street_shadows.box(post.position + Vector3.UP * 2.41, Vector3(0.07, 0.22, 1.66))
	street_signs.append(post)
	var sign_body := street_objects.register(post,&"sign",&"metal",30.0,3.75,Vector3(0.18,2.50,0.18))
	obstacle(post, Vector3.ZERO, Vector2(0.18, 0.18),sign_body)
	var galvanized := _static_enamel(silver, 0.45, 0.64)
	block(post, Vector3(0, 1.12, 0), Vector3(0.096, 2.24, 0.096), silver).material_override = galvanized
	block(post, Vector3(0, 0.12, 0), Vector3(0.17, 0.24, 0.17), silver).material_override = galvanized
	var words := [STREETS[junction.y + HALF_CITY - 1], AVENUES[junction.x + HALF_CITY - 1]]
	for axis in 2:
		var plate := Node3D.new()
		plate.rotation.y = axis * PI / 2.0
		plate.position.y = 2.15 + axis * 0.26
		plate.scale.x = 0.82
		post.add_child(plate)
		var blade := block(plate, Vector3.ZERO, Vector3(1.66, 0.22, 0.104), enamel)
		blade.material_override = _static_enamel(enamel)
		blade.set_meta("street_blade", true)
		register_camera_prop(plate, Vector3.ZERO, Vector3(1.66, 0.22, 0.066),sign_body)
		for face in [-1, 1]:
			var text := _sign(plate, words[axis], Vector3(0, 0, face * 0.061), 19, CREAM)
			text.font = boulevard.display_font()
			text.pixel_size = minf(0.0068, 1.52 / text.font.get_string_size(text.text, HORIZONTAL_ALIGNMENT_LEFT, -1, text.font_size).x)
			text.outline_size = 0
			lettering.mount(text, 112.0)
			text.rotation.y = PI if face < 0 else 0.0
	var district := district_name(post.position)
	var district_tints := {
		"Downtown": Color("355477"),
		"Freight District": Color("805d43"),
		"South Gas City": Color("3c624c"),
		"North Gas City": Color("565477"),
		"Central Gas City": Color("3b5661")
	}
	var tint: Color = district_tints[district]
	var plaque := Vector3(0, 1.946, 0)
	block(post, plaque, Vector3(1.31, 0.166, 0.105), tint).material_override = _static_enamel(tint)
	for face: float in [-1.0, 1.0]:
		var label := _sign(post, district.to_upper(), plaque + Vector3.BACK * face * 0.064, 26, CREAM)
		label.name = "DistrictPlaque" if face > 0.0 else "DistrictPlaqueBack"
		label.rotation.y = PI if face < 0.0 else 0.0
		label.pixel_size = 0.0033
		label.outline_size = 0
		lettering.mount(label, 88.0)
	fittings.pack(post, _cube, 224.0)

func district_name(at: Vector3) -> String:
	if maxf(absf(at.x),absf(at.z)) > LIMIT:
		var area:int=island.suburbs.zone(Vector2(at.x,at.z))
		if area>=0:return island.suburbs.NAMES[area]
		return island.AVENUES[island.district(Vector2(at.x,at.z))].capitalize()
	var x := floori(at.x / BLOCK)
	var z := floori(at.z / BLOCK)
	if x >= 2 and z <= 0:
		return "Downtown"
	if x <= -3 and z <= 1:
		return "Freight District"
	if z >= 2:
		return "South Gas City"
	if z <= -3:
		return "North Gas City"
	return "Central Gas City"

func intersection_name(at: Vector3) -> String:
	var p:=Vector2(at.x,at.z)
	if island.RiversidePark.on_site(p):
		return "Riverside Park" if p.x<207.0 else "Riverside Parking"
	if absf(p.x-island.River.AXIS)<19.0 and absf(p.y)<620.0:
		if not island.River.on_bridge(p):return "River Walk"
		if absf(p.y)<7.:return "Suspension Bridge"
		return "Coastal Highway" if absf(p.y)>590. else "River Crossing"
	if maxf(absf(at.x),absf(at.z))>LIMIT:
		var height:=island.Relief.altitude(p)
		if height>35.0:return "Port Puff Summit"
		if height>=1.0:return "Hill road  ·  %d m" % roundi(height)
		if absf(island.inland(p)-39.)<7.5:return "Coastal Highway"
	var junction := Vector2i(roundi(at.x / BLOCK), roundi(at.z / BLOCK))
	if absi(junction.x) >= HALF_CITY or absi(junction.y) >= HALF_CITY:
		return district_name(at) if maxf(absf(at.x),absf(at.z))>LIMIT else "Outer Gas City"
	return "%s / %s" % [AVENUES[junction.x + HALF_CITY - 1], STREETS[junction.y + HALF_CITY - 1]]

func foot_surface(at: Vector3) -> int:
	if maxf(absf(at.x),absf(at.z))>LIMIT:
		var p := Vector2(at.x,at.z)
		if island.RiversidePark.on_site(p):return island.RiversidePark.surface(p,wet)
		if absf(p.x-138.0)<18.5 and absf(p.y)<610.0:return 2 if wet else 0
		var d:float = island.inland(p)
		var road:=minf(minf(absf(p.x),absf(p.y)),minf(absf(fposmod(p.x,46)-23),absf(fposmod(p.y,46)-23)))
		if absf(d-39)<4.6 or (d>39 and road<4.45) or island.Avenues.distance_to_road(p)<4.45: return 2 if wet else 0
		if island.courts.blocks.has(Vector2i((p/46.).round())):return 2 if wet else 0
		return 1 if d<34 or road>7.8 else 0
	var tile := Vector2i(floori(at.x / BLOCK), floori(at.z / BLOCK))
	var middle := (Vector2(tile) + Vector2(0.5, 0.5)) * BLOCK
	var local := Vector2(at.x, at.z) - middle
	if tile in PLAZAS and absf(absf(local.x) - 4.25) < 1.87 and absf(absf(local.y) - 4.25) < 1.87:
		return 1
	if wet and maxf(absf(local.x), absf(local.y)) > BLOCK * 0.5 - 4.45:
		return 2
	return 0

func wet_footstep_height(at: Vector3) -> float:
	if absf(at.x-184.)<7.675 and absf(at.z+91.232)<11.655:return .074
	var tile := Vector2i(floori(at.x / BLOCK), floori(at.z / BLOCK))
	var middle := (Vector2(tile) + Vector2(0.5, 0.5)) * BLOCK
	var offset := Vector2(at.x, at.z) - middle
	var edge := maxf(absf(offset.x), absf(offset.y))
	if edge > BLOCK * 0.5 - 4.45:
		return 0.023
	if edge <= 7.0 and sidewalk_tiles.has(tile):
		if tile in PLAZAS:
			if absf(absf(offset.x) - 4.25) <= 1.875 and absf(absf(offset.y) - 4.25) <= 1.875:
				return -1.0
			return 0.163
		return 0.153
	return -1.0


func listen_to_fountains(at: Vector3, suspended: bool) -> void:
	for fountain in fountain_audio:
		fountain.listen(at, suspended)


func timber(color: Color, deck_planks := false) -> ShaderMaterial:
	var key: Array = [color, deck_planks]
	if not timber_materials.has(key):
		var surface := ShaderMaterial.new()
		surface.shader = preload("res://scripts/weathered_wood.gdshader")
		surface.set_shader_parameter("stain", color)
		surface.set_shader_parameter("wet", wet)
		surface.set_shader_parameter("deck_planks", deck_planks)
		timber_materials[key] = surface
	return timber_materials[key]

