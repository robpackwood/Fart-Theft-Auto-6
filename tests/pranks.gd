extends SceneTree

class Stick extends "res://tests/test_driver.gd":
	var fire:=.0
	func axis(which:JoyAxis)->float:
		if which==JOY_AXIS_TRIGGER_RIGHT:return fire
		if which==JOY_AXIS_TRIGGER_LEFT:return 1.
		return .0

var g:Stick
var failures:=0

func _initialize()->void:call_deferred("run")

func check(ok:bool,label:String)->void:
	if ok:print("OK ",label)
	else:
		failures+=1
		push_error("FAIL "+label)

func key(code:Key)->void:
	var e:=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	g._unhandled_input(e)

func play(frames:int)->void:
	for i in frames:g._process(1./60.)

func run()->void:
	if not Stick.isolated_profile():
		quit(2)
		return
	g=Stick.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	g.mission=10
	g.wallet.award("Supplies",1350)
	g.player.position=Vector3.ZERO
	g.player.rotation=Vector3.ZERO
	for person in g.people:person.position=Vector3(76,0,46)
	for car in g.vehicle_obstacles:
		if car.position.length()<21.:car.position=Vector3(56,0,69)
	var rack:=g.pranks
	var person:=g.people[0]
	person.position=Vector3(-1.2,0,-7.)
	person.set_meta("garden_talk_until",g.game_time+55.)
	g.wallet.equip("blaster",1,115,"Plunger")
	play(30)
	print("Aim ",rack.focus," vs ",person," at ",rack.sight.aim," in ",root.get_visible_rect())
	check(rack.enabled and rack.sight.visible and rack.prop.visible and rack.focus==person,"Shoulder camera locks onto an off-centre local")
	key(KEY_X)
	play(21)
	check(rack.fired==1 and rack.contacts==1 and g.gas<=98.1 and person.get_meta("flee")>0. and not g.boxing.rival,"Plunger lands and spends juice without swinging a fist")
	g.pursuit.reset(g)
	g.heat=0.
	person.position=Vector3(56,0,46)
	var car:=g.cars[2]
	car.position=Vector3(.43,0.,-8.)
	g.wallet.equip("blaster",2,285,"Bean")
	play(51)
	check(rack.focus==car,"Also targets moving and parked vehicles")
	var before:=rack.fired
	g.fire=.96
	play(46)
	g.fire=.0
	check(rack.fired>=before+4 and rack.contacts>=4 and rack.shots.size()==rack.POOL,"Trigger repeats with a bounded flight pool")
	g.wallet.equip("blaster",3,490,"Horn")
	play(25)
	var gas:=g.gas
	key(KEY_X)
	play(24)
	check(g.gas<=gas-5.99 and g.bodywork.severity(car)>.0,"Sonic Toot rattles body panels")
	key(KEY_J)
	play(2)
	check(not rack.prop.visible and not rack.sight.visible and g.wallet.get_item("blaster")==0,"Cycle back to street fighting")
	key(KEY_BRACKETLEFT)
	play(2)
	check(rack.mode==3 and rack.enabled and g.wallet.balance==460,"Re-equip owned gear without paying")
	g.terrain.begin_step()
	g.player.position=Vector3(0,0,11.5)
	g.camera.position=Vector3(-3.2,1.7,11.5)
	g.camera.look_at(Vector3(23,1.16,11.5))
	car.position=Vector3(23,0,11.5)
	rack.focus=null
	rack.best=INF
	rack._candidate(car,rack._loc(car),rack.CROSS)
	check(not rack.focus,"An intervening building blocks the lock")
	g.terrain.finish_step(g)
	g.arrest()
	check(not rack.enabled and not rack.live and g.wallet.balance==0 and g.wallet.owns("blaster",3),"Loss clears effects but keeps purchases")
	g.queue_free()
	await process_frame
	await create_timer(.33).timeout
	if failures==0:print("PASS pranks")
	quit(failures)
