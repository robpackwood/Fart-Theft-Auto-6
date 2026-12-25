extends SceneTree

class Driver extends "res://tests/test_driver.gd":
	var stick:=false
	func pressed(key:Key,button:JoyButton=JOY_BUTTON_INVALID)->bool:
		return keys.has(key) or (stick and button==JOY_BUTTON_LEFT_STICK)

var g:Driver
var failures:=0

func _initialize()->void:call_deferred("run")

func check(ok:bool,words:String)->void:
	if ok:print("OK ",words)
	else:
		failures+=1
		push_error("FAIL "+words)

func move(keys:Array,frames:int)->void:
	g.keys=keys
	for i in frames:g._process(.025)
	g.keys=[]

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	move([KEY_SHIFT],20)
	check(g.gas==100. and g.clouds.is_empty(),"Standing still costs nothing")
	move([KEY_W,KEY_SHIFT],16)
	check(g.runner.speed>g.runner.RUN and g.gas==95. and g.game_interface.meter_labels[0].text=="JET  95%","A burst accelerates beyond the old sprint and debits once")
	check(g.clouds.size()==1 and g.clouds[0].visual_only and g.clouds[0].release_velocity.z>.0 and g.sound.last_riff!=&"","Audible rear plume without a scripted attack")
	move([KEY_W,KEY_SHIFT],22)
	check(g.gas==90. and g.fart_cooldown==0. and g.score==0,"Holding sprint buys the next burst without firing mission actions")
	g.toot()
	check(g.gas==82. and g.fart_cooldown>.0,"Manual F stays available")
	g.reset_jump()
	g.gas=4.
	move([KEY_W,KEY_SHIFT],20)
	check(g.gas==4. and g.runner.winded and g.runner.speed<=g.runner.JOG+.1,"Empty tank falls back to jogging")
	move([],260)
	check(is_equal_approx(g.gas,16.),"Catch your breath up to one jump")
	g.stick=true
	move([KEY_S],5)
	check(g.gas==11. and g.runner.burst>.0,"Left stick click also buys a burst")
	g.reset_jump()
	g.gas=100.
	g.toot(true)
	move([KEY_S,KEY_SHIFT],12)
	check(g.gas==84. and g.runner.flight and g.runner.burst==.0,"Airborne steering never charges an extra burst")
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(.25).timeout
	if failures==0:print("PASS sprint")
	quit(failures)
