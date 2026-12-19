extends RefCounted

const River:=preload("res://scripts/river.gd")
const Relief:=preload("res://scripts/relief.gd")
const Park:=preload("res://scripts/riverside_park.gd")

# Both the zoomed driving map and island chart use the actual road crossings.
static func draw(map:Control,origin:Vector2,scale:float,spans:PackedFloat32Array,overview:=false) -> void:
	if origin.x+118*scale>map.size.x or origin.x+255*scale<0:return
	var west:=PackedVector2Array()
	var east:=PackedVector2Array()
	var z0:=maxi(-640,floori(-origin.y/scale)-6)
	var z1:=mini(644,ceili((map.size.y-origin.y)/scale)+6)
	for z in range(z0,z1,4):
		var center:=origin+Vector2(River.center(z),z)*scale
		var extent:=Vector2.RIGHT*River.half_width(z)*scale
		west.append(center-extent)
		east.append(center+extent)
	if east.size()>=2:
		east.reverse()
		map.draw_colored_polygon(west+east,Color("0c6e88" if overview else "0f6580"))
		for edge:PackedVector2Array in [west,east]:
			map.draw_polyline(edge,Color("51cfda"),1.1,true)
		for z in spans:
			if absf(z)>590:continue # The highway loop draws the coastal decks.
			var center:=origin+Vector2(River.AXIS,z)*scale
			if center.y< -15 or center.y>map.size.y+15:continue
			var deck:=Vector2.RIGHT*20*scale
			var suspension:=z==0 or absf(z)==299
			map.draw_line(center-deck,center+deck,Color("e67c55" if suspension else "bbd5d8"),12.6*scale,true)
			if not overview:
				map.draw_line(center-deck,center+deck,Color("365779"),9*scale,true)
				map.draw_line(center-deck,center+deck,Color("9ab4cb"),1.0,true)
	var park:=origin+Park.GARDEN*scale
	var lot:=origin+Park.LOT*scale
	if park.y>map.size.y+23*scale or park.y< -23*scale:return
	map.draw_rect(Rect2(park-Vector2.ONE*16*scale,Vector2.ONE*32*scale),Color("2c936b"))
	map.draw_rect(Rect2(lot-Vector2.ONE*16*scale,Vector2.ONE*32*scale),Color("265477"))
	if overview:
		map.draw_circle(park,1.8,Color("9af3b8"))
		map.draw_circle(lot,1.8,Color("88cfff"))
		return
	var path:=Color("97dbc2")
	for v:Vector2 in [Vector2.RIGHT,Vector2.DOWN]:
		map.draw_line(park-v*16*scale,park+v*16*scale,path,1.4*scale,true)
	map.draw_circle(park,Park.LOOP*scale,path,false,1.5*scale,true)
	map.draw_circle(park,4*scale,Color("1e5c59"),true,-1,true)
	for i in 4:
		var axis:=Vector2(10,10).rotated(i*PI/2.)
		map.draw_circle(park+axis*scale,2.9*scale,Color("19624c"),true,-1,true)
	for side:float in [-1.,1.]:
		for i in Park.STALLS+1:
			var spot:=lot+Vector2((i-Park.STALLS*.5)*Park.PITCH,Park.AISLE*side)*scale
			map.draw_line(spot,spot+Vector2.DOWN*Park.DEPTH*scale*side,Color("719bc4"),.9,true)
	if scale>=.8:
		map.draw_circle(lot,7.4,Color("1468ba"),true,-1,true)
		map.draw_string(ThemeDB.fallback_font,lot+Vector2(-3.5,4.1),"P",HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color.WHITE)

static func contours(map:Control,origin:Vector2,scale:float) -> void:
	for ridge:Vector4 in Relief.RIDGES:
		var peak:=origin+Vector2(ridge.x,ridge.y)*scale
		for level in [0.82,0.63,0.42,0.22]:
			var oval:=PackedVector2Array()
			for i in 48:
				oval.append(peak+Vector2.from_angle(i*TAU/48.)*Vector2(ridge.z,ridge.w)*scale*level)
			map.draw_colored_polygon(oval,Color("58987135"))
			oval.append(oval[0])
			map.draw_polyline(oval,Color("b0d59473"),.83,true)
		map.draw_polyline(PackedVector2Array([peak+Vector2(-4,3),peak-Vector2(0,4),peak+Vector2(4,3),peak+Vector2(-4,3)]),Color("d1dfa5"),1.4,true)
