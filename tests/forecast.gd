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
	c.open_phone("forecast")
	c.phone._use(0)
	var job:Node3D=task.job
	check(task.active and task.id=="forecast" and g.mission==20 and job.phase==job.WALK,"Start at the pier through Jobs")
	press(KEY_F)
	check(g.clouds.is_empty() and job.phase==job.WALK,"No off-camera pass")
	g.keys=[KEY_D]
	tick(34)
	g.keys=[]
	saved.read()
	check(job.phase==job.REPORT and job.takes==1 and saved.step_for("forecast")==1,"Walk on set and save the live shot")
	check(task.voice.playing and task.voice.stream.resource_path.ends_with("forecast_desk.ogg"),"Voiced TV intro")
	press(KEY_TAB)
	var held:float=job.time
	tick(24)
	check(c.phone.visible and task.voice.stream_paused and job.time==held,"Freeze the broadcast on the phone")
	c.hold()
	check(not task.active and not job.visible and not task.voice.playing,"Leave the set cleanly")
	c.join("forecast")
	check(job.phase==job.REPORT and job.x==job.MARK,"Resume directly at the microphone")
	tick(118)
	check(task.voice.stream.resource_path.ends_with("forecast_advisory.ogg") and job.phase==job.REPORT,"Forecaster speaks before the window")
	press(KEY_F)
	check(job.phase==job.CUT and not task.finished and not job.late,"Early gas blows the take")
	press(KEY_F)
	g.sound.voices.adjust(.0)
	tick(129)
	check(job.phase==job.LIVE and job.takes==2 and not task.voice.playing,"Second take has a silent visual cue")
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
	tick(23)
	check(task.voice.stream.resource_path.ends_with("forecast_reaction.ogg"),"Weather anchor reacts")
	tick(87)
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
	check(not task.active and c.open_phone(),"The result returns to free roam automatically")
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(.25).timeout
	if failures==0:print("PASS forecast")
	quit(failures)
