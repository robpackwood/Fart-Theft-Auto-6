extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
var g:Driver
var failures:=0
var a:Node

func _initialize()->void:call_deferred("run")

func press(code:int,pad:=false)->void:
	for down in [true,false]:
		var event:InputEvent
		if pad:
			event=InputEventJoypadButton.new()
			event.button_index=code
		else:
			event=InputEventKey.new()
			event.keycode=code
		event.pressed=down
		root.push_input(event,true)

func tick(n:int)->void:
	for i in n:g._process(.05)

func check(ok:bool,what:String)->void:
	if ok:print("OK ",what)
	else:
		failures+=1
		push_error(what+" stage "+str(a.stage)+" heat "+str(g.heat)+" at "+str(g.player.position))

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	var c:=g.campaign
	c.live=true
	c.logbook.start()
	c.logbook.begin("buns")
	c.logbook.complete("buns")
	c.resume_streets()
	a=c.alibi
	c.join("alibi")
	tick(2)
	check(a.active and a.stage==0 and a.feed.pose.visible and a.guard.visible and a.car.has_meta("reserved"),"Barry and the guard are at holding cells")
	var rear=a.feed
	var seat:MeshInstance3D=rear.display.get_node("CruiserInterior")
	var cabin:Node3D=a.car.get_node("Cockpit")
	check(seat.mesh==cabin.get_node("Cabin").mesh
		and seat.position.is_equal_approx(-rear.pose.position)
		and is_equal_approx(rear.pose.position.z-cabin.driver.position.z,.953)
		and is_equal_approx(rear.pose.position.x,-cabin.driver.position.x),
		"Rear feed uses the cruiser bench in the same frame as the in-car passenger")
	check(rear.pose.mesh==g.art.cabin_parts.guests[0] and rear.chair.mesh==rear.pose.mesh
		and rear.copy.mesh==rear.head.mesh and rear.chair.rotation.is_equal_approx(rear.pose.rotation)
		and rear.display.render_target_update_mode==SubViewport.UPDATE_WHEN_VISIBLE,
		"Booking camera mirrors the seated passenger and his outfit")
	check(a.guard.in_reach() and g.destination_map.mission_stop()==a.anchor,"Approach with mission GPS")
	press(KEY_E)
	check(not g.current_car,"Guard prevents an instant theft")
	press(KEY_F)
	tick(89)
	check(a.guard.breath<=.0 and a.guard.in_reach() and not a.guard.stranded,"A missed window can be tried again")
	press(JOY_BUTTON_RIGHT_SHOULDER,true)
	tick(3)
	press(JOY_BUTTON_Y,true)
	tick(2)
	check(a.stage==1 and g.current_car==a.car and a.guard.stranded and g.pursuit.active and g.heat>=2.,"Close fart, steal the cruiser and trigger a chase")
	var book:=preload("res://scripts/story_log.gd").new()
	book.read()
	check(book.active=="alibi" and book.step_for("alibi")==1,"Theft checkpoint on disk")
	tick(10)
	for i in 3:
		press(JOY_BUTTON_RIGHT_SHOULDER,true)
		tick(12)
	check(a.pressure>90. and a.samples==.0 and a.feed.tank.visible and not g.passenger,"No samples while parked and no front passenger")
	press(JOY_BUTTON_B,true)
	tick(15)
	check(g.windows_open and a.pressure<90. and a.full==.0 and not g.wrecks.dead,"Venting saves a full cabin")
	press(JOY_BUTTON_B,true)
	press(KEY_F)
	tick(13)
	press(KEY_F)
	tick(40)
	check(g.wrecks.dead and a.stage==1,"Ignoring the warning ends the attempt")
	tick(61)
	check(not g.wrecks.dead and g.current_car==a.car and a.stage==1 and a.duration<6.5,"Retry at the wheel with a shorter sample")
	g.arrest()
	check(a.stage==1 and g.wallet.balance==0 and g.current_car==a.car and g.heat>1.,"Arrest still costs cash")
	press(KEY_F)
	tick(12)
	press(KEY_F)
	g.keys=[KEY_W]
	var start:Vector3=a.car.position
	tick(26)
	g.keys=[]
	check(a.car.position.distance_to(start)>2. and a.samples>.3,"Actual car motion builds the sample")
	# A separate controlled drive isolates the sample and checkpoint from traffic.
	g.terrain.begin_step()
	a.car.position=Vector3(-12.,0.,23.)
	g.player.position=a.car.position
	for n in 174:
		if a.pressure<53.:
			g.fart_cooldown=.0
			g.toot()
		a.car.set_meta("speed",9.)
		a.car.position.x+=.45
		g.player.position=a.car.position
		a.step(.05)
		if a.stage==2:break
	g.terrain.finish_step(g)
	book.read()
	check(a.stage==2 and book.step_for("alibi")==2 and a.anchor==a.DROP and g.windows_open,"Moving sample, vent and GPS to the restaurant")
	c.hold()
	check(not a.active and not a.guard.visible and not a.feed.visible and not a.car.has_meta("reserved") and not a.feed.pose.visible,"Suspend releases car, guard, passenger and camera")
	c.join("alibi")
	tick(6)
	check(a.stage==2 and a.active and a.car==g.current_car and a.feed.pose.visible and a.feed==rear
		and not a.car.get_node("Cockpit").passenger.visible,"Resume in the same cruiser with only the rear passenger")
	g.terrain.begin_step()
	a.car.position=a.DROP
	g.player.position=a.DROP
	a.car.set_meta("speed",.0)
	for i in 20:a.step(.05)
	check(not c.logbook.done.has("alibi") and a.active,"The police must be evaded first")
	g.heat=.0
	g.pursuit.reset(g)
	var balance:=g.wallet.balance
	for i in 19:a.step(.05)
	check(c.logbook.done.has("alibi") and g.wallet.balance==balance+680 and not a.active and a.guest.visible,"Barry walks free and pays once")
	for i in 121:a.step(.05)
	g.terrain.finish_step(g)
	check(not a.guest.visible and a.walking==.0 and a.feed.display.render_target_update_mode==SubViewport.UPDATE_DISABLED,"Off-duty camera and hidden passenger")
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(.28).timeout
	if not failures:print("PASS alibi")
	quit(failures)
