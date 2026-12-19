extends RefCounted

# Small release prints share a single texture while the panel is open.
# The 4K title reel can continue cycling without keeping all its shots.
const T:=preload("res://scripts/air_type.gd")
const P:=preload("res://scripts/press.gd")
const CARDS:=[
	[4,"LEARN THE ROPES","Find keyboard, Xbox and PlayStation controls for the street, the subway and everything in between."],
	[2,"ON THE AIR","Switch the soundtrack on or off. The Soundtrack page in the pause menu also lets you change the voice volume."],
	[1,"ISLAND VIEW","Switch between a fullscreen view and a window. The title artwork adapts to the shape of your display."],
	[6,"WET STREETS","Toggle city reflections on glass, cars and pavement. Try them in the rain after dark."],
	[5,"UNDER THE HOOD","Choose a frame limit and inspect recent slowdowns. Use Live Stats to see frame times as you play."],
	[3,"STREET EFFECTS","Choose whether hits leave blood effects. This won’t change the difficulty of a fight."],
	[2,"RECORD COLLECTION","Browse 242 tracks, play a favorite or shuffle the library. Artist and license details are on each record."],
	[4,"TOOT BOOTH","Audition all 40 sounds. Layer them into a loop, then take your favorite fart out on the town."],
	[0,"BACK TO THE SHOW","Return to the previous menu."]
]
# Use the same record art and actual PCM peaks as the two audio pages.
class Sleeve extends "res://scripts/record_art.gd":
	func _process(dt:float)->void:
		if not is_visible_in_tree():return
		spin=fposmod(spin+dt*2.5,TAU)
		queue_redraw()
	func _draw()->void:
		draw_set_transform(Vector2(-676.,-62.))
		_record(Crate.FUNK,T.SUN)

var vinyl:Control
var samples:Control
var print_tex:AtlasTexture
var caption:Label
var description:Label
var page_id:Label
var entries:Array[Button]=[]

func photo(parent:Control,box:Rect2,shot:int)->void:
	var pic:=TextureRect.new()
	pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	print_tex=AtlasTexture.new()
	print_tex.atlas=load("res://assets/type/title-prints.res")
	print_tex.filter_clip=true
	pic.texture=print_tex
	pic.position=box.position
	pic.size=box.size
	pic.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(pic)
	_show(shot)

func _show(i:int)->void:
	print_tex.region=Rect2(768*(i%3),432*(i/3),768,432)

func _studio(parent:Control,clips:Dictionary)->void:
	const Booth:=preload("res://scripts/toot_booth.gd")
	const Bank:=preload("res://scripts/raspberries.gd")
	var box:=Rect2(482,84,576,324)
	vinyl=T.frame(parent,box,Color("050b1aca"))
	var single:=Sleeve.new()
	single.mouse_filter=Control.MOUSE_FILTER_IGNORE
	vinyl.add_child(single)
	samples=T.frame(parent,box,Color("050b1ae2"))
	for i in 4:
		var id:StringName=[&"apology",&"sousaphone",&"elevator",&"zipper"][i]
		var y:=34.+i*67.
		var tint:Color=Booth.COLORS[i]
		T.frame(samples,Rect2(29,y,514,56),Color("152741"))
		P.strip(samples,Rect2(29,y,6,56),tint,0.)
		T.label(samples,Bank.NAMES[id].to_upper(),Rect2(54,y,166,56),25,tint,T.HEAD)
		var bars:=Booth.Waveform.new()
		bars.ink=tint
		bars.position=Vector2(234,y+6.)
		bars.scale=Vector2(1.76,2.48)
		bars.set_clip(clips[id])
		samples.add_child(bars)

func build(parent:Control,buttons:Array[Button],game:Node3D)->void:
	entries=buttons.duplicate()
	photo(parent,Rect2(482,84,576,324),4)
	_studio(parent,game.sound.raspberries.clips)
	P.strip(parent,Rect2(482,404,576,4),T.MINT,0.)
	page_id=T.label(parent,"",Rect2(480,421,563,27),16,T.MINT,T.BOLD)
	caption=T.label(parent,"",Rect2(480,449,566,59),48,T.PAPER,T.HEAD)
	description=T.label(parent,"",Rect2(482,514,562,91),21,Color("d2e2f4"))
	description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	description.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	P.strip(parent,Rect2(45,609,1010,1),Color("345376"),0.)
	T.label(parent,"↑  ↓    Choose       /       Enter   A   Cross    Select",Rect2(46,614,548,41),17,T.PAPER,T.BOLD)
	var footer:="Esc   B   Circle    Back" if game.running else "Title shortcuts       B    Benchmark       I    Stats"
	T.label(parent,footer,Rect2(580,614,474,41),17,Color("b9cce3"),T.BOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in entries.size():
		var b:=entries[i]
		b.position=Vector2(45,84+i*58)
		b.size=Vector2(397,50)
		b.get_child(0).position=Vector2(25,-1)
		b.get_child(1).position=Vector2(238,-1)
		b.get_child(1).size=Vector2(129,52)
		b.get_child(0).add_theme_font_override("font",T.HEAD)
		b.get_child(0).add_theme_font_size_override("font_size",27)
		b.get_child(1).add_theme_font_override("font",T.BOLD)
		b.get_child(1).add_theme_font_size_override("font_size",15)
		for state in ["normal","hover","pressed","focus","hover_pressed"]:
			var style:=StyleBoxFlat.new()
			style.skew=Vector2(.19,0)
			style.bg_color=T.SUN if state=="focus" or state=="pressed" else Color("203450") if state=="hover" else Color("15273f")
			if state=="focus":
				style.shadow_color=T.CORAL
				style.shadow_offset=Vector2(-4,4)
				style.shadow_size=1
			b.add_theme_stylebox_override(state,style)
		b.focus_entered.connect(highlight.bind(i))
		b.mouse_entered.connect(b.grab_focus)
	highlight(0)

func highlight(id:int)->void:
	for i in entries.size():
		entries[i].get_child(0).add_theme_color_override("font_color",T.INK if id==i else T.PAPER)
		entries[i].get_child(1).add_theme_color_override("font_color",T.INK if id==i else T.MINT)
	vinyl.visible=id==6
	samples.visible=id==7
	var card:Array=CARDS[id]
	_show(card[0])
	page_id.text="97.3    /    THE DRAFT                         %02d    /    %02d"%[id+1,entries.size()]
	caption.text=card[1]
	description.text=card[2]
