extends RefCounted

const Ink:=preload("res://scripts/press.gd")
const WARN:=Color("ff6a37")
var alert:Control
var route:Label
var seconds:Label
var track:ColorRect
var curtain:ColorRect
var incident:Label
var tale:Label
var restart:Label

func build(ui:Control)->void:
	alert=Ink.card(ui.gameplay,Rect2(442,471,396,61))
	Ink.strip(alert,Rect2(0,0,396,61),Color("160e1df4"),9.)
	Ink.strip(alert,Rect2(0,0,87,61),WARN,9.)
	seconds=Ink.text(alert,"",Rect2(0,-1,86,61),33,Ink.INK,true,HORIZONTAL_ALIGNMENT_CENTER)
	route=Ink.text(alert,"",Rect2(97,1,282,53),24,Ink.PAPER,true,HORIZONTAL_ALIGNMENT_CENTER)
	track=ColorRect.new()
	track.position=Vector2(87,52)
	track.color=WARN
	track.mouse_filter=Control.MOUSE_FILTER_IGNORE
	alert.add_child(track)
	alert.hide()
	curtain=ColorRect.new()
	ui.add_child(curtain)
	ui.move_child(curtain,ui.gameplay.get_index())
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain.name="LastGasp"
	curtain.mouse_filter=Control.MOUSE_FILTER_IGNORE
	curtain.color=Color("180e20b0")
	var tag:=Ink.card(curtain,Rect2(240,222,800,268))
	Ink.strip(tag,Rect2(271,8,258,32),WARN,7.)
	Ink.text(tag,"GAS CITY   /   LAST GASP",Rect2(250,6,300,36),22,Ink.INK,true,HORIZONTAL_ALIGNMENT_CENTER)
	incident=Ink.outline(Ink.text(tag,"",Rect2(0,42,800,96),84,Ink.PAPER,true,HORIZONTAL_ALIGNMENT_CENTER),7)
	tale=Ink.outline(Ink.text(tag,"",Rect2(-94,145,988,46),26,Ink.PAPER,false,HORIZONTAL_ALIGNMENT_CENTER),5)
	restart=Ink.text(tag,"",Rect2(0,207,800,42),22,Ink.MINT,true,HORIZONTAL_ALIGNMENT_CENTER)
	curtain.hide()

func warn(left:float,total:float,prompt:String)->void:
	alert.show()
	seconds.text="%.1f"%maxf(.0,left)
	route.text=prompt
	track.size=Vector2(293.*clampf(left/total,0.,1.),4.)
	track.color=Ink.MANGO if left>3. else WARN

func result(title:String,line:String,hint:String)->void:
	alert.hide()
	incident.text=title
	tale.text=line
	restart.text=hint
	curtain.modulate.a=.0
	curtain.show()
