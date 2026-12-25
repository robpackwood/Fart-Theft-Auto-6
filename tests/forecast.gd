extends SceneTree

const Driver:=preload("res://tests/test_driver.gd")
const Log:=preload("res://scripts/story_log.gd")
const Mail:=preload("res://scripts/station_mail.gd")
var g:Driver
var failures:=0

func _initialize()->void:call_deferred("run")

func check(ok:bool,words:String)->void:
	if ok:print("OK ",words)
	else:
		failures+=1
		push_error("FAIL "+words)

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

func tick(count:int)->void:
	for i in count:g._process(.05)

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	var c:Node=g.campaign
	var task:Node=c.odd_jobs
	c.start_as(2)
	var cash:=g.wallet.balance
	var fov:=g.camera.fov
	var saved:=Log.new()
	c.track("forecast")
	check(c.gps=="forecast" and c.last_position==task.address("forecast"),"Pin the weather cam at North Pier")
	var prior_iris:Variant=g.view_lens.get_shader_parameter("aperture")
	c.open_phone("forecast")
	c.phone._use(0)
	var job:Node3D=task.job
	check(task.active and task.id=="forecast" and g.mission==20 and job.phase==job.WALK,"Start at the pier through Jobs")
	var graded:=true
	for source:ArrayMesh in [job.Deck,job.Microphone,job.Cloth,job.Rotor,job.rig.mesh]:
		var tiers:PackedInt32Array=source.get_meta("indices")
		graded=graded and source.get_surface_count()==1 and tiers[0]>tiers[1] and tiers[1]>tiers[2]
	check(graded and job.get_node("Pier").mesh==job.Deck and job.cups.mesh==job.Rotor,"North Pier, mic, windsock and cups share the three-level Blender set")
	var aim:Vector3=job.rig.to_local(job.to_global(Vector3(job.MARK,1.48,0.)))
	var tripod:AABB=job.rig.transform*job.rig.mesh.get_aabb()
	check(job.shot_id==&"rail" and absf(aim.x)<.004 and aim.z< -2.7 and tripod.position.x>.98 and tripod.end.z<2.5,
			"The tripod faces the mark, fits the pier and leaves the walk clear")
	var foot:Vector3=job.mic.position
	var bell:Vector3=job.sock.position
	var angle:float=job.spin
	press(KEY_F)
	check(g.clouds.is_empty() and job.phase==job.WALK,"No off-camera pass")
	g.keys=[KEY_D]
	tick(34)
	g.keys=[]
	saved.read()
	check(job.phase==job.REPORT and job.takes==1 and saved.step_for("forecast")==1,"Walk on set and save the live shot")
	check(task.voice.playing and task.voice.stream.resource_path.ends_with("forecast_desk.ogg"),"Voiced TV intro")
	check(job.spin!=angle and job.rpm<70. and job.sock.rotation.x>.71,"Weather gear registers a light breeze on arrival")
	check(job.shot_id==&"crew" and task.hero.stage_target.is_finite(),"The over-shoulder shot holds the performer on the live lens")
	var camera_pose:=g.camera.global_transform
	angle=job.spin
	press(KEY_TAB)
	var held:float=job.time
	tick(24)
	check(c.phone.visible and task.voice.stream_paused and job.time==held and job.spin==angle and g.camera.global_transform==camera_pose,"Freeze the broadcast on the phone")
	c.hold()
	check(not task.active and not job.visible and not task.voice.playing,"Leave the set cleanly")
	c.join("forecast")
	check(job.phase==job.REPORT and job.x==job.MARK,"Resume directly at the microphone")
	tick(46)
	check(job.shot_id==&"cups" and g.view_lens.get_shader_parameter("aperture")>.5,
			"Desk commentary cuts to a shallow-focus insert")
	tick(72)
	check(job.shot_id==&"live","The broadcast locks onto the player before the advisory")
	camera_pose=g.camera.global_transform
	check(task.voice.stream.resource_path.ends_with("forecast_advisory.ogg") and job.phase==job.REPORT,"Forecaster speaks before the window")
	press(KEY_F)
	check(job.phase==job.CUT and not task.finished and not job.late,"Early gas blows the take")
	press(KEY_F)
	g.sound.voices.adjust(.0)
	tick(129)
	check(job.phase==job.LIVE and job.takes==2 and not task.voice.playing,"Second take has a silent visual cue")
	check(job.shot_id==&"live" and g.camera.global_transform.is_equal_approx(camera_pose),
			"An early miss and muted retake return to the same live composition")
	press(KEY_ESCAPE)
	held=job.elapsed
	tick(68)
	check(g.paused and job.elapsed==held,"Pause preserves the timing window")
	g._toggle_pause()
	tick(57)
	check(job.phase==job.CUT and job.late and g.wallet.balance==cash and not c.logbook.done.has("forecast"),"Missed cue pays nothing")
	tick(124)
	g.sound.voices.adjust(1.)
	press(JOY_BUTTON_RIGHT_SHOULDER,true)
	press(KEY_F)
	tick(15)
	check(job.phase==job.GUST and g.clouds.size()==1 and job.to_local(g.clouds[0].position).x>.7 and job.mic.rotation.z<-.1,"RB fires one gust and knocks the mic sideways")
	check(job.rpm>160. and job.sock.rotation.x<.19 and job.mic.position==foot and job.sock.position==bell,"Live gust extends the fabric and spins the cups without dislodging the stand")
	tick(23)
	check(task.voice.stream.resource_path.ends_with("forecast_reaction.ogg"),"Weather anchor reacts")
	tick(9)
	var face:Node3D=task.hero.face
	var toward:Vector3=(job.sock.global_position-face.global_position).normalized()
	check(face.global_basis.z.normalized().dot(toward)>.72 and face.partner_eye.is_finite(),
			"The neck and body turn toward the actual wind gauge")
	check(job.shot_id==&"gauge" and task.hero.face.pose_alarm>.4,"Watch the gust as it catches the sleeve")
	tick(12)
	check(face.global_basis.z.normalized().dot(toward)>.72 and job.shot_id==&"reaction",
			"The subject holds the eyeline across the cut")
	tick(34)
	check(face.global_basis.z.normalized().dot(face.global_position.direction_to(g.camera.global_position))>.94,
			"Eyes and head come back to camera")
	check(job.shot_id==&"reaction" and task.hero.face.pose_alarm<.01,"Return to the lens for the reaction")
	tick(32)
	check(job.rpm<70. and is_zero_approx(job.mic.rotation.z) and job.sock.rotation.x>.69,"Meter spins down and the stand settles after the gust")
	saved.read()
	check(task.finished and g.wallet.balance==cash+600 and saved.done.get("forecast")==1 and saved.messages.has("forecast"),"Save the win and pay once")
	check(g.bumper_stickers.WEATHER_CAM_STICKER in g.bumper_stickers.unlocked(g),"Weather cam sticker unlocked")
	tick(11)
	press(KEY_ENTER)
	check(not task.active and g.clouds.is_empty() and not task.hero.guided and is_equal_approx(g.camera.fov,fov) and g.mission==10,"Back to street camera and controls")
	g.sound.voices.say(Mail.NOTES.forecast[3],true)
	check(g.sound.voices.mail.playing and g.sound.voices.mail.stream.get_length()>6.,"Replay the weather desk voicemail")
	c.join("forecast")
	g.keys=[KEY_RIGHT]
	tick(214)
	g.keys=[]
	press(KEY_F)
	tick(127)
	check(task.finished and g.wallet.balance==cash+685 and c.logbook.done.forecast==2 and c.logbook.messages.count("forecast")==1,"Keyboard replay pays an encore and keeps a single voicemail")
	tick(145)
	check(not task.active and not task.hero.stage_target.is_finite() and is_zero_approx(task.hero.face.pose_alarm)
			and g.view_lens.get_shader_parameter("aperture")==prior_iris,"Clear stage direction and restore the iris in free roam")
	c.join("forecast")
	g.keys=[KEY_RIGHT]
	tick(35)
	g.keys=[]
	var run_time:float=task.passed-job.elapsed+job.DESK_TIME
	press(KEY_SPACE)
	press(JOY_BUTTON_A,true)
	check(is_equal_approx(task.passed,run_time) and job.phase==job.REPORT and job.shot_id==&"live"
			and task.playing_voice=="forecast_advisory","Skip only the desk, including its full time in the record")
	tick(78)
	press(KEY_ENTER)
	check(job.phase==job.LIVE and not task.finished,"Skip cannot pass the timing window")
	press(KEY_F)
	tick(15)
	press(KEY_SPACE)
	check(not task.finished and job.phase==job.GUST,"The initial blast still plays")
	tick(25)
	run_time=task.passed-job.elapsed+job.GUST_TIME
	press(JOY_BUTTON_A,true)
	press(JOY_BUTTON_A,true)
	check(task.finished and is_equal_approx(task.passed,run_time) and g.wallet.balance==cash+770 and g.clouds.is_empty()
			and not task.voice.playing,"Pad skips the tag without double payment, lingering audio or a faster record")
	tick(145)
	check(not task.active and c.open_phone(),"The result returns to free roam automatically")
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(.25).timeout
	if failures==0:print("PASS forecast")
	quit(failures)
