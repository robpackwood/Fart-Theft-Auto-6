extends Control

const Press=preload("res://scripts/press.gd")
const COAL:=Color("101931f9")
const BONE:=Color("fff1d3")
const GOLD:=Color("ffc35c")
const MINT:=Color("5bf5df")
const CORAL:=Color("ff5557")
var meters:Control
var bout_name:Label
var opponent:Label
var a:Array[Polygon2D]=[]
var b:Array[Polygon2D]=[]
var intro:Control
var title:Label
var quote:Label
var advance:Label
var action:Control
var headline:Label
var tip:Label
var pop:Label
var exit:Label
var bonus:Label
var time:Label
var danger:Polygon2D
var countdown:Polygon2D
var track:Polygon2D

func _line(parent:Control,words:String,x:float,y:float,w:float,h:float,sz:int,color:Color,big:=true)->Label:
	return Press.text(parent,words,Rect2(x,y,w,h),sz,color,big,HORIZONTAL_ALIGNMENT_CENTER)

func _fit(line:Label,s:String,maximum:int)->void:
	if line.text==s:return
	var ratio:=line.size.x/maxf(1.,line.get_theme_font("font").get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,maximum).x)
	line.add_theme_font_size_override("font_size",mini(maximum,floori(maximum*ratio)))
	line.text=s

func build()->void:
	name="ClubBroadcast"
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=Vector2(1280,720)
	meters=Press.card(self,Rect2(0,0,1280,112))
	# Corner colours are also represented by the direction of the slashes.
	for side in 2:
		var x:=50.+854.*side
		var paint:=MINT if side==0 else CORAL
		var slope:=9. if side==0 else -9.
		Press.strip(meters,Rect2(x,24,326,68),Color("100e229f"),slope)
		Press.strip(meters,Rect2(x,20,326,67),COAL,slope)
		Press.strip(meters,Rect2(x,20,83,67),paint,slope)
		_line(meters,"P1" if side==0 else "VS",x+1,17,81,67,33,COAL)
		Press.strip(meters,Rect2(x+92,60,219,13),Color("363752"),3.)
		if side==0:_line(meters,"YOU",x+88,20,223,39,24,BONE)
		else:opponent=_line(meters,"",x+88,20,223,39,24,BONE)
		for i in (3 if side==0 else 8):
			var pip:=Press.strip(meters,Rect2(x+92+i*73,60,72,13),paint,3.)
			if side==0:a.append(pip)
			else:b.append(pip)
	Press.strip(meters,Rect2(544,20,192,45),COAL,10.)
	Press.strip(meters,Rect2(548,23,184,39),GOLD,9.)
	bout_name=_line(meters,"",543,21,194,40,23,COAL)
	time=Press.outline(_line(meters,"",540,65,200,29,16,BONE,false),4,COAL)
	pop=Press.outline(_line(self,"",0,0,280,44,34,GOLD),7,COAL)
	pop.pivot_offset=Vector2(140,22)
	pop.rotation=-.091
	pop.hide()
	intro=Press.card(self,Rect2(205,513,870,157))
	Press.strip(intro,Rect2(1,9,870,139),Color("0e112888"),19.)
	Press.strip(intro,Rect2(0,0,870,139),COAL,19.)
	Press.halftone(intro,Rect2(39,8,785,88),Color("9f6aa828"))
	Press.strip(intro,Rect2(14,12,9,110),CORAL,15.)
	Press.strip(intro,Rect2(840,12,9,110),MINT,15.)
	title=_line(intro,"",46,2,778,54,41,GOLD)
	quote=_line(intro,"",34,55,802,38,22,BONE,false)
	Press.strip(intro,Rect2(163,99,544,54),GOLD,9.)
	advance=_line(intro,"",174,99,522,54,25,COAL)
	bonus=Press.outline(_line(self,"",245,460,790,52,25,MINT),5,COAL)
	action=Press.card(self,Rect2(305,567,670,113))
	Press.strip(action,Rect2(0,0,670,108),COAL,15.)
	danger=Press.strip(action,Rect2(1,0,669,52),MINT,8.)
	headline=_line(action,"",22,0,624,52,30,COAL)
	tip=_line(action,"",25,53,620,47,20,BONE,false)
	track=Press.strip(action,Rect2(13,101,635,6),Color("404462"),0.)
	countdown=Press.strip(action,Rect2(13,101,635,6),CORAL,0.)
	exit=Press.outline(_line(self,"",970,672,301,32,16,BONE,false),4,COAL)

func refresh(g:Node3D,club:RefCounted)->void:
	var id:int=club.match_id
	var pad:bool=g.using_pad
	var hit:="R2" if pad else "X"
	var guard:="L2" if pad else "Z"
	var fart:="R1" if pad else "F"
	var start:="Cross" if pad else "Enter"
	meters.visible=club.state in [club.BOUT,club.REPLAY]
	intro.visible=not meters.visible
	action.visible=club.state==club.BOUT
	exit.text="Circle   Leave    /    Options   Pause" if pad else "M   Leave    /    Esc   Pause"
	bonus.visible=intro.visible
	if intro.visible:
		match club.state:
			club.BILL:
				_fit(title,club.NAMES[id],41)
				_fit(quote,"“%s”"%club.INTRO[id],22)
				_fit(advance,"%s    /    %s"%[start,["LEARN A GAS FINISH","LEARN TO COUNTER","FIGHT FOR THE BELT"][id]],25)
				var purse:="" if g.wallet.completed.has("club-round-%d"%id) else "     /     $%d"%club.PURSE[id]
				_fit(bonus,"FART CLUB     /     BOUT   %d   OF   3%s"%[id+1,purse],25)
			club.WON:
				_fit(title,"WIND CHAMPION" if id==2 else "BOUT   %d   WON"%(id+1),41)
				_fit(quote,"“%s”"%club.OUT[id],22)
				_fit(advance,"%s    /    %s"%[start,"PLAY AGAIN" if id==2 else "NEXT OPPONENT"],25)
				_fit(bonus,club.award_text,25)
			club.LOST:
				_fit(title,"WINDED",41)
				_fit(quote,"Hold %s to block. Release it and tap %s as soon as you see COUNTER."%[guard,hit],22)
				_fit(advance,"%s    /    REMATCH"%start,25)
				_fit(bonus,"BOUT   %d     /     %s"%[id+1,club.NAMES[id]],25)
		return
	time.text="%.1f s"%club.bout_time
	bout_name.text="BOUT   %d  /  3"%(id+1)
	_fit(opponent,club.NAMES[id],24)
	for i in 3:a[i].visible=i<club.stamina
	for i in 8:
		b[i].visible=i<club.strength
		b[i].scale.x=(219./club.limit-1.)/72.
		b[i].position.x=996.+219.*i/club.limit
	if not action.visible:return
	var heading:=""
	var subtitle:=""
	var tone:=MINT
	var fraction:=0.
	var guarded:bool=id==1 or id==2 and club.strength<=2
	if club.counter>0.:
		heading="COUNTER!    RELEASE %s    /    TAP %s"%[guard,hit]
		subtitle="Hit back before the bar runs out." if id==1 else "A counter does double damage."
		fraction=club.counter/(1.12 if id==1 else .71)
	elif id!=1 and club.streak>=2 and club.combo>0. and not guarded:
		heading="FART NOW!    %s"%fart
		subtitle="You’ve got him right where you want him. Downwind."
		tone=Press.ACID
		fraction=club.combo/(1.98 if id==0 else .89)
	elif id!=0 and club.waiting>0. and club.waiting<.68:
		heading="HOLD %s    /    GUARD!"%guard
		subtitle="Keep holding until the punch lands."
		tone=CORAL
		fraction=club.waiting/.68
	elif guarded:
		heading="HOLD %s    /    GUARD"%guard
		subtitle="Block her punch, then hit back." if id==1 else "He’s covering up. Only a counter gets through!"
		tone=GOLD
	elif club.streak==1:
		heading="TAP %s AGAIN!"%hit
		subtitle="One more hit to charge your fart."
		fraction=club.combo/(1.98 if id==0 else .89)
	elif g.player.position.distance_squared_to(club.challenger.position)>3.6:
		heading="CLOSE THE GAP"
		subtitle="Move right with the left stick." if pad else "Hold D to step closer."
	else:
		heading="TAP %s TWICE    /    SWING"%hit
		subtitle="Two quick hits, then fart with %s. Barry won’t hit back."%fart if id==0 else "%s   Guard     /     %s   %s   %s     Gas finish"%[guard,hit,hit,fart]
	if club.open_for>0. and fraction<=0.:subtitle=club.announcement
	_fit(headline,heading,30)
	_fit(tip,subtitle,20)
	danger.color=tone
	track.visible=fraction>0.
	countdown.visible=track.visible
	countdown.scale.x=clampf(fraction,0.,1.)
	countdown.color=tone
