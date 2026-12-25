extends SceneTree

const Driver:=preload("res://tests/test_driver.gd")
const Shutdown:=preload("res://tests/audio_shutdown.gd")
var g:Driver
var errors:=0
func _initialize()->void:call_deferred("run")

func check(ok:bool,note:String)->void:
	if ok:print("OK ",note)
	else:
		errors+=1
		push_error(note)

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	var c:=g.campaign
	c.start_as(2)
	c.close_phone()
	g.wallet.award("Shopping trip",3000)
	g.wallet.order(0,4,"Packed lunch")
	g.gas=0.
	c.join("forecast")
	var news:Node=c.odd_jobs.job
	check(g.gas==25. and news.cue_window()==1.15,"Empty arrival gets a playable reserve")
	var key:=InputEventKey.new()
	key.keycode=KEY_1
	key.pressed=true
	g._input(key)
	check(g.gas==65. and news.cue_window()==2. and g.wallet.packets==3,"One packet restores the full live cue")
	c.hold()
	g.gas=45.
	c.join("heist")
	var thief:Node=c.odd_jobs.job
	check(g.gas==45. and is_equal_approx(thief.pressure_rate(),1.12),"Partial tank gives intermediate pressure")
	var pad:=InputEventJoypadButton.new()
	pad.button_index=JOY_BUTTON_X
	pad.pressed=true
	g._input(pad)
	check(g.gas==85. and thief.pressure_rate()==1. and g.wallet.packets==2,"Controller paste slows pressure immediately")
	c.hold()
	g.gas=31.
	c.join("pest")
	var bugs:Node=c.odd_jobs.job
	bugs.action(KEY_F,-1)
	check(g.gas==28. and bugs.gas==.0,"Extermination spends three street gas and empties local pressure")
	bugs._gas(.1)
	var slow:float=bugs.gas
	g.use_packet()
	bugs.gas=.0
	bugs._gas(.1)
	check(bugs.gas>slow and g.gas==68.,"Refueling during a job speeds up the next recharge")
	c.hold()
	g.gas=32.
	c.join("express")
	var race:=c.race
	check(race.active and g.gas==32. and race.gate_fuel(true)<11.,"Race starts with the carried tank and smaller gate payouts")
	g.gas=72.
	check(race.gate_fuel(false)==6. and race.gate_fuel(true)==14.,"Prepared drivers earn full gate payouts")
	c.hold()
	g.gas=26.
	c.join("deli")
	var job:=g.lunch
	check(job.active and g.gas==26. and job.aim_rate()>1.2,"Low delivery tank increases aim speed")
	g.terrain.begin_step()
	job.cart.position=job.curb
	job.cart.set_meta("speed",0.)
	g.player.position=job.curb
	job.aim_time=.02
	job._dispatch()
	check(job._ready_to_serve() and job.needs_gold() and not job.serving,"An off-center low-pressure shot can be retried")
	g.use_packet()
	check(g.gas==66. and job.aim_rate()==1. and not job.needs_gold(),"Paste works in the Fart Cart")
	g.gas=26.
	g.wallet.buy_kit("deli")
	job._dispatch()
	check(job.serving and not job.perfect and job.aim_rate()<1.,"Gyro Tray keeps a weak throw on target but never awards a free perfect")
	g.terrain.finish_step(g)
	await Shutdown.finish(self,g)
	if errors==0:print("PASS preparation")
	quit(int(errors>0))
