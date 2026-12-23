extends SceneTree

const Driver := preload("res://tests/test_driver.gd")
const Job := preload("res://scripts/lunch_rush.gd")
const Oven := preload("res://scripts/dutch_oven.gd")
var g:Node3D
var job:RefCounted
var ui:Control
var failed := 0

func _initialize() -> void:call_deferred("run")

func check(ok:bool,label:String) -> void:
	if ok:print("OK ",label)
	else:
		failed += 1
		push_error(label)

func button(key:JoyButton) -> void:
	var e := InputEventJoypadButton.new()
	e.pressed = true
	e.button_index = key
	g._input(e)
	g._unhandled_input(e)

func keypress(key:Key) -> void:
	var e := InputEventKey.new()
	e.pressed = true
	e.keycode = key
	g._input(e)
	g._unhandled_input(e)

func step(t:float) -> void:
	for i in roundi(t*30.):g._process(1./30.)

func park(where:Vector3) -> void:
	g.terrain.begin_step()
	job.cart.position = where
	job.cart.set_meta("speed",0.)
	g.player.position = where
	g.terrain.finish_step(g)

# A trip to the inn wakes up walkers from the outskirts. Compare
# identities across the whole pool, including off-duty rigs.
func street_cast()->Array[int]:
	var ids:Array[int]=[]
	for person:Node3D in g.people+g.island_crowds._resting:
		ids.append(person.get_instance_id())
	ids.sort()
	return ids

func select(i:int) -> void:
	job.board.slips[i].grab_focus()
	job.board.slips[i].pressed.emit()

func run() -> void:
	if not Driver.isolated_profile():
		quit(2)
		return
	seed(335)
	g = Driver.new()
	root.add_child(g)
	g.set_process(false)
	ui = g.game_interface
	job = g.lunch
	var map:Control = g.destination_map
	job.start()
	check(g.running and job.at_door() and job.board.slips[0].has_focus() and not job.active,"Restaurant opens at the door without auto-accepting")
	var at:Vector3 = g.player.position
	g.keys = [KEY_W]
	step(.27)
	g.keys.clear()
	check(at==g.player.position,"Menu freezes the street")
	button(JOY_BUTTON_B)
	check(not ui.choice_overlay.visible and ui.choice_overlay.get_child(0).visible and g.mission==10,"Circle closes without starting the job")
	g.update_hud()
	check(g.hud.text.contains("L1") and g.hud.text.contains("Eat"),"Door handles controller hints")
	g.gas = 20.
	button(JOY_BUTTON_X)
	check(g.gas==100. and g.inspection_time==0.,"Eat at the restaurant without an inspection")
	g.heat = 1.1
	g.read_review()
	check(not ui.choice_overlay.visible and not job.active,"No escape by accepting an order while wanted")
	g.heat = .0
	g.gas = 60.
	button(JOY_BUTTON_LEFT_SHOULDER)
	check(ui.choice_overlay.visible and job.board.visible and job.board.dish.text==Job.SHOPS[0],"Door opens the same job board")
	select(3)
	check(g.gas==100. and not job.active and not job.cart,"A meal doesn't add a car")
	var cars:int = g.cars.size()
	var walkers:=street_cast()
	var wallet:int = g.wallet.balance
	keypress(KEY_G)
	select(0)
	check(job.active and g.mission==12 and g.current_car==job.cart and not g.player.visible and not g.passenger,"Driver starts behind the wheel")
	check(g.cars.size()==cars+1 and g.vehicle_obstacles.count(job.cart)==1 and street_cast()==walkers,"One cart, no duplicate driver or extra sidewalk target")
	check(map.destination_name==map.ACTIVE_MISSION and map.route.size()>1 and not map.route_is_partial(),"Curb route ready before first movement")
	var car:Node3D = job.cart
	var rig:Node3D = job.art
	step(.1)
	button(JOY_BUTTON_Y)
	step(.1)
	check(g.current_car==null and job.target.distance_to(car.position)<1. and rig.task.text.contains("Fart Cart"),"On foot the route points back to the cart")
	button(JOY_BUTTON_Y)
	step(.1)
	check(g.current_car==car and job.target==job.curb,"Getting back in recovers the order")
	for i in 96:
		if not g.boarding.active:break
		g._process(1./30.)
	check(not g.boarding.active and g.current_car==car,"The driver finishes boarding before accelerating")
	g.keys = [KEY_W]
	step(.38)
	g.keys.clear()
	check(car.position.distance_to(Oven.CURB)>.4,"Dispatch lane allows an actual departure")
	button(JOY_BUTTON_START)
	var stamp:float = job.elapsed
	step(.5)
	check(g.paused and job.elapsed==stamp and not ui.retry_button.disabled,"Pause freezes the clock and allows retry")
	ui.retry_button.pressed.emit()
	check(g.current_car==car and not g.paused and job.elapsed==0. and job.clean,"Pause retry uses the existing cart")
	button(JOY_BUTTON_DPAD_UP)
	stamp = job.elapsed
	step(.26)
	check(map.visible and map.destinations.get_child(0).text.contains("Lunch Rush") and stamp==job.elapsed,"Active mission is first on map")
	button(JOY_BUTTON_B)
	button(JOY_BUTTON_RIGHT_SHOULDER)
	check(job.warmth>90. and job.lid>0. and g.gas==92.,"Controller fart heats the fondue and animates the lid")
	step(.65)
	keypress(KEY_F)
	check(not job.clean and job.warmth<60.,"Blown lid costs the clean bonus")
	job.restore()
	job.tick(6.)
	park(job.curb)
	g.read_review()
	check(not job.serving and job.warmth<50. and job.instruction().contains("Cold"),"Cannot serve cold cheese")
	g.toot()
	job.tick(.42)
	button(JOY_BUTTON_LEFT_SHOULDER)
	check(job.serving and not ui.gameplay.visible and job.perfect and rig.bag.visible,"One tap in gold launches the hot meal")
	var origin:Vector3 = rig.bag.position
	step(.33)
	check(job.serving and rig.bag.position.y>origin.y and rig.pose.influence>0.,"Parcel rises as the receiver reaches up")
	step(2.)
	check(job.board.visible and job.board.receipt and not job.active and g.mission==10 and job.total==1,"Receipt returns to Free Roam")
	check(g.wallet.balance==wallet+Job.PAY[0]+240 and job.gold[0] and job.best[0]>0.,"One payout for clean, quick and accurate")
	job.skip()
	check(g.wallet.balance==wallet+Job.PAY[0]+240 and job.total==1,"Cannot duplicate payment by skipping")

	select(1)
	check(job.active and job.cart==car and job.art==rig,"Reuse cart and delivery props on next order")
	g.honk()
	check(job.clean,"Honk outside quiet zone")
	park(job.curb+Vector3.LEFT*31.)
	check(job.instruction().contains("19 mph"),"Quiet zone instructions use the rounded mph limit")
	car.set_meta("speed",8.)
	job.tick(.1)
	check(job.clean,"18 mph on the dashboard remains safe inside the quiet zone")
	car.set_meta("speed",12.)
	job.tick(.1)
	check(not job.clean and job.racket>60.,"Speeding on the last block makes noise")
	park(job.curb)
	job.tick(4.)
	button(JOY_BUTTON_RIGHT_SHOULDER)
	check(job.racket==100. and not job._ready_to_serve(),"Fart wakes carrots")
	job.tick(4.)
	g.horn_cooldown = 0.
	g.honk()
	check(job.racket==100. and job.instruction().contains("quiet"),"Horn wakes carrots")
	job.tick(4.)
	check(job._ready_to_serve(),"Silence settles the customer")
	job.aim_time = .04
	keypress(KEY_G)
	check(job.serving and not job.perfect,"A missed bullseye still delivers")
	keypress(KEY_ENTER)
	check(job.total==2 and not job.gold[1] and g.wallet.balance==wallet+Job.PAY[0]+Job.PAY[1]+300,"Skipping the cutscene credits the correct smaller tip")
	select(2)
	check(job.target==Job.RUN[0] and not job._ready_to_serve(),"Start with a getaway route")
	button(JOY_BUTTON_LEFT_STICK)
	step(.31)
	check(g.pursuit.active and job.called and g.pursuit.count>0 and not rig.circle.visible,"L3 summons a moving patrol and keeps the inn hidden")
	g.arrest()
	check(job.active and job.order==2 and g.current_car==car and not g.pursuit.active and not job.called and job.elapsed==0.,"Arrest restores the correct order")
	park(Vector3(120.,0,33.))
	car.rotation = Vector3(0,-PI/2.,0)
	car.set_meta("speed",21.)
	g.keys = [KEY_W]
	step(.84)
	g.keys.clear()
	check(g.immersion.active and job.active,"The delivery car can sink")
	step(4.3)
	check(not g.immersion.active and g.current_car==car and car.position.distance_to(Oven.CURB)<18. and job.order==2,"One cart returns to the kitchen after immersion")
	keypress(KEY_H)
	step(.24)
	park(Job.RUN[0])
	job.tick(.1)
	check(job.target==Job.RUN[1] and not job._ready_to_serve(),"Turn while still chased")
	park(job.curb)
	g.read_review()
	check(not job.serving,"No delivery until the police lose sight")
	# Let the first patrol leave its garage before crossing the radius.
	for i in 50:g.update_police(1./30.)
	park(Vector3(317.,0.,23.))
	for i in 12*30:g.update_police(1./30.)
	job.tick(.1)
	check(not g.pursuit.active and job.target==job.curb and rig.circle.visible,"Escaping reveals the inn and reroutes the driver")
	park(job.curb)
	job.tick(.42)
	g.read_review()
	job.skip()
	check(job.total==3 and job.board.receipt and job.gold[2],"Inn order complete")
	check(not g.bumper_stickers.unlocked(g).has(g.bumper_stickers.LUNCH_STICKER),"One missed gold keeps the kitchen sticker locked")
	var saved := Job.new()
	saved.setup(g)
	check(saved.total==3 and saved.gold==job.gold and is_equal_approx(saved.best[2],job.best[2]),"Records survive a reload")
	for i in 10:
		select(i%3)
		job.restore()
		if i<9:
			job.cancel()
			job._open()
	check(rig.staff.size()==3 and rig.staff.values().count(rig.chef)==1,"One customer per stop")
	check(g.cars.size()==cars+1 and street_cast()==walkers and job.art==rig and job.cart==car and g.vehicle_obstacles.count(car)==1,"Repeated jobs never grow vehicle or customer pools")
	map.open()
	map.destinations.get_child(1).pressed.emit()
	check(not job.active and not map.visible and not rig.card.visible and not rig.chef.visible and not map.has_pin() and g.mission==10,"Cancel from map removes all order state")
	ui.open_choice("STREET","Pick",["One"],0,Callable())
	check(ui.choice_list.is_visible_in_tree() and not job.board.visible,"Standard choices still work")
	ui.close_choice()
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.4).timeout
	if not failed:print("PASS lunch")
	quit(failed)
