extends "res://tests/pest_control.gd"

func press(code:int,pad:=false)->void:
	# The render window discards desktop input. Send the same actions
	# directly to the job, as the film camera does.
	job.action(-1,code) if pad else job.action(code,-1)

func shot(tag:String,target:Vector2,offset:Vector3,height:float,lens:float)->void:
	var point:Vector3=job.to_global(job.house.floor_at(target,height))
	g.camera.global_position=point+offset
	g.camera.look_at(point)
	g.camera.fov=lens
	g.camera.reset_physics_interpolation()
	job.house.trail.clear_surfaces()
	for n in 6:
		await process_frame
		RenderingServer.force_draw(false,1./30.)
	var image:=root.get_texture().get_image()
	check(image.get_size()==Vector2i(2560,1440) and image.save_jpg("user://"+tag+".jpg",.98)==OK,tag)

func run()->void:
	var base:=ProjectSettings.globalize_path("res://.build-tools/test-runs").simplify_path()
	if not OS.get_user_data_dir().simplify_path().begins_with(base+"/") or DisplayServer.get_name()=="headless":
		quit(2)
		return
	seed(127)
	root.unfocusable=true
	root.gui_disable_input=true
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g.get_node("RenderReport").set_process_input(false)
	g.get_node("RenderReport").hide()
	g.pacing.automatic=false
	g._start_run(true)
	var story:=g.campaign
	story.live=true
	story.logbook.start()
	task=story.odd_jobs
	story.join("pest")
	job=task.job
	task.deck.hide()
	g.game_interface.hide()
	g.game_interface.title_screen.hide()
	RenderingServer.render_loop_enabled=false
	tick(44)
	await shot("kit",Vector2(-6.42,4.84),Vector3(.726,.494,-1.178),1.526,38.)
	await shot("bait",Bugs.FOOD[0],Vector3(.55,.475,.98),.119,38.)
	await shot("colony",Bugs.FOOD[0],Vector3(-.53,.987,1.694),.183,52.)
	for i in 4:
		tick(1)
		await shot("tripod"+str(i),job.swarm.brood[1].pos,Vector3(.526,.324,.574),.134,29.)
	walk(1,2.57)
	walk(0,-5.14)
	blast(1)
	walk(0,-3.34)
	walk(1,-2.8)
	walk(0,-4.94)
	blast(2,true)
	walk(0,.06)
	walk(1,3.2)
	walk(0,4.94)
	blast(3)
	await shot("crown",job.swarm.queen.pos,Vector3(-1.09,.606,.826),.328,36.)
	await shot("royal",job.swarm.queen.pos,Vector3(-.46,1.29,1.68),.301,43.)
	RenderingServer.render_loop_enabled=true
	await preload("res://tests/audio_shutdown.gd").finish(self,g)
	print("PASS house" if failures==0 else "FAIL house")
	quit(failures)
