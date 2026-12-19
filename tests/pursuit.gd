extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
var g:Node3D
var failures:=0
var dt:=1./60.
func _initialize()->void:call_deferred("run")
func check(ok:bool,what:String)->void:
	if ok:print("OK ",what)
	else:
		failures+=1
		push_error(what)

func advance(t:float)->void:
	for i in roundi(t/dt):
		g.game_time+=dt
		g.update_police(dt)

func run()->void:
	if not Driver.isolated_profile():
		quit(1)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	var chase:RefCounted=g.pursuit
	check(chase.team.size()==3 and g.city.island.coast_grid.region.has_area(),"Cruisers and shared navigation ready before a chase")
	for car in g.vehicle_obstacles:
		if not car.has_meta("patrol"):car.hide()
	for person in g.people:person.position=Vector3(-12,0,24)
	g.player.position=Vector3(0,0,0)
	g.player.rotation.y=0.
	g.camera.position=Vector3(0.,3.,6.)
	g.camera.look_at(g.player.position)
	chase.report(g,.43)
	advance(2.)
	check(not chase.active and is_zero_approx(g.heat),"A minor complaint clears without a full pursuit")
	chase.report(g,1.35)
	advance(.13)
	check(chase.active and chase.count==1 and g.police.visible and g.patrol_effects.siren.playing,"Dispatch one car and a positional siren")
	var start:Vector3=g.police.position
	advance(.93)
	print("First patrol ",start," to ",g.police.position)
	check(start.distance_squared_to(g.police.position)>1. and g.police.get_meta("road_speed")>0.,"Patrol really drives from the entry road")
	chase.report(g,3.65)
	advance(2.4)
	print("Responders ",chase.count," heat ",g.heat)
	check(chase.count==3,"High heat brings an SUV and coupe as backup")
	var plates:Dictionary={}
	for u in chase.team:
		plates[u.car.get_meta("registration_id")]=true
		check(u.car in g.vehicle_obstacles and u.car.visible and not u.car.has_meta("stolen"),"Active patrol collides with traffic")
	check(plates.size()==3,"Distinct pooled registrations")
	await physics_frame
	g._toggle_pause()
	g._process(.05)
	check(not chase.team[0].flash.siren.playing and not chase.team[1].flash.siren.playing and not chase.team[2].flash.siren.playing,"All sirens pause with the game")
	g._toggle_pause()
	advance(.05)
	check(chase.team[1].flash.siren.playing,"Resume the sirens")
	var balance:int=g.wallet.balance
	g.player.position=Vector3(317,0,23)
	g.camera.position=g.player.position+Vector3(0,3,6)
	g.camera.look_at(g.player.position)
	advance(12.)
	print("Exit ",g.heat," escapes ",chase.escapes," balance ",balance," to ",g.wallet.balance)
	check(g.heat==0. and not chase.active and chase.escapes==1 and g.wallet.balance>balance,"Lose the chase and earn a single high-heat bonus")
	advance(1.)
	check(not g.police.visible and not chase.team[1].flash.siren.playing,"Out-of-range patrols and audio retire")
	g.player.position=Vector3(161,0,69)
	g.camera.position=Vector3(166,2,69)
	g.camera.look_at(g.player.position)
	chase.report(g,2.)
	advance(.28)
	var post:RefCounted=chase.team[0].post
	check(chase.count==1 and post==g.depot.posts[2] and g.police.position.distance_to(post.threshold)<3. and g.police.position.distance_to(g.player.position)>66.,"Across the river the cruiser starts at City precinct, then takes the bridge")
	g.police.position=g.player.position+Vector3(0,0,3.)
	g.police.rotation=Vector3.ZERO
	g.police.set_meta("road_speed",0.)
	advance(.49)
	check(g.arrest_timer>.25 and chase.active,"Stationary player gets a warning before arrest")
	advance(1.77)
	check(not chase.active and g.heat==0. and g.player.position==g.START,"Arrest returns player to a clear street")
	for u in chase.team:check(not u.car.visible and not u.flash.siren.playing,"Patrol reset")
	g.queue_free()
	await process_frame
	await create_timer(.35).timeout
	if not failures:print("PASS pursuit")
	quit(failures)
