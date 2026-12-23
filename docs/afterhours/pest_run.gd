extends "res://tests/pest_control.gd"

# Continuous 30 Hz playthrough. The driver only supplies button and stick
# input. Movement, collisions, pressure, checkpoints and camera run normally.
func frames(n:int)->void:
	for i in n:
		g._process(1./30.)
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
	press(KEY_F)
	await frames(39)
	check(job.stage==expected,"Stage "+str(expected))

func run()->void:
	var base:=ProjectSettings.globalize_path("res://.build-tools/test-runs").simplify_path()
	if not ProjectSettings.globalize_path("user://").simplify_path().begins_with(base+"/") or not "--capture-pest" in OS.get_cmdline_user_args():
		push_error("Recording requires an isolated profile and movie mode.")
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	var story:=g.campaign
	story.live=true
	story.logbook.start()
	task=story.odd_jobs
	press(KEY_TAB)
	story.phone._select_tab(0,"pest")
	await frames(58)
	press(KEY_ENTER)
	await frames(19)
	press(KEY_ENTER)
	job=task.job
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
