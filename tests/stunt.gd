extends SceneTree
const Driver=preload("res://tests/test_driver.gd")
var g:Driver
var j:RefCounted
var lot:Node3D
var failures:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,title:String)->void:
	if ok:print("OK ",title)
	else:
		failures+=1
		push_error("FAIL "+title+" at "+str(g.player.position-lot.SITE)+" stage "+str(j.stage)+" age "+str(j.age))
func tick(frames:int)->void:
	for i in frames:g._process(.05)
func press(k:int,pad:=false)->void:
	for down in [true,false]:
		var key:InputEvent
		if pad:
			key=InputEventJoypadButton.new()
			key.button_index=k
		else:
			key=InputEventKey.new()
			key.keycode=k
		key.pressed=down
		root.push_input(key,true)

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	var c:=g.campaign
	c.live=true
	c.logbook.start()
	for name in ["buns","copies"]:
		c.logbook.begin(name)
		c.logbook.complete(name)
	c.resume_streets()
	lot=g.backlot
	j=lot.job
	var base:float=lot.can.get_aabb().position.y*lot.can.scale.y
	check(lot.can.mesh==preload("res://assets/missions/Fuel.res") and absf(lot.can.position.y+base-.847)<.001,"Blender jug sits on the props case")
	var balance:=g.wallet.balance
	c.join("stunt")
	tick(4)
	check(j.active and j.stage==0 and g.destination_map.mission_stop()==j.target(),"Start at the studio")
	press(KEY_E)
	check(not lot.carrying and not g.current_car,"No remote pickup")
	g.keys=[KEY_A]
	for i in 97:
		if g.player.position.x<lot.SITE.x-6.31:break
		tick(1)
	g.keys=[]
	tick(5)
	press(JOY_BUTTON_Y,true)
	tick(4)
	check(g.sound.events.beds.dolly.playing,"Dolly rolls with the camera")
	check(lot.carrying and j.stage==1 and c.logbook.step_for("stunt")==1,"Walk to props and pick up via controller")
	g.keys=[KEY_D]
	tick(24)
	g.keys=[]
	check(g.player.position.x>lot.SITE.x-5.364,"Turn right past the edge of the counter")
	g.player.position=lot.dolly.global_position
	tick(1)
	check(g.wrecks.dead,"Hit by the dolly")
	tick(61)
	check(not g.wrecks.dead and j.stage==1 and j.losses==1 and j.left>13. and lot.carrying,"Retry with the can in hand")
	c.hold()
	check(not j.active and not lot.carrying and not j.group.visible,"Clear when on hold")
	c.join("stunt")
	tick(3)
	check(j.active and lot.carrying and j.stage==1,"Resume at pickup checkpoint")
	g.keys=[KEY_W]
	for i in 170:
		if g.player.position.z<lot.SITE.z-.86 or g.wrecks.dead:break
		tick(1)
	g.keys=[KEY_D]
	for i in 130:
		if j.stage==2 or g.wrecks.dead:break
		tick(1)
	g.keys=[]
	tick(2)
	check(j.stage==2 and not g.wrecks.dead and not lot.carrying,"Walk to mark past the moving dolly")
	check(absf(lot.can.position.y+base-.046)<.001 and lot.can.rotation.is_zero_approx(),"Jug stands on its foot at the stunt mark")
	if j.stage!=2:
		quit(1)
		return
	press(KEY_F)
	check(j.misses==0,"Warm-up during spoken directions is safe")
	for k in 3:
		for frame in 103:
			if j.meter>=.11:break
			tick(1)
		press(KEY_F)
	check(g.wrecks.dead and j.stage==2,"Three bad cues end the take")
	tick(62)
	check(j.losses==1 and j.stage==2 and not g.wrecks.dead and j.allowance()>.22,"Wider windows on retry")
	for i in 3:
		for frame in 100:
			if j.on_cue():break
			tick(1)
		if i==1:press(JOY_BUTTON_RIGHT_SHOULDER,true)
		else:press(KEY_F)
		check(j.notes==i+1,"Cue number "+str(i+1))
		tick(4)
	check(j.stage==3 and j.trick.active and j.trick.fragments.size()==124 and j.danger.visible,"Roll the stunt")
	c.open_phone()
	var t:float=j.trick.time
	tick(12)
	check(j.trick.time==t and not g.wrecks.dead and j.trick.jets[0].muted,"Phone freezes fire, sound and clock")
	c.close_phone()
	for i in 100:
		if g.wrecks.dead:break
		tick(1)
	check(g.wrecks.dead and j.stage==3,"Coin catches a stationary actor")
	tick(62)
	check(j.losses==1 and j.stage==3 and not g.wrecks.dead and j.trick.time<.6,"Retry at escape")
	var saved:=preload("res://scripts/story_log.gd").new()
	saved.read()
	check(saved.active=="stunt" and saved.step_for("stunt")==3 and saved.issue.is_empty(),"Disk checkpoint")
	g.keys=[KEY_D]
	for i in 79:
		if g.player.position.x>lot.SITE.x+1.59:break
		tick(1)
	g.keys=[KEY_S]
	for i in 103:
		if j.finishing or g.wrecks.dead:break
		tick(1)
	g.keys=[]
	check(j.finishing and not g.wrecks.dead,"Walk out of the coin lane and through the line")
	tick(184)
	check(not j.active and c.logbook.done.has("stunt") and g.wallet.balance==balance+760,"Payout once")
	check(j.trick.heap[0].visible and not lot.sections[0].visible,"Rubble remains at the end")
	g.player.position=Vector3.ZERO
	g.update_camera(1.)
	tick(3)
	check(lot.sections[0].visible and not j.trick.group.visible and j.trick.time==.0,"Rebuild only outside view")
	c.join("stunt")
	tick(3)
	check(j.stage==0 and j.trick.fragments.size()==124 and lot.can.visible,"Replay reuses props")
	c.hold()
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(.28).timeout
	if not failures:print("PASS stunt")
	quit(failures)
