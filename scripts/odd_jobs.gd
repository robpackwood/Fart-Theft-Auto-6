extends Node

# These jobs use the actual player and outfit, but each has
# its own small simulation, camera and controls while the street is held.
const Book:=preload("res://scripts/episodes.gd")
const Heist:=preload("res://scripts/burglary.gd")
const PanelArt:=preload("res://scripts/assignment_hud.gd")
const Lines:=preload("res://scripts/job_lines.gd")
const Watt:=preload("res://scripts/critical_ass.gd")
const Pest:=preload("res://scripts/pest_control.gd")
const Scenes:={"heist":Heist,"watt":Watt,"pest":Pest,"forecast":preload("res://scripts/forecast.gd")}
const MISSION:={"heist":17,"watt":18,"pest":19,"forecast":20}
var g:Node3D
var hero:Node3D
var deck:=PanelArt.new()
var rooms:Dictionary={}
var job:Node3D
var id:=""
var active:=false
var finished:=false
var won:=false
var clear_time:=.0
var full_run:=false
var passed:=.0
var junction:=Vector3.ZERO
var back:=Vector3.ZERO
var stance:=.0
var cam:Dictionary={}
var outfit:={}
var voice:=AudioStreamPlayer.new()
var sounds:Array[AudioStreamPlayer]=[]
var trims:=PackedFloat32Array()
var dialogue_trim:=.0
var ticker:=0
var step_count:=0
var playing_voice:=""
var voice_gain:=.0
var stopped:=false
const Jet:=preload("res://scripts/cabin_fog.gd")
var jet:Jet

func sprint(distance:float,dt:float)->void:
	if not g.spend_sprint(distance,dt):return
	if not jet:
		jet=Jet.new()
		add_child(jet)
		jet.fill(true)
	for puff in jet.puffs:puff.layers=g.camera.cull_mask
	jet.global_position=g.player.global_position+Vector3.UP*.88
	jet.burst()

func setup(game:Node3D,layer:CanvasLayer)->void:
	g=game
	name="OddJobs"
	layer.add_child(deck)
	layer.move_child(deck,0)
	deck.setup(self)
	deck.hide()
	add_child(voice)
	for i in 6:
		var track:=AudioStreamPlayer.new()
		add_child(track)
		sounds.append(track)
		trims.append(.0)

func handles(key:String)->bool:
	return Scenes.has(key)

func title()->String:
	return Book.title(id)

func address(key:String)->Vector3:
	if not handles(key):return Vector3.INF
	for door in g.stores.registry.doors:
		if door.title==Book.INFO[key].place:return door.step
	match key:
		"forecast":return Vector3(224.,.0,-601.)
		"heist":return Vector3(-34.78,.0,351.52)
		"watt":return Vector3(218.5,.0,-607.24)
		"pest":return Vector3(-126.78,.0,351.52)
	return Vector3.INF

func enter(key:String,stage:int)->void:
	if active or not handles(key):return
	id=key
	active=true
	stopped=false
	finished=false
	won=false
	playing_voice=""
	dialogue_trim=.0
	clear_time=.0
	passed=.0
	full_run=stage==0
	junction=address(key)
	back=junction
	stance=.0
	g.mission=MISSION[id]
	g.sound.voices.cut()
	g.sound.suspend()
	g.sound.rain(g.city.wet,false,true)
	g.city.listen_to_fountains(junction,true)
	g.city.freight_yard.listen_to_fan(junction,true)
	g.city.signals.listen(junction,true)
	g.radio.update(g,.0,false,true)
	g.pursuit.pause(true)
	g.game_interface.gameplay.hide()
	g.player.show()
	hero=g.player.get_meta("cartoon_hero")
	hero.guided=true
	hero._unfocus()
	hero.fabric.reset()
	g.runner.reset()
	cam={"offset":Vector2(g.camera.h_offset,g.camera.v_offset),"near":g.camera.near,
		"far":g.camera.far,"fov":g.camera.fov,"mask":g.camera.cull_mask,
		"aspect":g.camera.keep_aspect,"environment":g.camera.environment}
	g.camera.h_offset=.0
	g.camera.v_offset=.0
	g.camera.keep_aspect=Camera3D.KEEP_HEIGHT
	deck.reset()
	if not rooms.has(key):
		var room:Node3D=Scenes[key].new()
		rooms[key]=room
		add_child(room)
		room.setup(self)
	job=rooms[key]
	job.process_mode=Node.PROCESS_MODE_INHERIT
	job.show()
	job.enter(stage)
	deck.show()
	step_frame(.0)

func isolate(layer:int)->void:
	for item:GeometryInstance3D in g.player.find_children("*","GeometryInstance3D",true,false):
		outfit[item]=item.layers
		item.layers=layer
	g.camera.cull_mask=layer

func direction()->Vector2:
	var x:=int(g.pressed(KEY_D) or g.pressed(KEY_RIGHT))-int(g.pressed(KEY_A) or g.pressed(KEY_LEFT))
	var z:=int(g.pressed(KEY_S) or g.pressed(KEY_DOWN))-int(g.pressed(KEY_W) or g.pressed(KEY_UP))
	return (Vector2(x,z)+Vector2(g.axis(JOY_AXIS_LEFT_X),g.axis(JOY_AXIS_LEFT_Y))).limit_length()

func handle(event:InputEvent)->void:
	if not active or stopped:return
	var k:int=event.keycode if event is InputEventKey and event.pressed and not event.echo else -1
	var b:int=event.button_index if event is InputEventJoypadButton and event.pressed else -1
	if k<0 and b<0:return
	if finished:
		if clear_time>(2.05 if id=="heist" else .7) and (k in [KEY_ENTER,KEY_KP_ENTER,KEY_E,KEY_SPACE,KEY_ESCAPE] or b in [JOY_BUTTON_A,JOY_BUTTON_B,JOY_BUTTON_Y,JOY_BUTTON_START]):_exit()
	elif k==KEY_ESCAPE or b==JOY_BUTTON_START:g._toggle_pause()
	elif id in Book.PREP and (k==KEY_1 or b==JOY_BUTTON_X):
		deck.notice("Bean paste   /   "+g.use_packet(),Color("ffce80"))
	else:job.action(k,b)

func pause(yes:bool)->void:
	if not active:return
	stopped=yes
	deck.visible=not yes
	job.process_mode=Node.PROCESS_MODE_DISABLED if yes else Node.PROCESS_MODE_INHERIT
	for track in sounds:track.stream_paused=yes
	voice.stream_paused=yes
	job.pause(yes)

func checkpoint(stage:int)->void:
	g.campaign.checkpoint(id,stage)
	g.sound.cue(true)

func retry()->void:
	if not active or finished:return
	voice.stop()
	for track in sounds:track.stop()
	deck.reset()
	var stage:int=g.campaign.logbook.step_for(id)
	if stage==0:
		full_run=true
		passed=.0
	job.reset(stage)
	step_frame(.0)

func step_frame(delta:float)->void:
	if not active or stopped:return
	var dt:=clampf(delta,.0,.096)
	g.fart_cooldown=maxf(.0,g.fart_cooldown-dt)
	if finished:
		clear_time+=dt
		job.celebrate(dt,clear_time)
		if clear_time>=7.:
			_exit()
			return
	else:
		passed+=maxf(.0,delta)
		job.step(dt)
	if jet and (jet.accent>.0 or jet.visible):jet.drift(dt*2.6,g.camera,.0)
	if voice.playing:
		var gain:float=g.sound.voices.gain
		if gain<=.0:voice.stop()
		else:voice.volume_db=g.sound.voices.level_db(voice_gain)
	# Keep a loud jet intelligible, but leave room for Dot's asides.
	if id=="watt":
		var talking:=voice.playing
		var trim:=move_toward(dialogue_trim,-4.33 if talking else .0,dt*(45. if talking else 9.5))
		if trim!=dialogue_trim:
			dialogue_trim=trim
			for i in sounds.size():sounds[i].volume_db=trims[i]+trim
	deck.tick(dt)

func succeed(tagline:String,summary:String)->void:
	if finished or not active:return
	finished=true
	var first:bool=not g.campaign.logbook.done.has(id)
	var ms:=maxi(1,roundi(passed*1000.)) if full_run else 0
	g.campaign.finish(id,ms)
	won=first
	var paid:int=Book.INFO[id].pay if first else 85
	deck.result(tagline,summary,paid,ms)
	g.sound.token(3)

func _exit()->void:
	g._street_action(retire)
	g.campaign.resume_streets()

func retire()->void:
	if not active:return
	active=false
	if jet:jet.clear()
	job.leave()
	job.hide()
	job.process_mode=Node.PROCESS_MODE_DISABLED
	job=null
	for track in sounds:
		track.stop()
		track.stream_paused=false
	voice.stop()
	voice.stream_paused=false
	deck.hide()
	for item in outfit:
		if is_instance_valid(item):item.layers=outfit[item]
	outfit.clear()
	g.camera.h_offset=cam.offset.x
	g.camera.v_offset=cam.offset.y
	g.camera.cull_mask=cam.mask
	g.camera.near=cam.near
	g.camera.far=cam.far
	g.camera.fov=cam.fov
	g.camera.keep_aspect=cam.aspect
	g.camera.environment=cam.environment
	g.player.position=back
	g.player.rotation=Vector3(.0,stance,.0)
	g.player.show()
	g.reset_jump()
	g.fart_cooldown=.0
	g.mission=10
	hero.guided=false
	hero.transform=Transform3D.IDENTITY
	hero.heading=stance
	hero.turn=.0
	hero.speed=.0
	hero.effort=.0
	hero.clench(.0)
	hero._pose(.0)
	hero.fabric.reset()
	g.game_interface.gameplay.show()
	g._center_view()
	g.update_camera(1.)
	g.city.update_weather(g.camera,g.wind)
	g.update_hud()
	id=""
	finished=false
	stopped=false

func effect(source:AudioStream,gain:=-8.,pitch:=1.)->void:
	if not source:return
	var track:=sounds[ticker]
	trims[ticker]=gain
	ticker=(ticker+1)%sounds.size()
	track.stream=source
	track.volume_db=gain+dialogue_trim
	track.pitch_scale=pitch
	track.play()

func sound(key:String,gain:=-8.,pitch:=1.)->void:
	var file:="res://assets/odd_jobs/"+key+".ogg"
	if ResourceLoader.exists(file):effect(load(file),gain,pitch)

func line(key:String,priority:=false)->bool:
	var take:Array=Lines.TAKES[key]
	return say(key,take[0],take[1],clampf(.44+.044*take[1].length(),1.7,4.62),priority)

func say(key:String,who:String,line:String,seconds:=2.64,priority:=false)->bool:
	if not priority and (voice.playing or deck.speech_left>.17):return false
	voice.stop()
	playing_voice=key
	var file:="res://assets/odd_jobs/"+key+".ogg"
	var duration:=seconds
	if ResourceLoader.exists(file) and g.sound.voices.gain>.0:
		voice.stream=load(file)
		voice_gain=-5.6
		voice.volume_db=g.sound.voices.level_db(voice_gain)
		duration=maxf(seconds,voice.stream.get_length()+.16)
		voice.play()
	deck.speech(who,line,duration)
	return true
