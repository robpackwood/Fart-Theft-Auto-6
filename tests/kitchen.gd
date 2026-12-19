extends SceneTree

const Driver:=preload("res://tests/test_driver.gd")
const Pressure:=preload("res://scripts/pressure_cooker.gd")
var failed:=0
var g:Node3D
var shift:Control
var s:Pressure

func _initialize()->void:call_deferred("run")

func check(ok:bool,label:String)->void:
	if ok:print("OK ",label)
	else:
		push_error(label)
		failed+=1

func input(id:int,pad:=false)->void:
	var e:InputEvent
	if pad:
		e=InputEventJoypadButton.new()
		e.button_index=id
	else:
		e=InputEventKey.new()
		e.keycode=id
	e.pressed=true
	root.push_input(e)
	e.pressed=false
	root.push_input(e)

func click(where:Vector2)->void:
	var event:=InputEventMouseButton.new()
	event.position=where
	event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=true
	g._input(event)

func shift_timing()->void:
	var p:=Pressure.new()
	var complete:=0
	for hz in [10,24,30,60,90,120]:
		for seed_id in 8:
			p.rng.seed=seed_id
			p.start()
			for frame in 71*hz:
				var delta:=1./float(hz)
				p.step(delta)
				for burner in 3:
					if p.ready(burner) and p.heat[burner]>=.79:
						p.strike(burner)
				if p.state==Pressure.FINISH:break
			if p.won and p.perfect==24 and p.points==5450 and p.longest==24 and p.time<65.:complete+=1
			else:print(hz," Hz run ",seed_id," ",p.solved," meals, ",p.perfect," perfect, ",p.points," at ",p.time)
	check(complete==48,"48 shifts at 10 to 120 Hz can hit all 24 gold windows")

func again()->void:
	g.lunch.board.slips[4].pressed.emit()
	shift=g.lunch.shift
	s=shift.chef
	s.rng.seed=3245

func run()->void:
	if not Driver.isolated_profile():
		quit(1)
		return
	shift_timing()
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g.lunch.start()
	var car:Transform3D=g.traffic[0].transform
	var clock:float=g.game_time
	var before:int=g.wallet.balance
	again()
	var room:Node3D=shift.kitchen
	check(shift.visible and room.eye.current and not g.camera.current and not g.game_interface.gameplay.visible,"Inside the restaurant with one kitchen camera")
	check(room.pans.size()==3 and room.eye.cull_mask==room.ROOM and room.eye.cull_mask&1==0,"Three pans and a private render layer")
	input(KEY_SPACE)
	g._process(.04)
	check(s.state==s.WORK and s.time>0.,"Space starts service")
	for j in 9:g._process(.1)
	check(shift.foley.size()==4 and shift.foley[3].stream==shift.BELL,"Start bell and three independent kitchen voices")
	var pot:int=s.queue[0]
	input(shift.KEYS[pot])
	check(s.misses==0 and s.early==1 and g.sound.last_riff==&"pip","Early tap squeaks without spilling")
	input(KEY_SPACE)
	var paused_at:=s.time
	for j in 28:g._process(.1)
	check(shift.stopped and s.time==paused_at and not g.paused,"Space pauses the kitchen clock separately")
	input(JOY_BUTTON_START,true)
	for j in 109:g._process(.1)
	check(shift.foley[s.recent].stream==shift.SPILL,"Last flying lid uses the spill recording")
	check(s.state==s.FINISH and s.misses==3 and not s.won and g.wallet.balance==before,"Three blown lids end the shift, without prize money")
	input(JOY_BUTTON_B,true)
	check(g.camera.current and not room.visible and g.lunch.board.slips[4].has_focus() and not shift.visible,"Circle returns to the order pad with focus")
	check(g.traffic[0].transform==car and g.game_time==clock,"Street traffic, clock and player stay put")
	again()
	var initial:=room.get_child_count()
	for run_id in 2:
		var pad:=run_id==0
		if pad:input(JOY_BUTTON_A,true)
		else:input(KEY_SPACE)
		for j in 2130:
			g._process(1./30.)
			for i in 3:
				if s.ready(i) and s.heat[i]>=.818:
					input(shift.PAD[i] if pad else shift.KEYS[i],pad)
			if s.state==s.FINISH:break
		check(shift.foley[s.recent].stream==shift.CLANK,"A successful pot lands with a clank")
		check(s.won and s.points==5450 and s.perfect==24,"Keyboard or controller service through the last order")
		check(g.wallet.balance==before+500 and g.lunch.top==5450,"Pay once on the last vent, even before the results appear")
		if run_id==0:
			for i in 16:g._process(.1)
			check(shift.result.visible and shift.receipt.text.contains("500"),"Shift receipt shows the first win and clean bonus")
	input(KEY_ESCAPE)
	check(g.camera.current and g.lunch.shift.kitchen==room and room.get_child_count()==initial,"Clocking out immediately restores the city and keeps the pool")
	var saved:=preload("res://scripts/lunch_rush.gd").new()
	saved.setup(g)
	check(saved.top==5450 and saved.total==0 and not saved.gold.has(true),"Saved kitchen score is independent of the delivery book")
	again()
	click(shift.start_area.get_center())
	for j in 23:g._process(.1)
	var hot:int=s.queue[0]
	check(s.ready(hot) and shift.foley[hot].stream==shift.SIMMER,"The hot burner audibly boils before a vent")
	click(Vector2(252+hot*388,380))
	check(s.solved==1 and shift.foley[hot].stream==shift.CLANK,"Clicking the visible pot vents that burner")
	click(shift.start_area.get_center())
	check(shift.stopped and shift.foley[hot].stream_paused,"Clicking pause also freezes the lid sound")
	click(shift.exit_area.get_center())
	check(not shift.visible and g.camera.current and not shift.foley[hot].stream_paused,"Leaving with the pointer restores the street")
	g.lunch.board.slips[3].pressed.emit()
	check(not g.game_interface.choice_overlay.visible and g.gas==100.,"Quick meal remains available after the shift")
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.35).timeout
	if not failed:print("PASS kitchen")
	quit(failed)
