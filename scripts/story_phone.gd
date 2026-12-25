extends Control

const Book:=preload("res://scripts/episodes.gd")
const Ending:=preload("res://scripts/airwaves_ending.gd")
const Mail:=preload("res://scripts/station_mail.gd")
const T:=preload("res://scripts/air_type.gd")
const INK:=T.INK
const SUN:=T.SUN
const PAPER:=T.PAPER
const MINT:=T.MINT
const CORAL:=T.CORAL
const MUTED:=Color("acbed3")
const DIM:=Color("8094ae")
const VIOLET:=Color("ceb0ff")
const PLUM:=Color("332846")
const COLOURS:={"FLO":MINT,"LEN":SUN,"DOT":Color("ff947a"),"BARRY":VIOLET,"JULES":Color("ff9ccc")}
const TABS:=["Jobs","Races","Inbox"]
const LINES:=6
const BAR_X:=574
const BAR_W:=624
const CLOSE:=Rect2(1156,50,44,44)
const LIST:=Rect2(95,186,389,438)
const PASTE:=Rect2(94,627,178,42)
var squeezed:=""
var until:=0
const LISTEN:=Rect2(286,627,114,42)
const TAB_RECT:=Rect2(97,125,384,47)
const ACTION_RECT:=Rect2(574,546,625,57)

const Mix:=preload("res://scripts/single_audio.gd")
var recording:=Mix.new()
var playhead:=-1
var owner_story:Node
const Log:=preload("res://scripts/story_log.gd")
var logbook:Log
var tab:=0
var items:Array=[]
var at:=0
var top:=0
var action:=-1
var buttons:Array=[]
var hover:=-1
var held:=false
var held_axis:=-1
var pad:=false
var notified:=""
var switching:=false

func build(director:Node)->void:
	owner_story=director
	logbook=director.logbook
	name="StoryPhone"
	add_child(recording)
	hidden.connect(recording.stop)
	owner_story.g.sound.voices.mail.finished.connect(queue_redraw)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	hide()

func show_phone(job:="",inbox:=false)->void:
	pad=owner_story.g.using_pad
	squeezed=""
	until=0
	held=false
	notified=""
	var id:String=job if job!="" else logbook.tracked
	if id=="":id=Book.recommend(logbook.done)
	_select_tab(2 if inbox else 0,id)
	show()
	modulate.a=.0
	create_tween().tween_property(self,"modulate:a",1.,.115)

func current()->String:
	return items[at] if not items.is_empty() else ""

func _select_tab(n:int,select:="")->void:
	tab=posmod(n,3)
	top=0
	hover=-1
	match tab:
		0:items=logbook.offers(Book.ORDER)
		1:items=logbook.offers(Book.RIDES)
		2:
			items=logbook.messages.duplicate()
			items.reverse()
	var pos:=items.find(select)
	if pos<0 and tab!=2:
		pos=items.find(logbook.tracked)
		if pos<0:
			for i in items.size():
				if Book.unlocked(items[i],logbook.done) and not logbook.done.has(items[i]):
					pos=i
					break
	_choose(maxi(0,pos))

func _choose(n:int)->void:
	owner_story.g.sound.voices.mail.stop()
	recording.stop()
	switching=false
	action=-1
	hover=-1
	at=clampi(n,0,maxi(0,items.size()-1))
	top=clampi(top,at-LINES+1,at)
	if items.size()>=LINES:top=mini(top,items.size()-LINES)
	var id:=current()
	if id.is_empty():
		buttons=[["Back","back"]]
	elif tab==2:
		notified=id if not logbook.seen.has(id) else ""
		logbook.mark_seen(id)
		var linked:=Mail.link(id,logbook)
		buttons=[["View job","jump",linked]] if linked!="" else [["View jobs","jump",logbook.tracked]]
		if _single(id):buttons.push_front(["Play single","music"])
		if ResourceLoader.exists(owner_story.g.sound.voices.source(Mail.note(id)[3])):
			buttons.append(["Play message","voice"])
	elif not Book.unlocked(id,logbook.done):
		buttons=[["View unfinished job","jump",Book.recommend(logbook.done)]]
	elif logbook.active==id:
		buttons=[["Keep playing","back"],["Put on hold","hold"]]
	elif logbook.active!="":
		buttons=[["Switch job","switch"],["View active job","jump",logbook.active]]
	else:
		var verb:="Replay" if logbook.done.has(id) else "Resume" if logbook.steps.has(id) else "Start now"
		var pin:=["Untrack","untrack"] if id==logbook.tracked else ["Set GPS","pin"]
		buttons=[[verb,"go"],pin]
	queue_redraw()

func _single(id:String)->bool:
	return tab==2 and not logbook.record.is_empty() and id in ["signal","end"+str(logbook.choices.signal)]

func _process(dt:float)->void:
	if until>0 and Time.get_ticks_msec()>=until:
		squeezed=""
		until=0
		queue_redraw()
	if not visible or not recording.playing:return
	recording.run(dt)
	var stamp:=floori(recording.clock*Mix.Take.STEP)
	if playhead!=stamp or not recording.playing:
		playhead=stamp
		queue_redraw()

func _play()->void:
	if not _single(current()):return
	var ui:Control=owner_story.g.game_interface
	if recording.playing:recording.stop()
	elif ui.theme_on:
		owner_story.g.sound.voices.mail.stop()
		recording.release(.77*ui.theme_player.volume,logbook.record,true)
		playhead=0
	queue_redraw()

func _cancel()->void:
	if switching:_choose(at)
	elif action>=0:
		action=-1
		queue_redraw()
	else:owner_story.close_phone()

func _use(n:int)->void:
	if n<0 or n>=buttons.size():return
	var btn:Array=buttons[n]
	match btn[1]:
		"voice":
			var audio:Node=owner_story.g.sound.voices
			recording.stop()
			if audio.mail.playing:audio.mail.stop()
			else:audio.say(Mail.note(current())[3],true)
			queue_redraw()
		"music":_play()
		"back":owner_story.close_phone()
		"jump":_select_tab(0,btn[2])
		"hold":owner_story.hold()
		"switch":
			switching=true
			action=0
			hover=-1
			buttons=[["Start now","swap"],["Set GPS","swap_pin"],["Cancel","stay"]]
			queue_redraw()
		"stay":_choose(at)
		"swap","swap_pin":owner_story.switch_job(current(),btn[1]=="swap_pin")
		"go":owner_story.join(current())
		"pin":owner_story.track(current())
		"untrack":owner_story.track("")

func _move(x:int,y:int)->void:
	hover=-1
	if action>=0:
		if x!=0:action=posmod(action+x,buttons.size())
		if y!=0:
			if switching:_choose(at)
			else:action=-1
	elif y!=0 and not items.is_empty():
		_choose(posmod(at+y,items.size()))
	elif x!=0:_select_tab(tab+x)
	queue_redraw()

func _action_box(i:int)->Rect2:
	var w:=floorf((ACTION_RECT.size.x-12.*(buttons.size()-1))/buttons.size())
	return Rect2(ACTION_RECT.position+Vector2(i*(w+12.),0),Vector2(w,ACTION_RECT.size.y))

func _squeeze()->void:
	if until>Time.get_ticks_msec():return
	squeezed=owner_story.g.use_packet()
	until=Time.get_ticks_msec()+1300
	queue_redraw()

func _click(p:Vector2)->void:
	if PASTE.has_point(p):
		_squeeze()
		return
	if LISTEN.has_point(p):owner_story.music.open()
	elif CLOSE.has_point(p):
		owner_story.close_phone()
	elif TAB_RECT.has_point(p):
		_select_tab(floori((p.x-TAB_RECT.position.x)/128.))
	elif LIST.has_point(p):
		var row:=floori((p.y-LIST.position.y)/73.)+top
		if row<items.size():_choose(row)
	else:
		for i in buttons.size():
			if _action_box(i).has_point(p):
				_use(i)
				return

func handle(e:InputEvent)->void:
	if e is InputEventMouseMotion:
		var p:=get_local_mouse_position()
		var h:=-1
		for i in buttons.size():
			if _action_box(i).has_point(p):h=i
		if h!=hover:
			hover=h
			queue_redraw()
		mouse_default_cursor_shape=CURSOR_POINTING_HAND if h>=0 or CLOSE.has_point(p) or LIST.has_point(p) or TAB_RECT.has_point(p) or LISTEN.has_point(p) or PASTE.has_point(p) else CURSOR_ARROW
		return
	if e is InputEventMouseButton and e.pressed:
		match e.button_index:
			MOUSE_BUTTON_WHEEL_DOWN:_choose(at+1)
			MOUSE_BUTTON_WHEEL_UP:_choose(at-1)
			MOUSE_BUTTON_LEFT:_click(get_local_mouse_position())
			MOUSE_BUTTON_RIGHT:_cancel()
		return
	if pad!=owner_story.g.using_pad:
		pad=owner_story.g.using_pad
		queue_redraw()
	if e is InputEventJoypadMotion:
		if e.axis not in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:return
		if absf(e.axis_value)<.27 and held and e.axis==held_axis:held=false
		if absf(e.axis_value)>.72 and not held:
			held=true
			held_axis=e.axis
			var dir:=signi(roundi(e.axis_value))
			_move(dir,0) if e.axis==JOY_AXIS_LEFT_X else _move(0,dir)
		return
	var key:=-1
	var btn:=-1
	if e is InputEventKey and e.pressed:
		if e.echo and e.keycode not in [KEY_UP,KEY_DOWN,KEY_W,KEY_S]:return
		key=e.keycode
	elif e is InputEventJoypadButton and e.pressed:btn=e.button_index
	else:return
	if key==KEY_TAB or btn in [JOY_BUTTON_BACK,JOY_BUTTON_START]:owner_story.close_phone()
	elif key==KEY_ESCAPE or btn==JOY_BUTTON_B:_cancel()
	elif key==KEY_1 or btn==JOY_BUTTON_X:_squeeze()
	elif key==KEY_M or btn==JOY_BUTTON_Y:owner_story.music.open()
	elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] or btn==JOY_BUTTON_A:
		if action<0:
			action=0
			queue_redraw()
		else:_use(action)
	elif key in [KEY_UP,KEY_W] or btn==JOY_BUTTON_DPAD_UP:_move(0,-1)
	elif key in [KEY_DOWN,KEY_S] or btn==JOY_BUTTON_DPAD_DOWN:_move(0,1)
	elif key in [KEY_RIGHT,KEY_D] or btn==JOY_BUTTON_DPAD_RIGHT:_move(1,0)
	elif key in [KEY_LEFT,KEY_A] or btn==JOY_BUTTON_DPAD_LEFT:_move(-1,0)
	elif key==KEY_Q or btn==JOY_BUTTON_LEFT_SHOULDER:_select_tab(tab-1)
	elif key==KEY_E or btn==JOY_BUTTON_RIGHT_SHOULDER:_select_tab(tab+1)
	elif key==KEY_HOME:_choose(0)
	elif key==KEY_END:_choose(items.size()-1)
	elif key==KEY_PAGEUP:_choose(at-LINES)
	elif key==KEY_PAGEDOWN:_choose(at+LINES)

func _box(rect:Rect2,col:Color,r:=0,b:=0,edge:=Color.TRANSPARENT)->void:
	var skin:=StyleBoxFlat.new()
	skin.set_corner_radius_all(r)
	skin.bg_color=col
	skin.set_border_width_all(b)
	skin.border_color=edge
	draw_style_box(skin,rect)

func _word(x:float,y:float,w:float,txt:String,sz:int,col:=PAPER,font:Font=T.BODY,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	var length:=font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	if length>w:sz=floori(sz*w/length)
	draw_string(font,Vector2(x,y),txt,align,w,sz,col)

func _line(x:float,y:float,w:float,col:Color)->void:
	draw_rect(Rect2(x,y,w,1),col)

func _tick(at_pos:Vector2,col:Color,scale_by:=1.)->void:
	draw_polyline(PackedVector2Array([at_pos+Vector2(-7,0)*scale_by,at_pos+Vector2(-2,5)*scale_by,at_pos+Vector2(7,-5)*scale_by]),col,2.6*scale_by,true)

func _lock(p:Vector2,col:Color)->void:
	draw_arc(p+Vector2.UP*2,5,PI,TAU,12,col,1.9,true)
	_box(Rect2(p+Vector2(-7,-2),Vector2(14,10)),col,2)
	draw_circle(p+Vector2(0,2),1.4,INK)

func _mark(p:Vector2,col:Color)->void:
	draw_circle(p,8,col,false,2,true)
	draw_circle(p,3,col)
	draw_line(p+Vector2(0,8),p+Vector2(0,12),col,2,true)

func _bars(p:Vector2,col:Color,count:int)->void:
	for i in count:
		var a:=absf(sin(i*.785)*cos(i*.21))
		var h:=2.+11.*a
		draw_rect(Rect2(p.x+i*4,p.y-h,2,h*2.),col)

func _draw()->void:
	draw_rect(Rect2(-12,-12,1304,744),Color("070d1bcb"))
	_box(Rect2(537,22,703,676),Color("0b1121e8"),28,1,Color("788faf50"))
	_body()
	_details()
	_actions()

func _body()->void:
	_box(Rect2(61,28,457,680),Color("04081292"),52)
	for y in [113,189,253]:
		_box(Rect2(61,y,8,52 if y>150 else 32),Color("959fae"),3)
	_box(Rect2(510,177,8,86),Color("959fae"),3)
	_box(Rect2(65,12,449,696),Color("394355"),51,2,Color("adbbd1"))
	_box(Rect2(68,15,443,690),Color("03070e"),49,1,Color("172038"))
	_box(Rect2(77,24,425,672),Color("131e34"),41)
	_box(Rect2(227,35,124,27),Color("020610"),15)
	draw_circle(Vector2(332,48),6,Color("162032"))
	draw_circle(Vector2(333,47),2,Color("344770"))
	_word(113,57,100,"97.3 FM",16,PAPER,T.BOLD)
	for i in 4:_box(Rect2(404+i*5,53-i*3,3,4+i*3),PAPER,1)
	_box(Rect2(434,44,25,13),Color.TRANSPARENT,3,1,PAPER)
	_box(Rect2(436,46,17,9),MINT,2)
	_box(Rect2(460,48,2,5),PAPER,1)
	_box(Rect2(211,680,156,5),Color("e0e3e9"),3)
	_word(108,107,225,"AirMail",38,PAPER,T.BOLD)
	var n:int=logbook.unread()
	var tank:float=owner_story.g.gas
	_word(253,100,99,"%d%% GAS"%int(tank),17,MINT if tank>=owner_story.g.READY_GAS else SUN,T.BOLD,HORIZONTAL_ALIGNMENT_CENTER)
	_word(355,100,108,"$%d"%owner_story.g.wallet.balance,20,MINT,T.BOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	_box(TAB_RECT,Color("0b1325"),15)
	for i in TABS.size():
		var x:=97+i*128
		if i==tab:_box(Rect2(x+3,128,122,41),MINT,13)
		var name_text:String=TABS[i]
		var count_items:=n if i==2 else logbook.available_count(Book.ORDER if i==0 else Book.RIDES)
		if count_items>0:name_text+="  "+str(count_items)
		_word(x,155,128,name_text,19,INK if i==tab else MUTED,T.BOLD,HORIZONTAL_ALIGNMENT_CENTER)
	for row in mini(LINES,items.size()-top):
		_row(row+top,186+73*row)
	if items.size()>LINES:
		var h:=438.*LINES/items.size()
		_box(Rect2(488,187,3,436),Color("243450"),2)
		_box(Rect2(488,187+(436.-h)*top/(items.size()-LINES),3,h),MINT,2)
	var count:int=owner_story.g.wallet.packets
	_box(PASTE,Color("43312e") if count else Color("233453"),17)
	var juice:=(("[X]" if pad else "[1]")+"  Paste  ×%d"%count) if not squeezed else squeezed
	_word(99,655,168,juice,17 if juice.length()<18 else 14,SUN if count else MUTED,T.BOLD,HORIZONTAL_ALIGNMENT_CENTER)
	_box(LISTEN,Color("233453"),17)
	_word(286,655,114,"[Y]  Music" if pad else "[M]  Music",17,MINT,T.BOLD,HORIZONTAL_ALIGNMENT_CENTER)
	_word(401,656,80,"%02d   /   %02d"%[at+1,items.size()],16,MUTED,T.BOLD,HORIZONTAL_ALIGNMENT_RIGHT)

func _row(i:int,y:int)->void:
	var key:String=items[i]
	var sel:=at==i
	var col:=INK if sel else PAPER
	if sel:_box(Rect2(94,y,388,69),SUN,13)
	elif i+1!=at:_line(113,y+71,350,Color("2a3951"))
	var p:=Vector2(129,y+34)
	if tab==2:
		var msg:=Mail.note(key)
		var fresh:=not logbook.seen.has(key)
		_avatar(p,msg[0],20)
		_word(165,y+28,260,msg[0],16,col if sel else _colour(msg[0]),T.BOLD)
		_word(165,y+53,303,msg[1],20,col,T.BOLD)
		if fresh or key==notified:draw_circle(Vector2(455,y+22),5,CORAL)
		return
	var status:String=logbook.status(key)
	var active:=key==logbook.active
	var tracked:=key==logbook.tracked
	var ready:=status!="LOCKED"
	var done:bool=ready and logbook.done.has(key)
	var hue:=INK if sel else SUN if tracked else MINT if done else VIOLET if ready else DIM
	if not sel and not ready:col=MUTED
	if not ready:_lock(p,hue)
	elif active:_bars(p-Vector2(10,0),hue,6)
	elif tracked:_mark(p,hue)
	elif done:
		draw_circle(p,13,hue,false,1.6,true)
		_tick(p,hue,.9)
	else:_word(106,y+41,46,"%02d"%(Book.ORDER.find(key)+1),19,hue,T.NARROW,HORIZONTAL_ALIGNMENT_CENTER)
	_word(160,y+31,298,Book.title(key),22,col,T.BOLD)
	var meta:String=Book.INFO[key].type
	if tab==1 and logbook.best.has(key):meta=_time(logbook.best[key])
	if tracked and not active:status="TRACKED"
	_word(160,y+54,144,status,15,hue,T.BOLD)
	_word(307,y+54,151,meta,15,INK if sel else MUTED,T.BOLD,HORIZONTAL_ALIGNMENT_RIGHT)

func _colour(person:String)->Color:
	return COLOURS.get(person,MINT)

func _avatar(p:Vector2,person:String,r:int)->void:
	draw_circle(p,r,INK,true,-1,true)
	draw_circle(p,r-1,_colour(person),true,-1,true)
	_word(p.x-r,p.y+.41*r,2*r,person.left(1),int(r*1.26),INK,T.HEAD,HORIZONTAL_ALIGNMENT_CENTER)

func _time(ms:int)->String:
	return "%02d:%02d.%02d"%[floori(ms/60000.),floori(ms/1000.)%60,floori(ms/10.)%100]

func _details()->void:
	var id:=current()
	if id.is_empty():return
	var inbox:=tab==2
	var msg:=Mail.note(id)
	var locked:=not inbox and not Book.unlocked(id,logbook.done)
	var complete:=not locked and not inbox and logbook.done.has(id) and id!=logbook.active
	var job:Dictionary=Book.INFO.get(id,{})
	var status:String="MESSAGE" if inbox else logbook.status(id)
	var title:String=msg[1] if inbox else job.name
	var accent:=MINT if complete or inbox else MUTED if locked else SUN
	var sender:String=msg[0] if inbox else job.from
	var words:String=msg[3] if inbox else job.text
	if complete and id==Book.FINALE:
		words=Book.completion_text(logbook.done)
		if logbook.published():
			var points:=Ending.score(logbook.record,logbook.edition)
			var story:=Ending.story(points,logbook.choices.signal)
			words=story[1]+". "+story[3]
	var heading:=Book.completion_heading(logbook.done)
	if heading=="":
		var count:=Book.cleared(logbook.done)
		heading="DEAD AIR    /    FINALE READY" if count==Book.required() else "JOBS    %d / %d    •    FINALE LOCKED"%[count,Book.required()]
	_word(BAR_X,77,360,heading,19,MINT,T.BOLD)
	var n:int=logbook.done.size()
	var space:=minf(12.,210./Book.ORDER.size())
	for i in Book.ORDER.size():
		_box(Rect2(939+floorf(i*space),66,floorf(space)-2.,9),MINT if logbook.done.has(Book.ORDER[i]) and Book.unlocked(Book.ORDER[i],logbook.done) else Color("3c4963"),2)
	_box(CLOSE,Color("202d44"),22)
	for sign_x in [-1,1]:
		draw_line(Vector2(1178+8*sign_x,64),Vector2(1178-8*sign_x,80),PAPER,2,true)
	_word(BAR_X,157,BAR_W,title.to_upper(),68,PAPER,T.HEAD)
	_word(BAR_X,198,164,status,20,accent,T.BOLD)
	var info:="The Draft   /   97.3 FM" if inbox else "%s   /   %s"%[job.type,job.place]
	_word(BAR_X+174,198,450,info,19,MUTED,T.BODY,HORIZONTAL_ALIGNMENT_RIGHT)
	_line(BAR_X,218,BAR_W,Color("34435c"))
	if locked:
		_box(Rect2(575,254,60,60),Color("23304b"),30)
		_lock(Vector2(605,284),MUTED)
		_word(659,282,520,"Dead Air is the final broadcast",26,PAPER,T.BOLD)
		_word(659,315,520,Book.reason(id,logbook.done),22,SUN,T.BOLD)
		_word(659,362,518,"Clean jobs and studio timing shape your ending.",20,PAPER,T.BODY)
		_word(659,390,518,"Replays can improve your best results.",19,MUTED,T.BODY)
	else:
		_avatar(Vector2(602,270),sender,28)
		_word(651,259,330,sender,21,_colour(sender),T.BOLD)
		if not inbox and id in Book.PREP:
			var full:bool=owner_story.g.gas>=owner_story.g.READY_GAS
			var tip:String=("READY" if full else "FILL TO 65%")+"   /   "+Book.PREP[id].to_upper()
			_word(838,259,356,tip,17,MINT if full else SUN,T.BOLD,HORIZONTAL_ALIGNMENT_RIGHT)
		else:_bars(Vector2(1099,253),_colour(sender),24)
		draw_multiline_string(T.BODY,Vector2(651,292),words,HORIZONTAL_ALIGNMENT_LEFT,540,22,6,PAPER,TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND)
	_line(BAR_X,414,BAR_W,Color("34435c"))
	if switching:
		_word(BAR_X,450,BAR_W,"PUT ON HOLD AT LAST CHECKPOINT?",20,SUN,T.BOLD)
		_word(BAR_X,491,BAR_W,Book.title(logbook.active),32,PAPER,T.BOLD)
	elif _single(id):
		var track:Dictionary=logbook.record
		var title_key:String=Mix.TITLES[logbook.choices.signal]
		var head:="YOUR SINGLE    /    %d HITS    /    %d PERFECT"%[track.hits,track.perfect]
		if not owner_story.g.game_interface.theme_on:head="MUSIC IS OFF    /    ENABLE IT IN AUDIO SETTINGS"
		_word(BAR_X,450,BAR_W,head,17,MUTED,T.BOLD)
		_word(BAR_X,491,BAR_W-113,title_key,32,PAPER,T.BOLD)
		_word(1064,489,133,"0:%02d   /   1:01"%maxi(0,playhead) if recording.playing and playhead<60 else "1:0%d   /   1:01"%(playhead-60) if recording.playing else "1:01",19,MINT,T.BOLD,HORIZONTAL_ALIGNMENT_RIGHT)
		_line(BAR_X,509,BAR_W,Color("384764"))
		if recording.playing:_line(BAR_X,509,BAR_W*recording.clock/128.,MINT)
	elif inbox:
		var link:=Mail.link(id,logbook)
		var head:="RETURN TO JOBS" if link=="" else "LINKED JOB"
		_word(BAR_X,450,BAR_W,head,17,MUTED,T.BOLD)
		_word(BAR_X,491,BAR_W,"Dead Air    /    %d of %d complete"%[n,Book.ORDER.size()] if link=="" else Book.title(link),32,PAPER,T.BOLD)
	elif id=="dock" and not logbook.steps.has(id) and not complete:
		_evidence()
	elif locked:
		_word(BAR_X,450,BAR_W,"STILL TO PLAY",17,MUTED,T.BOLD)
		_word(BAR_X,489,BAR_W,Book.title(Book.recommend(logbook.done)),31,PAPER,T.BOLD)
	else:
		var count:int=job.steps.size()
		var step:int=logbook.step_for(id)
		var cap:="STAGE    %d / %d"%[step+1,count] if count>1 else "OBJECTIVE"
		var line:String=job.steps[step]
		if complete:
			cap="COMPLETIONS    %d"%logbook.done[id]
			line="All stages complete" if count>1 else "Job complete"
			if id in Book.TIPS:line=Book.SEATS[Book.TIPS.find(id)]+" secured"
			if logbook.best.has(id):line="Personal best    "+_time(logbook.best[id])
			if id==Book.FINALE:
				line=logbook.headline()
				if logbook.published():
					var score:=Ending.score(logbook.record,logbook.edition)
					cap="LAST RELEASE    %d / 100    •    %s"%[score,Ending.TIERS[Ending.tier(score)]]
		if id==Book.FINALE and not complete:
			var tally:=Ending.freeze(logbook.marks)
			cap="%d / %d CLEAN JOBS    •    FINAL MIX"%[tally.clean,tally.rated] if tally.rated else "FINAL MIX"
		_word(BAR_X,450,490,cap,17,MUTED,T.BOLD)
		if job.has("pay") and not complete and not logbook.done.has(id):
			_word(1070,450,129,"+$%d"%job.pay,20,MINT,T.BOLD,HORIZONTAL_ALIGNMENT_RIGHT)
		_word(BAR_X,489,BAR_W,line,31,PAPER,T.BOLD)
		var goal:=Ending.goal(id)
		if not goal.is_empty():
			var earned:bool=logbook.marks.get(id,false)
			var prefix:="CLEAN FINISH    /    " if earned else "CLEAN TARGET    /    "
			_word(BAR_X,529,BAR_W,prefix+goal,17,MINT if earned else MUTED,T.BOLD)
		elif id==Book.FINALE and not complete:
			_word(BAR_X,529,BAR_W,"40% clean jobs    /    60% studio timing" if not logbook.marks.is_empty() else "Studio timing decides your ending until you have a rated job.",17,MINT,T.BOLD)
		if count>1:
			var gap:=6.
			var w:=(BAR_W+gap)/count
			for i in count:
				_box(Rect2(BAR_X+w*i,503,w-gap,4),MINT if complete or i<step else SUN if i==step else Color("37465e"),2)

func _evidence()->void:
	var total:=Book.evidence(logbook.done)
	var text:="EXTRA BOOST    /    %d OF 3 CLUES     •     RACE ANYTIME"%total
	if total==3:text="EXTRA BOOST    /    FULL TANK"
	_word(BAR_X,450,BAR_W,text,17,MUTED,T.BOLD)
	for i in 3:
		var x:=BAR_X+i*210
		var found:bool=logbook.done.has(Book.TIPS[i])
		var colour:=MINT if found else MUTED
		draw_circle(Vector2(x+11,483),10,colour,false,1.5,true)
		if found:_tick(Vector2(x+11,483),colour,.84)
		_word(x+31,489,167,Book.SEATS[i],19,colour,T.BOLD)
		_word(x+31,514,167,Book.title(Book.TIPS[i]),16,DIM,T.BODY)

func _actions()->void:
	for i in buttons.size():
		var r:=_action_box(i)
		var primary:bool=i==action or (action<0 and i==0)
		var focused:=i==action or i==hover
		if focused:_box(r.grow(5),Color.TRANSPARENT,17,2,PAPER)
		_box(r,SUN if primary else Color("21304a"),12)
		var caption:String=buttons[i][0]
		if buttons[i][1]=="voice":
			if owner_story.g.sound.voices.gain<=.0:caption="Voices off"
			elif owner_story.g.sound.voices.mail.playing:caption="Stop voice"
		if buttons[i][1]=="music":
			if recording.playing:caption="Stop"
			elif not owner_story.g.game_interface.theme_on:caption="Music off"
		_word(r.position.x,583,r.size.x,caption,23,INK if primary else PAPER,T.BOLD,HORIZONTAL_ALIGNMENT_CENTER)
	_line(BAR_X,629,BAR_W,Color("34435c"))
	var select:="Confirm" if action>=0 else "Actions"
	if switching:select="Choose"
	var back:="Return" if action>=0 else "Close"
	var help:="D-pad   Move        Cross   %s        Circle   %s"%[select,back] if pad else "Arrows   Move        Enter   %s        Esc   %s"%[select,back]
	_word(BAR_X,662,BAR_W,help,18,MUTED,T.BODY,HORIZONTAL_ALIGNMENT_CENTER)
