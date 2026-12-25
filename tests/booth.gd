extends SceneTree

const Driver := preload("res://tests/test_driver.gd")
const Library := preload("res://scripts/raspberries.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, what: String) -> void:
	if ok:
		print("OK ", what)
	else:
		failures += 1
		push_error(what)

func _key(k: Key) -> InputEventKey:
	var evt := InputEventKey.new()
	evt.keycode = k
	evt.pressed = true
	return evt

func _pad(k: JoyButton) -> InputEventJoypadButton:
	var evt := InputEventJoypadButton.new()
	evt.button_index = k
	evt.pressed = true
	return evt

func check_bank(lib: Library) -> void:
	var ok := true
	var total := 0
	var sums := {}
	for key: StringName in lib.Index.CUTS:
		var clip: AudioStreamWAV = lib.clips[key]
		var cut: Vector2i = lib.Index.CUTS[key]
		var data := clip.data
		ok = ok and lib.NAMES.has(key) and lib.Index.CAPTIONS.has(key) and clip.mix_rate == 44100 and not clip.stereo
		ok = ok and clip.loop_mode == AudioStreamWAV.LOOP_DISABLED and clip.format == AudioStreamWAV.FORMAT_16_BITS
		ok = ok and cut.x == total and cut.y * 2 == data.size()
		ok = ok and data.decode_s16(0) == 0 and data.decode_s16(data.size()-2) == 0
		var peak := 0
		var power := 0.0
		for i in cut.y:
			var v := data.decode_s16(2*i)
			peak = maxi(peak, absi(v))
			power += float(v) * v
		var rms := sqrt(power/cut.y)/32768.0
		ok = ok and peak < 30700 and rms > .075 and rms < .36
		sums[hash(data)] = true
		total += cut.y
	check(ok and sums.size() == 40 and total * 2 == lib.Bank.data.size(), "Forty unique, audible, bounded PCM cuts with clean edges")
	var short_bursts:=true
	for id:StringName in lib.SPRINT:
		short_bursts=short_bursts and lib.clips[id].get_length()<.45
	check(short_bursts and lib.SPRINT.size()>=5, "Sprint takes leave room between bursts")
	var balanced := true
	for group: StringName in lib.SETS:
		var last := &""
		for run_id in 6:
			var found := {}
			for i in lib.SETS[group].size():
				var id := lib.draw(group)
				if id == last or not lib.SETS[group].has(id):
					balanced = false
				found[id] = true
				last = id
			if found.size() != lib.SETS[group].size():
				balanced = false
	check(balanced, "Each sound deck plays out without back-to-back repeats")

func run() -> void:
	if not Driver.isolated_profile():
		quit(1)
		return
	check_bank(Library.new())
	var g := Driver.new()
	root.add_child(g)
	g.set_process(false)
	var lib: Library = g.sound.raspberries
	var ui := g.game_interface
	var s := ui.settings_panel
	s.settings()
	s.buttons[-2].pressed.emit()
	var b := s.booth
	check(s.page=="booth" and b.pads[0].has_focus(), "Open from title settings and land on the first pad")
	var balance: int = g.wallet.balance
	var fuel: float = g.gas
	var ids := {}
	var closed := true
	for bank in 4:
		b.tabs[bank].pressed.emit()
		for i in 10:
			b.pads[i].pressed.emit()
			ids[b.now] = true
			var voice: AudioStreamPlayer = b.voices[(b.write_head+3)%4]
			closed = closed and voice.stream==lib.clips[b.now] and voice.bus==&"Master"
	check(closed and ids.size()==40 and b.voices.size()==4, "Every pad previews the in-game take with four reusable voices")
	check(g.wallet.balance == balance and g.gas == fuel and not g.running, "Audition leaves game state untouched")
	s.handle(_pad(JOY_BUTTON_RIGHT_SHOULDER))
	s.handle(_pad(JOY_BUTTON_X))
	check(b.bank==0 and b.recording, "Controller bank wrap and step entry")
	for k: Key in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8]:
		s.handle(_key(k))
	check(not b.recording and lib.pattern.size()==8 and lib.pattern[0]==&"apology" and lib.pattern[7]==&"zipper", "Number keys compose an eight-step pattern")
	s.handle(_pad(JOY_BUTTON_Y))
	check(b.loop and b.now==lib.pattern[0], "Playback starts on beat one")
	b._process(.51)
	check(b.play_head==1 and b.now==lib.pattern[1], "Advance the loop at 120 BPM")
	b._process(5.)
	check(b.play_head==3, "Skip missed beats on a long frame")
	b.arm()
	check(not b.loop and not b.recording and b.play.text=="Play", "Full pattern cannot arm or leave the stop label stuck")
	b.undo()
	b.tempo()
	b.hit(6)
	b.pin()
	var saved := Library.new()
	check(saved.tempo==150 and saved.pattern.size()==7 and saved.pattern[6]==&"plumbing" and saved.signature==&"plumbing", "Favorite, beat sequence and tempo survive a reload")
	s.handle(_key(KEY_P))
	s.handle(_pad(JOY_BUTTON_B))
	check(s.page=="settings" and s.buttons[-2].has_focus() and not b.loop, "Back restores focus and stops the pattern")
	s.close()
	await process_frame
	g._start_run(true)
	var sprint_ids:={}
	var until_encore:=lib.to_encore
	for i in lib.SPRINT.size():
		g.sound.sprint_puff()
		if g.sound.last_riff in lib.SPRINT and g.sound.wind_player.volume_db<-10. and absf(g.sound.wind_player.pitch_scale-1.)<=.031:
			sprint_ids[g.sound.last_riff]=true
	check(sprint_ids.size()==lib.SPRINT.size() and lib.to_encore==until_encore, "Quiet sprint rotation leaves ordinary and favorite sounds alone")
	g.toot()
	check(g.sound.last_riff==&"plumbing" and g.sound.wind_player.stream==lib.clips.plumbing, "The on-foot action plays the saved fart")
	g.fart_cooldown=0.
	g.toot(true)
	check(g.sound.last_riff in lib.LAUNCH, "Fart jumps have a rising take even with a favorite")
	var count:=g.sound.get_child_count()
	g.current_car=g.cars[0]
	g.current_car.set_meta("speed",0.)
	g.sound.let_rip(g,false)
	check(g.sound.last_riff in lib.CABIN, "Stationary car plays a seat squeak")
	g.keys=[KEY_W]
	g.sound.let_rip(g,false)
	check(g.sound.last_riff in lib.BOOST, "Throttle selects an exhaust burst")
	g.keys=[]
	g.current_car=null
	s.settings()
	s.open_booth()
	s.booth.shuffle()
	s.booth.clear()
	s.back()
	s.close()
	var cleared:=Library.new()
	check(cleared.signature==&"" and cleared.pattern.is_empty(), "Shuffle and clear also persist")
	g.gas=8.
	g.sound.let_rip(g,false)
	check(g.sound.last_riff in lib.EMPTY, "The last bean only squeaks")
	g.gas=100.
	g.sound.let_rip(g,false)
	check(g.sound.last_riff==&"apology","First street fart keeps its saved pad ID")
	for i in 800:
		g.sound.let_rip(g,false)
	check(g.sound.get_child_count()==count and lib.clips.size()==40, "Repeated sounds do not create new playback nodes")
	g.sound.song_toot()
	check(g.sound.wind_player.pitch_scale==1. and g.sound.wind_player.stream==lib.clips.low_c and lib.clips.low_c.get_length()<.55, "The horn duet keeps its musical pitch and beat length")
	check(g.sound.paid_wind()==lib.clips.tape and g.sound.paid_wind()==g.sound.paid_wind(), "The heist evidence uses the same take every time")
	g.queue_free()
	await process_frame
	await create_timer(.3).timeout
	if failures==0:
		print("PASS booth")
	quit(failures)
