extends SceneTree

class Driver extends "res://tests/test_driver.gd":
	var left:=Vector2.ZERO
	func axis(id:JoyAxis)->float:
		if id==JOY_AXIS_LEFT_X:return left.x
		if id==JOY_AXIS_LEFT_Y:return left.y
		return .0

const Log:=preload("res://scripts/story_log.gd")
const AudioShutdown:=preload("res://tests/audio_shutdown.gd")
var g:Driver
var c:Node
var s:RefCounted
var job:Node
var failures:=0

func _initialize()->void:call_deferred("run")

func expect(ok:bool,words:String)->void:
	if ok:print("OK ",words)
	else:
		failures+=1
		push_error("FAIL "+words+"   "+job.id+" round "+str(job.stage)+"   "+str(s.on_floor))

func read()->Log:
	var book:=Log.new()
	book.read()
	return book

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

func run_for(n:int,move:=Vector2.ZERO)->void:
	g.left=move
	for i in n:g._process(1./30.)
	g.left=Vector2.ZERO

func walk_to(pt:Vector2,n:=95)->bool:
	for i in n:
		if not job.playing:return false
		if job.passed>0.:return true
		var p:Vector2=job.office.runner if job.id=="board" else job._pos()
		if p.distance_to(pt)<.091:return true
		run_for(1,p.direction_to(pt))
	return false

func start(id:String)->bool:
	if c.logbook.active=="":c.join(id)
	run_for(2)
	expect(job.active and g.destination_map.has_pin() and g.destination_map.destination==job.venue.step,"Street GPS points to "+id)
	for n in 36:
		run_for(1,Vector2.UP)
		if job.playing:break
	expect(job.playing and s.inside,"Walk in to start "+id)
	if job.playing:
		for i in 68:
			if not s.passage.active:break
			run_for(1)
		run_for(12)
	return job.playing

func clear_order()->void:
	walk_to(job.SPOUT)
	for i in 180:
		if absf(job.gauge-job.target)<job.tolerance*.89:break
		run_for(1)
	press(JOY_BUTTON_RIGHT_SHOULDER,true)
	expect(job.carrying,"Green froth window awards the cup")
	walk_to(job.aim)
	expect(job.passed>0.,"Cup delivered to the correct table")

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	c=g.campaign
	job=c.shifts
	s=g.stores
	g._start_run(true)
	c.live=true
	c.logbook.start()
	if not start("froth"):
		quit(1)
		return
	walk_to(job.SPOUT)
	press(KEY_ESCAPE)
	var before:float=job.remaining
	run_for(35)
	expect(job.paused and job.remaining==before,"Pause protects the serving clock")
	press(KEY_ENTER)
	clear_order()
	run_for(50)
	press(JOY_BUTTON_START,true)
	press(JOY_BUTTON_B,true)
	expect(not job.active and not s.inside and read().step_for("froth")==1,"Controller can hold at a saved round")
	if start("froth"):
		expect(job.stage==1,"Resume at order two")
		walk_to(job.SPOUT)
		for i in 3:
			for n in 100:
				if absf(job.gauge-job.target)>job.tolerance:break
				run_for(1)
			press(KEY_F)
			run_for(12)
		expect(g.wrecks.dead and not s.inside and read().failed.has("froth"),"Three bad toots give a death with a stored retry")
		run_for(84)
		if start("froth"):
			expect(job.assists==1 and job.stage==1,"Fairer timing on retry without erasing the first order")
			for i in 2:
				clear_order()
				run_for(63)
	expect(not job.active and c.logbook.done.has("froth") and g.wallet.balance>=280,"Paid coffee job returns to the street")
	if start("spin"):
		for i in 3:
			for j in 200:
				if job.playback<=0.:break
				run_for(1)
			if i==0:
				var again:PackedInt32Array=job.pattern.duplicate()
				press(KEY_R)
				expect(job.playback>0. and job.pattern==again,"Repeat the same drum call for practice")
				run_for(87)
			for drum in job.pattern:
				walk_to(job.DRUMS[drum])
				press(KEY_F)
				run_for(11)
			expect(job.passed>0.,"Memory sequence of "+str(i+2))
			run_for(51)
	expect(c.logbook.done.has("spin"),"Sock ransom paid")
	for key in ["buns","copies"]:
		c.logbook.begin(key)
		c.logbook.complete(key)
	if start("pickle"):
		var last_width:=.0
		for i in 3:
			walk_to(job.PICKUP)
			var tray:MeshInstance3D=job.art.delivery
			var sub:=tray.get_node_or_null("Hoagie") as MeshInstance3D
			expect(sub!=null and sub.is_visible_in_tree(),"Fresh sub attached to tray "+str(i+1))
			if sub:
				var food:AABB=sub.transform*sub.get_aabb()
				var board:=tray.get_aabb()
				expect(absf(food.position.y-board.end.y)<.001,"Paper rests on tray")
				expect(food.size.x>last_width and food.size.x<=board.size.x and food.size.z<=board.size.z,"Larger order still fits")
				last_width=food.size.x
			if i==0:press(KEY_F)
			for n in 135:
				if job.whir and job.delay<=0.:break
				run_for(1)
			press(JOY_BUTTON_A,true)
			expect(job.count>0 and job.slips==(1 if i==0 else 0),"Only slicer noise covers the fart")
			walk_to(job.aim)
			run_for(64)
	expect(c.logbook.done.has("pickle"),"Three subs served")

	if start("board"):
		strike(Vector2(0,1.14))
		expect(job.passed>.0,"First chair enters the lift")
		run_for(60)
		walk_to(Vector2(-2.865,2.08))
		strike(Vector2(-2.865,.235))
		strike(job.office.wheel+job.office.goal.direction_to(job.office.wheel)*1.89)
		expect(job.passed>.0,"A second shot gets around the pot")
		run_for(60)
		walk_to(Vector2(3.65,2.12))
		strike(Vector2(3.65,.737))
		walk_to(Vector2(-.83,2.298))
		strike(job.office.wheel+job.office.goal.direction_to(job.office.wheel)*1.42)
		expect(job.stage==2 and job.passed>.0,"Deliver the chairman on two shots")
		run_for(61)
	expect(c.logbook.done.has("board") and not s.inside and not job.active,"Elevator returns to street")
	for id in ["board","spin","pickle","froth"]:expect(read().done.has(id),id+" saved")
	await AudioShutdown.finish(self,g)
	if failures==0:print("PASS shifts")
	quit(1 if failures else 0)

func strike(pt:Vector2)->void:
	var game:Node3D=job.office
	walk_to(pt)
	print("Push from ",game.runner," chair ",game.wheel," aim ",game._aim())
	press(KEY_F)
	for i in 80:
		run_for(1)
		if not game.rolling:break
	print("Landed at ",game.wheel)
