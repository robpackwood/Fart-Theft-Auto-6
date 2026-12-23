extends RefCounted

# Inked headings and clipped paper strips shared by the score, menus and broadcast.
const INK := Color("18112c")
const PAPER := Color("fff6df")
const MANGO := Color("ffca3b")
const MINT := Color("53f8da")
const PINK := Color("ff426e")
const ACID := Color("d2f936")
static var display: Font
static var copy: Font

static func typeface(big: bool) -> Font:
	if not display:
		var base := SystemFont.new()
		base.font_names = PackedStringArray(["Impact", "Arial Black", "Arial"])
		var slant := FontVariation.new()
		slant.base_font = base
		slant.variation_transform = Transform2D(Vector2.RIGHT, Vector2(-0.12, 1), Vector2.ZERO)
		display = slant
		var small := SystemFont.new()
		small.font_names = PackedStringArray(["Segoe UI", "Arial"])
		small.font_weight = 700
		copy = preload("res://assets/type/Barlow-Bold.ttf") if RenderingServer.get_current_rendering_method()=="forward_plus" else small
	return display if big else copy

static func text(parent: Node, words: String, area: Rect2, points: int, color: Color, big := true, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.position = area.position
	label.size = area.size
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", typeface(big))
	label.add_theme_font_size_override("font_size", points)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.text = words
	parent.add_child(label)
	return label

static func outline(node: Label, width := 5, stroke := INK) -> Label:
	node.add_theme_color_override("font_outline_color", stroke)
	node.add_theme_constant_override("outline_size", width)
	return node

static func shape(parent: Node, points: PackedVector2Array, color: Color) -> Polygon2D:
	var polygon := Polygon2D.new()
	polygon.polygon = points
	polygon.color = color
	polygon.antialiased = true
	parent.add_child(polygon)
	return polygon

static func strip(parent: Node, area: Rect2, color: Color, slope := 10.0) -> Polygon2D:
	var w := area.size.x
	var h := area.size.y
	var p := shape(parent, PackedVector2Array([Vector2(slope,0),Vector2(w,0),Vector2(w-slope,h),Vector2(0,h)]), color)
	p.position = area.position
	return p

static func disc(parent: Node, center: Vector2, radius: float, tint: Color) -> Polygon2D:
	var vertices := PackedVector2Array()
	for j in 48:
		vertices.append(center + Vector2.from_angle(TAU * j / 48.0) * radius)
	return shape(parent, vertices, tint)

# In the radio cast sheet the top row is Len and Flo. The bottom
# row belongs to the original driver on careers without a chosen lead.
static func portrait(tex: Texture2D, who: int, lead:=0) -> AtlasTexture:
	if lead in [1,2] and who in [2,3] and tex==preload("res://assets/dash-cast.png"):
		tex=preload("res://assets/portraits/callers.res")
		who=(lead-1)*2+(who-2)
	var region := AtlasTexture.new()
	region.atlas = tex
	var cell := tex.get_size() * 0.5
	region.region = Rect2(Vector2(who % 2, who / 2) * cell, cell).grow(-4)
	region.filter_clip = true
	return region

static func card(parent: Node, area: Rect2) -> Control:
	var node := Control.new()
	node.position = area.position
	node.size = area.size
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node

static func snap_in(node: Control, from: Vector2, speed := 0.23) -> void:
	var end := node.position
	node.position += from
	node.create_tween().tween_property(node, "position", end, speed).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)

static func halftone(parent: Node, area: Rect2, color: Color) -> ColorRect:
	var block := ColorRect.new()
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.position = area.position
	block.size = area.size
	block.color = color
	var shader := ShaderMaterial.new()
	shader.shader = preload("res://scripts/halftone.gdshader")
	block.material = shader
	parent.add_child(block)
	return block
