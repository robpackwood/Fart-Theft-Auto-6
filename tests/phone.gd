extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
const Log:=preload("res://scripts/story_log.gd")
const Book:=preload("res://scripts/episodes.gd")
const Mail:=preload("res://scripts/station_mail.gd")
const T:=preload("res://scripts/air_type.gd")

var g:Node3D
var c:Node
var p:Control
var b:Log
var failures:=0

func _initialize()->void:
	call_deferred("run")

func check(ok:bool,words:String)->void:
	if ok:print("OK ",words)
	else:
		failures+=1
		push_error("FAIL "+words+"    active "+b.active+"    tracked "+b.tracked+"    mission "+str(g.mission))

func press(key:Key)->void:
	for on in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=key
		e.pressed=on
		root.push_input(e,true)

func pad(btn:JoyButton)->void:
	for on in [true,false]:
		var e:=InputEventJoypadButton.new()
		e.device=1
		e.button_index=btn
		e.pressed=on
		root.push_input(e,true)

func frame(count:=1)->void:
	for i in count:g._process(1./30.)

func read()->Log:
	var obj:=Log.new()
	obj.read()
	return obj

func hold()->void:
	pad(JOY_BUTTON_BACK)
	var id:=b.active
	check(p.visible and p.current()==id,"Controller finds "+id+" in progress")
	pad(JOY_BUTTON_A)
	pad(JOY_BUTTON_DPAD_RIGHT)
	pad(JOY_BUTTON_A)
	check(not p.visible and b.active=="" and g.running and not g.leaving_run and g.mission==10 and g.game_interface.visible,id+" held in the shared city")

func go(id:String)->void:
	press(KEY_TAB)
	p._select_tab(0,id)
	press(KEY_ENTER)
	press(KEY_ENTER)
	check(not p.visible and b.active==id and g.running and g.mission>=0 and g.game_interface.visible,id+" starts from the phone")

func skip(id:String)->void:
	if not b.active:b.begin(id)
	c.finish(id)
	c.resume_streets()

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	c=g.campaign
	p=c.phone
	b=c.logbook
	var lines_fit:=true
	for key in Book.ORDER:
		if not Mail.NOTES.has(key):lines_fit=false
		var size:=T.BODY.get_multiline_string_size(Book.INFO[key].text,HORIZONTAL_ALIGNMENT_LEFT,540,22)
		if size.y>137.:lines_fit=false
	for key in Mail.NOTES:
		if T.BODY.get_multiline_string_size(Mail.note(key)[3],HORIZONTAL_ALIGNMENT_LEFT,540,22).y>137.:
			print("Long transcript ",key)
			lines_fit=false
	check(lines_fit,"All jobs and transcripts fit the phone")
	g.game_interface.title_screen.play.pressed.emit()
	if g.game_interface.settings_panel.page=="players":g.game_interface.settings_panel.buttons[0].pressed.emit()
	check(p.visible and b.active=="" and b.tracked=="" and g.mission==10 and not g.wedding.active,"New career opens Jobs before accepting any mission")
	for id:String in Book.ORDER:
		p._select_tab(0,id)
		check(p.current()==id and p.buttons[0][1]==("jump" if id=="signal" else "go"),"Phone action from a clean start for "+id)
	c.join("signal")
	c.track("signal")
	c.replay_here("signal")
	c.finale.enter()
	check(p.visible and not c.finale.active and b.active=="" and c.gps=="","Direct joins, GPS, venue and studio respect the lock")
	press(KEY_ENTER)
	press(KEY_ENTER)
	check(p.current()=="buns","Locked studio finds an unfinished job")
	press(KEY_ENTER)
	press(KEY_ENTER)
	frame(2)
	var time:float=g.game_time
	var talk:float=g.wedding.call_left
	var pos:Vector3=g.player.position
	press(KEY_TAB)
	check(p.visible and p.current()=="buns" and c.frozen() and not g.game_interface.visible and not g.paused,"Tab opens on the active mission")
	g.keys=[KEY_W]
	press(KEY_F)
	frame(3)
	g.keys=[]
	check(g.game_time==time and g.wedding.call_left==talk and pos==g.player.position and g.mission==0,"Phone freezes play, dialogue and steering")
	press(KEY_RIGHT)
	check(p.tab==1 and p.current()=="express" and b.available_count(Book.RIDES)==Book.RIDES.size(),"All races are available")
	p._select_tab(0,"signal")
	press(KEY_ENTER)
	press(KEY_ENTER)
	check(p.tab==0 and p.current()=="buns" and b.active=="buns","Locked finale cannot suspend the current job")
	pad(JOY_BUTTON_LEFT_SHOULDER)
	check(p.tab==2 and p.current()=="open" and read().unread()==0,"The latest message and read receipt survive reload")
	pad(JOY_BUTTON_A)
	pad(JOY_BUTTON_A)
	check(p.tab==0 and p.current()=="buns","Message links to the job")
	pad(JOY_BUTTON_B)
	check(not c.frozen() and g.game_interface.visible and g.using_pad,"Controller closes the phone without venting")
	press(KEY_ESCAPE)
	check(g.paused and not g.game_interface.call_button.disabled,"Phone available while paused")
	g.game_interface.call_button.pressed.emit()
	check(p.visible and not g.paused and not g.game_interface.pause_screen.visible,"Pause opens phone with one modal")
	press(KEY_ESCAPE)
	press(KEY_F1)
	check(g.paused and g.game_interface.settings_panel.visible,"Controls stay accessible on F1")
	check(g.game_interface.settings_panel.guide.lines[8 * 4 + 1].text=="Esc  /  F1","Controls show F1 without developer notes")
	press(KEY_F1)
	check(not g.paused and not p.visible,"F1 returns to the street")
	press(KEY_TAB)
	check(b.available_count(Book.ORDER)==Book.required() and p.items.back()=="signal","Only the studio is locked")
	p._select_tab(0,"classic")
	press(KEY_ENTER)
	press(KEY_ENTER)
	check(p.switching and b.active=="buns","Switch has an explicit checkpoint confirmation")
	press(KEY_ESCAPE)
	check(not p.switching and b.active=="buns","Changing your mind keeps the current job")
	pad(JOY_BUTTON_A)
	pad(JOY_BUTTON_A)
	pad(JOY_BUTTON_A)
	check(not p.visible and b.active=="classic" and read().steps.has("buns") and not g.wedding.active,"Switch with controller saves the first job")
	press(KEY_TAB)
	p._select_tab(0,"buns")
	press(KEY_ENTER)
	press(KEY_ENTER)
	press(KEY_ENTER)
	check(b.active=="buns" and g.wedding.active and read().steps.has("classic"),"Switch back cleanly from a second job")
	var stage:Node3D=g.wedding.tour.show_art
	g.wedding._next(110,false)
	check(read().step_for("buns")==1,"Show transition writes a durable phone checkpoint")
	hold()
	check(not g.wedding.active and not stage.visible and not g.wedding.ui.current.visible and not stage.stereo.visible and read().step_for("buns")==1,"All show props retire on hold")
	frame(2)
	g.heat=1.
	press(KEY_TAB)
	press(KEY_ENTER)
	press(KEY_ENTER)
	check(b.active.is_empty() and g.heat==1. and g.banner.text.contains("police"),"Phone cannot clear a chase")
	g.heat=0.
	press(KEY_TAB)
	press(KEY_ENTER)
	press(KEY_RIGHT)
	press(KEY_ENTER)
	check(b.active=="" and b.tracked=="buns" and g.destination_map.has_pin(),"GPS sets a destination without starting the job")
	frame()
	press(KEY_ENTER)
	check(b.active=="buns" and g.mission==1 and g.wedding.tour.show_art==stage and stage.visible,"Walk-up start restores stage one on the original set")
	g.wedding.tour._finish()
	for i in 5:g.wedding.tick(6.,Vector3.INF)
	g.wedding.ui.dismiss()
	check(g.mission==10 and b.done.has("buns") and c.gps=="" and not g.wedding.active,"Contest results leave the next route up to you")
	go("wedding")
	check(g.wedding.active and not g.wedding.tour_active and g.mission==0,"Family side story starts separately")
	g.wedding._next(100,false)
	hold()
	go("wedding")
	check(g.mission==1,"Side story restores its own stage")
	hold()
	go("classic")
	g.mission=5
	frame()
	hold()
	go("classic")
	check(g.mission==5 and g.delivery_marker.visible and not g.wedding.active,"Classic rebuilds the sample stage")
	hold()
	skip("copies")
	skip("express")
	go("shift")
	check(g.lunch.shift.visible,"Story shift opens in the kitchen")
	var shift:Control=g.lunch.shift
	var chef:RefCounted=shift.chef
	press(KEY_SPACE)
	for i in 850:
		shift.step(.03)
		for j in 3:
			if chef.ready(j) and chef.heat[j]>=.8:shift._tap(j)
		if chef.level==1:break
	var tally:int=chef.points
	check(read().step_for("shift")==1 and read().service[1]==tally,"Breakfast checkpoint saves all six servings")
	hold()
	check(not g.lunch.shift.visible and g.camera.current,"Camera and clock return to the street")
	go("shift")
	press(KEY_SPACE)
	check(chef.level==1 and chef.points==tally and chef.solved==6,"Resume lunch with real score, misses and remaining meals")
	for i in 2000:
		shift.step(.03)
		for j in 3:
			if chef.ready(j) and chef.heat[j]>=.8:shift._tap(j)
		if chef.state==chef.FINISH and chef.wait<0.:break
	check(chef.won and b.done.has("shift") and read().service.is_empty(),"Complete dinner to earn all three orders")
	press(KEY_SPACE)
	check(not shift.visible and not g.paused and g.mission==10,"Finish a shift directly into story free roam")
	go("deli")
	check(g.lunch.active and g.lunch.order==1 and g.current_car==g.lunch.cart,"Deli order selects the right customer")
	g.lunch.cancel()
	check(b.active=="" and b.status("deli")=="RESUME","Cancelled order stays resumable")
	go("deli")
	g.lunch.serving=true
	g.lunch.elapsed=16.
	g.lunch.skip()
	frame()
	check(b.done.has("deli") and not g.lunch.active,"Delivery completion awards the lead")
	check(b.marks.has("deli") and not b.marks.deli,"A regular delivery is distinct from gold")
	var old:Transform3D=g.people[12].transform
	var count:int=g.cars.size()
	go("dash")
	var nodes:int=g.dash.get_child_count()
	check(g.dash.active and not g.cars[0].visible and g.people[12].transform!=old,"Sprint temporarily borrows the crowd")
	hold()
	check(not g.dash.active and not g.dash.visible and g.cars[0].visible and g.people[12].transform.is_equal_approx(old),"Restore spectators and parked cars on the street")
	go("dash")
	g.dash.elapsed=13.2
	g.dash.index=7
	g.dash.hits=7
	g.dash._finish()
	g.dash._back()
	check(g.dash.get_child_count()==nodes and b.best.get("dash")==13200 and b.done.has("dash"),"Replay uses one course and writes real race time")
	check(read().marks.get("dash",false),"The seven-seat sprint earns a clean result")
	skip("fondue")
	go("club")
	check(g.club.active and g.boxing==g.club,"Rooftop loads its combat controls")
	hold()
	check(not g.club.active and g.boxing!=g.club,"Street controls restored on hold")
	skip("club")
	check(Book.unlocked("dock",b.done) and not b.done.has("coast"),"The port remains open with two clues")
	skip("chili")
	go("coast")
	check(c._objective_met("coast",240000) and not c._objective_met("coast",240001),"Use the coast silver cutoff")
	check(g.coastal_drive and g.current_car and g.coast_clock.ready,"Lap starts in the coastal car")
	hold()
	check(not g.coastal_drive and not g.coast_clock.ready,"Lap markers retire")
	skip("dock")
	go("tax")
	var rig:Node3D=g.tax.truck
	g.tax._next()
	hold()
	check(not g.tax.active and not g.tax.props.visible and rig not in g.vehicle_obstacles,"Leave no invisible pickup in collision queries")
	go("tax")
	check(g.tax.stage==1 and g.tax.truck==rig and g.current_car==rig and g.cars.size()==count+1 and g.vehicle_obstacles.count(rig)==1,"Resume the heist without duplicate vehicles")
	hold()
	var disk:=read()
	check(not disk.locked and disk.started and disk.done==b.done and disk.steps==b.steps,"Mixed activities still form a valid save")
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(.3).timeout
	if failures==0:print("PASS phone")
	quit(failures)
