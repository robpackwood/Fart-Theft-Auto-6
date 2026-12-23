extends "res://scripts/counter_fittings.gd"

func swivel()->void:
	for k in 5:
		var n:=Vector3(sin(k*TAU/5.),0,cos(k*TAU/5.))
		var at:=n*.332
		_bar(Vector3.UP*.177,at+Vector3.UP*.108,.032,STEEL)
		_bar(at+Vector3.UP*.109,at+Vector3.UP*.044,.013,JET)
		oval(at+Vector3.UP*.05,Vector3(.057,.052,.034),DARK,.0,.0,MAT,12)
		cap(at+Vector3(0,.049,.027),.023,.011,STEEL,STEELWORK,12,PI*.5)
	lathe(Vector3.ZERO,[.109,.047,.13,.062,.269,.057,.31,.041,.402,.041],STEEL,STEELWORK,16)
	cap(Vector3.UP*.179,.067,.117,CHARCOAL,MAT,16)
	_box(Vector3(0,.388,0),Vector3(.43,.049,.39),DARK)
	_bar(Vector3(0,.377,0),Vector3(-.31,.322,0),.014,STEEL)
	_box(Vector3(-.304,.319,0),Vector3(.098,.026,.066),JET)
	for side in [-1.,1.]:
		_bar(Vector3(side*.236,.397,-.014),Vector3(side*.301,.711,-.021),.032,GILT)
		_box(Vector3(side*.309,.73,-.039),Vector3(.079,.057,.39),ESPRESSO,VINYL)
		_bar(Vector3(side*.197,.388,-.023),Vector3(side*.217,.495,.269),.037,GRAY)
		_bar(Vector3(side*.217,.491,.26),Vector3(side*.231,1.135,.403),.032,GILT)
	oval(Vector3(0,.46,0),Vector3(.328,.091,.305),VELVET,.0,.0,VINYL,22)
	for j in 4:
		oval(Vector3(0,.588+j*.152,.263+j*.034),Vector3(.313-j*.005,.132,.089),Color("883535"),.0,.0,VINYL,18)
		for side in [-1.,1.]:oval(Vector3(side*.131,.588+j*.152,.186+j*.034),Vector3(.021,.018,.014),GILT,.0,.0,STEELWORK,9)
	oval(Vector3(0,1.193,.409),Vector3(.27,.141,.086),VELVET,.0,.0,VINYL,18)
	_box(Vector3(0,1.015,.432),Vector3(.305,.138,.014),GILT,STEELWORK)
	for j in range(5):
		_box(Vector3((j-2)*.038,1.001,.444),Vector3(.014,.035+.019*absf(j-2),.007),JET)

func loft()->void:
	_box(Vector3(0,-.219,0),Vector3(10.7,.391,8.03),CHARCOAL)
	for i in range(-10,10):
		for j in range(-4,4):
			var at:=Vector3(i*.52+.26,-.018,j*.971+.485)
			var tint:=Color("b88462").lerp(Color("784633"),.11*posmod(i*11+j*13,8))
			if absi(i)>=9 or j in [-4,3]:tint=Color("244453")
			_box(at,Vector3(.516,.036,.966),tint,WOOD)
	for side in [-1.,1.]:
		_box(Vector3(5.13*side,.143,0),Vector3(.174,.289,7.84),GRAY)
		_box(Vector3(5.038*side,.206,0),Vector3(.031,.049,7.77),GILT,LAMP)
		for i in range(-2,3):
			_box(Vector3(5.117*side,1.946,i*1.924),Vector3(.122,3.919,.146),DARK)
			_box(Vector3(5.052*side,1.944,i*1.924+.036),Vector3(.027,3.908,.017),GILT)
		for y in [1.183,3.011]:
			_box(Vector3(5.116*side,y,0),Vector3(.081,.082,7.88),CHARCOAL)
			_box(Vector3(5.068*side,y+.044,0),Vector3(.067,.035,7.88),GILT,STEELWORK)
		for x in [3.21,4.233]:
			planter(Vector3(x*side,.0,-3.486))
		for j in 3:
			var at:=Vector3(side*4.832,2.882,-2.789+j*2.527)
			_bar(at,at+Vector3.UP*.443,.015,STEEL)
			lathe(at,[0.,.173,.021,.174,.149,.096,.189,.031],GILT,STEELWORK,16)
			cap(at,.154,.013,CHALK,LAMP,16)
	for i in range(-4,5):
		var x:=i*1.264
		_box(Vector3(x,1.925,-3.871),Vector3(.081,3.91,.092),JET)
		_box(Vector3(x+.038,1.923,-3.82),Vector3(.021,3.897,.02),GILT)
	for y in [.169,1.2,3.114,3.819]:
		_box(Vector3(0,y,-3.879),Vector3(10.28,.102,.095),CHARCOAL)
		_box(Vector3(0,y+.053,-3.82),Vector3(10.28,.024,.028),GILT,STEELWORK)
	_box(Vector3(0,3.92,-3.449),Vector3(10.58,.271,1.106),JET)
	_box(Vector3(0,3.782,-3.027),Vector3(10.431,.035,.026),CHALK,LAMP)
	for j in [-1.,1.]:
		_box(Vector3(j*4.951,3.926,0),Vector3(.6,.27,7.84),GRAY)
		_box(Vector3(j*4.712,3.762,0),Vector3(.073,.038,7.76),CHALK,LAMP)
		for i in range(-4,5):
			_box(Vector3(i*1.066,.009,j*2.844),Vector3(.276,.016,.054),GILT,STEELWORK)

func elevator()->void:
	_box(Vector3(0,1.477,-.292),Vector3(2.39,3.134,.648),Color("102638"))
	_box(Vector3(0,1.208,.042),Vector3(2.09,2.44,.071),DARK)
	for j in [-1.,1.]:
		var x:float=j*1.164
		_box(Vector3(x,1.383,.087),Vector3(.281,2.942,.317),GILT,STEELWORK)
		_box(Vector3(x,1.322,.259),Vector3(.179,2.691,.042),JET)
		_box(Vector3(x,1.343,.283),Vector3(.051,2.572,.011),ICE,LAMP)
		for h in [.142,.272,2.398,2.667]:_box(Vector3(x,h,.224),Vector3(.311,.049,.154),GILT,STEELWORK)
		for n in 4:_box(Vector3(j*(.064+n*.236),1.21,.085),Vector3(.016,2.366,.014),GRAY)
	_box(Vector3(0,2.443,.127),Vector3(2.094,.072,.142),ICE,LAMP)
	_box(Vector3(0,.034,.172),Vector3(2.1,.067,.373),STEEL,STEELWORK)
	for n in 3:
		for side in [-1.,1.]:
			var d:=Vector3(side*.161,0,.157)
			var p:=Vector3(0,.014,.443+n*.271)
			var width:=Vector3.BACK*.075
			if side<0:_face(p,p+d,p+d+width,p+width,ICE,LAMP)
			else:_face(p,p+width,p+d+width,p+d,ICE,LAMP)
