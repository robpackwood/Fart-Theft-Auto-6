extends "res://scripts/atlas_cartography.gd"

const Units := preload("res://scripts/units.gd")

const Snap:=preload("res://scripts/sea_chart.gd")
const Book:=preload("res://scripts/episodes.gd")
const ZOOM_MIN:=.427
const ZOOM_MAX:=7.6
const TAGS:=["Jobs","Stores","City","Gear"]
const GEAR:=3
const TAB_WIDTH:=93.
const COLORS:=[GOLD,MINT,Color("c9b5ff"),Color("ffa77f")]
const PANEL:=Rect2(856,0,424,720)
const LIST:=Rect2(878,148,372,384)
const TABS:=Rect2(880,83,372,48)
const CLOSE:=Rect2(1208,22,44,44)
const SET:=Rect2(879,545,242,54)
const CLEAR:=Rect2(1132,545,120,54)
const MORE:=Rect2(879,610,373,44)
const OUT:=Rect2(25,485,44,44)
const IN:=Rect2(25,435,44,44)
const CENTER:=Rect2(25,535,44,44)
const OVERVIEW:=Rect2(25,585,44,44)
const MAX_ROWS:=6
const SHOP_KIND:={"coffee":"Coffee bar","laundry":"Laundromat","tower":"Office tower","deli":"Sandwiches","tailor":"Wardrobe","pranks":"Prank shop","pizza":"Pizza • Refuel","bell":"Burritos","castle":"Sliders","oven":"Lunch Rush","tickets":"Race tickets"}
var menu:Control
var story:Node
var logbook:RefCounted
var pages:=[[],[],[],[]]
var tab:=0
var index:=0
var top:=0
var pad:=false
var holding:=false
var here:=Vector3.ZERO
var waypoint:=Vector3.INF
var nameplate:=""
var job:=""
var route:=PackedVector2Array()
var partial:=false
var distance:=.0
var wait_route:=.0
var dragging:=false
var dragged:=false
var grab:=Vector2.ZERO
var pin_hits:Array=[]
var cursor:=Vector2.INF
var free_point:=Vector2.INF
var over:=-1

func build(panel:Control)->void:
	menu=panel
	g=menu.game
	story=g.campaign
	logbook=story.logbook
	name="IslandAtlas"
	mouse_filter=MOUSE_FILTER_STOP
	size=Vector2(1280,720)
	prepare_chart()
	hidden.connect(set_process.bind(false))
	hide()

func browse()->void:
	pad=g.using_pad
	cursor=Vector2.INF
	dragging=false
	over=-1
	here=g.current_car.position if g.current_car else g.player.position
	here.y=.0
	_collect()
	show()
	set_process(true)
	var saved:Vector3=menu.destination
	if saved.is_finite():
		for page in pages.size():
			for i in pages[page].size():
				var entry:Dictionary=pages[page][i]
				if saved.distance_squared_to(entry.spot)<.36 and (entry.title==menu.destination_name or (entry.key!="" and entry.key==logbook.active)):
					_select(page,i)
					return
		_select(0,0)
		_custom(saved,menu.destination_name)
		_fit()
	else:_select(0,0)

func _offer(page:int,title:String,spot:Vector3,subtitle:String,key:="")->void:
	if not spot.is_finite():return
	spot.y=.0
	pages[page].append({"title":title,"spot":spot,"detail":subtitle,"key":key,"gap":spot.distance_to(here)})

func _collect()->void:
	for entries:Array in pages:entries.clear()
	for id:String in logbook.offers(Book.ORDER,false):
		var active:bool=logbook.active==id
		var spot:Vector3=menu.mission_stop() if active else story._location(id)
		var label:String=Book.INFO[id].type
		if active:
			label="CURRENT OBJECTIVE"
			if not spot.is_finite():
				label="IN PROGRESS"
				spot=here
		elif id==logbook.tracked:label="GPS   /   "+label
		elif logbook.steps.has(id):label="RESUME   /   "+label
		elif logbook.done.has(id):label="REPLAY   /   "+label
		_offer(0,Book.title(id),spot,label,id)
	if logbook.active=="" and menu.mission_stop().is_finite():
		_offer(0,menu.ACTIVE_MISSION,menu.mission_stop(),"CURRENT OBJECTIVE")
		pages[0].push_front(pages[0].pop_back())
	var c:Node3D=g.city
	var nearest:Dictionary={}
	for shop:Dictionary in c.shops_open:
		var kind:String=shop.kind
		var trade:String=SHOP_KIND.get(kind,"Open").to_upper()
		if g.wallet.SPECIALS.has(kind):
			trade+="   /   GEAR"
			if not nearest.has(kind) or here.distance_squared_to(shop.step)<here.distance_squared_to(nearest[kind].step):
				nearest[kind]=shop
		_offer(1,shop.title,shop.step,trade)
	for kind:String in nearest:
		var shop:Dictionary=nearest[kind]
		var kit:Dictionary=g.wallet.SPECIALS[kind]
		var price:String="OWNED" if g.wallet.has_kit(kind) else g.wallet.dollars(kit.cost)
		_offer(GEAR,kit.title,shop.step,shop.title+"   /   "+price)
		pages[GEAR].back().gear=kind
	pages[GEAR].sort_custom(func(a:Dictionary,b:Dictionary):
		return g.wallet.SPECIALS[a.gear].cost<g.wallet.SPECIALS[b.gear].cost)
	for f:Dictionary in g.stores.registry.nearest(here):
		_offer(1,f.title,f.step,f.trade.to_upper())
	for f:Dictionary in g.stores.registry.highlights:
		_offer(2,f.title,f.step,f.trade.to_upper()+"   /   WALK IN")
	for cart:Dictionary in g.carts.places:
		if not cart.body.displaced:_offer(1,cart.title,cart.step,cart.item.to_upper()+"   /   $%d   •   +%d GAS"%[g.carts.PRICE,g.carts.JUICE])
	var home:Dictionary=c.island.suburbs.home
	if not home.is_empty():_offer(2,"Home",home.step,"6 BREEZY PINES   /   BED • RECORDS • CLOSET")
	for bay:Dictionary in g.depot.bays:
		var available:bool=bay.car.visible and bay.car.position.distance_squared_to(bay.at)<9. and not bay.car.has_meta("burning")
		_offer(2,"Air Police   /   "+bay.name,bay.step,"PATROL CAR   •   TAKE THE WHEEL" if available else "CRUISER AWAY")
	for stop:Dictionary in g.metro.stops:
		_offer(2,"Metro "+("A" if stop.line==0 else "B")+"   /   "+stop.name,stop.step,"FREE TRAIN   •   LIFT TO PLATFORM")
	_offer(2,"Passing Wind Pictures",g.backlot.GATE,"MOVIE SET   /   SOUNDSTAGE 02")
	_offer(2,"Riverfront fair",g.midway.MOUTH,"SNACKS   /   FREE FERRIS WHEEL")
	_offer(2,"Suspension Bridge",Vector3(138,0,0),"CROSSING")
	_offer(2,"Riverside Park",Vector3(174.8,0,46),"RIVER WALK")
	_offer(2,"Riverside Parking",Vector3(230,0,46),"PARKING")
	_offer(2,c.OVERLOOK_NAME,c.OVERLOOK_READER,"LOOKOUT")
	_offer(2,"Gas City centre",Vector3(0,0,-23),"DOWNTOWN")
	_offer(2,"Port Puff Summit",Vector3(-414,0,-69),"LOOKOUT")
	_offer(2,"Repair bay",c.repair_bay.BAY,"CAR SERVICE")
	_offer(2,"Parking exam",c.parking_exam.BAY,"DRIVING")
	_offer(2,menu.COMEDY_CLUB,c.comedy_club.MIC,"OPEN MIC")
	_offer(2,"Museum",c.museum.DESK,"LOANS")
	for data:Array in [["Lighthouse Beach",0.],["South Breeze",PI*.5],["Port Puff",PI],["Windward Heights",PI*1.5]]:
		var point:=Island.shore(data[1],39.)
		_offer(2,data[0],Vector3(point.x,0,point.y),"COASTAL HIGHWAY")
	for i in [1,2]:pages[i].sort_custom(func(a:Dictionary,b:Dictionary):
		if a.title=="Home" or b.title=="Home":return a.title=="Home" and b.title!="Home"
		return a.gap<b.gap)

func _select(page:int,n:int,frame:=true)->void:
	if tab!=page:top=0
	tab=posmod(page,TAGS.size())
	var count:int=pages[tab].size()
	if count==0:return
	index=posmod(n,count)
	top=clampi(clampi(top,index-MAX_ROWS+1,index),0,maxi(count-MAX_ROWS,0))
	var entry:Dictionary=pages[tab][index]
	holding=false
	waypoint=entry.spot
	nameplate=entry.title
	job=entry.key
	free_point=Vector2.INF
	_preview()
	if frame:_fit()
	queue_redraw()

func _fit()->void:
	var aim:=_flat(waypoint if waypoint.is_finite() else here)
	var span:=(_flat(here)-aim).abs()
	zoom=clampf(minf(608./maxf(1.,span.x),(365. if tab==GEAR else 432.)/maxf(1.,span.y)),ZOOM_MIN,3.35)
	focus=_flat(here).lerp(aim,.5)
	queue_redraw()

func _preview()->void:
	partial=false
	route.clear()
	wait_route=.094
	distance=here.distance_to(waypoint)

func _plan()->void:
	wait_route=0.
	if not waypoint.is_finite():return
	var target:=waypoint
	if g.current_car:
		var curb:Vector3=g.city.directory.curb(g.city,nameplate,waypoint)
		if curb.is_finite():target=curb
	route=menu.plan_path(here,target,menu._route_clearance())
	partial=route.is_empty() or route[-1].distance_to(_flat(target))>1.4
	if route.size()>1 and not partial:
		distance=0.
		for i in range(1,route.size()):distance+=route[i-1].distance_to(route[i])
	queue_redraw()

func _custom(spot:Vector3,title:="")->void:
	job=""
	index=-1
	holding=false
	waypoint=spot
	nameplate=title
	if title=="":
		nameplate=g.city.intersection_name(spot) if spot.is_finite() else "Choose a street on land"
	_preview()
	queue_redraw()

func _drop(p:Vector2)->void:
	free_point=_world(p)
	_custom(Snap.street_point(g,free_point))

func _zoom(factor:float,p:=MID)->void:
	var before:=_world(p)
	zoom=clampf(zoom*factor,ZOOM_MIN,ZOOM_MAX)
	focus=(focus+before-_world(p)).clamp(Vector2(-890,-720),Vector2(890,720))
	queue_redraw()

func _pan(delta:Vector2)->void:
	focus=(focus+delta/zoom).clamp(Vector2(-890,-720),Vector2(890,720))
	_drop(MID)

func _process(dt:float)->void:
	if not visible:return
	var dir:=Vector2(g.axis(JOY_AXIS_LEFT_X),g.axis(JOY_AXIS_LEFT_Y))
	if not dir.is_zero_approx():dir=dir.normalized()*inverse_lerp(.18,1.,minf(dir.length(),1.))
	var stick:float=g.axis(JOY_AXIS_RIGHT_Y)
	if absf(stick)>.2:_zoom(exp(-stick*dt*2.))
	dir+=Vector2(float(g.pressed(KEY_D))-float(g.pressed(KEY_A)),float(g.pressed(KEY_S))-float(g.pressed(KEY_W)))
	if not dir.is_zero_approx():_pan(dir.limit_length()*minf(dt,.08)*451.)
	if wait_route>0.:
		wait_route-=dt
		if wait_route<=0.:_plan()

func _needs_hold()->bool:
	return job!="" and logbook.active!="" and job!=logbook.active

func _accept()->void:
	if not waypoint.is_finite():return
	if _needs_hold() and not holding:
		holding=true
		queue_redraw()
		return
	menu.hide()
	if _needs_hold():story.hold()
	if job!="" and job==logbook.active:
		if menu.mission_stop().is_finite():menu._pick(menu.ACTIVE_MISSION,menu.mission_stop())
		else:g.message("Stay on the move. No fixed stop for this stage.",2.5)
	elif job!="":
		story.track(job)
		g.message("GPS    /    "+nameplate+"\n"+("R3" if pad else "Enter")+"   Start when you arrive",2.4)
	else:
		if story.gps!="":story.track("")
		menu._pick(nameplate,waypoint)

func _clear()->void:
	if story.gps!="":story.track("")
	menu._pick("",Vector3.INF)

func _back()->void:
	if holding:
		holding=false
		queue_redraw()
	else:menu.hide()

func _more()->void:
	hide()
	menu.open()

func _overview()->void:
	free_point=Vector2.INF
	focus=Vector2.ZERO
	zoom=ZOOM_MIN
	queue_redraw()

func _center_view()->void:
	free_point=Vector2.INF
	focus=_flat(here)
	zoom=3.35
	queue_redraw()

func _hit(p:Vector2)->int:
	var nearest:=-1
	var best:=19.*19.
	for entry:Array in pin_hits:
		var d:=p.distance_squared_to(entry[0])
		if d<best:
			nearest=entry[1]
			best=d
	return nearest

func _click(p:Vector2,double:bool)->void:
	if CLOSE.has_point(p):menu.hide()
	elif SET.has_point(p):_accept()
	elif CLEAR.has_point(p):_clear()
	elif MORE.has_point(p):_more()
	elif TABS.has_point(p):_select(floori((p.x-TABS.position.x)/TAB_WIDTH),0)
	elif LIST.has_point(p):
		var item:=top+floori((p.y-LIST.position.y)/64.)
		if item<pages[tab].size():
			_select(tab,item)
			if double:_accept()
	elif IN.has_point(p):_zoom(1.54)
	elif OUT.has_point(p):_zoom(.65)
	elif CENTER.has_point(p):_center_view()
	elif OVERVIEW.has_point(p):_overview()
	elif FIELD.has_point(p):
		var id:=_hit(p)
		if id>=0:_select(tab,id,false)
		else:_drop(p)
		if double:_accept()

func handle(e:InputEvent)->void:
	if pad!=g.using_pad:
		pad=g.using_pad
		queue_redraw()
	if e is InputEventMouseMotion:
		if dragging and (dragged or grab.distance_squared_to(e.position)>21.):
			dragged=true
			_pan(grab-e.position)
			grab=e.position
		cursor=e.position
		var id:=_hit(cursor)
		if id!=over:
			over=id
			queue_redraw()
		mouse_default_cursor_shape=CURSOR_POINTING_HAND if id>=0 or not FIELD.has_point(cursor) else CURSOR_CROSS
		return
	if e is InputEventMouseButton:
		var p:Vector2=e.position
		if e.button_index==MOUSE_BUTTON_LEFT and not e.pressed and dragging:
			dragging=false
			if not dragged and FIELD.has_point(p):_click(p,false)
			return
		if not e.pressed:return
		match e.button_index:
			MOUSE_BUTTON_LEFT:
				if FIELD.has_point(p) and not e.double_click:
					grab=p
					dragging=true
					dragged=false
				else:_click(p,e.double_click)
			MOUSE_BUTTON_RIGHT:_back()
			MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
				var step:=1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
				if FIELD.has_point(p):_zoom(.776 if step>0 else 1.289,p)
				else:_select(tab,clampi(index+step,0,pages[tab].size()-1))
		return
	var key:=-1
	var btn:=-1
	if e is InputEventKey and e.pressed:
		if e.echo and e.keycode not in [KEY_UP,KEY_DOWN,KEY_MINUS,KEY_EQUAL]:return
		key=e.keycode
	elif e is InputEventJoypadButton and e.pressed:btn=e.button_index
	else:return
	if key in [KEY_ESCAPE,KEY_M] or btn in [JOY_BUTTON_B,JOY_BUTTON_START]:_back()
	elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] or btn==JOY_BUTTON_A:_accept()
	elif key in [KEY_DELETE,KEY_BACKSPACE] or btn==JOY_BUTTON_Y:_clear()
	elif key==KEY_F or btn==JOY_BUTTON_X:_more()
	elif key==KEY_UP or btn==JOY_BUTTON_DPAD_UP:_select(tab,index-1 if index>=0 else -1)
	elif key==KEY_DOWN or btn==JOY_BUTTON_DPAD_DOWN:_select(tab,index+1)
	elif key in [KEY_Q,KEY_LEFT] or btn in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_LEFT_SHOULDER]:_select(tab-1,0)
	elif key in [KEY_E,KEY_RIGHT] or btn in [JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_RIGHT_SHOULDER]:_select(tab+1,0)
	elif key in [KEY_PLUS,KEY_KP_ADD,KEY_EQUAL]:_zoom(1.3)
	elif key in [KEY_MINUS,KEY_KP_SUBTRACT]:_zoom(1./1.3)
	elif key==KEY_HOME or btn==JOY_BUTTON_LEFT_STICK:_center_view()
	elif key==KEY_END or btn==JOY_BUTTON_RIGHT_STICK:_overview()
	elif key==KEY_PAGEUP:_select(tab,maxi(0,index-MAX_ROWS))
	elif key==KEY_PAGEDOWN:_select(tab,mini(index+MAX_ROWS,pages[tab].size()-1))
	elif key==KEY_TAB or btn==JOY_BUTTON_BACK:
		menu.hide()
		story.open_phone(job)

func _draw()->void:
	if g==null:return
	draw_world()
	_trace()
	_badges()
	_compass()
	_side()

func _trace()->void:
	var path:=layout*route
	if path.size()<2:return
	draw_polyline(path,Color("081126df"),10.,true)
	draw_polyline(path,Color("ff8e77") if partial else MINT,5.5,true)
	for i in range(1,path.size()):
		var a:=path[i-1]
		var b:=path[i]
		var dir:=a.direction_to(b)
		var side:=dir.orthogonal()*4.
		var n:=floori(a.distance_to(b)/65.)
		for j in n:
			var pt:=a.lerp(b,(j+.5)/n)
			draw_polyline(PackedVector2Array([pt-dir*3.+side,pt+dir*2.,pt-dir*3.-side]),INK,2.1,true)

func _badges()->void:
	pin_hits.clear()
	var taken:Array[Vector2]=[]
	var start:=_screen(_flat(here))
	taken.append(start)
	var badges:=[]
	var dots:=[]
	# Reserve the first free slot for the selection. Multiple jobs can
	# share an address. Each has its own numbered marker and leader.
	for n in range(-1,pages[tab].size()):
		if n==index and index>=0:continue
		if n==-1 and not waypoint.is_finite():continue
		var id:=index if n==-1 else n
		var door:=_screen(_flat(waypoint if n==-1 else pages[tab][n].spot))
		if not FIELD.grow(9.).has_point(door) or (tab==1 and id!=index and door.y>632.):continue
		if tab==1 and n>=0 and (id<top or id>=top+MAX_ROWS):
			dots.append([door,id])
			continue
		var place:=door
		var ok:=false
		for k in 65:
			var ring:=ceili(float(k)/8.)
			var delta:=Vector2.UP.rotated(PI*.25*k)*47.*ring
			place=door+delta
			if not FIELD.grow(-21.).has_point(place) or place.y>(545. if tab==GEAR else 623.) or (place.x<93. and place.y>408.):continue
			if (place.x<298. and place.y<111.) or (place.x>690. and place.y<86.):continue
			ok=true
			for prior:Vector2 in taken:
				if prior.distance_squared_to(place)<34.*34.:
					ok=false
					break
			if ok:break
		if not ok:continue
		taken.append(place)
		pin_hits.append([place,id])
		if place!=door:
			draw_line(door,place,INK,4.,true)
			draw_line(door,place,COLORS[tab],1.5,true)
			draw_circle(door,3.,COLORS[tab])
		badges.append([place,id])
	for pair:Array in dots:
		var door:Vector2=pair[0]
		var dim:=false
		for point:Vector2 in taken:
			if point.distance_squared_to(door)<28.*28.:
				dim=true
				break
		if dim:continue
		pin_hits.append([door,pair[1]])
		draw_circle(door,7.,INK,true,-1,true)
		draw_circle(door,5.,MINT,true,-1,true)
		if over==pair[1]:draw_circle(door,11.,PAPER,false,1.5,true)
	for pair:Array in badges:
		var p:Vector2=pair[0]
		var id:int=pair[1]
		var chosen:=id==index
		var ink:Color=COLORS[tab] if chosen else Color("16253d")
		if chosen or (id>=0 and id==over):draw_circle(p,20.,PAPER,false,2.,true)
		draw_circle(p,17.,INK,true,-1,true)
		draw_circle(p,15.,ink,true,-1,true)
		draw_circle(p,15.,COLORS[tab],false,1.7,true)
		if id>=0:
			_center(p+Vector2.DOWN*6.,27.,str(id+1),19,INK if chosen else PAPER,T.NARROW)
		else:
			draw_circle(p,7.,INK,false,3.,true)
			draw_circle(p,2.,INK)
	if free_point.is_finite():
		var pin:=_screen(free_point)
		for dir:Vector2 in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
			draw_line(pin+dir*7.,pin+dir*16.,PAPER,2.,true)
	var driver:Node3D=g.current_car if g.current_car else g.player
	draw_circle(start,18.,Color("0a1125d0"),true,-1,true)
	draw_circle(start,17.,MINT,false,2.,true)
	var arrow:=PackedVector2Array()
	for v:Vector2 in [Vector2(0,-13),Vector2(9,10),Vector2(0,5),Vector2(-9,10)]:
		arrow.append(start+v.rotated(-driver.rotation.y))
	draw_colored_polygon(arrow,PAPER)
	draw_colored_polygon(PackedVector2Array([arrow[0],arrow[1],arrow[2]]),MINT)
	if over>=0 and over<pages[tab].size() and FIELD.has_point(cursor):
		var title:String=pages[tab][over].title
		var width:=minf(263.,T.BOLD.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+32.)
		var pos:=Vector2(clampf(cursor.x-width*.5,14.,FIELD.end.x-width-14.),maxf(14.,cursor.y-61.))
		_box(Rect2(pos,Vector2(width,36.)),INK,10,1,COLORS[tab])
		_center(pos+Vector2(width*.5,24.),width-16.,title,18,PAPER)

func _compass()->void:
	_box(Rect2(22,21,257,68),Color("0c1426f5"),13,1,Color("586887"))
	var p:=Vector2(58,56)
	draw_circle(p,23.,MINT,false,1.2,true)
	_center(p+Vector2.DOWN*5.,25.,"N",17,PAPER)
	draw_colored_polygon(PackedVector2Array([p-Vector2(0,29),p-Vector2(6,16),p-Vector2(-6,16)]),MINT)
	_word(97,48,167,"YOU ARE HERE",14,MINT,T.BOLD)
	_word(97,73,164,g.city.district_name(here),20,PAPER,T.BOLD)
	for btn:Rect2 in [IN,OUT,CENTER,OVERVIEW]:
		_box(btn,Color("0b1528f5"),12,1,Color("576c86"))
	for btn:Rect2 in [IN,OUT]:
		var at:=btn.get_center()
		draw_line(at-Vector2.RIGHT*9.,at+Vector2.RIGHT*9.,PAPER,2.5,true)
		if btn==IN:draw_line(at-Vector2.DOWN*9.,at+Vector2.DOWN*9.,PAPER,2.5,true)
	var eye:=CENTER.get_center()
	draw_circle(eye,8.,MINT,false,2.,true)
	draw_circle(eye,3.,MINT)
	for dir:Vector2 in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
		draw_line(eye+dir*8.,eye+dir*12.,MINT,2.,true)
	var all:=OVERVIEW.get_center()
	for i in 4:
		var a:=Vector2.RIGHT.rotated(i*PI*.5)
		var b:=a.orthogonal()
		draw_polyline(PackedVector2Array([all+a*4.+b*10.,all+a*10.+b*10.,all+a*10.+b*4.]),PAPER,2.4,true)
	var yards:=10. if zoom>=3. else 20. if zoom>=1.5 else 50. if zoom>=.72 else 100.
	var length:=yards*Units.METRES_PER_YARD*zoom
	_box(Rect2(688,24,145,37),Color("0c1426ef"),9)
	draw_line(Vector2(700,44),Vector2(700+length,44),PAPER,2.,true)
	for side in [0.,length]:
		draw_line(Vector2(700+side,39),Vector2(700+side,45),PAPER,2.,true)
	_word(708+length,48,120.-length,"%d yd"%int(yards),16,PAPER,T.BOLD)
	if tab==GEAR and index>=0 and index<pages[tab].size():
		var kind:String=pages[tab][index].gear
		var kit:Dictionary=g.wallet.SPECIALS[kind]
		var owned:bool=g.wallet.has_kit(kind)
		_box(Rect2(82,568,751,71),Color("0c1426f5"),14,1,COLORS[tab])
		_word(102,595,456,"INSTALLED" if owned else "PERMANENT UPGRADE   /   "+g.wallet.dollars(kit.cost),17,COLORS[tab],T.BOLD)
		_word(560,595,254,"CASH   "+g.wallet.dollars(g.wallet.balance),17,MINT,T.BOLD,HORIZONTAL_ALIGNMENT_RIGHT)
		_word(102,622,710,kit.effect,19,PAPER,T.BOLD)
	_box(Rect2(23,647,810,55),Color("0c1426f5"),14,1,Color("556c82"))
	draw_circle(Vector2(52,675),7.,COLORS[tab])
	var label:=nameplate
	var text:=("ROUTE TO NEAREST STREET" if partial else "PREVIEW" if wait_route>0. else "BY CAR" if g.current_car else "ON FOOT")
	if holding:
		label="Put "+Book.title(logbook.active)+" on hold?"
		text="SAVE CHECKPOINT"
	elif waypoint.is_finite():text+="    /    "+Units.distance(distance)
	else:text="NO ROUTE"
	_word(72,682,433,label,24,PAPER,T.BOLD)
	_word(515,681,297,text,17,MINT if not partial else Color("ffb2a4"),T.BOLD,HORIZONTAL_ALIGNMENT_RIGHT)

func _side()->void:
	draw_rect(PANEL,Color("0c1426"))
	draw_rect(Rect2(856,0,1,720),Color("64809b"))
	_word(882,61,209,"GAS CITY",49,PAPER,T.HEAD)
	_word(1077,56,118,"ISLAND MAP",17,MINT,T.BOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	_box(CLOSE,Color("253652"),22)
	for side:float in [-1.,1.]:
		var axis:=Vector2(side,1)*8.
		draw_line(CLOSE.get_center()-axis,CLOSE.get_center()+axis,PAPER,2.25,true)
	_box(TABS,Color("17253d"),13)
	for i in TAGS.size():
		var x:=TABS.position.x+TAB_WIDTH*i
		if i==tab:_box(Rect2(x+3,86,TAB_WIDTH-6,42),COLORS[tab],11)
		_center(Vector2(x+TAB_WIDTH*.5,113.),TAB_WIDTH-10.,TAGS[i]+"  "+str(pages[i].size()),16,INK if i==tab else SOFT)
	var count:int=pages[tab].size()
	for i in range(top,mini(top+MAX_ROWS,count)):
		var data:Dictionary=pages[tab][i]
		var y:=LIST.position.y+(i-top)*64.
		var sel:=i==index
		var hue:Color=COLORS[tab] if sel else SOFT
		if sel:_box(Rect2(LIST.position.x,y,LIST.size.x,61),Color("20334f"),11,1,hue)
		elif i+1!=index:draw_rect(Rect2(895,y+62,341,1),Color("263752"))
		var pt:=Vector2(906,y+30)
		draw_circle(pt,15.,hue,sel,-1. if sel else 1.5,true)
		_center(pt+Vector2.DOWN*6.,26.,str(i+1),19,INK if sel else PAPER,T.NARROW)
		_word(936,y+27,222,data.title,21,PAPER,T.BOLD)
		_word(936,y+48,270,data.detail,14,hue,T.BOLD)
		_word(1159,y+27,75,Units.distance(data.gap),16,hue,T.BOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	if count>MAX_ROWS:
		var h:=380.*MAX_ROWS/count
		_box(Rect2(1261,148,3,380),Color("263752"),2)
		_box(Rect2(1261,148+(380.-h)*top/(count-MAX_ROWS),3,h),COLORS[tab],2)
	_box(SET,COLORS[tab] if waypoint.is_finite() else SOFT,12)
	var verb:="Confirm switch" if holding else "Hold job + GPS" if _needs_hold() else "Set GPS"
	_center(SET.get_center()+Vector2.DOWN*7.,218.,("[A]   " if pad else "[Enter]   ")+verb,21,INK)
	_box(CLEAR,Color("20334f"),12)
	_center(CLEAR.get_center()+Vector2.DOWN*6.,106.,"[Y]  Clear" if pad else "[Del]  Clear",18,PAPER)
	_box(MORE,Color("19273f"),12)
	_center(MORE.get_center()+Vector2.DOWN*6.,350.,("[X]" if pad else "[F]")+"    Directory, activities & archives",18,PAPER)
	_center(Vector2(1066,679),369.,"D-pad   Browse     L   Pan     R   Zoom" if pad else "Arrows   Browse     WASD   Pan     + / –   Zoom",16,SOFT)
	_center(Vector2(1066,702),370.,"R3   Island     Back   Phone     B   Close" if pad else "End   Island     Tab   Phone     Esc   Close",16,SOFT)
