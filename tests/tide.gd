extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
const River:=preload("res://scripts/river.gd")
var g:Node3D
var failed:=0

func _initialize()->void:call_deferred("run")

func check(ok:bool,what:String)->void:
	if ok:print("OK ",what)
	else:
		push_error(what)
		failed+=1

func plunge(start:Vector3,yaw:float,speed:float,river:bool)->void:
	g.terrain.begin_step()
	var car:Node3D=g.current_car
	var checkpoint_heat:float=g.heat if g.wedding.active else 0.
	g.heat=8.
	car.position=start
	g.player.position=start
	car.rotation=Vector3(0,yaw,0)
	car.set_meta("speed",speed)
	g.keys=[KEY_W if speed>=0. else KEY_S]
	for i in 55:
		g._process(1./30.)
		if g.immersion.active:break
	g.keys=[]
	check(g.immersion.active and river==g.immersion.river,"Drive across %s at %s m/s from %s"%["quay" if river else "beach",speed,start])
	if g.immersion.active:check(not g.immersion.echo.vessel,"Submersion cancels any queued response")
	if not g.immersion.active:
		print("Blocked at ",car.position," speed ",car.get_meta("speed"))
		return
	var bank:ShaderMaterial=g.city.island.river.walk.finish
	if river:
		var hole:=Vector3(g.immersion.origin.x,g.immersion.origin.z,3.6)
		check(bank.get_shader_parameter("breach").is_equal_approx(hole),"Railing opens at the point of impact")
	g._toggle_pause()
	g._process(.4)
	check(g.immersion.elapsed==0. and g.game_interface.pause_screen.is_visible_in_tree(),"The plunge pauses with the game")
	g._toggle_pause()
	var left:Vector3=car.position
	for i in 11:g._process(.1)
	check(car.position.distance_to(left)>2. and g.immersion.spray.visible and car.position.y<0.,"Moving wake and spray follow the sinking car")
	for i in 21:g._process(.1)
	check(car.position.y<g.immersion.contact.y-2. and not g.immersion.spray.visible,"Roof sinks beneath the surface")
	for i in 20:
		if not g.immersion.active:break
		g._process(.1)
	check(bank.get_shader_parameter("breach")==Vector3.ZERO,"Railing resets after rescue")
	check(not g.immersion.active and not g.immersion.card.visible and g.heat==checkpoint_heat,"Wreck clears and pursuit resets to the checkpoint state")
	if g.wedding.active:
		check(g.mission==g.wedding.checkpoint and g.player.position.distance_to(start)>20.,"Rescue restores story checkpoint")
	else:
		check(g.player.visible and not g.current_car and g.city.clear_at(g.player.position,.34) and g.player.position.distance_to(car.position)<3.2,"Dry roadside reset")
		g.interact()
		check(g.current_car==car and is_zero_approx(car.get_meta("speed")),"Recovered car can be driven again")

func horns()->void:
	g.city.island.ocean.track(g)
	var reply:AudioStreamPlayer3D=g.immersion.echo
	g.honk()
	var ship:Node3D=reply.vessel
	check(ship!=null and reply.due>g.game_time+.5 and reply.replies==0,"The closest boat waits to return a honk")
	if not ship:return
	g.game_time=reply.due+.02
	g.city.island.ocean.track(g)
	var source:=reply.global_position
	check(reply.replies==1 and reply.stream!=null and reply.stream.get_length()>2.5 and reply.stream==reply.NOTES[0],"The reply uses the first complete maritime cue")
	g._toggle_pause()
	g._process(.4)
	check(reply.resume_at>=0. and not reply.playing,"Pause on the first frame holds a queued spatial reply")
	g._toggle_pause()
	g._process(.02)
	check(reply.resume_at<0. and reply.playing,"The horn resumes with gameplay")
	await physics_frame
	await physics_frame
	g._toggle_pause()
	g._process(.08)
	check(reply.resume_at>=0. and not reply.playing,"Pause during the reply holds its position")
	g._toggle_pause()
	g._process(.02)
	check(reply.playing and reply.resume_at<0.,"In-progress reply resumes on the same spatial player")
	g.game_time+=1.37
	g.city.island.ocean.track(g)
	check(reply.global_position.distance_to(source)>7. and reply.smoke.visible,"The sound source and smoke ring follow the boat")
	g.horn_cooldown=0.
	g.honk()
	check(reply.due<0. and reply.replies==1,"Repeated passing signals do not stack boat replies")
	g.game_time+=2.
	g.city.island.ocean.track(g)
	check(not reply.vessel and not reply.smoke.visible,"Used rings retire without a timer or an orphan")
	g.horn_cooldown=0.
	reply.next=0.
	g.honk()
	check(reply.vessel==ship,"A new call reuses the same spatial player")
	g.street_guide.cancel()

func run()->void:
	if not Driver.isolated_profile():
		quit(1)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_island()
	await horns()
	check(g.city.island.ocean.sea_root.get_child_count()==48,"All water sectors present")
	for a:float in [.03,PI*.5,PI,1.5*PI]:
		var p:Vector2=g.city.island.shore(a,6.)
		var backwards:=a==PI
		plunge(Vector3(p.x,0,p.y),-PI/2.-a+(PI if backwards else 0.),-8. if backwards else (0. if a==.03 else 38.),false)
	plunge(Vector3(120.,0,33.),-PI/2.,21.,true)
	plunge(Vector3(157.,0,-39.),PI/2.,35.,true)
	g.wedding.begin_tour()
	g.wedding.checkpoint=2
	g.wedding.restore()
	var east:Vector2=g.city.island.shore(.03,5.)
	plunge(Vector3(east.x,0,east.y),-PI/2.,17.,false)
	g.wedding.tour_active=false
	g.wedding.restore()
	plunge(Vector3(east.x,0,east.y),-PI/2.,21.,false)
	await g.finish_playback()
	g.queue_free()
	await process_frame
	await create_timer(.25).timeout
	print("PASS tide" if failed==0 else "FAIL tide %s"%failed)
	quit(1 if failed else 0)
