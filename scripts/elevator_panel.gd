extends Control

const Units := preload("res://scripts/units.gd")

const Book:=preload("res://scripts/floor_book.gd")
const T:=preload("res://scripts/air_type.gd")
const MINT:=Color("85f1cc")
const QUIET:=Color("adc5c9")
const GOLD:=Color("ffcc81")
const INK:=Color("0c1e27")
const STEP:=49.
const TOP:=147.
const ROWS:=8
var heading:Label
var detail:Label
var buttons:Control
var slots:Array=[]
var footer:Label
var info:Label
var building:Dictionary
var here:=0
var selected:=0
var start:=0
var stick_delay:=.0
var last_axis:=0
var hover:=-1

func prepare(parent:CanvasLayer)->void:
	name="LiftDirectory"
	position=Vector2(795,46)
	size=Vector2(444,625)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(self)
	var body:=T.frame(self,Rect2(0,0,444,625),Color("0b1d26f9"),13,1,Color("68959e8c"))
	T.frame(body,Rect2(22,20,23,3),MINT)
	T.frame(body,Rect2(22,27,23,3),MINT)
	T.label(body,"L I F T   /   D I R E C T O R Y",Rect2(57,11,342,27),15,MINT,T.BOLD)
	heading=T.label(body,"",Rect2(22,44,401,47),35,T.PAPER,T.NARROW)
	detail=T.label(body,"",Rect2(22,95,401,27),17,QUIET,T.BODY)
	T.frame(body,Rect2(22,132,400,1),Color("80bbcf50"))
	buttons=Control.new()
	buttons.mouse_filter=Control.MOUSE_FILTER_IGNORE
	body.add_child(buttons)
	for i in ROWS:
		var bg:=T.frame(buttons,Rect2(17,TOP+STEP*i,407,45),INK,6)
		var number:=T.label(bg,"",Rect2(7,0,49,45),26,MINT,T.NARROW,HORIZONTAL_ALIGNMENT_CENTER)
		var line:=T.label(bg,"",Rect2(68,0,272,45),20,T.PAPER,T.BOLD)
		var mark:=T.label(bg,"",Rect2(346,0,49,45),15,GOLD,T.BOLD,HORIZONTAL_ALIGNMENT_RIGHT)
		slots.append([bg,number,line,mark])
	info=T.label(body,"",Rect2(22,539,403,30),16,GOLD,T.BOLD)
	footer=T.label(body,"",Rect2(22,575,404,30),16,T.PAPER,T.BOLD)
	hide()

func open(f:Dictionary,level:int,pad:bool)->void:
	building=f
	here=level
	selected=0 if level>0 else 1
	heading.text=Book.title(f).to_upper()
	T.fit(heading,34,397)
	detail.text="You are on %s     /     %d floors"%["G  •  Lobby" if here==0 else "floor "+Book.number(here),f.levels]
	footer.text="D-pad   Browse      A   Travel      B   Back" if pad else "↑ ↓   Browse      Enter   Travel      Esc   Back"
	var h:=float(ROWS-mini(ROWS,f.levels))*STEP
	info.position.y=539-h
	footer.position.y=575-h
	get_child(0).size.y=625-h
	position.y=46+h*.5
	stick_delay=.23
	last_axis=0
	hover=-1
	refresh()
	show()

func choose(index:int)->bool:
	var next:=posmod(index,building.levels)
	if selected==next:return false
	selected=next
	refresh()
	return true

func refresh()->void:
	start=clampi(selected-3,0,maxi(0,building.levels-ROWS))
	for i in ROWS:
		var level:=i+start
		var row:Array=slots[i]
		var panel:Panel=row[0]
		panel.visible=level<building.levels
		if not panel.visible:continue
		var highlight:=selected==level
		var style:StyleBoxFlat=panel.get_theme_stylebox("panel")
		style.bg_color=MINT if highlight else Color("203944") if level==here else Color("132933") if i%2==0 else Color("12242e")
		row[1].text=Book.number(level)
		row[2].text=Book.label(building,level)
		row[3].text="HERE" if level==here else "GO" if highlight else ""
		row[1].add_theme_color_override("font_color",INK if highlight else MINT)
		row[2].add_theme_color_override("font_color",INK if highlight else T.PAPER)
		row[3].add_theme_color_override("font_color",INK if highlight else GOLD)
	var height:=Units.distance(absf(Book.height(building,selected)-Book.height(building,here)))
	info.text="Current floor" if selected==here else ("Going up" if selected>here else "Going down")+"   /   %s     •     %s"%[height,"Street exit" if selected==0 else "Top floor" if selected==building.levels-1 else "Floor "+Book.number(selected)]

func point(screen:Vector2)->int:
	var local:=screen-position
	if local.x<17 or local.x>424:return -1
	var i:=floori((local.y-TOP)/STEP)
	if i<0 or i>=ROWS or i+start>=building.levels:return -1
	return i+start

func axis(y:float,dt:float)->bool:
	stick_delay=maxf(.0,stick_delay-dt)
	if absf(y)<.34:
		last_axis=0
		stick_delay=.0
	elif absf(y)>.61 and stick_delay<=.0:
		stick_delay=.32 if last_axis==0 else .127
		last_axis=1 if y>0. else -1
		return choose(selected+last_axis)
	return false
