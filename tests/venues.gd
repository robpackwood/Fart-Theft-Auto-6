extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
var g:Node3D
var issue:=false
var warm:={}
var first:={}
# Repeated entries use one running city. Watch object identity as well as totals.
# Allow two main-loop iterations for deferred disposal between visits.

func _initialize()->void:call_deferred("run")

func check(ok:bool,note:String)->void:
	if not ok:
		issue=true
		push_error(note)

func send(key:Key)->void:
	var evt:=InputEventKey.new()
	evt.pressed=true
	evt.keycode=key
	root.push_input(evt)
	evt.pressed=false
	root.push_input(evt)

func run()->void:
	if not Driver.isolated_profile():quit(2);return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g.lunch.start()
	var job:RefCounted=g.lunch
	var box:RefCounted=g.club
	var camera:Camera3D=g.camera
	for i in 60:
		if not job.board.visible:job.interact()
		check(job.board.visible,"Door menu opens "+str(i))
		job.board.slips[4].pressed.emit()
		check(job.shift.visible and job.shift.kitchen.eye.current,"Kitchen camera "+str(i))
		send(KEY_SPACE)
		for j in 69:g._process(1./30.)
		var burner:int=job.shift.chef.queue[0]
		send(job.shift.KEYS[burner])
		check(job.shift.chef.solved==1,"Vent pot "+str(i))
		send(KEY_ESCAPE)
		check(job.board.visible and camera.current,"Exit kitchen "+str(i))
		job.board.slips[5].pressed.emit()
		check(not job.board.visible,"Back to free roam "+str(i))
		box.start(g)
		check(box.active,"Ring entry "+str(i))
		send(KEY_ENTER)
		for n in 2:
			send(KEY_X)
			for j in 13:g._process(1./30.)
		send(KEY_F)
		for j in 5:g._process(1./30.)
		check(box.state==box.REPLAY,"Finisher "+str(i))
		send(KEY_M)
		check(not box.active and camera.current and g.player.visible,"Exit club "+str(i))
		await process_frame
		await process_frame
		if issue:break
		if i==0:
			first={"shift":job.shift,"ring":box.show,"kitchen":job.shift.kitchen,"board":job.board}
		check(first.shift==job.shift and first.ring==box.show and first.kitchen==job.shift.kitchen and first.board==job.board,"Recycled venues "+str(i))
		if i==0 or i%10==9:stats("Clubs",i+1)
	warm.clear()
	for i in 60:
		if issue:break
		job._open()
		job.board.slips[i%3].pressed.emit()
		g._process(.04)
		check(job.active and job.art.crock and job.cart==g.current_car,"Dispatched "+str(i))
		job.cancel()
		check(not job.active,"Cancel "+str(i))
		await process_frame
		await process_frame
		if i==0:
			first={"cart":job.cart,"pot":job.art.crock}
		check(first.cart==job.cart and first.pot==job.art.crock,"Car and pot reused "+str(i))
		if i==0 or i%10==9:stats("Deliveries",i+1)
	first.clear()
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.4).timeout
	if not issue:print("PASS venues")
	quit(1 if issue else 0)

func stats(name:String,n:int)->void:
	var data:={
		"nodes":int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"objects":int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"resources":int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
		"orphans":int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"heap":roundi(OS.get_static_memory_usage()/1048576.)
	}
	print(name," pass ",n," ",data)
	# All three recipients are present after the first three dispatches.
	if n==10:warm=data
	if n>=20:
		check(data.orphans==0,"No orphans")
		check(data.resources-warm.resources<10 and data.nodes-warm.nodes<16 and data.heap-warm.heap<8,"Retention "+str(data))
