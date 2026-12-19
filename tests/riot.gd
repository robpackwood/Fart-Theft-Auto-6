extends SceneTree
class Driver extends "res://tests/test_driver.gd":
	var swing:=.0
	var guard:=.0
	func axis(id:JoyAxis)->float:
		if id==JOY_AXIS_TRIGGER_RIGHT:return swing
		if id==JOY_AXIS_TRIGGER_LEFT:return guard
		return .0

var g:Driver
var b:RefCounted
var event:RefCounted
var failures:=0
func _initialize()->void:call_deferred("run")
func press(k:int,pad:=false)->void:
	for down in [true,false]:
		var key:InputEvent
		if pad:
			key=InputEventJoypadButton.new()
			key.button_index=k
		else:
			key=InputEventKey.new()
			key.keycode=k
		key.pressed=down
		root.push_input(key,true)
func tick(n:int)->void:
	for i in n:g._process(.05)
func check(ok:bool,title:String)->void:
	if ok:print("OK ",title)
	else:
		failures+=1
		push_error("FAIL "+title+" stage "+str(event.stage)+" opponent "+str(event.opponent)+" hp "+str(b.strength)+" at "+str(g.player.position))

func wait_for_bout()->void:
	for i in 210:
		if b.rival or not event.active:break
		tick(1)
	print("Fight ",event.stage," ready ",b.rival," time ",event.phase," gap ",event.opponent.position.distance_to(g.player.position) if event.opponent else .0)

func duel()->void:
	wait_for_bout()
	if not b.rival:return
	var initial:int=event.stage
	for i in 146:
		if not b.rival or event.stage!=initial or g.wrecks.dead:break
		g.swing=.0
		if b.streak>=2 and b.combo>.0 and g.fart_cooldown<=.0:press(JOY_BUTTON_RIGHT_SHOULDER,true)
		elif b.swing<.072:
			if initial==1:g.swing=.9
			else:press(KEY_X)
		tick(1)
	g.swing=.0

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
	var m:=g.midway
	event=m.fight
	b=g.boxing
	c.join("riot")
	tick(3)
	check(event.active and event.stage==0 and g.destination_map.mission_stop()==m.booths[0],"Fair job and first optional tasting")
	for i in event.TASTES:
		g.player.position=m.booths[i]
		tick(10)
		press(JOY_BUTTON_X,true)
	check(event.flavour==3 and g.wallet.balance==0,"Three complimentary samples in order")
	g.player.position=m.SITE+Vector3.BACK*.73
	tick(4)
	press(KEY_F)
	tick(9)
	check(event.stage==1 and m.crowd.booked and event.credit and event.food.thrown>=7 and event.food.tray.size()==18,"Fart starts the riot with a capped food pool")
	var live:=true
	for i in event.PAIRS:
		var p:Node3D=m.crowd.locals[i]
		live=live and p.has_meta("spar_pose") and p.get_meta("spar_pose").influence>.0
	check(live,"Four pairs join the melee")
	duel()
	check(b.wins==1 and event.delay>.0 and g.heat==.0 and b.amount_due==0 and not g.wrecks.dead,"Keyboard gas, controller combo and win")
	var saved:=preload("res://scripts/story_log.gd").new()
	saved.read()
	check(saved.active=="riot" and saved.step_for("riot")==2 and saved.tasters==3 and saved.issue.is_empty(),"First victory on disk")
	tick(48)
	wait_for_bout()
	check(b.rival and b.festival and b.limit==5 and event.stage==2,"Second fighter has a double attack")
	for i in 233:
		if g.wrecks.dead:break
		tick(1)
	check(g.wrecks.dead and not event.credit and event.stage==2,"Second Wind is spent before a knockout")
	tick(61)
	check(event.retries==1 and not g.wrecks.dead and event.credit and event.stage==2,"Retry this round, no replay of the first")
	duel()
	tick(50)
	wait_for_bout()
	check(b.rival and event.stage==3,"Final bout")
	g.guard=1.
	for i in 100:
		if event.food.watch>.0:break
		tick(1)
	check(event.food.watch>.0 and event.food.lid.visible,"Hot dish warning")
	var hp:int=b.strength
	g.guard=.0
	press(KEY_X)
	tick(5)
	check(b.strength==hp and b.word.text=="CLANG!","Tray blocks button mashing")
	var before:int=event.cheers
	g.guard=1.
	tick(26)
	check(b.stamina==3 and event.cheers>before,"Block the hot dish")
	g.guard=.0
	tick(2)
	duel()
	check(event.celebration>0. and event.food.gold.visible,"Present the trophy")
	tick(85)
	check(not event.active and c.logbook.done.has("riot") and g.wallet.balance==720 and not m.crowd.booked and c.logbook.tasters==0,"Return to street with one payout")
	g.player.position=m.SITE
	tick(4)
	press(KEY_F)
	tick(8)
	check(event.active and event.stage==1 and c.logbook.active=="riot","Fart in free roam can start another riot")
	g.player.position=m.MOUTH+Vector3.BACK*4.
	tick(68)
	check(not event.active and c.logbook.active=="" and not b.rival and not event.food.gold.visible,"Walk away and release all actors")
	c.join("riot")
	tick(8)
	check(event.active and event.stage==1 and event.food.tray.size()==18,"Resume with same pool")
	c.hold()
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(.27).timeout
	if not failures:print("PASS riot")
	quit(failures)
