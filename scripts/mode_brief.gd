extends Control

# The keys match ModeIcon. Selection changes the text immediately.
# Only load a new photo after the cursor has settled on a mode.
const Press:=preload("res://scripts/press.gd")
const TOUR:=0
const DASH:=1
const FREE:=2
const CLASSIC:=3
const CONTINUE:=4
const STORY:=5
const QUIT:=6
const ISLAND:=7
const FRESH:=8
const SETTINGS:=9
const HEIST:=10
const FOOD:=11
const CLUB:=12
const MODES:={
	TOUR:["LIVE ON 97.3 FM","BATTLE OF THE BUNS","Fart into a live mic. Race to the next gig.\nPlay your first hit single with a horn and two cheeks."],
	DASH:["109-YARD SPRINT","GAS DASH","Fart jump through seven golden toilet seats.\nMiss one and it costs you two seconds."],
	FREE:["THE ISLAND IS YOURS","FREE ROAM","Tap X to fight. E gets you into your blue car.\nSteal a traffic car or hold H at the wheel for a chase."],
	CLASSIC:["TEN MISSIONS","CLASSIC RUN","Knock three people over. Get in your blue car.\nMake your getaway with the windows up."],
	CONTINUE:["SAVED CHAPTER","WEDDING GETAWAY","Pick up where you and Jules left off.\nThe mic is still on. The bean dip is still working."],
	STORY:["JULES’ STORY","TILL DEATH DO US FART","Jules wants out of her televised wedding.\nYou have a live mic and a gallon of bean dip."],
	QUIT:["END SESSION","QUIT GAME","Close Gas City. Your saved progress stays put."],
	ISLAND:["COASTAL TIME TRIAL","ISLAND DRIVE","Chase your best lap around 5,195 yards of coast.\nTap the horn to pass. Hold boost on the straights."],
	FRESH:["BACK UP AND RESTART","NEW GAME","Back up your progress and start a fresh tour.\nYou’ll get a chance to confirm first."],
	SETTINGS:["GAME OPTIONS","SETTINGS","Adjust the display or audition 40 fart sounds.\nCheck the controls for driving and street fights."],
	HEIST:["SIX-PART HEIST","GAS TAX","The city billed everyone for the same fart.\nSteal the tape that proves it."],
	FOOD:["THE DUTCH OVEN","LUNCH RUSH","Heat the fondue. Don’t wake the baby carrots.\nLose the cops before you deliver the chili."],
	CLUB:["ROOFTOP FIGHT SCHOOL","FART CLUB","Learn to swing, block and counter. Win three fights\nand knock the wind out of the Wind Bag."]
}
const QUICK:={FREE:"F2",HEIST:"F3",ISLAND:"F4",FOOD:"F5",CLUB:"F6"}
const PATROL:="res://assets/title-patrol.res"
const RING:="res://assets/title-ring.res"
const ORDER:="res://assets/title-order.res"
const ISLE:="res://assets/title-island.res"
const EXTRAS:={FREE:PATROL,FOOD:ORDER,CLUB:RING,ISLAND:ISLE}
var photos:Dictionary={}
var picture:TextureRect
var tint:Polygon2D
var label:Label
var title:Label
var copy:Label
var choice:Label
var mark:Polygon2D
var body:Control
var mode:=-1
var time:=0.
var pad:=false
var revealed:=-1

func build(parent:Control)->void:
	parent.add_child(self)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=Vector2(1280,720)
	var shade:=GradientTexture2D.new()
	shade.gradient=Gradient.new()
	shade.gradient.offsets=PackedFloat32Array([.0,.514,.768,1.])
	shade.gradient.colors=PackedColorArray([Color("080c1c00"),Color("080c1c00"),Color("050818c1"),Color("060918fc")])
	shade.fill_from=Vector2(.5,0)
	shade.fill_to=Vector2(.5,1.)
	shade.width=4
	shade.height=512
	var screen:=TextureRect.new()
	screen.texture=shade
	screen.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	screen.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(screen)
	screen.size=size
	body=Press.card(self,Rect2(553,440,678,250))
	tint=Press.strip(body,Rect2(-2,5,212,29),Press.MANGO,8)
	label=Press.text(body,"",Rect2(13,5,217,29),15,Press.INK,false)
	title=Press.outline(Press.text(body,"",Rect2(-3,35,672,77),60,Press.PAPER),4,Color("06081dbf"))
	copy=Press.outline(Press.text(body,"",Rect2(2,112,673,71),22,Color("fcfcff"),false),3,Color("080c22cb"))
	mark=Press.strip(body,Rect2(-1,209,6,21),Press.MANGO,3)
	choice=Press.text(body,"",Rect2(19,203,474,33),17,Press.MINT,false)
	visibility_changed.connect(_release)

func _release()->void:
	if is_visible_in_tree():return
	if picture:
		picture.texture=null
		picture.hide()
	photos.clear()
	revealed=-1

func _fit(words:Label,points:int)->void:
	var font:=words.get_theme_font("font")
	var longest:=0.
	for line in words.text.split("\n"):
		longest=maxf(longest,font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x)
	words.add_theme_font_size_override("font_size",mini(points,floori(points*words.size.x/maxf(1.,longest))))

func _describe()->void:
	var entry:Array=MODES[mode]
	label.text=entry[0]
	title.text=entry[1]
	copy.text=entry[2]
	if pad and mode==FREE:
		copy.text="Tap R2 to fight. △ gets you into your blue car.\nSteal a traffic car or hold L3 at the wheel for a chase."
	_fit(title,60)
	_fit(copy,22)
	_fit(label,15)
	var width:=label.get_theme_font("font").get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size")).x+33.
	tint.polygon=PackedVector2Array([Vector2(8,0),Vector2(width,0),Vector2(width-8,29),Vector2(0,29)])
	choice.text="D-PAD   Choose     /     CROSS   Select" if pad else "↑  ↓   Choose     /     ENTER   Select"
	if pad and mode==FREE:choice.text+="     /     △   Quick start"
	if not pad and QUICK.has(mode):choice.text+="     /     "+QUICK[mode]+"   Quick start"
	_fit(choice,17)

func select(index:int,color:Color,controller:bool)->void:
	if index!=mode:time=0.
	mode=index
	pad=controller
	tint.color=color
	choice.add_theme_color_override("font_color",color)
	mark.color=color
	_describe()

func tick(dt:float,controller:bool)->void:
	if mode<0 or not is_visible_in_tree():return
	if controller!=pad:
		pad=controller
		_describe()
	time+=dt
	body.position.x=553.+18.*(1.-smoothstep(.0,.195,time))
	if time<.095:return
	if EXTRAS.has(mode):
		if revealed!=mode:
			if not photos.has(mode):photos[mode]=load(EXTRAS[mode])
			picture.texture=photos[mode]
			picture.modulate.a=.0
			picture.show()
			revealed=mode
		picture.modulate.a=minf(1.,picture.modulate.a+dt*4.6)
		picture.position.x=-48.+30.*smoothstep(.0,12.,time)
	elif picture.visible:
		picture.modulate.a=maxf(.0,picture.modulate.a-dt*5.)
		if picture.modulate.a<=.001:
			revealed=-1
			picture.hide()
