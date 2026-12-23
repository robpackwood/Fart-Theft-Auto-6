extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
var g:Driver
var j:Node
func _initialize()->void:call_deferred("run")
var seconds:=.0
var tracking:="pod" in OS.get_cmdline_user_args()

func follow()->void:
	var m=j.crossing
	var sea=j.course
	var t:float=m.pod.age
	if t<.0:return
	var center:Vector3=sea.point(m.pos,m.camera_y)
	var dir:Vector3=sea.point(sea.axis)
	var side:Vector3=sea.point(sea.side)
	# Travel with the swimmer. Cross to the other side of the lane
	# at the splash, then pull back to include the chaperone.
	var eye:=center+side*(5.8+.37*t)+dir*(6.3-1.73*t)+Vector3.UP*(1.28+.11*t)
	var at:=center+dir*1.48+Vector3.UP*.42
	var lens:=31.
	if t>=4.27:
		eye=center-side*7.11+dir*(8.8-(t-4.27)*1.94)+Vector3.UP*1.36
		at=center+dir*1.67+Vector3.UP*.51
		lens=32.
	if t>=8.68:
		eye=center+side*(4.4-1.65*(t-8.68))+dir*8.29+Vector3.UP*1.07
		at=center+dir*1.53+Vector3.UP*.47
		lens=37.
	eye.y=maxf(eye.y,sea.water.height(sea.flat(eye))+.41)
	g.camera.global_position=eye
	g.camera.look_at(at)
	g.camera.fov=lens


func tick(n:int)->void:
	for i in n:
		g._process(.025)
		if tracking:follow()
		await process_frame
		seconds+=.025

func run()->void:
	var folder:=ProjectSettings.globalize_path("res://.build-tools/test-runs").simplify_path()
	create_timer(120.).timeout.connect(func():quit(2))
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
	c.join("watt")
	j=c.odd_jobs.job
	c.odd_jobs.deck.hide()
	if not j:
		print("FAIL job start")
		quit(1)
		return
	var m=j.crossing
	var r=j.course
	print("SCENE starting ",m.pos," target ",r.finish," distance ",r.distance," crossings ",r.crossing)
	await tick(26)
	g.keys=[KEY_W,KEY_SHIFT]
	var mark:=0
	var attempts:=0
	while attempts<2300 and not m.ready:
		var s:float=r.along(m.pos)
		if m.charge>=1. and m.turbo<.21 and s>17.6 and s<277.:
			j.action(KEY_F,-1)
		if r.threat>=0 and m.dive<=.0 and s>r.crossing[r.threat]-6.31:
			j.action(KEY_SPACE,-1)
		if s>mark:
			print("MARK ",seconds,"  ",s,"  ",m.charge,"   ",m.pod.age,"   ",r.threat)
			mark+=15
		await tick(1)
		attempts+=1
	print("SCENE arrived ",m.ready," at ",m.pos," time ",seconds," stage ",j.stage," graze ",m.grazed," dives ",m.clear_lane)
	g.keys=[]
	if tracking:
		c.odd_jobs.retire()
		g.sound.suspend()
		g.queue_free()
		await process_frame
		quit()
		return
	await tick(19)
	j.action(KEY_E,-1)
	await tick(254)
	for i in 3:
		if i==1:
			while j.outage>=.0 or j.panel.settle>.0:await tick(1)
			await tick(7)
			j.action(KEY_F,-1)
			await tick(67)
		for k in i+1:
			var tries:=0
			while (j.outage>=.0 or j.panel.settle>.0 or absf(j.panel.needle-j.panel.center)>.05) and tries<437:
				await tick(1)
				tries+=1
			print("SCENE hit ",j.stage," ",j.panel.needle," ",j.panel.center," time ",seconds)
			j.action(KEY_F,-1)
			await tick(11)
		await tick(143)
	while not c.odd_jobs.finished and seconds<79.:await tick(1)
	print("SCENE finish ",c.odd_jobs.finished," time ",seconds)
	await tick(149)
	c.odd_jobs.retire()
	g.sound.suspend()
	g.queue_free()
	await process_frame
	quit()
