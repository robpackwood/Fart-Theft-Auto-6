extends Control

const Press:=preload("res://scripts/press.gd")
const STONE:=Color("13233c")
const BLUE:=Color("294059")
const DIM:=Color("a7c1d8")
const HOT:=Color("ff826d")
var game:Node3D
var face:Label
var medal:Label
var clock:Label
var target:Label
var line:Label
var foot:Label
var go:Button
var back:Button
var again:Button
var rows:Array[Label]=[]
var gain:Array[Label]=[]
var plan:Control
var pins:Array[Label]=[]
var course:=PackedVector2Array()
var inks:Array[Color]=[BLUE,BLUE,BLUE,BLUE]

func setup(g:Node3D)->void:
	game=g
	name="CoastTimes"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var ui:Control=g.game_interface
	var shade:=ColorRect.new()
	shade.color=Color("08142898")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.frame(self,Rect2(136,74,1008,572),Color("0a1529f9"),BLUE,9,2)
	Press.strip(self,Rect2(113,51,449,72),Press.MANGO,18.)
	Press.text(self,"ISLAND DRIVE",Rect2(152,51,370,72),54,Press.INK)
	face=Press.text(self,"",Rect2(576,78,535,50),29,Press.PAPER,true,HORIZONTAL_ALIGNMENT_RIGHT)
	Press.strip(self,Rect2(168,148,178,38),Press.MINT,10.)
	medal=Press.text(self,"",Rect2(172,148,167,38),24,Press.INK,true,HORIZONTAL_ALIGNMENT_CENTER)
	clock=Press.text(self,"",Rect2(166,179,310,98),78,Press.PAPER)
	target=Press.text(self,"",Rect2(466,189,204,78),19,DIM,false,HORIZONTAL_ALIGNMENT_RIGHT)
	Press.text(self,"SECTOR",Rect2(172,285,175,28),14,DIM,false)
	Press.text(self,"TIME",Rect2(365,285,130,28),14,DIM,false,HORIZONTAL_ALIGNMENT_RIGHT)
	Press.text(self,"VS BEST LAP",Rect2(512,285,153,28),14,DIM,false,HORIZONTAL_ALIGNMENT_RIGHT)
	plan=Press.card(self,Rect2(707,150,400,350))
	plan.draw.connect(draw_route)
	for j in 385:
		var p:Vector2=g.city.island.loop[posmod(-j,384)]
		course.append(Vector2(197,173)+p*.2025)
	for j in 4:
		var y:=316.+j*46.
		Press.strip(self,Rect2(165,y,518,42),STONE,7.)
		Press.text(self,"%02d"%(j+1),Rect2(178,y,37,42),21,Press.MANGO)
		Press.text(self,g.coast_clock.HEADINGS[j],Rect2(218,y,176,42),20,Press.PAPER)
		rows.append(Press.text(self,"",Rect2(387,y,108,42),20,Press.PAPER,false,HORIZONTAL_ALIGNMENT_RIGHT))
		gain.append(Press.text(self,"",Rect2(500,y,165,42),17,DIM,false,HORIZONTAL_ALIGNMENT_RIGHT))
		var pin_at:=course[(j+1)*96]-Vector2(16,16)
		pins.append(Press.text(plan,str(j+1),Rect2(pin_at,Vector2(32,32)),19,Press.INK,true,HORIZONTAL_ALIGNMENT_CENTER))
	Press.text(plan,"GAS CITY",Rect2(66,111,260,54),39,Press.MINT,true,HORIZONTAL_ALIGNMENT_CENTER)
	Press.text(plan,"5,195  YD",Rect2(66,163,260,28),17,Press.PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)
	Press.text(plan,"GOLD     3:10",Rect2(66,207,260,27),17,Press.MANGO,false,HORIZONTAL_ALIGNMENT_CENTER)
	line=Press.text(self,"",Rect2(168,502,939,40),19,Press.MINT,false)
	foot=Press.text(self,"",Rect2(167,640,947,54),17,Press.PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)
	foot.add_theme_constant_override("outline_size",6)
	foot.add_theme_color_override("font_outline_color",Color("0a1529f2"))
	again=ui._menu_button(self,"RESTART LAP","EAST POINT",Vector2(189,565),Press.MANGO)
	back=ui._menu_button(self,"FREE ROAM","END LAP",Vector2(706,565),Press.MINT)
	go=ui._menu_button(self,"KEEP DRIVING","RESUME",Vector2(706,565),Press.MINT)
	var buttons:Array[Button]=[again,back,go]
	ui._enable_menu_focus(buttons)
	again.pressed.connect(restart)
	back.pressed.connect(cruise)
	go.pressed.connect(close)

func draw_route()->void:
	for i in 10:
		plan.draw_line(Vector2(12,i*38.),Vector2(390,i*38.),Color("29405966"),1.)
		plan.draw_line(Vector2(28+i*38.,0),Vector2(28+i*38.,342),Color("29405966"),1.)
	plan.draw_colored_polygon(course.slice(0,384),STONE)
	plan.draw_polyline(course,Color("070d18"),12.,true)
	for j in 4:
		plan.draw_polyline(course.slice(j*96,(j+1)*96+1),inks[j],5.5,true)
		var p:=course[(j+1)*96]
		plan.draw_circle(p,19.,Color("070d18"),true,-1.,true)
		plan.draw_circle(p,15.,inks[j],true,-1.,true)

func present(g:Node3D,lap:RefCounted)->void:
	var done:bool=lap.finished
	var elapsed:=roundi(g.coast_elapsed*1000.)
	face.text="NEW PERSONAL BEST" if done and lap.record_run else "FULL CIRCUIT" if done else "LAP PAUSED"
	clock.text=lap.timecode(elapsed)
	medal.text=lap.PRIZE[lap.grade(elapsed)] if done else "%d%%"%mini(g.coast_next*100/384,100)
	target.text="SILVER   4:00\nBRONZE   5:00" if lap.previous.is_empty() else "PREVIOUS BEST\n"+lap.timecode(lap.previous[-1])
	for j in 4:
		var at:=(j+1)*96
		var start:=at-96 if j>0 else 0
		inks[j]=Color("6f87a0")
		rows[j].text="—"
		gain[j].text="—"
		if at<lap.marks.size():
			var ms:int=lap.marks[at]-(lap.marks[start] if start else 0)
			rows[j].text=lap.timecode(ms)
			inks[j]=Press.MINT
			if not lap.previous.is_empty():
				var gap:int=ms-lap.previous[at]+(lap.previous[start] if start else 0)
				gain[j].text=lap.margin(gap)
				if gap>0:inks[j]=HOT
		elif j==maxi(0,g.coast_next-1)/96:
			inks[j]=Press.MANGO
			gain[j].text="IN PROGRESS"
		gain[j].add_theme_color_override("font_color",inks[j])
	plan.queue_redraw()
	back.visible=not done
	go.visible=done
	go.get_child(1).text="FREE ROAM"
	again.get_child(0).text="ONE MORE LAP" if done else "RESTART LAP"
	if done:
		line.text="+6,000 POINTS     •     "+(g.wallet.dollars(lap.paid)+"     •     " if lap.paid else "")+"You passed wind in every direction."
		foot.text="New sticker    •    I LAPPED MY OWN FART" if lap.previous.is_empty() else "Your best complete lap sets the pace for each sector."
		if not lap.saved:foot.text="Best time could not be saved. Check available space."
	else:
		line.text="Every green checkpoint refills your tank. Finish at East Point Light."
		foot.text="Circle / Esc    •    Resume lap"
	set_visible(true)
	g.game_interface.gameplay.hide()
	again.grab_focus()

func close()->void:
	hide()
	game.game_interface.gameplay.show()
	if game.coast_clock.finished:game.coast_clock.leave(game)

func restart()->void:
	hide()
	game.game_interface.gameplay.show()
	if game.coast_clock.reset(game):game.campaign.replay_here("coast")

func cruise()->void:
	close()
	game.coast_clock.leave(game)
	game.campaign.left("coast")
	game.update_hud()
