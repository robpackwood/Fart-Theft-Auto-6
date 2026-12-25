extends Node3D

const Take:=preload("res://scripts/single_chart.gd")
const Mix:=preload("res://scripts/single_audio.gd")
const Room:=preload("res://scripts/control_room.gd")
const Book:=preload("res://scripts/episodes.gd")
const Ending:=preload("res://scripts/airwaves_ending.gd")
const KEYBOARD:=[KEY_F,KEY_H,KEY_J]
const PAD:=[JOY_BUTTON_X,JOY_BUTTON_A,JOY_BUTTON_B]
enum {OFF, BOOTH, CHECK, LIVE, REVIEW, RIGHTS, PRESS, CODA, END}
var g:Node3D
const OnAir:=preload("res://scripts/on_the_air.gd")
const CUES:=[.0,10.5,21.5,33.5,38.,43.,48.]
var inserts:OnAir
var room:=Room.new()
var mix:=Mix.new()
var hud:=preload("res://scripts/studio_display.gd").new()
var take:=Take.new()
var phase:=OFF
var timer:=.0
var active:=false
var side:=1
var pressing:Dictionary={}
var first:=true
var outlook:={}
var easier:=false
var tester:=0
var final_chorus:=false
var angle:=-1
var prev_cam:=Vector2.ZERO
var prev_intro:=-1
var cameos:Array=[]
var rating:=0
var feature:Array=[]
var reply:=""
var voice:=""

func setup(game:Node3D,layer:CanvasLayer)->void:
	g=game
	add_child(mix)
	add_child(room)
	layer.add_child(hud)
	hud.build(self)
	hide()

func _street()->Vector3:
	var stop:Vector3=g.wedding.tour.FINAL
	for z in [9.,10.5,8.,11.7,6.1,4.,.0]:
		for x in [6.71,-6.71,5.94,-5.94]:
			var point:=stop+Vector3(x,.0,z)
			if not g.city.clear_at(point,.45):continue
			var clear:=true
			for walker:Node3D in g.people:
				if walker.visible and point.distance_squared_to(walker.position)<3.61:
					clear=false
					break
			if not clear:continue
			for car:Node3D in g.vehicle_obstacles:
				if car.visible and point.distance_squared_to(car.position)<9.:
					clear=false
					break
			if clear:return point
	return stop

func enter()->void:
	if g.campaign.logbook.active!=Book.FINALE or not Book.unlocked(Book.FINALE,g.campaign.logbook.done):return
	active=true
	g.mission=15
	g.player.position=_street()
	g.player.hide()
	g.sound.suspend()
	g.sound.rain(g.city.wet,false,true)
	g.city.listen_to_fountains(g.player.position,true)
	g.city.freight_yard.listen_to_fan(g.player.position,true)
	g.city.signals.listen(g.player.position,true)
	g.radio.update(g,.0,false,true)
	g.pursuit.pause(true)
	g.game_interface.hide()
	prev_cam=Vector2(g.camera.h_offset,g.camera.v_offset)
	outlook=g.city.weather.save_front()
	_sunset(true,false)
	if not inserts:
		inserts=OnAir.new()
		add_child(inserts)
		inserts.prepare(g)
	room.build()
	room.reset()
	show()
	room.show()
	hud.show()
	var logbook:RefCounted=g.campaign.logbook
	first=not logbook.done.has("signal")
	side=logbook.choices.get("signal",1)
	easier=logbook.failed.get("signal",0)>=2
	pressing=logbook.pressing.duplicate()
	mix.level(volume())
	_change(BOOTH if pressing.is_empty() else REVIEW)

func _sunset(gold:bool,night:bool)->void:
	g.city.weather.select(g.city,g.camera,g.city.weather.BREEZE)
	g.city.set_lighting(night,gold)

func _change(next:int)->void:
	phase=next
	timer=.0
	angle=-1
	prev_intro=-1
	hud.hover=-1
	hud.queue_redraw()
	_lens(.0)

func volume()->float:
	return g.game_interface.theme_player.volume if g.game_interface.theme_on else .0

func ready_room()->void:
	mix.stop()
	mix.level(volume())
	g.sound.voices.cut()
	tester=0
	take.reset(easier)
	_change(CHECK)

func start()->void:
	take.reset(easier)
	final_chorus=false
	_change(LIVE)
	mix.begin(volume())
	g.sound.voices.announce("ready")

func _beat(at:float)->void:
	var old:=take.beat
	take.update(at)
	if old<4. and at>=4.:g.sound.voices.announce("fire_in_the_hole",true)
	if old<99. and at>=99.:g.sound.voices.announce("final_round",true)
	if at>=Take.ANSWER and not final_chorus:
		final_chorus=true
		mix.end_at=Take.OUTRO
		mix.sample_at=Take.ANSWER
		mix.riff=take.phrase

func strike(i:int)->void:
	if not phase in [CHECK,LIVE] or i<0 or i>=3:return
	if phase==LIVE:
		_beat(mix.time_now())
		if take.beat>=Take.ANSWER-.49:return
		take.hit(i)
	mix.tap(i,tester%4 if phase==CHECK else take.pitch(i))
	room.tap(i)
	if phase==CHECK:tester+=1

func _wrap()->void:
	mix.stop()
	if take.passed():
		pressing=take.summary()
		g.campaign.logbook.mix(pressing)
		g.sound.voices.announce("congratulations",true)
	else:
		g.campaign.logbook.loss("signal")
		if g.campaign.logbook.failed.signal>=2:easier=true
		pressing={}
	_change(REVIEW)

func use_backup()->void:
	pressing=g.campaign.logbook.pressing.duplicate()
	hud.queue_redraw()

func _publish()->void:
	if phase!=PRESS or pressing.is_empty():return
	if g.campaign.logbook.active!=Book.FINALE or not Book.unlocked(Book.FINALE,g.campaign.logbook.done):return
	g.campaign.finish("signal",0,side)
	var logbook:RefCounted=g.campaign.logbook
	if logbook.active!="" or not logbook.published():return
	rating=Ending.score(logbook.record,logbook.edition)
	feature=Ending.story(rating,side)
	g.radio.new_record()
	g.campaign.bonus.install(g)
	var tier:=Ending.tier(rating)
	cameos=[
		["LEN","My first royalty check was eight bucks. Today I got my fart back."],
		["BARRY","They’re playing it at Fart Club. Upstairs. Nobody’s made it downstairs yet."] if tier>0 else ["FLO","Gas City just set a record for most people opening a window at once."],
		["JULES","Dev and I danced to it. My dress inflated. We finished the waltz on the ceiling."] if tier==1 else (["DOT","My extractor fan took off. The space program wants the recipe."] if side==2 else ["DOT","The school band wants the sheet music. I sent them a can opener."]),
		["YOU","Hear that? That bit’s mine."],
		["FLO","I thought you did that in the booth."],
		["YOU","I did it again."]
	]
	mix.release(volume(),pressing)
	_change(CODA)

func _lens(dt:float)->void:
	var shot:=0
	var progress:=.0
	match phase:
		BOOTH:shot=3
		CHECK:shot=0
		LIVE:
			if take.beat>=Take.ANSWER:shot=4 if take.beat<Take.OUTRO else 2
		REVIEW:shot=1
		RIGHTS,PRESS:shot=4
		CODA:
			var n:=0
			var beat:=mix.clock-Mix.CUT
			while n+2<CUES.size() and beat>=CUES[n+1]:n+=1
			progress=clampf(inverse_lerp(CUES[n],CUES[n+1],beat),.0,1.)
			shot=[2,6,7,1,4,3][n]
			if n!=prev_intro:
				prev_intro=n
				voice=cameos[n][0]
				reply=cameos[n][1]
				g.sound.voices.say(reply,false,g.campaign.logbook.avatar if voice=="YOU" else -1)
				if n==4:_sunset(false,true)
		END:shot=6 if side==1 else 7
	var cut:=angle!=shot or dt==.0
	angle=shot
	room.visible=shot<6
	if shot<6:
		if inserts.visible or not inserts.lens.is_empty():inserts.leave(g)
		room.frame(g.camera,shot,1. if cut else 1.-exp(-dt*18.))
	elif phase==END:
		if inserts.visible:inserts.leave(g)
		inserts.paper(g,side,timer)
	else:
		inserts.insert(g,voice,reply,side,progress)
	if cut:g.camera.reset_physics_interpolation()
	g.city.update_weather(g.camera,g.wind)

func step(dt:float)->void:
	timer+=dt
	if mix.playing:
		var at:=mix.run(dt)
		if phase==LIVE:
			_beat(at)
			if not mix.playing:_wrap()
		elif phase==CODA and not mix.playing:
			_change(END)
		if mix.last_hit>=0 and absf(at-mix.last_time)<.11:room.tap(mix.last_hit)
	if phase==CODA:g.campaign.bonus.tick(dt)
	room.pose(dt,mix.clock,mix.playing)
	_lens(dt)
	hud.queue_redraw()

func pause(yes:bool)->void:
	if not active:return
	mix.freeze(yes)
	if inserts.visible:inserts.process_mode=Node.PROCESS_MODE_DISABLED if yes else Node.PROCESS_MODE_INHERIT
	g.game_interface.visible=yes
	hud.visible=not yes
	if not yes:mix.level(volume())

func _confirm()->void:
	match phase:
		BOOTH:ready_room()
		CHECK:start()
		REVIEW:
			if pressing.is_empty():start()
			else:
				mix.stop()
				_change(RIGHTS)
		RIGHTS:_change(PRESS)
		PRESS:
			if timer>.28:_publish()
		CODA:
			if timer>.44:
				g.sound.voices.dialogue.stop()
				mix.stop()
				_sunset(false,true)
				_change(END)
		END:
			if timer>.28:
				g._street_action(retire)
				g.campaign.resume_streets()

func _other()->void:
	match phase:
		CHECK:easier=not easier
		REVIEW:
			if pressing.is_empty():ready_room()
			elif mix.playing:mix.stop()
			else:mix.reprise(volume(),pressing.phrase,true)
		RIGHTS:_change(REVIEW)
		PRESS:_change(RIGHTS)
		END:
			_sunset(true,false)
			mix.release(volume(),pressing)
			_change(CODA)
	hud.queue_redraw()

func handle(event:InputEvent)->void:
	var key:int=event.keycode if event is InputEventKey and event.pressed and not event.echo else -1
	var pad:int=event.button_index if event is InputEventJoypadButton and event.pressed else -1
	if event is InputEventMouseMotion or (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT):
		var n:int=hud.target(event.position)
		hud.hover=n
		if event is InputEventMouseButton:
			match n:
				0,1,2:strike(n)
				3:_confirm()
				4:_other()
				5,6:
					side=n-4
					_confirm()
				7:g._toggle_pause()
				8:
					if pressing.is_empty():use_backup()
					else:ready_room()
		hud.queue_redraw()
		return
	if key<0 and pad<0:return
	hud.queue_redraw()
	if key==KEY_ESCAPE or pad==JOY_BUTTON_START:
		g._toggle_pause()
		return
	var lane:=KEYBOARD.find(key) if key>=0 else PAD.find(pad)
	if lane>=0 and phase in [LIVE,CHECK]:
		strike(lane)
		return
	if key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] or pad==JOY_BUTTON_A or (phase==CHECK and pad==JOY_BUTTON_RIGHT_SHOULDER):
		_confirm()
	elif key==KEY_R or pad==JOY_BUTTON_Y:
		_other()
	elif phase==REVIEW and (key==KEY_T or pad==JOY_BUTTON_X):
		if pressing.is_empty():use_backup()
		else:ready_room()
	elif phase==RIGHTS and (key in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D] or pad in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]):side=3-side
	elif pad==JOY_BUTTON_B and phase in [PRESS,RIGHTS]:_other()

func retire()->void:
	if not active:return
	active=false
	g.sound.voices.cut()
	mix.stop()
	hud.hide()
	inserts.leave(g)
	room.hide()
	hide()
	g.camera.h_offset=prev_cam.x
	g.camera.v_offset=prev_cam.y
	g.game_interface.show()
	g.player.show()
	g.mission=10
	g.city.sync_clock()
	g.city.weather.resume(g.city,g.camera,outlook)
	g.update_camera(1.)
	g.city.update_weather(g.camera,g.wind)
	g.update_hud()
	phase=OFF
