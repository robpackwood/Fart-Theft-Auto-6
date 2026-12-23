extends RefCounted

const HEAD := preload("res://assets/type/BarlowCondensed-BlackItalic.ttf")
const NARROW := preload("res://assets/type/BarlowCondensed-ExtraBold.ttf")
const BODY := preload("res://assets/type/Barlow-SemiBold.ttf")
const BOLD := preload("res://assets/type/Barlow-Bold.ttf")
const PAPER := Color("fff8e8")
const MINT := Color("69f6d9")
const SUN := Color("ffcf43")
const INK := Color("0c1222")
const CORAL := Color("ff5263")

static func label(parent:Node, words:String, rect:Rect2, points:int, color:=PAPER, face:Font=BODY, align:=HORIZONTAL_ALIGNMENT_LEFT)->Label:
	var node:=Label.new()
	node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_override("font",face)
	node.add_theme_font_size_override("font_size",points)
	node.add_theme_color_override("font_color",color)
	node.horizontal_alignment=align
	node.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	node.text=words
	node.position=rect.position
	node.size=rect.size
	parent.add_child(node)
	return node

static func fit(node:Label,max_size:int,limit:float)->void:
	var pen:Font=node.get_theme_font("font")
	var w:=pen.get_string_size(node.text,HORIZONTAL_ALIGNMENT_LEFT,-1,max_size).x
	node.add_theme_font_size_override("font_size",mini(max_size,floori(max_size*limit/maxf(w,1.))))

static func frame(parent:Node,rect:Rect2,fill:Color,radius:=0,border:=0,stroke:=Color.TRANSPARENT)->Panel:
	var box:=StyleBoxFlat.new()
	box.set_corner_radius_all(radius)
	box.set_border_width_all(border)
	box.bg_color=fill
	box.border_color=stroke
	box.anti_aliasing=radius>0
	var panel:=Panel.new()
	panel.position=rect.position
	panel.size=rect.size
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel",box)
	parent.add_child(panel)
	return panel

static func inert_button(parent:Node,rect:Rect2)->Button:
	var b:=Button.new()
	b.position=rect.position
	b.size=rect.size
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.focus_mode=Control.FOCUS_NONE
	for state in ["normal","focus","hover","disabled","pressed","hover_pressed"]:
		b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	parent.add_child(b)
	return b
