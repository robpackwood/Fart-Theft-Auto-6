extends SceneTree

const Driver:=preload("res://tests/test_driver.gd")
const Take:=preload("res://scripts/voice_performance.gd")
const Street:=preload("res://scripts/street_banter.gd")
const Chat:=preload("res://scripts/sidewalk_chat.gd")
const Patrol:=preload("res://scripts/foot_patrol.gd")
const Chase:=preload("res://scripts/pursuit.gd")
const Bouts:=preload("res://scripts/wind_boxing.gd")
const Keys:=preload("res://scripts/street_keys.gd")
const Counter:=preload("res://scripts/counter_service.gd")
const Ring:=preload("res://scripts/fart_club.gd")
const Dash:=preload("res://scripts/gas_dash.gd")
var g:Driver
var failures:=0

func _initialize()->void:call_deferred("run")

func check(ok:bool,label:String)->void:
	if ok:print("OK ",label)
	else:
		failures+=1
		push_error(label)

func _collect(group:Variant,lines:Dictionary)->void:
	if group is String:
		if group!="":lines[group.md5_text().left(12)]=true
	elif group is Dictionary:
		for row in group.values():_collect(row,lines)
	else:
		for row in group:_collect(row,lines)

func _bank(id:String,expected:Dictionary)->void:
	var sheet:Resource=load(Take.ROOT+id+".tres")
	if not sheet:
		check(false,"Missing voice cues for "+id)
		return
	var cues:Dictionary=sheet.get_meta("cues")
	var covered:=cues.has_all(expected.keys()) and not cues.is_empty()
	for key:String in cues:
		var path:=Take.ROOT+id+"_"+key+".ogg" if id!="man" else "res://assets/speech/cast/"+key+".wav"
		if not ResourceLoader.exists(path) or cues[key].length()<8:
			covered=false
			break
	check(covered,"All takes and cues for "+id+" ("+str(cues.size())+")")

func banks()->void:
	var town:Dictionary={}
	_collect([Street.BITS,Street.SOUNDS,Street.CABIN,Street.WINDOWS,Bouts.QUIPS,Bouts.GIVE_IN,Keys.SHOUTS,Chase.LINES,Counter.ORDER_LINES,Counter.PASTE_LINE,Counter.SHOP_LINES,Chat.PAIRS,Chat.SPECIAL],town)
	var radio:Dictionary={}
	var foot:Dictionary={}
	var desk:Dictionary={}
	_collect(Chase.COUGHS,radio)
	_collect(Patrol.REPLIES,foot)
	_collect(Chase.REPORTS,desk)
	for id in ["m0","m1","m2","f0","f1","f2"]:
		_bank(id,town)
		_bank("radio_"+id,radio)
		_bank("officer_"+id,foot)
	_bank("hq",desk)
	for i in Ring.INTRO.size():
		var ring:Dictionary={}
		_collect([Ring.INTRO[i],Ring.OUT[i]],ring)
		_bank("ring"+str(i),ring)
	for i in 2:
		var booth:Dictionary={}
		for pair in Dash.INTRO+Dash.PERFECT+Dash.MISSED:_collect(pair[i],booth)
		_bank("dash"+str(i),booth)
	var lead:Resource=load(Take.ROOT+"lead.tres")
	if lead:
		var lines:Dictionary=lead.get_meta("cues")
		_bank("man",lines)
		_bank("lead",lines)
		check(lines.size()>=13,"A matched pair of voices for every first-person line")
	else:check(false,"Missing lead voice")

func reactions()->void:
	var v:=g.sound.voices
	var channel:=v.locals
	var p:Node3D=g.people[0]
	var face:MeshInstance3D=p.get_meta("portrait")
	var words:String=Street.BITS.coach[0][0]
	var hud=g.game_interface
	var seconds:float=hud.overheard("COACH",words,p)
	check(seconds>1. and channel.actor==p and face.listener.performing,"Resident starts the spoken take")
	await physics_frame
	await create_timer(.18).timeout
	v.update(g,.18)
	check(channel.playing and channel.get_playback_position()>.0,"The spatial voice actually advances in the mixer")
	check(channel.role.begins_with("f")==str(face.mesh.get_meta("skin")).ends_with("_female"),"Voice follows the actual portrait")
	var peak:=0.
	for i in 60:peak=maxf(peak,channel.performance.sample(i/40.).x)
	check(peak>.2 and channel.performance.sample(seconds+.1)==Vector4.ZERO,"Articulation moves and releases after the recorded line")
	check(v.nearby(g,"OTHER",Street.BITS.aunt[1][0],g.people[1])==0. and channel.actor==p,"One bystander speaks at a time")
	g.paused=true
	v.update(g,.1)
	check(channel.stream_paused,"Pausing holds the local channel")
	hud._tick_speech()
	check(hud.local_held and not hud.local_timer.is_running(),"Pausing a voice holds the speech card")
	g.paused=false
	v.update(g,.1)
	check(not channel.stream_paused and v.duck()<1.,"Resume while the music makes room")
	hud._tick_speech()
	check(not hud.local_held and hud.local_timer.is_running(),"Resume an explicitly held speech card")
	var animation:Tween=hud.local_timer
	animation.custom_step(8.)
	hud._tick_speech()
	check(not hud.local_call.visible and not hud.local_timer,"A completed speech card cannot restart on a later frame")
	g.clear_reaction(p)
	v.update(g,.5)
	check(channel.actor==null and channel.duration==0. and not face.listener.performing,"Recycling a pedestrian also releases the take")
	v.update(g,.5)
	check(v.nearby(g,"COACH",words,p)==.0,"Repeated calls cannot spam the same recording")
	v.update(g,19.)
	check(v.nearby(g,"COACH",words,p)>0.,"A line becomes available again")
	v.adjust(.0)
	check(channel.duration==.0 and not face.listener.performing and v.nearby(g,"COACH",words,p)==.0,"Voice volume zero silences speech and deactivates its facial track")
	v.adjust(1.)
	var short:=v.nearby(g,"COACH","Bless you!",p)
	await create_timer(short+.35).timeout
	check(short>0. and not face.listener.performing and channel.duration==0. and not channel.stream,"The mixer returns a completed take and its face to rest")

func exchanges()->void:
	var v:=g.sound.voices
	v.cut()
	v.presence=.0
	g.player.position=Vector3.ZERO
	g.people[0].position=Vector3(-1.,0.,0.)
	g.people[1].position=Vector3(1.,0.,0.)
	g.message_time=.0
	g.game_time=22.
	v.sidewalk.next=.0
	v.update(g,.03)
	var pair:=v.sidewalk
	check(pair.turn==1 and pair.first==v.locals.actor,"A nearby pair starts a sidewalk exchange")
	if pair.turn!=1:return
	var first:MeshInstance3D=pair.first.get_meta("portrait")
	var first_voice:String=v.locals.role
	check(first.listener.partner==pair.second.get_meta("portrait"),"Speakers face their conversation partner")
	v.locals.release()
	g.game_time=pair.due+.1
	v.update(g,.5)
	check(pair.turn==2 and v.locals.role!=first_voice and v.locals.actor==pair.second and g.game_interface.local_call.get_child(4).text==pair.answer,"A second voice and matching caption deliver the punch line")
	var action:=v.nearby(g,"COACH",Street.BITS.coach[0][1],g.people[0])
	check(action>0. and pair.turn==0 and first.listener.partner==null and pair.next>g.game_time+80.,"Direct interaction takes priority and chatter has a long cooldown")
	v.cut()

func attention()->void:
	var hero=g.player.get_meta("cartoon_hero")
	var p:Node3D=g.people[0]
	var face:MeshInstance3D=p.get_meta("portrait")
	var before:=p.position
	var visible:=p.visible
	p.show()
	var heading:Transform3D=g.player.global_transform
	var camera:Transform3D=g.camera.global_transform
	p.global_position=hero.to_global(Vector3(-2.,.0,-2.5))
	var voice=g.sound.voices.locals
	g.sound.voices.cut()
	var duration:float=g.sound.voices.nearby(g,"COACH",Street.BITS.coach[0][0],p)
	check(duration>.0 and voice.speaker_face()==face,"Visible local performance supplies an eye target")
	for frame in 40:
		hero.listen_to(voice.speaker_face(),1./60.)
		hero._pose(.0)
	check(hero.listening>.91 and hero.face.partner_eye.is_finite() and hero.head.rotation.y+hero.body.rotation.y>.31,"Head follows a speaker on the left")
	p.global_position=hero.to_global(Vector3(1.8,.0,-2.22))
	for frame in 40:
		hero.listen_to(voice.speaker_face(),1./60.)
		hero._pose(.0)
	check(hero.head.rotation.y+hero.body.rotation.y<-.31 and g.player.global_transform==heading and g.camera.global_transform==camera,"A right side reply leaves facing and camera unchanged")
	var greeting:float=hero.greeting
	var passing:bool=hero.passing_by
	var max_drift:=.0
	for frame in 180:
		hero.passing_by=frame>=90
		hero.greeting=maxf(.0,(frame%90-30)/36.)
		hero.listen_to(voice.speaker_face(),1./60.)
		hero._pose(.0)
		for joint:Node3D in [hero.arms[1],hero.elbows[1],hero.wrists[1]]:
			max_drift=maxf(max_drift,absf(joint.basis.determinant()-1.))
	check(hero.lead_id>0 and max_drift<.0000021,"Greeting and passing preserve joint scale through repeated dialogue poses")
	hero.greeting=greeting
	hero.passing_by=passing
	p.global_position=hero.to_global(Vector3(.0,.0,1.45))
	hero.listen_to(face,1./60.)
	check(not hero.face.partner_eye.is_finite(),"Ignore a speaker behind the player")
	p.hide()
	check(voice.speaker_face()==null,"A hidden speaker loses eye contact")
	p.visible=visible
	p.position=before
	g.sound.voices.cut()
	for i in 100:hero.listen_to(voice.speaker_face(),1./60.)
	hero._pose(.0)
	check(hero.listening==.0 and hero.focus_turn==Vector2.ZERO,"Release the head turn when a voice ends")

func actors()->void:
	var v:=g.sound.voices
	var channel:=v.locals
	var message:="Want a sample?"
	g.campaign.logbook.avatar=2
	g.campaign.chat([["YOU",message]])
	g.wedding._advance_calls(.0)
	check(v.dialogue.stream.resource_path.begins_with(Take.ROOT+"lead_") and not v.lead.frames.is_empty(),"The selected female lead speaks her own line")
	check(v.nearby(g,"DISPATCH",Chase.REPORTS[0])==.0,"Calls have priority over scanner chatter")
	v.say(message,false,1)
	check(v.dialogue.stream.resource_path==v.source(message) and not v.lead.frames.is_empty(),"The male lead uses the original performance with matching timing")
	v.cut()
	g.wedding.call_left=.0
	g.wedding.ui.clear_call()
	check(v.hero_pose()==Vector4.ZERO,"No stale animation after a cut")
	g.current_car=g.cars[0]
	g.passenger=true
	g.game_interface.overheard("PASSENGER",Street.CABIN[1][0],g.current_car)
	check(channel.face==g.current_car.get_node("Cockpit").rider and channel.duration>0.,"Passenger voice follows the seated actor")
	g.current_car=null
	v.update(g,.016)
	check(channel.duration==0.,"Dismounting ends cabin chatter")
	v.cut()
	g.pursuit.active=true
	g.game_interface.overheard("CALLER   /   BAD AIR",Chase.LINES[0],g.people[1])
	g.game_interface.overheard("DISPATCH",Chase.REPORTS[0])
	check(g.game_interface.local_call.get_child(4).text==Chase.LINES[0] and g.game_interface.dispatch_line==Chase.REPORTS[0],"A same-frame dispatch cannot cover its witness")
	channel.release()
	v.update(g,.5)
	g.game_interface._tick_speech()
	check(channel.role=="hq" and g.game_interface.local_call.get_child(4).text==Chase.REPORTS[0],"The radio answers after the caller finishes")
	g.pursuit.active=false
	v.cut()
	g.game_interface.overheard("UNIT 01  /  CROP DUSTED",Chase.COUGHS[0])
	var officer:Node3D=g.pursuit.team[0].officer
	var street_role:=channel.casting("OFFICER",officer,"aaaaaa")
	check(channel.role==street_role.replace("officer_","radio_") and channel.delay>.35,"The same officer answers on filtered radio after coughing")
	check(channel.face==g.pursuit.team[0].cockpit.rider and channel.remote and channel.speaker_face()==null,"Seated officer speaks on the radio without drawing the player’s gaze")
	var seated:=channel.face as MeshInstance3D
	channel._pose(Vector4(.45,.1,.2,.05),true)
	officer.show()
	channel.update(g,.012,false)
	check(channel.face==officer.get_meta("portrait") and seated.material_override.get_shader_parameter("speech")==Vector4.ZERO,"Speech follows a dismount and releases the old seat")
	officer.hide()
	v.announce("go")
	check(channel.duration==.0 and v.announcer.playing,"Mission cues interrupt an incidental line")
	v.cut()

func service()->void:
	g.campaign.live=true
	g.campaign.logbook.start()
	g.campaign.logbook.active=""
	g.wallet.award("Practice tips",35)
	g.gas=10.
	var s:=g.stores
	var v:=g.sound.voices
	for door:Dictionary in g.city.shops_open:
		if door.kind!="bell" or not g.city.clear_at(door.step,.4):continue
		g.player.position=door.step
		s.outside(1.)
		s.outside(1.)
		g.interact()
		s.passage.finish()
		s.menu()
		s.buy()
		v.update(g,.016)
		check(s.feedback.text==Counter.ORDER_LINES.bell[0] and v.locals.duration>0. and v.locals.actor==s.clerk and not v.locals.stream_paused,"Counter purchase plays the matching clerk voice while street audio is paused")
		s.leave()
		v.update(g,.016)
		check(v.locals.duration==0.,"Counter voices stay in their own room")
		return
	check(false,"Expected an accessible Taco Hut")

func sports()->void:
	var v:=g.sound.voices
	g.club.start(g)
	check(g.club.active and v.locals.role=="ring0" and v.locals.actor==g.club.challenger,"Fight card introduces the actual speaker")
	if g.club.active:
		g.club._fight()
		check(v.announcer.playing and v.locals.duration==.0,"A bell or player skip cleanly ends a taunt")
		g.club.leave()
	g.dash.begin()
	check(v.locals.role=="dash0" and g.dash.voice_end>1.,"Gas Dash starts with spoken commentary")
	v.locals.release()
	v.update(g,.5)
	g.dash.step(3.9)
	check(v.locals.role=="dash1","Flo answers Len after the first take")
	v.locals.release()
	v.update(g,.5)
	g.dash.scene_time=6.
	g.dash.index=3
	g.dash.hits=3
	g.dash.distance=90.
	g.dash._comment()
	check(g.dash.last_line==-2 and v.locals.duration==.0,"No setup when the runner will reach the tape before the punch line")
	g.dash.last_line=-1
	g.dash.distance=20.
	g.dash._comment()
	check(v.locals.role=="dash0","Mid-race commentary fits when there is enough track left")
	g.dash.leave()

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	banks()
	if failures:
		quit(1)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g.game_interface.set_process(false)
	g._start_run(true)
	await reactions()
	exchanges()
	attention()
	actors()
	sports()
	service()
	g.queue_free()
	await process_frame
	await create_timer(.35).timeout
	if not failures:print("PASS locals")
	quit(failures)
