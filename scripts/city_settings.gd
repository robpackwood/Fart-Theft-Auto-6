extends ColorRect

const Press = preload("res://scripts/press.gd")
const SAVES := ["dead-air.cfg","dead-air.cfg.previous","dead-air.cfg.writing","battle-of-the-buns.cfg", "till-death-do-us-fart.cfg", "gas-city.cfg", "side-progress.cfg", "gas-dash.cfg","garage.cfg","gas-tax.cfg","lunch-rush.cfg","island-drive.cfg"]
const T:=preload("res://scripts/air_type.gd")
const Index:=preload("res://scripts/settings_dial.gd")
const Guide:=preload("res://scripts/control_book.gd")
const PLAYER_PORTRAITS := ["res://assets/portraits/choice_1.png","res://assets/portraits/choice_2.png"]
var guide:Guide
var shortcuts := {"controls": "F1"}
var dial_page:Index
var ui:Control
var game:Node3D
var panel:Panel
var page:=""
var last:Control
var direct:=false
var buttons:Array[Button]=[]
var message_label:Label
var now_playing:Label
var artist:Label
var progress:ColorRect
var elapsed:Label
var dial:Label
var booth:Control
var history:Control

func build(owner_ui:Control) -> void:
	ui=owner_ui
	game=ui.story_owner
	name="Settings"
	color=Color("030a19c8")
	ui.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()

func _page(title:String,id:String,w:=520.0,h:=524.0) -> void:
	if not visible:
		last=get_viewport().gui_get_focus_owner()
	if is_instance_valid(booth):
		booth.finish()
		booth=null
	if panel:
		panel.hide()
		panel.queue_free()
	page=id
	guide=null
	dial_page=null
	buttons.clear()
	show()
	move_to_front()
	panel=ui.frame(self,Rect2((1280-w)/2,(720-h)/2,w,h),Color("0a1529"),Color("314961"),12,2)
	Press.strip(panel,Rect2(33,18,48,4),Press.MINT,1)
	T.label(panel,title,Rect2(38,21,w-56,55),45,T.PAPER,T.HEAD)
	if id in ["settings","controls","new"]:
		T.label(panel,"GAS CITY     /     AFTERDARK",Rect2(w-357,27,312,38),16,T.MINT,T.BOLD,HORIZONTAL_ALIGNMENT_RIGHT)

func _option(label:String,detail:String,y:int,call:Callable,tint:=Press.PAPER)->Button:
	var b:Button=ui._menu_button(panel,label,detail,Vector2((panel.size.x-379)*.5,y),tint)
	var focus:Array[Button]=[b]
	ui._enable_menu_focus(focus)
	b.pressed.connect(call)
	buttons.append(b)
	for i in buttons.size():
		var p:=buttons[i].get_path_to(buttons[i-1])
		var n:=buttons[i].get_path_to(buttons[(i+1)%buttons.size()])
		buttons[i].focus_neighbor_top=p
		buttons[i].focus_neighbor_bottom=n
		buttons[i].focus_neighbor_left=p
		buttons[i].focus_neighbor_right=n
		buttons[i].focus_previous=p
		buttons[i].focus_next=n
	if buttons.size()==1:b.grab_focus()
	return b

func settings() -> void:
	direct=false
	var extra:=60
	_page("SETTINGS","settings",1100,660)
	_option("CONTROLS","KEYS + PAD",84,controls,Press.MINT)
	var music:=_option("MUSIC","ON" if ui.theme_on else "OFF",144,func():pass)
	music.pressed.connect(func():
		ui._toggle_music()
		music.get_child(1).text="ON" if ui.theme_on else "OFF")
	var screen:=_option("DISPLAY","FULLSCREEN" if get_window().mode==Window.MODE_FULLSCREEN else "WINDOW",204,func():pass)
	screen.pressed.connect(func():
		ui._toggle_fullscreen()
		screen.get_child(1).text="FULLSCREEN" if get_window().mode==Window.MODE_FULLSCREEN else "WINDOW")
	var rt:=_option("REFLECTIONS","RAYS ON" if game.city.island.traced else "RAYS OFF",264,func():pass)
	rt.pressed.connect(func():
		game.city.island.set_tracing(not game.city.island.traced)
		rt.get_child(1).text="RAYS ON" if game.city.island.traced else "RAYS OFF")
	_option("PERFORMANCE","FPS + QUALITY",324,performance,Press.MINT)
	var blood:=_option("BLOOD","ON" if game.injuries.effects.blood else "OFF",324+extra,func():pass)
	blood.pressed.connect(func():
		game.injuries.set_blood(not game.injuries.effects.blood)
		blood.get_child(1).text="ON" if game.injuries.effects.blood else "OFF")
	_option("RECORDS","MUSIC + CREDITS",384+extra,game.campaign.music.open,Press.MINT)
	_option("TOOT BOOTH","40 SOUNDS",444+extra,open_booth,Color("ff8faa"))
	_option("BACK","ESC / CIRCLE",504+extra,close,Press.MANGO)
	dial_page=Index.new()
	dial_page.build(panel,buttons,game)

func performance() -> void:
	_page("PERFORMANCE","performance",1056,623)
	var report: Node = game.get_node("RenderReport")
	var pacing: RefCounted = game.pacing
	var column := 48.0
	var graphics: Button
	var rays: Button
	var scale: Button
	var y := 83
	var gap := 56
	if game.city.forward_lighting.active:
		graphics = _option("GRAPHICS","BALANCED" if game.city.forward_lighting.balanced else "HIGH",y,func(): pass)
		y += gap
		scale = _option("3D QUALITY","AUTO" if pacing.automatic else "FIXED",y,func():pass)
		scale.pressed.connect(func():
			game._toggle_scaling()
			scale.get_child(1).text="AUTO" if pacing.automatic else "FIXED")
		y += gap
	rays = _option("REFLECTIONS","RAYS ON" if game.city.island.traced else "RAYS OFF",y,func():pass)
	rays.pressed.connect(func():
		game.city.island.set_tracing(not game.city.island.traced)
		rays.get_child(1).text = "RAYS ON" if game.city.island.traced else "RAYS OFF")
	if graphics:
		graphics.pressed.connect(func():
			game._toggle_quality()
			graphics.get_child(1).text="BALANCED" if game.city.forward_lighting.balanced else "HIGH"
			rays.get_child(1).text="RAYS ON" if game.city.island.traced else "RAYS OFF")
	var fps := _option("FRAME LIMIT",pacing.limit_text(),y+gap,func():pass,Press.MINT)
	fps.pressed.connect(func():
		pacing.cycle_limit()
		fps.get_child(1).text=pacing.limit_text()
		game._save_graphics())
	var stats := _option("LIVE STATS","ON" if report.enabled else "OFF",y+gap*2,func():pass)
	stats.pressed.connect(func():
		report.toggle_meter()
		stats.get_child(1).text="ON" if report.enabled else "OFF")
	var backdrop:Panel=ui.frame(panel,Rect2(459,79,562,504),Color("10253b"),Color("26415a"),10,1)
	history = preload("res://scripts/frame_history.gd").new()
	backdrop.add_child(history)
	history.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	history.load_run(pacing)
	var note:=Press.text(panel,"",Rect2(47,477,386,56),15,Color("abc3dd"),false)
	if not history.rows.is_empty():
		var save:=_option("SAVE SNAPSHOT","CSV",y+gap*3,func():pass,Color("a6deff"))
		save.pressed.connect(func():
			if not history.snapshot.is_empty():
				history.reveal_snapshot()
			elif history.save_snapshot():
				save.get_child(0).text="SHOW IN FOLDER"
				save.get_child(1).text="SAVED"
				note.text="%d samples saved on this device\n%s" % [history.rows.size(),history.snapshot.get_file()]
			else:
				note.text="Couldn’t save this recording.\nCheck free space and try again.")
	if history.rows.size()>1:
		history.picker=_option("FIND SLOWEST","LOW FPS",y+gap*4,history.jump,Color("ffa5ba"))
		history.update_picker()
	var device := RenderingServer.get_video_adapter_name()
	var method: String = report._method()
	var api: String = report._driver()
	var info:=Press.text(panel,method+"    /    "+api+"    /    "+device,Rect2(461,22,558,42),14,Press.MINT,false,HORIZONTAL_ALIGNMENT_RIGHT)
	info.clip_text = true
	info.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var help := "Display follows your monitor’s refresh rate.\nPress I to toggle live stats while playing."
	if graphics:
		help = "Auto targets up to 1440p for the world.\nHigh + Fixed uses native resolution."
	note.text=help
	_option("BACK","ESC / CIRCLE",541,back,Press.MANGO)
	for b in buttons:
		b.position.x = column

func open_booth()->void:
	direct=false
	_page("TOOT BOOTH","booth",1096,654)
	booth=preload("res://scripts/toot_booth.gd").new()
	booth.build(self,game.sound.raspberries)

func controls(shortcut:=false) -> void:
	direct=shortcut
	_page("CONTROLS","controls",1090,664)
	guide=Guide.new()
	guide.build(panel, shortcuts)
	if game.tootorial:
		_option("NEXT TOPIC","1 / 5",596,_next_topic,Press.MANGO)
		guide.topic_changed.connect(_topic_caption)
	else:
		_option("BACK","ESC / CIRCLE",596,back,Press.MANGO)

func _next_topic()->void:
	if guide.index+1==guide.NAMES.size():close()
	else:guide.select(guide.index+1)

func _topic_caption(number:int)->void:
	var count:int=guide.NAMES.size()
	buttons[0].get_child(0).text="DONE" if number==count else "NEXT TOPIC"
	buttons[0].get_child(1).text="%d / %d"%[number,count]

func confirm_reset() -> void:
	_page("START A NEW GAME?","new",1024,402)
	dial_page=Index.new()
	dial_page.photo(panel,Rect2(39,91,480,270),1)
	message_label=T.label(panel,"",Rect2(551,84,431,140),20,T.PAPER)
	message_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	message_label.text="Pick a new player and choose any job. Your story, cash, upgrades and records will reset. We’ll back up your old saves and keep your settings and photos."
	var cancel:=_option("CANCEL","KEEP PROGRESS",235,close,Press.MINT)
	var start:=_option("NEW GAME","CHOOSE PLAYER",307,choose_player.bind(true),Color("ff9678"))
	cancel.position.x=573
	start.position.x=573

# Rename only the game saves into a fresh sibling directory. Preferences,
# photos and unrelated user files are never moved. Roll back partial moves.
static func archive_saves(root:String) -> String:
	var dir:=DirAccess.open(root)
	if not dir:return "Cannot open the save folder."
	var archive:="backup-%s-%d"%[Time.get_datetime_string_from_system().replace(":","-"),Time.get_ticks_usec()]
	if dir.make_dir(archive)!=OK:return "Cannot create a save backup."
	var moved:Array[String]=[]
	for file in SAVES:
		if not dir.file_exists(file): continue
		if dir.rename(file,archive.path_join(file))!=OK:
			for prior in moved:
				if dir.rename(archive.path_join(prior),prior)!=OK:
					return "Recovery required. Check "+archive
			return "Could not back up your saves. Your run is unchanged."
		moved.append(file)
	return ""

func play_story()->void:
	if game.running or game.leaving_run:return
	if game.campaign.logbook.started:
		game.campaign.play()
	else:
		choose_player(false)

func choose_player(restart:bool)->void:
	direct=false
	_page("PICK YOUR PLAYER","players",976,664)
	var info:="Your saves will be backed up when you pick a player." if restart else "Your choice stays with this story."
	message_label=T.label(panel,info,Rect2(430,24,504,46),17,T.PAPER,T.BODY,HORIZONTAL_ALIGNMENT_RIGHT)
	message_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	for index in 2:
		var px:=53.+index*486.
		var tint:=T.MINT if not index else Color("ff7795")
		var title:="THE FINGER" if not index else "HEARTBREAKER"
		var button:=_option(title,"PLAY",545,_confirm_player.bind(index+1,restart),tint)
		button.position.x=px
		var poster:=TextureRect.new()
		poster.mouse_filter=Control.MOUSE_FILTER_IGNORE
		poster.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		poster.texture=load(PLAYER_PORTRAITS[index])
		poster.position=Vector2(px,80)
		poster.size=Vector2(380,454)
		panel.add_child(poster)
		var stripe:=Press.strip(panel,Rect2(px,531,380,5),tint,1.)
		var hit:=Button.new()
		hit.flat=true
		hit.focus_mode=Control.FOCUS_NONE
		hit.position=poster.position
		hit.size=poster.size
		hit.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		for key in ["normal","hover","pressed"]:hit.add_theme_stylebox_override(key,StyleBoxEmpty.new())
		panel.add_child(hit)
		hit.mouse_entered.connect(button.grab_focus)
		hit.pressed.connect(_confirm_player.bind(index+1,restart))
		var refresh:=func()->void:
			poster.modulate=Color.WHITE if button.has_focus() else Color(.72,.76,.81)
			stripe.visible=button.has_focus()
		button.focus_entered.connect(refresh)
		button.focus_exited.connect(refresh)
		refresh.call()
	T.label(panel,"←   →    Choose         Enter / A    Play         Esc / B    Back",Rect2(20,610,936,40),17,T.PAPER,T.BOLD,HORIZONTAL_ALIGNMENT_CENTER)

func _confirm_player(id:int,restart:bool)->void:
	if page!="players" or game.running or game.leaving_run:return
	if restart:
		_reset(id)
	else:
		close()
		game.campaign.start_as(id)

func _reset(id:int) -> void:
	if game.running or game.leaving_run:return
	var problem:=archive_saves("user://")
	if problem!="":
		message_label.text=problem
		return
	game.leaving_run=true
	game.set_meta("reset_in_progress",true)
	get_tree().set_meta("start_fresh_story",id)
	ui.show_loading()
	hide()
	get_tree().reload_current_scene.call_deferred()

func back() -> void:
	if page=="performance":
		settings()
		buttons[4].grab_focus()
	elif page=="booth":
		settings()
		buttons[-2].grab_focus()
	elif page=="controls" and not direct and not game.tootorial:settings()
	else:close()

func close() -> void:
	if dial_page:dial_page.print_tex.atlas=null
	if page=="players":
		# Release the shared title texture when entering the city or going back.
		panel.queue_free()
		panel=null
		buttons.clear()
	if is_instance_valid(booth):
		booth.finish()
	hide()
	if direct:
		game.showing_help=false
		if game.paused:game._toggle_pause()
	elif is_instance_valid(last) and last.is_visible_in_tree():
		last.grab_focus()
	direct=false
	page=""

func handle(event:InputEvent) -> void:
	if page=="controls" and guide and guide.handle(event):
		get_viewport().set_input_as_handled()
		return
	if page=="performance" and event.is_pressed():
		var key:Key=event.keycode if event is InputEventKey else KEY_NONE
		var pad:JoyButton=event.button_index if event is InputEventJoypadButton else JOY_BUTTON_INVALID
		if key in [KEY_PAGEUP,KEY_PAGEDOWN] or pad in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
			history.seek_time(-30. if key==KEY_PAGEUP or pad==JOY_BUTTON_LEFT_SHOULDER else 30.)
			get_viewport().set_input_as_handled()
			return
	if page=="performance" and (event.is_action_pressed("ui_left",true) or event.is_action_pressed("ui_right",true)):
		history.seek(1 if event.is_action_pressed("ui_right",true) else -1)
		get_viewport().set_input_as_handled()
		return
	if page=="booth" and booth.handle(event):
		get_viewport().set_input_as_handled()
		return
	if page=="music" and event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_PERIOD:
		_skip()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_B,JOY_BUTTON_BACK,JOY_BUTTON_START]) or (event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_TAB,KEY_F1]):
		back()
		get_viewport().set_input_as_handled()

func music()->void:
	direct=false
	_page("AUDIO","music",656,702)
	ui.frame(panel,Rect2(37,86,582,142),Color("112941"),Color("224366"),6,1)
	dial=Press.text(panel,"",Rect2(58,94,518,24),14,Press.MINT,false)
	now_playing=Press.text(panel,"",Rect2(58,119,524,39),31,Press.PAPER)
	artist=Press.text(panel,"",Rect2(59,155,500,29),17,Color("aecee6"),false)
	Press.strip(panel,Rect2(60,198,409,5),Color("304960"),0.)
	progress=ColorRect.new()
	progress.position=Vector2(60,198)
	progress.size=Vector2(0,5)
	progress.color=Press.MINT
	panel.add_child(progress)
	elapsed=Press.text(panel,"",Rect2(472,186,121,28),14,Press.PAPER,false,HORIZONTAL_ALIGNMENT_RIGHT)
	_option("MUSIC","ON" if ui.theme_on else "OFF",235,_switch,Press.MINT)
	_option("MUSIC LEVEL","%d%%"%roundi(100.*ui.theme_player.volume),292,_gain)
	_option("SKIP","KEYBOARD  .",349,_skip)
	_option("STATION","CYCLE" if game.current_car else "IN CAR ONLY",406,_station)
	_option("VOICES",_level(),463,_voices)
	_option("RECORDS","MUSIC + CREDITS",520,game.campaign.music.open,Press.MINT)
	_option("FM CAPTIONS","ON" if ui.fm_captions else "OFF",577,_captions)
	_option("BACK","ESC / CIRCLE",634,close,Press.MANGO)

func _captions()->void:
	ui.fm_captions=not ui.fm_captions
	buttons[6].get_child(1).text="ON" if ui.fm_captions else "OFF"
	ui._save_mix()

func _level()->String:
	var gain:float=game.sound.voices.gain
	return "%d%%"%roundi(100.*gain) if gain>.0 else "OFF"

func _voices()->void:
	var voices:Node=game.sound.voices
	var level:float=voices.gain+.25
	voices.adjust(level if level<=1.25 else .0)
	buttons[4].get_child(1).text=_level()
	ui._save_mix()

func _station()->void:
	if not game.current_car:return
	if not ui.theme_on:_switch()
	game.radio.tune(game,1)
	ui.theme_player.mix_for(game,true,.18)

func _switch()->void:
	ui._toggle_music()
	buttons[0].get_child(1).text="ON" if ui.theme_on else "OFF"

func _gain()->void:
	var next:float=ui.theme_player.volume+.25
	ui.theme_player.volume=next if next<=1.25 else .25
	if not ui.theme_on:_switch()
	buttons[1].get_child(1).text="%d%%"%roundi(ui.theme_player.volume*100.)
	ui._save_mix()

func _skip()->void:
	if not ui.theme_on:
		_switch()
		ui.theme_player.mix_for(game,true,.8)
	ui.theme_player.skip(game)

func _clock(seconds:float)->String:
	var t:=floori(seconds)
	return "%d:%02d"%[t/60,t%60]

func _process(_dt:float)->void:
	if not visible or page!="music":return
	var mix:Node=ui.theme_player
	var names:=["TITLE","ON FOOT","CRUISING","HOT PURSUIT","LIVE IN GAS CITY","AFTER HOURS","DEAD AIR","DEAD AIR"]
	var station:bool=game.current_car!=null and game.radio.enabled
	dial.text=game.radio.station_name() if station else ("GAS CITY   /   "+names[maxi(0,mix.current)])
	var track:String=mix.playing_now(game) if ui.theme_on else ""
	now_playing.text=track.get_slice("   /   ",0) if track!="" else "MUSIC OFF"
	artist.text=track.get_slice("   /   ",1) if track!="" else "The engine and street sounds are still on."
	if track=="":
		elapsed.text=""
		progress.size.x=0.
		return
	var deck:AudioStreamPlayer=game.radio.discs[game.radio.station-1] if station and game.radio.station>0 else mix.decks[maxi(0,mix.current)]
	if game.radio.master.playing:deck=game.radio.master.deck
	elif station and game.radio.on_air():
		deck=game.radio.talk
		artist.text=game.radio.program.episode()
	if not deck.stream:
		elapsed.text="Tuning…"
		progress.size.x=.0
		return
	var t:=deck.get_playback_position()
	var length:=deck.stream.get_length()
	elapsed.text=_clock(t)+"   /   "+_clock(length)
	progress.size.x=409.*clampf(t/maxf(1.,length),0.,1.)
