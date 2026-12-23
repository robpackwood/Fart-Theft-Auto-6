extends "res://tests/pest_control.gd"

# Fixed 30 Hz matching passes, using the same game actions in both.
# The optional lower camera follows the crowned roach through the house.
var close:="floor" in OS.get_cmdline_user_args()
var shot_clock:=0

func bug_camera()->void:
	var age:=shot_clock/30.
	var center:Vector2=job.pos
	var offset:=Vector3(1.14,2.74,2.72)
	var y:=.39
	var lens:=43.
	if job.stage==0 and age<4.5:
		center=Vector2(-5.14,2.55)
		offset=Vector3(-1.+.6*age,.77+.121*age,1.29)
		y=.12
		lens=44.
	elif job.stage==1:
		center=Vector2(-4.91,-2.78)
		offset=Vector3(-1.16+.39*(age-6.),1.53,2.13)
		y=.23
	elif job.stage==2:
		center=Vector2(4.94,3.22)
		offset=Vector3(1.44,1.17,1.77)
		y=.28
	elif job.stage>=3:
		center=job.swarm.queen.pos
		if job.stage==3:
			offset=Vector3(.86-.131*(age-18.),.73,1.38)
			y=.21
			lens=31.
		elif job.stage==4:
			offset=Vector3(-.51,1.62,2.03)
			y=.28
		else:
			offset=Vector3(-.42,.83,1.62)
			y=.26
			lens=37.
	var at:Vector3=job.to_global(job.house.floor_at(center,y))
	g.camera.global_position=at+offset
	g.camera.look_at(at)
	g.camera.fov=lens
	job.house.trail.clear_surfaces()
func frames(n:int)->void:
	for i in n:
		g._process(1./30.)
		if close:bug_camera()
		shot_clock+=1
		await process_frame

func leg(axis:int,to:float)->void:
	var dir:=signf(to-job.pos[axis])
	g.keys=[KEY_D if dir>0 else KEY_A] if axis==0 else [KEY_S if dir>0 else KEY_W]
	for i in 122:
		if (to-job.pos[axis])*dir<.151:break
		await frames(1)
	g.keys=[]
	await frames(5)
	check(absf(job.pos[axis]-to)<.21,"Reached "+str(job.pos))

func fire(expected:int)->void:
	for i in 92:
		if job.gas>=.999 and job.swarm.queen.next==job.swarm.queen.path.size():break
		await frames(1)
	await frames(11)
	print("ACTION ",shot_clock," ",job.stage," ",job.pos)
	job.action(KEY_F,-1)
	await frames(39)
	check(job.stage==expected,"Stage "+str(expected))

func run()->void:
	var base:=ProjectSettings.globalize_path("res://.build-tools/test-runs").simplify_path()
	if not ProjectSettings.globalize_path("user://").simplify_path().begins_with(base+"/") or not "--capture-pest" in OS.get_cmdline_user_args():
		push_error("Recording requires an isolated profile and movie mode.")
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
	var story:=g.campaign
	story.live=true
	story.logbook.start()
	task=story.odd_jobs
	story.join("pest")
	job=task.job
	if not job:
		push_error("Pest in Peace failed to start.")
		quit(2)
		return
	task.deck.hide()
	await frames(71)
	await leg(1,2.58)
	await leg(0,-5.13)
	await fire(1)
	await leg(0,-3.33)
	await leg(1,-2.79)
	await leg(0,-4.99)
	await fire(2)
	await leg(0,.08)
	await leg(1,3.21)
	g.keys=[KEY_SPACE]
	await frames(37)
	g.keys=[]
	await leg(0,4.94)
	await fire(3)
	await leg(0,3.28)
	await leg(1,-2.17)
	await leg(0,5.32)
	await fire(4)
	await leg(0,.14)
	await leg(1,-4.15)
	await fire(5)
	await leg(1,2.56)
	await fire(5)
	await frames(156)
	check(task.finished and task.won and job.swarm.queen.gone,"Cottage cleared")
	if failures==0:print("PASS pest_run")
	g.sound.suspend()
	g.queue_free()
	await process_frame
	quit(1 if failures else 0)
