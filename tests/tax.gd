extends SceneTree

const Driver:=preload("res://tests/test_driver.gd")
var g:Node3D
var t:RefCounted
var bad:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,what:String)->void:
	if ok:print("OK ",what)
	else:
		bad+=1
		push_error(what)

func frame(n:=1)->void:
	for i in n:g._process(1./30.)

func warp(where:Vector3,angle:=0.,speed:=0.)->void:
	g.terrain.begin_step()
	g.player.position=where
	if g.current_car:
		g.vehicle_effects.release_driver(g.current_car)
		g.current_car.position=where
		g.current_car.rotation=Vector3(0.,angle,0.)
		g.current_car.set_meta("speed",speed)
	frame()

func run()->void:
	if not Driver.isolated_profile():
		quit(1)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	t=g.tax
	g.tax.start()
	frame(6)
	check(t.stage==0 and t.active and t.target==t.METER and g.wedding.ui.call.visible and g.destination_map.has_pin(),"Heist loads independently with directions and dialogue")
	g.toot()
	frame(18)
	check(t.stage==1 and t.checkpoint==1 and g.wallet.balance==130 and t.props.paper.visible,"Meter prints a ticket and credits the first payment")
	g.interact()
	frame(3)
	print("truck ",t.truck.position," passenger ",g.player.position)
	check(g.current_car==t.truck,"Board the pickup from the meter")
	g._toggle_pause()
	g._retry_beat()
	check(not g.paused and t.stage==1 and g.current_car==t.truck,"Pause offers a safe restart")
	g.keys=[KEY_W,KEY_F]
	g.toot()
	for i in 355:
		frame()
		if t.stage==2 or g.immersion.active:break
	print("Post-toll ",t.stage," car ",t.truck.position," gas ",g.gas," speed ",t.truck.get_meta("speed"))
	check(t.stage==2 and g.current_car==t.truck,"Drive through all three tolls and across the suspension bridge in one boost")
	g.keys=[]
	if t.stage!=2:
		t.checkpoint=2
		t.restore()
	var saved:=ConfigFile.new()
	saved.load(t.SAVE)
	check(saved.get_value("broadcast","stage",0)==2 and not FileAccess.file_exists(g.wedding.SAVE),"Separate story save")
	warp(Vector3(120.,0,33.),-PI*.5,22.)
	g.keys=[KEY_W]
	for i in 40:
		frame()
		if g.immersion.active:break
	check(g.immersion.active,"Pickup can sink")
	g.keys=[]
	for i in 170:
		frame()
		if not g.immersion.active:break
	check(not g.immersion.active and t.stage==2 and g.current_car==t.truck and t.truck.position.distance_to(t.LOT)<21.,"Drowning returns to the current mission, not the shore")
	g.interact()
	warp(t.RING+Vector3(0,0,1.2))
	g.toot()
	frame(19)
	check(t.duel>=0. and g.wedding.ui.extra.visible and t.index==0,"Start a fart duel")
	for beat in 3:
		for i in 91:
			frame()
			if t.green and g.fart_cooldown==0.:break
		check(g.sound.opponent.stream==g.sound.raspberries.clips[g.sound.raspberries.CALL[beat]],"The Belch plays call %d"%(beat+1))
		g.toot()
		check(g.sound.wind_player.stream==g.sound.raspberries.clips[g.sound.raspberries.REPLY[beat]],"The player plays reply %d"%(beat+1))
		frame()
	check(t.stage==3 and t.duel_win and not g.boxing.challenger and not t.champ.visible,"Three timed notes win the tape")
	var paid:int=g.wallet.balance
	t.checkpoint=2
	t.restore()
	g.interact()
	warp(t.RING+Vector3(0,0,.95))
	for i in 8:
		g.boxing.request()
		frame(12)
		if t.stage==3:break
	print("Belch ",t.stage," strength ",g.boxing.strength, " losses ",g.boxing.losses)
	check(t.stage==3 and not t.duel_win and g.wallet.balance==paid,"Boxing route also works, checkpoint money paid once")
	t.checkpoint=3
	t.restore()
	frame(4)
	check(t.armed and g.pursuit.active and g.heat>4.5,"Pickup getaway starts high heat")
	g.arrest()
	check(g.wallet.balance==0 and g.wallet.lifetime==paid,"Arrest confiscates the first three stage rewards")
	check(t.stage==3 and g.current_car==t.truck and g.heat>4.5 and g.arrest_timer==0.,"Arrest resets only the escape")
	frame(101)
	print("Patrols ",g.pursuit.count)
	warp(Vector3(-300,0,69))
	frame(332)
	check(t.stage==4 and g.heat==0. and t.target==t.DIALS[0],"Escape unlocks the relays")
	t.checkpoint=4
	t.restore()
	g.honk()
	check(t.index==0,"Horns outside the FM area do not score")
	for i in 3:
		frame(40)
		warp(t.DIALS[i])
		g.honk()
		check(t.index==i+1,"Relay "+str(i+1))
	warp(t.BUTTON+Vector3(6,0,0),PI*.5)
	check(t.stage==5 and t.props.ticket.visible,"Park at the transmitter")
	g.interact()
	warp(t.BUTTON)
	g.toot(true)
	frame(18)
	check(t.on_mic and t.props.shower.visible and t.plays==1 and t.checkpoint==0,"Fart jump starts the refund broadcast")
	frame(698)
	check(not t.active and g.mission==10 and not t.props.shower.visible and not t.props.marker.visible and t.truck in g.cars,"Returns to free roam with the truck")
	check(g.wallet.lifetime>=2300 and g.wallet.balance==g.wallet.lifetime-paid,"All six stage rewards with pre-arrest cash deducted")
	g.queue_free()
	await process_frame
	await create_timer(.33).timeout
	if not bad:print("PASS tax")
	quit(bad)
