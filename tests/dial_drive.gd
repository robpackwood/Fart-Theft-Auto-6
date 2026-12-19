extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
var failures:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
	if not ok:
		failures+=1
		if failures<30:push_error(label)

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	var g:=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	var ui:Control=g.game_interface
	if not ui.theme_on:ui._toggle_music()
	var radio:Node=g.radio
	var mix:Node=ui.theme_player
	var seen:={}
	var stations:={}
	var last:=-1
	mix.mix_for(g,true,1.)
	for n in 30:
		var old:int=mix.track(mix.WALK)
		g.player.position=g.cars[0].position+Vector3.LEFT*2.2
		g.interact()
		check(g.current_car!=null and radio.enabled and radio.station!=last,"Automatic station on ride "+str(n))
		if not g.current_car:break
		last=radio.station
		radio.update(g,.55,true,false)
		mix.mix_for(g,true,1.)
		if n==0:
			check(last==0,"First drive has talk radio")
			for j in 24:
				await process_frame
				check(radio.talk.playing and radio.talk.stream.get_length()>6. and not seen.has(radio.call_index),"Unique voiced segment "+str(j))
				seen[radio.call_index]=true
				g.paused=true
				radio.mix_songs(g,true,.1)
				check(radio.talk.stream_paused,"Pause call")
				g.paused=false
				radio.mix_songs(g,true,.1)
				check(not radio.talk.stream_paused,"Resume call")
				mix.skip(g)
				radio.update(g,.6,true,false)
			g.current_car.set_meta("speed",10.)
			g.interact()
			check(g.current_car!=null and old==mix.track(mix.WALK),"Failed exit preserves music")
			g.current_car.set_meta("speed",0.)
		elif last>0:
			stations[last]=true
			for wait in 150:
				mix.mix_for(g,true,.1)
				if radio.discs[last-1].playing:break
				await process_frame
			check(radio.discs[last-1].playing,"Audible FM "+str(last))
		g.interact()
		check(not g.current_car and not radio.talk.playing and old!=mix.track(mix.WALK),"New walking cue "+str(n))
		var next:int=mix.track(mix.WALK)
		radio.update(g,.05,false,false)
		check(next==mix.track(mix.WALK),"One change per exit")
		mix.mix_for(g,true,1.)
	check(stations.size()==20 and seen.size()==24,"Every music station and episode")
	for i in radio.TRACKS.size():
		radio.rotations[i].clear()
		var tracks:={}
		for k in radio.TRACKS[i].size():
			var queued:int=radio.following(i)
			radio._advance(i)
			check(queued==radio.queued(i) and not tracks.has(queued),"Shuffle matches warmed song")
			tracks[queued]=true
	g.current_car=g.cars[0]
	radio.update(g,.1,true,false)
	radio.toggle(g)
	radio.update(g,.1,true,false)
	check(not radio.enabled,"Manual off lasts through drive")
	var prior:int=mix.track(mix.WALK)
	g.current_car=null
	radio.update(g,.1,false,false)
	check(prior!=mix.track(mix.WALK),"Forced exit changes music")
	print(stations.size()," FM stations, ",seen.size()," shows, ",failures," failures")
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.3).timeout
	if not failures:print("PASS dial_drive")
	quit(mini(failures,1))
