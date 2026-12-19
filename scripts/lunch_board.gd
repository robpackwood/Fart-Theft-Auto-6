extends Control

# Order pad, receipt and cash-out all use the existing modal pause.
const Press := preload("res://scripts/press.gd")
const INK := Color("18293b")
const NIGHT := Color("0e1a2a")
const CREAM := Color("fff3d3")
const RED := Color("bd2e35")
const GOLD := Color("ffca54")
const WATER := Color("83eed8")
const MENU := ["FONDUE OR DIE", "HUSH PUPPIES", "THE COMFORTER", "JUST EAT", "KITCHEN SHIFT", "BACK TO THE STREET"]
const ICON := preload("res://scripts/mode_icon.gd")
var g:Node3D
var slips:Array[Button] = []
var fills:Array[Polygon2D] = []
var stamps:Array[Label] = []
var amounts:Array[Label] = []
var table:Label
var dish:Label
var details:Label
var pay:Label
var record:Label
var action:Label
var footer:Label
var section:Label
var selection := -1
var receipt := false
var pad := false

func build(game:Node3D) -> void:
	g = game
	name = "OrderPad"
	var overlay:ColorRect = g.game_interface.choice_overlay
	overlay.add_child(self)
	overlay.visibility_changed.connect(_closed)
	position = Vector2(177,92)
	size = Vector2(926,536)
	Press.strip(self,Rect2(6,10,926,536),Color("080b1ec9"),0.)
	Press.strip(self,Rect2(0,0,926,536),CREAM,0.)
	Press.strip(self,Rect2(0,0,554,105),RED,0.)
	# The little enamel pot carries over from the swinging street sign.
	Press.disc(self,Vector2(66,53),36.,CREAM)
	Press.disc(self,Vector2(66,53),33.,RED)
	var icon := ICON.new()
	icon.mode = 11
	icon.position = Vector2(66,55)
	icon.scale = Vector2.ONE*1.89
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	icon.modulate = CREAM
	add_child(icon)
	_label("THE   DUTCH   OVEN",Rect2(121,12,395,27),18,CREAM)
	_label("LUNCH RUSH",Rect2(118,28,400,70),51,CREAM,true)
	for row in 2:
		for i in 28:
			Press.strip(self,Rect2((i*2+row)*9.892857,105+row*9,9.9,9),RED,0.)
	section = _label("OUT FOR DELIVERY",Rect2(32,135,475,25),15,RED)
	for i in MENU.size():_line(i)
	for i in slips.size():
		var b := slips[i]
		b.focus_neighbor_bottom = b.get_path_to(slips[(i+1)%slips.size()])
		b.focus_neighbor_top = b.get_path_to(slips[i-1])
	Press.strip(self,Rect2(554,0,372,536),INK,0.)
	Press.strip(self,Rect2(569,15,342,506),NIGHT,0.)
	for i in 26:
		Press.disc(self,Vector2(554,18+i*20),3.6,INK)
	for i in 19:
		Press.strip(self,Rect2(595+i*15.6,110,9,2),Color("67716e"),0.)
		Press.strip(self,Rect2(595+i*15.6,328,9,2),Color("67716e"),0.)
	table = _label("",Rect2(596,38,289,26),15,WATER)
	dish = _label("",Rect2(594,61,296,43),30,CREAM,true)
	details = _label("",Rect2(596,125,290,184),19,CREAM)
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_theme_constant_override("line_spacing",4)
	pay = _label("",Rect2(596,345,290,30),18,GOLD)
	record = _label("",Rect2(596,377,290,25),16,WATER)
	Press.strip(self,Rect2(587,433,304,61),GOLD,9)
	action = _label("",Rect2(593,433,292,61),22,INK,true,HORIZONTAL_ALIGNMENT_CENTER)
	action.mouse_filter = MOUSE_FILTER_STOP
	action.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	action.gui_input.connect(_action_input)
	footer = _label("",Rect2(32,491,490,25),15,INK)
	hide()

func _label(words:String, rect:Rect2, points:int, tint:Color, large:=false, align:=HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	return Press.text(self,words,rect,points,tint,large,align)

func _line(i:int) -> void:
	var item := Button.new()
	item.position = Vector2(26,165+53*i)
	item.size = Vector2(498,48)
	item.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	for state in ["normal","focus","pressed","hover","hover_pressed"]:
		item.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	add_child(item)
	slips.append(item)
	fills.append(Press.strip(item,Rect2(0,0,498,48),CREAM,6))
	stamps.append(Press.text(item,"0%d"%(i+1) if i<3 else "+ " if i==3 else "★" if i==4 else "×",Rect2(17,0,44,48),18,RED,false))
	Press.text(item,MENU[i],Rect2(66,0,312,48),26,INK)
	amounts.append(Press.text(item,"",Rect2(355,0,119,48),18,INK,false,HORIZONTAL_ALIGNMENT_RIGHT))
	item.mouse_entered.connect(item.grab_focus)
	item.focus_entered.connect(_select.bind(i))
	item.pressed.connect(_order.bind(i))

func _closed() -> void:
	var overlay:ColorRect = g.game_interface.choice_overlay
	if overlay.visible or not visible:return
	hide()
	overlay.get_child(0).show()

func open(last:=false) -> void:
	receipt = last
	var overlay:ColorRect = g.game_interface.choice_overlay
	overlay.get_child(0).hide()
	overlay.show()
	show()
	var job:RefCounted = g.lunch
	for i in 3:
		amounts[i].text = "$%d"%job.PAY[i]
		stamps[i].text = "★" if job.gold[i] else "0%d"%(i+1)
	amounts[3].text = "FREE"
	amounts[4].text = "PLAY"
	amounts[5].text = "BACK"
	section.text = "TAKE AN ORDER   /   GRAB A BITE   /   WORK A SHIFT"
	if job.total:
		var count:int = job.gold.count(true)
		section.text = "★    FART À LA CARTE STICKER UNLOCKED" if count==3 else "%d / 3  ★     Perfect all three for a bumper sticker"%count
	_controls()
	selection = -1
	var first:int = 5 if last else job.next_order()
	slips[first].grab_focus()
	_select(first)

func _controls() -> void:
	pad = g.using_pad
	footer.text = "D-pad    Choose       Cross    Confirm       Circle    Leave" if pad else "↑  ↓    Choose       Enter    Confirm       Esc    Leave"

func refresh_controls() -> void:
	if not visible or pad==g.using_pad or selection<0:return
	_controls()
	var i := selection
	selection = -1
	_select(i)

func _select(i:int) -> void:
	if i==selection:return
	if selection>=0:g.sound.select_tick()
	selection = i
	for j in slips.size():
		fills[j].color = GOLD if j==i else Color("f5e6c6") if j%2==0 else CREAM
	var job:RefCounted = g.lunch
	var accept := "Cross" if g.using_pad else "ENTER"
	if i<3:
		table.text = "DELIVER TO    /    0%d"%(i+1)
		dish.text = job.SHOPS[i]
		details.text = job.brief(i)
		pay.text = "Base $%d    +    tips"%job.PAY[i]
		record.text = "Best run    %.1f s"%job.best[i] if job.best[i]>0. else "No deliveries yet"
		action.text = "[%s]   TAKE ORDER"%accept
	elif i==3:
		table.text = "STAFF MEAL" if receipt else "EAT IN"
		dish.text = "BOTTOMLESS BEANS"
		details.text = "$12 fills your gas tank.\n\nThe second helping is why we bolt the chairs down."
		pay.text = "Meal    $12"
		record.text = "Gas    %d%%   →   100%%"%roundi(g.gas)
		action.text = "[%s]   DIG IN"%accept
	elif i==4:
		table.text = "KITCHEN SHIFT"
		dish.text = "PASS THE GAS"
		details.text = "Three pots of beans. Vent each one when the gauge turns green.\n\nBlow three lids and you’re fired."
		pay.text = "First win   $300    /    Clean   $200"
		if g.wallet.completed.has("stove"):pay.text="No early taps or spills   +$200"
		if g.wallet.completed.has("stove-clean"):pay.text="All shift bonuses paid"
		record.text = "Best shift    %d points"%job.top if job.top>0 else "No shifts yet"
		action.text = "[%s]   CLOCK IN"%accept
	else:
		table.text = "TABLE FOR TOOT"
		dish.text = "FREE ROAM"
		details.text = "Find us on the map under The Dutch Oven. We’re open all night. So are the windows."
		pay.text = "Orders delivered    %d"%job.total
		record.text = "Perfect orders    %d / 3"%job.gold.count(true)
		action.text = "[%s]   FREE ROAM"%accept
		if receipt:
			table.text = job.customer()
			dish.text = "SPECIAL DELIVERY!" if job.perfect else "ORDER DELIVERED"
			details.text = job.review()
			pay.text = job.receipt_text
			record.text = ("New best    " if job.new_best else "Time    ")+"%.1f s"%job.elapsed

func _action_input(event:InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		_order(selection)

func _order(i:int) -> void:
	if not is_visible_in_tree():return
	g.game_interface.close_choice()
	if i<3:g.lunch.take(i)
	elif i==3:g.lunch.meal()
	elif i==4:g.lunch.clock_in()
