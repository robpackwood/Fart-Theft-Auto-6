extends RefCounted

# The beat and the on-screen strip use the same normalized exposure.
const T:=preload("res://scripts/air_type.gd")
var slab:Panel
var legend:Label
var screen:Panel
var aim:Panel
var marks:Array[Panel]=[]
var rail:Panel
var line:Panel
var prompt:Label
var side:Label
var flash:Label
var life:=.0
var spoken:=.0
var letter:Panel
var words:Label
var g:Node3D

func setup(host:Node3D)->void:
	g=host
	var base:Control=g.game_interface.gameplay
	slab=T.frame(base,Rect2(425,14,430,78),Color("0b1128ed"),11,1,Color("777395ae"))
	base.move_child(slab,g.destination_map.get_index())
	var bug:=T.frame(slab,Rect2(9,10,92,28),Color("d93c4d"),6)
	legend=T.label(bug,"TAKE  01",Rect2(0,0,92,28),17,T.PAPER,T.BOLD,HORIZONTAL_ALIGNMENT_CENTER)
	side=T.label(slab,"",Rect2(115,6,299,34),19,T.PAPER,T.BOLD,HORIZONTAL_ALIGNMENT_CENTER)
	screen=T.frame(slab,Rect2(11,42,408,30),Color("242f4b"),5)
	rail=T.frame(screen,Rect2(6,6,396,18),Color("48546e"),4)
	aim=T.frame(rail,Rect2(142,0,104,18),T.MINT,3)
	line=T.frame(rail,Rect2(0,-4,6,26),T.PAPER,3,1,T.INK)
	prompt=T.label(screen,"",Rect2(0,-1,408,31),20,T.SUN,T.NARROW,HORIZONTAL_ALIGNMENT_CENTER)
	for i in 3:marks.append(T.frame(slab,Rect2(123+i*97,35,91,3),T.INK))
	flash=T.label(slab,"",Rect2(-48,87,526,48),38,T.MINT,T.HEAD,HORIZONTAL_ALIGNMENT_CENTER)
	flash.add_theme_color_override("font_outline_color",T.INK)
	flash.add_theme_constant_override("outline_size",8)
	letter=T.frame(base,Rect2(265,582,750,52),Color("10142bed"),14,1,Color("8a97b4b1"))
	base.move_child(letter,g.destination_map.get_index())
	T.label(letter,"LEN",Rect2(0,0,89,52),21,T.SUN,T.NARROW,HORIZONTAL_ALIGNMENT_CENTER)
	words=T.label(letter,"",Rect2(91,0,643,52),20,T.PAPER,T.BODY)
	stop()

func post(text:String,tint:=T.MINT,length:=.68)->void:
	flash.text=text
	flash.add_theme_color_override("font_color",tint)
	life=length
	flash.show()

func say(text:String)->void:
	if g.game_interface.local_call:g.game_interface.local_call.hide()
	words.text=text
	T.fit(words,20,635.)
	spoken=maxf(3.45,g.sound.voices.say(text))
	letter.show()

func stop()->void:
	life=.0
	spoken=.0
	letter.hide()
	slab.hide()
	flash.hide()
	g.sound.voices.dialogue.stop()

func draw(job:RefCounted,dt:float)->void:
	life=maxf(.0,life-dt)
	spoken=maxf(.0,spoken-dt)
	letter.visible=spoken>.0
	slab.show()
	flash.visible=life>.0
	flash.modulate.a=smoothstep(.0,.14,life)
	legend.text="TAKE  %02d"%mini(99,job.takes+1)
	var beat:bool=job.stage==2
	rail.visible=beat
	prompt.visible=not beat
	for i in 3:
		marks[i].visible=beat
		marks[i].get_theme_stylebox("panel").bg_color=T.MINT if job.notes>i else Color("795863")
	var green:bool=beat and job.on_cue()
	side.add_theme_color_override("font_color",T.MINT if green or job.finishing else T.PAPER)
	if beat:
		var center:float=job.beat()
		var width:float=job.allowance()
		aim.position.x=(center-width)*396.
		aim.size.x=2.*width*396.
		line.position.x=job.fraction()*396.-3.
		var f:="RB" if g.using_pad else "F"
		var action:="FART NOW   [%s]"%f if green else "Watch the green zone"
		if job.meter<-.193:action="Get ready   /   [%s]"%f
		side.text=action+"   /   %d of 3"%job.notes
	elif job.stage==0:
		side.text="SOUNDSTAGE   02"
		prompt.text="Find the purple gas can at PROPS"
	elif job.stage==1:
		side.text="ON YOUR MARK    /    %.1f s"%maxf(.0,job.left)
		prompt.text="Watch for the camera on the rails"
	elif job.finishing:
		side.text="THAT’S A WRAP"
		prompt.text="Clean take   /   +500" if job.takes==0 and job.errors==0 else "Best Supporting Gas   /   +200"
	else:
		side.text="CLEAR THE SET    /    %.1f s"%maxf(.0,job.left)
		prompt.text="Avoid the red lane!" if job.threat() else "Run through the green finish line"
