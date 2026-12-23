extends ColorRect

const Units := preload("res://scripts/units.gd")

const Press:=preload("res://scripts/press.gd")
const Wallet:=preload("res://scripts/wallet.gd")
var ui:Control
var game:Node3D
var cash:Label
var status:Label
var browse:Button
var sticker_button:Button
var sticker_list:ItemList
var sticker_ids:Array[int]=[]
var heading:Label
var subtitle:Label
var hint:Label
var fitting:=false
var rows:Array[Button]=[]
var stars:Array=[]
var costs:Array[Label]=[]
var controls:Array[Button]=[]
var preview:=preload("res://scripts/showroom.gd").new()
var model:Label
var max_mph:Label
var balance:int
var current:=0
var choices:Array[Node3D]=[]
var shortcut:=false
var scroll_lock:=0.
var previous_cull:=0
var notes:=[
	"Two tailpipes. One very nervous passenger.",
	"The turbo is spooling. So is your small intestine.",
	"Stops on a dime. Bring a spare pair of shorts.",
	"Reinforced bumpers. We’re still working on the seat."
]

func build(owner_ui:Control)->void:
	ui=owner_ui
	game=ui.story_owner
	name="DentAndDenial"
	ui.add_child(self)
	color=Color("080e20")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Press.strip(self,Rect2(0,0,1280,6),Press.MINT,0.)
	Press.strip(self,Rect2(48,28,160,27),Press.MANGO,8.)
	Press.text(self,"DENT & DENIAL",Rect2(48,27,160,28),17,Press.INK,true,HORIZONTAL_ALIGNMENT_CENTER)
	heading=Press.text(self,"PERFORMANCE GARAGE",Rect2(48,58,792,70),55,Press.PAPER)
	Press.text(self,"AVAILABLE CASH",Rect2(910,31,323,22),15,Press.MINT,false,HORIZONTAL_ALIGNMENT_RIGHT)
	cash=Press.text(self,"",Rect2(852,52,381,65),48,Press.MINT,true,HORIZONTAL_ALIGNMENT_RIGHT)
	subtitle=Press.text(self,"All cars   /   Bonuses per level",Rect2(51,123,532,33),18,Color("b9cbe0"),false)
	for i in Wallet.KITS.size():_row(i)
	var stage_frame:Panel=ui.frame(self,Rect2(586,128,646,460),Color("101934"),Color("344560"),5,1)
	preview.position=Vector2(1,1)
	stage_frame.add_child(preview)
	Press.strip(stage_frame,Rect2(1,369,644,2),Color("314464"),0.)
	model=Press.text(stage_frame,"",Rect2(26,379,374,40),29,Press.PAPER)
	Press.text(stage_frame,"DRAG OR USE RIGHT STICK TO ROTATE",Rect2(28,415,385,28),13,Color("a4c9de"),false)
	max_mph=Press.text(stage_frame,"",Rect2(402,377,212,45),30,Press.MINT,true,HORIZONTAL_ALIGNMENT_RIGHT)
	Press.text(stage_frame,"TOP SPEED  /  NO BOOST",Rect2(378,416,238,26),13,Color("a4c9de"),false,HORIZONTAL_ALIGNMENT_RIGHT)
	status=Press.text(self,"",Rect2(51,584,555,54),17,Press.MANGO,false)
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	hint=Press.text(self,"Earn cash from story gigs, deliveries, rides and races.",Rect2(51,636,555,34),18,Color("b9cbe0"),false)
	var back:=_small("BACK",Rect2(1049,618,183,53),Press.PAPER)
	back.pressed.connect(close)
	browse=_small("NEXT CAR",Rect2(841,618,190,53),Press.MINT)
	browse.pressed.connect(cycle)
	sticker_button=_small("STICKERS",Rect2(625,618,197,53),Press.MANGO)
	sticker_button.pressed.connect(_fit)
	_stickers()
	controls=rows.duplicate()
	controls.append(sticker_button)
	controls.append(browse)
	controls.append(back)
	for i in controls.size():
		var item:=controls[i]
		item.focus_neighbor_top=item.get_path_to(controls[i-1])
		item.focus_neighbor_bottom=item.get_path_to(controls[(i+1)%controls.size()])
		item.focus_next=item.focus_neighbor_bottom
		item.focus_previous=item.focus_neighbor_top
		item.focus_neighbor_left=item.get_path_to(browse if item==back else sticker_button if item==browse else item)
		item.focus_neighbor_right=item.get_path_to(back if item==browse else browse if item==sticker_button else item)
	hide()

func _stickers()->void:
	sticker_list=ItemList.new()
	sticker_list.position=Vector2(49,168)
	sticker_list.size=Vector2(514,417)
	sticker_list.add_theme_stylebox_override("panel",ui.style(Color("16223c"),Color("30425b"),5,1))
	sticker_list.add_theme_stylebox_override("focus",ui.style(Color.TRANSPARENT,Press.MANGO,4,3))
	for key in ["selected","selected_focus"]:
		sticker_list.add_theme_stylebox_override(key,ui.style(Press.MINT,Press.MINT,3,1))
	sticker_list.add_theme_font_override("font",Press.typeface(false))
	sticker_list.add_theme_font_size_override("font_size",19)
	sticker_list.add_theme_color_override("font_color",Press.PAPER)
	sticker_list.add_theme_color_override("font_selected_color",Press.INK)
	sticker_list.add_theme_constant_override("v_separation",19)
	sticker_list.item_selected.connect(_sample)
	sticker_list.item_activated.connect(_apply)
	add_child(sticker_list)
	sticker_list.hide()

func _fit()->void:
	if fitting:
		if not sticker_list.get_selected_items().is_empty():_apply(sticker_list.get_selected_items()[0])
		return
	fitting=true
	sticker_list.clear()
	sticker_ids=game.bumper_stickers.unlocked(game)
	sticker_ids.push_front(-1)
	for id in sticker_ids:
		sticker_list.add_item("  NO STICKER" if id<0 else "  "+game.bumper_stickers.TEXTS[id])
	for row in rows:row.hide()
	heading.text="BUMPER STICKERS"
	subtitle.text="%d unlocked    /    Select to preview"%(sticker_ids.size()-1)
	hint.text="Earn more by completing jobs around the island."
	sticker_button.get_child(0).text="APPLY"
	sticker_list.show()
	_fitting_room()

func _fitting_room()->void:
	var car:=choices[current]
	var ix:=maxi(0,sticker_ids.find(car.get_meta("sticker",-1)))
	preview.load_car(car,true)
	sticker_list.grab_focus()
	sticker_list.select(ix)
	sticker_list.ensure_current_is_visible()
	_sample(ix)

func _sample(ix:int)->void:
	if not fitting or ix<0 or ix>=sticker_ids.size():return
	var id:=sticker_ids[ix]
	game.bumper_stickers.apply(game.city,preview.vinyl,id)
	var equipped:bool=choices[current].get_meta("sticker",-1)==id
	var action:="Fitted" if equipped else "Cross to fit" if game.using_pad else "Enter to fit"
	status.text=action+"    /    "+("Clean bumper" if id<0 else game.bumper_stickers.TEXTS[id])
	game.sound.select_tick()

func _apply(ix:int)->void:
	if not fitting or ix<0 or ix>=sticker_ids.size():return
	game.bumper_stickers._equip(game,choices[current],sticker_ids[ix])
	_show_upgrades()
	status.text="Sticker removed." if sticker_ids[ix]<0 else "Fitted    /    "+game.bumper_stickers.TEXTS[sticker_ids[ix]]
	game.sound.refill()

func _show_upgrades()->void:
	fitting=false
	sticker_list.hide()
	for row in rows:row.show()
	heading.text="PERFORMANCE GARAGE"
	subtitle.text="All cars   /   Bonuses per level"
	hint.text="Earn cash from story gigs, deliveries, rides and races."
	sticker_button.get_child(0).text="STICKERS"
	preview.load_car(choices[current])
	sticker_button.grab_focus()
	describe(0)

func _small(words:String,rect:Rect2,tint:Color)->Button:
	var b:=Button.new()
	b.position=rect.position
	b.size=rect.size
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal",ui.style(tint,tint,4,0))
	b.add_theme_stylebox_override("hover",ui.style(Press.ACID,Press.ACID,4,0))
	b.add_theme_stylebox_override("pressed",ui.style(Press.MANGO,Press.MANGO,4,0))
	b.add_theme_stylebox_override("focus",ui.style(Color.TRANSPARENT,Press.MANGO,4,4))
	add_child(b)
	Press.text(b,words,Rect2(Vector2.ZERO,b.size),24,Press.INK,true,HORIZONTAL_ALIGNMENT_CENTER)
	return b

func _row(i:int)->void:
	var b:=Button.new()
	b.position=Vector2(49,168+i*107)
	b.size=Vector2(514,96)
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal",ui.style(Color("16223c"),Color("30425b"),5,1))
	b.add_theme_stylebox_override("hover",ui.style(Color("243751"),Press.MINT,5,2))
	b.add_theme_stylebox_override("pressed",ui.style(Color("234b58"),Press.ACID,5,2))
	b.add_theme_stylebox_override("focus",ui.style(Color.TRANSPARENT,Press.MINT,5,3))
	add_child(b)
	Press.text(b,Wallet.KITS[i][0],Rect2(22,8,241,43),28,Press.PAPER)
	Press.text(b,Wallet.KITS[i][1],Rect2(22,49,488,32),16,Color("c3d6ec"),false)
	costs.append(Press.text(b,"",Rect2(328,9,159,41),24,Press.MINT,true,HORIZONTAL_ALIGNMENT_RIGHT))
	var bars:=[]
	for n in 3:bars.append(Press.strip(b,Rect2(250+29*n,22,25,13),Press.MINT,3.))
	stars.append(bars)
	b.pressed.connect(purchase.bind(i))
	b.focus_entered.connect(describe.bind(i))
	b.mouse_entered.connect(describe.bind(i))
	rows.append(b)

func describe(i:int)->void:
	if game.wallet.error!="":
		status.text=game.wallet.error
		return
	var price:int=game.wallet.cost(i)
	if price<0:status.text="Fully upgraded. "+notes[i]
	elif price>game.wallet.balance:status.text="Need %s more for level %d."%[Wallet.dollars(price-game.wallet.balance),game.wallet.levels[i]+1]
	else:status.text="Install level %d for %s   •   %s"%[game.wallet.levels[i]+1,Wallet.dollars(price),"Cross" if game.using_pad else "Click or Enter"]

func purchase(index:int)->void:
	if not visible or scroll_lock>0.:return
	if game.wallet.install(index):
		game.sound.cue(true)
		scroll_lock=.32
		refresh()
		status.text="Level %d fitted. "%game.wallet.levels[index]+notes[index]
	else:describe(index)

func refresh()->void:
	cash.text=Wallet.dollars(game.wallet.balance)
	for i in rows.size():
		var price:int=game.wallet.cost(i)
		costs[i].text="MAX" if price<0 else Wallet.dollars(price)
		costs[i].add_theme_color_override("font_color",Press.ACID if price<0 else (Press.MANGO if price>game.wallet.balance else Press.MINT))
		for j in 3:stars[i][j].color=Press.MINT if j<game.wallet.levels[i] else Color("3a4f70")
	var spec:Dictionary=game.wallet.handling(choices[current].get_meta("handling"))
	model.text="FART CART" if choices[current]==game.lunch.cart else spec.name
	max_mph.text="%d MPH"%roundi(Units.mph(spec.top))

func open(from_world:=false)->void:
	if visible or game.immersion.active or game.dash.active:return
	shortcut=from_world
	if not game.paused:game._toggle_pause()
	previous_cull=game.camera.cull_mask
	game.camera.cull_mask=0
	choices.clear()
	if game.current_car:choices.append(game.current_car)
	var seen:Dictionary={}
	if game.current_car and game.current_car!=game.lunch.cart:seen[game.current_car.get_meta("handling").name]=true
	for car:Node3D in game.cars:
		if car==game.current_car or car==game.police or not car.visible or game.rollovers.is_active(car):continue
		var key:String="FART CART" if car==game.lunch.cart else car.get_meta("handling").name
		if not seen.has(key):
			seen[key]=true
			choices.append(car)
	current=0
	scroll_lock=.12
	show()
	move_to_front()
	preview.load_car(choices[0])
	refresh()
	rows[0].grab_focus()
	describe(0)

func cycle()->void:
	current=(current+1)%choices.size()
	if fitting:_fitting_room()
	else:preview.load_car(choices[current])
	refresh()

func close()->void:
	if fitting:
		_show_upgrades()
		return
	hide()
	preview.sleep()
	game.camera.cull_mask=previous_cull
	if shortcut:game._toggle_pause()
	else:ui.shop_button.grab_focus()

func _process(dt:float)->void:
	if not visible:return
	scroll_lock=maxf(0.,scroll_lock-dt)
	var turn:float=game.axis(JOY_AXIS_RIGHT_X)
	if absf(turn)>.18:preview.rotate_car(turn*dt*2.55)

func handle(e:InputEvent)->void:
	if e.is_action_pressed("ui_cancel") or (e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_B,JOY_BUTTON_START]) or (e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_U):
		close()
		get_viewport().set_input_as_handled()
	elif e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_X:
		_fit()
		get_viewport().set_input_as_handled()
	elif e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_Y:
		cycle()
		get_viewport().set_input_as_handled()
