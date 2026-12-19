extends Control

const T:=preload("res://scripts/air_type.gd")
const PANEL:=Color("091224f2")
const COOL:=Color("bacce0")
const EDGE:=Color("7895ba70")
var shift:Node

func setup(job:Node)->void:
	shift=job
	mouse_filter=MOUSE_FILTER_IGNORE
	size=Vector2(1280,720)
	hide()

func _panel(rect:Rect2,c:Color,r:=12,edge:=Color.TRANSPARENT)->void:
	var style:=StyleBoxFlat.new()
	style.set_corner_radius_all(r)
	style.bg_color=c
	if edge.a>.0:
		style.border_color=edge
		style.set_border_width_all(1)
	draw_style_box(style,rect)

func _label(p:Vector2,w:float,text:String,h:int,c:Color,font:Font=T.BOLD,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	var sz:=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,h).x
	draw_string(font,p,text,align,w,mini(h,floori(h*w/maxf(sz,1.))),c)

func _center(x:float,y:float,w:float,line:String,sz:int,color:Color,font:Font=T.BOLD)->void:
	_label(Vector2(x-w*.5,y),w,line,sz,color,font,HORIZONTAL_ALIGNMENT_CENTER)

func _pos(pt:Vector2,height:float)->Vector2:
	var at:Vector3=shift.s.room.transform*Vector3(pt.x,height,pt.y)
	var cam:Camera3D=shift.g.camera
	var screen:=get_global_transform_with_canvas().affine_inverse()*cam.unproject_position(at)
	return screen.clamp(Vector2(51,168),Vector2(1229,494))

func _number(x:Vector2,line:String,color:Color,select:bool)->void:
	draw_circle(x,25.,T.INK,true,-1,true)
	draw_circle(x,22.,color,select,-1. if select else 2.,true)
	_center(x.x,x.y+10.,38,line,30,T.INK if select else T.PAPER,T.NARROW)

func _drums()->void:
	var step:int=shift.nearest_drum()
	for i in 4:
		var point:Vector2=shift.DRUMS[i]
		var at:=_pos(Vector2(2.45*signf(point.x),point.y),1.37)
		if i>=2:at.y=maxf(at.y,342.)
		if i<2:at.y=minf(at.y,254.)
		var blink:bool=shift.lit==i
		var hue:=T.SUN if blink else T.MINT if i==step and shift.playback<=0. else COOL
		if blink:draw_circle(at,36.,Color("ffcf4390"),false,5.,true)
		_number(at,str(i+1),hue,blink or (i==step and shift.playback<=0.))
	var n:int=shift.pattern.size()
	for i in n:
		var live:bool=shift.playback>0. and shift.lit==shift.pattern[i]
		var valid:bool=i<shift.count or live
		var p:=Vector2(640.+(i-(n-1)*.5)*54.,543.)
		_number(p,str(shift.pattern[i]+1) if valid else "?",T.SUN if live else T.MINT if valid else COOL,valid)

func _marker()->void:
	var aim:Vector2=shift.aim
	if not aim.is_finite() or shift.passed>0.:return
	var side:float=signf(aim.x)
	var point:=Vector2(aim.x*.88,.107) if not shift.carrying else Vector2(side*2.26,aim.y)
	if shift.id=="spin":point=Vector2(2.43*side,aim.y)
	var at:=_pos(point,1.54 if shift.id!="spin" else 1.72)
	var c:=T.MINT if shift.close_to(aim) else T.SUN
	at.y+=sin(shift.clock*4.6)*4.
	var text:="NEXT" if shift.id=="spin" else "SERVE" if shift.carrying else "PICK UP" if shift.id=="pickle" else "FROTH"
	_panel(Rect2(at.x-45.,at.y-24.,90.,31.),T.INK,9,c)
	_center(at.x,at.y-2.,84.,text,17,c)
	draw_colored_polygon(PackedVector2Array([at+Vector2(-9,7),at+Vector2(9,7),at+Vector2(0,19)]),c)

func _bar()->void:
	if shift.passed>.0:return
	var deli:bool=shift.id=="pickle"
	if deli and not shift.carrying:return
	if not deli and shift.carrying:return
	var good:bool=absf(shift.gauge-shift.target)<=shift.tolerance
	var c:=T.MINT if good else T.SUN
	_panel(Rect2(351,500,578,72),PANEL,15,EDGE)
	var label:="SLICER    /    COVER" if deli and good else "SLICER    /    QUIET" if deli else "PERFECT FOAM" if good else "FROTH"
	_label(Vector2(374,543),147.,label,17,c)
	_panel(Rect2(535,526,370,18),Color("344865"),8)
	var low:float=clampf(shift.target-shift.tolerance,0.,1.)
	var high:float=clampf(shift.target+shift.tolerance,0.,1.)
	_panel(Rect2(535+370*low,526,370*(high-low),18),T.MINT,6)
	var pin:float=535.+370.*shift.gauge
	_panel(Rect2(pin-4.,517,8,35),T.PAPER,4,T.INK)
	if deli:
		var p:float=shift.juice
		_panel(Rect2(534,556,371,6),Color("344865"),3)
		_panel(Rect2(534,556,maxf(1.,371*p),6),T.CORAL if p>.7 else T.SUN,3)
		_label(Vector2(374,564),142.,"PRESSURE",13,COOL)

func _draw()->void:
	if not shift or not shift.playing:return
	var pad:bool=shift.g.using_pad
	var book:Dictionary=shift.Book.INFO[shift.id]
	_panel(Rect2(28,24,402,99),PANEL,16,EDGE)
	_label(Vector2(49,56),256.,book.name.to_upper(),24,T.SUN,T.HEAD)
	_label(Vector2(298,54),108.,"ROUND %d / 3"%(shift.stage+1),16,COOL,T.BOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	_label(Vector2(49,94),357.,shift.status,29,T.PAPER,T.BOLD)
	for i in 3:_panel(Rect2(49+121*i,107,115,5),T.MINT if i<shift.stage else T.SUN if i==shift.stage else Color("384359"),2)
	_panel(Rect2(993,24,256,88),PANEL,16,EDGE)
	var ink:=T.CORAL if shift.remaining<4. else T.PAPER
	_center(1052,82,100,"%.1f"%shift.remaining if shift.ready_for_input else "READY",36,ink,T.NARROW)
	if shift.id=="board":
		_center(1172,56,112,"PUSHES",16,COOL)
		_center(1172,89,112,str(shift.office.shots),28,T.MINT)
	else:
		_center(1172,56,112,"CHANCES",16,COOL)
		for i in 3:draw_circle(Vector2(1143+29*i,82),9.,T.MINT if i<shift.MISTAKES-shift.slips else Color("403748"),true,-1,true)
	if shift.id=="spin":_drums()
	elif shift.id in ["froth","pickle"]:_bar()
	if shift.id!="board":_marker()
	var success:bool=shift.passed>.0
	var line:String=shift.message if shift.notice>0. else shift.direction
	var c:=T.SUN if shift.notice>0. else T.PAPER
	_panel(Rect2(221,592,838,68),T.MINT if success else PANEL,15,EDGE)
	_center(640,635,800,line,27,T.INK if success else c)
	_panel(Rect2(371,670,538,31),PANEL,13)
	var support:="    /    EXTRA TIME" if shift.assists else ""
	_center(640,692,510.,("Left stick   Move      Start   Pause" if pad else "WASD   Move      Esc   Pause")+support,16,COOL)
	if shift.paused:
		draw_rect(Rect2(0,0,1280,720),Color("030716a9"))
		_panel(Rect2(303,215,674,290),PANEL,25,EDGE)
		_center(640,294,620,book.name.to_upper(),56,T.SUN,T.HEAD)
		_center(640,339,620,book.steps[shift.stage],24,T.PAPER)
		_center(640,407,607,"A   Resume      X   Retry round      B   Hold job" if pad else "Enter   Resume      R   Retry round      H   Hold job",21,T.MINT)
		_center(640,464,610,("Back" if pad else "Tab")+"    Put on hold and open phone",18,COOL)
