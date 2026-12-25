extends SceneTree

const Driver:=preload("res://tests/test_driver.gd")
const Crate:=preload("res://scripts/record_crate.gd")
var failures:=0
const Dial:=preload("res://scripts/fm_dial.gd")
const Waves:=preload("res://scripts/record_peaks.gd")

func _initialize()->void:call_deferred("run")

func check(ok:bool,label:String)->void:
	if ok:print("OK ",label)
	else:
		failures+=1
		push_error(label)

func key(code:Key)->void:
	for on in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=code
		e.pressed=on
		root.push_input(e,true)

func pad(btn:JoyButton)->void:
	for on in [true,false]:
		var e:=InputEventJoypadButton.new()
		e.device=1
		e.button_index=btn
		e.pressed=on
		root.push_input(e,true)

func playlists(g:Node3D)->void:
	var names:={}
	var songs:={}
	var unique:=true
	var files:=FileAccess.get_file_as_string("res://assets/ART-CREDITS.txt")
	var valid:=true
	var size:=Dial.TRACKS.size()
	for i in size:
		var station:=i+1
		var name:String=Dial.FREQUENCIES[station]
		var title:String=Dial.TITLES[station]
		unique=unique and not names.has(name) and not names.has(title)
		names[name]=true
		names[title]=true
		valid=valid and g.radio.idents[station].get_length()>.15 and Dial.GENRES[station]!=""
		var list:Array=Dial.TRACKS[i]
		valid=valid and list.size()>=4
		for id:int in list:
			unique=unique and not songs.has(id)
			songs[id]=true
			var row:Array=Crate.SONGS[id]
			valid=valid and row[6]==station and Waves.LEVELS[id].length()==240
			if row[5]=="BY":valid=valid and files.contains(row[1])
	var cues_ok:=not Crate.RADIO_END.is_empty()
	for id:int in Crate.RADIO_END:
		var cue:float=Crate.RADIO_END[id]
		cues_ok=cues_ok and songs.has(id) and cue>0. and cue<Crate.seconds(id)
	check(cues_ok,"FM cues skip long silent tails and leave full library durations intact")
	check(size==20 and songs.size()==Crate.SONGS.size() and unique,"Every song has one station and each frequency is distinct")
	check(valid and Dial.NAMES.size()==size+1 and Dial.INK.size()==size+1,"Station cues, credits and waveforms align")

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	var g:=Driver.new()
	root.add_child(g)
	g.set_process(false)
	var m:Control=g.campaign.music
	var menu:Control=g.game_interface.settings_panel
	menu.settings()
	menu.buttons[-3].pressed.emit()
	check(m.visible and m.total>=37800000 and Crate.SONGS.size()>=208,"Title settings opens over ten hours of music")
	playlists(g)
	key(KEY_F)
	check(m.browsing and m.highlighted==0,"Open the station guide")
	pad(JOY_BUTTON_DPAD_LEFT)
	pad(JOY_BUTTON_A)
	check(not m.browsing and m.station==Dial.TRACKS.size() and m.cursor==0,"Controller reaches the last station directly")
	pad(JOY_BUTTON_RIGHT_SHOULDER)
	check(m.station==1,"Shoulders wrap at the end of the dial")
	key(KEY_RIGHT)
	key(KEY_DOWN)
	var pick:int=m.chosen()
	key(KEY_ENTER)
	for i in 180:
		g.radio.pool.pump()
		if m.player.playing:break
		await process_frame
	check(m.active==pick and m.player.playing,"Play on demand from the second station")
	pad(JOY_BUTTON_START)
	key(KEY_DOWN)
	check(m.browsing and m.highlighted==5,"Guide remembers the current station")
	pad(JOY_BUTTON_B)
	check(not m.browsing and m.active==pick and m.chosen()==pick and m.player.playing,"Cancel guide preserves playback and selection")
	pad(JOY_BUTTON_A)
	m.seek(.5)
	check(m.halted and m.played>0.,"Paused scrubbing")
	pad(JOY_BUTTON_A)
	pad(JOY_BUTTON_X)
	var unique:Dictionary={}
	for i in Crate.SONGS.size():
		unique[m.active]=true
		if i<Crate.SONGS.size()-1:m.next_track()
	check(unique.size()==Crate.SONGS.size(),"Shuffle visits every song once")
	pad(JOY_BUTTON_B)
	check(not m.visible and not m.player.stream and menu.visible,"Back restores settings")
	menu.close()
	g.game_interface.title_screen.play.pressed.emit()
	if g.game_interface.settings_panel.page=="players":g.game_interface.settings_panel.buttons[0].pressed.emit()
	g._process(.02)
	check(g.campaign.phone.visible,"New game opens the phone")
	pad(JOY_BUTTON_Y)
	check(m.visible and g.campaign.phone.visible,"Open library above phone")
	pad(JOY_BUTTON_RIGHT_SHOULDER)
	pad(JOY_BUTTON_A)
	m.seek(.36)
	var resume:float=m.played
	var station:int=m.station
	var cursor:int=m.cursor
	pad(JOY_BUTTON_Y)
	check(not m.visible and not g.campaign.phone.visible and g.radio.enabled and g.radio.station==station and g.radio.indices[station-1]==cursor and is_equal_approx(g.radio.needles[station-1],resume),"Tune into selected song at playhead")
	g.queue_free()
	await process_frame
	await create_timer(.45).timeout
	if failures==0:print("PASS records")
	quit(failures)
