extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
var g:Driver
var failures:=0

func _initialize()->void:call_deferred("run")
func check(ok:bool,title:String)->void:
	if ok:print("OK ",title)
	else:
		push_error(title)
		failures+=1

func step(n:int)->void:
	for i in n:
		g.game_time+=.05
		g.update_police(.05)
		g.fart_cooldown=maxf(.0,g.fart_cooldown-.05)

func call_patrol()->void:
	g.pursuit.reset(g)
	g.heat=.0
	g.player.position=Vector3(0,0,-3.)
	g.player.rotation.y=0.
	g._center_view()
	g.update_camera(1.)
	g.pursuit.report(g,1.18)
	step(1)
	g.police.position=Vector3(0,0,3.)
	g.police.rotation=Vector3.ZERO
	g.police.set_meta("road_speed",.0)
	step(1)

func approach_on_foot()->void:
	g.player.position=Vector3(-115,0,-23)
	g.pursuit.report(g,2.77)
	var clear:=true
	for i in 440:
		step(1)
		if not g.city._vehicle_clear(g.player.position,g.player.position,.263,g.vehicle_obstacles,null):
			clear=false
		if g.arrest_timer>.0 or not g.pursuit.active:break
	check(clear and g.arrest_timer>.0 and g.pursuit.team[0].officer.visible,
		"Brake short of a pedestrian and reach them on foot")

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	g.campaign.live=true
	g.campaign.logbook.start()
	g.campaign.resume_streets()
	for car in g.vehicle_obstacles:
		if not car.has_meta("patrol"):car.hide()
	for p in g.people:p.position=Vector3(46,0,23)
	for unit in g.pursuit.team:
		var rider=unit.cockpit.rider
		var foot=unit.officer.get_meta("portrait")
		var cap:MeshInstance3D=rider.get_node("DutyCap")
		var same:=true
		for field in ["structure","features","nuance","beard_shape","cut_lift","dye","iris_tone"]:
			if rider.finish.get_shader_parameter(field)!=foot.finish.get_shader_parameter(field):same=false
		check(same and rider.mesh==foot.mesh and rider.complexion==foot.complexion and
			cap.mesh==foot.listener.hat.mesh and rider.finish!=foot.finish,
			"Unit %d retains the officer's face and cap on dismount"%(unit.officer.index+1))
	var officer:=g.pursuit.team[0].officer
	var second:=g.pursuit.team[1].officer
	approach_on_foot()
	call_patrol()
	var cabin:Node3D=g.police.get_node("Cockpit")
	check(officer.visible and g.police.has_meta("on_foot") and not cabin.passenger.visible,"Officer steps into the street")
	var first:=officer.position
	step(28)
	print("Officer ",first," to ",officer.position)
	check(first.distance_to(officer.position)>2. and g.pursuit.foot_target(g)==officer,"Closes on a player on foot")
	for i in 23:
		if g.arrest_timer>.4:break
		step(1)
	check(g.arrest_timer>.24 and g.arrest_timer<1.91,"Time to react before arrest")
	var charges:=g.gas
	var press:=InputEventJoypadButton.new()
	press.button_index=JOY_BUTTON_RIGHT_SHOULDER
	press.pressed=true
	root.push_input(press,true)
	press.pressed=false
	root.push_input(press,true)
	check(g.arrest_timer==.0 and officer.breath>4. and g.gas==charges-8. and g.pursuit.dusted==1,"One close fart breaks the grab and spends gas")
	step(12)
	check(not officer.seen and g.heat>0. and officer.has_meta("reaction") and not g.pursuit.foot_target(g),"Brief stun and no repeated stun lock")
	g.runner.reset()
	for i in 67:
		g.player.position.z-=.432
		step(1)
	check(g.player.position.distance_to(officer.position)>22. and g.arrest_timer==.0,"Time to run away")
	g.player.position.z=-72.
	step(200)
	check(not g.pursuit.active and g.heat==.0 and not officer.visible,"Clear the search and return the officer to the car")
	call_patrol()
	step(32)
	g.pursuit.report(g,1.76)
	step(1)
	second.deploy(g.player.position+Vector3(2.,0.,.23))
	g.toot()
	check(officer.breath>3. and second.breath==.0,"Only one officer gets a faceful")
	var door:=g.city.car_exit_point(g.police,g.vehicle_obstacles,g.people)
	g.player.position=door
	g.interact()
	check(g.current_car==g.police and officer.visible and officer.stranded and g.street_keys.drivers.is_empty(),"Steal the vacated patrol car without a duplicate driver")
	g.arrest()
	check(not officer.visible and not second.visible and g.current_car==null and not g.police.visible,"Arrest resets both officers and the cruiser")
	call_patrol()
	step(104)
	check(g.player.position==g.START and g.heat==.0,"An ignored arrest warning is enforced")
	call_patrol()
	var block:Node3D=g.depot.bays[0].car
	block.show()
	g.player.position=g.depot.bays[0].step+Vector3.LEFT*2.17
	officer.position=block.position+Vector3(3.8,0,-.24)
	g.police.position=block.position+Vector3(12.,0,-3.)
	for i in 95:
		step(1)
		if g.arrest_timer>0.:break
	check(g.arrest_timer>0. and officer.position.distance_to(g.player.position)<1.59,"Approach the sidewalk around a parked cruiser")
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(.26).timeout
	if not failures:print("PASS foot_patrol")
	quit(failures)
