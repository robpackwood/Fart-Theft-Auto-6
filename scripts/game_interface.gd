extends Control

const Units := preload("res://scripts/units.gd")

const INK := Color("19162e")
const CREAM := Color("fff2ce")
const LIME := Color("d9f75a")
const PINK := Color("ff9abe")
const GOLD := Color("ffce43")
const PURPLE := Color("5b387c")
const TEAL := Color("8ee7ec")
var shop:=preload("res://scripts/performance_shop.gd").new()
var shop_button:Button
var cash_card:Control
var cash_label:Label
var clock_label:Label
var sun_icon:Control
var moon_icon:Control
var earnings:Label
var pay_timer:=0.
var settings_panel:=preload("res://scripts/city_settings.gd").new()
var radio_title:Label
var radio_speaker:Label
var fm_captions:=true
var live_caption:=false
const Press := preload("res://scripts/press.gd")
var call_button:Button
var pause_note: Label
var retry_button: Button
var story_owner: Node3D
var theme_player := preload("res://scripts/soundtrack.gd").new()
var theme_on := true
var theme_button: Button
const AUDIO_SETTINGS := "user://music.cfg"

var display_font := SystemFont.new()
var title_screen:=preload("res://scripts/station_title.gd").new()
var resume_button: Button
var gameplay: Control
var pause_screen: Control
var choice_overlay: ColorRect
var choice_list: ItemList
var choice_title: Label
var choice_hint: Label
var choice_selected: Callable
var record_label: Label
var score_label: Label
var speed_unit: Label
var previous_score := 0
var combo_label: Label
var hot_box_badge: Control
var hot_box_rate: Label
var receipt_card: Panel
var receipt_item: Label
var receipt_note: Label
var receipt_total: Label
var receipt_timer: Tween
var radio_card: Panel
var radio_copy: Label
var radio_progress: Panel
var radio_remaining := 0.0
var radio_duration := 0.0
var meter_labels: Array[Label] = []
var meter_segments: Array[Array] = []
var district_label: Label
var street_label: Label
var driving_card: Panel
var model_label: Label
var nitro_label:Label
var nitro_segments:Array[Polygon2D]=[]
var velocity_label: Label
var direction_label: Label
var fare_card: Panel
var fare_label: Label
var quiet_test_card: Panel
var quiet_test_clock: Label
var quiet_test_progress: Panel

func _size_type() -> void:
	# The 2D overlay is independent of FSR. Rasterize at least twice the
	# layout size, with extra samples on fractional and Retina displays.
	var view:=get_window()
	var ratio:=float(view.size.y)/maxf(1.,view.content_scale_size.y)
	view.oversampling_override=clampf(ceilf(ratio*1.55),2.,maxf(4.,ratio))

func build(game: Node3D) -> void:
	story_owner = game
	if game.city.forward_lighting.active:
		get_window().size_changed.connect(_size_type)
		_size_type()
	display_font.font_names = PackedStringArray(["Arial Black", "Segoe UI Black", "Arial"])
	display_font.font_weight = 900
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	gameplay = Control.new()
	gameplay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(gameplay)
	var strokes := preload("res://scripts/speed_ink.gd").new()
	strokes.game = game
	strokes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(strokes)
	move_child(strokes,0)
	var stats := Press.card(gameplay, Rect2(1044,22,212,43))
	Press.strip(stats,Rect2(0,0,212,43),Color("100e24ed"))
	Press.strip(stats,Rect2(87,0,2+10,43),Color("ffffff41"))
	Press.strip(stats,Rect2(198,0,16,43),GOLD)
	score_label = Press.text(stats,"",Rect2(94,-2,98,45),28,GOLD,true,HORIZONTAL_ALIGNMENT_CENTER)
	Press.text(stats,"BEST",Rect2(23,1,60,17),11,TEAL,false)
	record_label = Press.text(stats,"",Rect2(21,13,68,28),19,CREAM)
	var combo_panel := Press.card(gameplay, Rect2(915,21,118,44))
	combo_panel.rotation = -0.056
	Press.strip(combo_panel,Rect2(1,3,119,44),INK)
	Press.strip(combo_panel,Rect2(0,0,119,44),Press.PINK)
	combo_label = Press.text(combo_panel,"",Rect2(0,0,113,42),23,CREAM,true,HORIZONTAL_ALIGNMENT_CENTER)
	_meter(Rect2(1038,68,212,29), LIME, 8)
	_meter(Rect2(1033,100,212,29), PINK, 0)
	burritos.position=Vector2(86,0)
	burritos.size=Vector2(110,29)
	burritos.mouse_filter=Control.MOUSE_FILTER_IGNORE
	meter_labels[1].get_parent().add_child(burritos)
	_meter(Rect2(1028,132,212,29), TEAL, 8)
	cash_card=Press.card(gameplay,Rect2(1097,101,151,32))
	Press.strip(cash_card,Rect2(0,0,151,32),Color("100e24ee"),7.)
	Press.strip(cash_card,Rect2(0,0,9,32),Press.MINT,7.)
	cash_label=Press.text(cash_card,"",Rect2(10,-1,125,33),23,Press.MINT,true,HORIZONTAL_ALIGNMENT_RIGHT)
	_build_clock(game.city)
	earnings=Press.outline(Press.text(cash_card,"",Rect2(-268,30,403,36),19,Press.MINT,false,HORIZONTAL_ALIGNMENT_RIGHT),4)
	game.wallet.changed.connect(_update_cash)
	game.wallet.paid.connect(_show_pay)
	_update_cash()
	_build_hot_box()
	_build_quiet_test_card()
	_build_dashboard()
	_build_title(game)
	var audio := ConfigFile.new()
	if audio.load(AUDIO_SETTINGS) == OK:
		game.sound.voices.adjust(float(audio.get_value("speech","volume",1.)))
		fm_captions = audio.get_value("speech","radio_captions",true) == true
		theme_on = audio.get_value("music", "enabled", true) == true
		theme_player.volume=clampf(float(audio.get_value("music","volume",1.)),.15,1.25)
	add_child(theme_player)
	theme_player.mix_for(game,theme_on,1.0)

func _process(delta: float) -> void:
	if title_screen.projection:return
	story_owner.sound.voices.update(story_owner,delta)
	if local_timer or dispatch_line!="":_tick_speech()
	if pay_timer>0. and not story_owner.paused and not story_owner.campaign.frozen():
		pay_timer=maxf(0.,pay_timer-delta)
		earnings.modulate.a=smoothstep(.0,.4,pay_timer)
		earnings.position.y=(100. if story_owner.pursuit.active else 30.)-4.*smoothstep(2.5,3.6,pay_timer)
	if title_screen.visible:title_screen.advance(delta)
	theme_player.mix_for(story_owner,theme_on,delta)

func _build_clock(city:Node3D)->void:
	# Share the money row so wanted levels and passengers move both together.
	var card:=Press.card(cash_card,Rect2(-136,0,136,32))
	var backing:=Color("100e24")
	Press.strip(card,Rect2(0,0,136,32),backing,7.)
	sun_icon=Press.card(card,Rect2(9,1,30,30))
	Press.disc(sun_icon,Vector2(15,15),5.5,GOLD)
	for i in 8:
		var ray:=Press.strip(sun_icon,Rect2(15,15,3,2),GOLD,0.)
		ray.position+=Vector2(8,-1).rotated(i*TAU/8.)
		ray.rotation=i*TAU/8.
	moon_icon=Press.card(card,Rect2(9,1,30,30))
	Press.disc(moon_icon,Vector2(15,15),9.,TEAL)
	Press.disc(moon_icon,Vector2(19,11),8.,backing)
	clock_label=Press.text(card,"",Rect2(38,-1,88,33),19,CREAM,false,HORIZONTAL_ALIGNMENT_CENTER)
	city.minute_changed.connect(_set_clock)
	_set_clock(int(city.clock_minutes))

func _set_clock(minute:int)->void:
	var city:Node3D=story_owner.city
	var hour:=minute/60
	var dark:bool=city.night
	sun_icon.visible=not dark
	moon_icon.visible=dark
	clock_label.text="%d:%02d %s"%[1+posmod(hour-1,12),minute%60,"AM" if hour<12 else "PM"]
	clock_label.modulate=TEAL if dark else GOLD if city.golden_hour else Color.WHITE

func _update_cash()->void:
	cash_label.text=story_owner.wallet.dollars(story_owner.wallet.balance)
	if shop_button:shop_button.get_child(1).text=cash_label.text

func _show_pay(title:String,amount:int)->void:
	earnings.text=title.to_upper()+("    −" if amount<0 else "    +")+story_owner.wallet.dollars(absi(amount))
	earnings.add_theme_color_override("font_color",Color("ff988f") if amount<0 else Press.MINT)
	earnings.modulate.a=1.
	pay_timer=3.6

func _toggle_music() -> void:
	theme_on = not theme_on
	_save_mix()

func _save_mix()->void:
	theme_button.get_child(1).text = "%d%%"%roundi(theme_player.volume*100.) if theme_on else "OFF"
	var audio := ConfigFile.new()
	audio.set_value("music", "enabled", theme_on)
	audio.set_value("music","volume",theme_player.volume)
	audio.set_value("speech","volume",story_owner.sound.voices.gain)
	audio.set_value("speech","radio_captions",fm_captions)
	audio.save(AUDIO_SETTINGS)

func _build_dashboard() -> void:
	var location := Press.card(gameplay,Rect2(18,642,200,56))
	Press.strip(location,Rect2(3,0,194,29),Color("100e24ed"),7)
	Press.strip(location,Rect2(21,0,158,2),TEAL,0)
	district_label = Press.text(location,"",Rect2(0,0,200,29),18,CREAM,true,HORIZONTAL_ALIGNMENT_CENTER)
	street_label = Press.outline(Press.text(location,"",Rect2(-8,30,216,24),14,CREAM,false,HORIZONTAL_ALIGNMENT_CENTER))
	street_label.clip_text = true
	street_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	driving_card = frame(gameplay,Rect2(1060,599,200,99), Color.TRANSPARENT,Color.TRANSPARENT,0,0)
	Press.strip(driving_card,Rect2(0,20,196,76),Color("100e24e2"),20)
	Press.halftone(driving_card,Rect2(62,30,114,64),Color("846dbe68"))
	Press.strip(driving_card,Rect2(26,6,171,29),Press.MINT)
	model_label = Press.text(driving_card,"",Rect2(26,4,164,32),17,INK,true,HORIZONTAL_ALIGNMENT_CENTER)
	velocity_label = Press.text(driving_card,"",Rect2(15,28,91,69),55,CREAM,true,HORIZONTAL_ALIGNMENT_RIGHT)
	speed_unit = Press.text(driving_card,"mph",Rect2(113,63,50,22),16,CREAM,false)
	direction_label = Press.text(driving_card,"",Rect2(114,35,39,31),23,GOLD)
	Press.strip(driving_card,Rect2(-5,91,184,23),Color("100e24fa"),6.)
	nitro_label=Press.text(driving_card,"",Rect2(4,91,94,22),12,Press.MINT,false,HORIZONTAL_ALIGNMENT_CENTER)
	for i in 12:
		nitro_segments.append(Press.strip(driving_card,Rect2(99+6*i,97,7,10),INK,2.))
	driving_card.hide()
	fare_card = frame(gameplay, Rect2(1056, 520, 200, 84), Color("211530ed"), GOLD)
	fare_label = label(fare_card, "", Rect2(9, 7, 182, 68), 12, CREAM)
	fare_label.remove_theme_font_override("font")
	fare_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fare_card.hide()

func update_dashboard(district: String, street: String, model: String, signed_speed: float, fare: String) -> void:
	district_label.text = district.to_upper()
	street_label.text = street
	driving_card.visible = not model.is_empty()
	fare_card.visible = not fare.is_empty()
	if driving_card.visible:
		model_label.text = model.to_upper()
		var boost:float=story_owner.nitrous.power
		var fuel:float=story_owner.gas
		velocity_label.modulate=Color.WHITE.lerp(Press.MINT,clampf(boost,0.,1.))
		nitro_label.text="AFTERBURN" if boost>.01 else ("DIGESTING" if fuel<8. else ("HOLD R1" if story_owner.using_pad else "HOLD F"))
		if story_owner.current_car and story_owner.current_car.has_meta("burning"):
			nitro_label.text="OVERHEATED"
			fuel=0.
		for i in nitro_segments.size():
			var lit:=fuel*12.>float(i)*100.
			nitro_segments[i].color=(Press.ACID.lerp(Press.MINT,boost) if lit else Color("443655"))
		velocity_label.text = "%03d" % roundi(Units.mph(signed_speed))
		direction_label.text = "R" if signed_speed < -0.1 else ("D" if signed_speed > 0.1 else "–")
		direction_label.modulate = PINK if signed_speed < -0.1 else GOLD
	fare_label.text = fare

var local_call: Control
var local_timer: Tween
var local_held:=false
var speech_cards:Array[Control]=[]
var spoken_until:=.0
var dispatch_line:=""
var dispatch_until:=.0

func _tick_speech()->void:
	var channel:Node=story_owner.sound.voices.locals
	if local_timer and local_timer.is_valid():
		var hold:bool=channel.duration>0. and channel.stream_paused
		# A finished tween can remain valid until the end of the frame.
		# Resume only one we explicitly held for the voice channel.
		if hold and local_timer.is_running():
			local_timer.pause()
			local_held=true
		elif not hold and local_held:
			local_timer.play()
			local_held=false
	else:
		local_timer=null
		local_held=false
	if dispatch_line=="":return
	if not story_owner.running or not story_owner.pursuit.active or story_owner.game_time>dispatch_until or story_owner.stores.inside:
		dispatch_line=""
	elif channel.duration<=.0 and channel.gap<=.0 and not story_owner.paused and not story_owner.campaign.frozen():
		var words:=dispatch_line
		dispatch_line=""
		overheard("DISPATCH",words)

func _speech_card()->Control:
	var card:=Press.card(gameplay,Rect2(308,545,665,92))
	gameplay.move_child(card,story_owner.destination_map.get_index())
	Press.strip(card,Rect2(3,29,652,61),INK,13)
	Press.strip(card,Rect2(0,24,652,60),CREAM,13)
	Press.strip(card,Rect2(22,7,137,27),INK,7)
	Press.text(card,"",Rect2(24,5,129,27),15,TEAL,false,HORIZONTAL_ALIGNMENT_CENTER)
	Press.text(card,"",Rect2(20,34,612,39),19,INK,false,HORIZONTAL_ALIGNMENT_CENTER).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.hide()
	return card

func overheard(speaker:String,line:String,actor:Node3D=null,ambient:=false)->float:
	if story_owner.tax.active and story_owner.tax.line_time>0.:return .0
	if story_owner.midway.fight.active and story_owner.midway.fight.spoken>0.:return .0
	if story_owner.backlot.job.active:return .0
	if story_owner.campaign.alibi.active and story_owner.campaign.alibi.feed.clip>0.:return .0
	# A witness and dispatch can report in the same simulation step. Hold
	# just the newest reply, without covering the witness's subtitle.
	var channel:Node=story_owner.sound.voices.locals
	if not ambient and story_owner.sound.voices.sidewalk.turn==0:
		if speaker=="DISPATCH" and (channel.duration>0. or channel.gap>0.):
			dispatch_line=line
			dispatch_until=story_owner.game_time+4.5
			return .0
		if channel.duration>0. and story_owner.game_time<spoken_until:return .0
	var spoken:float=story_owner.sound.voices.nearby(story_owner,speaker,line,actor,ambient)
	if ambient and spoken<=0.:return .0
	spoken_until=story_owner.game_time+spoken
	if spoken>0. and not ambient:story_owner.street.listen(story_owner.game_time,spoken)
	if local_timer and local_timer.is_valid():local_timer.kill()
	if speech_cards.is_empty():speech_cards.assign([_speech_card(),_speech_card()])
	if local_call:local_call.hide()
	local_call=speech_cards[1] if local_call==speech_cards[0] else speech_cards[0]
	var font:=Press.typeface(false)
	var tab:=maxf(137.,font.get_string_size(speaker,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+28.)
	var w:=clampf(font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+58,maxf(290,tab+42.),652)
	var words:=local_call.get_child(4) as Label
	words.text=line
	words.size.x=w-40.
	# Let Godot measure the actual platform font, including line spacing.
	# The bottom edge stays fixed as a second line is added or recycled.
	var lines:=words.get_line_count()
	var ink_height:=lines*words.get_line_height()+maxi(0,lines-1)*words.get_theme_constant("line_spacing")
	words.size.y=maxf(39.,ink_height)
	var extra:=words.size.y-39.
	var start:=Vector2(308.+(665.-w)*.5,545.-extra).round()
	local_call.position=start+Vector2(0,20)
	local_call.modulate=Color.WHITE
	local_call.get_child(0).scale=Vector2(w/652.,1.+extra/61.)
	local_call.get_child(1).scale=Vector2(w/652.,1.+extra/60.)
	local_call.get_child(2).scale.x=tab/137.
	local_call.get_child(3).text=speaker
	local_call.get_child(3).size.x=tab-8.
	local_call.show()
	local_held=false
	local_timer=local_call.create_tween()
	local_timer.tween_property(local_call,"position",start,.23).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	local_timer.tween_interval(maxf(spoken,clampf(line.length()/20.0,1.8,4.0))-.23)
	local_timer.tween_property(local_call,"modulate:a",0,.16)
	local_timer.tween_callback(func():
		local_call.hide()
		local_timer=null
		local_held=false)
	return spoken

func _build_hot_box() -> void:
	hot_box_badge = Control.new()
	hot_box_badge.position = Vector2(1149, 444)
	hot_box_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gameplay.add_child(hot_box_badge)
	for layer in 2:
		var burst := Polygon2D.new()
		var points := PackedVector2Array()
		for i in 28:
			var angle := TAU * i / 28.0
			var radius := (1.0 if i % 2 == 0 else 0.87) * (1.0 if layer == 0 else 0.94)
			points.append(Vector2(cos(angle) * 97.0, sin(angle) * 49.0) * radius)
		burst.polygon = points
		burst.color = INK if layer == 0 else GOLD
		hot_box_badge.add_child(burst)
	var heading := label(hot_box_badge, "HOT BOXING", Rect2(-80, -26, 160, 26), 19, INK)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hot_box_rate = label(hot_box_badge, "", Rect2(-80, -3, 160, 35), 25, INK)
	hot_box_rate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hot_box_badge.hide()

func update_hot_box(active: bool, multiplier: float) -> void:
	hot_box_badge.visible = active
	if active:
		hot_box_rate.text = "×%.1f" % multiplier

func _build_quiet_test_card() -> void:
	quiet_test_card = frame(gameplay, Rect2(512, 19, 220, 61), INK, LIME, 9, 2)
	label(quiet_test_card, "QUIET TEST", Rect2(12, 8, 142, 22), 17, LIME)
	quiet_test_clock = label(quiet_test_card, "", Rect2(156, 8, 52, 22), 17, CREAM)
	quiet_test_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	frame(quiet_test_card, Rect2(12, 40, 196, 7), Color("433450"), Color.TRANSPARENT, 2, 0)
	quiet_test_progress = frame(quiet_test_card, Rect2(12, 40, 196, 7), LIME, Color.TRANSPARENT, 2, 0)
	quiet_test_card.hide()

func update_quiet_test(remaining: float, duration: float) -> void:
	quiet_test_card.visible = remaining > 0.0
	if quiet_test_card.visible:
		quiet_test_clock.text = "%ds" % ceili(remaining)
		quiet_test_progress.size.x = 196.0 * clampf(remaining / duration, 0.0, 1.0)

func build_overlays(game: Node3D) -> void:
	_build_receipt()
	_build_radio_card()
	pause_screen = ColorRect.new()
	pause_screen.color = Color("211530ae")
	gameplay.add_child(pause_screen)
	pause_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := Press.card(pause_screen, Rect2(410, 62, 460, 596))
	Press.strip(card,Rect2(-11,3,496,600),Color("120a22c0"),43)
	Press.strip(card,Rect2(-20,-4,496,600),INK,43)
	Press.halftone(card,Rect2(107,8,327,563),Color("ac548952"))
	Press.strip(card,Rect2(-17,14,476,74),GOLD,19)
	Press.halftone(card,Rect2(132,14,308,74),Color("751f2940"))
	Press.text(card,"P A U S E D",Rect2(0,8,434,77),51,INK,true,HORIZONTAL_ALIGNMENT_CENTER)
	resume_button = _menu_button(card, "RESUME", "ESC / OPTIONS", Vector2(40, 111), GOLD)
	resume_button.name = "Resume"
	resume_button.pressed.connect(game._toggle_pause)
	retry_button = _menu_button(card, "RETRY STAGE", "CHECKPOINT", Vector2(40, 181), TEAL)
	retry_button.pressed.connect(game._retry_beat)
	shop_button=_menu_button(card,"GARAGE","UPGRADES",Vector2(40,251),Press.MINT)
	shop_button.name="UpgradeGarage"
	shop_button.pressed.connect(shop.open)
	call_button=_menu_button(card,"PHONE","TAB / BACK",Vector2(40,226),Color("8af7dc"))
	call_button.name="StoryPhone"
	call_button.pressed.connect(game.campaign.open_phone)
	var prefs:=_menu_button(card,"SETTINGS","DISPLAY + PAD",Vector2(40,321),Color("ecdfef"))
	prefs.name="PauseSettings"
	prefs.pressed.connect(settings_panel.settings)
	theme_button = _menu_button(card, "SOUNDTRACK", "%d%%"%roundi(theme_player.volume*100.) if theme_on else "OFF", Vector2(40, 391), CREAM)
	theme_button.pressed.connect(settings_panel.music)
	var title := _menu_button(card, "TITLE SCREEN", "LEAVE RUN", Vector2(40, 461), PINK)
	title.pressed.connect(game._return_title)
	pause_note = label(card, "", Rect2(20, 538, 420, 32), 13, CREAM)
	pause_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var items:Array[Button]=[resume_button,call_button,retry_button,shop_button,prefs,theme_button,title]
	for i in items.size():items[i].position.y=99.+62.*i
	_enable_menu_focus(items)
	pause_screen.hide()
	_build_choice_overlay()
	settings_panel.build(self)
	shop.build(self)

func show_pause(active: bool) -> void:
	pause_screen.visible = active
	call_button.disabled=not story_owner.campaign.available()
	call_button.modulate.a=.52 if call_button.disabled else 1.
	var race: bool = story_owner.dash.active or story_owner.campaign.race.active
	shop_button.disabled=story_owner.immersion.active or race or story_owner.club.active
	shop_button.modulate.a=.52 if shop_button.disabled else 1.
	shop_button.get_child(1).text=story_owner.wallet.dollars(story_owner.wallet.balance)
	var tow:bool=not story_owner.wedding.active and not story_owner.tax.active and not story_owner.lunch.active and not race
	retry_button.disabled = story_owner.immersion.active or story_owner.tax.on_mic or (tow and not story_owner.can_tow())
	retry_button.get_child(0).text = "RESTART RACE" if race else "TOOT & TOW" if tow else "RETRY STAGE"
	retry_button.get_child(1).text = "FROM THE LINE" if race else "CHECKPOINT"
	if story_owner.lunch.active:
		retry_button.get_child(0).text = "RETRY ORDER"
		retry_button.get_child(1).text = "FROM THE KITCHEN"
	if tow:
		retry_button.get_child(1).text="GET IN A CAR" if not story_owner.current_car else "LOSE POLICE" if story_owner.heat>0. else "STOP FIRST" if retry_button.disabled else "FREE • UNSTICK"
	pause_note.text = "LUNCH RUSH    •    END JOB ON THE MAP" if story_owner.lunch.active else "THE CLOCK IS STOPPED" if race else "TOUR SAVES AT EACH STAGE" if story_owner.wedding.tour_active and story_owner.wedding.active else "STORY SAVES AT EACH STAGE" if story_owner.wedding.active or story_owner.tax.active else "GAS CITY    •    97.3 THE DRAFT"
	if active and story_owner.coast_clock.permitted(story_owner):
		retry_button.get_child(0).text="ISLAND DRIVE"
		retry_button.get_child(1).text="SPLITS + RETRY"
		retry_button.disabled=false
		pause_note.text="ISLAND DRIVE    •    THE CLOCK IS STOPPED"
	if active and story_owner.club.allowed(story_owner,true):
		retry_button.get_child(0).text="FART CLUB"
		retry_button.get_child(1).text="LEARN TO FIGHT"
		retry_button.disabled=false
	if story_owner.club.active:
		retry_button.get_child(0).text="LEAVE RING"
		retry_button.get_child(1).text="FREE ROAM"
		retry_button.disabled=false
		pause_note.text="FART CLUB    •    THE CLOCK IS STOPPED"
	if story_owner.campaign.odd_jobs.active:
		var job:Node=story_owner.campaign.odd_jobs
		shop_button.disabled=true
		shop_button.modulate.a=.52
		retry_button.get_child(0).text="RETRY"
		retry_button.get_child(1).text="CHECKPOINT"
		retry_button.disabled=job.finished
		pause_note.text=job.title().to_upper()+"    •    PAUSED"
	if story_owner.campaign.tank.active:
		shop_button.disabled=true
		shop_button.modulate.a=.52
		retry_button.get_child(0).text="RETRY PIER"
		retry_button.get_child(1).text="CHECKPOINT"
		retry_button.disabled=false
		pause_note.text="TANKS FOR NOTHING   /   NORTH PIER"
	if story_owner.campaign.finale.active:
		retry_button.get_child(0).text="SOUNDCHECK"
		retry_button.get_child(1).text="NEW TAKE"
		retry_button.disabled=story_owner.campaign.finale.phase>=story_owner.campaign.finale.CODA
		shop_button.disabled=true
		shop_button.modulate.a=.52
		pause_note.text="STUDIO    •    THE RECORD IS PAUSED"
	retry_button.modulate.a = 0.68 if retry_button.disabled else 1.0
	if active:
		resume_button.grab_focus()

func _toggle_fullscreen() -> void:
	var window := get_window()
	var fullscreen := window.mode != Window.MODE_FULLSCREEN
	window.mode = Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED

func _build_choice_overlay() -> void:
	choice_overlay = ColorRect.new()
	choice_overlay.color = Color("171020ca")
	gameplay.add_child(choice_overlay)
	choice_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := frame(choice_overlay, Rect2(360, 51, 560, 618), INK, GOLD, 17, 3)
	choice_title = label(card, "", Rect2(29, 22, 500, 41), 30, CREAM)
	choice_hint = label(card, "", Rect2(31, 68, 500, 25), 16, GOLD)
	choice_list = ItemList.new()
	choice_list.position = Vector2(29, 104)
	choice_list.size = Vector2(502, 389)
	choice_list.add_theme_stylebox_override("panel", style(Color("332343"), PURPLE, 8, 2))
	choice_list.add_theme_stylebox_override("selected_focus", style(Color("5b387c"), GOLD, 5, 1))
	choice_list.add_theme_stylebox_override("selected", style(Color("5b387c"), PURPLE, 5, 1))
	choice_list.add_theme_constant_override("v_separation", 7)
	choice_list.add_theme_font_size_override("font_size", 18)
	choice_list.add_theme_color_override("font_color", CREAM)
	card.add_child(choice_list)
	var choose := _menu_button(card, "SELECT", "ENTER / CROSS", Vector2(29, 500), GOLD)
	var close := _menu_button(card, "BACK", "ESC / CIRCLE", Vector2(29, 553), Color("ecdfef"))
	choice_list.item_activated.connect(_confirm_choice)
	choose.pressed.connect(func() -> void:
		var selected := choice_list.get_selected_items()
		if not selected.is_empty():
			_confirm_choice(selected[0])
	)
	close.pressed.connect(close_choice)
	choice_overlay.hide()

func open_choice(heading: String, hint: String, options: Array, selection: int, callback: Callable) -> void:
	choice_title.text = heading
	choice_hint.text = hint
	choice_selected = callback
	choice_list.clear()
	for option: String in options:
		choice_list.add_item(option)
	choice_list.select(selection)
	choice_overlay.show()
	choice_list.grab_focus()
	choice_list.ensure_current_is_visible()

func close_choice() -> void:
	choice_overlay.hide()
	choice_selected = Callable()

func _confirm_choice(index: int) -> void:
	var selected := choice_selected
	close_choice()
	if selected.is_valid():
		selected.call(index)

func _build_radio_card() -> void:
	radio_card = frame(gameplay, Rect2(576, 22, 312, 0), INK, Color("72d7d8"), 10, 2)
	radio_title=label(radio_card, "97.3  THE DRAFT", Rect2(12, 7, 286, 22), 15, Color("9de8e6"))
	frame(radio_card, Rect2(12, 31, 288, 2), Color("433450"), Color.TRANSPARENT, 0, 0)
	radio_progress = frame(radio_card, Rect2(12, 31, 288, 2), Color.WHITE, Color.TRANSPARENT, 0, 0)
	radio_copy = label(radio_card, "", Rect2(12, 40, 288, 0), 15, CREAM)
	radio_copy.remove_theme_font_override("font")
	radio_copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	radio_card.hide()
	radio_speaker=Press.text(radio_card,"",Rect2(204,5,96,24),13,GOLD,false,HORIZONTAL_ALIGNMENT_RIGHT)
	radio_title.add_theme_font_override("font",preload("res://scripts/air_type.gd").BOLD)
	radio_title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	radio_title.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS

func show_radio(words: String, duration: float) -> void:
	live_caption=false
	radio_title.size.x=286.
	radio_title.add_theme_font_size_override("font_size",15)
	radio_title.text=story_owner.radio.station_name()
	radio_speaker.text=""
	_radio_words(words,TEAL)
	radio_duration = maxf(duration, float(words.length()) / 27.0)
	radio_remaining = radio_duration
	radio_progress.size.x = radio_copy.size.x

func _radio_words(words:String,accent:Color)->void:
	radio_title.add_theme_color_override("font_color",accent)
	radio_progress.self_modulate=accent
	radio_copy.text = words
	var lines := radio_copy.get_line_count()
	radio_copy.size.y = lines * radio_copy.get_line_height() + maxi(0, lines - 1) * radio_copy.get_theme_constant("line_spacing")
	radio_card.size.y = radio_copy.position.y + radio_copy.size.y + 11
	radio_card.show()
	story_owner.banner.position.y = maxf(132.0,radio_card.position.y+radio_card.size.y+8.0)

func transcript(program:String,speaker:String,words:String,fraction:float,interactive:bool)->void:
	if not live_caption or radio_copy.text!=words or radio_speaker.text!=speaker:
		live_caption=true
		radio_title.size.x=222.
		radio_title.text="97.3   "+program.to_upper()
		preload("res://scripts/air_type.gd").fit(radio_title,15,217.)
		radio_speaker.text=speaker
		_radio_words(words,GOLD if interactive else TEAL)
	radio_duration=1.
	radio_remaining=clampf(fraction,.001,1.)
	radio_progress.size.x=radio_copy.size.x*radio_remaining

func hide_transcript()->void:
	if not live_caption:return
	live_caption=false
	clear_radio()

func clear_radio()->void:
	live_caption=false
	radio_remaining=.0
	radio_card.hide()
	story_owner.banner.position.y=132.0

func tick_radio(delta: float) -> void:
	if live_caption or radio_remaining <= 0.0:
		return
	radio_remaining = maxf(0.0, radio_remaining - delta)
	radio_progress.size.x = radio_copy.size.x * (radio_remaining / radio_duration)
	if radio_remaining <= 0.0:
		clear_radio()

func _build_receipt() -> void:
	receipt_card = frame(gameplay, Rect2(700, 275, 348, 218), CREAM, INK, 8, 3)
	label(receipt_card, "SLIDER PALACE", Rect2(18, 13, 312, 28), 20, INK)
	frame(receipt_card, Rect2(18, 48, 312, 2), PURPLE, Color.TRANSPARENT, 0, 0)
	receipt_item = label(receipt_card, "", Rect2(18, 57, 312, 26), 17, INK)
	receipt_note = label(receipt_card, "", Rect2(18, 91, 312, 66), 14, INK)
	receipt_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	frame(receipt_card, Rect2(18, 165, 312, 2), PURPLE, Color.TRANSPARENT, 0, 0)
	receipt_total = label(receipt_card, "", Rect2(18, 177, 312, 25), 15, INK)
	receipt_card.hide()

func show_receipt(store: int, item: String, note: String, bonus: int) -> void:
	if receipt_timer != null:
		receipt_timer.kill()
	receipt_item.text = "%02d  /  %s" % [store, item]
	receipt_note.text = note
	receipt_total.text = "GAS TANK 100%%    +%d POINTS" % bonus if bonus > 0 else "GAS TANK 100%    REORDER"
	receipt_card.show()
	receipt_timer = receipt_card.create_tween()
	receipt_timer.tween_interval(5.0)
	receipt_timer.tween_callback(receipt_card.hide)

func _build_title(game: Node3D) -> void:
	add_child(title_screen)
	title_screen.setup(game)

func _enable_menu_focus(buttons: Array[Button]) -> void:
	var focus_ring := style(Color.TRANSPARENT, Press.ACID, 2, 3)
	focus_ring.skew = Vector2(-0.20,0)
	focus_ring.set_expand_margin_all(4)
	for item in buttons:
		item.focus_mode = Control.FOCUS_ALL
		item.add_theme_stylebox_override("focus", focus_ring)

func _menu_button(parent: Control, words: String, shortcut: String, at: Vector2, tint: Color) -> Button:
	var button := Button.new()
	button.position = at
	button.size = Vector2(379, 52)
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var normal := style(tint, INK, 2, 3)
	normal.skew = Vector2(-0.20,0)
	normal.shadow_color = Color("130b20bc")
	normal.shadow_size = 4
	normal.shadow_offset = Vector2(3, 4)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("disabled",normal)
	var over := style(LIME, INK, 2, 3)
	over.skew = normal.skew
	button.add_theme_stylebox_override("hover", over)
	var down := style(Color("bde042"), INK, 2, 3)
	down.skew = normal.skew
	button.add_theme_stylebox_override("pressed", down)
	parent.add_child(button)
	var caption := Press.text(button, words, Rect2(20, 0, 230, 52), 24, INK)
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var hint := Press.text(button, shortcut, Rect2(231, 0, 124, 52), 12, INK,false)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return button

func show_loading() -> void:
	settings_panel.hide()
	pause_screen.hide()
	gameplay.hide()
	title_screen.wait_for_scene()

func show_menu() -> void:
	title_screen.present()

func set_mode(story: bool, driving: bool, passenger: bool, heat: float) -> void:
	var slots:=int(heat>0.)+int(driving and passenger)
	cash_card.position=Vector2(1091-5*slots,100+32*slots)
	meter_labels[1].get_parent().visible = heat > 0.0
	meter_labels[2].get_parent().visible = driving and passenger
	meter_labels[2].get_parent().position = Vector2(1028,132) if heat > 0.0 else Vector2(1033,100)
	if story:
		hot_box_badge.hide()

var burritos:=preload("res://scripts/burrito_meter.gd").new()

func _meter(bounds: Rect2, tint: Color, count: int) -> void:
	var card := Press.card(gameplay,bounds)
	Press.strip(card,Rect2(Vector2.ZERO,bounds.size),Color("100e24df"),8)
	meter_labels.append(Press.text(card, "", Rect2(16,-1,88,29),14,tint,false))
	var segments: Array[Panel] = []
	var step := 100.0/maxi(1,count)
	for i in count:
		var segment := frame(card,Rect2(96.0+step*i,9,step-2,11),Color("4b4161"),Color.TRANSPARENT,1,0)
		var gauge := style(tint,tint.darkened(0.25),1,0)
		gauge.skew = Vector2(-0.24,0)
		var empty := segment.get_theme_stylebox("panel") as StyleBoxFlat
		empty.skew = gauge.skew
		segment.set_meta("filled",gauge)
		segment.set_meta("empty",segment.get_theme_stylebox("panel"))
		segments.append(segment)
	meter_segments.append(segments)

func update_stats(score: int, best: int, combo: int, gas: float, heat: float, cabin: float) -> void:
	score_label.text = "%06d" % score
	record_label.text = "%06d" % best
	if score != previous_score:
		previous_score = score
		score_label.pivot_offset = Vector2(52,26)
		score_label.scale = Vector2.ONE*1.13
		score_label.create_tween().tween_property(score_label,"scale",Vector2.ONE,0.21)
	combo_label.get_parent().visible = combo > 1
	combo_label.text = "COMBO ×%d" % combo
	var boosting:bool=story_owner.runner.burst>.0 and not story_owner.current_car
	meter_labels[0].text = ("JET  %d%%" if boosting else "GAS  %d%%") % int(gas)
	meter_labels[0].modulate = Color("ff817c") if gas < 16.0 else Color.WHITE
	var smell:int=story_owner.pursuit.rating(heat)
	meter_labels[1].text = "FART  %d/5" % smell if smell>0 else "RUMOUR"
	burritos.set_level(smell,story_owner.pursuit.outside)
	meter_labels[2].text = "CAB  %d%%" % int(cabin)
	_fill(0, ceili(gas * 0.08))
	_fill(2, ceili(cabin * 0.08))

func _fill(index: int, count: int) -> void:
	var segments: Array = meter_segments[index]
	for i in segments.size():
		var segment: Panel = segments[i]
		var appearance: StyleBox = segment.get_meta("filled" if i < count else "empty")
		if segment.get_theme_stylebox("panel") != appearance:
			segment.add_theme_stylebox_override("panel", appearance)

func frame(parent: Node, bounds: Rect2, fill: Color, edge: Color, radius := 10, border := 2) -> Panel:
	var panel := Panel.new()
	panel.position = bounds.position
	panel.size = bounds.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", style(fill, edge, radius, border))
	parent.add_child(panel)
	return panel

func label(parent: Node, words: String, bounds: Rect2, size: int, tint: Color) -> Label:
	var item := Label.new()
	item.text = words
	item.position = bounds.position
	item.size = bounds.size
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.add_theme_font_override("font", display_font)
	item.add_theme_font_size_override("font_size", size)
	item.add_theme_color_override("font_color", tint)
	parent.add_child(item)
	return item

func style(fill: Color, edge: Color, radius: int, border: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(border)
	box.set_corner_radius_all(radius)
	return box
