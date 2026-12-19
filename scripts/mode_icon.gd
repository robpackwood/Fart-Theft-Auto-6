extends Control

# Draw directly at menu scale so the line weights stay consistent at any resolution.
var mode: int

func _stroke(points: Array, width := 2.2) -> void:
	draw_polyline(PackedVector2Array(points), Color.WHITE, width, true)

func _draw() -> void:
	var c := Color.WHITE
	var o := Vector2.ZERO
	match mode:
		0:
			draw_set_transform(o,0.44)
			draw_line(Vector2(0,-7), Vector2(0,0), c, 8, true)
			draw_circle(Vector2(0,-7),4,c)
			draw_circle(o,4,c)
			draw_arc(o,7,0,PI,18,c,2,true)
			_stroke([Vector2(-7,0),Vector2(-7,-4)])
			_stroke([Vector2(7,0),Vector2(7,-4)])
			_stroke([Vector2(0,6),Vector2(0,12)])
			_stroke([Vector2(-5,12),Vector2(5,12)])
		1:
			draw_arc(Vector2(2,1),8.5,PI*1.19,PI*2.83,36,c,2.2,true)
			_stroke([Vector2(2,1),Vector2(6,-4)])
			_stroke([Vector2(-1,-11), Vector2(5,-11)])
			for y in [-3,1,5]:
				_stroke([Vector2(-13+abs(y-1),y), Vector2(-4,y)])
		2:
			draw_arc(o,10,-PI,PI,40,c,2,true)
			draw_colored_polygon(PackedVector2Array([Vector2(5,-6),Vector2(1,2),Vector2(-5,6),Vector2(-1,-2)]),c)
		3:
			draw_rect(Rect2(-10,-2,20,8),c,true)
			_stroke([Vector2(-9,-1),Vector2(-6,-8),Vector2(6,-8),Vector2(9,-1)])
			for side in [-1,1]:
				draw_rect(Rect2(side*8-2,5,4,4),c)
				_stroke([Vector2(side*8,-2),Vector2(side*12,-4)])
		4:
			draw_arc(o,9,-0.7,PI*1.48,40,c,2.5,true)
			_stroke([Vector2(0,-14),Vector2(6,-9),Vector2(0,-4)])
		5:
			var pts := PackedVector2Array()
			for i in 48:
				var t := TAU*i/48.0
				pts.append(Vector2(10.4*pow(sin(t),3), 1.0-0.64*(13*cos(t)-5*cos(2*t)-2*cos(3*t)-cos(4*t))))
			draw_colored_polygon(pts,c)
		6:
			draw_arc(o,9,-1.05,PI+1.05,40,c,2.4,true)
			_stroke([Vector2(0,-11),Vector2(0,1)],2.6)
		7:
			_stroke([Vector2(-5,6),Vector2(-3,-6),Vector2(3,-6),Vector2(5,6)])
			draw_rect(Rect2(-3.5,-10,7,4),c)
			for side in [-1,1]:
				_stroke([Vector2(side*7,-8),Vector2(side*12,-8)])
			_stroke([Vector2(-12,8),Vector2(-6,6),Vector2(0,8),Vector2(6,6),Vector2(12,8)])

		8:
			draw_arc(o,10,0,TAU,32,c,2,true)
			draw_line(Vector2(-5,0),Vector2(5,0),c,2.4,true)
			draw_line(Vector2(0,-5),Vector2(0,5),c,2.4,true)
		9:
			for i in 3:
				var y:=float(i-1)*7.
				draw_line(Vector2(-10,y),Vector2(10,y),c,2,true)
				draw_circle(Vector2(4 if i==1 else -4,y),3,c)

		10:
			draw_rect(Rect2(-11,-7,22,14),c,false,2.,true)
			draw_line(Vector2(-8,4),Vector2(8,4),c,2.,true)
			for d in [-1.,1.]:
				draw_arc(Vector2(d*5,-1.3),2.45,0,TAU,18,c,1.7,true)
		11:
			_stroke([Vector2(-9,0),Vector2(-8,7),Vector2(-6,9),Vector2(6,9),Vector2(8,7),Vector2(9,0)])
			_stroke([Vector2(-12,0),Vector2(12,0)])
			_stroke([Vector2(-8,-3),Vector2(-3,-4),Vector2(3,-4),Vector2(8,-3)],1.7)
			for x in [-4,0,4]:
				_stroke([Vector2(x+1,-12),Vector2(x-1,-9),Vector2(x+1,-6)],1.55)
		12:
			# Boxing glove, turned slightly toward the opponent.
			draw_set_transform(o,-.32)
			_stroke([Vector2(-7,5),Vector2(-9,1),Vector2(-9,-7),Vector2(-6,-10),Vector2(4,-10),Vector2(7,-7),Vector2(7,-1),Vector2(9,-3),Vector2(12,-2),Vector2(11,1),Vector2(7,6)])
			draw_rect(Rect2(-7,6,14,6),c,false,2.,true)
			for x in [-4,0,4]:draw_line(Vector2(x,-10),Vector2(x,-6),c,1.5,true)
