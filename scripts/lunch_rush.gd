extends RefCounted

const Units := preload("res://scripts/units.gd")

# Reuse the same car, parcel and restaurant staff across retries.
const Oven := preload("res://scripts/dutch_oven.gd")
const Book := preload("res://scripts/shop_directory.gd")
const Board := preload("res://scripts/lunch_board.gd")
const Rig := preload("res://scripts/lunch_cart.gd")
const Roadside := preload("res://scripts/roadside.gd")
const SAVE := "user://lunch-rush.cfg"
const SHOPS := [Book.CHEESE,Book.DELI,"THE WINDY INN"]
const PAY := [220,310,485]
const PAR := [30.,32.,41.]
const RADIUS := 5.25
const QUIET := 42.
const CHEESE := 0
const DELI := 1
const INN := 2
# Optional getaway route. Corners break the patrol’s line of sight.
const RUN := [Vector3(21.55,0,69.),Vector3(92.,0,70.47),Vector3(93.55,0,-46.),Vector3(23.,0,-47.45)]
var turn := 0
var was_chased := false

var g:Node3D
var board:Control
var shift:Control
var top:=0
var art:Node3D
var cart:Node3D
var active := false
var serving := false
var total := 0
var gold:Array[bool] = [false,false,false]
var best:Array[float] = [0.,0.,0.]
var read_only := false
var order := -1
var door := Vector3.INF
var curb := Vector3.INF
var target := Vector3.INF
var elapsed := 0.
var warmth := 55.
var racket := 0.
var lid := 0.
var in_zone := false
var clean := true
var called := false
var escapes := 0
var aim_time := 0.
var perfect := false
var played := false
var new_best := false
var unlocked := false
var receipt_text := ""
var old_view := false

func setup(game:Node3D) -> void:
	g = game
	var file := ConfigFile.new()
	var err := file.load(SAVE)
	if err==ERR_FILE_NOT_FOUND:return
	if err!=OK:
		read_only = true
		return
	var count:Variant = file.get_value("orders","total",0)
	if typeof(count)!=TYPE_INT:
		read_only = true
		return
	total = maxi(0,count)
	var record:Variant=file.get_value("kitchen","top",0)
	if typeof(record)==TYPE_INT:top=clampi(record,0,6000)
	for i in 3:
		var personal:Variant = file.get_value(SHOPS[i],"time",0.)
		if typeof(personal) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(personal) or personal<0.:
			read_only = true
			return
		best[i] = personal
		gold[i] = file.get_value(SHOPS[i],"gold",false)==true

func _save() -> bool:
	if read_only:return false
	var file := ConfigFile.new()
	file.set_value("orders","total",total)
	file.set_value("kitchen","top",top)
	for i in 3:
		file.set_value(SHOPS[i],"gold",gold[i])
		file.set_value(SHOPS[i],"time",best[i])
	return file.save(SAVE+".writing")==OK and DirAccess.rename_absolute(SAVE+".writing",SAVE)==OK

func customer() -> String:
	return SHOPS[order] if order>=0 else ""

func next_order() -> int:
	for i in 3:
		if best[i]<=0.:return i
	return (order+1)%3

func brief(i:int) -> String:
	match i:
		CHEESE:return "Keep the fondue over 50%% heat. Tap %s to fart under the pot.\n\nToo many farts blow the lid off."%("R1" if g.using_pad else "F")
		DELI:return "The baby carrots are asleep.\n\nStay under 19 mph for the last 46 yd. No horns. No farts."
		_:return "The chili set off a noise alarm.\n\nHonk [%s] to take the blame. Lose the police and deliver dinner for two."%("L3" if g.using_pad else "H")

func review() -> String:
	match order:
		CHEESE:return "“I asked who cut the cheese. Six people raised their hands. One of them was outside.”" if perfect else "“We had to scrape the fondue off the awning. Still warm, though.”"
		DELI:return "“You didn’t wake a single carrot.\n\nThen the baby corn let one rip.”" if perfect else "“All twelve baby carrots are crying. I hope you know a lullaby.”"
		_:return "“Chili for two. One blanket.\n\nWe’ll need a late checkout and a new blanket.”" if perfect else "“You sent chili through the window. We sent it back out as a gas.”"

func _open(last:=false) -> void:
	if not board:
		board = Board.new()
		board.build(g)
	board.open(last)

func clock_in()->void:
	if active or not g.street_guide.open_road(g):return
	if not shift:
		shift=preload("res://scripts/kitchen_shift.gd").new()
		shift.build(g)
	g.campaign.replay_here("shift")
	shift.open()

func start() -> void:
	if g.running:return
	g._start_run(true)
	var raised:bool = not g.terrain.planar
	if raised:g.terrain.begin_step()
	g.player.position = Oven.DOOR+Vector3.BACK*.81
	g.player.rotation.y = 0.
	g.camera_subject = null
	g._center_view()
	g.update_camera(1.)
	if raised:g.terrain.finish_step(g)
	g.update_hud()
	_open()

func at_door() -> bool:
	if g.current_car or g.mission!=10 or g.jump_time>0. or g.boxing.rival:return false
	return Vector2(g.player.position.x-Oven.DOOR.x,g.player.position.z-Oven.DOOR.z).length_squared()<6.25 and g.player.position.z>Oven.DOOR.z-.92

func eat() -> bool:
	if g.mission!=10 and not active:return false
	if g.wedding.active or g.dash.active or g.immersion.active:return false
	var at:Vector3 = g.current_car.position if g.current_car else g.player.position
	if Vector2(at.x-Oven.DOOR.x,at.z-Oven.DOOR.z).length_squared()>36. or at.z<Oven.DOOR.z-1.:return false
	meal()
	return true

func meal() -> void:
	if g.campaign.live and not g.wallet.order(12,0,"Dutch Oven"):
		g.message("Lunch is $12. Pack orders inside for cash.",2.)
		return
	g.gas = 100.
	g.sound.refill()
	g.message("THE DUTCH OVEN    •    GAS FULL\nAll you can eat. More than you can hold.",3.)

func interact() -> bool:
	if active and g.current_car==cart:
		if not serving:_dispatch()
		return true
	if not at_door():return false
	if not g.street_guide.open_road(g) or g.quiet_test_remaining>0.:
		g.message("Finish your other job first. We’ll keep it on the back burner.",2.8)
	elif g.heat>=1. or g.pursuit.active:
		g.message("Lose the police first. They still owe us for lunch.",2.8)
	else:
		_open()
	return true

func take(i:int) -> void:
	if active or i<0 or i>=3 or not g.street_guide.open_road(g):return
	order = i
	var directory:Book = g.city.directory
	door = directory.nearest(g.city,customer(),Oven.DOOR)
	curb = directory.curb(g.city,customer(),door)
	if not curb.is_finite():
		g.message("No curbside parking today. Choose another order.",3.)
		return
	if not cart:
		cart = g.make_car(Oven.CURB,Color("ffbe30"),false,8)
		cart.name = "FartCart"
		cart.set_meta("registration_id","GC-CATER")
		cart.set_meta("stolen",true)
		g.vehicle_obstacles.append(cart)
		art = Rig.new()
		g.add_child(art)
		art.build(g,cart)
	g.campaign.replay_here(g.campaign.Book.JOBS[i])
	active = true
	old_view = g.close_camera
	g.close_camera = true
	g.mission = 12
	g.coast_clock.leave(g)
	restore()

func _park() -> void:
	g.rollovers.reset(cart)
	g.pushes.reset(cart)
	g.bodywork.restore(cart)
	g.vehicle_effects.release_driver(cart)
	cart.set_meta("speed",0.)
	cart.set_meta("road_speed",0.)
	cart.set_meta("wake_velocity",Vector3.ZERO)
	cart.set_meta("occupied",false)
	cart.remove_meta("tire_sample")
	cart.show()
	# Head towards the turn for the selected customer, leaving room
	# for vehicles which have pulled up to the window since last time.
	var heading := PI*.5 if order!=DELI else -PI*.5
	for dx:float in [0.,-5.45,5.45,-10.6,10.6,-17.,17.]:
		if Roadside.park(g,cart,Oven.CURB+Vector3.RIGHT*dx,heading).is_finite():return
	Roadside.tow(g,cart,Oven.CURB)

func restore(reason:="") -> void:
	if not active:return
	var raised:bool = not g.terrain.planar
	if raised:g.terrain.begin_step()
	if g.current_car:
		g._hide_headlights(g.current_car)
		g.current_car.set_meta("speed",0.)
		g.current_car.set_meta("occupied",false)
	g.street_guide.cancel()
	g.boxing.reset()
	g.reset_jump()
	g.runner.reset()
	g.nitrous.cut()
	g.pursuit.reset(g)
	g.clear_clouds()
	g.heat = 0.
	g.gas = maxf(g.START_RESERVE,g.gas)
	g.cabin = 0.
	g.horn_cooldown = 0.
	g.fart_cooldown = 0.
	g.passenger = false
	g.windows_open = false
	g.message_time = 0.
	g.banner.hide()
	_park()
	g.current_car = cart
	g.player.hide()
	g.player.position = cart.position
	g.camera_subject = null
	g._center_view()
	g.update_camera(1.)
	serving = false
	elapsed = 0.
	warmth = 55.
	racket = 0.
	lid = 0.
	in_zone = false
	clean = true
	called = false
	turn = 0
	was_chased = order==INN
	escapes = g.pursuit.escapes
	aim_time = 0.
	perfect = false
	played = false
	target = RUN[0] if order==INN else curb
	g.destination_map._set_pin(g.destination_map.ACTIVE_MISSION,target)
	art.begin(door,curb,order)
	if raised:g.terrain.finish_step(g)
	if reason!="":g.message(reason,3.)
	g.update_hud()

func distance() -> float:
	return Vector2(cart.position.x-curb.x,cart.position.z-curb.z).length()

func speed() -> float:
	return absf(cart.get_meta("speed",0.))*3.6

func toot() -> void:
	if g.current_car!=cart:return
	lid = 1.
	match order:
		CHEESE:
			warmth += 38.
			if warmth>100.:
				clean = false
				warmth = 54.
				g.message("LID BLOWN!   •   Fondue on the sunroof. There goes the clean tip.",2.4)
		DELI:
			if distance()<=QUIET:_noise(true)
		INN:
			if called and g.pursuit.active:lid = 1.3

func horn() -> void:
	if g.current_car!=cart:return
	if order==DELI and distance()<=QUIET:_noise(true)
	if order==INN and not called:
		called = true
		escapes = g.pursuit.escapes
		g.pursuit.report(g,1.65)
		g.pursuit.next_car = 0.
		g.message("DISPATCH    •    A pot of chili is fleeing the scene.",2.75)

func _noise(sudden:bool) -> void:
	if clean:g.message("SHHH!   •   You woke the baby carrots. Slow down to settle them.",2.5)
	clean = false
	racket = 100. if sudden else maxf(63.,racket)

func _ready_to_serve() -> bool:
	if g.current_car!=cart or distance()>RADIUS or speed()>7.:return false
	match order:
		CHEESE:return warmth>=50.
		DELI:return racket<=.01
		_:return called and g.pursuit.escapes>escapes and not g.pursuit.active and g.heat<1.

func aim_rate() -> float:
	return lerpf(1.30,1.,g.preparation())*(.75 if g.wallet.has_kit("deli") else 1.)

func needs_gold() -> bool:
	return g.gas<40. and not g.wallet.has_kit("deli")

func aim() -> float:
	return absf(fposmod(aim_time*1.19,2.)-1.)

func bullseye() -> bool:
	return absf(aim()-.5)<=.163

func chasing() -> bool:
	return order==INN and (not called or g.pursuit.escapes<=escapes or g.pursuit.active or g.heat>=1.)

func _waypoint(here:bool) -> Vector3:
	if not here:return cart.position
	if not chasing():
		was_chased = false
		return curb
	if not was_chased:
		# A new chase can start in another district. Join the loop
		# ahead of the car instead of insisting on visiting each turn.
		turn = 0
		var best_cost := INF
		for i in RUN.size():
			var orient:Vector3 = cart.position.direction_to(RUN[i])
			var cost:float = cart.position.distance_to(RUN[i])+cart.basis.z.dot(orient)*51.
			if cost<best_cost:
				best_cost = cost
				turn = i
		was_chased = true
	if cart.position.distance_squared_to(RUN[turn])<12.*12.:
		turn = (turn+1)%RUN.size()
	return RUN[turn]

func tick(dt:float) -> void:
	if serving:return
	elapsed += dt
	lid = maxf(0.,lid-dt*2.37)
	var here:bool = g.current_car==cart
	var point:Vector3 = _waypoint(here)
	if target.distance_squared_to(point)>1.:
		target = point
		if g.destination_map.destination_name==g.destination_map.ACTIVE_MISSION:
			g.destination_map._set_pin(g.destination_map.ACTIVE_MISSION,target)
	var meters := distance()
	if order==CHEESE:
		# Parked at the correct address? Let the player line up the shot.
		if not here or meters>RADIUS or speed()>7.:warmth = maxf(18.,warmth-dt*3.1)
	elif order==DELI:
		if meters<QUIET and not in_zone:
			in_zone = true
			g.sound.select_tick()
		elif meters>QUIET+2.:in_zone = false
		if meters<=QUIET and speed()>=30.:_noise(false)
		else:racket = maxf(0.,racket-dt*27.)
	if _ready_to_serve():
		if aim_time==0.:g.sound.token(2)
		aim_time += dt * aim_rate()
	else:aim_time = 0.
	var pressure := maxf(lid,.08+warmth*.006 if order==CHEESE else .07+racket*.006)
	art.drive(dt,pressure,meters,here and not chasing())

func instruction() -> String:
	var pad:bool = g.using_pad
	var fart := "R1" if pad else "F"
	var horn_key := "L3" if pad else "H"
	var use := "L1" if pad else "G"
	if g.current_car!=cart:
		return "Get back in the Fart Cart   [%s]"%("△" if pad else "E") if not g.current_car else "Return to the yellow Fart Cart"
	if order==INN:
		if not called:return "Honk [%s] to start the police chase"%horn_key
		if chasing():
			return "Stay hidden   •   The inn is next" if g.pursuit.search>.36 else "Lose police   •   Turn, then boost [%s]"%fart
	if distance()<=RADIUS:
		if speed()>7.:return "Brake in the circle    •    Hold [%s]"%("A" if pad else "Space")
		if _ready_to_serve() and needs_gold():return "[%s]  Low gas   •   Hit gold or use paste"%use
		if _ready_to_serve():return "[%s]  Launch lunch    •    Aim for the gold!"%use
	if order==CHEESE:
		if warmth<50. and g.gas<8.:return "Out of gas! Release [%s] to recharge"%fart
		if warmth<50.:return "Cold!    •    Tap [%s] to heat the cheese"%fart
		if warmth>62.:return "Hot!    •    Let it cool before farting again"
		return "Keep above 50%%    •    Fart [%s] for heat"%fart
	if order==DELI:
		if distance()<=QUIET:
			if racket>0.:return "Stay under 19 mph until it’s quiet"
			return "Under 19 mph    •    No honks or farts"
		return "Quiet zone in %s    •    Below 19 mph"%Units.remaining(distance()-QUIET)
	return "Take the chili to the Windy Inn"

func guide() -> void:
	if not serving:art.guide(self)

func _dispatch() -> void:
	if not _ready_to_serve():
		g.message(instruction() if distance()<=RADIUS or order==INN and not called else "Stop in the gold circle at "+customer()+".",1.7)
		return
	if needs_gold() and not bullseye():
		g.message("SHORT THROW   •   Aim for gold or use bean paste. Try again!",1.4)
		return
	perfect = bullseye() and clean
	serving = true
	played = false
	cart.set_meta("speed",0.)
	g.nitrous.cut()
	g.sound.suspend()
	g.pursuit.pause(true)
	g.game_interface.gameplay.hide()
	art.throw_bag(bullseye())
	g.sound.let_rip(g,true)
	g.sound.launch()

func serve(dt:float) -> void:
	if not serving:return
	art.flight(dt)
	if art.landed and not played:
		played = true
		g.sound.race_chime(6 if perfect else 2)
	if art.done:skip()

func skip() -> void:
	if not serving:return
	var previous:int = g.wallet.balance
	var bonus := (110 if bullseye() else 0)+(70 if clean else 0)+(60 if elapsed<=PAR[order] else 0)
	var earned:int = PAY[order]+bonus
	g.wallet.award("Lunch Rush",earned)
	var paid:int = g.wallet.balance-previous
	receipt_text = "$%d    incl. $%d tip"%[earned,bonus] if paid==earned else "Credited    $%d"%paid
	g.score += earned
	unlocked = perfect and not gold[order] and gold.count(true)==2
	gold[order] = gold[order] or perfect
	if unlocked:g.bumper_stickers.apply(g.city,cart,g.bumper_stickers.LUNCH_STICKER)
	new_best = best[order]<=0. or elapsed<best[order]
	if new_best:best[order] = elapsed
	total += 1
	var saved := _save()
	var job:String=g.campaign.Book.JOBS[order]
	var story:bool=g.campaign.live and g.campaign.logbook.active==job
	g.campaign.finish(job,roundi(elapsed*1000.))
	_close()
	if story:
		g.message("ORDER DELIVERED    •    "+receipt_text,3.1)
		return
	_open(true)
	if not saved:board.record.text = "Result saved for this session only"

func cancel() -> void:
	if not active or serving:return
	g.destination_map.hide()
	_close()
	g.campaign.left(g.campaign.Book.JOBS[order])
	g.message("ORDER CANCELED    •    Staff meal for one.",2.6)

func _close() -> void:
	art.retire()
	serving = false
	active = false
	g.close_camera = old_view
	g.mission = 10
	if g.destination_map.destination_name==g.destination_map.ACTIVE_MISSION:
		g.destination_map._set_pin("",Vector3.INF)
	target = Vector3.INF
	g.game_interface.gameplay.show()
	g.camera_subject = null
	g._center_view()
	g.update_camera(1.)
	g.update_hud()
