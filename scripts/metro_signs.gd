extends Control

const T:=preload("res://scripts/air_type.gd")
const Line:=preload("res://scripts/metro_line.gd")
const PANEL:=Color("090f20ee")
var ride:Node
var callout:Panel
var lift:Label
var letter:Label
var direction:Label
var nameplate:Label
var state:Label
var strip:Panel
var route:Control
var labels:Array[Label]=[]
var action:Label
var control:Label
var wipe:ColorRect
var note:Label
var remaining:=.0
var timetable:=.0
var seconds:=.0

func setup(host:Node)->void:
	ride=host
	name="OnTheLine"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_IGNORE
	hide()
	callout=T.frame(ride.g.game_interface.gameplay,Rect2(358,526,564,49),PANEL,15,1,T.MINT)
	lift=T.label(callout,"",Rect2(0,0,564,48),20,T.PAPER,T.BOLD,HORIZONTAL_ALIGNMENT_CENTER)
	callout.hide()
	var block:=T.frame(self,Rect2(28,25,384,107),PANEL,17,1,Color("62809885"))
	letter=T.label(block,"",Rect2(15,17,72,72),54,T.INK,T.NARROW,HORIZONTAL_ALIGNMENT_CENTER)
	direction=T.label(block,"",Rect2(103,8,260,25),15,T.MINT,T.BOLD)
	nameplate=T.label(block,"",Rect2(102,29,260,44),34,T.PAPER,T.BOLD)
	state=T.label(block,"",Rect2(103,73,264,22),16,T.SUN,T.BOLD)
	strip=T.frame(self,Rect2(433,25,818,91),PANEL,17,1,Color("62809885"))
	route=Control.new()
	route.mouse_filter=MOUSE_FILTER_IGNORE
	strip.add_child(route)
	route.draw.connect(_plot)
	for i in 6:
		labels.append(T.label(strip,"",Rect2(0,47,128,29),17,T.PAPER,T.BOLD,HORIZONTAL_ALIGNMENT_CENTER))
	var commands:=T.frame(self,Rect2(167,613,946,85),PANEL,17,1,Color("7698a955"))
	action=T.label(commands,"",Rect2(18,6,908,38),23,T.SUN,T.BOLD,HORIZONTAL_ALIGNMENT_CENTER)
	control=T.label(commands,"",Rect2(18,43,908,32),18,T.PAPER,T.BODY,HORIZONTAL_ALIGNMENT_CENTER)
	note=T.label(self,"",Rect2(120,536,1040,60),24,T.PAPER,T.BOLD,HORIZONTAL_ALIGNMENT_CENTER)
	note.add_theme_color_override("font_outline_color",Color("0b1021"))
	note.add_theme_constant_override("outline_size",8)
	note.hide()
	wipe=ColorRect.new()
	wipe.color=T.INK
	wipe.mouse_filter=MOUSE_FILTER_IGNORE
	wipe.size=Vector2(1280,720)
	wipe.hide()
	add_child(wipe)

func alert(text:String,life:=2.)->void:
	remaining=life
	note.text=text
	T.fit(note,24,1032)
	note.show()

func show_route()->void:
	show()
	var line:Line=ride.line
	var paint:Color=Line.TRIM[line.id]
	letter.text="A" if line.id==0 else "B"
	var chip:=StyleBoxFlat.new()
	chip.bg_color=paint
	chip.set_corner_radius_all(36)
	letter.add_theme_stylebox_override("normal",chip)
	direction.add_theme_color_override("font_color",paint)
	var count:int=Line.PLACES[line.id].size()
	for i in labels.size():
		labels[i].visible=i<count
		if i>=count:continue
		labels[i].text=Line.PLACES[line.id][i]
		labels[i].position.x=_node_at(i)-64.
		T.fit(labels[i],17,121.)
	timetable=.0
	refresh(0.)

func _node_at(i:int)->float:
	var count:int=Line.ROWS[ride.line.id].size()
	return 78.+662.*i/float(count-1)

func _plot()->void:
	if not ride.active:return
	var line:Line=ride.line
	var shade:Color=Line.TRIM[line.id]
	var count:int=Line.PLACES[line.id].size()
	route.draw_line(Vector2(78,31),Vector2(740,31),shade,5.,true)
	for i in count:
		var p:=Vector2(_node_at(i),31)
		if i==Line.HUB[line.id]:
			route.draw_circle(p,13.,Line.TRIM[1-line.id],true,-1,true)
		if i==ride.stop.index and not ride.aboard:
			route.draw_circle(p,16.,T.PAPER,false,2.,true)
		route.draw_circle(p,9.,T.INK,true,-1,true)
		route.draw_circle(p,5.,T.PAPER if i==line.last else shade,true,-1,true)
	var u:float=(line.at-Line.ROWS[line.id][line.last])/(Line.ROWS[line.id][line.target]-Line.ROWS[line.id][line.last])
	var x:=lerpf(_node_at(line.last),_node_at(line.target),u)
	var a:=Vector2(x,31)
	route.draw_circle(a,11.,shade,true,-1,true)
	route.draw_colored_polygon(PackedVector2Array([a+Vector2(-3*line.direction,-6),a+Vector2(-3*line.direction,6),a+Vector2(6*line.direction,0)]),T.INK)

func refresh(dt:float)->void:
	remaining=maxf(.0,remaining-dt)
	note.visible=remaining>.0
	var line:Line=ride.line
	var pad:bool=ride.g.using_pad
	var use:="[Y]" if pad else "[E]"
	var waiting:bool=not ride.aboard
	var ready:=line.docked(ride.stop.index)
	var same:bool=not line.running and line.last==ride.stop.index
	var closing:bool=same and line.time_left()<Line.CLOSE_TIME
	var open:=not line.running and line.opening>.91
	direction.text=Line.TITLES[line.id]+("     /     CAR %d"%(ride.coach()+1) if not waiting else "     /     PLATFORM")
	nameplate.text=ride.stop.name if waiting else line.current()
	route.queue_redraw()
	if waiting:
		timetable-=dt
		if timetable<=.0:
			seconds=line.board_time(ride.stop.index)
			timetable=.4
		else:seconds=maxf(.0,seconds-dt)
		if same:
			state.text="Doors closing" if closing else ("To %s   •   %ds"%[line.terminal(),ceili(line.time_left())] if ready else "Doors opening")
		else:state.text="Train due in %d sec"%ceili(seconds)
		if ready:
			action.text=use+"  Board for "+line.terminal()+"     •     Or walk through an open door"
		elif seconds>5. and not same:
			action.text=use+"  Skip wait     •     "+ride.terminus(ride.way)+" bound"
		else:action.text="Stand clear of the doors" if closing else "Train arriving   /   Wait behind the yellow strip"
		var change:="    •    "+("[A]" if pad else "[T]")+"  Change lines" if ride.hub() else ""
		var reverse:="    •    "+("[X]" if pad else "[Q]")+"  Other direction" if ride.can_switch() else ""
		control.text=("[B]" if pad else "[G]")+"  Street"+change+reverse+"    •    "+("[R3]" if pad else "[C]")+"  View"
	else:
		if line.running:state.text="Next stop   •   %d sec"%ceili(line.time_left())
		elif open:state.text="Doors open   •   %d sec"%ceili(line.time_left())
		else:state.text="Doors closing" if line.time_left()<Line.CLOSE_TIME else "Pulling in"
		if open:action.text=use+"  Step out at "+line.current()+("   •   Change lines here" if line.last==Line.HUB[line.id] else "")
		elif ride.exit_next:action.text=use+"  Cancel stop request   •   Getting off at "+ride.next_stop()
		else:action.text=use+"  Get off at "+ride.next_stop()
		control.text=("[LS]  Walk    •    [RS]  Look    •    [R3]  View    •    [B]  Street" if pad else "WASD  Walk    •    Right drag  Look    •    [C]  View    •    [G]  Street")
		if not ride.job.active:control.text+="    •    "+("[RB]" if pad else "[F]")+"  Fart"
	if ride.job.active:ride.job.show_status()
	if ride.crossing:action.text="Watch the gap"
