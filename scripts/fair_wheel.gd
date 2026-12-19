extends "res://scripts/counter_fittings.gd"

# Bearings are centred on the axle. The rim turns as one mesh, while
# each hanging basket is free to rock around a separate pin.
const DECK:=Vector3(0,0,-13.)
# Twin rims sit behind the viewing cabins. Axles project from the front
# ring and end at the hanger pin directly over the passenger.
const HUB:=DECK+Vector3(0,9.63,.85)
const SEATS:=12
const RADIUS:=7.09
const NAVY:=Color("15244b")
const BERRY:=Color("db264f")
const CREAM_PAINT:=Color("fff4d6")
const ACID:=Color("daff5d")
const TEAL:=Color("10ac9e")
const DYE:=[BERRY,TEAL,Color("fba619"),Color("445ac7")]

func footing()->void:
	_box(Vector3(0,.173,0),Vector3(13.94,.344,5.18),NAVY,MAT)
	_box(Vector3(0,.355,0),Vector3(14.,.076,5.2),CHROME,STEELWORK)
	_box(Vector3(0,.404,0),Vector3(13.95,.068,5.16),WALNUT,12)
	for side:float in [-1.,1.]:
		_box(Vector3(0,.191,2.586*side),Vector3(13.88,.059,.026),ICE,LAMP)
		for x:float in [-1.,1.]:
			var shoe:=Vector3(x*(3.88-.93*side),.41,-1.711+side*.306)
			var top:=Vector3(0,HUB.y,-1.781+side*.145)
			_box(shoe+Vector3.UP*.164,Vector3(1.29,.389,1.21),TEAL,MAT)
			_box(shoe+Vector3.UP*.36,Vector3(1.32,.083,1.22),STEEL,STEELWORK)
			_bar(shoe,top,.264,CREAM_PAINT,MAT)
			_bar(shoe+Vector3(.27*x,.0,.185*side),top,.089,NAVY)
			for i in 12:
				var a:=shoe.lerp(top,float(i)/12.)+Vector3.BACK*side*.254
				_bar(a,a+(top-shoe)*.079,.04,AMBER,LAMP)
			for i in 3:
				_bar(shoe.lerp(top,.273+i*.21),Vector3(0,2.95+i*1.99,-1.71+side*.156),.083,TEAL)
			for j in 6:
				var pin:=Vector3(side*(1.46+j*1.03),.46,x*2.47)
				_bar(pin,pin+Vector3.UP*1.11,.037,CHROME)
				cap(pin,.066,.103,NAVY,MAT,9)
			for h:float in [.65,.95,1.47]:
				_bar(Vector3(side*1.46,h,x*2.47),Vector3(side*6.61,h,x*2.47),.031,CHROME)
		var end:=.0 if side>0. else -2.32
		cap(Vector3(0,HUB.y,end),1.157,.32,NAVY,MAT,48,side*PI*.5)
		cap(Vector3(0,HUB.y,end+.245*side),1.06,.106,CREAM_PAINT,LAMP,48,side*PI*.5)
		cap(Vector3(0,HUB.y,end+.299*side),.982,.059,BERRY,MAT,48,side*PI*.5)
		cap(Vector3(0,HUB.y,end+.319*side),.61,.065,NAVY,MAT,44,side*PI*.5)
		for i in 12:
			var rad:=Vector3.RIGHT.rotated(Vector3.BACK,i*TAU/12.)
			var p:=Vector3(0,HUB.y,end+.367*side)
			_bar(p+rad*.669,p+rad*.887,.041,AMBER if i%2 else ICE,LED)
		# The stand ties back into the foundation beyond the swept diameter.
		var a:=Vector3(side*6.611,.456,.812)
		_bar(a,Vector3(side*4.501,1.13,-1.844),.153,TEAL,MAT)
		_bar(a,Vector3(side*3.271,.936,-1.453),.119,NAVY,MAT)
		_box(a,Vector3(.629,.293,.84),NAVY,MAT)
	for i in 3:
		_box(Vector3(0,.078+i*.142,3.29-i*.29),Vector3(2.866,.15,.316),NAVY,MAT)
		_box(Vector3(0,.142+i*.142,3.29-i*.29),Vector3(2.896,.043,.345),CHROME,STEELWORK)
		_box(Vector3(0,.126+i*.142,3.46-i*.29),Vector3(2.796,.03,.026),AMBER,LAMP)

func ring()->void:
	for layer:float in [-1.,1.]:
		var base:=Vector3(0,0,-1.65+layer*.413)
		for data:Vector3 in [Vector3(RADIUS,.098,0.),Vector3(RADIUS-.53,.068,1.),Vector3(1.23,.09,0.),Vector3(2.67,.047,1.)]:
			var row:=[]
			var widths:=[]
			for i in 73:
				row.append(base+Vector3.DOWN.rotated(Vector3.BACK,i*TAU/72.)*data.x)
				widths.append(data.y)
			sweep(row,widths,CREAM_PAINT if data.z>.5 else BERRY,.0,LAMP if data.z>.5 else MAT,8)
		for i in SEATS:
			var angle:=i*TAU/SEATS
			var dir:=Vector3.DOWN.rotated(Vector3.BACK,angle)
			var next:=dir.rotated(Vector3.BACK,TAU/SEATS)
			var mid:=dir.rotated(Vector3.BACK,PI/SEATS)
			var end:=base+dir*RADIUS
			_bar(base+dir*.27,end,.081,CREAM_PAINT,MAT)
			_bar(base+mid*1.23,end,.032,NAVY)
			_bar(base+mid*1.23,base+next*RADIUS,.032,NAVY)
			_bar(base+mid*(RADIUS-.53),end,.044,AMBER,LED)
			_bar(base+mid*(RADIUS-.53),base+next*RADIUS,.044,AMBER,LED)
			_bar(base+dir*1.37+Vector3.BACK*.089*layer,end+Vector3.BACK*.089*layer,.033,ACID if i%2 else ICE,LED)
			var tilt:=layer*PI*.5
			cap(end-Vector3.BACK*.072*layer,.246,.206,NAVY,MAT,14,tilt)
			cap(end+Vector3.BACK*.142*layer,.19,.041,AMBER,LED,14,tilt)
			for k in 9:
				var ray:=dir.rotated(Vector3.BACK,k*TAU/108.)
				var dot:=base+ray*RADIUS+Vector3.BACK*.092*layer
				cap(dot,.078,.055,ICE if (i+k)%2 else AMBER,LED,8,tilt)
			if layer>.0:
				var axle:=dir*RADIUS
				_bar(end-Vector3.BACK*.826,axle+Vector3.BACK*.093,.087,CHROME)
				_bar(end-dir*.374,axle-Vector3.BACK*.793,.054,NAVY)
				cap(axle,.135,.251,NAVY,MAT,18,tilt)
				cap(axle+Vector3.BACK*.144,.082,.041,AMBER,LAMP,14,tilt)
				# Diagonal links between paired rims.
				_bar(base+mid*(RADIUS-.53),end-Vector3.BACK*.826,.047,TEAL)
				_bar(base+mid*(RADIUS-.53),base+next*RADIUS-Vector3.BACK*.826,.047,TEAL)
	cap(Vector3.FORWARD*3.17,.456,2.56,STEEL,STEELWORK,24,PI*.5)

func basket(id:int)->void:
	var dye:Color=DYE[id%DYE.size()]
	lathe(Vector3.DOWN*2.,[.0,.01,.0,.61,.118,.834,.472,.953,.803,.953,.843,.905,.833,.824,.593,.794,.197,.676,.169,.005],dye,MAT,20)
	lathe(Vector3.DOWN*1.87,[.0,.821,.047,.856,.096,.874],CREAM_PAINT,LAMP,20)
	lathe(Vector3.DOWN*1.246,[.0,.951,.058,.965,.109,.943,.116,.877],CHROME,STEELWORK,20)
	_box(Vector3(.0,-1.56,-.336),Vector3(1.263,.149,.43),NAVY,PADDING)
	_box(Vector3(.0,-1.36,-.565),Vector3(1.278,.369,.142),NAVY,PADDING)
	for i in 4:
		var d:=Vector3.RIGHT.rotated(Vector3.UP,PI*.25+i*PI*.5)
		var p:=d*.894
		_bar(p+Vector3.DOWN*1.36,p+Vector3.DOWN*.354,.027,CHROME)
		_bar(p+Vector3.DOWN*.354,Vector3.ZERO,.04,CHROME)
	for i in 2:
		var s:=2.*i-1.
		_bar(Vector3(-.647,-1.02,.613*s),Vector3(.647,-1.02,.613*s),.028,CREAM_PAINT)
		_bar(Vector3(.624*s,-.815,-.614),Vector3(.624*s,-.815,.614),.027,CREAM_PAINT)
	lathe(Vector3.DOWN*.423,[.0,.856,.029,1.014,.086,.991,.183,.783,.264,.011],dye,MAT,20)
	lathe(Vector3.DOWN*.397,[.0,1.014,.052,1.014],CREAM_PAINT,LAMP,20)
