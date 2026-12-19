extends SceneTree

const Driver := preload("res://tests/test_driver.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("test")

func check(ok: bool, description: String) -> void:
	if ok:
		print("OK ", description)
	else:
		push_error("FAIL " + description)
		failures += 1

func test() -> void:
	if not Driver.isolated_profile():
		quit(2)
		return
	var game := Driver.new()
	root.add_child(game)
	game.set_process(false)
	var ui := game.game_interface
	var mix := ui.theme_player
	var shoes := game.footstep_audio
	var cues := {}
	for deck: AudioStreamPlayer in mix.decks:
		var song:=deck.stream as AudioStreamMP3
		if song and not song.loop and song.get_length()>120. and song.data.size()>1000000:
			cues[song.resource_path]=true
	check(cues.size()==6,"Six distinct full-length opening songs")
	var cuts:Dictionary={}
	for list:Array in mix.LISTS:
		for track_id:int in list:
			var song:AudioStream=mix.Crate.recording(track_id)
			if song and song.get_length()>120.:cuts[track_id]=true
	check(cuts.size()>=21,"At least twenty-one full-length recordings in the score")
	var unique:Dictionary={}
	var playable:=true
	var minutes:=.0
	var collection:Dictionary={}
	for list:Array in game.radio.TRACKS:
		for song:int in list:collection[song]=true
	for i in mix.Crate.SONGS.size():
		var item:AudioStream=mix.Crate.recording(i)
		if item:
			var path:String=mix.Crate.file(i)
			unique[path]=true
			if absf(item.get_length()-mix.Crate.seconds(i))>.12:
				playable=false
				print("Length mismatch ",path," ",item.get_length()," ",mix.Crate.seconds(i))
			if i==mix.Crate.CLIMAX:continue
		playable=playable and collection.has(i) and item!=null and item.get_length()>30. and mix.Crate.label(i).contains("   /   ")
		minutes+=item.get_length()/60.
	check(playable and collection.size()==unique.size() and unique.size()==mix.Crate.SONGS.size(),"The full music library plays on FM")
	check(minutes>=630.,"Over ten and a half hours even excluding the faster race arrangement")
	print("Full music library   %.1f minutes"%minutes)
	var pa_asset:=true
	for side in ["f_","m_"]:
		for word in ["1","2","3","go","go_go_go","ready","new_highscore","you_win","congratulations"]:
			var stream:AudioStream=load("res://assets/speech/announcer/"+side+word+".ogg")
			pa_asset=pa_asset and stream!=null and stream.get_length()>.49
	check(pa_asset,"Spoken event cues imported")
	check(mix.current == mix.TITLE and mix.decks[mix.TITLE].playing,"Title track plays")
	game._start_run(true)
	mix.mix_for(game,true,0.18)
	check(mix.gains[mix.TITLE] > 0 and mix.gains[mix.WALK] > 0, "Menu music overlaps the street cue during the fade")
	mix.mix_for(game,true,1.0)
	check(mix.decks[mix.WALK].playing and mix.decks[mix.TITLE].stream_paused, "Street cue takes over, holding the old playhead")
	game.current_car = game.cars[0]
	mix.mix_for(game,true,1.0)
	check(mix.current == mix.DRIVE and mix.decks[mix.DRIVE].playing, "Car starts the driving arrangement")
	game.city.change_time()
	mix.mix_for(game,true,1.)
	check(mix.current==mix.NIGHT and mix.decks[mix.NIGHT].playing,"Night drive brings in the synthwave collection")
	game.city.change_time()
	mix.mix_for(game,true,1.)
	game._toggle_pause()
	ui.theme_button.pressed.emit()
	var panel:Control=ui.settings_panel
	panel._process(.05)
	check(panel.visible and panel.page=="music" and panel.artist.text=="Zane Little Music","Music menu shows the actual artist")
	var song_a:=mix.track(mix.current)
	panel.buttons[2].pressed.emit()
	check(song_a!=mix.track(mix.current),"Skip a song without leaving the driving playlist")
	panel.buttons[1].pressed.emit()
	var audio:=ConfigFile.new()
	check(audio.load(ui.AUDIO_SETTINGS)==OK and audio.get_value("music","volume")==1.25,"Separate volume preference saves with mute")
	var pa:Node=game.sound.voices
	check(pa.gain==1.,"Voices have an independent level")
	panel.buttons[4].pressed.emit()
	panel.buttons[4].pressed.emit()
	pa.announce("ready")
	check(pa.gain==0. and not pa.announcer.playing and mix.volume==1.25,"Voice mute does not mute music")
	for i in 4:panel.buttons[4].pressed.emit()
	check(audio.load(ui.AUDIO_SETTINGS)==OK and audio.get_value("speech","volume")==1.,"Voice preference saved")
	pa.announce("3")
	pa.update(game,.08)
	check(pa.announcer.stream_paused,"Paused race keeps the next syllable")
	pa.cut()
	pa.presence=.0
	panel.back()
	game._toggle_pause()
	game.heat = 2.0
	mix.mix_for(game,true,1.0)
	check(mix.current == mix.RACE and mix.decks[mix.RACE].playing, "Pursuit starts the fast cue")
	game.radio.toggle(game)
	mix.mix_for(game,true,1.0)
	check(mix.current == mix.AIR and mix.decks[mix.AIR].playing, "Radio takes priority while tuned in")
	game.radio.debut_note = 0
	mix.mix_for(game,true,1.0)
	check(mix.gains[mix.AIR] < 0.20, "Radio ducks below the player's single")
	ui._toggle_music()
	mix.mix_for(game,ui.theme_on,1.0)
	check(mix.gains.count(0.0) == mix.decks.size(), "Music switch mutes every arrangement")
	ui._toggle_music()
	game.wedding.active = true
	game.mission = 4
	mix.mix_for(game,true,1.0)
	check(mix.gains.count(0.0) == mix.decks.size(), "Duet has a clear audio channel")
	var ids := {}
	for clip: AudioStreamWAV in shoes.sounds:
		if clip.mix_rate == 32000 and clip.data.size() == 25600:
			ids[hash(clip.data)] = true
	check(ids.size() == 40, "Forty different shoe contacts in the PCM bank")
	shoes.contact(0,0,false)
	check(shoes.cursor == 0, "Standing still is silent")
	var correct := true
	for surface in 5:
		var previous: AudioStreamWAV
		for i in 8:
			var speaker: AudioStreamPlayer = shoes.voices[shoes.cursor]
			shoes.contact(surface,4.5,i%2==0)
			var take: int = shoes.sounds.find(speaker.stream) - surface*8
			correct = correct and take >= 0 and take < 6 and speaker.stream != previous
			previous = speaker.stream
		var shoe: AudioStreamPlayer = shoes.voices[shoes.cursor]
		shoes.contact(surface,0,true,8.0)
		correct = correct and shoes.sounds.find(shoe.stream) - surface*8 == 6 and shoe.volume_db > -17
	check(correct, "Every surface varies its strides and plays a distinct landing while stationary")
	game.wedding.active = false
	game.mission = 10
	game.heat = 0.0
	game.radio.enabled = false
	game.radio.debut_note = -1
	await verify_score(game)
	verify_engines(game)
	verify_street(game)
	game.sound.suspend()
	# This test fires all the shoe variants in a single frame. Give the
	# audio thread time to release its last voices before the tree exits.
	for voice: AudioStreamPlayer in shoes.voices:
		voice.stop()
	for deck: AudioStreamPlayer in mix.decks:
		deck.stop()
	game.queue_free()
	await process_frame
	await process_frame
	await create_timer(0.45).timeout
	if failures == 0:
		print("PASS audio")
	quit(failures)

const DriverAudio := preload("res://scripts/game_audio.gd")
const Step := 1.0/30.0

func verify_engines(game: Node3D) -> void:
	var fx: DriverAudio = game.sound
	var street := fx.street
	var motor := fx.motor
	var clips := {}
	var valid := true
	for key: StringName in street.CUTS:
		var clip: AudioStreamWAV = street.clips[key]
		var count: int = street.CUTS[key].y
		valid = valid and clip.data.size()==absi(count)*2 and not clip.stereo and clip.mix_rate==44100
		valid = valid and (clip.loop_mode==AudioStreamWAV.LOOP_FORWARD and clip.loop_end==count if count>0 else clip.loop_mode==AudioStreamWAV.LOOP_DISABLED)
		clips[hash(clip.data)] = true
	check(valid and clips.size()==36,"Distinct full-resolution street sounds and exact loop boundaries")
	var actions:Dictionary={}
	for effect:StringName in [&"swish",&"slap",&"bell"]:
		var cue:AudioStreamWAV=street.clips[effect]
		if cue and cue.format==AudioStreamWAV.FORMAT_16_BITS and cue.mix_rate==22050 and not cue.stereo and cue.loop_mode==AudioStreamWAV.LOOP_DISABLED and cue.data.size()==(22050 if effect==&"bell" else 11024):
			actions[hash(cue.data)]=true
	check(actions.size()==3,"Three distinct non-looping boxing cues join the 36 street recordings")
	var gags:Dictionary={}
	for effect:StringName in [&"plunge",&"splurt",&"splat",&"stereo-toot"]:
		var gag:AudioStreamWAV=street.clips[effect]
		if gag and gag.data.size()>0 and gag.loop_mode==AudioStreamWAV.LOOP_DISABLED:
			gags[hash(gag.data)]=true
	check(street.clips.size()==43 and gags.size()==4,"Four distinct prank sounds share the street mixer")
	var sedan: Node3D = game.cars[0]
	var drive: RefCounted = game.vehicle_effects.control(sedan)
	game.current_car = sedan
	sedan.set_meta("speed",0.0)
	fx.mix_for(game,0.8)
	check(motor.loops.idle.stream==street.clips.sedan_idle and motor.loops.idle.playing and not motor.loops.road.playing,"Idling sedan has no wheel noise")
	drive.throttle = 1.0
	sedan.set_meta("speed",8.6)
	fx.mix_for(game,0.8)
	var high := motor.rpm
	sedan.set_meta("speed",9.0)
	fx.mix_for(game,0.16)
	check(motor.gear==2 and motor.rpm<high-800 and motor.loops.intake.playing,"Upshift drops RPM and blends the loaded intake")
	sedan.set_meta("speed",8.6)
	fx.mix_for(game,0.3)
	check(motor.gear==2 and motor.loops.road.playing,"Gear holds on the falling side of the shift threshold")
	drive.throttle = 0.0
	drive.handbrake = true
	drive.tire_slip = 0.94
	fx.mix_for(game,0.5)
	check(motor.loops.scrub.playing and motor.load_factor<0.05,"Handbrake and slip move the mix from throttle to rubber")
	drive.handbrake = false
	drive.tire_slip = 0.0
	drive.loose_surface = 1.0
	drive.brake = 1.0
	sedan.set_meta("speed",-8.0)
	fx.mix_for(game,0.5)
	check(motor.gear==-1 and motor.loops.reverse.playing and motor.loops.gravel.playing and not motor.loops.road.playing,"Reverse whine and sand replace the road bed")
	var old := street.cursor
	game.windows_open = true
	fx.mix_for(game,Step)
	check(street.local[old].stream==street.clips.glass,"Moving the window has an independent motor")
	game.windows_open = false
	sedan.rotation.y = -PI*0.5
	sedan.position = Vector3(118,0,0)
	sedan.set_meta("speed",9.0)
	fx.mix_for(game,0.5)
	old = street.cursor
	sedan.position.x = 121
	fx.mix_for(game,Step)
	sedan.position.x += 2.8
	fx.mix_for(game,0.32)
	check(street.local[old].stream==street.clips.joint and street.local[(old+1)%street.local.size()].stream==street.clips.joint,"Each axle crosses the bridge seam separately")
	fx.suspend()
	var quiet := true
	for speaker in street.get_children():
		quiet = quiet and not speaker.playing
	check(quiet,"Suspension stops landscape, traffic, engine, tires and action voices")
	old = street.cursor
	fx.mix_for(game,Step)
	check(street.cursor==old and motor.loops.block.playing,"Resume restores revs without replaying the starter")
	for car: Node3D in game.cars:
		if car.has_meta("wagon"):
			game.current_car = car
			break
	fx.mix_for(game,0.6)
	old = street.cursor
	fx.horn(game.current_car)
	fx.cue(true)
	check(motor.loops.idle.stream==street.clips.wagon_idle and street.local[old].stream==street.clips.honk and fx.effects.playing,"Wagon has a distinct engine and horn independent of checkpoint chimes")
	game.current_car = null
	fx.mix_for(game,Step)
	check(not motor.loops.idle.playing and not motor.loops.reverse.playing,"Exiting releases all motor loops")

func verify_street(game: Node3D) -> void:
	var fx: DriverAudio = game.sound
	var street := fx.street
	game.city.night = false
	game.player.position = Vector3(138,0,0)
	fx.mix_for(game,2.0)
	check(street.beds.river.playing,"River audible from bridge")
	game.player.position = Vector3(184,0,46)
	fx.mix_for(game,2.0)
	check(street.beds.branches.playing and not street.beds.river.playing,"Riverside park fades from running water to leaves")
	game.city.night = true
	fx.mix_for(game,2.0)
	check(street.beds.night.playing,"Night insects join the park")
	var beach: Vector2 = game.city.island.shore(0.0,8.0)
	game.player.position = Vector3(beach.x,0,beach.y)
	fx.mix_for(game,2.0)
	check(street.beds.surf.playing and not street.beds.night.playing,"Shore replaces inland ambience with breakers")
	fx.suspend()
	for other: Node3D in game.traffic:
		other.hide()
	var car: Node3D = game.traffic[0]
	game.police.hide()
	car.show()
	game.player.position = Vector3.ZERO
	car.rotation = Vector3.ZERO
	car.position = Vector3(0,0,5)
	car.set_meta("road_speed",0.0)
	for i in 41:
		fx.mix_for(game,Step)
	var source := street.traffic[0]
	var at := street.spatial[street.world_cursor-1]
	check(source.car==car and at.stream==street.clips.horn and at.global_position.z==5,"A stopped driver sounds a horn at the blocked lane")
	car.set_meta("road_speed",5.0)
	car.position.z = 4
	fx.mix_for(game,0.2)
	var pitch := source.speaker.pitch_scale
	car.position.z = 5
	fx.mix_for(game,0.2)
	check(source.speaker.pitch_scale<pitch and source.speaker.global_position.z==5,"A passing engine follows its chassis and drops in pitch as it recedes")
	car.position.z = 85
	fx.mix_for(game,0.25)
	check(source.car==null and not source.speaker.playing,"Distant traffic releases its mixer slot")

func cue(g:Node3D,id:int)->void:
	var pool:RefCounted=g.radio.pool
	for i in 65:
		pool.pump()
		if pool.fetch(id):return
		await process_frame

func verify_score(g:Node3D)->void:
	var m:Node=g.game_interface.theme_player
	var c:Node=g.campaign
	c.live=true
	c.copies.active=true
	m.mix_for(g,true,.99)
	check(m.feature=="copies" and m.track(m.current)==m.Crate.MOIL,"Carbon Copies has its own detective cue")
	c.copies.active=false
	c.race.active=true
	c.race.phase=c.race.GO
	c.race.id="final"
	c.race.line.set_event("final")
	c.race.player=c.race.Entry.new()
	await cue(g,m.Crate.RACEWAY)
	m.mix_for(g,true,1.)
	check(m.track(m.current)==m.Crate.RACEWAY and m.decks[m.current].playing,"Race starts the 160 BPM arrangement")
	var previous:int=m.current
	await cue(g,m.Crate.CLIMAX)
	c.race.player.progress=.70*c.race.line.length
	m.mix_for(g,true,.058)
	check(m.current!=previous and m.gains[previous]>.0 and m.gains[m.current]>.0 and m.track(m.current)==m.Crate.CLIMAX,"Final stretch mixes into the faster arrangement")
	m.mix_for(g,true,.7)
	check(m.decks[previous].stream_paused and m.decks[m.current].playing,"First arrangement suspends after the transition")
	g.radio.enabled=true
	g.radio.station=1
	await cue(g,g.radio.queued(0))
	m.mix_for(g,true,1.)
	check(m.current==-1 and g.radio.discs[0].playing,"Manual tuning overrides the race cue")
	g.radio.enabled=false
	c.race.active=false
	c.race.phase=c.race.OFF
	c.race.player=null
	c.live=false
	m.mix_for(g,false,1.)
