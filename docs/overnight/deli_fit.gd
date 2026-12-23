extends "res://tests/shifts.gd"
func shot(tag:String,eye:Vector3,aim:Vector3,fov:float)->void:
	g.camera.global_position=eye
	g.camera.look_at(aim)
	g.camera.fov=fov
	g.camera.reset_physics_interpolation()
	for i in 5:
		await process_frame
		RenderingServer.force_draw(false,1./30.)
	var photo:=root.get_texture().get_image()
	expect(photo.get_size()==Vector2i(2560,1440) and photo.save_jpg("user://"+tag+".jpg",.98)==OK,tag)

func run()->void:
	var base:=ProjectSettings.globalize_path("res://.build-tools/test-runs").simplify_path()
	if not OS.get_user_data_dir().simplify_path().begins_with(base+"/") or DisplayServer.get_name()=="headless":
		quit(2)
		return
	root.unfocusable=true
	root.gui_disable_input=true
	seed(127)
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g.get_node("RenderReport").set_process_input(false)
	g.get_node("RenderReport").hide()
	g.pacing.automatic=false
	c=g.campaign
	job=c.shifts
	s=g.stores
	g._start_run(true)
	c.live=true
	c.logbook.start()
	for key in ["buns","copies"]:
		c.logbook.begin(key)
		c.logbook.complete(key)
	if not start("pickle"):
		quit(1)
		return
	job.ui.hide()
	g.game_interface.hide()
	g.game_interface.title_screen.hide()
	s.bar.hide()
	s.door_prompt.hide()
	g.player.hide()
	RenderingServer.render_loop_enabled=false
	var room:Node3D=s.room
	await shot("service",room.to_global(Vector3(-.38,1.838,2.74)),room.to_global(Vector3(.0,1.204,.02)),54.)
	await shot("supper",room.to_global(Vector3(1.372,1.433,.738)),room.to_global(Vector3(1.682,1.202,.05)),34.)
	await shot("brine",room.to_global(Vector3(-1.922,1.452,.656)),room.to_global(Vector3(-1.766,1.215,.023)),39.)
	g.player.show()
	for i in 3:
		walk_to(job.PICKUP)
		for n in 135:
			if job.whir and job.delay<=0.:break
			run_for(1)
		job._action()
		expect(job.count>0 and job.carrying and job.stage==i,"Tray in hand "+str(i))
		run_for(10,Vector2.DOWN)
		var tray:Node3D=job.art.delivery
		await shot("lunch"+str(i),tray.to_global(Vector3(.75,.504,-.755)),tray.to_global(Vector3(0,.12,0)),42.)
		walk_to(job.aim)
		run_for(64)
	RenderingServer.render_loop_enabled=true
	expect(c.logbook.done.has("pickle"),"Third tray delivered")
	await AudioShutdown.finish(self,g)
	print("FAIL deli" if failures else "PASS deli")
	quit(failures)
