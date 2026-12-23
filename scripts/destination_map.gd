extends PanelContainer

const Units := preload("res://scripts/units.gd")

const FREIGHT_AUDIT := "Suspicious Freight"
const DRIVE_THROUGHS := "Drive-Through Receipts"
const SHOP_NOTICES := "Window Shopper"
const SHOP_REVISIT_PREFIX := "Pin "
const FAN_SERVICE := "Freight Fan Service"
const COMEDY_CLUB := "Silent But Deadly"
const LOST_PROPERTY := "Lost and Found"

const PIN := Color("f2a9ff")
const MUSEUM_LOANS := "Museum Loan Forms"
const LOCAL_REVIEWS := "Local Reviews"
const REVIEW_DISTRICTS := ["Central Gas City", "Downtown", "Freight District", "North Gas City", "South Gas City"]
const CITY_TOKENS := "City Tokens"
const FOUNTAIN_ORDINANCES := "Fountain Ordinances"
const FIELD_GUIDE := "Public Gardens Field Guide"
const PLANT_REVISIT_PREFIX := "Revisit plant · "
const WISHING_FOUNTAIN := "Breeze Garden Wishing Fountain"
const SPARE_BREEZE := "Spare Breeze Delivery"
const EVENING_DRAFT := "The Evening Draft"
const TRANSIT_COURIER := "Late Again Courier"
const TRANSIT_NOTICES := "Route 07 Timetable Audit"
const TRANSIT_RETURN := "Return to Sender"
const AIR_MILES := "Air Miles"
const AIR_INSPECTION := "Air inspection"
const NEAREST_PALACE := "Nearest Slider Palace"
const PUBLIC_WORKS := "Public Works Inspection"
const REFUND_OFFICE := "Refund Office"
const PUBLIC_CLOTHESLINE := "Public Clothesline"
const NORTH_FORECAST_OFFICE := "North Forecast Office"
const COUNCIL_MINUTES := "Council Minutes"
const ACTIVE_MISSION := "Active mission"
const AIR_REPORT := "Downtown Air Quality Report"
const SURVEY_REPORT_PREFIX := "Park Survey · "
var game: Node3D
var destination := Vector3.INF
var destination_name := ""
var destinations: VBoxContainer
var hint: Label
var scroll: ScrollContainer
var route := PackedVector2Array()
var route_origin := Vector3.INF
var route_goal:=Vector2.INF
var plans:=0
var chart: Control
var shop_curb := Vector3.INF
var in_directory := false
var atlas:Control

func browse()->void:
	if is_instance_valid(game.roadshow) and game.roadshow.live:game.roadshow.finish()
	if not game.campaign.live:
		open()
		return
	if atlas==null:
		atlas=preload("res://scripts/city_atlas.gd").new()
		game.campaign.layer.add_child(atlas)
		atlas.build(self)
		hidden.connect(atlas.hide)
	in_directory=false
	show()
	atlas.browse()

func mission_stop()->Vector3:
	if game.campaign.shifts.active:return game.campaign.shifts.venue.step
	if game.midway.fight.active:return game.midway.fight.target()
	if game.backlot.job.active:return game.backlot.job.target()
	if game.campaign.alibi.active:return game.campaign.alibi.anchor
	if game.campaign.copies.active:return game.campaign.copies.anchor
	if game.lunch.active:return game.lunch.target
	if game.tax.active:return game.tax.target
	if game.wedding.active:return game.wedding.target
	if game.delivery_marker.visible:return game.active_mission_target()
	return Vector3.INF

func build(owner_game: Node3D) -> void:
	game = owner_game
	position = Vector2(398, 108)
	size = Vector2(484, 504)
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("18232e")
	panel.border_color = Color("739496")
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(12)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		panel.set_content_margin(side, 24.0)
	add_theme_stylebox_override("panel", panel)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	add_child(body)
	var title := Label.new()
	title.text = "Gas City destinations"
	title.add_theme_font_size_override("font_size", 26)
	body.add_child(title)
	hint = Label.new()
	hint.text = "Choose a destination to set a waypoint."
	body.add_child(hint)
	scroll = ScrollContainer.new()
	scroll.custom_minimum_size.y = 330
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	body.add_child(scroll)
	destinations = VBoxContainer.new()
	destinations.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(destinations)
	var clear := Button.new()
	clear.text = "Clear waypoint"
	clear.pressed.connect(_pick.bind("", Vector3.INF))
	body.add_child(clear)
	var map_holder:=Node2D.new()
	add_child(map_holder)
	chart = preload("res://scripts/sea_chart.gd").new()
	map_holder.add_child(chart)
	chart.build(self)
	hide()

func open() -> void:
	in_directory = false
	chart.preview = Vector3.INF
	chart.queue_redraw()
	for entry in destinations.get_children():
		destinations.remove_child(entry)
		entry.queue_free()
	if game.lunch.active:
		_add(ACTIVE_MISSION,game.lunch.target,"Lunch Rush  •  "+game.lunch.customer())
		var cancel_order := Button.new()
		cancel_order.text = "End Lunch Rush    ·    Return to Free Roam"
		cancel_order.alignment = HORIZONTAL_ALIGNMENT_LEFT
		cancel_order.custom_minimum_size.y = 33
		cancel_order.pressed.connect(game.lunch.cancel)
		destinations.add_child(cancel_order)
	if game.tax.active and game.tax.target.is_finite():
		_add(ACTIVE_MISSION,game.tax.target,game.tax.TITLES[game.tax.stage])
	if game.wedding.active and game.wedding.target.is_finite():
		_add(ACTIVE_MISSION, game.wedding.target, game.wedding.stage_title())
	_add(NEAREST_PALACE, _nearest_restaurant())
	_add(game.city.directory.OVEN, game.city.DutchOven.DOOR, "Restaurant  •  Lunch Rush")
	var shops := Button.new()
	shops.text = "Shop directory    ·    %d places to eat and shop" % game.city.directory.signs.size()
	shops.name = "Directory"
	shops.custom_minimum_size.y = 35
	shops.alignment = HORIZONTAL_ALIGNMENT_LEFT
	shops.add_theme_color_override("font_color",Color("88e6da"))
	shops.pressed.connect(_open_directory)
	destinations.add_child(shops)
	if game.mission==10 and not (game.wedding.active or game.lunch.active or game.tax.active):
		var club:=Button.new()
		club.name="FartClub"
		club.alignment=HORIZONTAL_ALIGNMENT_LEFT
		club.custom_minimum_size.y=35.
		club.disabled=not game.club.allowed(game)
		var action:="Fighting tutorial + rooftop bouts"
		if club.disabled:action="Lose the police" if game.heat>0. else "Get out of the car" if game.current_car else "Finish your activity first"
		elif game.wallet.completed.has("club-round-2"):action="Championship rematch"
		club.text="FART CLUB    ·    "+action
		club.pressed.connect(game.club.start.bind(game))
		club.add_theme_color_override("font_color",Color("ffce77"))
		destinations.add_child(club)
	_add("Suspension Bridge",Vector3(138,0,0),"River crossing")
	_add("Riverside Park",Vector3(174.8,0,46),"West gate")
	_add("Riverside Parking",Vector3(230,0,46),"16 spaces")
	for id in game.city.island.Avenues.ROUTES.size():
		var curve:Vector2=game.city.island.Avenues.at(id,.5)
		_add(game.city.island.Avenues.NAMES[id],Vector3(curve.x,0,curve.y),"Winding avenue")
	_add("Port Puff Summit",Vector3(-414,0,-69),"40 yd above sea level")
	for stop in [["Lighthouse Beach",0.0],["South Breeze",PI*0.5],["Port Puff",PI],["Windward Heights",PI*1.5]]:
		var pin:Vector2 = game.city.island.shore(stop[1],39.0)
		_add(stop[0],Vector3(pin.x,0,pin.y),"Coastal highway")
	_add("Gas City centre",Vector3(0,0,-23),"Return to downtown")
	_add(game.city.OVERLOOK_NAME, game.city.OVERLOOK_READER, "Viewing permit [G]")
	var park_status := "Certified Quiet · Dedication [G]" if game.quiet_test_passed else "Quiet Test on foot [G]"
	_add(game.city.QUIET_PARK_NAME, _quiet_park_stop(), park_status)
	_add(game.city.ECHO_STATION_NAME, game.city.ECHO_STATION_READER, "Calibration filed" if game.echo_calibrated else "Echo calibration on foot")
	_add(game.city.NORTH_TERRACE_NAME, game.city.NORTH_TERRACE_ENTRANCE, "Air mail delivered" if game.terrace_mail_sent else "Paper Air Mail on foot")
	var drive_through: Node3D = game.city.drive_through
	_add_discovery(DRIVE_THROUGHS, drive_through.unordered_stops(), drive_through.stops.size())
	var unread_shops := _unread_shop_notices()
	var shop_total: int = game.city.shop_notice_locations.size()
	_add(SHOP_NOTICES, _nearest_point(unread_shops) if not unread_shops.is_empty() else Vector3.INF,
		"%d/%d businesses" % [game.read_shop_notices.size(), shop_total], not unread_shops.is_empty())
	if not game.read_shop_notices.is_empty():
		var scrapbook := Button.new()
		scrapbook.text = "Read Window Shopper scrapbook"
		scrapbook.alignment = HORIZONTAL_ALIGNMENT_LEFT
		scrapbook.pressed.connect(_open_shop_scrapbook)
		destinations.add_child(scrapbook)
	match game.postcard_state:
		0:
			_add(game.POSTCARD_DELIVERY, game.city.NORTH_POST_NOTICE, "Pick up at North Edge Post")
		1:
			_add(game.POSTCARD_DELIVERY, game.POSTCARD_DROP, "Deliver to Last Stop Umbrellas")
		2:
			_add(game.POSTCARD_DELIVERY, game.POSTCARD_DROP, "Delivered · Read postcard")
	_add("Museum of Bad Science", game.city.museum.DESK, "Complete" if game.city.museum.completed else "Tour")
	if game.city.museum.completed:
		_add(MUSEUM_LOANS, game.city.museum.loan_target(), game.city.museum.loan_status(), not game.city.museum.loan_complete)
	var course: Node3D = game.city.slalom
	var record: float = course.wet_best if game.city.wet else course.best
	_add("Exhausted Auto Slalom", course.marker.position, "%s best %.1fs" % ["Wet" if game.city.wet else "Dry", record] if record > 0.0 else "")
	var club: Node3D = game.city.comedy_club
	_add(COMEDY_CLUB, club.MIC, "%s · %d/%d jokes" % [club.show_title(), club.line, club.SET.size()])
	var ride_status := "%d rides" % int(game.air_miles.completed)
	if game.air_miles.best_fare > 0:
		ride_status += " · Best fare %d" % int(game.air_miles.best_fare)
	if game.air_miles.fare_car != null:
		ride_status = "Drop-off · %.1fs" % game.air_miles.patience
	_add(AIR_MILES, game.air_miles.destination(), ride_status)
	if game.air_miles.fare_car == null:
		var dispatch := Button.new()
		dispatch.text = "Air Miles Dispatch   ·   Choose next fare"
		dispatch.alignment = HORIZONTAL_ALIGNMENT_LEFT
		dispatch.custom_minimum_size.y = 33
		dispatch.pressed.connect(func() -> void:
			hide()
			game.air_miles.open_dispatch(game)
		)
		destinations.add_child(dispatch)
	_add("Lost Property Kiosk", game.air_miles.CLAIM_READING_SPOT, "Claim log")
	var drains: Array = game.city.DRAIN_INSPECTIONS
	if game.drains_inspected < drains.size():
		_add(PUBLIC_WORKS, drains[game.drains_inspected], "%d/%d" % [game.drains_inspected, drains.size()])
	else:
		_add(PUBLIC_WORKS, Vector3.INF, "Complete", false)
		for i in drains.size():
			_add(game.city.DRAIN_FOLLOW_UP_TITLES[i], drains[i], "Drain station %d · Read on foot [G]" % (i + 1))
	_add(AIR_REPORT, game.AIR_REPORT_ACCESS, "Pending" if game.filed_air_samples.is_empty() else "Public copy")
	if game.clean_deliveries.has(game.RETURN_ROUTE):
		_add(REFUND_OFFICE, game.REFUND_POLICY_SPOT, "Read policy on foot [G]")
	_add(PUBLIC_CLOTHESLINE, game.CLOTHESLINE_READER, "Read notice on foot [G]")
	_add(NORTH_FORECAST_OFFICE, game.FORECAST_OFFICE_READER, "Read outlook on foot [G]")
	for i in game.published_survey_count:
		_add(SURVEY_REPORT_PREFIX + String(game.SURVEY_SITES[i]).capitalize(), game.SURVEY_POINTS[i], "Filed")
	if game.published_survey_count == game.SURVEY_POINTS.size():
		_add(game.WIND_APPEAL, game.wind_appeal_target(), game.wind_appeal_objective(), game.wind_appeal_stage < 3)
	var transit: Node3D = game.city.transit
	var transit_status := "Pick up timetable" if transit.stage == 0 else "%s · %.1fs" % [transit.STOP_NAMES[transit.stop_index()], transit.remaining]
	var transit_best: int = transit.wet_best_ms if game.city.wet else transit.best_ms
	if transit.stage == 0 and transit_best >= 0:
		transit_status = "%s best %.2fs" % ["Wet" if game.city.wet else "Dry", transit_best / 1000.0]
	if transit.returning:
		_add(TRANSIT_RETURN, transit.target(), transit_status)
	else:
		_add(TRANSIT_COURIER, transit.target(), transit_status)
		if transit.stage == 0 and transit.return_available():
			_add(TRANSIT_RETURN, transit.return_pickup(), "Pick up complaint [G]")
	if transit.return_available():
		_add_discovery(TRANSIT_NOTICES, transit.unread_notices(), transit.STOPS.size())
	_add("Municipal Breeze", game.city.public_art.sign.global_position, "Complete" if game.city.public_art.credited else "Sculpture")
	var exam: Node3D = game.city.parking_exam
	var parking_status := "Reverse exam available" if exam.passed else "Try it"
	if exam.reverse_passed:
		parking_status = "Meters audited" if exam.meter_audit_complete() else "Meter audit available"
	_add("Parking Exam", exam.BAY, parking_status)
	_add("Breeze Market", game.city.breeze_market.order_target(), "%d/3 orders" % game.city.breeze_market.order)
	var market: Node3D = game.city.breeze_market
	if market.completed:
		match market.delivery_state:
			0:
				_add(market.DELIVERY_NAME, market.counters[2], "Pick up at Fresh Breeze")
			1:
				_add(market.DELIVERY_NAME, market.DELIVERY_DESK, "Deliver to North End Laundrette")
			2:
				_add(market.DELIVERY_NAME, market.DELIVERY_DESK, "Delivered · Signed receipt")
	_add("Fragile Air", game.fragile_air.destination(), "%d delivered" % game.fragile_air.delivered)
	var yard: Node3D = game.city.freight_yard
	var audit_status := "%d/3 read" % yard.scanned.size()
	if yard.certificate_stamped:
		match yard.silence_audit:
			0: audit_status = "Silence Audit available"
			1: audit_status = "%d/3 sound reports read" % yard.scanned.size() if yard.scanned.size() < yard.SCANS.size() else "Flag a false declaration"
			2: audit_status = "Silence Audit complete"
	elif yard.recheck_complete:
		audit_status = "Stamp certificate"
	elif yard.finished and not yard.rechecking:
		audit_status = "Follow-up available"
	elif yard.scanned.size() == yard.SCANS.size():
		audit_status = "Flag a contradiction"
	_add(FREIGHT_AUDIT, yard.audit_target(), audit_status, yard.silence_audit != 2)
	var fan_status: String = ["Shut off fan", "Pick up filter", "Restart fan", "Complete"][yard.fan_service]
	_add(FAN_SERVICE, yard.fan_service_target(), fan_status, yard.fan_service < 3)
	var lost_property: Node3D = game.city.lost_found
	_add(LOST_PROPERTY, lost_property.waypoint(), lost_property.route_status())
	_add("Dent and Denial", game.city.repair_bay.BAY, "Inspection passed" if game.city.repair_bay.inspection_complete else "Repaint & repair a sedan")
	if game.photo_tour.index < game.photo_tour.shots.size():
		_add("Photo Tour", _photo_tour_waypoint(), game.photo_tour.caption())
	else:
		_add("Photo Tour", Vector3.INF, "Complete", false)
	_add_discovery(CITY_TOKENS, _uncollected_tokens(), game.tokens.size())
	_add_discovery(FOUNTAIN_ORDINANCES, _unread_fountain_ordinances(), game.city.fountain_notices.size())
	_add_discovery(FIELD_GUIDE, _unread_plant_labels(), game.city.garden_plant_labels.size())
	if not game.field_guide.is_empty():
		var guide := Button.new()
		guide.text = "Read collected plant entries"
		guide.alignment = HORIZONTAL_ALIGNMENT_LEFT
		guide.pressed.connect(_open_field_guide)
		destinations.add_child(guide)
	_add(WISHING_FOUNTAIN, game.city.wishing_spot, "Toss a coin")
	if game.spare_breeze_stage > 0:
		var delivered: bool = game.spare_breeze_stage == 2
		_add(SPARE_BREEZE, game.city.wishing_spot, "Delivered" if delivered else "Sample in transit", not delivered)
	if game.field_guide.size() == game.city.garden_plant_labels.size():
		_add(game.SEED_ERRAND, game.seed_errand_target(), game.seed_errand_objective())
	_add_discovery(LOCAL_REVIEWS, _unread_reviews(), game.REVIEW_SPOTS.size())
	if not game.reviewed.is_empty():
		var archive := Button.new()
		archive.text = "Read collected local reviews"
		archive.alignment = HORIZONTAL_ALIGNMENT_LEFT
		archive.pressed.connect(_open_review_archive)
		destinations.add_child(archive)
	for district: String in REVIEW_DISTRICTS:
		var remaining := _unread_reviews(district)
		if not remaining.is_empty():
			_add(LOCAL_REVIEWS + " · " + district, _nearest_point(remaining), "%d unread" % remaining.size())
	var unread := _unread_editions()
	var edition_status := "Complete" if unread.is_empty() else "%d/%d" % [game.draft_editions.size(), game.city.DRAFT_EDITIONS.size()]
	_add(EVENING_DRAFT, _nearest_point(unread), edition_status, not unread.is_empty())
	if not game.draft_editions.is_empty():
		var archive := Button.new()
		archive.text = "Read collected newspaper issues"
		archive.alignment = HORIZONTAL_ALIGNMENT_LEFT
		archive.pressed.connect(_open_draft_archive)
		destinations.add_child(archive)
	_add_discovery(COUNCIL_MINUTES, _unfiled_notices(), game.city.park_notices.points.size())
	if game.delivery_marker.visible:
		_add(ACTIVE_MISSION, game.active_mission_target())
	if game.inspection_time > 0.0:
		var abandon := Button.new()
		abandon.text = "Abandon air inspection"
		abandon.pressed.connect(_abandon_inspection)
		destinations.add_child(abandon)
	if game.mission == 10 and game.delivery_time > 0.0:
		var abandon := Button.new()
		abandon.text = "Abandon delivery replay"
		abandon.pressed.connect(_abandon_delivery)
		destinations.add_child(abandon)
	if game.mission == 10 and game.delivery_time <= 0.0 and game.inspection_time <= 0.0:
		if game.campaign.live and game.replay_delivery<0 and game.campaign.logbook.active=="":
			_add(AIR_INSPECTION,_nearest_restaurant(),"Slider Palace - curb refill starts timer")
		for route_id: int in game.ROUTES:
			var replay := Button.new()
			var route: Dictionary = game.ROUTES[route_id]
			replay.text = "Replay %s · %d stops" % [String(route.name).capitalize(), route.points.size()]
			if game.delivery_bests.has(route_id):
				replay.text += " · Dry %.1fs" % game.delivery_bests[route_id]
			if game.wet_delivery_bests.has(route_id):
				replay.text += " · Wet %.1fs" % game.wet_delivery_bests[route_id]
			if game.clean_deliveries.has(route_id):
				replay.text += " · Intact"
			if route_id == game.PERMIT_ROUTE:
				replay.tooltip_text = "Deliver all four stops with the forms intact to earn the Approved to Vent sticker."
			elif route_id == game.RETURN_ROUTE:
				replay.tooltip_text = "Finish all four west-side returns with the crate intact to earn the Refund Pending sticker."
			elif route_id == game.LAUNDRY_ROUTE:
				replay.tooltip_text = "Deliver the hamper intact to earn the Sock Witness Protection sticker."
			elif route_id == game.FORECAST_ROUTE:
				replay.tooltip_text = "Deliver the forecast intact to earn the Tomorrow Arrived Intact sticker."
			elif route_id == game.SILENCE_ROUTE:
				replay.tooltip_text = "Deliver all five stops intact to earn the Shipped in Silence sticker. Honking damages the cargo."
			replay.pressed.connect(_select_delivery.bind(route_id))
			destinations.add_child(replay)
		if game.replay_delivery >= 0:
			var cancel := Button.new()
			cancel.text = "Clear delivery selection"
			cancel.pressed.connect(_select_delivery.bind(-1))
			destinations.add_child(cancel)
	hint.text = "%s\nNear %s" % [destination_name, game.city.intersection_name(destination)] if has_pin() else "Choose a destination to set a waypoint."
	size.y = 504
	show()
	scroll.set_deferred("scroll_vertical", 0)
	destinations.get_child(0).grab_focus()

func _directory_hint(title:String, at:Vector3) -> void:
	if not in_directory:return
	chart.preview = at
	chart.queue_redraw()
	hint.text = title+"\n"+game.city.directory.slogans[title] if not title.is_empty() else "Shop directory\nPick a shop. Chains route to the closest location."

func _open_directory() -> void:
	for row in destinations.get_children():
		destinations.remove_child(row)
		row.queue_free()
	var book:RefCounted = game.city.directory
	in_directory = true
	var back := Button.new()
	back.text = "Back to Destinations"
	back.pressed.connect(close_directory)
	back.focus_entered.connect(_directory_hint.bind("",Vector3.INF))
	destinations.add_child(back)
	var here:Vector3 = game.current_car.position if game.current_car else game.player.position
	var featured := [book.OVEN,book.DELI,book.CHEESE,"TACO HUT","SLIDER PALACE","PIZZA BUTT","DE-TOOT MY SUIT","FARTCADE","TOOT CLASS AIR"]
	var brands: Array = book.signs.keys()
	brands.sort()
	for item in featured:brands.erase(item)
	for title:String in featured+brands:
		var at:Vector3 = book.nearest(game.city,title,here)
		if not at.is_finite():continue
		var entry := Button.new()
		entry.text = title
		entry.alignment = HORIZONTAL_ALIGNMENT_LEFT
		entry.custom_minimum_size.y = 37
		entry.pressed.connect(_pick.bind(title,at))
		entry.focus_entered.connect(_directory_hint.bind(title,at))
		entry.mouse_entered.connect(_directory_hint.bind(title,at))
		if title in featured:entry.add_theme_color_override("font_color",Color("ffdc88"))
		destinations.add_child(entry)
		var gap := Label.new()
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		gap.offset_right = -12.
		gap.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		gap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		gap.text = Units.distance(here.distance_to(at))
		gap.add_theme_color_override("font_color",Color("8ee0d5"))
		entry.add_child(gap)
	scroll.scroll_vertical = 0
	destinations.get_child(1).grab_focus()

func close_directory() -> void:
	open()
	destinations.get_node("Directory").grab_focus()

func _nearest_restaurant() -> Vector3:
	var origin:Vector3=game.current_car.position if game.current_car else game.player.position
	return game.city.directory.nearest(game.city,"SLIDER PALACE",origin)

func _nearest_point(points: Array[Vector3]) -> Vector3:
	var nearest := Vector3.ZERO
	var gap := INF
	for point in points:
		var distance: float = game.player.position.distance_squared_to(point)
		if distance < gap:
			gap = distance
			nearest = point
	return nearest

func _open_draft_archive() -> void:
	for row in destinations.get_children():
		destinations.remove_child(row)
		row.queue_free()
	var back := Button.new()
	back.text = "Back to Destinations"
	back.pressed.connect(open)
	destinations.add_child(back)
	for issue in game.city.DRAFT_EDITIONS.size():
		if not game.draft_editions.has(issue):
			continue
		var entry := Button.new()
		entry.text = "%02d · %s" % [issue + 1, String(game.city.DRAFT_EDITIONS[issue][0]).replace("\n", " ")]
		entry.alignment = HORIZONTAL_ALIGNMENT_LEFT
		entry.pressed.connect(_read_archive_issue.bind(issue))
		destinations.add_child(entry)
	scroll.scroll_vertical = 0
	hint.text = "The Evening Draft archive\nSelect a collected issue to reread it."
	back.grab_focus()

func _read_archive_issue(issue: int) -> void:
	var article: Array = game.city.DRAFT_EDITIONS[issue]
	var back := _show_archive_page("Back to collected issues", _open_draft_archive, [
		"THE EVENING DRAFT  ·  ISSUE %02d / %02d" % [issue + 1, game.city.DRAFT_EDITIONS.size()],
		String(article[0]).replace("\n", " "),
		String(article[1]),
	])
	var navigation := HBoxContainer.new()
	destinations.add_child(navigation)
	for direction: int in [-1, 1]:
		var next_issue := issue + direction
		while next_issue >= 0 and next_issue < game.city.DRAFT_EDITIONS.size() and not game.draft_editions.has(next_issue):
			next_issue += direction
		var entry := Button.new()
		entry.text = "Previous collected issue" if direction < 0 else "Next collected issue"
		entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		entry.disabled = next_issue < 0 or next_issue >= game.city.DRAFT_EDITIONS.size()
		entry.pressed.connect(_read_archive_issue.bind(next_issue))
		navigation.add_child(entry)
	hint.text = "The Evening Draft"
	back.grab_focus()

func _open_shop_scrapbook() -> void:
	for row in destinations.get_children():
		destinations.remove_child(row)
		row.queue_free()
	var back := Button.new()
	back.text = "Back to Destinations"
	back.pressed.connect(open)
	destinations.add_child(back)
	var shops: Array = game.read_shop_notices.keys()
	shops.sort()
	for shop: String in shops:
		var entry := Button.new()
		entry.text = shop.capitalize()
		entry.alignment = HORIZONTAL_ALIGNMENT_LEFT
		entry.pressed.connect(_read_scrapbook_notice.bind(shop))
		destinations.add_child(entry)
	hint.text = "Window Shopper scrapbook · %d/%d businesses" % [shops.size(), game.city.shop_notice_locations.size()]
	scroll.scroll_vertical = 0
	back.grab_focus()

func _read_scrapbook_notice(shop: String) -> void:
	var locations: Array[Vector3] = []
	locations.assign(game.city.shop_notice_locations[shop])
	var at := _nearest_point(locations)
	var full_notice: String = game.city.shop_notices[at]
	var back := _show_archive_page("Back to the scrapbook", _open_shop_scrapbook, [
		"WINDOW SHOPPER", shop, full_notice.get_slice("\n", 1),
	])
	_add(SHOP_REVISIT_PREFIX + shop.capitalize(), at)
	hint.text = "Window Shopper scrapbook"
	back.grab_focus()

func _open_field_guide() -> void:
	for row in destinations.get_children():
		destinations.remove_child(row)
		row.queue_free()
	var back := Button.new()
	back.text = "Back to Destinations"
	back.pressed.connect(open)
	destinations.add_child(back)
	for at: Vector3 in game.city.garden_plant_labels:
		if game.field_guide.has(at):
			var plant: String = game.city.garden_plant_labels[at]
			var page := Button.new()
			page.text = plant.get_slice("\n", 0).capitalize()
			page.alignment = HORIZONTAL_ALIGNMENT_LEFT
			page.pressed.connect(_read_plant_entry.bind(at))
			destinations.add_child(page)
	hint.text = FIELD_GUIDE
	scroll.scroll_vertical = 0
	back.grab_focus()

func _read_plant_entry(at: Vector3) -> void:
	var plant: String = game.city.garden_plant_labels[at]
	var species := plant.get_slice("\n", 0).capitalize()
	var notes := plant.get_slice("\n", 1)
	if at == game.city.poppy_spot and game.seed_errand_stage == 2:
		notes += "\n\n" + game.PLANTING_RECEIPT
	var back := _show_archive_page("Back to collected plants", _open_field_guide, [
		game.city.district_name(at), species, notes,
	])
	var swatch := ColorRect.new()
	swatch.name = "BloomSwatch"
	swatch.color = game.city.garden_plant_colors[at]
	swatch.custom_minimum_size = Vector2(54, 8)
	swatch.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paper: PanelContainer = destinations.get_child(1)
	var column: VBoxContainer = paper.get_child(0)
	column.add_child(swatch)
	column.move_child(swatch, 2)
	_add(PLANT_REVISIT_PREFIX + species, at)
	back.grab_focus()

func _open_review_archive() -> void:
	for row in destinations.get_children():
		destinations.remove_child(row)
		row.queue_free()
	var back := Button.new()
	back.text = "Back to Destinations"
	back.pressed.connect(open)
	destinations.add_child(back)
	for district: String in REVIEW_DISTRICTS:
		var heading: Label
		for point: Vector3 in game.REVIEW_SPOTS:
			if not game.reviewed.has(point) or game.city.district_name(point) != district:
				continue
			if heading == null:
				heading = Label.new()
				heading.text = district
				heading.add_theme_color_override("font_color", Color("b8d8ca"))
				destinations.add_child(heading)
			var entry := Button.new()
			var review: String = game.REVIEW_SPOTS[point]
			entry.text = review.get_slice(" — ", 0)
			entry.alignment = HORIZONTAL_ALIGNMENT_LEFT
			entry.pressed.connect(_read_collected_review.bind(point))
			destinations.add_child(entry)
	hint.text = "Local Reviews archive"
	scroll.scroll_vertical = 0
	back.grab_focus()

func _read_collected_review(point: Vector3) -> void:
	var review: String = game.REVIEW_SPOTS[point]
	var venue := review.get_slice(" — ", 0)
	var back := _show_archive_page("Back to collected reviews", _open_review_archive, [
		game.city.district_name(point), venue, review.substr(review.find(" — ") + 3),
	])
	_add("Revisit " + venue, point, game.city.intersection_name(point))
	hint.text = "Local Reviews"
	back.grab_focus()

func _show_archive_page(back_text: String, go_back: Callable, lines: Array[String]) -> Button:
	for row in destinations.get_children():
		destinations.remove_child(row)
		row.queue_free()
	var back := Button.new()
	back.text = back_text
	back.pressed.connect(go_back)
	destinations.add_child(back)
	var paper := PanelContainer.new()
	var paper_style := StyleBoxFlat.new()
	paper_style.bg_color = Color("eee0be")
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		paper_style.set_content_margin(side, 18.0)
	paper.add_theme_stylebox_override("panel", paper_style)
	destinations.add_child(paper)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	paper.add_child(column)
	for index in lines.size():
		var line := Label.new()
		line.text = lines[index]
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_theme_color_override("font_color", Color("733b36") if index == 0 else Color("2e2924"))
		line.add_theme_font_size_override("font_size", [14, 26, 19][index])
		column.add_child(line)
	scroll.scroll_vertical = 0
	return back

func _add_discovery(words: String, remaining: Array[Vector3], total: int) -> void:
	if remaining.is_empty():
		_add(words, Vector3.INF, "Complete", false)
		return
	_add(words, _nearest_point(remaining), "%d/%d" % [total - remaining.size(), total])

func _add(words: String, at: Vector3, status := "", waypoint_available := true) -> void:
	var entry := Button.new()
	entry.text = words if status.is_empty() else "%s   ·   %s" % [words, status]
	entry.alignment = HORIZONTAL_ALIGNMENT_LEFT
	entry.custom_minimum_size.y = 33
	entry.disabled = not waypoint_available
	entry.pressed.connect(_pick.bind(words, at))
	destinations.add_child(entry)

func _select_delivery(route_id: int) -> void:
	game.replay_delivery = route_id
	hide()
	if route_id >= 0:
		_set_pin(NEAREST_PALACE, _nearest_restaurant())
		var route: Dictionary = game.ROUTES[route_id]
		game.message("%s · %d STOPS · %ds\nRefill from a car at the marked Slider Palace to start." % [route.name, route.points.size(), int(route.time)], 4.5)
	else:
		if destination_name == NEAREST_PALACE:
			_set_pin("", Vector3.INF)
		game.message("DELIVERY SELECTION CLEARED", 2.0)

func follow_delivery_replay() -> void:
	_set_pin(ACTIVE_MISSION, game.active_mission_target())

func _abandon_delivery() -> void:
	game.abandon_delivery_replay()
	has_pin()
	hide()

func _abandon_inspection() -> void:
	game.abandon_inspection()
	if destination_name == ACTIVE_MISSION:
		_set_pin("", Vector3.INF)
	hide()

const WAYPOINT_QUIPS := [
	"The map promises absolutely nothing about parking.",
	"Estimated arrival depends on which way the wind is going.",
	"Local shortcuts may require a written apology.",
	"The city recommends rolling up your expectations.",
	"If you pass the same pothole twice, it knows your name."
]
var waypoint_quip := 0

func _pick(words: String, at: Vector3) -> void:
	_set_pin(words, at)
	hide()
	if has_pin():
		game.message("WAYPOINT SET · %s\n%s" % [game.city.intersection_name(destination), WAYPOINT_QUIPS[waypoint_quip]], 2.8)
		waypoint_quip = (waypoint_quip + 1) % WAYPOINT_QUIPS.size()
	else:
		game.message("Waypoint cleared.", 2.4)

func _set_pin(words: String, at: Vector3) -> void:
	route.clear()
	route_origin = Vector3.INF
	destination = at
	destination_name = words
	# Both mission entries use a friendly label. Resolve their road
	# approach with the actual directory name, just like a shop pin.
	var shop:="SLIDER PALACE" if words in [NEAREST_PALACE,AIR_INSPECTION] else words
	shop_curb = game.city.directory.curb(game.city,shop,at)
	game._update_ordinance_reading_ring()

func pin_market_delivery() -> void:
	_set_pin(game.city.breeze_market.DELIVERY_NAME, game.city.breeze_market.DELIVERY_DESK)

func sync_market_delivery() -> void:
	if destination_name == game.city.breeze_market.DELIVERY_NAME and game.city.breeze_market.delivery_state != 1:
		_set_pin("", Vector3.INF)

func sync_market() -> void:
	if destination_name == "Breeze Market":
		var market: Node3D = game.city.breeze_market
		if market.completed:
			_set_pin("", Vector3.INF)
		else:
			_set_pin("Breeze Market", market.order_target())

func sync_museum_loan() -> void:
	if destination_name == MUSEUM_LOANS:
		if game.city.museum.loan_complete:
			_set_pin("", Vector3.INF)
		else:
			_set_pin(MUSEUM_LOANS, game.city.museum.loan_target())

func _unread_reviews(district := "") -> Array[Vector3]:
	var points: Array[Vector3] = []
	for point: Vector3 in game.REVIEW_SPOTS:
		if not game.reviewed.has(point) and (district.is_empty() or game.city.district_name(point) == district):
			points.append(point)
	return points

func sync_reviews() -> void:
	if destination_name == LOCAL_REVIEWS:
		_sync_collection(LOCAL_REVIEWS, _unread_reviews())
	elif destination_name.begins_with(LOCAL_REVIEWS + " · "):
		var district := destination_name.trim_prefix(LOCAL_REVIEWS + " · ")
		_sync_collection(destination_name, _unread_reviews(district))

func _unread_editions() -> Array[Vector3]:
	var points: Array[Vector3] = []
	for point: Vector3 in game.city.draft_reading_spots:
		if not game.draft_editions.has(game.city.draft_reading_spots[point]):
			points.append(point)
	return points

func sync_draft() -> void:
	if destination_name == EVENING_DRAFT:
		_sync_collection(EVENING_DRAFT, _unread_editions())

func sync_transit_notices() -> void:
	if destination_name == TRANSIT_NOTICES:
		_sync_collection(TRANSIT_NOTICES, game.city.transit.unread_notices())

func _unfiled_notices() -> Array[Vector3]:
	var remaining: Array[Vector3] = []
	var notices: Node3D = game.city.park_notices
	for i in notices.points.size():
		if not notices.filed.has(i):
			remaining.append(notices.points[i] + Vector3.BACK * 0.9)
	return remaining

func sync_notices() -> void:
	if destination_name == COUNCIL_MINUTES:
		_sync_collection(COUNCIL_MINUTES, _unfiled_notices())

func _uncollected_tokens() -> Array[Vector3]:
	var points: Array[Vector3] = []
	for token: Node3D in game.tokens:
		if token.visible:
			points.append(token.position)
	return points

func sync_tokens() -> void:
	if destination_name == CITY_TOKENS:
		_sync_collection(CITY_TOKENS, _uncollected_tokens())

func _unread_plant_labels() -> Array[Vector3]:
	var points: Array[Vector3] = []
	for point: Vector3 in game.city.garden_plant_labels:
		if not game.field_guide.has(point):
			points.append(point)
	return points

func sync_field_guide() -> void:
	if destination_name == FIELD_GUIDE:
		_sync_collection(FIELD_GUIDE, _unread_plant_labels())

func _unread_fountain_ordinances() -> Array[Vector3]:
	var points: Array[Vector3] = []
	for point: Vector3 in game.city.fountain_notices:
		if not game.read_fountain_ordinances.has(point):
			points.append(point)
	return points

func sync_fountain_ordinances() -> void:
	if destination_name == FOUNTAIN_ORDINANCES:
		_sync_collection(FOUNTAIN_ORDINANCES, _unread_fountain_ordinances())

func _sync_collection(label: String, remaining: Array[Vector3]) -> void:
	if remaining.is_empty():
		_set_pin("", Vector3.INF)
	elif not remaining.has(destination):
		_set_pin(label, _nearest_point(remaining))

func sync_drive_throughs() -> void:
	if destination_name == DRIVE_THROUGHS:
		_sync_collection(DRIVE_THROUGHS, game.city.drive_through.unordered_stops())

func _unread_shop_notices() -> Array[Vector3]:
	var remaining: Array[Vector3] = []
	for shop: String in game.city.shop_notice_locations:
		if not game.read_shop_notices.has(shop):
			remaining.append_array(game.city.shop_notice_locations[shop])
	return remaining

func sync_shop_notices() -> void:
	if destination_name == SHOP_NOTICES:
		_sync_collection(SHOP_NOTICES, _unread_shop_notices())

func sync_drain_inspection() -> void:
	if destination_name == PUBLIC_WORKS:
		var drains: Array = game.city.DRAIN_INSPECTIONS
		if game.drains_inspected >= drains.size():
			_set_pin("", Vector3.INF)
		elif destination != drains[game.drains_inspected]:
			_set_pin(PUBLIC_WORKS, drains[game.drains_inspected])

func _photo_tour_waypoint() -> Vector3:
	var shot: Vector3 = game.photo_tour.shots[game.photo_tour.index]
	match game.photo_tour.TITLES[game.photo_tour.index]:
		NORTH_FORECAST_OFFICE:
			return game.FORECAST_OFFICE_READER + Vector3.LEFT * 4.0
		PUBLIC_CLOTHESLINE:
			return game.CLOTHESLINE_READER + Vector3.LEFT * 4.0
		game.photo_tour.SKYLINE_TITLE:
			return game.city.SKYLINE_PHOTO_CURB
		game.photo_tour.MEMORIAL_TITLE:
			return game.city.QUIET_PARK_PHOTO_SPOT
	return shot

func _quiet_park_stop() -> Vector3:
	if game.current_car != null:
		return game.city.QUIET_PARK_CURB
	return game.city.QUIET_PARK_READER if game.quiet_test_passed else game.city.QUIET_PARK_TRIAL

func sync_quiet_park() -> void:
	if destination_name == game.city.QUIET_PARK_NAME:
		var stop := _quiet_park_stop()
		if stop != destination:
			_set_pin(game.city.QUIET_PARK_NAME, stop)

func has_pin() -> bool:
	sync_drain_inspection()
	sync_quiet_park()
	if destination_name == LOST_PROPERTY:
		var target: Vector3 = game.city.lost_found.waypoint()
		if destination != target:
			_set_pin(LOST_PROPERTY, target)
	if destination_name == "Photo Tour":
		var tour: Node = game.photo_tour
		if tour.index >= tour.shots.size():
			_set_pin("", Vector3.INF)
		elif destination != _photo_tour_waypoint():
			_set_pin("Photo Tour", _photo_tour_waypoint())
	if destination_name == FAN_SERVICE:
		var freight: Node3D = game.city.freight_yard
		if freight.fan_service == 3:
			_set_pin("", Vector3.INF)
		elif destination != freight.fan_service_target():
			_set_pin(FAN_SERVICE, freight.fan_service_target())
	if destination_name == FREIGHT_AUDIT:
		var yard: Node3D = game.city.freight_yard
		if yard.silence_audit == 2:
			_set_pin("", Vector3.INF)
		elif destination != yard.audit_target():
			_set_pin(FREIGHT_AUDIT, yard.audit_target())
	if destination_name == AIR_MILES:
		var fare_target: Vector3 = game.air_miles.destination()
		if destination != fare_target:
			_set_pin(AIR_MILES, fare_target)
	if destination_name == TRANSIT_COURIER:
		var stop: Vector3 = game.city.transit.STOPS[0] + game.city.transit.STOP_OFFSET if game.city.transit.returning else game.city.transit.target()
		if destination != stop:
			_set_pin(TRANSIT_COURIER, stop)
	if destination_name == TRANSIT_RETURN:
		var stop: Vector3 = game.city.transit.target() if game.city.transit.returning else game.city.transit.return_pickup()
		if destination != stop:
			_set_pin(TRANSIT_RETURN, stop)
	if destination_name == ACTIVE_MISSION:
		var target:=mission_stop()
		if not target.is_finite():_set_pin("",Vector3.INF)
		elif destination!=target and (game.wedding.active or destination.distance_squared_to(target)>=1.):_set_pin(ACTIVE_MISSION,target)
	return destination.is_finite()

func finish_lost_property() -> void:
	if destination_name == LOST_PROPERTY:
		_set_pin("", Vector3.INF)

# Road coordinates are (X, Z). A car faces -Z at zero yaw, so rotating
# the map by its yaw brings the road ahead to the top of the display.
func map_yaw() -> float:
	return game.current_car.rotation.y if game.current_car else 0.0

func bearing(step: Vector2) -> float:
	return Vector2.UP.angle_to(step.rotated(map_yaw()))

func direction_arrow(offset: Vector3) -> String:
	const ARROWS := ["↑", "↗", "→", "↘", "↓", "↙", "←", "↖"]
	var angle := bearing(Vector2(offset.x,offset.z))
	return ARROWS[posmod(roundi(angle / (PI / 4.0)), 8)]

func guidance(at: Vector3) -> String:
	var target := _route_target()
	var offset := target - at
	var direct_distance := Vector2(offset.x, offset.z).length()
	if direct_distance < 2.0 and _clear_segment(at, target, _route_clearance()):
		route.clear()
		route_origin = Vector3.INF
		if shop_curb.is_finite():
			if game.current_car:return "◆ PARK HERE  •  "+destination_name
			if destination_name==game.city.directory.OVEN:return "◆ THE DUTCH OVEN  •  RESTAURANT"
			if game.city.shop_notices.has(destination) and direct_distance<=.7:
				return "◆ READ SHOP NOTICE  "+("L1" if game.using_pad else "[G]")
			return "◆ "+destination_name+"  •  "+Units.distance(direct_distance)
		if destination_name == "Photo Tour":
			return "◆ FRAME THE LANDMARK IN PHOTO MODE [P]"
		if destination_name == LOST_PROPERTY:
			if game.current_car != null:
				return "◆ EXIT CAR · LOST PROPERTY IS ON FOOT"
			var lost_property: Node3D = game.city.lost_found
			if not lost_property.at_desk_stage() or direct_distance <= 0.8:
				return "◆ " + lost_property.route_status().to_upper() + " [G]"
		if target != destination and destination == game.city.NORTH_POST_NOTICE:
			return "◆ EXIT CAR · PICK UP ON FOOT"
		if target != destination and destination_name == ACTIVE_MISSION and game.mission == 7:
			return "◆ EXIT CAR · SURVEY ON FOOT"
		if target != destination and destination_name == FOUNTAIN_ORDINANCES:
			return "◆ EXIT CAR · READ PLAQUE ON FOOT"
		if destination_name == REFUND_OFFICE:
			if target != destination:
				return "◆ EXIT CAR · READ POLICY ON FOOT"
			if direct_distance <= 0.6 and game._street_visible(at, destination, 0.12):
				return "◆ READ REFUND POLICY [G]"
		if destination_name == PUBLIC_CLOTHESLINE:
			if target != destination:
				return "◆ EXIT CAR · READ NOTICE ON FOOT"
			if direct_distance <= 0.6 and game._street_visible(at, destination, 0.12):
				return "◆ READ CLOTHESLINE NOTICE [G]"
		if destination_name == NORTH_FORECAST_OFFICE:
			if target != destination:
				return "◆ EXIT CAR · READ OUTLOOK ON FOOT"
			if direct_distance <= 0.6 and game._street_visible(at, destination, 0.12):
				return "◆ READ PUBLIC OUTLOOK [G]"
		if destination_name == PUBLIC_WORKS or destination_name in game.city.DRAIN_FOLLOW_UP_TITLES:
			if target != destination:
				return "◆ EXIT CAR · VISIT DRAIN ON FOOT"
			if direct_distance <= 1.0:
				return "◆ INSPECT DRAIN [G]" if destination_name == PUBLIC_WORKS else "◆ READ FOLLOW-UP [G]"
		if target != destination and destination_name == WISHING_FOUNTAIN:
			return "◆ EXIT CAR · MAKE A WISH ON FOOT"
		if destination_name == EVENING_DRAFT and direct_distance <= sqrt(0.42):
			return "◆ EXIT CAR · READ ON FOOT" if game.current_car != null else "◆ READ ISSUE [G]"
		if destination_name == TRANSIT_NOTICES:
			if game.current_car != null:
				return "◆ EXIT CAR · READ ON FOOT"
			if direct_distance < sqrt(0.14):
				return "◆ READ TIMETABLE [G]"
		if _is_shop_destination():
			if game.current_car != null:
				return "◆ EXIT CAR · READ SHOP NOTICE ON FOOT"
			if direct_distance <= 0.7 and game._street_visible(at, target, 0.15):
				return "◆ READ SHOP NOTICE [G]"
		if destination_name == COMEDY_CLUB:
			if target != destination:
				return "◆ EXIT CAR · OPEN MIC ON FOOT"
			if game.current_car == null:
				return "◆ " + game.city.comedy_club.marker.text
		if destination_name == SPARE_BREEZE:
			if target != destination:
				return "◆ EXIT CAR · DELIVER BREEZE ON FOOT"
			if direct_distance < 0.75:
				return "◆ DELIVER BREEZE [G]"
		if target != destination and destination_name == game.SEED_ERRAND:
			return ["◆ EXIT CAR · COLLECT SEEDS ON FOOT", "◆ EXIT CAR · DELIVER SEEDS ON FOOT", "◆ EXIT CAR · READ PLANTING RECEIPT"][game.seed_errand_stage]
		if current_seed_stop(at):
			return ["◆ COLLECT SEEDS [G]", "◆ DELIVER SEEDS [G]", "◆ READ PLANTING RECEIPT [G]"][game.seed_errand_stage]
		if target != destination and (destination_name == FIELD_GUIDE or destination_name.begins_with(PLANT_REVISIT_PREFIX)):
			return "◆ EXIT CAR · READ PLANT LABEL ON FOOT"
		if target != destination and destination_name == game.WIND_APPEAL:
			return ["◆ EXIT CAR · READ NOTICE ON FOOT", "◆ EXIT CAR · COLLECT COPY ON FOOT", "◆ EXIT CAR · FILE APPEAL ON FOOT", "◆ EXIT CAR · READ REPORT ON FOOT"][game.wind_appeal_stage]
		if target != destination and (destination_name == AIR_REPORT or destination_name.begins_with(SURVEY_REPORT_PREFIX)):
			return "◆ EXIT CAR · READ REPORT ON FOOT"
		if destination_name == ACTIVE_MISSION and game.mission == 10 and game.delivery_time > 0.0:
			if game.replay_cargo != null and game.replay_cargo.get_parent() != game.current_car:
				return "◆ RETURN TO CARGO CAR"
			return "◆ " + game._delivery_stop_text(game.replay_delivery).replace("\n", " · ")
		return "◆ EXIT CAR · DROP-OFF ON FOOT" if target != destination else "◆ ARRIVED  "+Units.distance(direct_distance)
	refresh_route(at)
	if route.size() < 2:
		return "◆ ROUTE BLOCKED"
	var next := route[1]
	var distance := Vector2(at.x, at.z).distance_to(next)
	for i in range(2, route.size()):
		distance += route[i - 1].distance_to(route[i])
	offset = Vector3(next.x - at.x, 0, next.y - at.z)
	var arrow := direction_arrow(offset)
	if route_is_partial():
		return "◆ %s  %s · PARTIAL ROUTE" % [arrow, Units.distance(distance)]
	return "◆ %s  %s" % [arrow, Units.distance(distance)]

func current_seed_stop(at: Vector3) -> bool:
	return game.current_car == null and destination_name == game.SEED_ERRAND and at.distance_squared_to(destination) < 0.49

func route_is_partial() -> bool:
	var target := _route_target()
	return route.size() > 1 and not route[-1].is_equal_approx(Vector2(target.x, target.z))

func _is_shop_destination() -> bool:
	return destination_name == SHOP_NOTICES or destination_name.begins_with(SHOP_REVISIT_PREFIX)

func _route_target() -> Vector3:
	if game.current_car and shop_curb.is_finite():return shop_curb
	if game.current_car != null and destination_name == TRANSIT_NOTICES:
		return Vector3(snappedf(destination.x, game.city.BLOCK), 0, destination.z)
	if game.current_car != null and _is_shop_destination():
		return destination + Vector3.BACK * 3.75
	if game.current_car != null and destination_name == REFUND_OFFICE:
		return game.REFUND_POLICY_SPOT + Vector3.LEFT * 3.45
	if game.current_car != null and destination_name == PUBLIC_CLOTHESLINE:
		return game.CLOTHESLINE_READER + Vector3.LEFT * 4.0
	if game.current_car != null and destination_name == NORTH_FORECAST_OFFICE:
		return game.FORECAST_OFFICE_READER + Vector3.LEFT * 4.0
	if game.current_car != null and (destination_name == PUBLIC_WORKS or destination_name in game.city.DRAIN_FOLLOW_UP_TITLES):
		return destination + Vector3.LEFT * 1.75
	if game.current_car != null and destination_name == COMEDY_CLUB:
		return game.city.comedy_club.CURB
	if game.current_car != null and destination_name == LOST_PROPERTY and game.city.lost_found.at_desk_stage():
		return game.city.lost_found.DESK
	if game.current_car != null and destination_name == game.SEED_ERRAND:
		return game.city.garden_plant_curbs.get(destination, game.city.wishing_curb)
	if game.current_car != null and (destination_name == FIELD_GUIDE or destination_name.begins_with(PLANT_REVISIT_PREFIX)):
		return game.city.garden_plant_curbs.get(destination, destination)
	if game.current_car != null and destination_name in [WISHING_FOUNTAIN, SPARE_BREEZE]:
		return game.city.wishing_curb
	if game.current_car != null and destination_name == FOUNTAIN_ORDINANCES:
		return game.city.fountain_notice_curbs.get(destination, destination)
	if game.current_car != null and destination_name == game.WIND_APPEAL:
		return game.WIND_APPEAL_CURB if destination == game.WIND_APPEAL_SPOT else game.AIR_REPORT_CURB
	if game.current_car != null and (destination_name.begins_with(SURVEY_REPORT_PREFIX) or (destination_name == ACTIVE_MISSION and game.mission == 7)):
		var stop: int = game.SURVEY_POINTS.find(destination)
		if stop >= 0:
			return game.SURVEY_CURBS[stop]
	if game.current_car != null and destination_name == AIR_REPORT:
		return game.AIR_REPORT_CURB
	if game.current_car != null and destination_name == game.POSTCARD_DELIVERY:
		if destination == game.city.NORTH_POST_NOTICE:
			return game.city.NORTH_POST_CURB
		if destination == game.POSTCARD_DROP:
			return game.POSTCARD_CURB
	var market: Node3D = game.city.breeze_market
	if game.current_car != null and destination_name == market.DELIVERY_NAME and destination == market.DELIVERY_DESK:
		return market.DELIVERY_CURB
	return destination

var route_clearance := 0.42

func _route_clearance() -> float:
	if game.current_car == null:
		return 0.42
	return game.city.vehicle_half_width(game.current_car)

# Route edges are static street geometry. Cache the part ahead of the
# vehicle and reconnect only the short approach when a driver changes
# lanes. Splitting long straights bounds work even across the whole map.
func _connect_route(here:Vector2,at:Vector3,clearance:float)->bool:
	if route.size()<2 or not route[-1].is_equal_approx(route_goal):return false
	var first:=1
	while first<route.size()-1:
		var toward:=route[first]-route[first-1]
		var from_corner:=here-route[first]
		if from_corner.length_squared()>16. and from_corner.dot(toward)<0.:break
		var beyond:=route[first+1]
		if beyond.distance_squared_to(here)>39.*39. or not _clear_segment(at,Vector3(beyond.x,0,beyond.y),clearance):break
		first+=1
	var next:=route[first]
	if first==1 and (here.distance_squared_to(next)>42.*42. or not _clear_segment(at,Vector3(next.x,0,next.y),clearance)):
		return false
	if first>1:route=route.slice(first-1)
	route[0]=here
	route_origin=at
	return true

# A bench or planter can cut across the last metre to a door even
# when both ends are clear. Prefer a nearby node on the same side
# of the obstacle. Keep the existing partial route if none can see it.
func _approach_cell(target:Vector3,grid:AStarGrid2D,clearance:float) -> Vector2i:
	var near:Vector2i = game._patrol_cell(target,grid)
	var aim := Vector2(target.x,target.z)
	var point := grid.get_point_position(near)
	if _clear_segment(Vector3(point.x,0,point.y),target,clearance):
		return near
	var best := near
	var gap := INF
	for x in range(-2,3):
		for z in range(-2,3):
			var cell := near+Vector2i(x,z)
			if cell==near or not grid.region.has_point(cell) or grid.is_point_solid(cell):continue
			point = grid.get_point_position(cell)
			var dist := point.distance_squared_to(aim)
			if dist<gap and _clear_segment(Vector3(point.x,0,point.y),target,clearance):
				gap = dist
				best = cell
	return best

func refresh_route(at: Vector3) -> void:
	var clearance := _route_clearance()
	var target := _route_target()
	var here:=Vector2(at.x,at.z)
	var goal:=Vector2(target.x,target.z)
	var outer:bool=game.crosses_island(at,target)
	var spacing:=2.75 if outer and clearance>.85 else .85
	if clearance==route_clearance and route_origin.is_finite() and goal==route_goal:
		var moved:=here.distance_squared_to(Vector2(route_origin.x,route_origin.z))
		if moved<spacing*spacing and (route.size()<3 or route[1].distance_squared_to(here)>spacing*spacing):
			if route.size()>1:route[0]=here
			return
		if moved<20.*20. and _connect_route(here,at,clearance):return
	route_clearance = clearance
	route_goal=goal
	route_origin = at
	plans+=1
	route=plan_path(at,target,clearance)

# Atlas previews must never replace the player's current route or pin.
func plan_path(at:Vector3,target:Vector3,clearance:float)->PackedVector2Array:
	var planned:=PackedVector2Array()
	if not at.is_finite() or not target.is_finite():return planned
	var here:=Vector2(at.x,at.z)
	var goal:=Vector2(target.x,target.z)
	var outer:bool=game.crosses_island(at,target)
	if _clear_segment(at, target, clearance):
		var pieces:=maxi(1,ceili(here.distance_to(goal)/22.))
		for i in pieces:planned.append(here.lerp(goal,float(i)/pieces))
		planned.append(goal)
		return planned
	var grid: AStarGrid2D = game.patrol_grid
	if game.current_car == null:
		grid = game.pedestrian_route_grid
	elif clearance >= game.city.WAGON_HALF_WIDTH:
		grid = game.wagon_route_grid
	if outer:
		grid=game.city.island.routes()
	var start: Vector2i = game._patrol_cell(at, grid)
	var finish := _approach_cell(target,grid,clearance)
	if grid.is_point_solid(start) or grid.is_point_solid(finish):
		return planned
	var closest := INF
	var excluded: Array[Vector2i] = []
	# A clear grid cell can still have a blocked connection to its neighbor.
	for attempt in 9:
		var path := grid.get_id_path(start, finish, true)
		if path.is_empty():
			break
		var candidate := PackedVector2Array([Vector2(at.x, at.z)])
		var blocked_cell := finish
		for cell in path:
			var point := grid.get_point_position(cell)
			var prior := candidate[-1]
			if prior.distance_squared_to(point) < 0.04:
				continue
			if not _clear_segment(Vector3(prior.x, 0, prior.y), Vector3(point.x, 0, point.y), clearance):
				if cell == start:
					continue
				blocked_cell = cell
				break
			candidate.append(point)
		var final := candidate[-1]
		if _clear_segment(Vector3(final.x, 0, final.y), target, clearance):
			if not final.is_equal_approx(goal):
				candidate.append(goal)
			planned = candidate
			break
		var gap := final.distance_squared_to(goal)
		if gap < closest:
			closest = gap
			planned = candidate
		if blocked_cell == finish:
			break
		grid.set_point_solid(blocked_cell)
		excluded.append(blocked_cell)
	for cell in excluded:
		grid.set_point_solid(cell, false)
	return _straighten_route(planned, clearance)

func _straighten_route(points: PackedVector2Array, clearance: float) -> PackedVector2Array:
	if points.size() <= 2:
		return points
	var simplified := PackedVector2Array([points[0]])
	var index := 0
	while index < points.size() - 1:
		var from := Vector3(points[index].x, 0, points[index].y)
		var next := index + 1
		# Limit the look-ahead so replanning a long route stays responsive.
		for candidate in range(mini(index + 8, points.size() - 1), next, -1):
			var to := Vector3(points[candidate].x, 0, points[candidate].y)
			if _clear_segment(from, to, clearance):
				next = candidate
				break
		simplified.append(points[next])
		index = next
	return simplified

func _clear_segment(from: Vector3, to: Vector3, clearance: float) -> bool:
	var outer:=maxf(absf(from.x),absf(from.z))>125.0 and maxf(absf(to.x),absf(to.z))>125.0
	var steps := maxi(1, ceili(Vector2(from.x-to.x,from.z-to.z).length() / (0.79 if outer and clearance>0.9 else 0.18)))
	var previous := from
	for i in range(1, steps + 1):
		var point := from.lerp(to, float(i) / steps)
		if not game.city._movement_clear(previous, point, clearance):
			return false
		previous = point
	return true







