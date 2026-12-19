extends "res://scripts/studio_parts.gd"

const IRON:=Color("34435b")
const GRAVEL:=Color("807e75")
const DRAB:=Color("657487")
const TILE:=Color("e9e1cc")
const CHROME:=Color("bbc5cb")
const OXIDE:=Color("8c6351")
const MINT:=Color("68f5db")
const CAUTION:=Color("ffd051")
const BLUE:=Color("133649")
const WHITE:=Color("fff3d5")
const CONCRETE:=Color("afa99f")
const LIGHT:=Color("c3f9ff")
enum { STONE=12, GROOVED, TRACK, WAY, SIGNAL, HAZARD, GRILLE, FLUTED, SEAT, CARPET, SHAFT, SHUTTERS, ENAMEL, WINDSCREEN, LENS_GRID, FLUTES, MATRIX }

func _along(start:Vector3,finish:Vector3,w:float,d:float,c:Color,kind:int=STEELWORK)->void:
	var first:=positions.size()
	_box(Vector3.ZERO,Vector3(w,start.distance_to(finish),d),c,kind)
	var rot:=Basis(Quaternion(Vector3.UP,start.direction_to(finish)))
	for i in range(first,positions.size()):
		positions[i]=rot*positions[i]+(start+finish)*.5
		normals[i]=rot*normals[i]

func deck()->void:
	# One 23 m span with bolted splice plates and a ballast bed.
	_box(Vector3(0,-1.517,0),Vector3(3.682,.431,23.),CONCRETE,STONE)
	_box(Vector3(0,-1.311,0),Vector3(2.675,.139,23.),GRAVEL,GRILLE)
	for s:float in [-1.,1.]:
		_box(Vector3(1.277*s,-1.931,0),Vector3(.182,.725,23.),IRON,GROOVED)
		_box(Vector3(1.277*s,-2.293,0),Vector3(.554,.129,23.01),DRAB,TRACK)
		_box(Vector3(1.836*s,-1.285,0),Vector3(.176,.558,23.),DRAB,STONE)
		_box(Vector3(1.947*s,-1.319,0),Vector3(.071,.102,23.),TILE,TRACK)
		_box(Vector3(.723*s,-1.085,0),Vector3(.078,.173,23.),OXIDE,TRACK)
		_box(Vector3(.723*s,-1.,0),Vector3(.118,.069,23.),CHROME,TRACK)
		_box(Vector3(1.698*s,-.993,0),Vector3(.112,.107,23.),IRON,GRILLE)
	for i in 8:
		var z:=(i-3.5)*2.875
		_box(Vector3(0,-1.952,z),Vector3(2.607,.259,.172),DRAB,TRACK)
		_along(Vector3(-1.249,-2.193,z-1.436),Vector3(1.249,-2.193,z+1.436),.12,.136,IRON,TRACK)

func sleepers()->void:
	for i in 36:_box(Vector3(.0,-1.201,(i-17.5)*23./36.),Vector3(2.342,.112,.164),WALNUT,WOOD)
	for s:float in [-1.,1.]:
		for j in 4:
			var p:=Vector3(1.451*s,-1.963,5.75*(j-1.5))
			_box(p,Vector3(.185,.592,.432),DRAB,STEELWORK)
			for side in [-1.,1.]:
				for k in 3:
					_box(p+Vector3(.11*s,(k-1)*.166,.133*side),Vector3(.078,.053,.056),IRON,TRACK)
		for j in 2:
			var at:=Vector3(1.927*s,-1.232,11.5*(j-.5))
			_box(at,Vector3(.073,.201,.459),IRON,STEELWORK)
			_box(at+Vector3.RIGHT*.05*s,Vector3(.052,.102,.377),AMBER,SIGNAL)

func girder(width:float,height:float)->void:
	_box(Vector3(0,height-.221,0),Vector3(width,.457,.716),IRON,GROOVED)
	_box(Vector3(0,height-.416,0),Vector3(width+.056,.091,.839),DRAB,TRACK)
	_box(Vector3(0,height+.011,0),Vector3(width+.047,.083,.809),DRAB,TRACK)
	for s:float in [-1.,1.]:
		for j in 10:_box(Vector3((j-4.5)*width*.101,height-.201,s*.373),Vector3(.074,.351,.119),DRAB,TRACK)

func post(height:float,sign_x:float)->void:
	_box(Vector3(0,.329,0),Vector3(.612,.688,.783),CONCRETE,STONE)
	_box(Vector3(0,.693,0),Vector3(.657,.093,.824),IRON,TRACK)
	_box(Vector3(0,height*.5,0),Vector3(.38,height,.517),DRAB,GROOVED)
	for k in [-1.,1.]:
		_box(Vector3(0,height*.5,.231*k),Vector3(.513,height,.102),IRON,STEELWORK)
		_box(Vector3(0,1.281,.296*k),Vector3(.437,1.046,.034),CAUTION,HAZARD)
	_along(Vector3(0,height-2.039,0),Vector3(-1.982*sign_x,height-.296,0),.314,.391,DRAB,GROOVED)
	_box(Vector3(0,height-.313,0),Vector3(.676,.626,.849),IRON,TRACK)

func platform(paint:Color)->void:
	# Positive X faces the lift. Stations on the opposite sidewalk
	# rotate the complete island, retaining the tactile strip by the train.
	_box(Vector3(3.039,-.287,0),Vector3(2.906,.564,33.4),CONCRETE,STONE)
	_box(Vector3(3.044,-.037,0),Vector3(2.887,.071,33.397),TILE,WAY)
	_box(Vector3(1.874,.009,0),Vector3(.458,.022,33.395),CAUTION,WAY)
	_box(Vector3(1.618,-.256,0),Vector3(.074,.344,33.403),BLUE,TRACK)
	_box(Vector3(4.488,-.293,0),Vector3(.062,.544,33.426),paint,TRACK)
	_box(Vector3(4.534,-.099,0),Vector3(.06,.068,33.423),WHITE,SIGNAL)
	for i in 9:
		var p:=Vector3(4.298,0,(i-4)*4.087)
		_box(p+Vector3.UP*1.385,Vector3(.141,2.767,.133),IRON,TRACK)
		_along(p+Vector3.UP*2.046,p+Vector3(-.839,2.901,0),.088,.132,CHROME)
		_box(p+Vector3(-1.133,2.856,0),Vector3(2.249,.118,.098),DRAB,TRACK)
		_box(p+Vector3(-1.372,2.779,0),Vector3(1.203,.04,.123),LIGHT,LAMP)
	_box(Vector3(3.176,2.987,0),Vector3(2.728,.183,33.5),DRAB,GROOVED)
	_box(Vector3(1.843,2.884,0),Vector3(.116,.258,33.501),paint,TRACK)
	_box(Vector3(1.769,2.903,0),Vector3(.046,.057,33.503),WHITE,SIGNAL)
	for s:float in [-1.,1.]:
		_box(Vector3(3.046,.598,s*16.58),Vector3(2.899,1.17,.103),IRON,GRILLE)
		_box(Vector3(3.046,1.173,s*16.58),Vector3(2.951,.088,.121),paint,TRACK)
	for z in [-12.23,.0,12.23]:
		var spot:=Vector3(4.119,.444,z)
		_box(spot,Vector3(.591,.071,2.58),CHROME,STEELWORK)
		_box(spot+Vector3(.237,.302,0),Vector3(.06,.483,2.546),STEEL,STEELWORK)
		for j in 4:
			var seat:=spot+Vector3(0,.041,(j-1.5)*.623)
			_box(seat,Vector3(.512,.063,.578),paint,SEAT)
			_box(seat+Vector3(.177,.299,0),Vector3(.059,.431,.578),paint,SEAT)
		for k in [-1.,1.]:_box(spot+Vector3(.0,-.237,k*.871),Vector3(.384,.468,.135),IRON,TRACK)
	for z in [-5.45,5.45]:
		var p:=Vector3(3.202,2.381,z)
		for s in [-1.,1.]:_box(p+Vector3(s*.651,.217,0),Vector3(.047,.414,.057),IRON,TRACK)
		_box(p,Vector3(1.876,.424,.119),BLUE,MAT)
		_box(p+Vector3.UP*.204,Vector3(1.887,.036,.134),paint,LAMP)

func railing(start:float,finish:float)->void:
	if finish-start<.1:return
	var a:=Vector3(4.416,.0,(start+finish)*.5)
	_box(a+Vector3.UP*.242,Vector3(.106,.518,finish-start),IRON,GRILLE)
	_box(a+Vector3.UP*.548,Vector3(.114,.059,finish-start),DRAB,TRACK)
	_box(a+Vector3.UP*1.082,Vector3(.125,.082,finish-start),CHROME,TRACK)
	var count:=ceili((finish-start)/.268)
	for j in count:
		_box(Vector3(4.407,.816,lerpf(start,finish,j/float(count))),Vector3(.048,.587,.043),IRON,TRACK)

func lift(h:float,tint:Color)->void:
	_box(Vector3(0,h*.5,0),Vector3(1.522,h,1.937),CONCRETE,STONE)
	_box(Vector3(0,h+1.394,0),Vector3(1.61,2.814,1.986),IRON,GRILLE)
	_box(Vector3(0,h+2.861,0),Vector3(1.879,.201,2.177),tint,TRACK)
	for end in [-1.,1.]:
		_box(Vector3(.768*end,h*.5,0),Vector3(.064,h,1.367),BLUE,SHAFT)
		_box(Vector3(0,1.236,1.001*end),Vector3(1.303,2.411,.107),DRAB,SHUTTERS)
		_box(Vector3(0,1.24,1.061*end),Vector3(.031,2.418,.07),DARK,TRACK)
		_box(Vector3(0,2.761,1.11*end),Vector3(1.769,.563,.23),tint,MAT)
		_box(Vector3(0,2.498,1.331*end),Vector3(1.782,.054,.643),LIGHT,LAMP)
		_box(Vector3(.814*end,h+1.166,0),Vector3(.089,2.321,1.274),CHROME,SHUTTERS)
		_box(Vector3(.872*end,h+1.188,0),Vector3(.03,2.371,.019),DARK,TRACK)
		for k in [-1.,1.]:
			_box(Vector3(k*.716,h*.5,.918*end),Vector3(.161,h,.137),IRON,STEELWORK)
			_box(Vector3(k*.711,1.204,end*.998),Vector3(.139,2.4,.157),TILE,TRACK)
			_box(Vector3(k*.726,1.22,end*1.09),Vector3(.079,.197,.042),CAUTION,LAMP)
