extends Control

const EXTENT := 120.0
const CENTER := Vector2(91, 91)
const SCALE := 0.54
const MAP_INK := Color("0b1229")
const AQUA := Color("54ffe1")
const PLAYER_ARROW := Color("ffcf44")
const STREET := Color("365779")
const ROAD_EDGE := Color("6086a2")
const VIEW := Rect2(0,0,182,182)
const DISTRICT_COLORS := {
	"Downtown": Color("162d4b"),
	"Freight District": Color("302540"),
	"South Gas City": Color("123542"),
	"North Gas City": Color("232749"),
	"Central Gas City": Color("16233f")
}
var game: Node3D
var center_world := Vector2.ZERO
var zoom := SCALE
var district_tiles: Array[Rect2] = []
var district_colors: PackedColorArray = []
var blocks: Array[StyleBoxFlat] = []
var roofs := PackedFloat32Array()
var wind_arrow: Polygon2D

# Retained drawing layers. Pan the map continuously, and only rebuild the
# padded map tile when we are about to reach its edge. The player arrow,
# route and interactions move independently of streets and decorations.
const PAD:=64.
const INSET:=Vector2(PAD,PAD)
const TILE:=Rect2(0,0,182+2*PAD,182+2*PAD)
const MID:=CENTER+INSET
# Keep cached geometry in world coordinates. A single pivot turns all
# the streets, sites and guidance together without rebuilding the tile.
var chart:=Control.new()
var driving:=false
var roads:=Control.new()
var markers:=Control.new()
var dots:=Control.new()
var pointer:=Control.new()
var site_timer:=0.
var compass:=Control.new()
var cached_zoom:=0.
var cached_origin:=Vector2.INF
var cached_local:=false
var countdown:=0.
var last_player:=Vector3.INF
var last_mission:=-1
var last_pin:=Vector3.INF

func _ready()->void:
	for layer:Control in [chart,pointer,compass]:
		layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
		layer.size=VIEW.size
		add_child(layer)
	chart.pivot_offset=CENTER
	for layer:Control in [roads,dots,markers]:
		layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
		layer.size=VIEW.size if layer==markers else TILE.size
		chart.add_child(layer)
	pointer.size=Vector2(28,28)
	pointer.pivot_offset=Vector2(14,14)
	pointer.draw.connect(_draw_player)
	dots.draw.connect(_draw_sites)
	roads.draw.connect(_bake)
	markers.draw.connect(_overlay)
	compass.draw.connect(_draw_compass)

func build_wind_indicator(card: Panel, ui: Control) -> void:
	size = Vector2(182, 182)
	clip_contents = true
	mouse_filter = MOUSE_FILTER_IGNORE
	var compass: Label = ui.label(card,"WIND",Rect2(135,4,70,25),13,AQUA)
	var badge: StyleBoxFlat = ui.style(MAP_INK,Color("356276"),6,1)
	badge.content_margin_left = 6
	compass.add_theme_stylebox_override("normal", badge)
	compass.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	wind_arrow = Polygon2D.new()
	wind_arrow.position = Vector2(192, 16.5)
	wind_arrow.color = Color("f5ffff")
	wind_arrow.antialiased = true
	wind_arrow.polygon = PackedVector2Array([
		Vector2(8, 0), Vector2(-6, 5.5), Vector2(-3, 0), Vector2(-6, -5.5),
	])
	card.add_child(wind_arrow)

func _process(dt: float) -> void:
	if not is_visible_in_tree() or not is_instance_valid(game):return
	if not game.camera:return
	_track(dt)
	if is_instance_valid(wind_arrow):
		var direction := Vector2(game.wind.x, game.wind.z)
		wind_arrow.visible = not direction.is_zero_approx()
		wind_arrow.rotation = direction.angle() + chart.rotation

func _map(at: Vector3) -> Vector2:
	return CENTER + (Vector2(at.x, at.z) - center_world) * zoom

func _tile(at:Vector3)->Vector2:
	return MID+(Vector2(at.x,at.z)-cached_origin)*cached_zoom

func _track(dt:float)->void:
	var was_driving:=driving
	driving=game.current_car!=null
	chart.rotation=game.destination_map.map_yaw()
	if driving!=was_driving:compass.queue_redraw()
	var target:Node3D=game.current_car if driving else game.player
	var driver:=target.position
	var local: bool = game.wedding.active or game.campaign.gps!=""
	var pinned:bool=game.destination_map.has_pin()
	center_world = Vector2.ZERO
	zoom = SCALE
	var outer:bool=maxf(absf(driver.x),absf(driver.z))>103.0 or (pinned and game.crosses_island(driver,game.destination_map.destination))
	if driving:
		# Keep the car at the pivot even on short trips. A radial distance
		# lets a nearby pin stay in view throughout a turn.
		center_world=Vector2(driver.x,driver.z)
		zoom=1.25
		if pinned:
			var goal:Vector3=game.destination_map._route_target()
			var distance:=center_world.distance_to(Vector2(goal.x,goal.z))
			zoom=clampf(70./maxf(distance,1.),zoom,2.15)
	elif outer:
		center_world=Vector2(driver.x,driver.z)
		zoom=1.42
	elif local:
		var focus: Vector3 = game.destination_map.destination if pinned else driver
		var span := (focus - driver).abs()
		center_world = Vector2(focus.x + driver.x, focus.z + driver.z) * 0.5
		zoom = clampf(132.0 / maxf(maxf(span.x, span.z), 1.0), SCALE, 3.35)
	var racing:bool=game.campaign.race.active
	if racing:
		center_world=Vector2(driver.x,driver.z)
		zoom=.98
	if game.pursuit.active:
		center_world=Vector2(driver.x,driver.z)
		zoom=clampf(68./game.pursuit.radius,.66,1.55)
	var mode:bool=driving or local or outer or racing or game.pursuit.active
	var refresh:=cached_local!=mode or absf(cached_zoom-zoom)>zoom*.08 or center_world.distance_squared_to(cached_origin)*zoom*zoom>47.*47.
	if refresh:
		cached_origin=center_world
		cached_zoom=zoom
		cached_local=mode
		roads.queue_redraw()
	var factor:=zoom/cached_zoom
	roads.scale=Vector2.ONE*factor
	roads.position=CENTER+(cached_origin-center_world)*zoom-MID*factor
	dots.position=roads.position
	dots.scale=roads.scale
	site_timer-=dt
	if refresh or last_mission!=game.mission or site_timer<=0.:
		site_timer=.22 if game.wedding.active else .75
		dots.queue_redraw()
	pointer.position=_map(driver)-pointer.pivot_offset
	pointer.rotation=0. if driving else -target.rotation.y
	var pin:Vector3=game.destination_map.destination
	countdown-=dt
	if driving!=was_driving or refresh or countdown<=0. or last_mission!=game.mission or pin!=last_pin or last_player.distance_squared_to(driver)>.31:
		countdown=.05 if game.pursuit.active or pin.is_finite() else .18
		last_player=driver
		last_mission=game.mission
		last_pin=pin
		markers.queue_redraw()

func _overlay()->void:
	if not is_instance_valid(game):return
	_draw_navigation()

func _bake()->void:
	if not is_instance_valid(game) or cached_zoom<=0.:return
	var local:=cached_local
	roads.draw_rect(TILE,MAP_INK)
	if maxf(absf(cached_origin.x),absf(cached_origin.y))+MID.x/cached_zoom>119.0:_draw_island()
	if district_tiles.is_empty():
		_build_district_tiles()
	var width := maxf(2.2,4.4*cached_zoom)
	var pavement := maxf(1.35,2.42*cached_zoom)
	# Stroke the whole network before filling it so intersections stay open.
	for layer in 2:
		var stroke := width + (1.5 if layer == 0 else 0.0)
		var ink := ROAD_EDGE if layer == 0 else STREET
		if not local:
			ink = Color("34516c") if layer == 0 else Color("466887")
		for i in range(-5,6):
			var lane: float = float(i)*game.city.BLOCK
			var a := _tile(Vector3(lane,0,-EXTENT))
			if a.x >= -stroke and a.x <= TILE.size.x+stroke:
				roads.draw_line(a,_tile(Vector3(lane,0,EXTENT)),ink,stroke,true)
			var b := _tile(Vector3(-EXTENT,0,lane))
			if b.y >= -stroke and b.y <= TILE.size.y+stroke:
				roads.draw_line(b,_tile(Vector3(EXTENT,0,lane)),ink,stroke,true)
	for index in district_tiles.size():
		var tile := district_tiles[index]
		var pos := _tile(Vector3(tile.position.x, 0, tile.position.y))
		var lot := Rect2(pos,tile.size*cached_zoom).grow(-pavement)
		if not lot.intersects(TILE):
			continue
		if cached_zoom < 1.0:
			roads.draw_rect(lot,district_colors[index])
			continue
		roads.draw_style_box(blocks[index],lot)
		var center := lot.get_center()
		# Match the footprint and mass of the building on this block.
		if roofs[index] > 0.0:
			var roof := Rect2(center-Vector2.ONE*4.5*cached_zoom,Vector2.ONE*9.0*cached_zoom)
			var height := clampf(roofs[index]/17.0,0.0,1.0)
			var tone := district_colors[index].lerp(Color("638fb5"),0.18 + 0.15*height)
			roads.draw_rect(Rect2(roof.position+Vector2(0.7,1.4)*cached_zoom,roof.size),MAP_INK)
			roads.draw_rect(roof,tone)
			roads.draw_line(roof.position,roof.position+Vector2.RIGHT*roof.size.x,Color("76adc475"),1.2,true)
			if cached_zoom >= 1.9:
				var inset := roof.grow(-1.55*cached_zoom)
				roads.draw_rect(inset, district_colors[index].lerp(tone,0.43))
				roads.draw_rect(Rect2(inset.position,Vector2(2.4,1.5)*cached_zoom),tone)
		if cached_zoom >= 1.9:
			for offset: float in [7.0,11.5,16.0]:
				var dash := 0.93*cached_zoom
				var from := pos+Vector2.RIGHT*offset*cached_zoom
				roads.draw_line(from-Vector2.RIGHT*dash,from+Vector2.RIGHT*dash,Color("a0d4ee66"),1.1,true)
				var down := pos+Vector2.DOWN*offset*cached_zoom
				roads.draw_line(down-Vector2.DOWN*dash,down+Vector2.DOWN*dash,Color("a0d4ee66"),1.1,true)
	for plaza in game.city.PLAZAS:
		var patch := (Vector2(plaza) + Vector2(0.5, 0.5)) * 23.0
		var center := _tile(Vector3(patch.x,0,patch.y))
		var garden := Rect2(center-Vector2.ONE*7.0*cached_zoom,Vector2.ONE*14.0*cached_zoom)
		if not garden.intersects(TILE):
			continue
		roads.draw_rect(garden,Color("155056"))
		if cached_zoom >= 1.0:
			for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]:
				var lawn: Vector2 = center+corner*4.25*cached_zoom
				roads.draw_rect(Rect2(lawn-Vector2.ONE*1.8*cached_zoom,Vector2.ONE*3.6*cached_zoom),Color("26806e"))
			roads.draw_circle(center,1.96*cached_zoom,Color("37868f"),true,-1.0,true)
			roads.draw_circle(center,1.0*cached_zoom,Color("155663"),true,-1.0,true)

func _draw_island() -> void:
	var half:=ceili((MID.x+5.)/cached_zoom/46.0)+1
	var focus:=Vector2i((cached_origin/46.0).round())
	for x in range(focus.x-half,focus.x+half+1):
		for z in range(focus.y-half,focus.y+half+1):
			if absi(x)<=2 and absi(z)<=2: continue
			var mid:=Vector2(x,z)*46.0
			var center:=MID+(mid-cached_origin)*cached_zoom
			var depth:float=game.city.island.inland(mid)
			var rect:=Rect2(center-Vector2.ONE*23*cached_zoom,Vector2.ONE*46*cached_zoom)
			if not rect.intersects(TILE): continue
			if depth>38:
				roads.draw_rect(rect,STREET)
				roads.draw_rect(rect.grow(-3.4*cached_zoom),Color("194442") if game.city.island.parks.has(Vector2i(x,z)) else Color("203653"))
				if x==0: roads.draw_line(center-Vector2(0,23)*cached_zoom,center+Vector2(0,23)*cached_zoom,STREET,6.8*cached_zoom)
				if z==0: roads.draw_line(center-Vector2(23,0)*cached_zoom,center+Vector2(23,0)*cached_zoom,STREET,6.8*cached_zoom)
			else: roads.draw_rect(rect,Color("104a60"))
	game.city.island.Avenues.draw(roads,MID-cached_origin*cached_zoom,cached_zoom,STREET,7.6*cached_zoom)
	preload("res://scripts/waterfront_map.gd").draw(roads,MID-cached_origin*cached_zoom,cached_zoom,game.city.island.river.decks)
	if game.city.island.inland(cached_origin)<294.0:
		for chain:PackedVector2Array in [game.city.island.coast,game.city.island.loop]:
			var points:=PackedVector2Array()
			for point in chain: points.append(MID+(point-cached_origin)*cached_zoom)
			points.append(points[0])
			roads.draw_polyline(points,AQUA if chain==game.city.island.coast else STREET,2.3 if chain==game.city.island.coast else 7.3*cached_zoom,true)

func _spot(at: Vector3, color: Color, radius := 3.0, filled := false) -> void:
	var point := _tile(at)
	if not TILE.grow(9.).has_point(point):return
	dots.draw_circle(point,radius+1.25,MAP_INK,true,-1.0,true)
	dots.draw_circle(point,radius,color,filled,-1.0 if filled else 1.55,true)

func _draw_sites() -> void:
	if not is_instance_valid(game) or cached_zoom<=0. or game.campaign.race.active:return
	if game.wedding.active:
		if game.wedding.tour_active and game.mission == 2:
			for i in 3:
				if not game.wedding.tour.completed[i]:
					_spot(game.wedding.tour.GATES[i],AQUA,3.0,true)
		elif game.mission == 5 and not game.wedding.tour_active:
			for i in 3:
				if game.wedding.camera_live[i]:
					_spot(game.wedding.CAMERAS[i],PLAYER_ARROW)
		if game.mission == 8:
			for i in range(game.wedding.progress, game.wedding.COURSE.size()):
				_spot(game.wedding.COURSE[i],AQUA,2.5,true)
		if game.current_car != game.cars[0]:
			var car := _tile(game.cars[0].position)
			dots.draw_rect(Rect2(car-Vector2(3.5,5),Vector2(7,10)),MAP_INK)
			dots.draw_rect(Rect2(car-Vector2(2.5,4),Vector2(5,8)),AQUA)
			dots.draw_line(car-Vector2(1.8,1.2),car+Vector2(1.8,-1.2),MAP_INK,1.4,true)
	else:
		var terrace: Rect2 = game.city.NORTH_TERRACE_BOUNDS
		dots.draw_rect(Rect2(MID+(terrace.position-cached_origin)*cached_zoom,terrace.size*cached_zoom), Color("37868f"))
		_spot(game.city.museum.DESK, Color("ffc777"),3.2)
		_spot(game.city.OVERLOOK_READER, Color("f2cb8d"),3.1)
		dots.draw_rect(Rect2(_tile(game.city.slalom.marker.position) - Vector2(3, 3), Vector2(6, 6)), Color("ffc476"), false, 1.4)
		for i in game.city.park_notices.points.size():
			if not game.city.park_notices.filed.has(i):
				_spot(game.city.park_notices.points[i], Color("efb477"),2.1,true)
		_spot(game.city.comedy_club.MIC, Color("ffa8b9"))
		_spot(game.air_miles.marker.position, game.air_miles.COLOR,3.5)
		_spot(game.city.transit.target(), Color("b9de80"))
		if game.city.transit.return_marker.visible:
			_spot(game.city.transit.return_pickup(), Color("b9de80"))
		_spot(game.city.public_art.sign.global_position, Color("addcca"))
		_spot(game.city.repair_bay.BAY, game.city.repair_bay.COLOR)
		var drive_through: Node3D = game.city.drive_through
		for index in drive_through.stops.size():
			var visited: bool = drive_through.ordered.has(index)
			_spot(drive_through.stops[index],drive_through.COLOR,2.2,not visited)
		_spot(game.city.parking_exam.BAY,game.city.parking_exam.COLOR,3.1)
		_spot(game.city.lost_found.waypoint(),Color("f5bdde"),3.3)
		if game.city.active_drain_ring.visible:
			var drain := _tile(game.city.active_drain_ring.position)
			var ink := Color("dfb967")
			dots.draw_rect(Rect2(drain - Vector2(4, 3), Vector2(8, 6)), ink, false, 1.0)
			for offset in [-2.0, 0.0, 2.0]:
				dots.draw_line(drain + Vector2(offset, -2), drain + Vector2(offset, 2), ink, 0.8)
		_spot(game.fragile_air.destination(),game.fragile_air.TINT)
		for restaurant in game.city.restaurants:
			if game.city.restaurants[restaurant]=="PIZZA BUTT":
				_spot(restaurant,Color("ff835b"),2.55,true)
			elif game.city.castle_stops.has(restaurant):
				_spot(restaurant,Color("8fd9ff"),2.55,true)
			else:
				_spot(restaurant,Color("5bd4c6"),1.8,true)
	if game.delivery_marker.visible:
		_spot(game.delivery_marker.position, Color("d0f788"),4.4)

func _draw_race(event:Node3D)->void:
	var line:RefCounted=event.line
	var e:RefCounted=event.player
	var trace:=PackedVector2Array()
	for i in 33:
		var m:=minf(line.length,e.progress-10.+i*5.)
		trace.append(CENTER+(line.smooth_point(m)-center_world)*zoom)
		if m>=line.length:break
	if trace.size()>1:
		markers.draw_polyline(trace,MAP_INK,8.,true)
		markers.draw_polyline(trace,AQUA,4.,true)
	if not e.done:
		var pin:Vector2=CENTER+((line.point(line.gate[e.gate])-center_world)*zoom).limit_length(81.)
		markers.draw_circle(pin,7.,MAP_INK,true,-1,true)
		markers.draw_circle(pin,4.5,PLAYER_ARROW,true,-1,true)
	for i in range(1,event.roster.size()):
		var at:=_map(event.roster[i].car.position)
		markers.draw_circle(at,5.,MAP_INK,true,-1,true)
		markers.draw_circle(at,3.5,Color("ff5263"),true,-1,true)

func _draw_navigation() -> void:
	if game.pursuit.active:
		var point:=_map(game.pursuit.center)
		var radius:float=game.pursuit.radius*zoom
		var pulse:=.5+.5*sin(game.game_time*5.)
		var color:=AQUA if game.pursuit.outside else Color("ff6170")
		markers.draw_circle(point,radius,Color(color,.09+.07*pulse),true,-1,true)
		markers.draw_circle(point,radius,color,false,1.6,true)
		markers.draw_circle(point,4.,color,false,1.7,true)
		if game.pursuit.outside:markers.draw_arc(point,radius,-PI*.5,TAU*game.pursuit.search/maxf(.01,game.pursuit.span)-PI*.5,44,Color.WHITE,2.75,true)
	if game.campaign.race.active:
		_draw_race(game.campaign.race)
		return
	if game.coastal_drive and not game.destination_map.has_pin():
		var points:=PackedVector2Array()
		var chain:PackedVector2Array=game.city.island.loop
		for i in range(game.coast_next,mini(game.coast_next+24,chain.size()+1)):
			points.append(CENTER+(chain[posmod(-i,chain.size())]-center_world)*zoom)
		if points.size()>1: markers.draw_polyline(points,PLAYER_ARROW,3.2,true)
		if not points.is_empty():
			var next:=CENTER+(points[0]-CENTER).limit_length(78.0)
			markers.draw_circle(next,4.0,Color.WHITE,true,-1,true)
	if game.destination_map.has_pin():
		var trace := PackedVector2Array()
		for point in game.destination_map.route:
			trace.append(CENTER + (point - center_world) * zoom)
		if trace.size() > 1:
			var partial: bool = game.destination_map.route_is_partial()
			var color: Color = Color("ffd18b") if partial else (AQUA if game.wedding.active else game.destination_map.PIN)
			markers.draw_polyline(trace, MAP_INK, 6.1, true)
			markers.draw_polyline(trace, color, 3.4, true)
			_draw_route_turn(trace, color)
			if partial:
				markers.draw_circle(trace[-1], 3.5, color, false, 1.4, true)
		if game.current_car != null and game.destination_map._is_shop_destination():
			var curb := CENTER+(_map(game.destination_map._route_target())-CENTER).limit_length(78.)
			markers.draw_circle(curb, 4.7, MAP_INK, true, -1.0, true)
			markers.draw_circle(curb, 3.8, PLAYER_ARROW, false, 1.5, true)
		else:
			var pin := CENTER + (_map(game.destination_map.destination)-CENTER).limit_length(81.0)
			var tint: Color = AQUA if game.wedding.active else game.destination_map.PIN
			markers.draw_circle(pin,8.6,MAP_INK,true,-1,true)
			markers.draw_circle(pin,8.0+sin(game.game_time*4.5)*0.7,tint,false,1.7,true)
			markers.draw_colored_polygon(PackedVector2Array([pin + Vector2(0, -5.5), pin + Vector2(5.5, 0), pin + Vector2(0, 5.5), pin + Vector2(-5.5, 0)]), tint)
			markers.draw_circle(pin,1.6,MAP_INK,true,-1,true)
	for unit in game.pursuit.team:
		if not game.pursuit.active or not unit.showing or unit.quiet:continue
		var cop := CENTER + (_map(unit.officer.position if unit.officer.visible else unit.car.position) - CENTER).limit_length(80)
		markers.draw_circle(cop, 5.0, MAP_INK, true, -1.0, true)
		markers.draw_circle(cop, 3.8, Color("ff5862") if sin(game.game_time * 12.0) > 0.0 else Color("48cfff"), true, -1.0, true)

func _draw_player() -> void:
	var at:=Vector2(14,14)
	var arrow := PackedVector2Array()
	var outline := PackedVector2Array()
	for vertex: Vector2 in [Vector2(0, -9), Vector2(6.8, 6.2), Vector2(0, 3.6), Vector2(-6.8, 6.2)]:
		var rotated := vertex
		arrow.append(at + rotated)
		outline.append(at + rotated * 1.28)
	pointer.draw_circle(at,11.5,Color("070e225c"),true,-1,true)
	pointer.draw_circle(at,11.5,Color("ffe28775"),false,1.15,true)
	pointer.draw_colored_polygon(outline, MAP_INK)
	pointer.draw_colored_polygon(arrow, PLAYER_ARROW)
	pointer.draw_colored_polygon(PackedVector2Array([arrow[0],arrow[2],arrow[3]]),Color("ffed94"))
	pointer.draw_polyline(PackedVector2Array([arrow[3],arrow[0],arrow[1]]),Color("fff5d3"),1.25,true)

func _draw_compass() -> void:
	compass.draw_arc(CENTER,87.5,0,TAU,100,Color("080f24da"),7.0,true)
	compass.draw_arc(CENTER,89.0,0,TAU,100,Color("709dc3"),1.5,true)
	compass.draw_arc(CENTER,89.0,-PI*0.62,-PI*0.38,28,AQUA,2.5,true)
	if driving:return
	for t in 24:
		var axis := Vector2.from_angle(t*TAU/24.0)
		var major := t%6 == 0
		compass.draw_line(CENTER+axis*87.0,CENTER+axis*(81.5 if major else 84.5),AQUA if major else Color("abe7ff99"),2.0 if major else 1.0,true)
	compass.draw_circle(Vector2(91,13),9.3,MAP_INK,true,-1.0,true)
	var font: Font = preload("res://scripts/press.gd").typeface(false)
	compass.draw_string(font,Vector2(82,18),"N",HORIZONTAL_ALIGNMENT_CENTER,18,14,AQUA)

func _draw_route_turn(trace: PackedVector2Array, color: Color) -> void:
	for i in range(1, trace.size() - 1):
		var direction := trace[i].direction_to(trace[i + 1])
		var approach := trace[i - 1].direction_to(trace[i])
		if approach.dot(direction) > 0.93 or trace[0].distance_to(trace[i]) < 7.0:
			continue
		var side := Vector2(-direction.y, direction.x)
		var head := trace[i] + direction * 4.0
		var tail := trace[i] - direction * 2.2
		var turn := PackedVector2Array([tail + side * 3.4, head, tail - side * 3.4])
		markers.draw_polyline(turn, MAP_INK, 3.7, true)
		markers.draw_polyline(turn, color, 1.8, true)
		return

func _build_district_tiles() -> void:
	var block_size: float = game.city.BLOCK
	var half_city: int = game.city.HALF_CITY
	for x in range(-half_city, half_city):
		for z in range(-half_city, half_city):
			var corner := Vector3(x * block_size, 0, z * block_size)
			var sample := corner + Vector3(block_size * 0.5, 0, block_size * 0.5)
			district_tiles.append(Rect2(Vector2(corner.x, corner.z), Vector2.ONE * block_size))
			var ink: Color = DISTRICT_COLORS[game.city.district_name(sample)]
			district_colors.append(ink)
			var block := StyleBoxFlat.new()
			block.bg_color = ink
			block.set_corner_radius_all(4)
			block.set_border_width_all(1)
			block.border_color = ink.lightened(0.095)
			blocks.append(block)
			roofs.append(game.city.camera_roofs.get(Vector2i(x,z),0.0))














