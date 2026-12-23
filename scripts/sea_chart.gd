extends Control

const Units := preload("res://scripts/units.gd")

const Waterfront:=preload("res://scripts/waterfront_map.gd")
const ISLAND := preload("res://scripts/island.gd")
const INK := Color("10192c")
const GOLD := Color("ffcd5f")
const AQUA := Color("5ce1d6")
const ORIGIN := Vector2(182,221)
const SCALE := 0.181
var menu: Control
var _waterline := PackedVector2Array()
var _ring := PackedVector2Array()
var _roads := PackedVector2Array()
var _candidate:=Vector3.INF
var preview:=Vector3.INF

func build(panel: Control) -> void:
	menu=panel
	name="IslandChart"
	size=Vector2(364,433)
	position=Vector2(-378,34)
	mouse_filter=Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape=Control.CURSOR_CROSS
	var world=menu.game.city.island
	for point in world.coast: _waterline.append(ORIGIN+point*SCALE)
	for point in world.loop: _ring.append(ORIGIN+point*SCALE)
	_ring.append(_ring[0])
	for x in range(-20,21):
		for z in range(-17,18):
			var p:=Vector2(x*46+23,z*46+23)
			if ISLAND.inland(p)<44: continue
			for shift:Vector2 in [Vector2(46,0),Vector2(0,46)]:
				if ISLAND.inland(p+shift)>43:
					_roads.append(ORIGIN+p*SCALE)
					_roads.append(ORIGIN+(p+shift)*SCALE)
	mouse_exited.connect(func(): _candidate=Vector3.INF; queue_redraw())
	menu.visibility_changed.connect(queue_redraw)

func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseMotion or event is InputEventMouseButton): return
	var p: Vector2=(get_local_mouse_position()-ORIGIN)/SCALE
	_candidate=street_point(menu.game,p) if get_local_mouse_position().y>=65 and get_local_mouse_position().y<=375 else Vector3.INF
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and _candidate.is_finite():
		menu._pick(menu.game.city.district_name(_candidate),_candidate)
		accept_event()
	queue_redraw()

# Both maps snap to a reachable street. Never pin open water or a roof.
static func street_point(game:Node3D,p:Vector2)->Vector3:
	if not p.is_finite() or ISLAND.inland(p)<-8.:return Vector3.INF
	var mark:=p
	if ISLAND.inland(p)<60.0:
		mark=ISLAND.shore(p.angle(),39.0)
	else:
		var spacing:=23.0 if maxf(absf(p.x),absf(p.y))<115.0 else 46.0
		var snap:=(p-Vector2.ONE*23.0).snapped(Vector2.ONE*spacing)+Vector2.ONE*23.0
		if absf(p.x)<11.5:snap.x=0.0
		if absf(p.y)<11.5:snap.y=0.0
		if absf(p.x-snap.x)<absf(p.y-snap.y):mark.x=snap.x
		else:mark.y=snap.y
		if ISLAND.Avenues.distance_to_road(p)<minf(mark.distance_to(p),7.):
			var id:=ISLAND.Avenues.route(p)
			var r:Vector4=ISLAND.Avenues.ROUTES[id]
			mark=ISLAND.Avenues.at(id,clampf((p.x-r.x)/r.y,0.,1.))
	if absf(mark.x-138.0)<18.0 and ISLAND.River.blocks(mark,1.2):
		var nearest:=0.0
		for z in game.city.island.river.decks:
			if absf(p.y-z)<absf(p.y-nearest):nearest=z
		if absf(p.y-nearest)<12.0:mark.y=nearest
		else:mark.x=115.0 if p.x<138.0 else 161.0
	var spot:=Vector3(mark.x,0,mark.y)
	if game.city.clear_at(spot,1.2):return spot
	for gap:float in [1.5,3.,5.,7.,10.,13.,16.]:
		for side:Vector3 in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
			var other:=spot+side*gap
			if game.city.clear_at(other,1.2):return other
	return Vector3.INF

func _label(at: Vector2, words: String, color: Color, size_px:=14, wide:=324.0) -> void:
	draw_string(ThemeDB.fallback_font,at,words,HORIZONTAL_ALIGNMENT_LEFT,wide,size_px,color)

func _draw() -> void:
	if not menu: return
	var chart:=StyleBoxFlat.new()
	chart.bg_color=INK
	chart.set_corner_radius_all(13)
	chart.set_border_width_all(1)
	chart.border_color=Color("506978")
	draw_style_box(chart,Rect2(Vector2.ZERO,size))
	_label(Vector2(20,32),"GAS CITY    /    ISLAND MAP",Color.WHITE,19)
	_label(Vector2(20,53),"Click a street to set a waypoint",AQUA,14)
	draw_rect(Rect2(10,65,344,310),Color("11394e"))
	draw_polyline(_waterline,Color("147586"),9.0,true)
	draw_colored_polygon(_waterline,Color("2c5160"))
	Waterfront.contours(self,ORIGIN,SCALE)
	draw_multiline(_roads,Color("557684"),0.8,true)
	draw_polyline(_waterline,Color("e6c085"),2.5,true)
	draw_line(ORIGIN-Vector2(144,0),ORIGIN+Vector2(139,0),Color("aff3ee"),1.6,true)
	draw_line(ORIGIN-Vector2(0,109),ORIGIN+Vector2(0,113),Color("aff3ee"),1.6,true)
	draw_rect(Rect2(ORIGIN-Vector2(21,21),Vector2(42,42)),Color("c5994d80"))
	ISLAND.Avenues.draw(self,ORIGIN,SCALE,Color("b6d6cc"),1.65)
	Waterfront.draw(self,ORIGIN,SCALE,menu.game.city.island.river.decks,true)
	draw_polyline(_ring,AQUA,1.7,true)
	for pair in [[Vector2(70,184),"PORT PUFF"],[Vector2(247,191),"GASWORKS"],[Vector2(137,139),"WINDWARD"],[Vector2(122,295),"SOUTH BREEZE"],[Vector2(252,267),"BELCHER BAY"]]:
		var pt:Vector2=pair[0]
		var width:=ThemeDB.fallback_font.get_string_size(pair[1],HORIZONTAL_ALIGNMENT_LEFT,-1,10).x
		draw_rect(Rect2(pt-Vector2(width*0.5+4,11),Vector2(width+8,15)),Color("10192cd2"))
		_label(pt-Vector2(width*0.5,0),pair[1],Color.WHITE,10)
	if menu.game.pursuit.active:
		var center:Vector3=menu.game.pursuit.center
		var at:=ORIGIN+Vector2(center.x,center.z)*SCALE
		var radius:float=menu.game.pursuit.radius*SCALE
		draw_circle(at,radius,Color("ff538f66"),true,-1,true)
		draw_circle(at,radius,Color("ff718d"),false,1.55,true)
	var player:Vector3=menu.game.current_car.position if menu.game.current_car else menu.game.player.position
	var arrow:=ORIGIN+Vector2(player.x,player.z)*SCALE
	draw_circle(arrow,7,INK)
	draw_circle(arrow,5,GOLD)
	var point:Vector3=_candidate if _candidate.is_finite() else preview if preview.is_finite() else menu.destination
	var words:="Aqua loop   •   Coastal highway"
	if point.is_finite():
		var pin:=ORIGIN+Vector2(point.x,point.z)*SCALE
		draw_line(arrow,pin,Color("ffec8baa"),1.3,true)
		draw_circle(pin,7,Color.WHITE,false,2.0,true)
		draw_circle(pin,3,Color("ff6184"))
		words="%s   /   %s"%[menu.game.city.district_name(point),Units.distance(arrow.distance_to(pin)/SCALE)]
	_label(Vector2(18,406),words,GOLD,15)
