extends RefCounted

signal topic_changed(number:int)

const T:=preload("res://scripts/air_type.gd")
const P:=preload("res://scripts/press.gd")
const NAMES:=["ON FOOT","DRIVING","PHONE & GPS","AROUND TOWN","CAMERA"]
const HINTS:=[
	"To fight, put your gag away and get close. Time a guard, then swing when COUNTER appears.",
	"Hold the horn in an ordinary car to start a chase. Drive out of the search circle and stay out of sight.",
	"Put a job on hold to explore. Choose a new job on the phone, or click a street on the map to set GPS.",
	"Walk straight through an open storefront. At the counter, choose an item and confirm to pay.",
	"On foot in Photo Mode, press B or click the left stick to pose both players. Try it after dark."
]
const ROWS:=[
	[
		["Move  /  Sprint","WASD  /  Shift","Left stick  /  L3","Left stick  /  L3"],
		["Fart  /  Jump-fart","F  /  Space","RB  /  A","R1  /  Cross"],
		["Punch or use a gag","X","RT","R2"],
		["Guard or focus","Hold Z","Hold LT","Hold L2"],
		["Dodge during a fight","C","B","Circle"],
		["Change gag or select empty hands","J","D-pad left or right","D-pad left or right"],
		["Pick up cash or take a car","E","Y","Triangle"],
		["Inspect  /  Deliver","G","LB","L1"],
		["Pause  /  Controls","Esc  /  {controls}","Menu  /  Settings","Options  /  Settings"]
	],[
		["Steer","A  /  D","Left stick","Left stick"],
		["Gas  /  Brake or reverse","W  /  S","RT  /  LT","R2  /  L2"],
		["Handbrake  /  Fart boost","Space  /  Hold F","A  /  Hold RB","Cross  /  Hold R1"],
		["Exit car or escape a wreck","E","Y","Triangle"],
		["Honk or toggle cruiser siren","H","L3","L3"],
		["Open or close windows","C","B","Circle"],
		["Curb service  /  $12","Q","X","Square"],
		["Car radio  /  Previous or next","J  /  [  ]","D-pad left or right","D-pad left or right"],
		["Garage  /  Cycle sticker","U  /  B","Pause menu  /  —","Pause menu  /  —"]
	],[
		["Phone  /  City map","Tab  /  M","View  /  D-pad up","Share*  /  D-pad up"],
		["Change tabs","Q  /  E","LB  /  RB","L1  /  R1"],
		["Phone  /  Use paste or open music","1  /  M","X  /  Y","Square  /  Triangle"],
		["Map  /  Pan or zoom","WASD  /  +  −","Left  /  Right stick","Left  /  Right stick"],
		["Set route  /  Clear GPS","Enter  /  Delete","A  /  Y","Cross  /  Triangle"],
		["Center map  /  Show island","Home  /  End","L3  /  R3","L3  /  R3"],
		["Open destination directory","F","X","Square"],
		["Start job at marker","Enter","R3","R3"],
		["Back","Esc","B","Circle"]
	],[
		["Shop counter  /  Confirm order","E  /  Enter","Y  /  A","Triangle  /  Cross"],
		["Food cart  /  $4 for 60 gas","Q","X","Square"],
		["Use furniture at home","E","A","Cross"],
		["Take the lift  /  Board train","E","Y","Triangle"],
		["Change direction on platform","Q","X","Square"],
		["Change lines at Junction","T","A","Cross"],
		["Request the next stop","E","Y","Triangle"],
		["Return to the street","G","B","Circle"],
		["Ride the wheel  /  Change view","E  /  C","Y  /  R3","Triangle  /  R3"]
	],[
		["Look around  /  Center","Mouse  /  Middle click","Right stick  /  R3","Right stick  /  R3"],
		["Zoom  /  Change view","Wheel  /  V","—","—"],
		["Look back while driving","Hold T","Hold R3","Hold R3"],
		["Photo mode","P","D-pad down","D-pad down"],
		["Take a photo","Enter  /  F12","A","Cross"],
		["Lens  /  Portrait","L  /  C","X  /  Y","Square  /  Triangle"],
		["Show or hide photo guides","H","R3","R3"],
		["Rain  /  Sky  /  Sunset  /  Night","R  /  Shift+R  /  K  /  N","Photo  ↑↓","Photo  ↑↓"],
		["Performance meter","I","Settings","Settings"]
	]
]
var index:=0
var shortcuts: Dictionary
var tabs:Array[Button]=[]
var lines:Array[Label]=[]
var hint:Label
var note:Label

func build(panel:Control, bindings:Dictionary)->void:
	shortcuts = bindings
	for i in NAMES.size():
		var b:=T.inert_button(panel,Rect2(40+i*204,91,196,44))
		b.accessibility_name=NAMES[i]
		P.strip(b,Rect2(0,0,196,44),T.SUN,11)
		T.label(b,NAMES[i],Rect2(0,0,196,44),22,T.INK,T.HEAD,HORIZONTAL_ALIGNMENT_CENTER)
		b.pressed.connect(select.bind(i))
		tabs.append(b)
	var headings:=["ACTION","KEYBOARD","XBOX","PLAYSTATION"]
	for col in 4:
		var x:int=[54,412,625,849][col]
		T.label(panel,headings[col],Rect2(x,147,200,32),16,T.MINT,T.BOLD)
	for row in 9:
		var y:=181+row*38
		if row%2==0:T.frame(panel,Rect2(40,y,1010,38),Color("192942"))
		for col in 4:
			var x:int=[54,412,625,849][col]
			var w:int=[344,200,211,195][col]
			lines.append(T.label(panel,"",Rect2(x,y,w,38),19,T.PAPER if col==0 else Color("d2e4ff"),T.BOLD if col==0 else T.BODY))
	hint=T.label(panel,"",Rect2(54,531,996,32),18,T.MINT)
	note=T.label(panel,"",Rect2(54,563,983,24),15,Color("aac2dc"))
	T.label(panel,"←    →     CHANGE TAB",Rect2(52,603,278,36),18,T.PAPER,T.NARROW)
	T.label(panel,"LB   RB      /      L1   R1",Rect2(780,603,255,36),18,T.PAPER,T.NARROW,HORIZONTAL_ALIGNMENT_RIGHT)
	select(0)

func select(tab:int)->void:
	index=posmod(tab,NAMES.size())
	for i in tabs.size():
		tabs[i].get_child(0).color=T.SUN if i==index else Color("213753")
		tabs[i].get_child(1).add_theme_color_override("font_color",T.INK if i==index else T.PAPER)
	for i in lines.size():
		lines[i].text=ROWS[index][i/4][i%4].format(shortcuts)
		T.fit(lines[i],19,[337.,191.,204.,190.][i%4])
	hint.text=HINTS[index]
	note.text="* If Share or Create is unavailable, open the phone from Pause." if index==2 else ""
	if index in [0,4] and shortcuts.has("notes"):
		note.text=shortcuts.notes+"    Capture this screen and write a note for Codex."
	topic_changed.emit(index+1)

func handle(event:InputEvent)->bool:
	if not event.is_pressed() or event.is_echo():return false
	var key:Key=event.keycode if event is InputEventKey else KEY_NONE
	var btn:int=event.button_index if event is InputEventJoypadButton else -1
	if key in [KEY_LEFT,KEY_Q] or btn in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_LEFT_SHOULDER]:select(index-1)
	elif key in [KEY_RIGHT,KEY_E] or btn in [JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_RIGHT_SHOULDER]:select(index+1)
	else:return false
	return true
