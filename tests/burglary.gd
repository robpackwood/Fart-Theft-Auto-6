extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
const Story:=preload("res://scripts/story_log.gd")
const Lines:=preload("res://scripts/job_lines.gd")
var g:Driver
var j:Node
var issues:=0

func _initialize()->void:call_deferred("run")

func check(ok:bool,why:String)->void:
	if not ok:
		issues+=1
		push_error(why)
	else:print("OK ",why)

func press(code:int,pad:=false)->void:
	for down in [true,false]:
		var event:InputEvent
		if pad:
			event=InputEventJoypadButton.new()
			event.button_index=code
		else:
			event=InputEventKey.new()
			event.keycode=code
		event.pressed=down
		root.push_input(event,true)

func tick(frames:int)->void:
	for i in frames:g._process(.05)

# Steer using live controls. No position warps or AI changes. Measuring
# the travelled distance keeps this useful when the gait is rebalanced.
func leg(axis:int,to:float,fast:=false)->void:
	if j.busted>.0:return
	var d:=signf(to-j.pos[axis])
	g.keys=[KEY_D if d>0 else KEY_A] if axis==0 else [KEY_S if d>0 else KEY_W]
	if fast:g.keys.append(KEY_SHIFT)
	var times:=0
	while times<127 and (to-j.pos[axis])*d>(.201 if fast else .066) and j.busted<=.0:
		g._process(.05)
		times+=1
	g.keys=[]
	tick(3)

func take_it(n:int,pad:=false)->void:
	press(JOY_BUTTON_Y,true) if pad else press(KEY_E)
	tick(17)
	var latest:=Story.new()
	latest.read()
	if n<4:
		check(j.stage==n and latest.step_for("heist")==n and not j.house.loot[n-1].visible,"Pickup %d is saved and removed"%n)
	else:check(not latest.active and latest.done.has("heist") and "heist" in latest.messages,"Clock and cash made it out the door")

func kitchen()->void:
	leg(1,1.94)
	leg(0,-3.46)
	press(KEY_F)
	leg(0,-6.47)
	leg(1,-2.84,true)
	take_it(1)

func full_route()->void:
	kitchen()
	leg(0,.34,true)
	leg(1,-2.19)
	leg(0,6.02,true)
	leg(1,-3.13)
	take_it(2,true)
	check(j.counts.x>=2 and j.counts.z==0,"A full pressure meter makes an involuntary noise")
	leg(1,-2.1)
	leg(0,5.63)
	press(JOY_BUTTON_RIGHT_SHOULDER,true)
	var heard:Vector2=j.people[1].last_heard
	leg(1,.01)
	leg(0,3.34)
	leg(1,3.07,true)
	check(heard.distance_to(Vector2(5.63,-2.1))<.3 and heard.distance_to(j.pos)>3. and j.people[1].at.distance_to(heard)<1.3,"Ed checks the noise after the player moves away")
	leg(0,.03,true)
	leg(1,-4.23,true)
	leg(0,1.09)
	leg(1,-4.36)
	take_it(3)
	leg(0,.03)
	leg(1,4.81,true)
	check(j.heard_bird and not j.busted>0.,"Safe escape is possible even after the cuckoo calls")
	take_it(4,true)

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
	for key in Lines.TAKES:
		if not ResourceLoader.exists("res://assets/odd_jobs/"+key+".ogg"):check(false,"Missing voice "+key)
	var task:=c.odd_jobs
	var camera:=g.camera
	var fov:=56. if g.close_camera else 65.
	var mask:=camera.cull_mask
	var saved:=camera.environment
	var address:Vector3=task.address("heist")
	var money:=g.wallet.balance
	c.join("heist")
	j=task.job
	check(task.active and task.deck.visible and j.stage==0 and task.hero.guided and g.camera.cull_mask!=mask,"Live heist uses the campaign hero")
	press(KEY_TAB)
	tick(42)
	check(c.phone.visible and task.stopped and j.time==.0 and not task.deck.visible,"Phone freezes the patrol and pressure")
	c.close_phone()
	press(KEY_ESCAPE)
	tick(8)
	check(g.paused and task.stopped and j.time==.0,"Escape pauses")
	press(JOY_BUTTON_START,true)
	if g.paused:g._toggle_pause()
	check(not task.stopped and task.deck.visible,"Back in the house")
	# A greedy shortcut goes directly through Rita's patrol.
	leg(1,1.94)
	leg(0,-3.46)
	press(KEY_F)
	leg(1,-2.84,true)
	leg(0,-6.19)
	check(j.busted>.0 and j.alarm==0 and c.logbook.failed.get("heist",0)==1,"Walking into Rita gets you caught")
	tick(78)
	check(j.stage==0 and j.busted<=.0 and j.grace>.0 and g.wallet.balance==money,"Grace period on retry and no money awarded")
	task.retry()
	leg(1,1.94)
	leg(0,-6.56)
	leg(1,3.41)
	press(KEY_F)
	check(j.counts.y==1 and j.quiet and j._cover()==0,"Washer masks the release")
	tick(6)
	var haze:MeshInstance3D=j.house.motion[0]
	check(haze.visible and haze.layers==j.house.LAYER and haze.mesh is BoxMesh and
			haze.material_override.shader==preload("res://scripts/pulse.gdshader"),"The distraction uses indoor density and depth")

	task.retry()
	check(not haze.visible,"Retry clears the distraction")
	check(j.counts==Vector3i.ZERO,"Fresh full attempt clears previous totals")
	full_route()
	check(task.finished and task.won and g.wallet.balance==money+815 and c.logbook.best.has("heist"),"Single first payment and uninterrupted timer")
	check(g.bumper_stickers.HEIST_STICKER in g.bumper_stickers.unlocked(g),"Clock decal earned")
	tick(27)
	press(KEY_ENTER)
	# Compare the returned mask before ordinary doorway previews remove
	# the private shop floor layer for the current street.
	check(not task.active and not task.hero.guided,"Player control restored")
	check(camera.cull_mask==mask,"All street geometry restored %d vs %d"%[camera.cull_mask,mask])
	check(camera.environment==saved,"Lighting restored")
	check(absf(camera.fov-fov)<.7,"Restored on-foot view %s vs %s"%[camera.fov,fov])
	tick(2)
	check(camera.cull_mask & 1 and camera.cull_mask!=j.house.LAYER,"Street stays visible with the door preview active")
	check(g.player.position.distance_to(address)<.55 and g.game_interface.gameplay.visible,"Returned to Breezy Pines")
	g.stores.wardrobe.cast_lead(2)
	c.join("heist")
	kitchen()
	c.hold()
	check(not task.active and c.logbook.active=="" and c.logbook.step_for("heist")==1 and j==task.rooms.heist,"Putting a replay on hold preserves the hot room and checkpoint")
	c.join("heist")
	check(task.active and j.stage==1 and not j.house.loot[0].visible and j.house.loot[1].visible and not task.full_run,"Resume keeps the jar and cannot set a full-run time")
	c.hold()
	if issues==0:print("PASS burglary")
	g.sound.suspend()
	g.queue_free()
	await create_timer(.5).timeout
	quit(1 if issues else 0)
