extends Control

# One nearby side activity may offer a hint. World signs and mission
# objectives are left alone. Keeping the existing Label3Ds as state lets
# the minigames change availability without touching interaction logic.
const Press := preload("res://scripts/press.gd")
# Only the locator uses these distances. Each action keeps its own radius.
const FOOT_RANGE := 10.5
const CAR_RANGE := 18.0
var game: Node3D
var city: Node3D
var origin := Vector3.ZERO
var candidate := Vector3.INF
var nearest := INF
var ready_to_act := false
var heading := ""
var instruction := ""
var key := ""
var clock := 0.0
var ink := StyleBoxFlat.new()
var cap := StyleBoxFlat.new()
var display_at := Vector2.INF
var approach := 0.0
var suppressed := false

func setup(owner_game: Node3D) -> void:
	game = owner_game
	city = game.city
	name = "InteractionMarkers"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.game_interface.gameplay.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ink.bg_color = Color("161629e8")
	ink.set_corner_radius_all(10)
	cap.bg_color = Press.MANGO
	cap.set_corner_radius_all(5)
	# A parked car's camera may be closer to a destination than the
	# player. Suppress the old billboard independently of camera distance.
	for sign: Label3D in game.review_signs.values():
		sign.layers = 0
		sign.get_node("ReviewBadge").layers = 0
	for sign: Label3D in [city.parking_exam.sign,city.public_art.sign,city.comedy_club.marker]:
		sign.layers = 0
	city.freight_yard.inspection.layers = 0
	for sign: Label3D in city.freight_yard.scan_labels:
		sign.layers = 0
	for sign: Label3D in city.park_notices.notices:
		sign.layers = 0
	for token: Node3D in game.tokens:
		_hide_billboards(token)
	_hide_billboards(city.repair_bay)
	for booth: Node in city.find_children("DriveThroughBooth","Node3D",true,false):
		_hide_billboards(booth)
	for sign in city.breeze_market.get_children():
		if sign is Label3D and sign.billboard and sign != city.breeze_market.order_board:
			sign.layers = 0
	_active_markers()

func _hide_billboards(place: Node) -> void:
	for child in place.get_children():
		if child is Label3D and child.billboard:
			child.layers = 0

# During a timed run keep the original live destination, timer and gate
# guidance. As soon as the activity ends its permanent invitation disappears.
func _live(sign: Label3D, active: bool) -> void:
	var layer := 1 if active and not suppressed else 0
	if sign.layers != layer:
		sign.layers = layer

func _active_markers() -> void:
	_live(city.transit.marker,city.transit.stage>0)
	_live(city.transit.return_marker,false)
	_live(city.slalom.label,city.slalom.remaining>0.0)
	_live(game.air_miles.marker,game.air_miles.fare_car!=null)
	_live(game.fragile_air.marker,game.fragile_air.delivery_car!=null)
	_live(city.lost_found.sign,city.lost_found.step>=0)
	_live(city.museum.placard,city.museum.exhibit_index>=0)
	_live(city.breeze_market.order_board,city.breeze_market.active)

func _process(delta: float) -> void:
	clock -= delta
	var car: Node3D = game.current_car
	origin = car.position if car else game.player.position
	var camera: Camera3D = game.camera
	var ui: Control = game.game_interface
	var quiet: bool = not is_visible_in_tree() or not game.running or game.paused or game.dash.active or game.wedding.active or game.tax.active or game.showing_help or game.photo_mode.active or game.destination_map.visible or ui.choice_overlay.visible
	quiet = quiet or (is_instance_valid(ui.local_call) and ui.local_call.visible)
	quiet = quiet or camera.global_position.distance_squared_to(origin+Vector3.UP*1.38)<5.76
	if suppressed != quiet:
		suppressed = quiet
		_active_markers()
	if quiet:
		if candidate.is_finite():
			candidate = Vector3.INF
			queue_redraw()
		clock = 0.0
		return
	if clock <= 0.0:
		clock = 0.075
		_active_markers()
		_find_nearest(car)
		queue_redraw()
	if not candidate.is_finite() or ready_to_act:
		return
	# Project a small ground-level locator only for the nearest invitation.
	# Hide it near the center of the player silhouette.
	var point := candidate + Vector3.UP*0.48
	var next := Vector2.INF
	var opacity := 0.0
	if not camera.is_position_behind(point):
		var canvas := get_global_transform_with_canvas().affine_inverse()
		next = canvas*camera.unproject_position(point)
		var actor := canvas*camera.unproject_position(origin+Vector3.UP*0.85)
		# Recompute opacity at display rate, independently of the slower
		# proximity scan. Blend into the silhouette instead of blinking.
		var limit := CAR_RANGE if car else FOOT_RANGE
		var gap := maxf(absf(actor.x-next.x)/(100.0 if car else 32.0),absf(actor.y-next.y)/84.0)
		opacity = (1.0-smoothstep(limit*0.50,limit,origin.distance_to(candidate))) * smoothstep(1.0,1.24,gap)
	if next != display_at or absf(approach-opacity)>0.005:
		display_at = next
		approach = opacity
		queue_redraw()

func _offer(at: Vector3, radius_sq: float, title: String, detail := "", show_button := true, check_path := false) -> void:
	var d := origin.distance_squared_to(at)
	var inside := d<=radius_sq
	var limit := CAR_RANGE if game.current_car else FOOT_RANGE
	if d>limit*limit or (ready_to_act and not inside) or (inside==ready_to_act and d>=nearest):
		return
	if check_path and not game._street_visible(origin,at,0.32):
		return
	candidate = at
	nearest = d
	ready_to_act = inside
	heading = title
	instruction = detail if inside else ""
	key = ("L1" if game.using_pad else "G") if inside and show_button else ""

func _find_nearest(car: Node3D) -> void:
	candidate = Vector3.INF
	nearest = INF
	ready_to_act = false
	if car:
		_drive_hints(car)
	else:
		_walk_hints()
	# Reviews use the same proximity and line-of-sight query as G / L1.
	# This also avoids presenting a review instead of the mission beside it.
	if ready_to_act:
		return
	var available: Vector3 = game._nearby_review()
	for point: Vector3 in game.review_signs:
		if point!=available and (car or point.distance_squared_to(origin)>FOOT_RANGE*FOOT_RANGE):
			continue
		if not game.review_signs[point].is_visible_in_tree():
			continue
		var review := "Read again" if game.reviewed.has(point) else "Read review"
		if point==available or (not car and point.distance_squared_to(origin)>16.0):
			var venue: String = game.REVIEW_SPOTS[point].get_slice(" — ",0).capitalize()
			_offer(point,16.0,venue,review,true,point!=available)

func _walk_hints() -> void:
	var courier: Node3D = city.transit
	if courier.stage==0:
		_offer(courier.target(),5.76,"Late Again Courier","Start route",true,true)
		if courier.return_marker.visible:
			_offer(courier.return_pickup(),5.76,"Return to Sender","Start route",true,true)
	if city.lost_found.step<0:
		_offer(city.lost_found.DESK,6.25,"Lost and Found","Ask at the desk",true,true)
		_offer(city.lost_found.COUNTER,0.64,"Lost and Found","Ask at the desk",true,true)
	if city.museum.exhibit_index<0:
		_offer(city.museum.DESK,9.0,"Museum tour","Start tour")
	if city.comedy_club.marker.visible:
		var mic: String = city.comedy_club.marker.text
		var action := mic.get_slice("[",0).strip_edges().to_lower()
		var verb := "Perform" if action=="open mic" else action.left(1).to_upper()+action.substr(1)
		_offer(city.comedy_club.MIC,5.76,"Open mic",verb,mic.contains("[G]"),true)
	_offer(city.breeze_market.ENTRY,4.0,"Breeze Market","Check order")
	var view := "View %d of %d" % [city.public_art.index+1,city.public_art.VIEWS.size()]
	_offer(city.public_art.VIEWS[city.public_art.index],4.0,"Municipal Breeze",view,true,true)
	var yard: Node3D = city.freight_yard
	if origin.distance_squared_to(yard.ROAD)<120.0:
		for i in yard.scan_labels.size():
			if yard.scan_labels[i].visible:
				var file := "Stand "+String.chr(65+i)
				_offer(yard.SCANS[i],2.25,"Freight audit",file,true,true)
		if yard.inspection.text.contains("[G]") and (yard.finished or yard.scanned.size()==yard.SCANS.size()):
			var job: String = yard.inspection.text.get_slice(" [G]",0).capitalize()
			_offer(yard.ROAD,1.0,"Freight yard",job)
	for at: Vector3 in city.park_notices.points:
		if origin.distance_squared_to(at) <= FOOT_RANGE*FOOT_RANGE and game._street_visible(origin,at.move_toward(origin,0.29)):
			_offer(at,6.25,"Council minutes","Read")

func _drive_hints(car: Node3D) -> void:
	var moving := absf(float(car.get_meta("speed",0.0)))>2.0
	var exam: Node3D = city.parking_exam
	if not exam.reverse_passed:
		var title := "Reverse exam" if exam.passed else "Parking exam"
		var guide: String = exam.sign.text.get_slice("\n",1)
		var aligned := guide.contains("PRESS G")
		var note := "Confirm parking" if aligned else guide.left(1)+guide.substr(1).to_lower()
		_offer(exam.BAY,12.25,title,note,aligned)
	for stop: Vector3 in city.drive_through.stops:
		_offer(stop,6.25,"Drive-through","Stop to order" if moving else "Order",not moving)
	if game.fragile_air.delivery_car==null:
		_offer(game.fragile_air.destination(),12.25,"Fragile Air","Stop to collect" if moving else "Pick up crate",not moving)
	if game.air_miles.fare_car==null:
		var stop := absf(float(car.get_meta("speed",0.0)))>float(game.air_miles.MAX_HANDOFF_SPEED)
		_offer(game.air_miles.PICKUP,game.air_miles.BAY_RADIUS_SQUARED,"Air Miles","Stop in the bay" if stop else "Pick up fare",not stop)
	if city.slalom.remaining<=0.0:
		_offer(city.slalom.CHECKPOINTS[0],11.0,"Exhausted Auto","Stop at the line" if moving else "Start slalom",not moving)
	var service := "Repair" if game.using_pad or car.has_meta("wagon") else "Repair    ·    L  Paint"
	_offer(city.repair_bay.BAY,10.0,"Dent and Denial","Stop for service" if moving else service,not moving)

func _draw() -> void:
	if not candidate.is_finite():
		return
	if not ready_to_act:
		if approach <= 0.0 or not Rect2(Vector2(15,100),size-Vector2(30,180)).has_point(display_at):
			return
		var diamond := PackedVector2Array()
		for v in [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]:
			diamond.append(display_at+v*6.0)
		draw_polyline(diamond,Color(Press.INK,0.64*approach),3.4,true)
		draw_polyline(diamond,Color(Press.MANGO,0.87*approach),1.5,true)
		return
	var face: Font = Press.typeface(false)
	var caption := heading+"   ·   "+instruction if instruction else heading
	var w := ceilf(face.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x)
	var gap := 38.0 if key else 0.0
	# The key guide and news ticker occupy the last 64 UI pixels.
	var card := Rect2(0,624.0 if game.wedding.active else 608.0,w+gap+30,35)
	card.position.x = floorf((size.x-card.size.x)*0.5)
	draw_style_box(ink,card)
	if key:
		draw_style_box(cap,Rect2(card.position+Vector2(7,6),Vector2(30,23)))
		draw_string(face,card.position+Vector2(7,23),key,HORIZONTAL_ALIGNMENT_CENTER,30,14,Press.INK)
	draw_string(face,card.position+Vector2(15+gap,23),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,15,Press.PAPER)
