extends RefCounted

const T:=preload("res://scripts/air_type.gd")
const Shop:=preload("res://scripts/shopfront_set.gd")
const Book:=preload("res://scripts/episodes.gd")
const Jobs:=preload("res://scripts/story_change.gd")
const Oven:=preload("res://scripts/dutch_oven.gd")
const PRICES:=[5,12,18,7]
const PLATES:={
	"pizza":["Pepperoni slice","Deep Dish Charge","The Big Rear Deal","Bean paste"],
	"coffee":["Short & windy","Bean macchiato","Double shot in the dark","Bean paste"],
	"deli":["The silent six-inch","Pastrami on wry","The Subwoofer","Bean paste"],
	"bell":["Bean burrito","Crunchwrap","The Bell Tolls for Thee","Bean paste"],
	"castle":["Silent slider","Double trouble","The Royal Flush","Bean paste"],
	"oven":["Chili cup","The Comforter","Dutch Oven for Two","Bean paste"]
}
const ORDER_LINES:={
	"coffee":["One short and windy. That was the cup, by the way.","We grind the beans. You do the rest.","Double shot. Keep both hands on the seat."],
	"deli":["One silent six-inch. No promises on the way out.","Pastrami on wry. I put the mustard on the upwind side.","One Subwoofer. Yours goes all the way down to brown."],
	"bell":["One bean burrito. Point the open end away from town.","One Crunchwrap. That second crunch is between you and your pants.","You’ll know when the bell tolls. So will everyone else."],
	"castle":["Silent slider. You’ll hear from it later.","Double trouble. One for each cheek.","One Royal Flush. Hold the handle down."],
	"oven":["I left room for cheese. You’ve got the cutting part covered.","One Comforter. Tuck the edges in tight.","Dutch Oven for Two. Which one of you gets the blanket?"],
	"visit":["Order up! That was the quiet one.","Order up! The burp comes out of the other end.","Order up! One in the tank, one in your pants."]
}
const PASTE_LINE:="Bean paste to go. Don’t put it in your back pocket."
const SHOP_LINES:={
	"hat":"A little snug. You’ll thank me at liftoff.",
	"shirt":"The shirt’s breathable. Give it a fighting chance.",
	"shades":"These won’t fog up till your third fart.",
	"blaster":"It has a safety catch. How about you?"
}
const COPY:={
	"pizza":["SLICES","PANS","COMBOS","SIDES","DRINKS"],
	"coffee":["COFFEE","ICED","MILK","CAKES","EXTRAS"],
	"deli":["BREAD","CHEESE","MEATS","PICKLES","SIDES"],
	"laundry":["WASH","DRY","PRESS","TAILOR","CARE"],
	"tower":["GUESTS","OFFICES","LIFT","FLOORS","VISITS"],
	"castle":["SLIDERS","FRIES","COMBOS","SHAKES","EXTRAS"],
	"oven":["CHILI","DESSERT","SPECIALS","SIDES","TAKEOUT"],
	"bell":["TACOS","NACHOS","COMBOS","BURRITOS","DRINKS"],
	"tailor":["HEMS","REPAIRS","CUSTOM","DYE","DRY CLEAN"],
	"pranks":["POP","TOOT","THE RACK","HISS","HONK"],
	"tickets":["CITY","COAST","DEPARTURES","MARINA","RIVER"]
}
var g:Node3D
var registry:=preload("res://scripts/addresses.gd").new()
var windows:=preload("res://scripts/shop_rows.gd").new()
var passage:=preload("res://scripts/threshold.gd").new()
var latch:=Vector3.INF
var lift:=preload("res://scripts/elevator.gd").new()
var rewards:=preload("res://scripts/deli_rewards.gd").new()
var visit:=preload("res://scripts/visiting.gd").new()
var home:=preload("res://scripts/bungalow.gd").new()
var wardrobe:=preload("res://scripts/wardrobe.gd").new()
var inside:=false
var active:Dictionary={}
var operating:Dictionary={}
var nearby:Dictionary={}
var kitchen:=preload("res://scripts/kitchen.gd").new()
var room:=Node3D.new()
var walls:MeshInstance3D
var display:MeshInstance3D
var tumble:Node3D
var clerk:Node3D
var team:={}
var boards:Array[Label3D]=[]
const LISTS:={
	"pizza":["Pepperoni  5|Cheese  5|Sausage  5|Veggie  5|Chili  5","Deep dish|Charge  12|Red sauce|Extra cheese|Hot peppers","Big Rear|Deal  18|Large pie|Extra gas|Free paste","Breadsticks|Garlic knots|Bean paste  7|Marinara|Ranch","Cola  2|Orange  2|Lemon  2|Root beer|Iced tea"],
	"coffee":["Short  5|Tall  7|Dark  8|Double  9|Triple  10","Cold brew|Iced mocha|Flat white|Latte|Frosty","Oat|Almond|Soy|Whole|Bean","Air biscuit|Windmill|Muffin|Eclair|Toot tart","Cream|Foam|Bean dust|Syrup|Paste  7"],
	"deli":["White|Wheat|Wry|Hoagie|Hero","Gouda|Swiss|Provolone|Brie|Cheddar","Salami|Mortadella|Ham|Pastrami|Roast beef","Dill|Sour|Pickled egg|Relish|Sauce","Slaw|Potatoes|Olives|Beans|Paste  7"],
	"laundry":["Cold|Warm|Hot|Extra hot|Run","Silk|Wool|Socks|Trousers|Underwear","Shirts|Pants|Pleats|Kilts|Curtains","Patch|Resize|Button|Hem|Zip","Fold|Fluff|Steam|Seal|Apologize"],
	"tower":["Sign in|Badge|Day pass|Catering|Lobby","Leasing|Staff|Payroll|Accounts|Insurance","Going up|Hold door|Stand back|No beans|Thank you","Atrium|Press|Trading|The board|Roof","Monday|To Friday|Nine to five|Bring ID|No gas"],
	"bell":["Soft shell  4|Crunchy  5|Fiesta  6|Extra salsa|Fire sauce","Cheese  4|Loaded  7|Extra beans|Guac  2|Pico  1","Crunchwrap|Bean bowl|Chalupa|Hot combo|Soda","Bean  5|Baja  8|Grande  9|Supreme  10|Paste  7","Cola  2|Freeze  4|Orange  2|Lemon  2|Baja  3"],
	"castle":["Single  5|Double  12|Triple  16|Pickles|Onions","Small  2|Medium  3|Large  4|Garlic  1|Ranch  1","Royal  18|Family|Classic|Extra fries|Sauce","Vanilla  5|Chocolate  6|Banana  5|Strawberry|Caramel","Paste  7|Ketchup|Hot sauce|Malt  2|Mayo"],
	"oven":["Cup  5|Bowl  8|Pot  10|Extra heat|Jalapeño","Pie  4|Pudding  6|Gelato  8|Brownie  5|Coffee  3","Comforter|Chili|Two for 18|Lunch|Dinner","Corn  2|Mac  3|Beans  2|Slaw  2|Bread  1","Tub  8|Paste  7|Combo  12|Couples  18|Lids  1"]
}
var items:Array[Label3D]=[]
var till:Label3D
var crest:Label3D
var overlay:=CanvasLayer.new()
var counter:Panel
var bar:Panel
var title:Label
var prices:Label
var footer:Label
var feedback:Label
var category:Label
var rows:Array=[]
var current:=0
var catalog:=[]
var entry_delay:=.0
var before:=Transform3D.IDENTITY
var old_cam:=Transform3D.IDENTITY
var old_fov:=65.
var old_near:=.05
var on_floor:=Vector3.ZERO
var delay:=.0
var prepared:=false
var duty:=.0
var phase:=.0
var door_prompt:Panel
var directions:Label
var walking:=Vector2.ZERO
var release_door:=Vector3.INF
var crossing:=false
var took_step:=false
var normal:=Vector3.BACK
var turn:=.0
var peek:=.0
var looking:=false

func setup(host:Node3D)->void:
	g=host
	wardrobe.setup(g)
	room.name="CounterService"
	room.hide()
	g.add_child(room)
	overlay.layer=57
	overlay.hide()
	g.add_child(overlay)
	_draw_menu()
	g.add_child(home)
	home.setup(self)
	registry.build(g)
	windows.setup(g.city,registry)
	visit.setup(self)
	lift.setup(self)
	passage.setup(self)
	g.art.street_cast.doorway=passage
	door_prompt=T.frame(g.game_interface.gameplay,Rect2(350,526,580,44),Color("0b1022f1"),12,1,T.MINT)
	directions=T.label(door_prompt,"",Rect2(7,0,566,44),18,T.PAPER,T.BOLD,HORIZONTAL_ALIGNMENT_CENTER)
	door_prompt.hide()

func _tag(pos:Vector3,width:float,size:float)->Label3D:
	var lab:=Label3D.new()
	lab.font=T.NARROW
	lab.font_size=80
	lab.pixel_size=size/80.
	lab.modulate=T.PAPER
	lab.outline_size=0
	lab.position=pos
	lab.set_meta("width",width)
	lab.set_meta("height",size)
	lab.double_sided=false
	lab.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	room.add_child(lab)
	return lab

func _mark(lab:Label3D,words:String)->void:
	lab.text=words
	lab.pixel_size=minf(lab.get_meta("height")/80.,lab.get_meta("width")/maxf(1.,lab.font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,80).x))

# Keep the display panes instanced citywide. Only the pair on the
# occupied lot give way to a transparent view into the furnished room.
var glazing:Node3D
var active_window:=Vector2(-10000.,-10000.)

func _glaze()->void:
	var at:=Vector2(-10000.,-10000.)
	if glazing.is_visible_in_tree():
		var p:=glazing.global_position
		at=Vector2(p.x,p.z)
	if at==active_window or not is_instance_valid(g.city):return
	active_window=at
	for mat:ShaderMaterial in g.city.shop_glass:mat.set_shader_parameter("live_window",at)

func _prepare()->void:
	if prepared:return
	prepared=true
	glazing=Node3D.new()
	glazing.name="FrontWindows"
	glazing.position=Vector3(.0,1.32,4.514)
	room.add_child(glazing)
	var pane:=QuadMesh.new()
	pane.size=Vector2(3.2,1.69)
	var glass:=ShaderMaterial.new()
	glass.shader=preload("res://scripts/counter_glass.gdshader")
	pane.material=glass
	for side in [-1.,1.]:
		var window:=MeshInstance3D.new()
		window.mesh=pane
		window.position.x=2.6*side
		window.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glazing.add_child(window)
	glazing.visibility_changed.connect(_glaze)
	walls=MeshInstance3D.new()
	display=MeshInstance3D.new()
	room.add_child(walls)
	var finish:=ShaderMaterial.new()
	finish.shader=preload("res://scripts/room_finish.gdshader")
	preload("res://scripts/interior_finishes.gd").dress(finish)
	walls.material_override=finish
	for j in 5:boards.append(_tag(Vector3((j-2)*1.13,1.851,-2.283),.923,.214))
	for j in 5:
		for i in 5:items.append(_tag(Vector3((j-2)*1.13,1.666-.124*i,-2.284),.891,.101))
	crest=_tag(Vector3(0,.748,.413),1.315,.182)
	till=_tag(Vector3(.914,1.38,.063),.447,.087)
	till.modulate=T.MINT
	for x in [-1.43,1.43]:
		var source:=OmniLight3D.new()
		source.omni_range=4.84
		source.light_energy=.97
		source.light_specular=.29
		source.light_color=Color("ffede1")
		source.position=Vector3(x,2.08,.83)
		room.add_child(source)
	var keylight:=OmniLight3D.new()
	keylight.position=Vector3(.1,1.83,-.18)
	keylight.light_color=Color("ffdbb4")
	keylight.omni_range=2.35
	keylight.light_energy=.74
	keylight.light_specular=.26
	room.add_child(keylight)
	room.add_child(display)
	display.material_override=g.pranks.finish
	display.position=Vector3(-.292,1.34,.163)

func _stock(shop:Dictionary)->void:
	if shop.kind=="visit":
		room.hide()
		home.hide()
		windows.install(shop)
		visit.stock(self,shop)
		windows.reveal(shop,visit)
		return
	windows.shut()
	visit.close()
	if shop.kind=="home":
		room.hide()
		home.show_room()
		return
	home.hide()
	_prepare()
	room.transform=shop.lot.transform
	var dill=g.city.shopfronts.dill
	dill.tray(room,shop.kind=="deli")
	kitchen.stock(room,shop.kind)
	if shop.kind=="deli":rewards.stock(dill.service,walls.material_override,g.campaign.logbook.done)
	glazing.visible=shop.style!=17
	_glaze()
	preload("res://scripts/interior_finishes.gd").tune(walls.material_override,hash(shop.step),Shop.PAINT[shop.style])
	walls.mesh=g.city.shopfronts.suite(shop.style,shop.step)
	preload("res://scripts/interior_finishes.gd").contacts(walls.material_override,walls.mesh.get_meta("footprints"))
	if shop.kind=="laundry" and not tumble:tumble=preload("res://scripts/shift_props.gd").moving_loads(room,walls.material_override)
	if tumble:tumble.visible=shop.kind=="laundry"
	for i in 5:_mark(boards[i],COPY[shop.kind][i])
	for i in items.size():
		items[i].visible=shop.kind in LISTS
		if items[i].visible:_mark(items[i],LISTS[shop.kind][i/5].split("|")[i%5].to_upper())
	_mark(till,"ORDER HERE" if shop.kind in PLATES else "WELCOME")
	_mark(crest,shop.title)
	if clerk:clerk.hide()
	var avatar:int={"laundry":7,"coffee":9,"tower":2,"deli":5,"bell":4,"castle":3,"pizza":5,"tailor":1,"pranks":6,"oven":10,"tickets":8}[shop.kind]
	if shop.kind in ["bell","castle","pizza"]:avatar=posmod(hash(shop.step),12)
	if not team.has(avatar):
		clerk=Node3D.new()
		room.add_child(clerk)
		clerk.position=Vector3(.07,.16,-1.)
		clerk.rotation.y=PI
		g.art.person(clerk,Shop.PAINT[shop.style],avatar)
		g.art.pause_when_hidden(clerk)
		team[avatar]=clerk
	else:
		clerk=team[avatar]
		clerk.show()
	clerk.get_meta("clothing").set_shader_parameter("jacket",Shop.PAINT[shop.style])
	display.visible=shop.kind=="pranks"
	if display.visible:display.mesh=g.pranks.model(1)
	room.show()

func _draw_menu()->void:
	bar=T.frame(overlay,Rect2(279,640,722,49),Color("0c1222ef"),10)
	footer=T.label(bar,"",Rect2(12,0,698,49),19,T.PAPER,T.BOLD,HORIZONTAL_ALIGNMENT_CENTER)
	counter=T.frame(overlay,Rect2(799,84,438,534),Color("0b1022f8"),16,1,Color("576174"))
	T.frame(counter,Rect2(23,19,36,4),T.SUN,2)
	category=T.label(counter,"",Rect2(68,6,345,27),15,T.MINT,T.BOLD)
	title=T.label(counter,"",Rect2(22,28,396,57),40,T.PAPER,T.HEAD)
	prices=T.label(counter,"",Rect2(24,84,392,28),18,T.SUN,T.BOLD)
	for i in 6:
		var line:=T.frame(counter,Rect2(17,128+i*51,404,46),Color("202738"),7)
		var nameplate:=T.label(line,"",Rect2(14,0,272,46),20,T.PAPER,T.BOLD)
		var cost:=T.label(line,"",Rect2(280,0,110,46),18,T.PAPER,T.NARROW,HORIZONTAL_ALIGNMENT_RIGHT)
		rows.append([line,nameplate,cost])
	feedback=T.label(counter,"",Rect2(24,439,391,81),18,Color("c8d5e6"),T.BODY)
	feedback.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	counter.hide()

func _on_street()->bool:
	if not g.campaign.live or g.current_car or g.jump_time>0. or inside:return false
	if g.lunch.active or g.boxing.rival or g.campaign.race.active:return false
	# Let the player shop on an untimed story walk too. Starting a new
	# mission at a cashier still requires an available phone slot.
	if g.campaign.shifts.active:return true
	if g.campaign.logbook.active in ["buns","wedding"]:return g.wedding.active and g.wedding.ending=="" and not g.wedding.ui.completed
	if g.campaign.logbook.active=="classic":return g.delivery_time<=0.
	return g.street_guide.open_road(g) and g.campaign.logbook.active==""

func _near()->Dictionary:
	if not _on_street():return {}
	var shop:=registry.find(g.player.position,g.campaign.shifts.venue if g.campaign.shifts.active else {})
	if shop.get("kind","")=="home" and g.campaign.logbook.active!="":return {}
	return shop

func _delivery_waiting()->bool:
	if g.delivery_time>0. or g.wedding.active:return false
	if g.mission==10:return g.replay_delivery>=0 and g.inspection_time<=0.
	return g.ROUTES.has(g.mission)

func _delivery_key()->String:
	return "[X / Square]" if g.using_pad else "[Q]"

func caption()->String:
	if _delivery_waiting():
		if g.current_car:
			# Match the curb range used by refill(), even when gas is full.
			for door:Vector3 in g.city.castle_stops:
				if g.current_car.position.distance_squared_to(door)<100.:
					return "SLIDER PALACE    /    %s   Start delivery    •    No purchase needed"%_delivery_key()
		elif nearby.get("kind")=="castle":
			return "Delivery    •    Press %s in a car at this curb, even with a full tank"%_delivery_key()
	if nearby.is_empty():return ""
	if nearby.kind=="visit":
		var offer:String=Book.title("pest") if nearby.title==Book.INFO.pest.place else nearby.trade
		return "%s    /    Walk in    •    %s"%[nearby.title,offer]
	var desc:String={"home":"Your house","laundry":"Laundromat","coffee":"Coffee bar","tower":"Tower lobby","deli":"Menu + jobs","pizza":"Order food","bell":"Order food","castle":"Order food","tailor":"Wardrobe","pranks":"Prank shop","oven":"Menu + jobs","tickets":"Enter races"}[nearby.kind]
	return "%s    /    Walk in    •    %s"%[nearby.title,desc]

func outside(dt:float)->void:
	g.city.shopfronts.dill.tick(dt)
	passage.finish()
	if latch.is_finite() and Vector2(g.player.position.x-latch.x,g.player.position.z-latch.z).length_squared()>4.84:latch=Vector3.INF
	var lead:=Vector3.ZERO
	if g.current_car:
		# Slow approaches need less lead, so creeping at a light does not
		# repeatedly install and retire a whole block of window displays.
		lead=g.island_traffic.ahead.limit_length(g.island_traffic.velocity.length()*1.75)
	windows.update(g.player.position,operating,lead)
	if not g.campaign.live:return
	crossing=false
	if release_door.is_finite():
		var offset:Vector3=g.player.position-release_door
		if walking.length_squared()<.02 or offset.x*offset.x+offset.z*offset.z>2.3:release_door=Vector3.INF
	nearby=_near()
	if g.pursuit.active or g.heat>0. or g.pursuit.pending>0.:nearby={}
	g.carts.update(g,dt)
	var prompt:String=g.carts.prompt(g.using_pad)
	if prompt.is_empty():prompt=g.midway.crowd.prompt()
	if prompt.is_empty():prompt=caption()
	door_prompt.visible=not prompt.is_empty()
	if door_prompt.visible:
		directions.text=prompt
		T.fit(directions,18,556.)
	if not operating.is_empty() and operating!=nearby:
		var leaf:Node3D=operating.door
		leaf.rotation.y=move_toward(leaf.rotation.y,0.,dt*4.)
		if leaf.rotation.y<=.001:
			operating={}
			room.hide()
			home.hide()
			windows.shut()
			visit.close()
	if not nearby.is_empty():
		if operating.is_empty():
			operating=nearby
			_stock(operating)
		if nearby==operating:
			var leaf:Node3D=operating.door
			var out:Vector3=nearby.get("normal",Vector3.BACK)
			var gap:Vector3=g.player.position-nearby.step
			var intent:=Vector3(walking.x,0,walking.y)
			var depth:=gap.dot(out)
			if intent.dot(out)<-.19:latch=Vector3.INF
			leaf.rotation.y=move_toward(leaf.rotation.y,.0 if latch==nearby.step else PI*.49,dt*5.9)
			# Reopening a latched door reuses the stocked room and its host.
			if nearby.kind=="visit" and leaf.rotation.y>.001 and not visit.visible:
				visit.show()
				windows.reveal(nearby,visit)
			# Crossing the sill requires deliberate inward travel. Sidewalk
			# traffic, spawn points and backing out never trigger entry.
			crossing=release_door!=nearby.step and intent.dot(out)<-.19 and absf(out.cross(gap).y)<.644 and depth<-.486 and leaf.rotation.y>.75
	windows.peek(visit)

func walk_in()->void:
	if not crossing:return
	crossing=false
	if g.campaign.frozen() or g.wrecks.dead or g.paused or g.game_interface.choice_overlay.visible:return
	enter(true)

# Only E / Triangle competes with boarding. Walking through the sill
# and the dedicated shop action still go straight to the counter.
func facing_vehicle(car:Node3D)->bool:
	if not car:return false
	var offset:Vector3=car.position-g.player.position
	offset.y=0.
	return -g.player.basis.z.dot(offset.normalized())>.5

func enter(walked:=false,check_vehicle:=false)->bool:
	passage.finish()
	if inside:return false
	var shop:=_near()
	if shop.is_empty():return false
	if check_vehicle and facing_vehicle(g.nearby_car()):return false
	var reason:=Jobs.blocking(g)
	if reason!="":
		g.message(reason,2.)
		return true
	if not operating.is_empty() and operating!=shop:operating.door.rotation.y=0.
	operating=shop
	active=shop
	_stock(shop)
	windows.shut()
	if shop.kind=="visit":visit.enter_room(self)
	inside=true
	var angle:float=shop.door.rotation.y
	latch=Vector3.INF
	shop.door.rotation.y=0.
	normal=shop.get("normal",Vector3.BACK)
	took_step=walked
	turn=.0
	peek=.0
	looking=false
	before=g.player.transform
	old_cam=g.camera.transform
	old_fov=g.camera.fov
	old_near=g.camera.near
	g.camera.near=.033
	g.pranks.clear()
	g.street_guide.cancel()
	g.reset_jump()
	g.game_interface.gameplay.hide()
	g.campaign.layer.hide()
	if g.city.rain_sheets:g.city.rain_sheets.hide()
	g.sound.suspend()
	g.sound.rain(false,false,true)
	g.sound.cue(true)
	overlay.show()
	counter.hide()
	current=0
	duty=.0
	phase=.0
	entry_delay=.055 if walked else .25
	on_floor=Vector3(0,0,2.146 if shop.kind=="visit" else 2.641)
	var floor_root:Node3D=visit if shop.kind=="visit" else room
	g.player.position=floor_root.transform*on_floor
	g.player.rotation.y=floor_root.rotation.y
	if shop.kind=="home":home.enter()
	elif g.campaign.shifts.active:g.campaign.shifts.take_floor()
	lift.begin(shop)
	tick(.0)
	g.player.reset_physics_interpolation()
	g.camera.reset_physics_interpolation()
	passage.queue(shop,true,angle)
	return true

func leave()->void:
	passage.finish()
	if not inside:return
	lift.close()
	if active.get("kind")=="deli":rewards.reset()
	if home.here:home.leave()
	inside=false
	if active.kind=="visit":
		if home.music_open:
			home.deck.close()
			home._return_record()
		visit.panel.hide()
		visit.leave_room(self)
		windows.reveal(active,visit)
	active.door.rotation.y=PI*.49
	g.player.visible=true
	counter.hide()
	overlay.hide()
	wardrobe.wear()
	g.player.transform=before
	release_door=active.step
	if took_step or active.kind=="visit":
		var home:Vector3=active.step
		home.y=before.origin.y
		if active.kind=="visit":
			g.terrain.poses.erase(g.player)
			home.y=.0
		if g.city.clear_at(home,.42):g.player.position=home
		if active.kind=="visit" and not g.terrain.planar:g.terrain.place(g.player)
		g.player.rotation.y=atan2(-normal.x,-normal.z)
	g.reset_jump()
	g.camera.transform=old_cam
	g.camera.fov=old_fov
	g.camera.near=old_near
	g.camera.make_current()
	g.player.reset_physics_interpolation()
	g.camera.reset_physics_interpolation()
	g.game_interface.gameplay.show()
	g.campaign.layer.show()
	if g.city.rain_sheets:g.city.rain_sheets.visible=g.city.wet
	g.update_hud()
	passage.queue(active,false,.0)
	active={}
	g.sound.cue(false)

func _step(input:Vector2,dt:float,pace:=2.58)->void:
	passage.finish()
	if active.get("kind")=="visit":
		visit.step(self,input,dt,pace)
		return
	var motion:=Vector3(input.x,0,input.y)*dt*pace
	var prev:=on_floor
	on_floor+=motion
	on_floor.x=clampf(on_floor.x,-1.89,1.89)
	on_floor.z=clampf(on_floor.z,.865,3.28 if g.campaign.shifts.playing else 3.766)
	if on_floor.z>3.71 and input.y>.1 and absf(on_floor.x)<.721:
		leave()
		return
	if motion.length_squared()>.000001:
		g.player.rotation.y=lerp_angle(g.player.rotation.y,room.rotation.y+atan2(-input.x,-input.y),minf(1.,dt*14.))
	g.runner.resolve(motion,on_floor-prev,.139,maxf(dt,.0001))
	g.art.animate(g.player,g.runner.speed/g.runner.RUN)
	g.player.get_meta("cartoon_hero").position.y=.143
	if g.runner.contact:g.footstep_audio.contact(1,g.runner.speed,g.runner.left,.0)
	g.player.position=room.transform*on_floor

func _orbit(dt:float)->void:
	var stick:=Vector2(g.axis(JOY_AXIS_RIGHT_X),g.axis(JOY_AXIS_RIGHT_Y)).limit_length()
	if not stick.is_zero_approx():_look(stick*dt*2.43)

func _look(amount:Vector2)->void:
	turn=wrapf(turn-amount.x,-PI,PI)
	peek=clampf(peek+amount.y*.66,-.42,.57)
	looking=true

# Shorten the boom against the walls, shelving and counter before it
# crosses them. Very close to a wall the view moves to eye height.
func _camera()->void:
	if active.kind=="deli" and rewards.close_up:
		if looking or axes().length_squared()>.004:rewards.close_up=false
		elif rewards.detail(g.camera,room):
			lift.tip.hide()
			g.player.visible=false
			return
	var target:=on_floor+Vector3.UP*1.31
	var boom:=Vector3(.51,.623,2.48).rotated(Vector3.RIGHT,-peek).rotated(Vector3.UP,turn)
	var fraction:=1.
	for i in 3:
		if absf(boom[i])<.0001:continue
		var bound:float=Vector3(2.81,2.154,3.941 if active.kind=="deli" else 4.157)[i] if boom[i]>.0 else Vector3(-2.81,.612,.481)[i]
		fraction=minf(fraction,(bound-target[i])/boom[i])
	var near_cam:=fraction<.32
	var eye:=on_floor+Vector3.UP*1.565 if near_cam else target+boom*fraction+Vector3.RIGHT*maxf(.0,.6-fraction)*1.68
	var ray:=Vector3.FORWARD.rotated(Vector3.RIGHT,-peek-.158).rotated(Vector3.UP,turn)
	if not near_cam:ray=(target+ray*.764-eye).normalized()
	g.player.visible=not near_cam
	g.camera.fov=67.
	g.camera.transform=room.transform*Transform3D(Basis.IDENTITY,eye).looking_at(eye+ray)

func axes()->Vector2:
	return Vector2(float(g.pressed(KEY_D))-float(g.pressed(KEY_A))+g.axis(JOY_AXIS_LEFT_X),float(g.pressed(KEY_S))-float(g.pressed(KEY_W))+g.axis(JOY_AXIS_LEFT_Y)).limit_length()

func tick(dt:float)->void:
	passage.finish()
	if lift.tick(dt):return
	if active.get("kind")=="visit":
		visit.tick(self,dt)
		return
	if home.here:
		home.tick(dt)
		return
	if tumble and tumble.visible and not g.campaign.shifts.paused:
		var i:=0
		for drum:Node3D in tumble.get_children():
			drum.rotate_object_local(Vector3.BACK,dt*(2.18+.49*(i%3))*(1. if i%2 else -1.))
			i+=1
	if g.campaign.shifts.playing:
		g.campaign.shifts.advance(dt)
		return
	var pad:bool=g.using_pad
	entry_delay=maxf(.0,entry_delay-dt)
	delay=maxf(.0,delay-dt)
	phase+=dt
	if active.kind=="deli":rewards.tick(dt,phase)
	if display.visible:display.rotation=Vector3(.06,sin(phase*1.6)*.64+1.21,.14)
	var eye:Vector3
	var view:Vector3
	if counter.visible:
		var stick:float=g.axis(JOY_AXIS_LEFT_Y)
		if absf(stick)>.56 and delay<=.0:
			scroll(signi(roundi(stick)))
			delay=.19
		if active.kind in ["tailor","laundry"] and catalog[current][0] not in ["job","kit"]:
			g.player.visible=true
			g.player.rotation.y=room.rotation.y+PI+sin(phase*1.35)*.342
			g.player.position=room.transform*Vector3(-.44,0,1.87)
			eye=Vector3(-.44,1.55,3.837)
			view=Vector3(.03,1.406,1.87)
			g.camera.fov=35.
		else:
			eye=Vector3(-.084,1.628,2.97)
			view=Vector3(.762,1.274,-.44)
			g.camera.fov=42.
			g.player.visible=false
		footer.text="D-pad   Browse       A   Select       B   Back" if pad else "↑ ↓   Browse       Enter   Select       Esc   Back"
		if duty>0.:
			duty=maxf(.0,duty-dt)
			feedback.text=("Sorting the mail…   %.1f s" if active.kind=="tower" else "Packing takeout orders…   %.1f s")%duty
			if duty==0.:
				if g.wallet.award("Counter shift",12,"",true):
					_refresh("Shift done. $12 and a bean paste packet if you had room.")
				else:_refresh(g.wallet.error)
	else:
		_orbit(dt)
		_step(axes().rotated(-turn) if entry_delay<=0. else Vector2.ZERO,dt)
		if not inside:return
		_camera()
		var act:="Y" if pad else "E"
		var back:="B" if pad else "Esc"
		var look:="R3   Center" if pad else "C   Center"
		footer.text=("%s   Talk to cashier"%act if on_floor.z<1.66 else ("Left stick" if pad else "W A S D")+"   Walk to the counter")+"      /      "+(look if looking else "R   Look" if pad else "Mouse   Look")+"      /      "+back+"   Leave"
		if active.kind=="deli" and rewards.ready() and not looking:
			var talk:=act+"   Counter" if on_floor.z<1.66 else ("Left stick" if pad else "W A S D")+"   Walk to counter"
			footer.text="%s      %s   Test the wind      %s   Leave"%[talk,"RB" if pad else "F",back]
	if counter.visible:g.camera.transform=room.transform*Transform3D(Basis.IDENTITY,eye).looking_at(view)
	clerk.rotation.y=PI+clampf(on_floor.x*.34,-.55,.55)

func menu()->void:
	rewards.close_up=false
	g.player.visible=true
	current=0
	catalog=[]
	var kind:String=active.kind
	title.text=active.title
	T.fit(title,40,390.)
	category.text="ORDER AT THE COUNTER"
	if kind=="visit":visit.offers(self)
	elif kind in PLATES:
		for i in 4:
			catalog.append(["meal",i,PRICES[i],PLATES[kind][i]])
		if kind=="deli":_jobs(["heist","watt","pest"])
		if kind=="oven":
			_jobs(["shift","fondue","deli","chili","club"])
		catalog.append(["work",0,0,"Pack takeout orders"])
	elif kind in ["tailor","laundry"]:
		category.text="FITTING ROOM   /   PREVIEW"
		catalog=wardrobe.stock_for_lead().duplicate(true)
		if wardrobe.hero.lead_id:
			for row:Array in catalog:
				if row[0]=="shirt" and row[1]==0:row[3]="Ripping Farts tee" if wardrobe.hero.lead_id==2 else "Pull my finger tee"
	elif kind=="tower":
		category.text="RECEPTION   /   GUEST SERVICES"
		catalog=[["work",0,0,"Sort the morning mail"]]
	elif kind=="pranks":
		category.text="THE WHOOPEE CUSHION"
		for i in [1,2,3,0]:catalog.append(["blaster",i,g.pranks.PRICES[i],g.pranks.TITLE[i]])
	else:
		category.text="RACE REGISTRATION"
		_jobs(Book.RACES)
	if kind in Book.INDOOR.values():
		var code:String=Book.INDOOR.find_key(kind)
		catalog.push_front(["job",code,0,Book.title(code)])
	if g.wallet.SPECIALS.has(kind):
		var kit:Dictionary=g.wallet.SPECIALS[kind]
		catalog.append(["kit",kind,kit.cost,kit.title])
		category.text="↑   GEAR   /   "+kit.title.to_upper()
	g.reset_jump()
	counter.show()
	_refresh()
	tick(.0)

func _jobs(ids:Array)->void:
	for id in ids:
		catalog.append(["job",id,0,Book.title(id)])

func scroll(change:int)->void:
	if duty>0.:return
	current=posmod(current+change,catalog.size())
	_refresh()

func _status(row:Array)->String:
	match row[0]:
		"talk","listen":return "FREE"
		"kit":return "OWNED" if g.wallet.has_kit(row[1]) else g.wallet.dollars(row[2])
		"meal":return "$%d"%row[2]
		"work":return "+ $12"
		"job":
			if g.campaign.logbook.active!="":return "BUSY"
			if not Book.unlocked(row[1],g.campaign.logbook.done):return "LOCKED"
			return "REPLAY" if g.campaign.logbook.done.has(row[1]) else "START"
	if g.wallet.get_item(row[0])==row[1]:return "EQUIPPED"
	return "EQUIP" if g.wallet.owns(row[0],row[1]) else "$%d"%row[2]

func _refresh(note:="")->void:
	var stock:Array=catalog[current]
	var first:=clampi(current-3,0,maxi(0,catalog.size()-rows.size()))
	for i in rows.size():
		var line:Panel=rows[i][0]
		line.visible=i+first<catalog.size()
		if not line.visible:continue
		var item:Array=catalog[i+first]
		var word:Label=rows[i][1]
		var price:Label=rows[i][2]
		var hot:=i+first==current
		line.get_theme_stylebox("panel").bg_color=T.MINT if hot else Color("39283f") if item[0]=="kit" else Color("1a263c")
		word.text=("★  " if item[0]=="kit" else "")+item[3]
		T.fit(word,20,257.)
		word.add_theme_color_override("font_color",T.INK if hot else T.PAPER)
		price.text=_status(item)
		price.add_theme_color_override("font_color",T.INK if hot else T.SUN)
	prices.text="$%d    /    %d%% gas    /    %d paste     •     %d of %d"%[g.wallet.balance,roundi(g.gas),g.wallet.packets,current+1,catalog.size()]
	match stock[0]:
		"kit":
			display.visible=false
			var status:String="Installed" if g.wallet.has_kit(stock[1]) else "Permanent gear"
			feedback.text=status+"   /   "+g.wallet.SPECIALS[stock[1]].effect
		"talk":feedback.text=active.line
		"listen":feedback.text="Pick a track or tune the radio."
		"meal":feedback.text=["+40 gas. A little wind goes a long way.","Full gas. Please use both cheeks.","Full gas and a bean paste packet to go.","Save %d gas for later. Use it from your phone or press 1 on foot."%g.wallet.packet_gain()][stock[1]]
		"work":feedback.text="Help for a few seconds. Earn $12 and a spare packet of paste."
		"job":feedback.text="Put your current job on hold using the phone first." if _status(stock)=="BUSY" else "Continue the story on your phone to unlock this job." if _status(stock)=="LOCKED" else Book.INFO[stock[1]].text
		"blaster":
			feedback.text=g.pranks.NOTES[stock[1]]
			if active.kind!="visit":
				display.visible=stock[1]!=0
				if display.visible:display.mesh=g.pranks.model(stock[1])
		_:
			feedback.text="Try it on here. Once you buy it, you can change into it at home."
			wardrobe.wear(stock[0],stock[1])
	if note!="":feedback.text=note
	feedback.add_theme_font_size_override("font_size",16 if feedback.text.length()>85 else 18)

func _full_order(reason:String)->void:
	if active.kind=="castle" and _delivery_waiting():
		_refresh("No purchase needed. Pull up to the curb in a car and press %s to start the delivery."%_delivery_key())
	else:
		_refresh(reason)

func buy()->void:
	if duty>0.:return
	var item:Array=catalog[current]
	var priced:int=item[2]
	var line:String=item[3]
	match item[0]:
		"kit":
			if g.wallet.has_kit(item[1]):
				_refresh()
				return
			if not g.wallet.buy_kit(item[1]):
				_short()
				return
			g.sound.cue(true)
			_refresh()
		"talk":
			g.sound.cue(true)
			var greeting:String=visit.chat()
			_refresh(greeting)
			g.sound.voices.nearby(g,"CLERK",greeting,visit.visitor)
		"listen":
			if not home.deck:home.deck=g.campaign.music
			home.deck.reparent(overlay,false)
			home.music_open=true
			home.deck.open()
		"work":
			duty=5.
			return
		"job":
			if _status(item) in ["LOCKED","BUSY"]:
				g.sound.cue(false)
				return
			back()
			if item[1] in Book.INDOOR:
				g.campaign.shifts.from_counter(item[1],active)
			else:
				leave()
				passage.finish()
				g.campaign.join(item[1])
			return
		"meal":
			var extra:=int(item[1]>=2)
			if g.wallet.packets+extra>g.wallet.POCKET_LIMIT:
				_full_order("Your pockets are full. Use a packet before buying more paste.")
				return
			if g.gas>=99.995 and item[1]<2:
				_full_order("You're full. Take a packet of paste for later.")
				return
			if not g.wallet.order(priced,extra,line):
				_short()
				return
			g.gas=minf(100.,g.gas+[40.,100.,100.,.0][item[1]])
			g.sound.refill()
			if active.kind!="visit":_mark(till,"$%d PAID"%priced)
			var order:String=PASTE_LINE if item[1]==3 else ORDER_LINES.get(active.kind,ORDER_LINES.visit)[item[1]]
			_refresh(order)
			g.sound.voices.nearby(g,"CLERK",order,visit.visitor if active.kind=="visit" else clerk)
		_:
			var fresh:bool=not g.wallet.owns(item[0],item[1])
			if not g.wallet.equip(item[0],item[1],priced,line):
				_short()
				return
			g.sound.cue(true)
			var result:=line+" equipped."+(" Use J or the D-pad to switch on foot." if item[0]=="blaster" else "")
			var comment:String=SHOP_LINES.get(item[0],"") if fresh else ""
			_refresh(result+(" "+comment if comment!="" else ""))
			if comment!="":g.sound.voices.nearby(g,"CLERK",comment,visit.visitor if active.kind=="visit" else clerk)

func _short()->void:
	g.sound.cue(false)
	_refresh(g.wallet.error if g.wallet.error!="" else "Short on cash? Finish a job or pack takeout orders at a restaurant.")

func back()->void:
	duty=.0
	counter.hide()
	g.player.visible=true
	var where:Node3D=visit if active.get("kind")=="visit" else room
	g.player.position=where.transform*on_floor
	g.player.rotation.y=where.rotation.y
	wardrobe.wear()
	entry_delay=.119
	tick(.0)

func can_look_around() -> bool:
	if counter.visible or home.music_open or g.campaign.shifts.playing:
		return false
	if lift.unlocked and lift.phase != lift.IDLE:
		return false
	return not home.here or (not home.closet.visible and home.sleep_time <= 0.)

func handle(event:InputEvent)->void:
	if passage.active and event.is_pressed() and not event is InputEventJoypadMotion:passage.finish()
	if lift.handle(event):return
	if active.get("kind")=="visit" and home.music_open:
		home.deck.handle(event)
		if not home.deck.visible:home._return_record()
		return
	if home.here:
		home.handle(event)
		return
	if g.campaign.shifts.playing:
		g.campaign.shifts.handle(event)
		return
	if event is InputEventKey and (not event.pressed or event.echo):return
	if event is InputEventJoypadButton and not event.pressed:return
	var key:int=event.keycode if event is InputEventKey else -1
	var b:int=event.button_index if event is InputEventJoypadButton else -1
	if not counter.visible:
		if key==KEY_C or b==JOY_BUTTON_RIGHT_STICK:
			turn=.0
			peek=.0
			looking=false
			return
	var accept:bool=key in [KEY_ENTER,KEY_KP_ENTER,KEY_E,KEY_Q,KEY_SPACE] or b in [JOY_BUTTON_A,JOY_BUTTON_Y,JOY_BUTTON_X]
	if key in [KEY_ESCAPE,KEY_BACKSPACE] or b in [JOY_BUTTON_B,JOY_BUTTON_START]:
		if counter.visible:back()
		else:leave()
		return
	if counter.visible:
		if key in [KEY_S,KEY_DOWN] or b==JOY_BUTTON_DPAD_DOWN:scroll(1)
		elif key in [KEY_W,KEY_UP] or b==JOY_BUTTON_DPAD_UP:scroll(-1)
		elif accept:buy()
		elif event is InputEventMouseButton and event.pressed:
			if event.button_index==MOUSE_BUTTON_WHEEL_UP:scroll(-1)
			if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:scroll(1)
			if event.button_index==MOUSE_BUTTON_LEFT and duty<=0.:
				for i in rows.size():
					var row:Panel=rows[i][0]
					if row.visible and row.get_global_rect().has_point(event.position):
						var next:=clampi(current-3,0,maxi(0,catalog.size()-6))+i
						if next==current:buy()
						else:
							current=next
							_refresh()
						return
	elif active.kind=="visit":
		if key==KEY_F or b==JOY_BUTTON_RIGHT_SHOULDER:visit.toot(self)
		elif accept:visit.interact(self)
	elif active.kind=="deli" and (key==KEY_F or b==JOY_BUTTON_RIGHT_SHOULDER):
		rewards.play(g,not looking and axes().length_squared()<=.004)
	elif accept and on_floor.z<1.66:menu()
