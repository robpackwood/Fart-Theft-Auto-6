extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
var g:Driver
var j:Node
func _initialize()->void:call_deferred("run")
func tick(n:int)->void:
	for i in n*2:
		g._process(.025)
		await process_frame
func leg(axis:int,to:float,fast:=false)->void:
	if j.busted>.0:return
	var d:=signf(to-j.pos[axis])
	g.keys=[KEY_D if d>0 else KEY_A] if axis==0 else [KEY_S if d>0 else KEY_W]
	if fast:g.keys.append(KEY_SHIFT)
	var steps:=0
	while steps<127 and (to-j.pos[axis])*d>(.201 if fast else .066) and j.busted<=.0:
		await tick(1)
		steps+=1
	g.keys=[]
	await tick(3)
	print("SCENE %2.1f "%j.time,j.pos," | ",j.people[0].at," | ",j.people[1].at," alert %.2f %.2f "%[j.people[0].suspicion,j.people[1].suspicion]," wanted ",to," gas %.2f"%j.pressure," busted ",j.alarm)
func snatch()->void:
	if j.busted>.0:return
	j.action(KEY_E,-1)
	await tick(17)
	print("SCENE got ",j.stage," busted ",j.alarm," at ",j.pos)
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
	g.stores.wardrobe.cast_lead(1 if OS.get_cmdline_user_args().has("man") else 2)
	var c:=g.campaign
	c.live=true
	c.logbook.start()
	c.join("heist")
	j=c.odd_jobs.job
	c.odd_jobs.deck.hide()
	await leg(1,1.94)
	await leg(0,-3.46)
	j.action(KEY_F,-1)
	await leg(0,-6.47)
	await leg(1,-2.84,true)
	await snatch()
	await leg(0,.34,true)
	await leg(1,-2.19)
	await leg(0,6.02,true)
	await leg(1,-3.13)
	await snatch()
	await leg(1,-2.1)
	await leg(0,5.63)
	j.action(KEY_F,-1)
	await leg(1,.01)
	await leg(0,3.34)
	await leg(1,3.07,true)
	await leg(0,.03,true)
	j.action(KEY_F,-1)
	await leg(1,-4.23,true)
	await leg(0,1.09)
	await leg(1,-4.36)
	await snatch()
	await leg(0,.03)
	await leg(1,4.81,true)
	await snatch()
	print("SCENE finish ",c.odd_jobs.finished," clock ",j.time)
	await tick(121)
	c.odd_jobs.retire()
	g.sound.suspend()
	g.queue_free()
	await process_frame
	quit()
