extends SceneTree

const Pilot:=preload("res://scripts/race_pilot.gd")
const Line:=preload("res://scripts/race_line.gd")
class Driver extends "res://tests/test_driver.gd":
	var pilot:Pilot
	func axis(id:JoyAxis)->float:
		if pilot:
			match id:
				JOY_AXIS_LEFT_X:return pilot.steering
				JOY_AXIS_TRIGGER_RIGHT:return maxf(.0,pilot.pedal)
				JOY_AXIS_TRIGGER_LEFT:return maxf(.0,-pilot.pedal)
		return .0
const Log:=preload("res://scripts/story_log.gd")
var g:Node3D
var race:Node3D
var c:Node
var failures:=0

func _initialize()->void:
	call_deferred("run")

func check(ok:bool,words:String)->void:
	if ok:print("OK ",words)
	else:
		push_error("FAIL "+words+"    "+str(g.player.position))
		failures+=1

func input(code:int,pad:=false)->void:
	for on in [true,false]:
		var e:InputEvent
		if pad:
			e=InputEventJoypadButton.new()
			e.button_index=code
			e.device=0
		else:
			e=InputEventKey.new()
			e.keycode=code
		e.pressed=on
		root.push_input(e,true)

func sim(t:float,keys:Array=[])->void:
	g.keys=keys
	for i in roundi(t*60.):g._process(1./60.)
	g.keys=[]

func read()->RefCounted:
	var result:=Log.new()
	result.read()
	return result

# Drive each race by analog controls in the live city. No position changes,
# gate edits, ghost cars, checkpoint shortcuts or elapsed-time overrides.
func drive(speed:float)->void:
	var route:Line=race.line
	var e=race.player
	var car:Node3D=e.car
	var brain:=Pilot.new()
	brain.attach(route,car,1.5,speed)
	e.pilot=brain
	e.cap=speed
	g.pilot=brain
	var dt:=1./30.
	var seen:=0
	var no_jumps:=true
	var top:=.0
	var boost:=.0
	for frame in 30*195:
		if g.vehicle_effects.dynamics:
			e.drive=g.vehicle_effects.dynamics
			e._scan(g,dt)
		brain.plan(dt,e.gate,g.city.road_grip())
		g.keys=[KEY_SPACE] if brain.handbrake else []
		if e.recent>4. or e.parked>4.:input(KEY_G)
		g._process(dt)
		if e.gate!=seen:
			no_jumps=no_jumps and e.gate==seen+1 and e.passed.size()==e.gate
			seen=e.gate
		top=maxf(top,car.get_meta("speed"))
		boost=maxf(boost,g.nitrous.power)
		if e.done or not race.active:break
		if frame%30==0:await process_frame
	g.keys=[]
	g.pilot=null
	print("Time ",race.id,"   ",e.clock,"   place ",race.place,"    resets ",e.resets,"   rivals ",race.roster[1].progress)
	check(race.phase==race.RESULT and e.done and seen==route.gate.size() and no_jumps,"Every gate in order, including through bends")
	check(top>speed*.79 and e.stamp<=e.clock and e.stamp>route.length/75.,"Speed, timing and finish fraction")
	if race.bonus:check(boost>.3,"Full evidence award boosts the launch")
	var all_live:=true
	for rival in race.roster.slice(1):
		all_live=all_live and rival.car.visible and rival.car in g.vehicle_obstacles and rival.progress>route.length*.4 and rival.clock>1.
	check(all_live,"Opponents race real vehicles in the city")
	sim(.4)

func countdown(pad:bool)->void:
	var p:Vector3=g.player.position
	input(JOY_BUTTON_A if pad else KEY_ENTER,pad)
	sim(.8,[KEY_W])
	check(g.sound.voices.last.ends_with("_3"),"Spoken count starts with three")
	check(race.phase==race.COUNT and g.player.position==p and race.count>2.,"No false starts")
	sim(2.23)
	check(g.sound.voices.last.ends_with("_go"),"Spoken release")
	check(race.phase==race.GO and race.player.clock<.1,"Clock begins at GO")

func loss()->void:
	await drive(12.)
	check(not race.won and not c.logbook.done.has("express") and c.logbook.active=="express","A loss holds the case at the race")
	check(read().failed.get("express",0)==1,"Loss persisted before leaving")
	input(KEY_ENTER)
	check(race.phase==race.GRID and race.player.gate==0 and not race.assist,"Retry returns to the grid")
	c.logbook.loss("express")
	race.again()
	check(race.assist and race.roster[1].pilot.pace<1.,"Second defeat unlocks pace assistance")

func win(job:String,pad:bool)->void:
	var car:Node3D=g.current_car
	var cash:int=g.wallet.balance
	check(race.id==job and race.active and g.mission==14,"Race starts at "+job)
	countdown(pad)
	await drive(34.)
	if not race.won:
		input(KEY_ENTER)
		countdown(pad)
		await drive(35.)
	var disk:=read()
	check(race.won and disk.done.has(job) and disk.best.get(job,-1)==race.score_ms and race.score_ms>0,"Official time persisted at finish of "+job)
	check(disk.marks.has(job) and (job!="express" or not disk.marks[job]),"Record the result and retain an earlier loss on the opening race")
	check(g.wallet.balance>=cash+c.Book.INFO[job].pay,"Story prize credited")
	input(JOY_BUTTON_A if pad else KEY_ENTER,pad)
	sim(.1)
	check(g.mission==10 and not race.active and not race.visible and not race.board.visible and c.gps=="" and not c.Book.unlocked("signal",c.logbook.done),"Race win leaves GPS clear and the studio locked")
	check(g.current_car==car and not car.has_meta("on_grid") and g.game_interface.driving_card.visible and g.game_interface.score_label.get_parent().visible,"Loan car remains driveable and street HUD returns")
	check(not g.pursuit.active and g.heat==.0,"Closed event has no stray police pursuit")

func run()->void:
	if not Driver.isolated_profile():
		quit(1)
		return
	var book:=Log.new()
	book.start()
	for id in ["buns","copies"]:
		book.begin(id)
		book.complete(id)
	seed(891)
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	c=g.campaign
	race=c.race
	c.play()
	c.join("express")
	var lineup:Node3D=race.roster[1].car
	var parts:int=race.furniture.get_child_count()
	var population:int=g.vehicle_obstacles.size()
	check(race.roster[1].cabin and race.roster[1].cabin.passenger.visible,"Pip drives the courier car")
	check(race.phase==race.GRID and race.board.visible and race.furniture.visible and g.current_car==race.player.car,"Car grid and intro")
	check(race.line.through(Vector2(179,115),Vector2(179,115),0)==false,"Stationary cars cannot cross a plane")
	var p:=Line.flat(g.player.position)
	var tangent:Vector2=race.line.direction(race.line.gate[0])
	var mark:Vector2=race.line.point(race.line.gate[0])
	check(race.line.through(mark-tangent*12.,mark+tangent*13.,0) and not race.line.through(mark+tangent,mark-tangent,0),"High speed swept gate and direction")
	var off:=mark+Line.right(tangent)*7.
	check(not race.line.through(off-tangent,off+tangent,0),"Outside the gate does not count")
	input(KEY_TAB)
	check(c.phone.visible,"Phone during lineup")
	c.hold()
	check(not c.phone.visible and not lineup.visible and lineup not in g.vehicle_obstacles and not race.active and not race.board.visible,"Putting the race on hold retires the field")
	c.join("express")
	check(Line.flat(g.player.position)==p and race.roster[1].car==lineup,"Rejoin uses the same car at the same spot")
	countdown(false)
	sim(.4,[KEY_W])
	input(KEY_M)
	var t:float=race.player.clock
	sim(1.,[KEY_W])
	check(race.expanded and race.player.clock==t and not g.destination_map.visible,"Course map pauses timing")
	input(JOY_BUTTON_A,true)
	sim(.65,[KEY_W])
	input(JOY_BUTTON_LEFT_SHOULDER,true)
	check(race.player.resets==1 and race.freezing>1.6 and race.player.clock>t,"Manual recovery from controller preserves clock")
	input(KEY_G)
	check(race.player.resets==1,"No recovery spam")
	var stopped:float=race.player.clock
	input(JOY_BUTTON_BACK,true)
	sim(.55)
	check(c.phone.visible and race.player.clock==stopped,"Phone pauses the race clock and opponents")
	c.close_phone()
	sim(1.85)
	check(race.freezing==0. and race.player.clock>stopped+1.7,"Recovery costs real race time")
	race.again()
	countdown(false)
	await loss()
	await win("express",false)
	var balance:int=g.wallet.balance
	for retry in 4:
		c.join("express")
		check(race.roster[1].car==lineup and g.vehicle_obstacles.size()==population and race.furniture.get_child_count()==parts,"Vehicles and gates are reused on replay")
		c.hold()
	check(balance==g.wallet.balance and c.logbook.best.has("express"),"Rejoining does not duplicate the prize")
	for id in ["shift","fondue","club","chili","coast"]:
		c.logbook.begin(id)
		c.logbook.complete(id)
	c.join("dock")
	check(g.city.wet and not race.bonus and g.gas==66. and g.current_car.position.y>30.,"Two leads open the wet grid on top of the hill")
	c.hold()
	for id in ["deli","dash"]:
		c.logbook.begin(id)
		c.logbook.complete(id)
	c.join("dock")
	check(race.bonus and g.gas==100. and race.roster.size()==3,"Third branch supplies an extra launch")
	await win("dock",true)
	c.logbook.begin("tax")
	c.logbook.complete("tax")
	c.join("final")
	check(not g.city.wet and g.city.golden_hour and g.current_car.position.y>30.,"Dry sunset grid in Port Puff")
	await win("final",false)
	check(race.furniture.get_child_count()==parts and race.cars.size()==8,"Bounded gate and rival pools across all courses")
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(.26).timeout
	if failures==0:print("PASS races")
	quit(failures)
