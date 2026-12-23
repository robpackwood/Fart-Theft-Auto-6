extends SceneTree
const Line:=preload("res://scripts/metro_line.gd")

class Driver extends "res://tests/test_driver.gd":
	var left:=Vector2.ZERO
	var right:=Vector2.ZERO
	func axis(id:JoyAxis)->float:
		match id:
			JOY_AXIS_LEFT_X:return left.x
			JOY_AXIS_LEFT_Y:return left.y
			JOY_AXIS_RIGHT_X:return right.x
			JOY_AXIS_RIGHT_Y:return right.y
		return .0

var g:Driver
var r:Node
var failures:=0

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

func check(ok:bool,what:String)->void:
	if ok:print("OK ",what)
	else:
		failures+=1
		push_error(what+"   "+str(r.local))

func tick(n:int,move:=Vector2.ZERO)->void:
	g.left=move
	for i in n:g._process(.05)
	g.left=Vector2.ZERO

func walk(z:float)->void:
	for i in 205:
		if absf(r.local.z-z)<.153:break
		tick(1,Vector2(0,signf(z-r.local.z)).rotated(r.yaw))
	tick(5)

func beat(green:bool)->void:
	for frame in 340:
		if r.job.ready() and r.cooldown<=.0 and r.job.on_beat()==green:break
		if g.wrecks.dead or not r.job.active:return
		tick(1)
	press(JOY_BUTTON_RIGHT_SHOULDER,true)

func board()->void:
	for i in 120:
		if r.line.docked(r.stop.index):break
		tick(1)
	press(JOY_BUTTON_Y,true)
	tick(56)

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
	r=g.metro.ride
	preload("res://tests/railway.gd").exercise(g.metro,check)
	var a:Line=g.metro.tracks[0]
	var b:Line=g.metro.tracks[1]
	for line:Line in [a,b]:
		var index:=line.last
		var way:=line.direction
		for stop in [0,line.ROWS[line.id].size()-1]:
			line.reset(stop,1)
			var correct:=line.displays.size()==8
			for panel in line.displays:
				correct=correct and panel.text.ends_with(line.terminal().to_upper())
			var lead:=1 if stop==0 else 0
			correct=correct and line.lamps[lead].visible and not line.lamps[1-lead].visible
			correct=correct and line.ends[lead].material_override==line.head and line.ends[1-lead].material_override==line.tail
			check(correct,"Headlights, tail lamps and all eight signs point to "+line.terminal())
		line.reset(index,way)
	var clear:=true
	for s:Dictionary in g.metro.stops:
		g.player.position=s.step
		clear=clear and g.city.clear_at(s.step,.348) and r.entrance()==s
	check(clear and g.metro.stops.size()==10,"All 10 street lifts are reachable")
	var origin:Dictionary=a.stations[2]
	g.player.position=origin.step
	g.heat=1.
	press(KEY_E)
	check(not r.active,"Lose heat before taking a train")
	g.heat=.0
	tick(4)
	check(r.hud.callout.visible,"Lift prompt")
	press(KEY_E)
	tick(15)
	check(r.active and not r.aboard and r.hub() and not g.game_interface.gameplay.visible,"Lift to Junction")
	var x:=a.elapsed
	press(KEY_ESCAPE)
	tick(5)
	check(g.paused and g.metro.audio[0].muted and is_equal_approx(x,a.elapsed) and not r.layer.visible,"Pause freezes timetable")
	press(KEY_ESCAPE)
	press(JOY_BUTTON_A,true)
	tick(16)
	check(r.line==b and r.hub() and not g.paused,"Interchange at Junction")
	var way:int=r.way
	press(KEY_Q)
	tick(18)
	check(b.direction==-way and b.target==1,"Call the service in the other direction")
	board()
	var open:=true
	for leaf in b.doors:
		var shift:=absf(leaf.position.z-leaf.get_meta("closed"))
		open=open and (shift>.798 if leaf.position.x*r.stop.side>.0 else shift<.001)
	check(open and r.aboard and not r.crossing,"Only the platform-facing doors open")
	press(JOY_BUTTON_RIGHT_STICK,true)
	g.right=Vector2(.41,-.25)
	var yaw:float=r.yaw
	tick(7)
	g.right=Vector2.ZERO
	check(not g.player.visible and r.first and not is_equal_approx(yaw,r.yaw),"Right stick pans the passenger view")
	yaw=r.yaw
	var mouse:=InputEventMouseMotion.new()
	mouse.relative=Vector2(60,20)
	g._input(mouse)
	check(is_equal_approx(angle_difference(yaw,r.yaw),-.246),"Mouse pans the passenger view without a button")
	press(KEY_C)
	var fuel:=g.gas
	press(KEY_F)
	tick(3)
	check(g.gas<fuel and r.job.clouds.size()==3 and r.job.clouds[r.coach()].visible,"Free ride fart and pooled clouds")
	walk(12.)
	check(r.coach()==2 and r.local.z>11.,"Walk through both gangways")
	tick(32)
	var aligned:=true
	for i in 44:
		tick(1)
		aligned=aligned and g.player.position.distance_to(b.car.transform*r.local)<.003
	check(not g.metro.audio[1].muted and g.metro.audio[1].voices.sleepers.playing and b.running and aligned,"Stay aligned while moving over the street grid")
	var target:int=b.target
	press(KEY_E)
	check(r.exit_next,"Request a stop")
	for i in 400:
		if not r.aboard:break
		tick(1)
	check(not r.aboard and r.stop.index==target,"Disembark after the train stops")
	press(JOY_BUTTON_B,true)
	tick(16)
	check(not r.active and g.player.visible and g.game_interface.gameplay.visible and g.player.position.distance_to(b.stations[target].step)<.36,"Street exit and restored controls")
	c.join("brown")
	tick(12)
	check(r.active and r.job.active and r.stop.index==3,"Phone job opens at Buns Square")
	board()
	check(r.aboard and r.coach()==0,"Board car one")
	press(KEY_F)
	check(r.job.hits==0 and r.job.misses==0,"An open door cannot cost a life")
	beat(true)
	var book:=preload("res://scripts/story_log.gd").new()
	book.read()
	check(r.job.car==1 and c.logbook.step_for("brown")==1 and book.step_for("brown")==1 and book.active=="brown" and c.logbook.issue.is_empty(),"First filter checkpoint and disk recovery")
	walk(0.)
	for i in 3:beat(false)
	check(g.wrecks.dead and r.job.car==1,"Three blowbacks end this attempt")
	tick(59)
	check(not g.wrecks.dead and r.job.retries>0 and r.job.car==1 and r.job.misses==0 and not g.game_interface.gameplay.visible,"Retry in the same car with assistance")
	press(KEY_G)
	tick(18)
	check(not r.active and c.logbook.active=="" and c.logbook.step_for("brown")==1,"Leave mid-challenge without losing progress")
	c.join("brown")
	tick(13)
	board()
	walk(.0)
	beat(true)
	beat(true)
	check(r.job.car==2 and c.logbook.step_for("brown")==2,"Second filter and second checkpoint")
	walk(10.81)
	var cash:=g.wallet.balance
	for i in 3:beat(true)
	tick(69)
	check(not r.active and c.logbook.done.has("brown") and c.logbook.active=="" and g.wallet.balance==cash+540 and not c.pending_return,"Third filter, payout and street return")
	book.read()
	check(book.done.has("brown") and book.steps.is_empty() and book.active.is_empty() and c.logbook.issue.is_empty(),"Completion and score survive restart")
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(.22).timeout
	if not failures:print("PASS metro")
	quit(failures)
