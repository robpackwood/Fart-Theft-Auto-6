extends "res://scripts/high_street.gd"

# Roof assemblies share the same finishes and mesh LODs as the street
# balconies. The supporting slab is the local origin on every parcel.
const ALLOY:=Color("a6b3c2")
const BRONZE:=Color("cd965a")
const COPPER:=Color("589c91")
const HEARTWOOD:=Color("956746")
const STAVES:=16
const CLOCK:=17
const PRISM:=18
const SHADE:=19

func _turned(profile:Array,paint:Color,kind:int,segments:=24)->void:
	var rows:=[]
	for p:Vector2 in profile:
		rows.append([p.y,p.x,p.x,.0])
	shape(rows,paint,kind,.0,segments)

func _ring(h:float,r:float,dy:float,paint:Color,kind:int,segments:=24)->void:
	_turned([Vector2(r-.093,h-dy),Vector2(r,h-dy),Vector2(r,h+dy),Vector2(r-.093,h+dy)],paint,kind,segments)

func tank()->void:
	for j in 6:
		var foot:=Vector3.RIGHT.rotated(Vector3.UP,TAU*j/6.)*1.22
		_box(foot+Vector3.UP*1.13,Vector3(.161,2.39,.161),BLUE,PATINA)
		_box(foot+Vector3.UP*.181,Vector3(.42,.32,.42),SAND)
	_turned([Vector2(.01,2.114),Vector2(1.666,2.114),Vector2(1.646,5.344)],HEARTWOOD,STAVES,32)
	_turned([Vector2(1.635,5.337),Vector2(1.83,5.366),Vector2(1.83,5.443),Vector2(.01,6.413)],COPPER,PATINA,32)
	_bar(Vector3(.61,.0,.31),Vector3(.61,2.21,.31),.109,GALV,PATINA)
	_ring(2.16,1.74,.108,BLUE,PATINA,32)
	for i in 5:
		_ring(2.56+i*.674,1.69,.041,BLUE,STEELWORK,32)
	far_shape()
	_turned([Vector2(.13,6.266),Vector2(.168,6.556),Vector2(.268,6.608),Vector2(.002,6.746)],GALV,STEELWORK,16)
	for j in 6:
		var foot:=Vector3.RIGHT.rotated(Vector3.UP,TAU*j/6.)*1.22
		var adjacent:=foot.rotated(Vector3.UP,TAU/6.)
		beam(foot+Vector3.UP*.25,adjacent+Vector3.UP*2.13,.049,.057,BLUE)
		beam(adjacent+Vector3.UP*.25,foot+Vector3.UP*2.13,.049,.057,BLUE)
		beam(foot+Vector3.UP*2.031,adjacent+Vector3.UP*2.031,.143,.13,BLACK)
	for j:float in [-1.,1.]:
		_box(Vector3(j*.243,2.864,1.942),Vector3(.051,5.46,.053),ALLOY,STEELWORK)
		for h:float in [2.212,5.282]:
			_box(Vector3(j*.243,h,1.81),Vector3(.078,.075,.421),GALV,PATINA)
	for i in 18:
		_box(Vector3(0,.44+.289*i,1.943),Vector3(.5,.036,.041),GALV,PATINA)
	mid_shape()
	for i in 16:
		var out:=Vector3.RIGHT.rotated(Vector3.UP,i*PI/8.)
		beam(out*1.845+Vector3.UP*5.472,out*.229+Vector3.UP*6.33,.035,.047,GALV)
	_bar(Vector3(1.829,2.184,0),Vector3(1.829,5.173,0),.052,GALV,PATINA)
	for h:float in [2.214,5.104]:
		_bar(Vector3(1.55,h,0),Vector3(1.834,h,0),.059,GALV,PATINA)
		_box(Vector3(1.829,h,.0),Vector3(.16,.102,.13),HONEY,TRIM)

func lantern()->void:
	# Tiered faceted glass lantern, ribbed shoulders and a copper finial.
	_turned([Vector2(2.73,-.066),Vector2(2.81,1.47),Vector2(2.44,1.554),Vector2(2.44,3.922),
		Vector2(1.72,5.18),Vector2(1.65,7.12),Vector2(.45,10.036),Vector2(.1,10.21)],BLUE,PRISM,16)
	_ring(1.45,2.94,.116,ALLOY,STEELWORK,16)
	_ring(4.03,2.61,.11,HONEY,STEELWORK,16)
	_ring(5.296,1.901,.086,BRONZE,STEELWORK,16)
	_ring(7.169,1.798,.128,ALLOY,STEELWORK,16)
	_turned([Vector2(.5,9.78),Vector2(.403,10.5),Vector2(.061,14.244)],GALV,STEELWORK,12)
	for i in 8:
		var out:=Vector3.BACK.rotated(Vector3.UP,i*PI/4.)
		beam(out*2.615+Vector3.UP*1.51,out*2.615+Vector3.UP*4.12,.225,.278,WHITE,TRIM)
		beam(out*2.615+Vector3.UP*4.12,out*1.777+Vector3.UP*5.38,.226,.255,WHITE,TRIM)
		beam(out*1.777+Vector3.UP*5.38,out*1.777+Vector3.UP*7.36,.181,.256,BRONZE,STEELWORK)
		beam(out*1.777+Vector3.UP*7.36,out*.373+Vector3.UP*10.398,.123,.182,WHITE,TRIM)
	oval(Vector3.UP*14.25,Vector3.ONE*.168,Color("ff4f36"),0,0,BEACON,9)
	far_shape()
	for h:float in [.376,.641,.906,1.17]:
		_ring(h,2.85,.039,LIGHT,LAMP,16)
	for i in 8:
		var out:=Vector3.BACK.rotated(Vector3.UP,(i+.5)*PI/4.)
		beam(out*2.51+Vector3.UP*1.51,out*2.51+Vector3.UP*4.12,.122,.16,BRONZE,STEELWORK)
		beam(out*2.51+Vector3.UP*4.12,out*1.777+Vector3.UP*5.38,.109,.11,BRONZE,STEELWORK)
	mid_shape()
	for i in 16:
		var out:=Vector3.BACK.rotated(Vector3.UP,(i+.5)*PI/8.)
		for h:float in [1.74,3.79]:
			beam(out*2.42+Vector3.UP*h,out*2.52+Vector3.UP*h,.132,.141,LIGHT,LAMP)
	_ring(10.297,.564,.113,BRONZE,STEELWORK,12)

func clock_tower()->void:
	_box(Vector3.UP*2.519,Vector3(4.844,5.218,4.844),WHITE,TRIM)
	_box(Vector3.UP*2.817,Vector3(4.903,4.396,4.903),SAND,CLOCK)
	_box(Vector3.UP*.431,Vector3(5.426,.373,5.426),WHITE,TRIM)
	_box(Vector3.UP*5.194,Vector3(5.497,.337,5.497),WHITE,TRIM)
	_box(Vector3.UP*5.476,Vector3(5.811,.218,5.811),COPPER,PATINA)
	for i in 4:
		var facing:=Vector3.BACK.rotated(Vector3.UP,i*PI*.5)
		var right:=Vector3.UP.cross(facing)
		var p:=facing*2.923+Vector3.UP*5.552
		var q:=facing*.67+Vector3.UP*8.463
		_face(p-right*2.923,p+right*2.923,q+right*.67,q-right*.67,COPPER,PATINA)
		beam(p-right*2.923,q-right*.67,.171,.162,BRONZE,STEELWORK)
		_box((facing+right)*2.369+Vector3.UP*2.73,Vector3(.383,4.854,.383),WHITE,TRIM)
	_turned([Vector2(1.04,8.351),Vector2(.768,8.797),Vector2(.597,9.051),
		Vector2(.452,9.72),Vector2(.11,10.513)],BRONZE,STEELWORK,12)
	oval(Vector3.UP*10.63,Vector3.ONE*.327,BRONZE,0,0,STEELWORK,12)
	far_shape()
	for h:float in [.579,5.164]:
		_box(Vector3.UP*h,Vector3(5.536,.066,5.536),BRONZE,STEELWORK)
	for i in 4:
		var facing:=Vector3.BACK.rotated(Vector3.UP,i*PI*.5)
		var right:=Vector3.UP.cross(facing)
		var p:=facing*2.94+Vector3.UP*5.578
		var q:=facing*.703+Vector3.UP*8.479
		for j:float in [-1.,1.]:
			var post:=facing*2.484+right*2.052*j
			_box(post+Vector3.UP*2.824,Vector3(.152,4.437,.152),HONEY,STEELWORK)
			_box(post+Vector3.UP*.704,Vector3(.246,.195,.249),LIGHT,LAMP)
			beam(p+right*j*1.47,q+right*j*.354,.099,.103,COPPER,TRIM)
	mid_shape()
	for i in 4:
		var facing:=Vector3.BACK.rotated(Vector3.UP,i*PI*.5)
		var right:=Vector3.UP.cross(facing)
		for j in range(-8,9):
			_box(facing*2.621+right*j*.298+Vector3.UP*4.939,Vector3(.137,.241,.138),WHITE,TRIM)
