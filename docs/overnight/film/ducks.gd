extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
var g:Driver
var film:=0
func _initialize()->void:call_deferred("run")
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
	var flock=g.city.flock
	var m:Vector3=flock.pond.global_position
	g.player.position=m+Vector3(-.71,0.,3.51)
	g.player.rotation.y=.0
	g.game_interface.gameplay.hide()
	g.game_interface.title_screen.hide()
	g.camera.cull_mask=0xfffff
	for frame in 476:
		g.keys.clear()
		if frame==106 or frame==338:press(KEY_F)
		if frame>=228 and frame<252:g.keys=[KEY_S]
		if frame>=252 and frame<294:g.keys=[KEY_D]
		g.view_yaw=0.
		g._process(.025)
		var p:=g.player.position
		var eye:=m+Vector3(3.791-frame*.007,1.915,5.044)
		var aim:=m+Vector3(-.39,.894,1.57)
		var fov:=42.
		if frame<56:
			var chick:Vector3=flock.chicks[0].position
			eye=chick+Vector3(-1.17,.53,1.05)
			aim=chick+Vector3(0.,.173,.061)
			fov=34.
		elif frame>=137 and frame<227:
			aim=m+Vector3(-.38,.509,2.13)
			eye=m+Vector3(3.109,1.386,4.687-.005*(frame-137))
			fov=46.
		elif frame>=227 and frame<311:
			aim=p+Vector3(-.614,.531,-.532)
			eye=p+Vector3(1.702,1.416,3.346)
			fov=43.
		elif frame>=311 and frame<354:
			aim=p+Vector3(-1.237,.791,0.)
			eye=p+Vector3(.671,.724,4.433)
			fov=39.
		elif frame>=354 and frame<424:
			aim=p+Vector3(-.32-(frame-354)*.034,.284,0.)
			eye=aim+Vector3(.797,.176,1.247)
			fov=32.
		elif frame>=424:
			aim=flock.chicks[5].position+Vector3(-.104,.168,.0)
			eye=aim+Vector3(.193,.166,.751)
			fov=41.
		g.camera.position=eye
		g.camera.look_at(aim)
		g.camera.fov=fov
		if frame%20==0:print("SCENE ",frame,p," ",flock.chicks[5].position,flock.family," ",g.gas)
		await process_frame
	print("SCENE finish")
	g.sound.suspend()
	g.queue_free()
	await process_frame
	quit()
