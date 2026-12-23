extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
var g:Driver
var door:Dictionary
var film:=0
func _initialize()->void:call_deferred("run")
func shoot(frames:int,eye:Vector3,move:Vector3,point:Vector3,fov:float)->void:
	for i in frames:
		g._process(.025)
		var pos:Vector3=door.lot.to_global(eye+move*float(i)/frames)
		g.camera.position=pos
		g.camera.look_at(door.lot.to_global(point))
		g.camera.fov=fov
		if film%20==0:print("SCENE ",film,g.player.position," ",g.city.shopfronts.dill.number.text," ",g.mission)
		film+=1
		await process_frame
func press(k:Key)->void:
	var event:=InputEventKey.new()
	event.pressed=true
	event.keycode=k
	g._input(event)
	g._unhandled_input(event)
func run()->void:
	var folder:=ProjectSettings.globalize_path("res://.build-tools/test-runs").simplify_path()
	create_timer(49.).timeout.connect(func():quit(2))
	if not ProjectSettings.globalize_path("user://").simplify_path().begins_with(folder+"/"):
		quit(2)
		return
	seed(127)
	root.unfocusable=true
	root.gui_disable_input=true
	print("DATA film viewport ",root.size)
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g.get_node("RenderReport").set_process_input(false)
	g.get_node("RenderReport").hide()
	g.pacing.automatic=false
	g._start_run(true)
	g.campaign.live=true
	g.campaign.logbook.start()
	g.stores.wardrobe.cast_lead(1)
	for spot:Dictionary in g.city.shops_open:
		if spot.kind=="deli":door=spot
	g.player.position=door.step+door.normal*3.42+Vector3(1.64,0.,0.)
	g.player.rotation.y=PI
	g.game_interface.gameplay.hide()
	g.game_interface.title_screen.hide()
	g.city.toggle_golden_hour()
	g.camera.cull_mask=0xfffff
	var wide:=Vector3(-.34,1.649,13.341)
	var aim:=Vector3(.0,2.03,4.93)
	await shoot(82,wide+Vector3(-.57,.324,1.21),Vector3(.57,-.324,-1.21),aim,44.)
	press(KEY_F)
	await shoot(53,wide,Vector3(.41,.093,-.61),aim,44.)
	await shoot(64,Vector3(3.34,2.32,9.16),Vector3(.65,.43,-.72),Vector3(3.826,2.95,4.96),34.)
	await shoot(47,Vector3(-3.306,2.29,8.831),Vector3(-.15,.15,-.27),Vector3(-3.79,3.058,4.97),35.)
	press(KEY_F)
	await shoot(42,Vector3(-3.456,2.44,8.561),Vector3(-.28,.22,-.16),Vector3(-3.79,3.058,4.97),35.)
	await shoot(81,wide+Vector3(.52,-.19,.0),Vector3(-.48,.49,1.4),aim,44.)
	g.campaign.logbook.active=""
	g.campaign.logbook.done["heist"]=1
	g.campaign.logbook.done["watt"]=1
	g.mission=10
	g.player.position=door.step
	g.player.rotation.y=door.lot.rotation.y
	g.stores.outside(.32)
	print("SCENE enter ",g.stores.enter(true)," ",g.stores.inside)
	g.stores.passage.finish()
	g.stores.bar.hide()
	g.stores.door_prompt.hide()
	for i in 224:
		if i==58:press(KEY_F)
		g._process(.025)
		g.stores.lift.tip.hide()
		if i<69 or i>172:
			var q:float=i*.006 if i<68 else .37-(i-172)*.009
			g.player.hide()
			g.camera.position=door.lot.to_global(Vector3(-.192+.19*q,1.501,2.11-q))
			g.camera.look_at(door.lot.to_global(Vector3(-.167,1.374,.0)))
			g.camera.fov=54.
		if film%20==0:print("SCENE ",film," ",g.stores.rewards.elapsed," ",g.stores.rewards.close_up)
		film+=1
		await process_frame
	print("SCENE finish ",film)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	quit()
