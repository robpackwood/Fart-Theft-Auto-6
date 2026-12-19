extends "res://scripts/record_art.gd"

const Peaks:=preload("res://scripts/record_peaks.gd")

const CENTER:=HORIZONTAL_ALIGNMENT_CENTER
const RIGHT:=HORIZONTAL_ALIGNMENT_RIGHT
const PREV:=Rect2(49,119,56,68)
const NEXT:=Rect2(578,119,56,68)
const TABLE:=Rect2(49,209,585,364)
const WAVE:=Rect2(689,441,535,69)
const PLAY:=Rect2(688,587,177,53)
const ALL:=Rect2(878,587,158,53)
const TUNE:=Rect2(1048,587,178,53)
const EXIT:=Rect2(1143,40,84,48)
const STATIONS:=Rect2(49,587,231,53)
const COLUMNS:=4
const PAGE:=7
const ROW:=52
var g:Node3D
var player:=AudioStreamPlayer.new()
var focus:Control
var station:=1
var cursor:=0
var top:=0
var hover:=-1
var active:=-1
var needle:=.0
var halted:=false
var random_order:=false
var order:Array[int]=[]
var pad:=false
var latch:=false
var browsing:=false
var highlighted:=0
var stick_axis:=-1
var total:=0
var elapsed:=.0
var played:=.0
var error:=""

var active_time:=.0
var duration:=0.

func setup(game:Node3D)->void:
	g=game
	name="RecordLibrary"
	mouse_filter=MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(player)
	player.finished.connect(next_track)
	for row:Array in Crate.SONGS:total+=row[4]
	hide()

func open()->void:
	if visible:return
	focus=get_viewport().gui_get_focus_owner()
	if is_instance_valid(focus):focus.release_focus()
	g.campaign.phone.recording.stop()
	g.sound.voices.mail.stop()
	pad=g.using_pad
	browsing=false
	stick_axis=-1
	halted=false
	hover=-1
	latch=false
	error=""
	played=.0
	spin=.0
	random_order=false
	if g.radio.station>0 and g.radio.enabled:
		station=g.radio.station
		cursor=g.radio.indices[station-1]
	_align()
	show()
	queue_redraw()

func close()->void:
	browsing=false
	player.stop()
	player.stream=null
	active=-1
	needle=.0
	order.clear()
	hide()
	if is_instance_valid(focus) and focus.is_visible_in_tree():focus.grab_focus()
	focus=null

func tracks()->Array:return FM.TRACKS[station-1]
func chosen()->int:return tracks()[cursor]

func _align()->void:
	top=clampi(top,maxi(0,cursor+1-PAGE),mini(cursor,maxi(0,tracks().size()-PAGE)))
	queue_redraw()

func _station(step:int)->void:
	station=1+posmod(station-1+step,FM.TRACKS.size())
	cursor=0
	_align()

func _focus(id:int)->void:
	station=Crate.SONGS[id][6]
	cursor=tracks().find(id)
	_align()

func _choose(step:int)->void:
	cursor=posmod(cursor+step,tracks().size())
	_align()

func _after(id:int)->int:
	var index:int=Crate.SONGS[id][6]-1
	var list:Array=FM.TRACKS[index]
	return list[(list.find(id)+1)%list.size()]

func _deal()->void:
	order.clear()
	for id in Crate.SONGS.size():
		if id!=active:order.append(id)
	order.shuffle()

func next_track()->void:
	if active<0:return
	var id:=_after(active)
	if random_order:
		if order.is_empty():_deal()
		id=order.pop_back()
	_focus(id)
	_put(id)

func _put(id:int,start:=.0)->void:
	player.stop()
	player.stream=null
	halted=false
	active=id
	duration=Crate.seconds(id)
	played=clampf(start,.0,maxf(.0,duration-.1))
	needle=played
	active_time=.0
	error=""
	queue_redraw()

func listen()->void:
	if not g.game_interface.theme_on:
		g.game_interface._toggle_music()
		var panel:Control=g.game_interface.settings_panel
		if panel.visible and panel.page in ["settings","music"]:
			var i:=0 if panel.page=="music" else 1
			panel.buttons[i].get_child(1).text="ON"
	if active==chosen():
		halted=not halted
		player.stream_paused=halted
	else:
		_put(chosen())
		if random_order:_deal()
	queue_redraw()

func seek(ratio:float)->void:
	if active<0:return
	played=clampf(ratio*duration,.0,duration-.15)
	needle=played
	if player.stream:
		if halted:
			player.stop()
			player.stream=null
		else:player.seek(needle)
	queue_redraw()

func shuffle()->void:
	if active<0:
		_focus(randi_range(0,Crate.SONGS.size()-1))
		listen()
	random_order=not random_order
	if random_order:_deal()
	queue_redraw()

func tune()->void:
	if not g.running:return
	if not g.game_interface.theme_on:
		error="Enable music first to use the car radio."
		queue_redraw()
		return
	var id:=chosen()
	var radio:Node=g.radio
	var ix:=station-1
	radio.master.stop()
	radio._release(ix,false)
	radio.rotations[ix].clear()
	radio.requested=g.current_car==null
	radio.indices[ix]=cursor
	radio.needles[ix]=played if id==active else .0
	radio.enabled=true
	radio.station=station
	radio.pool.warm(id)
	close()
	if g.campaign.phone.visible:g.campaign.close_phone()
	if g.stores.home.here:
		g.stores.home.listening=true
		g.stores.home._say("Now playing    /    "+Crate.SONGS[id][1],2.32)
	elif g.current_car:radio._now_playing(g)
	else:g.message("CAR RADIO    /    "+radio.station_name()+"\n"+Crate.SONGS[id][1]+"   •   Next time you drive",3.1)

func _process(dt:float)->void:
	if not visible:return
	if active>=0 and not halted and g.game_interface.theme_on and error=="":
		if not player.stream:
			var loaded:AudioStream=g.radio.pool.fetch(active)
			if loaded:
				player.stream=loaded
				player.volume_db=volume()
				player.stream_paused=false
				player.play(needle)
				duration=loaded.get_length()
			elif g.radio.pool.errors.has(active):
				error="Recording unavailable. Choose another track."
		if player.playing:
			active_time+=dt
			played=clampf(player.get_playback_position(),.0,duration)
			spin=fposmod(spin+dt*PI*.85,TAU)
			if active_time>.45:
				var id:int=order.back() if random_order and not order.is_empty() else _after(active)
				g.radio.pool.warm(id)
	elapsed+=dt
	if elapsed>1./30.:
		elapsed=.0
		queue_redraw()

func volume()->float:
	return -10.5+Crate.trim(active)+linear_to_db(g.game_interface.theme_player.volume)

func _guide(enable:bool)->void:
	browsing=enable
	highlighted=station-1
	hover=-1
	stick_axis=-1
	latch=false
	mouse_default_cursor_shape=CURSOR_ARROW
	queue_redraw()

func _select_station()->void:
	if highlighted+1!=station:
		station=highlighted+1
		cursor=0
		top=0
		if active>=0 and Crate.SONGS[active][6]==station:
			cursor=tracks().find(active)
		_align()
	_guide(false)

func _card(i:int)->Rect2:
	return Rect2(49.+297.*(i%COLUMNS),112.+109.*floorf(float(i)/COLUMNS),286.,99.)

func _move_guide(step:int)->void:
	highlighted=posmod(highlighted+step,FM.TRACKS.size())
	hover=-1
	queue_redraw()

func _guide_input(event:InputEvent)->void:
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		var pos:Vector2=event.position
		hover=6 if EXIT.has_point(pos) else -1
		for i in FM.TRACKS.size():
			if _card(i).has_point(pos):
				highlighted=i
				hover=10+i
				break
		mouse_default_cursor_shape=CURSOR_POINTING_HAND if hover>=0 else CURSOR_ARROW
		if event is InputEventMouseButton and event.pressed:
			if event.button_index==MOUSE_BUTTON_RIGHT:_guide(false)
			elif event.button_index==MOUSE_BUTTON_LEFT:
				if hover==6:_guide(false)
				elif hover>=10:_select_station()
		queue_redraw()
		return
	if event is InputEventJoypadMotion:
		if event.axis not in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:return
		if event.axis==stick_axis and absf(event.axis_value)<.27:stick_axis=-1
		if stick_axis<0 and absf(event.axis_value)>.68:
			_move_guide(signi(roundi(event.axis_value))*(1 if event.axis==JOY_AXIS_LEFT_X else COLUMNS))
			stick_axis=event.axis
		return
	var key:int=event.keycode if event is InputEventKey and event.pressed else -1
	var btn:int=event.button_index if event is InputEventJoypadButton and event.pressed else -1
	if event is InputEventKey and event.echo and key not in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:return
	if key in [KEY_F,KEY_ESCAPE,KEY_TAB,KEY_M] or btn in [JOY_BUTTON_START,JOY_BUTTON_B,JOY_BUTTON_BACK]:_guide(false)
	elif key in [KEY_LEFT,KEY_A] or btn in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_LEFT_SHOULDER]:_move_guide(-1)
	elif key in [KEY_RIGHT,KEY_D] or btn in [JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_RIGHT_SHOULDER]:_move_guide(1)
	elif key in [KEY_UP,KEY_W] or btn==JOY_BUTTON_DPAD_UP:_move_guide(-COLUMNS)
	elif key in [KEY_DOWN,KEY_S] or btn==JOY_BUTTON_DPAD_DOWN:_move_guide(COLUMNS)
	elif key in [KEY_ENTER,KEY_SPACE,KEY_KP_ENTER] or btn==JOY_BUTTON_A:_select_station()

func _hit(p:Vector2)->int:
	if STATIONS.has_point(p) or Rect2(105,119,473,68).has_point(p):return 7
	for i in 7:
		var r:Rect2=[PREV,NEXT,WAVE,PLAY,ALL,TUNE,EXIT][i]
		if r.has_point(p):return i
	if TABLE.has_point(p):
		var n:=floori((p.y-TABLE.position.y)/ROW)+top
		if n<tracks().size():return n+10
	return -1

func handle(event:InputEvent)->void:
	pad=g.using_pad
	if browsing:
		_guide_input(event)
		return
	if event is InputEventMouseMotion or (event is InputEventMouseButton and event.pressed):
		var p:Vector2=event.position
		hover=_hit(p)
		mouse_default_cursor_shape=CURSOR_POINTING_HAND if hover>=0 else CURSOR_ARROW
		if event is InputEventMouseButton:
			if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:_choose(1)
			elif event.button_index==MOUSE_BUTTON_WHEEL_UP:_choose(-1)
			elif event.button_index==MOUSE_BUTTON_RIGHT:close()
			elif event.button_index==MOUSE_BUTTON_LEFT:
				match hover:
					0:_station(-1)
					1:_station(1)
					2:seek((p.x-WAVE.position.x)/WAVE.size.x)
					3:listen()
					4:shuffle()
					5:tune()
					6:close()
					7:_guide(true)
					_:
						if hover>=10:
							cursor=hover-10
							listen()
		queue_redraw()
		return
	if event is InputEventJoypadMotion:
		if event.axis!=JOY_AXIS_LEFT_Y:return
		if absf(event.axis_value)<.21:latch=false
		if not latch and absf(event.axis_value)>.64:
			_choose(signi(roundi(event.axis_value)))
			latch=true
		return
	var key:int=event.keycode if event is InputEventKey and event.pressed else -1
	var btn:int=event.button_index if event is InputEventJoypadButton and event.pressed else -1
	if event is InputEventKey and event.echo and key not in [KEY_UP,KEY_DOWN]:return
	if key<0 and btn<0:return
	if key in [KEY_TAB,KEY_ESCAPE,KEY_M] or btn in [JOY_BUTTON_B,JOY_BUTTON_BACK]:close()
	elif key==KEY_F or btn==JOY_BUTTON_START:_guide(true)
	elif key in [KEY_LEFT,KEY_Q,KEY_A] or btn in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_DPAD_LEFT]:_station(-1)
	elif key in [KEY_RIGHT,KEY_E,KEY_D] or btn in [JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_DPAD_RIGHT]:_station(1)
	elif key in [KEY_DOWN,KEY_S] or btn==JOY_BUTTON_DPAD_DOWN:_choose(1)
	elif key in [KEY_UP,KEY_W] or btn==JOY_BUTTON_DPAD_UP:_choose(-1)
	elif key in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER] or btn==JOY_BUTTON_A:listen()
	elif key==KEY_X or btn==JOY_BUTTON_X:shuffle()
	elif key==KEY_T or btn==JOY_BUTTON_Y:tune()
	elif key==KEY_PERIOD or btn==JOY_BUTTON_RIGHT_STICK:next_track()
	elif key==KEY_PAGEUP or btn==JOY_BUTTON_LEFT_STICK:
		if active>=0:_focus(active)
	queue_redraw()

func _stamp(secs:float)->String:
	var t:=maxi(0,floori(secs))
	return "%d:%02d"%[t/60,t%60]

func _arrow(r:Rect2,dir:int,over:bool)->void:
	_panel(r,PAPER if over else SLATE)
	var p:=r.get_center()
	draw_polyline(PackedVector2Array([p+Vector2(-6*dir,-11),p+Vector2(6*dir,0),p+Vector2(-6*dir,11)]),INK if over else PAPER,3.,true)

func _list()->void:
	var accent:Color=FM.INK[station]
	_arrow(PREV,-1,hover==0)
	_arrow(NEXT,1,hover==1)
	_label(131,143,412,FM.FREQUENCIES[station]+" FM      /      "+FM.GENRES[station].to_upper(),19,accent,T.NARROW,CENTER)
	_label(122,184,439,FM.TITLES[station],45,PAPER,T.HEAD,CENTER)
	for i in mini(PAGE,tracks().size()-top):
		var ix:=top+i
		var song:int=tracks()[ix]
		var box:=Rect2(49,209.+i*ROW,585,48.)
		var selected:=ix==cursor
		var fg:=INK if selected else PAPER
		var dim:=Color("2d3950") if selected else MUTED
		if selected:_panel(box,accent)
		elif hover==ix+10:_panel(box,SLATE)
		var y:=box.position.y+31
		if active==song:
			for j in 4:
				var h:=7.+14.*absf(sin((j+1)*.71+spin*4.))
				draw_rect(Rect2(64.+5.*j,y-h*.5-7,3,h),INK if selected else accent)
		else:_label(61,y,35,"%02d"%(ix+1),18,dim,T.NARROW)
		_label(97,y,282,Crate.SONGS[song][1],21,fg)
		_label(392,y,150,Crate.SONGS[song][2],16,dim,T.BODY)
		_label(555,y,58,_stamp(Crate.seconds(song)),18,dim,T.BOLD,RIGHT)
	if tracks().size()>PAGE:
		var h:=TABLE.size.y*PAGE/tracks().size()
		_panel(Rect2(642,209.,4,TABLE.size.y),SLATE,2)
		_panel(Rect2(642,209+(TABLE.size.y-h)*top/(tracks().size()-PAGE),4,h),accent,2)
	_panel(STATIONS,PAPER if hover==7 else SLATE)
	_label(49,621,231,("[Start]" if pad else "[F]")+"   All stations",19,INK if hover==7 else PAPER,T.BOLD,CENTER)
	_label(295,621,101,"%02d   /   %02d"%[station,FM.TRACKS.size()],19,MUTED,T.NARROW,CENTER)
	var pitch:=230./FM.TRACKS.size()
	for i in FM.TRACKS.size():
		var x:=401.+i*pitch
		_panel(Rect2(x,604 if station==i+1 else 609,pitch-3,18 if station==i+1 else 8),FM.INK[i+1] if station==i+1 else SLATE,3)

func _guide_panel()->void:
	_label(49,76,455,"GAS CITY FM",52,PAPER,T.HEAD)
	var home:int=Crate.SONGS[active][6] if active>=0 else 0
	var head:="%d MUSIC STATIONS    /    %d TRACKS"%[FM.TRACKS.size(),Crate.SONGS.size()]
	if home>0:head=("PAUSED   /   " if halted else "PLAYING   /   ")+Crate.SONGS[active][1]
	_label(354,71,747,head,21,FM.INK[home],T.NARROW)
	_panel(EXIT,PAPER if hover==6 else SLATE)
	_label(1143,71,84,"[B]  Back" if pad else "Esc   ×",18,INK if hover==6 else PAPER,T.BOLD,CENTER)
	for i in FM.TRACKS.size():
		var box:=_card(i)
		var pos:=box.position
		var x:=pos.x
		var y:=pos.y
		var accent:Color=FM.INK[i+1]
		var on:=i==highlighted
		var text:=INK if on else PAPER
		var accent_ink:=INK if on else accent
		var muted:=Color("203145") if on else MUTED
		_panel(box,accent if on else SLATE,10)
		var badge:=pos+Vector2(246,47)
		# A small record on its sleeve. The highlighted disc marks the
		# current listening station, independent of the browsing cursor.
		draw_circle(badge,28.,Color("0a1221"),true,-1.,true)
		for ring in [16.,20.,24.]:
			draw_arc(badge,ring,PI*.79,PI*1.68,22,Color(accent,.36),1.4,true)
			draw_arc(badge,ring,PI*.04,PI*.51,16,Color(accent,.26),1.4,true)
		draw_circle(badge,11.5,accent,true,-1.,true)
		draw_circle(badge,3.,INK,true,-1.,true)
		if home==i+1:
			draw_arc(badge,31.5,spin,spin+PI*1.4,36,accent_ink,3.,true)
		_label(x+15,y+24,96,FM.FREQUENCIES[i+1]+"   FM",17,accent_ink,T.NARROW)
		_label(x+102,y+24,96,"%d TRACKS"%FM.TRACKS[i].size(),15,muted,T.NARROW)
		_label(x+13,y+59,192,FM.TITLES[i+1],32,text,T.HEAD)
		_label(x+14,y+84,215,FM.GENRES[i+1],17,muted,T.BODY)
	_label(49,697,1178,"D-pad   Select station      A   Browse tracks      B   Back" if pad else "Arrows   Select station      Enter   Browse tracks      Esc   Back",18,MUTED,T.BOLD,CENTER)

func _credit(id:int)->void:
	var row:Array=Crate.SONGS[id]
	var note:=""
	var who:String=row[2]
	match row[5]:
		"BY":
			who+=" (incompetech.com)"
			note="Licensed under Creative Commons: By Attribution 4.0"
		"CC0":note="Creative Commons Zero 1.0    /    OpenGameArt.org"
		"PD":note="Public domain in the US    /    Wikimedia Commons"
	var address:="creativecommons.org/licenses/by/4.0/" if row[5]=="BY" else "Full recording sources in ART-CREDITS.txt"
	_label(688,427,529,who,23,MUTED)
	_label(690,535,546,note,17,MUTED,T.BODY)
	_label(690,557,546,address,17,MUTED,T.BODY)

func _catalog()->void:
	var id:=chosen() if active<0 else active
	var row:Array=Crate.SONGS[id]
	var accent:Color=FM.INK[row[6]]
	_record(id,accent)
	var progress:=.0 if active<0 else played/maxf(.01,duration)
	var title:="SELECTED" if active<0 else "PAUSED" if halted else "LOADING" if not player.stream else "ON DECK"
	if error!="":title=error
	elif random_order:title+="     /     SHUFFLE ALL"
	_label(688,347,361,title,18,accent,T.NARROW)
	_label(1043,347,182,_stamp(played)+"   /   "+_stamp(Crate.seconds(id)),17,MUTED,T.BOLD,RIGHT)
	_label(686,398,541,row[1],48,PAPER,T.HEAD)
	_credit(id)
	var samples:String=Peaks.LEVELS[id]
	for i in 120:
		var v:=maxi(Peaks.KEY.find(samples[i*2]),Peaks.KEY.find(samples[i*2+1]))
		var x:=WAVE.position.x+i*WAVE.size.x/120.
		var half:=1.+.682*v
		draw_rect(Rect2(x,475-half,2.8,2.*half),accent if i<progress*120. else (MUTED if hover==2 else Color("495d79")))
	if active>=0:draw_rect(Rect2(688+WAVE.size.x*progress,447,2,58),PAPER)
	var listen_label:="Pause" if active==chosen() and not halted else "Play"
	if not g.game_interface.theme_on:listen_label="Music on"
	_panel(PLAY,PAPER if hover==3 else accent)
	_label(PLAY.position.x,621,PLAY.size.x,("[A]   " if pad else "[Enter]   ")+listen_label,19,INK,T.BOLD,CENTER)
	_panel(ALL,PAPER if hover==4 else (accent if random_order else SLATE))
	_label(ALL.position.x,621,ALL.size.x,"[X]   Shuffle",19,INK if random_order or hover==4 else PAPER,T.BOLD,CENTER)
	if g.running:
		_panel(TUNE,PAPER if hover==5 else SLATE)
		_label(TUNE.position.x,621,TUNE.size.x,("[Y]" if pad else "[T]")+("   Stereo" if g.stores.home.here else "   Set car FM"),19,INK if hover==5 else PAPER,T.BOLD,CENTER)

func _draw()->void:
	if not g:return
	draw_rect(Rect2(-10,-10,1300,740),Color("070e1cfc"))
	if browsing:
		_guide_panel()
		return
	_label(49,76,445,"GAS CITY RECORDS",50,PAPER,T.HEAD)
	_label(470,72,519,"%d TRACKS      /      %d H %02d MIN      /      MUSIC CREDITS"%[Crate.SONGS.size(),total/3600000,(total/60000)%60],20,T.MINT,T.NARROW)
	_panel(EXIT,PAPER if hover==6 else SLATE)
	_label(1144,71,83,"[B]  Exit" if pad else "Esc   ×",18,INK if hover==6 else PAPER,T.BOLD,CENTER)
	_list()
	_catalog()
	draw_rect(Rect2(48,661,1179,1),SLATE)
	_label(48,697,1178,"L1 / R1   Stations      D-pad   Tracks      L3   Find playing      R3   Next song" if pad else "Left / Right   Stations        Up / Down   Tracks        Page Up   Find playing        Period   Next song        Click waveform   Seek",18,MUTED,T.BOLD,CENTER)
