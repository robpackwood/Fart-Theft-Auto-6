extends "res://scripts/studio_parts.gd"

# Coordinates are local to the sill. The landing faces +Z.
const STONE:=Color("ded8ca")
const BRONZE:=Color("a87944")
const BLUED:=Color("333942")
const EDGE:=Color("e5e3df")
const LINER:=Color("5c3124")
const BRUSH:=11
const SLAB:=12
const MIRROR:=13
const BEAM:=14

func frame_kit()->void:
	# Recessed lintel, jambs, indicator glass and twin sill tracks.
	_box(Vector3(0,1.018,-.043),Vector3(2.14,2.086,.112),BLUED,BRUSH)
	_box(Vector3(0,1.061,.026),Vector3(1.543,2.122,.046),DARK,MAT)
	for j in [-1.,1.]:
		_box(Vector3(.97*j,1.032,.028),Vector3(.34,2.065,.13),STONE,SLAB)
		_box(Vector3(.799*j,1.038,.083),Vector3(.089,2.076,.147),STEEL,BRUSH)
		_box(Vector3(.742*j,1.033,.146),Vector3(.024,2.065,.034),BRONZE,STEELWORK)
		_box(Vector3(1.134*j,1.034,.101),Vector3(.029,2.068,.025),GILT,STEELWORK)
		_box(Vector3(.99*j,.076,.108),Vector3(.288,.152,.04),BLUED,BRUSH)
	_box(Vector3(0,2.035,.054),Vector3(2.30,.147,.231),BRONZE,BRUSH)
	_box(Vector3(0,2.035,.172),Vector3(.603,.13,.022),DARK,MAT)
	_box(Vector3(0,1.961,.138),Vector3(1.465,.019,.038),ALLOY,LAMP)
	_box(Vector3(0,.008,.144),Vector3(1.528,.016,.283),STEEL,BRUSH)
	for i in 5:_box(Vector3(0,.017,.033+.043*i),Vector3(1.485,.003,.011),DARK,MAT)
	_box(Vector3(-.981,1.126,.116),Vector3(.176,.397,.03),BLUED,BRUSH)
	for i in [-1.,1.]:
		cap(Vector3(-.981,1.126+i*.078,.131),.043,.008,GILT,BRUSH,20,PI*.5)
		cap(Vector3(-.981,1.126+i*.078,.141),.032,.007,ICE if i>0 else EDGE,LAMP,20,PI*.5)
		for j in [-1.,1.]:
			_bar(Vector3(-.981,1.126+i*.089,.15),Vector3(-.981+j*.015,1.126+i*.071,.15),.004,CHARCOAL)
			cap(Vector3(-.981+.069*j,1.126+i*.176,.13),.004,.006,STEEL,STEELWORK,8,PI*.5)
	_box(Vector3(.971,1.446,.117),Vector3(.19,.294,.035),BLUED,BRUSH)
	_box(Vector3(.971,1.358,.139),Vector3(.14,.007,.005),GILT,STEELWORK)

func wing()->void:
	_box(Vector3(.373,1.,.063),Vector3(.742,1.972,.041),Color("a9a6a1"),BRUSH)
	_box(Vector3(.011,1.,.089),Vector3(.018,1.96,.016),BLUED,STEELWORK)
	for y in [.074,1.928]:_box(Vector3(.373,y,.086),Vector3(.74,.016,.011),BRONZE,STEELWORK)
	for i in 3:
		_box(Vector3(.635-i*.024,1.,.086),Vector3(.009,1.849,.007),BRONZE if i!=1 else EDGE,STEELWORK)
	for i in range(1,6):
		_box(Vector3(.371,i*.335,.085),Vector3(.58,.002,.003),Color("64605c"),BRUSH)

func cabin()->void:
	# The far wall carries the same sliding pair as each landing. A dark
	# return behind the panels masks the shaft until the reveal.
	_box(Vector3(0,-.061,1.012),Vector3(2.29,.126,2.124),STONE,SLAB)
	_box(Vector3(0,2.27,1.012),Vector3(2.29,.137,2.11),BRONZE,BRUSH)
	for i in 5:
		_box(Vector3(.391*(i-2),2.19,1.039),Vector3(.365,.031,1.69),EDGE if i%2 else ALLOY,LAMP if i%2 else BRUSH)
	for side in [-1.,1.]:
		_box(Vector3(side*.956,1.13,.092),Vector3(.364,2.232,.24),BRONZE,BRUSH)
		_box(Vector3(side*1.129,1.12,1.02),Vector3(.107,2.26,2.16),BLUED,BRUSH)
		for i in 4:
			var x:float=side*1.058
			var z:=.37+i*.467
			_box(Vector3(x,1.117,z),Vector3(.039,2.034,.458),LINER.lightened(.039*i),WOOD)
			_box(Vector3(x*.964,1.549,z),Vector3(.035,.966,.453),STEEL,MIRROR)
			_box(Vector3(x*.958,.083,z),Vector3(.053,.155,.464),BRONZE,BRUSH)
			_box(Vector3(x*.958,2.12,z),Vector3(.053,.023,.464),ALLOY,LAMP)
		_bar(Vector3(side*.934,.943,.36),Vector3(side*.934,.943,1.963),.031,GILT)
		for z in [.36,1.963]:_bar(Vector3(side*.934,.943,z),Vector3(side*1.063,.943,z),.023,BRONZE)
		_box(Vector3(side*.904,.007,1.1),Vector3(.04,.009,1.702),BRONZE,BRUSH)
	_box(Vector3(0,1.13,2.11),Vector3(2.3,2.267,.12),LINER,WOOD)
	_box(Vector3(0,1.26,2.027),Vector3(1.947,1.691,.044),BRONZE,BRUSH)
	_box(Vector3(0,1.26,1.996),Vector3(1.9,1.632,.025),STEEL,MIRROR)
	_bar(Vector3(-.93,.94,1.911),Vector3(.93,.94,1.911),.031,GILT)
	# Destination dispatch. The same numerical pad serves a duplex or
	# a high rise. Door controls are below it, on a separate row.
	_box(Vector3(.902,1.24,.213),Vector3(.235,.688,.045),BLUED,BRUSH)
	for i in 5:
		for j in 3:
			var p:=Vector3(.836+j*.066,1.018+i*.078,.24)
			cap(p,.026,.01,GILT,BRUSH,18,PI*.5)
			cap(p+Vector3.BACK*.011,.022,.009,CHARCOAL,MAT,18,PI*.5)
			if i==3 and j==1:
				_box(p+Vector3(.0,-.016,.017),Vector3(.013,.003,.003),ALLOY,BRUSH)
	for j in [-1.,1.]:
		for y in [.931,1.551]:
			var nut:=Vector3(.902+j*.091,y,.236)
			cap(nut,.006,.004,STEEL,BRUSH,10,PI*.5)
			_box(nut+Vector3(.0,.0,.005),Vector3(.009,.002,.002),DARK)
		_box(Vector3(.902,1.452+j*.055,.243),Vector3(.182,.006,.015),GILT,BRUSH)
	_box(Vector3(.902,1.452,.243),Vector3(.186,.099,.015),DARK,MAT)
	_box(Vector3(.902,1.061,.237),Vector3(.19,.003,.006),STEEL,BRUSH)
	_box(Vector3(-.903,1.577,.218),Vector3(.204,.165,.026),BRONZE,BRUSH)
	_box(Vector3(-.903,1.577,.235),Vector3(.189,.149,.013),BLUED,BRUSH)
	for i in [-1.,1.]:
		_box(Vector3(-.903,1.577+i*.064,.243),Vector3(.166,.002,.005),EDGE)
		_box(Vector3(-.904,1.142+i*.058,.23),Vector3(.122,.003,.011),BRONZE,BRUSH)
	cap(Vector3(-.902,1.142,.223),.043,.014,GILT,BRUSH,28,PI*.5)
	cap(Vector3(-.902,1.142,.239),.032,.013,Color("a72115"),MAT,28,PI*.5)
	for i in 12:
		_box(Vector3(-.915,1.387+i*.012,.221),Vector3(.129,.006,.015),DARK,MAT)
