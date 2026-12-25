extends SceneTree
class Driver extends "res://tests/test_driver.gd":
	var gaze:=Vector2.ZERO
	func axis(id:JoyAxis)->float:
		match id:
			JOY_AXIS_RIGHT_X:return gaze.x
			JOY_AXIS_RIGHT_Y:return gaze.y
		return .0
var g:Driver
var failures:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,line:String)->void:
	if ok:print("OK ",line)
	else:
		failures+=1
		push_error("FAIL "+line)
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
func tick(n:int)->void:
	for i in n:g._process(.05)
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
	var m:=g.midway
	var c:=m.crowd
	tick(3)
	check(not c.shown and c.locals.is_empty(),"No distant visitors allocated")
	g.player.position=m.MOUTH
	g._center_view()
	tick(4)
	check(c.staff.size()==6 and c.locals.size()==22 and c.shown and m.stalls.size()==6,"Festival cast and concessions")
	var accessible:=true
	var closed:=true
	for z in range(-7,6):
		accessible=accessible and g.city.clear_at(m.SITE+Vector3(0,0,11.72+.24*z),.417)
	for x in range(-55,56):
		closed=closed and not g.city.clear_at(m.SITE+Vector3(x*.09,0,11.72),g.city.CAR_RADIUS)
	check(accessible and closed,"Bollards admit visitors and stop cars")
	var visitors:=c.locals.duplicate()
	var fx:=g.sound.events
	var unique:Dictionary={}
	var loops:=0
	for id in fx.clips:
		var clip:AudioStreamWAV=fx.clips[id]
		var span:Vector2i=fx.CUTS[id]
		if clip.loop_mode==AudioStreamWAV.LOOP_FORWARD and -span.y==clip.loop_end:loops+=1
		if clip.data.size()==absi(span.y)*2:unique[hash(clip.data)]=true
	check(unique.size()==15 and loops==4 and fx.cues.size()==5,"Fifteen full-size clips with four loop boundaries and a fixed cue pool")
	check(fx.beds.murmur.playing and fx.beds.bearings.playing,"Ambient crowd and Ferris wheel")
	# 3D audio enters the mixer at the next physics update.
	g._toggle_pause()
	tick(1)
	await physics_frame
	await physics_frame
	tick(2)
	await create_timer(.074).timeout
	var marker:=fx.beds.murmur.get_playback_position()
	await create_timer(.142).timeout
	print("Paused ",fx.muted," in mixer ",fx.beds.murmur.stream_paused," head ",marker," -> ",fx.beds.murmur.get_playback_position())
	check(absf(fx.beds.murmur.get_playback_position()-marker)<.06,"Pause keeps crowd playback position")
	check(fx.muted and fx.beds.murmur.stream_paused,"Ambient response to pause")
	g._toggle_pause()
	tick(1)
	await create_timer(.178).timeout
	check(fx.beds.murmur.get_playback_position()>marker+.07,"Crowd resumes on the street")
	var open:=true
	g.wallet.award("Lunch",20)
	for i in m.booths.size():
		g.player.position=m.booths[i]
		open=open and g.city.clear_at(g.player.position,.417) and not g.city.clear_at(m.stalls[i].global_position,.38)
		g.gas=15.
		tick(13)
		# Idling between booths regenerates an emergency reserve of up to 16.
		var reserve:=g.gas
		var before:=g.wallet.balance
		if i%2:press(KEY_Q)
		else:press(JOY_BUTTON_X,true)
		press(KEY_Q)
		check(c.counter==i and reserve>=15. and reserve<=16. and is_equal_approx(g.gas-reserve,32.) and g.wallet.balance==before-2,"One purchase at "+m.Ground.NAMES[i])
	check(open,"Clear paths past solid carts")
	g.player.position=m.SITE
	var initial:Vector3=m.pods[0].global_position
	tick(60)
	var good:=initial.distance_to(m.pods[0].global_position)>2.
	for pod in m.pods:good=good and absf(pod.rotation.z)<.047 and absf(pod.global_position.distance_to(m.AXIS)-m.Wheel.RADIUS)<.001
	check(good,"Upright baskets rotate around the axle")
	g.player.position=Vector3.ZERO
	tick(28)
	check(not fx.audible and not fx.beds.murmur.playing and not fx.beds.bearings.playing,"Fade the festival outside its block")
	check(not c.shown and not c.locals[0].visible and not c.locals[0].get_meta("animation").active,"Retire off-screen animation")
	g.player.position=m.SITE
	tick(3)
	check(visitors==c.locals and c.locals[0].visible,"One cast across visits")
	var r:=m.trip
	g.player.position=m.DESK
	g.heat=1.
	press(KEY_E)
	check(not r.active,"No ride during a chase")
	g.heat=.0
	tick(4)
	check(r.panel.visible and g.city.clear_at(m.DESK,.415),"Ride prompt at the steps")
	g.gas=100.
	press(JOY_BUTTON_Y,true)
	tick(72)
	check(r.seated and r.active and not g.campaign.available() and not g.player.visible,"Board a passing seat and hide street controls")
	if r.seated:
		var old_pos:=g.camera.position
		var clock:=m.age
		press(KEY_ESCAPE)
		tick(5)
		check(g.paused and m.age==clock and not r.layer.visible and g.camera.position==old_pos,"Pause stops the wheel")
		press(KEY_ESCAPE)
		g.gaze=Vector2(-.697,.5)
		tick(6)
		g.gaze=Vector2.ZERO
		check(r.yaw>.24 and r.tilt<-.246,"Controller look")
		var yaw:float=r.yaw
		var mouse:=InputEventMouseMotion.new()
		mouse.relative=Vector2(60,20)
		g._input(mouse)
		check(is_equal_approx(r.yaw,yaw-.246),"Mouse pans the wheel view without a button")
		press(KEY_C)
		press(KEY_F)
		tick(6)
		check(g.player.visible and r.view==1 and absf(r.swing)>.048 and not r.won and g.gas==92.,"External camera and rocking basket")
		press(JOY_BUTTON_RIGHT_STICK,true)
		tick(5)
		check(r.view==2 and g.camera.position.distance_to(r.rider.head.global_position)<1.,"Ride portrait")
		var before:=g.wallet.packets
		var aligned:=true
		for i in 340:
			if r.green():break
			tick(1)
			var offset:=r.seat.to_local(r.rider.pelvis.global_position)
			if aligned and offset.distance_to(Vector3(.0,-1.388,-.288))>.006:print("Seat offset ",offset)
			aligned=aligned and offset.distance_to(Vector3(.0,-1.388,-.288))<.006
		check(aligned and r.green() and g.player.position.y>13.6,"Seat tracks the arch")
		press(JOY_BUTTON_RIGHT_SHOULDER,true)
		tick(17)
		press(KEY_F)
		check(r.won and g.wallet.packets==before+1,"Exactly one packet at the top")
		tick(388)
		check(not r.active and g.player.visible and g.player.get_meta("actor_shadow").visible and g.player.position.distance_to(m.DESK)<.15,"Automatic return to the fair")
		press(KEY_E)
		tick(78)
		press(JOY_BUTTON_B,true)
		tick(9)
		check(not r.active and not r.layer.visible and g.campaign.available() and g.game_interface.gameplay.visible,"Early exit restores street controls")
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(.26).timeout
	if not failures:print("PASS midway")
	quit(failures)
