extends SceneTree

class Controller extends "res://tests/test_driver.gd":
	var trigger:=0.
	var defend:=0.
	func axis(id:JoyAxis)->float:
		if id==JOY_AXIS_TRIGGER_RIGHT:return trigger
		if id==JOY_AXIS_TRIGGER_LEFT:return defend
		return 0.

var g:Node3D
var p:Node3D
var failed:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
	if ok:print("OK ",label)
	else:
		failed+=1
		push_error(label)

func key(k:Key)->void:
	var press:=InputEventKey.new()
	press.keycode=k
	press.pressed=true
	g._unhandled_input(press)

func play(t:float)->void:
	for i in roundi(t*60.):g._process(1./60.)

func place()->void:
	g.terrain.begin_step()
	g.boxing.reset()
	g.pursuit.reset(g)
	g.heat=0.
	g.gas=100.
	g.player.rotation=Vector3.ZERO
	g.player.position=Vector3.ZERO
	p.position=Vector3(0,0,-1.21)
	p.rotation=Vector3(0,PI,0)
	p.set_meta("flee",0.)
	g.fart_cooldown=0.
	g.panic.reset(p)
	g.terrain.finish_step(g)

func run()->void:
	if not Controller.isolated_profile():
		quit(1)
		return
	g=Controller.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	var b:RefCounted=g.boxing
	for car in g.vehicle_obstacles:car.hide()
	for person in g.people:person.position=Vector3(8,0,-23)
	p=g.people[0]
	place()
	g.message_time = 0.0
	g.street_guide.missed(g)
	check(g.banner.visible and g.banner.text.contains("FIGHT"),"A missed swing explains how to start")
	key(KEY_X)
	play(.23)
	print("First ",p.position," vs ",g.player.position," strength ",b.strength)
	check(b.rival==p and b.strength==b.limit-1 and b.card.visible,"First exchange animates and scores")
	check(not g.banner.visible, "The approach tip retires as soon as the fight starts")
	g.message("Never trust a silent right hook.")
	play(.02)
	check(not g.banner.get_rect().intersects(b.card.get_rect()), "Fight meter and notices are kept clear")
	g._toggle_pause()
	var old:float=b.waiting
	play(.38)
	check(b.waiting==old and b.rival==p,"Pause holds the exchange")
	g._toggle_pause()
	play(.16)
	key(KEY_X)
	play(.22)
	check(b.streak==2 and b.combo>0. and g.hud.text.contains("Fart now!"),"Two swings open the special")
	g.gas=3.
	play(.02)
	check(not b.next.text.contains("FINISH") and g.hud.text.contains("Out of gas"),"Finisher prompts respect the fuel gauge")
	g.gas=100.
	key(KEY_F)
	play(.05)
	check(b.wins==1 and b.rival==null and g.gas<100. and p.get_meta("flee")>0.,"Gas finish releases the opponent")
	check(g.pursuit.active and not p.get_meta("spar_pose").influence,"A street fight draws the police and clears the skeleton pose")
	var cash:int=g.wallet.balance
	check(b.amount_due>0 and b.purse.visible,"Street victory leaves a physical wallet")
	g.interact()
	check(g.wallet.balance>cash and b.amount_due==0 and not b.purse.visible and not b.rob(g),"Take the money once")
	var pose:Node=p.get_meta("spar_pose")
	place()
	g.trigger=.9
	play(.82)
	g.defend=.82
	play(.31)
	check(b.stamina==3 and b.counter>0. and b.strength==b.limit-1,"Guard, parry and right trigger debouncing")
	g.defend=0.
	g.trigger=0.
	play(.03)
	g.trigger=.98
	play(.27)
	check(b.strength==b.limit-3 and p.get_meta("spar_pose")==pose,"Timed counter doubles points and reuses the pose")
	g.trigger=0.
	g.player.position=Vector3(17,0,0)
	play(.05)
	check(not b.rival and not pose.influence,"Walk away from a bout")
	place()
	key(KEY_X)
	play(.23)
	for i in 3:
		b.waiting=.03
		play(.51)
	check(b.losses==1 and b.tired>0. and b.rival==null and g.gas<100.,"Loss winds the player without resetting the street")
	place()
	key(KEY_X)
	play(.51)
	b.waiting=.09
	key(KEY_C)
	play(.13)
	check(b.counter>.45 and b.stamina==3 and b.duck>0.,"Weave aside and earn a counter window")
	play(.25)
	g.defend=.82
	play(.02)
	key(KEY_X)
	play(.14)
	check(b.power and b.windup>.0,"Guard plus attack winds up the heavy swing")
	g.defend=.0
	play(.33)
	check(b.wins>=2 and not b.rival,"Heavy counter lands and resolves the fight")
	place()
	p.position=Vector3(0,0,1.)
	key(KEY_X)
	play(.06)
	check(not b.rival,"No backwards targeting")
	place()
	p.position=Vector3(.28,0,-2.39)
	key(KEY_X)
	play(.2)
	check(b.rival==p and b.strength==b.limit-1 and g.player.position.z<-.55 and p.position.distance_to(g.player.position)<1.41,"Lead step closes the distance before the first hit")
	place()
	p.position=Vector3(2.22,0,-.37)
	key(KEY_X)
	play(.2)
	check(not b.rival,"No sideways lunges at passersby")
	place()
	g.current_car=g.cars[0]
	g.trigger=.98
	play(.08)
	check(not b.rival and b.swing==0.,"Throttle never throws a punch")
	g.queue_free()
	await process_frame
	await create_timer(.3).timeout
	if not failed:print("PASS boxing")
	quit(failed)
