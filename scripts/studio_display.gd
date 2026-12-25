extends Control
const T:=preload("res://scripts/air_type.gd")
const Take:=preload("res://scripts/single_chart.gd")
const Mix:=preload("res://scripts/single_audio.gd")
const Ending:=preload("res://scripts/airwaves_ending.gd")
const INK:=Color("090f1e")
const DEEP:=Color("0d1426f2")
const WHITE:=T.PAPER
const MINT:=T.MINT
const SUN:=T.SUN
const RED:=Color("ff685d")
const MUTED:=Color("a9bed9")
const CENTER:=HORIZONTAL_ALIGNMENT_CENTER
const RIGHT:=HORIZONTAL_ALIGNMENT_RIGHT
const COLORS:=[Color("ff9c69"),MINT,SUN]
const STOPS:=["FART","HORN","TILL"]
const KEYS:=[["F","H","J"],["X","A","B"]]
const BREAK:=Rect2(1166,25,83,38)
const PRIMARY:=Rect2(52,566,227,57)
const OTHER:=Rect2(289,566,198,57)
const RETRY:=Rect2(50,632,238,47)
const READY:=Rect2(905,607,293,58)
const RELAX:=Rect2(905,648,293,48)
const PICK:=[Rect2(51,298,513,104),Rect2(51,415,513,104)]
const STRIPE:=Rect2(47,573,1186,121)
const HIT:=420.
const GAP:=97.
const HEIGHT:=635.
var f:Node3D
var pad:=false
var hover:=-1
var take:Take

func build(host:Node3D)->void:
	name="LiveRoom"
	f=host
	take=f.take
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_IGNORE
	hide()

func target(p:Vector2)->int:
	if BREAK.has_point(p):return 7
	if f.phase in [f.CHECK,f.LIVE]:
		for i in 3:
			if Rect2(481.+106.*i,448.,105.,98.).has_point(p):return i
		if f.phase==f.CHECK:
			if Rect2(905,585,293,58).has_point(p):return 3
			if RELAX.has_point(p):return 4
		return -1
	if f.phase==f.BOOTH:return 3 if READY.has_point(p) else -1
	if f.phase==f.CODA:return 3 if Rect2(1100,648,160,56).has_point(p) else -1
	if f.phase==f.RIGHTS:
		for i in 2:
			if PICK[i].has_point(p):return 5+i
	if PRIMARY.has_point(p):return 3
	if OTHER.has_point(p):return 4
	if f.phase==f.REVIEW and RETRY.has_point(p) and not f.g.campaign.logbook.pressing.is_empty():return 8
	return -1

func _block(x:float,y:float,w:float,h:float,col:Color=DEEP)->void:
	draw_rect(Rect2(x,y,w,h),col)

func _word(x:float,y:float,w:float,s:String,pt:int,col:=WHITE,font:Font=T.BOLD,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	var span:=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
	draw_string(font,Vector2(x,y),s,align,w,mini(pt,floori(pt*w/maxf(span,1.))),col)

func _plate(r:Rect2,col:Color,lean:=8.)->void:
	var p:=r.position
	var a:=Vector2(lean,0)
	var b:=Vector2(r.size.x,0.)
	var c:=Vector2(0.,r.size.y)
	draw_colored_polygon(PackedVector2Array([p+a,p+b+a,p+b+c,p+c]),col)

func _button(r:Rect2,n:int,text:String,hotkey:String,lit:=true)->void:
	var face:=WHITE if hover==n else (MINT if lit else Color("263451"))
	var col:=INK if hover==n or lit else WHITE
	_plate(r,face,6.)
	var w:=r.size.x
	var a:=r.position
	_word(a.x+12,a.y+36,w-26,hotkey+"    "+text,21,col,T.BOLD,CENTER)

func _speaker(x:float,y:float,color:Color)->void:
	for i in 9:
		var t:float=[9.,17.,12.,27.,35.,23.,12.,18.,7.][i]
		_block(x+i*5.,y-t*.5,3.,t,color)

func _top()->void:
	_plate(Rect2(1012,25,149,38),DEEP)
	_word(1021,51,133,"97.3   THE DRAFT",20,MINT,T.NARROW,CENTER)
	_plate(BREAK,WHITE if hover==7 else DEEP)
	_word(1174,51,73,"START  II" if pad else "ESC  II",18,INK if hover==7 else WHITE,T.BOLD,CENTER)

func _open()->void:
	_block(.0,.0,1280,18,INK)
	_plate(Rect2(36,44,276,37),SUN)
	_word(52,70,253,"FINALE    /    THE LAST TRACK",20,INK,T.NARROW)
	_plate(Rect2(29,81,310,97),INK,17.)
	_word(46,159,283,"DEAD AIR",87,WHITE,T.HEAD)
	_block(.0,562,1280,158,DEEP)
	_speaker(55,602,SUN)
	_word(115,610,568,"LEN     /     THE DRAFT",22,SUN,T.NARROW)
	_word(52,651,803,"They used my fart to rob a whole city.",26)
	_word(52,684,803,"You got everybody paid back. Let’s make it a hit.",26)
	_button(READY,3,"Soundcheck","[A]" if pad else "[Enter]")
	_word(896,694,306,"[Back]  Phone" if pad else "[Tab]  Phone",19,MUTED,T.BOLD,CENTER)

func _pad(x:float,y:float,i:int,size:float,mark:=true,bright:=false)->void:
	var col:Color=COLORS[i]
	if bright:col=WHITE
	var p:=Vector2(x,y)
	if pad:
		draw_circle(p+Vector2(0,3),size*.5,INK,true,-1.,true)
		draw_circle(p,size*.5,col,true,-1.,true)
	else:
		draw_rect(Rect2(x-.5*size-1,y-.5*size-1,size+2,size+5),INK)
		draw_rect(Rect2(x-.5*size,y-.5*size,size,size),col)
	if mark:_word(x-size*.5,y+size*.221,size,KEYS[int(pad)][i],roundi(size*.64),INK,T.NARROW,CENTER)

func _legend()->void:
	for i in 3:
		var x:=535.+105.*i
		var q:float=f.room.thump[i]
		var y:=498.+6.*q
		if hover==i or q>.2:
			draw_rect(Rect2(x-46,y-31,92,61),Color(WHITE,maxf(.66,q)),false,3.)
		_pad(x,y,i,48.,true,q>.41)
		_block(x-38,536,76,25,INK)
		_word(x-38,555,76,STOPS[i],18,COLORS[i],T.NARROW,CENTER)

func _check()->void:
	_plate(Rect2(30,25,444,57),DEEP)
	_speaker(51,53,SUN)
	_word(108,65,351,"SOUNDCHECK",35,SUN,T.HEAD)
	_plate(Rect2(565,25,159,44),MINT)
	_word(574,55,144,"TRY THE PADS",22,INK,T.NARROW,CENTER)
	_legend()
	draw_rect(STRIPE,DEEP)
	_word(75,614,772,"Tap the matching pad when a note reaches the ring.",25)
	var goal:=19 if f.easier else Take.GOAL
	_word(75,648,777,"Land %d of %d notes. Finish with eight beats of your own."%[goal,Take.COUNT],20,MUTED)
	_word(75,678,795,"Music is off. The ring still pulses on every beat." if not f.g.game_interface.theme_on else "Try X, A and B. Press R1 when you’re ready to record." if pad else "Click a pad to hear it, or use the keys shown on the desk.",18,SUN,T.BODY)
	var r:=READY
	r.position.y-=22.
	_button(r,3,"Record","[R1]" if pad else "[Enter]")
	_word(905,677,293,("[Y]    " if pad else "[R]    ")+("Easy beat   ON" if f.easier else "Easy beat   OFF"),19,WHITE if hover==4 else MUTED,T.BOLD,CENTER)

func _count()->void:
	var beat:=take.beat
	var won:=take.passed()
	_plate(Rect2(25,25,246,75),DEEP,12)
	_word(49,78,94,"%02d"%take.hits,53,MINT if won else WHITE,T.HEAD)
	_word(110,60,147,"HITS   /   GOAL %d"%take.goal(),23,MINT if won else WHITE,T.NARROW)
	_block(110,73,133,7,Color("36445d"))
	_block(110,73,133*minf(1.,float(take.hits)/take.goal()),7,MINT if won else SUN)
	_plate(Rect2(284,25,204,53),DEEP)
	_word(301,59,174,"%04d    /    %d IN A ROW"%[take.points,take.streak],21,MUTED,T.NARROW,CENTER)
	var part:=clampi(floori((beat-Take.LEAD)/32.),0,2)
	var s:String=["01   /   AIR CHECK","02   /   CASH BACK","03   /   REMIX"][part]
	if beat<Take.LEAD:s="COUNT IN"
	elif beat>=Take.ANSWER:s="ON THE AIR"
	elif beat>=Take.BREAK:s="FREESTYLE"
	_plate(Rect2(548,25,192,41),SUN)
	_word(553,53,184,s,21,INK,T.NARROW,CENTER)
	_block(0,0,1280,6,INK)
	_block(0,0,1280*clampf(beat/Take.LENGTH,.0,1.),6,MINT)

func _strip()->void:
	var beat:=take.beat
	var r:=STRIPE
	var power:=exp(-absf(beat-roundf(beat))*8.)
	draw_rect(r,DEEP)
	_block(47,573,1186,3,Color(MINT,.43))
	var age:=beat-take.feedback_time
	var note:=take.feedback
	var tint:=WHITE
	if beat<7.5:
		note="GET READY" if beat<4. else str(ceili(8.-beat))
		tint=SUN
	elif beat>=98.5:
		note="YOUR SOLO IN  %d"%ceili(104.-beat)
		tint=MINT
	elif age>1.9:note="ON AIR"
	else:
		tint=MINT if note in ["PERFECT","ON BEAT"] else RED
		if note=="PERFECT":tint=SUN
	_block(71,597,6,75,tint)
	_word(94,637,232,note,43,tint,T.HEAD)
	_word(95,667,235,"TAP INSIDE THE RING",19,MUTED,T.NARROW)
	_block(HIT-64,HEIGHT-1,844,2,Color("445572"))
	for n in range(floori(beat),ceili(beat)+9):
		var x:=HIT+GAP*(n-beat)
		if x>1212. or x<363.:continue
		var t:=18. if n%4==0 else 7.
		_block(x-1.,HEIGHT-t,2,t*2.,MUTED if n%4==0 else Color("6d819e"))
	draw_circle(Vector2(HIT,HEIGHT),43.+power*4.,Color(MINT,.15+.15*power),true,-1.,true)
	draw_arc(Vector2(HIT,HEIGHT),42.,0.,TAU,64,WHITE,4.,true)
	for n in range(take.cursor,take.notes.size()):
		var dx:float=take.notes[n].x-beat
		if HIT+dx*GAP>1193.:break
		_pad(HIT+dx*GAP,HEIGHT,int(take.notes[n].y),52.)
	if age<.48 and take.feedback in ["ON BEAT","PERFECT"]:
		draw_arc(Vector2(HIT,HEIGHT),42.+25.*age/.48,.0,TAU,64,Color(tint,1.-age/.48),3.,true)

func _solo()->void:
	var beat:=take.beat
	var listening:=beat>=Take.ANSWER
	draw_rect(STRIPE,DEEP)
	var note:="YOUR SOLO" if not listening else "PLAYBACK" if beat<Take.OUTRO else "THAT’S A WRAP"
	_word(73,631,318,note,39,WHITE,T.HEAD)
	_word(74,664,311,"Tap any pad on each beat" if not listening else "97.3    /    THE DRAFT",20,MINT,T.BOLD)
	for i in 8:
		var x:=457.+97.*i
		var lit:=beat<Take.OUTRO and posmod(roundi(beat)-Take.BREAK,8)==i
		var lane:=Take.LANES.find(take.phrase[i])
		draw_circle(Vector2(x,HEIGHT),38.,WHITE if lit else Color("314058"),false,4.,true)
		if lane>=0:_pad(x,HEIGHT,lane,45.)
		else:_word(x-21,HEIGHT+9,42,str(i+1),26,WHITE if lit else MUTED,T.NARROW,CENTER)

func _play()->void:
	_count()
	if take.beat<Take.ANSWER:_legend()
	if take.beat<Take.BREAK-.49:_strip()
	else:_solo()

func _sleeve(title:String,head:String,accent:Color)->void:
	var edge:=Color(INK,.0)
	draw_colored_polygon(PackedVector2Array([Vector2(0,0),Vector2(540,0),Vector2(617,720),Vector2(0,720)]),DEEP)
	draw_polygon(PackedVector2Array([Vector2(540,0),Vector2(762,0),Vector2(843,720),Vector2(617,720)]),PackedColorArray([DEEP,edge,edge,DEEP]))
	_block(52,65,43,6,accent)
	_word(111,76,401,head,23,accent,T.NARROW)
	_word(49,162,498,title,78,WHITE,T.HEAD)

func _review()->void:
	var ok:bool=not f.pressing.is_empty()
	var r:Dictionary=f.pressing if ok else take.summary()
	var accent:=MINT if ok else RED
	_sleeve("IN THE CAN" if ok else "BAD RECEPTION","MASTER   /   SAVED" if ok else "LEN   /   TAKE TWO",accent)
	_word(51,213,476,"Your solo made the record." if ok else "I’ve seen better timing from a laxative.",25)
	_word(51,247,476,"Hear it back or send it to press." if ok else "Aim for the ring. We need %d hits."%take.goal(),21,MUTED,T.BODY)
	_plate(Rect2(48,282,434,105),Color("223149"))
	_word(71,361,113,"%02d"%r.hits,76,accent,T.HEAD)
	_word(162,331,112,"/  48 HITS",25,WHITE,T.NARROW)
	_word(162,361,278,"%d PERFECT   •   %d BEST STREAK"%[r.perfect,r.streak],21,MUTED,T.NARROW)
	if ok:
		_word(52,437,397,"SIDE B     /     YOUR SOLO",19,accent,T.NARROW)
		for i in 8:
			var lane:=Take.LANES.find(r.phrase[i])
			if lane>=0:_pad(74.+i*54,480.,lane,37.)
			else:_block(59.+i*54,479.,31.,2.,MUTED)
	else:
		_word(52,441,440,"Easy beat is on." if f.easier else "Practice the three pad sounds.",24,SUN)
		_word(52,478,439,"Hit 19 notes with a wider window." if f.easier else "Soundcheck lets you turn on Easy beat.",20,MUTED,T.BODY)
	_button(PRIMARY,3,"Continue" if ok else "Try again","[A]" if pad else "[Enter]")
	_button(OTHER,4,("Stop" if f.mix.playing else "Listen") if ok else "Practice","[Y]" if pad else "[R]",false)
	if not f.g.campaign.logbook.pressing.is_empty():_word(52,662,249,("[X]   " if pad else "[T]   ")+("Record again" if ok else "Use saved take"),19,WHITE if hover==8 else MUTED)

func _rights()->void:
	_sleeve("WHO GETS IT?","FLO    /    THE DEAL",SUN)
	_word(52,216,484,"We’ve got two offers for the master.",25)
	var tally:=Ending.freeze(f.g.campaign.logbook.marks)
	var score:=Ending.score(f.pressing,tally)
	_word(52,250,484,"%d / 100     •     %s     •     Choose your ending"%[score,Ending.TIERS[Ending.tier(score)]],21,MINT,T.NARROW)
	for i in 2:
		var r:Rect2=PICK[i]
		var selected:bool=i+1==f.side
		var y:=r.position.y
		var col:=MINT if not i else SUN
		_plate(r,WHITE if hover==i+5 else (col if selected else Color("25334c")))
		var ink:=INK if selected or hover==i+5 else WHITE
		_word(73,y+44,465,"GIVE IT AWAY" if not i else "GO GOLD",36,ink,T.HEAD)
		_word(73,y+79,460,"The listeners own it. Free air for everyone." if not i else "Sell the rights. Fix the Dutch Oven’s fans.",21,ink,T.BODY)
	_button(PRIMARY,3,"Select","[A]" if pad else "[Enter]")
	_button(OTHER,4,"Back","[Y]" if pad else "[R]",false)
	_word(52,662,429,"[D-pad]   Choose" if pad else "[Left / Right]    Choose",19,MUTED)

func _press()->void:
	var free:bool=f.side==1
	_sleeve("PRESS IT?","97.3     /     FINAL MIX",MINT if free else SUN)
	_word(51,228,471,Mix.TITLES[f.side],41,WHITE,T.BOLD)
	_word(51,272,468,"MARTY   FEAT.   LEN & THE 97.3 WIND SECTION",21,SUN,T.NARROW)
	_block(52,306,462,1,Color("526481"))
	_word(52,364,469,"For the people of Gas City." if free else "All royalties to the Dutch Oven.",25)
	_word(52,406,466,"This becomes your single on The Draft.",22,MUTED,T.BODY)
	_word(52,440,466,"Replay jobs to improve your next release.",22,MUTED,T.BODY)
	_button(PRIMARY,3,"Release","[A]" if pad else "[Enter]")
	_button(OTHER,4,"Back","[Y]" if pad else "[R]",false)

func _coda()->void:
	_block(0,0,1280,58,INK)
	_speaker(47,30,SUN)
	_word(112,38,727,"NOW PLAYING    /    "+Mix.TITLES[f.side].to_upper(),22,WHITE,T.NARROW)
	_block(0,595,1280,125,INK)
	_word(55,638,988,f.voice,22,SUN,T.NARROW)
	_word(55,682,1024,f.reply,26,WHITE)
	_word(1104,683,126,"[A]    Skip" if pad else "[Enter]  Skip",19,WHITE if hover==3 else MUTED,T.BOLD,RIGHT)
	_block(0.,716.,1280.*clampf((f.mix.clock-Mix.CUT)/48.,0.,1.),4.,MINT)

func _end()->void:
	var paper:=Color("fff2d2")
	var rule:=Color("aa9c82")
	var stamp:=Color("a73228")
	var ink:=Color("171d2b")
	var edition:Dictionary=f.g.campaign.logbook.edition
	var r:Dictionary=f.pressing
	var news:Array=f.feature
	# The paper slides in over a live night view of the station or diner.
	var rise:=1.-smoothstep(.0,.37,f.timer)
	draw_set_transform(Vector2(-56.*rise,72.*rise),-.012-.045*rise)
	_block(31,39,619,624,Color("04070b88"))
	_block(25,32,619,624,Color("c6b99d"))
	_block(21,27,619,624,paper)
	_block(50,50,558,4,ink)
	_word(50,100,405,"GAS CITY GAZETTE",52,ink,T.HEAD)
	_word(440,79,167,"MORNING EDITION",19,stamp,T.NARROW,RIGHT)
	_word(440,102,167,"PRICE    $0.00",17,ink,T.NARROW,RIGHT)
	_block(50,114,558,2,ink)
	_block(50,120,558,1,ink)
	_word(50,151,390,"97.3 FM   /   "+Ending.TIERS[Ending.tier(f.rating)],21,stamp,T.NARROW)
	_word(454,151,153,"SCORE   %d / 100"%f.rating,21,stamp,T.NARROW,RIGHT)
	_word(46,224,565,news[0].to_upper(),81,ink,T.HEAD)
	_word(50,261,557,news[1],27,ink,T.BOLD)
	_block(50,279,558,1,rule)
	var baseline:=312.
	for i in [2,3]:
		var face:Font=T.BODY if i==2 else T.BOLD
		draw_multiline_string(face,Vector2(50,baseline),news[i],HORIZONTAL_ALIGNMENT_LEFT,556,22,-1,ink,TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND)
		baseline+=face.get_multiline_string_size(news[i],HORIZONTAL_ALIGNMENT_LEFT,556,22).y+12.
	_block(50,497,558,2,ink)
	var clean: String="%d / %d CLEAN JOBS"%[edition.clean,edition.rated] if edition.rated else "STUDIO ONLY"
	_word(50,532,555,"%s     •     %d / 48 HITS     •     %d PERFECT"%[clean,r.hits,r.perfect],23,ink,T.NARROW)
	draw_set_transform(Vector2.ZERO)
	_button(PRIMARY,3,"Free roam","[A]" if pad else "[Enter]")
	_button(OTHER,4,"Encore","[Y]" if pad else "[R]",false)
	_plate(Rect2(697,535,553,147),DEEP,15.)
	_word(730,570,491,"GAME COMPLETE    /    BUILT BY ASSTRA",21,SUN,T.NARROW)
	_word(730,612,492,Mix.TITLES[f.side],36,WHITE,T.BOLD)
	_word(730,642,484,"Honk at the Dutch Oven for free gas. Check your inbox",18,MUTED,T.BODY)
	_word(730,665,484,"for your single. "+("$1,200 session fee paid." if f.first else "Your new release is saved."),18,MUTED,T.BODY)

func _draw()->void:
	if not f or not f.active:return
	pad=f.g.using_pad
	match f.phase:
		f.BOOTH:_open()
		f.CHECK:_check()
		f.LIVE:_play()
		f.REVIEW:_review()
		f.RIGHTS:_rights()
		f.PRESS:_press()
		f.CODA:_coda()
		f.END:_end()
	_top()
