extends Control

# Five toasted tortillas. Keep the vector layer cached between level changes.
var level:=-1
var fading:=false

func set_level(value:int,escaping:bool)->void:
	if level==value and fading==escaping:return
	level=value
	fading=escaping
	queue_redraw()

func _draw()->void:
	for i in 5:
		draw_set_transform(Vector2(12.+22.*i,14.5),.56)
		_wrap(i<level)
	draw_set_transform(Vector2.ZERO)

func _wrap(on:bool)->void:
	var edge:=Color("473344") if on else Color("6d6480")
	var bread:=Color("ffdb8c") if on else Color("403651")
	var brown:=Color("c17a44") if on else edge
	var foil:=Color("7effcf") if fading else Color("ff6773")
	if not on:foil=Color("564c68")
	var shape:=PackedVector2Array([Vector2(-7,-7),Vector2(6,-7),Vector2(6,7),Vector2(3,10),Vector2(-4,10),Vector2(-7,7)])
	draw_colored_polygon(shape,bread)
	shape.append(shape[0])
	draw_polyline(shape,edge,1.25,true)
	if on:
		draw_circle(Vector2(3.,.6),1.25,brown,true,-1,true)
		draw_line(Vector2(-5,-1),Vector2(-5,7),brown,1.12,true)
		draw_line(Vector2(4.25,-5),Vector2(4.25,3),Color("fff0c2"),1.,true)
	draw_colored_polygon(PackedVector2Array([Vector2(-6,-.8),Vector2(5.5,4),Vector2(5.5,7),Vector2(4.5,8),Vector2(-6,3)]),foil)
	draw_line(Vector2(-4,1.7),Vector2(-2,2.6),Color("ffdabe") if on else edge,1.,true)
	draw_line(Vector2(-4,-7),Vector2(3,-7),bread,7.,true)
	draw_circle(Vector2(-4,-7),3.55,bread,true,-1,true)
	draw_circle(Vector2(3,-7),3.55,bread,true,-1,true)
	draw_line(Vector2(-4,-7),Vector2(3,-7),edge,4.8,true)
	if not on:return
	draw_circle(Vector2(-4.2,-7.7),2.2,Color("83d351"),true,-1,true)
	draw_circle(Vector2(-1.5,-8.9),2.3,Color("bfff70"),true,-1,true)
	draw_circle(Vector2(1.4,-7.1),2.1,Color("ff6442"),true,-1,true)
	draw_circle(Vector2(4.1,-8.3),1.7,Color("7fcc4e"),true,-1,true)
