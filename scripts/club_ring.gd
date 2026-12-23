extends "res://scripts/venue_mesh.gd"

# A single indexed surface holds the whole roof, including padding, ropes,
# rivets, festoon bulbs and the canvas. Only the two lit signs are separate.
const RED := Color("d52143")
const BLUE := Color("139aaf")
const CREAM := Color("fff2ca")
const GOLD := Color("f9bd59")
const CHROME := Color("adb1bc")
const INK := Color("151931")
const BLACK := Color("191d28")
const STEEL := Color("353c52")
const DIM := Color("121d34")
const EDGE := 2.82
var surface:ShaderMaterial

func _corner(x:float,z:float) -> void:
	var tint := RED if x>0. else BLUE
	var base := Vector3(x*EDGE,.0,z*EDGE)
	var tip := base*1.064
	_bar(tip-Vector3.UP*.36,tip+Vector3.UP*1.49,.073,STEEL)
	oval(tip+Vector3.UP*1.49,Vector3(.076,.038,.076),CHROME,0.,0.,STEELWORK)
	# A stitched bolster conceals the turnbuckles on the inside.
	var anchor := Transform3D(Basis(Vector3.UP,x*z*PI*.25),base)
	shape([[.185,.03,.03,0],[.193,.162,.08,0],[.24,.191,.114,0],
		[1.39,.191,.114,0],[1.44,.159,.085,0],[1.45,.01,.01,0]],tint,PADDING,0.,16,anchor)
	for h:float in [.27,.326,1.24,1.3]:
		shape([[h,.192,.116,0],[h+.023,.192,.116,0]],CREAM,PADDING,0.,16,anchor)
	for i in 3:
		var height := .411+i*.397
		var eye := base+Vector3.UP*height
		_bar(eye,tip+Vector3.UP*height,.039,CHROME)

func _ropes() -> void:
	for side:Vector3 in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		var axis := side.cross(Vector3.UP)
		var corner := side*EDGE
		for j in 3:
			var tint:Color=[BLUE,CREAM,RED][j]
			var y := .411+j*.397
			var loop := []
			var widths := []
			for i in 25:
				var f:=float(i)/12.-1.
				var at := corner+Vector3.UP*(y-.084*(1.-f*f))+axis*EDGE*f
				loop.append(at)
				widths.append(.022)
				if i==6 or i==18:
					_bar(at-Vector3.UP*.043,at+Vector3.UP*.043,.029,INK,PADDING)
					if j<2:_bar(at,at+Vector3.UP*.397,.014,CREAM,PADDING)
			sweep(loop,widths,tint,0.,PADDING,9)
			for f:float in [-1.,1.]:
				var point := corner+axis*f*EDGE+Vector3.UP*y
				var step := -axis*f-Vector3.UP*.054
				_bar(point,point+step*.44,.033,INK,PADDING)
				for offset:float in [.28,.338]:
					_bar(point+step*offset,point+step*(offset+.024),.034,GOLD,PADDING)

func _lighting() -> void:
	for x:float in [-1.,1.]:
		var base := Vector3(3.92*x,.0,-3.94)
		for pos:float in [-.14,.14]:
			var leg := base+Vector3.RIGHT*pos
			_bar(leg-Vector3.UP*.62,leg+Vector3.UP*3.76,.037,STEEL)
			for k in 7:
				var a := leg+Vector3.UP*(k*.53-.22)
				_bar(a,a+Vector3(-pos*2.,.53,0.),.013,CHROME)
		var top := base+Vector3.UP*3.63
		_box(top,Vector3(1.4,.79,.206),BLACK,STEELWORK)
		for i in 8:
			var lamp := top+Vector3((i%4-1.5)*.33,(-.5+i/4)*.33,.119)
			oval(lamp,Vector3(.15,.15,.066),CHROME,.0,.0,STEELWORK,10)
			oval(lamp+Vector3.BACK*.041,Vector3(.119,.119,.054),CREAM,.0,.0,LAMP,10)
		var cable := []
		var diam := []
		for i in 15:
			var t:=float(i)/14.
			var p:=base+Vector3(-x*3.92*t,3.36-.83*(1.-(1.-t)**2),.19)
			cable.append(p)
			diam.append(.009)
			if i!=14:
				_bar(p,p-Vector3.UP*.074,.026,STEEL)
				var bulb:Color=[GOLD,CREAM,Color("ff6643"),CREAM][posmod(i,4)]
				oval(p-Vector3.UP*.107,Vector3(.047,.062,.047),bulb,0.,0.,LAMP,9)
		sweep(cable,diam,BLACK,0.,STEELWORK,6)

func _booth(parent:Node3D) -> void:
	var mid:=Vector3(0,2.01,-3.83)
	_box(mid,Vector3(3.09,.79,.17),INK)
	_box(mid+Vector3.BACK*.091,Vector3(3.028,.722,.015),GOLD,STEELWORK)
	_box(mid+Vector3.BACK*.105,Vector3(2.99,.682,.021),DIM)
	_sign(parent,"F A R T   C L U B",mid+Vector3(0,.063,.14),.45,1.947,CREAM)
	_sign(parent,"THE DUTCH OVEN    /    ROOFTOP",mid+Vector3(0,-.21,.14),.111,1.79,GOLD)
	for side:float in [-1.,1.]:
		for j in 3:
			var at := mid+Vector3(side*(1.296-j*.046),.163-j*.093,.132)
			_box(at,Vector3(.262,.038,.019),GOLD if j==1 else RED,LAMP)
		var post:=Vector3(1.27*side,0.,-3.846)
		_bar(post-Vector3.UP*.72,post+Vector3.UP*2.,.035,STEEL)
	# Apron and lip extend over the restaurant's parapet.
	_box(Vector3(0,-.766,0),Vector3(9.33,.212,9.33),STEEL)
	_box(Vector3(0,-.338,0),Vector3(6.38,.654,6.38),DIM)
	_box(Vector3(0,-.033,0),Vector3(6.40,.066,6.40),Color("30678a"),MAT)
	for side:Vector3 in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD]:
		var axis := side.cross(Vector3.UP)
		for col in 7:
			var base := side*4.46+axis*(float(col)-3.)*1.48
			_bar(base-Vector3.UP*.69,base+Vector3.UP*.526,.038,STEEL)
		for j in 3:
			var rail:=side*4.46+Vector3.UP*(.5-j*.363)
			_bar(rail-axis*4.47,rail+axis*4.47,.033,CHROME)

func build(parent:Node3D) -> void:
	_booth(parent)
	for x:float in [-1.,1.]:
		for z:float in [-1.,1.]:_corner(x,z)
	_ropes()
	_lighting()
	surface=ShaderMaterial.new()
	surface.shader=preload("res://scripts/club_ring.gdshader")
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		surface.set_shader_parameter("finish_duck_canvas",load("res://assets/detail/duck_canvas.res"))
	surface.set_shader_parameter("canvas",preload("res://scripts/material_grain.gd").grain())
	surface.set_shader_parameter("stamp",preload("res://assets/dutch_stamp.res"))
	var ring:=MeshInstance3D.new()
	ring.name="Upstairs"
	ring.mesh=bake()
	ring.material_override=surface
	parent.add_child(ring)
	var lamp:=OmniLight3D.new()
	lamp.position=Vector3(0,3.57,1.45)
	lamp.light_color=Color("ffe9db")
	lamp.omni_range=6.9
	lamp.light_energy=3.58
	lamp.omni_attenuation=1.81
	lamp.shadow_enabled=false
	parent.add_child(lamp)
