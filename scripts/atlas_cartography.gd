extends Control

# North-up chart built from the playable blocks and bridge decks. Only
# repainted while the map is open and the view or selection changes.
const T:=preload("res://scripts/air_type.gd")
const Shore:=preload("res://scripts/waterfront_map.gd")
const Island:=preload("res://scripts/island.gd")
const MID:=Vector2(428,348)
const FIELD:=Rect2(0,0,856,720)
const SEA:=Color("0b3047")
const LAND:=Color("16243d")
const STREET:=Color("436180")
const PAPER:=T.PAPER
const MINT:=T.MINT
const GOLD:=T.SUN
const INK:=T.INK
const SOFT:=Color("9eb3d0")
const DISTRICTS:=[
	[-501.,-62.,"PORT PUFF"],[-80.,-440.,"WINDWARD HEIGHTS"],[467.,-162.,"PALM SPRINGS"],
	[10.,383.,"SOUTH BREEZE"],[390.,332.,"BELCHER BAY"],[-24.,-152.,"THE GASWORKS"]
]
var g:Node3D
var focus:=Vector2.ZERO
var zoom:=2.25
var shoreline:=PackedVector2Array()
var highway:=PackedVector2Array()
var streets:=PackedVector2Array()
var inner:=PackedVector2Array()
var express:=PackedVector2Array()
var layout:Transform2D
var bounds:Rect2

func _box(rect:Rect2,fill:Color,r:=0,b:=0,edge:=Color.TRANSPARENT)->void:
	var skin:=StyleBoxFlat.new()
	skin.set_corner_radius_all(r)
	skin.bg_color=fill
	skin.set_border_width_all(b)
	skin.border_color=edge
	draw_style_box(skin,rect)

func _word(x:float,y:float,w:float,txt:String,sz:int,col:=PAPER,font:Font=T.BODY,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	var length:=font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	if length>w:sz=maxi(9,floori(sz*w/length))
	draw_string(font,Vector2(x,y),txt,align,w,sz,col)

func _center(p:Vector2,span:float,txt:String,sz:int,col:Color,font:Font=T.BOLD)->void:
	_word(p.x-span*.5,p.y,span,txt,sz,col,font,HORIZONTAL_ALIGNMENT_CENTER)

func _flat(p:Vector3)->Vector2:
	return Vector2(p.x,p.z)

func _screen(p:Vector2)->Vector2:
	return MID+(p-focus)*zoom

func _world(p:Vector2)->Vector2:
	return focus+(p-MID)/zoom

func prepare_chart()->void:
	shoreline=g.city.island.coast.duplicate()
	shoreline.append(shoreline[0])
	highway=g.city.island.loop.duplicate()
	highway.append(highway[0])
	for x in range(-20,21):
		for z in range(-17,18):
			var p:=Vector2(x*46.+23.,z*46.+23.)
			if Island.inland(p)<46.:continue
			for axis:Vector2 in [Vector2.RIGHT,Vector2.DOWN]:
				var q:=p+axis*46.
				if Island.inland(q)>43.:
					streets.append(p)
					streets.append(q)
	for i in range(-5,6):
		if absi(i)%2:continue
		for axis:Vector2 in [Vector2.RIGHT,Vector2.DOWN]:
			var cross:=Vector2(axis.y,axis.x)
			inner.append(axis*-115.+cross*i*23.)
			inner.append(axis*115.+cross*i*23.)
	for side in 4:
		var dir:=Vector2.RIGHT.rotated(side*PI*.5)
		express.append(Vector2.ZERO)
		express.append(Island.shore(dir.angle(),39.))

func draw_world()->void:
	var origin:=_screen(Vector2.ZERO)
	layout=Transform2D(Vector2.RIGHT*zoom,Vector2.DOWN*zoom,origin)
	bounds=Rect2(_world(Vector2.ZERO),FIELD.size/zoom).grow(25.)
	draw_rect(FIELD,SEA)
	var sea_edge:=layout*shoreline
	if zoom<1.8 or Island.inland(focus)<530./zoom:
		for i in 5:
			draw_polyline(sea_edge,Color("10425a") if i%2==0 else SEA,(175.-i*30.)*zoom,true)
		draw_polyline(sea_edge,Color("12546c"),26.*zoom,true)
		draw_polyline(sea_edge,Color("ba9478"),12.*zoom,true)
		draw_polyline(sea_edge,Color("ffe5b5"),3.4*zoom,true)
	draw_colored_polygon(sea_edge,LAND)
	Shore.contours(self,origin,zoom)
	_landmarks()
	var lanes:=layout*streets
	var main:=layout*express
	var town:=layout*inner
	var loop:=layout*highway
	for layer in 2:
		var w:=maxf(1.3,zoom*6.5)+(1.6 if layer==0 else .0)
		var ink:=Color("0a1832") if layer==0 else STREET
		draw_multiline(lanes,ink,w)
		draw_multiline(town,ink,w)
		draw_multiline(main,ink if layer==0 else Color("597fa1"),w*1.13)
		Island.Avenues.draw(self,origin,zoom,ink if layer==0 else Color("597fa1"),w*1.16)
	if zoom>=2.25:
		draw_multiline(lanes,Color("547492"),1.4)
		draw_multiline(town,Color("547492"),1.4)
		draw_multiline(main,Color("94bbcb"),1.3)
	Shore.draw(self,origin,zoom,g.city.island.river.decks,zoom<.85)
	draw_polyline(loop,Color("0d1e37"),maxf(3.,zoom*8.6),true)
	draw_polyline(loop,Color("5998aa"),maxf(1.5,zoom*6.95),true)
	if zoom>.8:draw_polyline(loop,Color("9fd0ce"),1.2,true)
	if zoom<1.62:
		for data:Array in DISTRICTS:
			_caption(Vector2(data[0],data[1]),data[2],16)
	else:
		for data:Array in [[-76.,-92.,"NORTH GAS CITY"],[77.,-66.,"DOWNTOWN"],[-69.,63.,"FREIGHT DISTRICT"],[65.,91.,"SOUTH GAS CITY"],[183.,46.,"RIVERSIDE PARK"]]:
			_caption(Vector2(data[0],data[1]),data[2],15)
		if zoom>=3.:
			_street_names()
	if g.pursuit.active:
		var center:=_screen(_flat(g.pursuit.center))
		var radius:float=g.pursuit.radius*zoom
		draw_circle(center,radius,Color("ff476234"),true,-1,true)
		draw_circle(center,radius,Color("ff617e"),false,2.,true)
		for unit in g.pursuit.team:
			if not unit.showing or unit.quiet:continue
			var actor:Node3D=unit.officer if unit.officer.visible else unit.car
			var mark:=_screen(_flat(actor.position))
			if not FIELD.has_point(mark):continue
			if unit.officer.visible:
				draw_circle(mark,5.,INK,true,-1.,true)
				draw_circle(mark,3.,Color("66c6ff"),true,-1.,true)
			else:
				var axis:=_flat(actor.basis.x).normalized()*6.
				draw_line(mark-axis*1.2,mark+axis*1.2,INK,8.,true)
				draw_line(mark-axis,mark,Color("ff617e"),5.,true)
				draw_line(mark,mark+axis,Color("66c6ff"),5.,true)

func _landmarks()->void:
	var city:Node3D=g.city
	var world:RefCounted=city.island
	for tile:Vector2i in world.parks:
		var p:=Vector2(tile)*46.
		if bounds.has_point(p) and Island.inland(p)>53.:draw_rect(Rect2(_screen(p)-Vector2.ONE*20.*zoom,Vector2.ONE*40.*zoom),Color("165551"))
	for tile:Vector2i in city.PLAZAS:
		var p:=_screen((Vector2(tile)+Vector2.ONE*.5)*23.)
		draw_rect(Rect2(p-Vector2.ONE*7.6*zoom,Vector2.ONE*15.2*zoom),Color("1e6e66"))
		if zoom>1.35:
			draw_circle(p,3.4*zoom,Color("3f9789"),false,1.1*zoom,true)
			draw_circle(p,1.55*zoom,Color("61c7cf"))
	if zoom<.82:return
	for post in g.depot.posts:
		if post.id<g.depot.LOTS.size():continue
		var p:=_flat(post.door-post.out*4.1)
		if not bounds.has_point(p):continue
		var size_m:=Vector2(7.5,9.) if post.out.x else Vector2(9.,7.5)
		_roof(Rect2(p-size_m*.5,size_m),4.)
	for tile:Vector2i in city.camera_roofs:
		var p:=(Vector2(tile)+Vector2.ONE*.5)*23.
		if bounds.has_point(p):
			_roof(Rect2(p-Vector2.ONE*4.8,Vector2.ONE*9.6),city.camera_roofs[tile])
	for x in range(maxi(-42,floori(bounds.position.x/23.)),mini(43,ceili(bounds.end.x/23.))):
		for z in range(maxi(-35,floori(bounds.position.y/23.)),mini(36,ceili(bounds.end.y/23.))):
			var tile:=Vector2i(x,z)
			if world.lots.has(tile):_roof(world.lots[tile],world.heights[tile])

func _roof(lot:Rect2,h:float)->void:
	var top:=Rect2(_screen(lot.position),lot.size*zoom)
	var high:=clampf(h/67.,.0,1.)
	var fill:=Color("293d5b").lerp(Color("507091"),high*.8)
	if zoom>=1.3:
		draw_rect(Rect2(top.position+Vector2(.72,1.1)*zoom,top.size),Color("0a1226"))
	draw_rect(top,fill)
	if zoom>2.4:
		draw_line(top.position,Vector2(top.end.x,top.position.y),Color("7699b9"),1.1,true)
		if lot.size.x>5. and lot.size.y>5.:
			var inset:=top.grow(-1.1*zoom)
			draw_rect(inset,fill.darkened(.23))
			draw_rect(Rect2(inset.position,Vector2(2.4,1.8)*zoom),fill.lightened(.13))

func _caption(p:Vector2,txt:String,sz:int)->void:
	var pt:=_screen(p)
	if not FIELD.grow(55.).has_point(pt):return
	var w:=T.BOLD.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	_box(Rect2(pt-Vector2(w*.5+6.,14.),Vector2(w+12.,26.)),Color("0c192ccb"),5)
	_center(pt+Vector2.DOWN*4.,w+1,txt,sz,Color("c1d3e4"))

func _street_names()->void:
	for z in range(-5,6):
		var p:=_screen(Vector2(clampf(focus.x-45.,-91.,91.),z*23.))
		if not FIELD.has_point(p) or p.y>628. or p.y<102.:continue
		var intersection:String=g.city.intersection_name(Vector3(-46.,0,z*23.))
		var pieces:=intersection.split(" / ")
		if pieces.size()==2:
			_center(p+Vector2.DOWN*4.,114.,pieces[1].to_upper(),13,Color("e1f0ff"))
