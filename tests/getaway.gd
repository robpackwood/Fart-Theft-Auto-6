extends SceneTree

const Driver:=preload("res://tests/test_driver.gd")
var g:Driver
var failed:=0

func _initialize()->void:call_deferred("run")

func check(ok:bool,what:String)->void:
	if ok:print("OK ",what)
	else:
		failed+=1
		push_error(what)

func key(k:Key)->void:
	var event:=InputEventKey.new()
	event.pressed=true
	event.keycode=k
	g._input(event)
	g._unhandled_input(event)

func frames(count:int)->void:
	for i in count:g._process(1./60.)

# The test driver can hit cross traffic during the getaway. Both the
# cruiser brakes and the stun timer run on the slowed street clock.
func street_seconds(duration:float)->void:
	var end:=g.game_time+duration
	for i in ceili(duration*60.*5.):
		if g.game_time>=end-.00001:return
		frames(1)
	check(g.game_time>=end-.00001,"The street clock resumes after a crash")

func run()->void:
	if not Driver.isolated_profile():
		quit(1)
		return
	seed(798)
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	frames(17)
	key(KEY_E)
	var chase:RefCounted=g.pursuit
	var first=chase.team[0]
	check(g.current_car==g.player_car and not chase.active and g.heat==.0,
		"Getting into BEAN-01 starts no chase")
	# The player owns BEAN-01. Begin the chase with a separate report.
	chase.report(g,1.3)
	var exit_speed:=-1.
	var exit_steering:=.0
	for i in 166:
		var in_gate:bool=first.car.has_meta("leaving_garage")
		frames(1)
		if in_gate and not first.car.has_meta("leaving_garage"):
			exit_speed=first.car.get_meta("road_speed",.0)
			exit_steering=first.steering
	check(exit_speed>0. and exit_speed*exit_speed<=15.*g.city.road_grip()*3.55 and exit_steering<-.8,
		"Garage exit prepares the right turn within available tire grip")
	check(first.post and first.car.position.distance_to(first.post.street)>7. and first.back==.0
		and first.car.get_meta("road_speed",.0)>8.,"Lead car clears the occupied lane without backing toward the station")
	check(g.street_guide.caption(g).contains("Fart [F]"),"A driver gets the chase hint before the patrol reaches the bumper")
	g.using_pad=true
	check(g.street_guide.caption(g).contains("Fart [R1]"),"Controller hint for the same action")
	g.using_pad=false
	# Let the station response reach the opening junction. Pull away
	# on sight and release the plume once the cruiser is behind us.
	var approaching:=false
	for i in 700:
		frames(1)
		if not chase.active:break
		if not first.seen:continue
		g.keys=[KEY_W]
		if first.car.position.z< -13. and first.car.position.z>g.player.position.z and first.car.get_meta("road_speed",.0)>18.:
			approaching=true
			break
	check(approaching,"Approaching sirens get through cross traffic at the opening junction")
	frames(2)
	var stock:float=g.gas
	key(KEY_F)
	frames(5)
	check(g.gas<stock and chase.dusted==0 and first.seen,"A fart behind the car uses gas and has to reach a patrol")
	for i in 84:
		frames(1)
		if chase.dusted:break
	check(chase.dusted==1 and first.cough>2. and not first.seen,"A moving car breathes in a live plume")
	check(g.street_guide.caption(g).contains("CROP DUSTED"),"Contact cue rewards the timing")
	var left:float=first.cough
	g._toggle_pause()
	frames(40)
	check(first.cough==left and not first.flash.reply.playing,"Pause holds the reaction and silences the reply")
	g._toggle_pause()
	street_seconds(52./60.)
	check(absf(first.cough-(left-52./60.))<.018,"Reaction follows simulated time even through a slow-motion crash")
	check(first.cough>.0 and first.car.get_meta("road_speed",66.)<15. and g.arrest_timer==.0,"Driver brakes and cannot arrest through a cloud")
	g.keys=[]
	street_seconds(92./60.)
	check(first.cough==0. and first.recovering>0.,"Temporary recovery window prevents repeated stuns")
	g.reset_after_loss(false)
	check(chase.dusted==0 and first.cough==.0 and first.recovering==.0 and not first.intake.is_finite(),"Reset clears the reaction and old air intake position")
	g.clear_clouds()
	first.car.position=Vector3(1.5,0.,10.)
	first.car.rotation=Vector3.ZERO
	var vapor:=g.acquire_cloud()
	vapor.position=Vector3(1.5,0.,8.48)
	vapor.visual_only=true
	chase._inhale(g,first,0,1./30.)
	check(first.cough==0.,"Cosmetic venting cannot obstruct a patrol")
	vapor.visual_only=false
	vapor.position=Vector3(1.5,0.,5.48)
	first.car.position.z=4.
	chase._inhale(g,first,0,.12)
	check(first.cough>2.,"Swept intake catches a cloud even on a slow frame")
	chase.reset(g)
	var other:=g.traffic[0]
	other.position=Vector3(-5.,0.,1.5)
	first.showing=true
	first.car.position=Vector3(1.5,0.,19.)
	first.car.set_meta("road_speed",23.)
	check(chase.crossing_room(other,Vector3.RIGHT,20.)<1.2,"A driver on a crossing path brakes before the lane")
	check(chase.crossing_room(other,Vector3.FORWARD,20.)==20.,"Parallel traffic keeps moving")
	other.position.x=.0
	check(chase.crossing_room(other,Vector3.RIGHT,20.)==20.,"A vehicle already crossing clears the intersection")
	first.car.position.z=-8.
	other.position.x=-5.
	check(chase.crossing_room(other,Vector3.RIGHT,20.)==20.,"Waiting driver resumes when the patrol has passed")
	g.queue_free()
	await process_frame
	await create_timer(.35).timeout
	if failed==0:print("PASS getaway")
	quit(failed)
