extends Control

const Units := preload("res://scripts/units.gd")

const T:=preload("res://scripts/air_type.gd")
const Line:=preload("res://scripts/race_line.gd")
const Book:=preload("res://scripts/episodes.gd")
const PRIMARY:=Rect2(51,601,236,59)
const RADIO:=Rect2(309,601,181,59)
const SHADE:=Color("0a0f22f2")
const INK:=Color("090f20")
const WHITE:=T.PAPER
const CYAN:=T.MINT
const GOLD:=T.SUN
const HOT:=Color("ff665e")
const FAINT:=Color("a9bedb")
const CENTER:=HORIZONTAL_ALIGNMENT_CENTER
const END:=HORIZONTAL_ALIGNMENT_RIGHT
var event:Node3D
var g:Node3D
var hover:=0
var line:Line
var mood:=CYAN

func build(controller:Node3D)->void:
	name="StreetBroadcast"
	event=controller
	g=event.g
	line=event.line
	var host:Control=g.game_interface.gameplay
	host.add_child(self)
	host.move_child(self,g.destination_map.get_index())
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hide()

func refresh()->void:
	visible=event.active
	var keep:bool=not visible
	var race_hud:bool=keep or (event.phase==event.GO and not event.expanded)
	var ui:Control=g.game_interface
	g.news_strip.visible=keep
	ui.score_label.get_parent().visible=keep
	ui.cash_card.visible=keep
	ui.meter_labels[0].get_parent().visible=keep
	if not keep:ui.combo_label.get_parent().hide()
	ui.district_label.get_parent().visible=race_hud
	ui.gameplay.get_node("Compass").visible=race_hud
	if not keep:
		ui.driving_card.visible=race_hud
		ui.radio_card.visible=ui.radio_remaining>.0 and race_hud and event.launch<=.0
		g.campaign.alert.visible=race_hud
		queue_redraw()

func _time(ms:int)->String:
	return "%d:%02d.%02d"%[ms/60000,(ms/1000)%60,(ms/10)%100]

func _text(x:float,y:float,w:float,words:String,pt:int,tint:=WHITE,face:Font=T.BOLD,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	draw_string(face,Vector2(x,y),words,align,w,pt,tint)

func _fit(x:float,y:float,w:float,words:String,pt:int,tint:=WHITE,face:Font=T.BOLD,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	var span:=face.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
	_text(x,y,w,words,mini(pt,floori(pt*w/maxf(1.,span))),tint,face,align)

func _block(x:float,y:float,w:float,h:float,col:=SHADE)->void:
	draw_rect(Rect2(x,y,w,h),col)

func _plate(x:float,y:float,w:float,h:float,col:=SHADE,lean:=9.)->void:
	draw_colored_polygon(PackedVector2Array([Vector2(x+lean,y),Vector2(x+w+lean,y),Vector2(x+w,y+h),Vector2(x,y+h)]),col)

func _check(x:float,y:float,n:int,rows:int,cols:int,tint:=WHITE)->void:
	for i in cols:
		for j in rows:
			if (i+j)%2==0:_block(x+i*n,y+j*n,n,n,tint)

func _panel()->void:
	_block(0,0,1280,720,Color("080d1d14"))
	_block(0,0,1280,30,INK)
	_block(0,688,1280,32,INK)
	draw_polygon(PackedVector2Array([Vector2(0,30),Vector2(470,30),Vector2(610,688),Vector2(0,688)]),PackedColorArray([INK,SHADE,INK,INK]))
	draw_polygon(PackedVector2Array([Vector2(470,30),Vector2(690,30),Vector2(904,688),Vector2(610,688)]),PackedColorArray([SHADE,Color(INK,.0),Color(INK,.0),INK]))
	_check(55,58,7,3,5,mood)
	_text(105,76,300,"97.3   THE DRAFT     /     RACING",18,mood,T.NARROW)
	_plate(1042,51,185,36,SHADE)
	_fit(1049,75,176,"%s   /   %s"%[event.spec.end if event.phase==event.RESULT else event.spec.grid,"WET" if g.city.wet else "DRY"],18,WHITE,T.NARROW,CENTER)

func _button(id:int,bounds:Rect2,key:String,word:String,fill:=false)->void:
	var hot:=hover==id
	var col:=WHITE if hot else (mood if fill else Color("24304a"))
	var text_col:=INK if hot or fill else WHITE
	var x:=bounds.position.x
	var y:=bounds.position.y
	_plate(x,y,bounds.size.x,59.,col)
	var w:=maxf(33.,T.BOLD.get_string_size(key,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+15.)
	_plate(x+16,y+13,w,33,INK if fill or hot else Color("405176"),5.)
	_text(x+19,y+36,w,key,17,WHITE,T.BOLD,CENTER)
	_fit(x+w+29,y+39,bounds.size.x-w-43,word,26,text_col,T.NARROW,CENTER)

func choice(at:Vector2)->int:
	if event.phase not in [event.RESULT,event.GRID] and not event.expanded:return 0
	if PRIMARY.has_point(at):return 1
	if not event.expanded and RADIO.has_point(at):return 2
	return 0

func _course(area:Rect2,large:bool)->void:
	_block(area.position.x,area.position.y,area.size.x,area.size.y,Color("1b2942c7"))
	var pad:=26. if large else 18.
	var ink:=Color("4354726a")
	var step:=44 if large else 25
	for x in range(0,int(area.size.x),step):
		_block(area.position.x+x,area.position.y,1.,area.size.y,ink)
	for y in range(0,int(area.size.y),step):
		_block(area.position.x,area.position.y+y,area.size.x,1.,ink)
	var bounds:=Rect2(line.main[0],Vector2.ZERO)
	for p in line.main:bounds=bounds.expand(p)
	var ratio:=(area.size-Vector2.ONE*pad*2.)/bounds.size.max(Vector2.ONE)
	var zoom:=minf(ratio.x,ratio.y)
	var origin:=area.get_center()-bounds.get_center()*zoom
	var trace:=PackedVector2Array()
	for p in line.main:trace.append(origin+p*zoom)
	draw_polyline(trace,INK,11. if large else 8.,true)
	draw_polyline(trace,CYAN if large else mood,5. if large else 3.5,true)
	for n in line.gate.size():
		var p:=origin+line.point(line.gate[n])*zoom
		var radius:=5. if large else 3.
		draw_circle(p,radius+1.,INK,true,-1,true)
		draw_circle(p,radius,GOLD if line.turn[n] else CYAN,true,-1,true)
	var a:=trace[0]
	var b:=trace[-1]
	draw_circle(a,9.,INK,true,-1,true)
	draw_circle(a,6.,mood,true,-1,true)
	_block(b.x-12,b.y-9,24,18,INK)
	_check(b.x-12,b.y-9,6,3,4)
	if large:
		var tagged:=PackedVector2Array()
		for i in event.roster.size():
			var e=event.roster[i]
			var p:=origin+Line.flat(e.car.position)*zoom
			p=p.clamp(area.position+Vector2.ONE*14.,area.end-Vector2.ONE*14.)
			var tint:=GOLD if not i else HOT
			draw_circle(p,12.,INK,true,-1,true)
			draw_circle(p,9.,tint,true,-1,true)
			var anchor:=p+Vector2(0,-30)
			for prior in tagged:
				if absf(anchor.x-prior.x)<57. and absf(anchor.y-prior.y)<25.:
					anchor.y-=30.
			if anchor.y<area.position.y-9.:anchor.y=p.y+30.+i*27.
			tagged.append(anchor)
			draw_line(p+Vector2(0,signf(anchor.y-p.y)*9.),anchor,tint,1.4,true)
			_plate(anchor.x-30,anchor.y-12,57,25,INK,5.)
			_text(anchor.x-26,anchor.y+6,53,"YOU" if not i else e.name,17,tint,T.NARROW,CENTER)

func _preview()->void:
	var spec:Dictionary=event.spec
	var pad:bool=g.using_pad
	_panel()
	_fit(47,165,439,Book.title(event.id).to_upper(),88,WHITE,T.HEAD)
	_fit(55,200,430,spec.grid+"    >    "+spec.end,23,mood,T.NARROW)
	_course(Rect2(55,224,387,169),false)
	_text(56,426,200,Units.distance(line.length).to_upper(),25,WHITE,T.NARROW)
	_text(191,426,135,"%d GATES"%line.gate.size(),25,WHITE,T.NARROW)
	_text(302,426,140,("PB   "+_time(event.best)) if event.best else ("$%d"%Book.INFO[event.id].pay),25,GOLD,T.NARROW,END)
	var blurb:String=spec.intro
	var cut:=blurb.rfind(" ",39)
	_text(55,473,490,blurb.left(cut),22,WHITE,T.BODY)
	_text(55,502,490,blurb.substr(cut+1),22,WHITE,T.BODY)
	var tip:="[%s]   Hold for fart boost      [%s]   Reset car"%["R1" if pad else "F","L1" if pad else "G"]
	_fit(55,555,459,tip,19,FAINT)
	_button(1,PRIMARY,"A" if pad else "Enter","START RACE",true)
	_button(2,RADIO,"Back" if pad else "Tab","PHONE")
	_plate(930,608,293,48,SHADE)
	var label:String="ASSIST   /   RELAXED PACE" if event.assist else ("3 LEADS   /   BOOST START" if event.bonus else "VS   "+spec.driver)
	_fit(942,640,277,label,24,GOLD,T.NARROW,CENTER)

func _overview()->void:
	_block(0,0,1280,720,SHADE)
	_fit(50,93,648,Book.title(event.id).to_upper(),63,WHITE,T.HEAD)
	_text(704,86,498,"ROUTE     /     PAUSED",23,GOLD,T.BOLD,END)
	_course(Rect2(55,124,848,436),true)
	var e=event.player
	_text(938,164,275,event.spec.grid,28,WHITE,T.NARROW)
	_text(938,200,275,"TO   "+event.spec.end,26,mood,T.NARROW)
	_block(938,223,260,2,FAINT)
	_text(938,268,275,"GATE    %02d / %02d"%[mini(e.gate+1,line.gate.size()),line.gate.size()],27,WHITE,T.NARROW)
	_text(938,304,275,"%s   to finish"%Units.remaining(line.length-e.progress),24,FAINT,T.BOLD)
	_text(938,404,275,"Green   /   straight",23,CYAN)
	_text(938,445,275,"Gold   /   turn",23,GOLD)
	_text(938,486,275,"Red   /   rival",23,HOT)
	_button(1,PRIMARY,"A" if g.using_pad else "M","RESUME",true)
	_text(341,637,808,"[%s]   Phone    /    Put the race on hold to leave"%("Back" if g.using_pad else "Tab"),21,FAINT)

func _result()->void:
	_panel()
	var won:bool=event.won
	var pad:bool=g.using_pad
	var blurb:String=event.spec.win if won else event.spec.fail
	_text(48,168,453,"VICTORY" if won else "OUTPACED",94,mood if won else GOLD,T.HEAD)
	_text(56,210,456,Book.title(event.id).to_upper(),29,WHITE,T.NARROW)
	var order:Array=event.roster.duplicate()
	order.sort_custom(func(a,b):return a.stamp<b.stamp if a.done and b.done else a.progress>b.progress)
	for i in order.size():
		var entry=order[i]
		var y:=234+i*47
		var hero:bool=entry==event.player
		var fg:=INK if hero else WHITE
		_plate(53,y,399,42,mood if hero else Color("25334a"))
		_text(75,y+30,50,"%02d"%(i+1),26,fg,T.HEAD)
		_text(125,y+29,154,"YOU" if hero else entry.name,24,fg,T.NARROW)
		var finish:="– "+Units.remaining(line.length-entry.progress)
		if entry.done:finish=_time(roundi(entry.stamp*1000.))
		_text(266,y+30,168,finish,25,fg,T.NARROW,END)
	var record:="NEW BEST" if event.personal and event.best else ("FIRST WIN" if event.first_win and won else "YOUR TIME   "+_time(event.score_ms))
	if event.best>0 and not event.personal:record+="    /    BEST   "+_time(event.best)
	if event.first_win and won:record+="    /    +$"+str(Book.INFO[event.id].pay)
	_fit(56,421,470,record,21,GOLD,T.BOLD)
	var cut:=blurb.rfind(" ",39)
	_text(56,470,501,blurb.left(cut) if blurb.length()>39 else blurb,22,WHITE,T.BODY)
	if blurb.length()>39:_text(56,498,501,blurb.substr(cut+1),22,WHITE,T.BODY)
	if not won and event.g.campaign.logbook.failed.get(event.id,0)>=2:
		_text(56,549,470,"Next run   /   Rivals take it easier",19,CYAN)
	if event.waiting<.33:return
	_button(1,PRIMARY,"A" if pad else "Enter","CONTINUE" if won else "TRY AGAIN",true)
	_button(2,RADIO,("Y" if pad else "R") if won else ("B" if pad else "Esc"),"REPLAY" if won else "LEAVE")

func _count(left:int)->void:
	var go:=left==0
	var u:float=event.launch if go else float(left)-event.count
	var s:=1.+.18*(1.-smoothstep(.0,.33,u)) if not go else .85+.19*smoothstep(.04,.7,u)
	draw_set_transform(Vector2(640,194 if not go else 165),.0,Vector2.ONE*s)
	var tint:=CYAN if go else GOLD
	_plate(-91,-69,153,133,INK,29.)
	_plate(-92,64,153,7,tint,2.)
	_text(-89,42,172,"GO" if go else str(left),122,tint,T.HEAD,CENTER)
	draw_set_transform(Vector2.ZERO)
	if go:return
	for i in 3:
		_plate(562+i*53,95,48,9,GOLD if i<=3-left else INK,3.)
	_plate(317,591,631,78,SHADE)
	_text(321,622,631,"R2   Gas      L2   Brake      R1   Fart boost      L1   Reset" if g.using_pad else "W   Gas       S   Brake       F   Fart boost       G   Reset",22,CYAN,T.BOLD,CENTER)
	var rivals:String="      /      ".join(event.spec.rivals)
	_text(318,652,632,"BEAT   "+rivals+"     •     HIT EVERY GATE",19,WHITE,T.NARROW,CENTER)

func _turn(x:float,y:float,d:int,col:Color)->void:
	var span:=7.
	var points:=PackedVector2Array([Vector2(-18,18),Vector2(-18,-5),Vector2(16,-5)])
	if d<0:
		for i in 3:points[i].x*=-1.
	for i in 3:points[i]+=Vector2(x,y)
	draw_polyline(points,col,span,true)
	draw_colored_polygon(PackedVector2Array([Vector2(x+d*23,y-5),Vector2(x+d*5,y-20),Vector2(x+d*5,y+10)]),col)

func _direction()->void:
	var e=event.player
	var n:int=e.gate
	if n>=line.gate.size():return
	var at:=Line.flat(e.car.position)
	var v:float=e.car.get_meta("speed",.0)
	var route:=line.point(e.progress)
	var distance:=at.distance_to(route)
	var goal:=line.point(line.gate[n])
	var relative:=goal-at
	var terminal:=n==line.gate.size()-1
	var overshoot:=not line.turn[n] and (at-goal).dot(line.direction(line.gate[n]))>.28
	var lost:=distance>11. or overshoot or at.distance_to(goal)>120.
	var away:=absf(angle_difference(e.car.rotation.y,Line.heading(relative)))>2.1 and relative.length()>10.
	if lost or away or event.slow>.65 or event.freezing>.0:
		var words:="MISSED GATE" if overshoot else ("OFF COURSE" if lost else ("WRONG WAY" if away else "STUCK?"))
		if event.freezing>.0:words="RESET    /    %.1f"%event.freezing
		else:words+="     [%s]   RESET"%("L1" if g.using_pad else "G")
		_plate(467,113,337,47,SHADE)
		_text(478,145,317,words,24,GOLD if event.freezing>0. else HOT,T.NARROW,CENTER)
		return
	if terminal:
		_plate(537,110,196,44,SHADE)
		_check(555,122,7,3,5,GOLD)
		_text(599,140,123,"FINISH   "+Units.remaining(relative.length()),21,WHITE,T.NARROW)
		return
	var future:=n
	while future<line.turn.size() and line.turn[future]==0:future+=1
	if future>=line.turn.size():return
	var remaining:float=maxf(.0,line.gate[future]-e.progress)
	if remaining>maxf(94.,v*3.9):return
	var stop:float=maxf(13.,(v*v-54.)/(31.*g.city.road_grip())+v*.34)
	var warning:=v>11. and remaining<stop
	var tint:=HOT if warning else GOLD
	var bend:=line.turn[future]
	_plate(543,104,180,60,SHADE)
	_plate(543,104,64,60,tint)
	_turn(580,134,bend,INK)
	var tip:="BRAKE" if warning else ("RIGHT" if bend>0 else "LEFT")
	_text(611,130,111,tip,23,tint,T.NARROW,CENTER)
	_text(611,153,111,Units.remaining(remaining),19,WHITE,T.BOLD,CENTER)

func _competitors()->void:
	var camera:Camera3D=g.camera
	var screen:=get_global_transform_with_canvas().affine_inverse()
	for i in range(1,event.roster.size()):
		var other=event.roster[i]
		var at:Vector3=other.car.position
		if not g.terrain.poses.has(other.car):at.y+=preload("res://scripts/relief.gd").ground(at)
		var distance:=at.distance_to(camera.position)
		at.y+=2.07
		if distance>58. or camera.is_position_behind(at):continue
		var p:=screen*camera.unproject_position(at)
		if not Rect2(124,205,1032,236).has_point(p):continue
		var tint:=HOT if i==1 else Color("d1a8ff")
		_plate(p.x-33,p.y-32,61,24,INK,4.)
		draw_colored_polygon(PackedVector2Array([p+Vector2(-6,-8),p+Vector2(6,-8),p]),tint)
		_text(p.x-29,p.y-14,59,other.name,18,tint,T.NARROW,CENTER)

func _running()->void:
	var e=event.player
	var ratio:=clampf(e.progress/line.length,.0,1.)
	var gap:float=event.gap if is_finite(event.gap) else 0.
	var delta_text:="EVEN" if absf(gap)<1. else "%s   %s"%[Units.distance(absf(gap)),"AHEAD" if gap>0. else "BEHIND"]
	_plate(22,22,298,88,SHADE,15.)
	_plate(23,22,92,88,mood,15.)
	_text(34,88,46,str(event.place),66,INK,T.HEAD,CENTER)
	_text(76,85,40,"/ %d"%event.roster.size(),27,INK,T.NARROW)
	_fit(143,54,164,delta_text,24,mood,T.NARROW)
	_text(139,88,168,_time(int(e.clock*1000.)),33,WHITE,T.BOLD)
	_plate(22,114,227,33,SHADE,6.)
	_text(37,137,126,"GATE   %02d / %02d"%[mini(e.gate+1,line.gate.size()),line.gate.size()],18,WHITE,T.NARROW)
	_text(159,137,76,"%d%%"%floori(ratio*100.),18,mood,T.BOLD,END)
	_plate(982,22,261,59,SHADE,12.)
	_fit(1004,48,226,Book.title(event.id).to_upper(),23,WHITE,T.HEAD,END)
	_text(1000,70,230,"[%s]   Route       [%s]   Reset"%["D-up" if g.using_pad else "M","L1" if g.using_pad else "G"],16,FAINT,T.BOLD,END)
	_plate(906,22,69,59,mood,12.)
	_text(915,46,63,"GAS",16,INK,T.NARROW,CENTER)
	_text(910,70,63,"%d%%"%int(g.gas),23,INK,T.NARROW,CENTER)
	if event.launch>.0:_count(0)
	else:_direction()
	_competitors()

func _draw()->void:
	if not event or not event.active:return
	mood=CYAN if event.id=="express" else (GOLD if event.id=="dock" else Color("ddb5ff"))
	if event.expanded:_overview()
	elif event.phase==event.GRID:_preview()
	elif event.phase==event.COUNT:_count(ceili(event.count))
	elif event.phase==event.RESULT:_result()
	else:_running()
