extends Control

# Shared sleeve print and rotating record. No audio player or catalog
# state is allocated when this is used in the settings preview.
const Crate:=preload("res://scripts/record_crate.gd")
const FM:=preload("res://scripts/fm_dial.gd")
const T:=preload("res://scripts/air_type.gd")
const PAPER:=T.PAPER
const INK:=T.INK
const MUTED:=Color("a0b5cd")
const SLATE:=Color("1d2b41")

var spin:=.0

func _label(x:float,y:float,w:float,text:String,pt:int,c:=PAPER,font:Font=T.BOLD,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	var natural:=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
	draw_string(font,Vector2(x,y),text,align,w,mini(pt,floori(pt*w/maxf(1.,natural))),c)

func _panel(r:Rect2,col:Color=SLATE,rounding:=8)->void:
	var box:=StyleBoxFlat.new()
	box.bg_color=col
	box.set_corner_radius_all(rounding)
	draw_style_box(box,r)

func _record(id:int,accent:Color)->void:
	var hub:=Vector2(912,225)
	var night:=Color("060819")
	var angle:=spin
	draw_circle(hub,128,night,true,-1.,true)
	for j in 28:
		draw_arc(hub,54.+2.55*j,.0,TAU,144,Color("2d3348") if j%7 else Color("4a5169"),1.,true)
	for i in 2:
		var a:float=i*PI+.25+.035*sin(spin)
		for j in range(-9,10):
			var s:=a+.055*j
			var u:=Vector2(cos(s),sin(s))
			draw_line(hub+u*52.,hub+u*123.,Color(accent,.027+.137*(1.-absf(j/10.))),5.,true)
	draw_circle(hub,49.,accent,true,-1.,true)
	draw_arc(hub,41.,angle,angle+PI,70,INK,3.,true)
	draw_arc(hub,31.,angle+PI,angle+TAU,70,INK,3.,true)
	draw_circle(hub,8.,night,true,-1.,true)
	# Sleeve with a print specific to the current station and track.
	var left:=729.
	var base:=124.
	_panel(Rect2(left+7.,base+5.,194,195),Color("04091cde"),1)
	draw_rect(Rect2(left,base,193,193),accent)
	var dark:=accent.lerp(INK,.79)
	var mid:=accent.lerp(INK,.34)
	for i in 7:
		var offset:=Vector2(left+18.+i*23,base+148.)
		var t:=sin(i*.7+id)
		var size:=72.+t*37.
		if id%4==0:
			draw_line(offset,offset+Vector2(.0,-size),dark,18.)
			draw_circle(offset-Vector2(.0,size),9,mid,true,-1.,true)
		elif id%4==1:
			draw_circle(Vector2(left+29.+21*i,base+77.+t*21.),30.,dark if i%2==0 else mid,true,-1.,true)
			draw_circle(Vector2(left+29.+21*i,base+77.+t*21.),9.,accent,true,-1.,true)
		elif id%4==2:
			draw_colored_polygon(PackedVector2Array([offset,offset+Vector2(26,-74.-23.*t),offset+Vector2(14.,0.)]),dark if i%2 else mid)
		else:
			for j in 5:
				var p:=Vector2(left+25.+23*i,base+32.+23*j)
				draw_circle(p,4.+6.*absf(sin(.7*(j+i)+id)),dark if i%2==0 else mid,true,-1.,true)
	var home:int=Crate.SONGS[id][6]
	_label(left+12,base+182,169,FM.TITLES[home],26,INK,T.HEAD)
	_label(1070,159,148,"GAS CITY",25,accent,T.NARROW)
	_label(1070,185,145,"GC  /  %03d"%(id+1),19,MUTED,T.BOLD)
	for k in 25:
		var x:=1070+k*4
		draw_rect(Rect2(x,248,1+posmod(k*37+id,3),33),MUTED)
	_label(1070,305,148,FM.FREQUENCIES[home]+" FM",24,PAPER,T.NARROW)
