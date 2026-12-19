extends "res://scripts/backlot_office.gd"

const MAGENTA:=Color("d92b80")
const PLUM:=Color("65246f")
const YELLOW:=Color("ffb92c")
const TURQUOISE:=Color("1bbbc6")
const DOLLY:=4.31
const COUNTER:=Vector3(-7.043,.0,9.262)
const FLOOR:=.046

func _flight_case(p:Vector3,size:Vector3,dye:Color)->void:
	var mid:=p+Vector3.UP*size.y*.5
	_box(mid,size,dye,MAT)
	for sign_y:float in [-1.,1.]:
		var edge:=mid+Vector3.UP*(sign_y*(size.y*.5-.023))
		_box(edge,Vector3(size.x+.036,.057,size.z+.024),STEEL,STEELWORK)
		var grip:=mid+Vector3.BACK*(size.z*.5+.038)*sign_y
		_box(grip,Vector3(.228,.099,.022),JET,STEELWORK)
		_bar(grip+Vector3.LEFT*.065,grip+Vector3.RIGHT*.065,.0183,CHROME)
		for side:float in [-1.,1.]:
			var bar:=mid+Vector3((size.x*.5-.019)*side,.0,(size.z*.5-.022)*sign_y)
			_box(bar,Vector3(.062,size.y,.076),CHROME,STEELWORK)
			_box(bar+Vector3((-.153)*side,size.y*.209,.0),Vector3(.065,.113,.132),GRAY,STEELWORK)
	_box(mid+Vector3.UP*size.y*.199,Vector3(size.x+.011,.026,size.z+.023),STEEL,STEELWORK)

func booth()->void:
	_flight_case(Vector3.UP*.073,Vector3(2.31,.761,1.11),PLUM)
	for sign_x:float in [-1.,1.]:
		var post:=Vector3(1.07*sign_x,.0,-.467)
		_bar(post,post+Vector3.UP*3.024,.041,STEEL)
		_bar(post+Vector3.UP*2.05,post+Vector3(-.453*sign_x,2.591,.0),.028,STEEL)
		_box(post+Vector3.UP*.069,Vector3(.367,.124,.28),JET,MAT)
		for j in 5:cap(post+Vector3.UP*(.87+.108*j),.046,.067,YELLOW,MAT,9)
	_box(Vector3(0,2.844,-.454),Vector3(2.619,.771,.138),DARK,MAT)
	_box(Vector3(0,2.721,-.454),Vector3(2.493,.464,.161),MAGENTA,MAT)
	for i in 9:
		var a:=Vector3(-1.25+i*.287,2.978,-.381)
		_face(a,a+Vector3.RIGHT*.161,a+Vector3(.296,.212,0),a+Vector3(.135,.212,.0),CHALK,MAT)
		var b:=a+Vector3.FORWARD*.147
		_face(b,b+Vector3.UP*.212+Vector3.RIGHT*.135,b+Vector3(.291,.212,.0),b+Vector3.RIGHT*.156,CHALK,MAT)
	_flight_case(Vector3(-.744,.837,-.118),Vector3(.527,.321,.535),TURQUOISE)
	# A stack of scripts, a radio handset and the coffee that outlasted the shoot.
	_box(Vector3(.758,.881,.008),Vector3(.398,.084,.497),CHALK,MAT)
	_box(Vector3(.68,.936,.008),Vector3(.075,.031,.534),CORAL,MAT)
	mug(Vector3(.539,.838,-.34),YELLOW,-1.)
	_box(Vector3(-.371,.967,-.184),Vector3(.094,.246,.056),JET,MAT)
	_bar(Vector3(-.392,1.075,-.182),Vector3(-.392,1.314,-.18),.011,JET)

func booth_sign(shop:Node3D)->void:
	_sign(shop,"P R O P S",Vector3(0,2.713,-.364),.394,2.133,CHALK)
	_sign(shop,"CAST  &  CREW",Vector3(0,2.717,-.546),.349,2.246,YELLOW)
	shop.get_child(-1).rotation.y=PI

func jug()->void:
	# Origin sits on the handgrip. The purple prop is stamped on both sides.
	var p:=Vector3.DOWN*.312
	_box(p,Vector3(.394,.405,.214),MAGENTA,MAT)
	_box(p,Vector3(.443,.344,.219),MAGENTA,MAT)
	for side:float in [-1.,1.]:
		var rib:=p+Vector3.UP*(.172*side)
		_box(rib,Vector3(.421,.048,.229),PLUM,MAT)
		var foot:=Vector3(.112*side,-.136,.0)
		_bar(foot,Vector3(.082*side,.0,.0),.031,PLUM,MAT)
		_box(p+Vector3.BACK*.116*side,Vector3(.352,.222,.018),YELLOW,MAT)
		_box(p+Vector3.BACK*.126*side,Vector3(.317,.178,.009),BLUE,MAT)
		for j in [-1.,1.]:
			var bolt_at:=p+Vector3(.189*j,.0,.117*side)
			_box(bolt_at,Vector3(.016,.23,.014),PLUM,MAT)
	_bar(Vector3.LEFT*.096,Vector3.RIGHT*.096,.027,PLUM,MAT)
	_bar(Vector3.LEFT*.064,Vector3.RIGHT*.064,.031,JET)
	cap(Vector3(-.164,-.143,.0),.049,.061,JET,MAT,13)
	cap(Vector3(-.164,-.089,.0),.058,.057,YELLOW,MAT,15)
	for i in 12:
		var a:=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/12.)*.056+Vector3(-.164,-.086,.0)
		_bar(a,a+Vector3.UP*.05,.006,BRASS,MAT)

func jug_text(jar:Node3D)->void:
	for s:float in [-1.,1.]:
		_sign(jar,"GAS",Vector3(0,-.318,.138*s),.176,.265,YELLOW)
		jar.get_child(-1).rotation.y=PI if s<.0 else .0

func camera_cart()->void:
	_box(Vector3(0,.269,.0),Vector3(1.75,.233,1.13),JET,STEELWORK)
	for sign_x:float in [-1.,1.]:
		for sign_z:float in [-1.,1.]:
			var wheel:=Vector3(.693*sign_x,.225,sign_z*.421)
			cap(wheel+Vector3.FORWARD*.092,.149,.184,DARK,MAT,14,PI*.5)
			cap(wheel+Vector3.FORWARD*.096,.097,.192,SILL,STEELWORK,14,PI*.5)
		var fender:=Vector3(sign_x*.91,.346,.0)
		_box(fender,Vector3(.171,.233,1.306),YELLOW,MAT)
		for i in 7:_box(fender+Vector3(.0,.0,(i-3)*.172),Vector3(.176,.239,.076),DARK,MAT)
		cap(Vector3(.754*sign_x,.363,.0),.075,.139,RED,LAMP,10)
	# Low, wheeled studio camera on a three-point fluid head.
	for i in 3:
		var low:=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/3.)*.516+Vector3.UP*.366
		_bar(low,Vector3.UP*1.405,.053,SILL)
		_bar(low+Vector3.UP*.128,Vector3.UP*.782,.026,STEEL)
	cap(Vector3.UP*1.323,.195,.125,JET,STEELWORK,18)
	_box(Vector3(0,1.62,.0),Vector3(.362,.423,.615),JET,MAT)
	_box(Vector3(0,1.659,.312),Vector3(.274,.249,.077),GRAY,MAT)
	_box(Vector3(0,1.659,.357),Vector3(.23,.199,.019),Color("65bcc4"),LAMP)
	for s:float in [-1.,1.]:
		for k in 6:_box(Vector3(.182*s,1.711-k*.039,.071),Vector3(.023,.021,.219),DARK,MAT)
		var grip:=Vector3(.163*s,1.497,.121)
		_bar(grip,grip+Vector3(.177*s,-.228,.628),.019,STEEL)
		_bar(grip+Vector3(.177*s,-.228,.628),grip+Vector3(.177*s,-.271,.793),.032,JET)
	for j in 7:
		var c:Color=[GRAY,STEEL,JET,DARK,GRAY,YELLOW,JET][j]
		cap(Vector3(0,1.638,-.281-j*.053),.155+.008*(j%3),.061,c,STEELWORK,19,-PI*.5)
	cap(Vector3(0,1.638,-.66),.137,.017,GLASS,STEELWORK,19,-PI*.5)
	cap(Vector3(0,1.831,.172),.051,.053,RED,LAMP,12)

func _fresnel(p:Vector3)->void:
	var a:=p+Vector3.UP*3.74
	_bar(p,a,.067,SILL)
	cap(p,.081,2.34,STEEL,STEELWORK,9)
	for j in 3:
		var foot:=p+Vector3.FORWARD.rotated(Vector3.UP,TAU*j/3.)*.871
		_bar(foot,p+Vector3.UP*1.318,.048,SILL)
		_bar(foot,p+Vector3.UP*.387,.029,STEEL)
		cap(foot,.086,.098,JET,MAT,8)
	for j in 5:cap(p+Vector3.UP*(.937+j*.173),.092,.088,YELLOW,MAT,10)
	var light:=a+Vector3.UP*.487
	for i in range(-1,2):
		var pos:=light+Vector3(.711*i,.0,.0)
		cap(pos+Vector3.BACK*.276,.35,.716,JET,STEELWORK,14,-PI*.5)
		cap(pos+Vector3.FORWARD*.349,.372,.095,STEEL,STEELWORK,15,-PI*.5)
		cap(pos+Vector3.FORWARD*.44,.311,.021,CHALK,LAMP,19,-PI*.5)
		for s:float in [-1.,1.]:
			var flap:=pos+Vector3(.0,.336*s,-.423)
			var h:=Vector3.RIGHT*.31
			var far:=flap+Vector3(.0,.148*s,-.364)
			_face(flap+h,flap-h,far-h,far+h,JET,STEELWORK)
			_bar(pos+Vector3(.0,.36*s,.0),pos+Vector3(.0,.36*s,.206),.016,GRAY)
	_box(a,Vector3(2.34,.117,.127),JET,STEELWORK)

func _panel(p:Vector3,span:float)->void:
	for sign_x:float in [-1.,1.]:
		var post:=p+Vector3.RIGHT*sign_x*.5*span
		_box(post+Vector3.UP*.095,Vector3(.49,.175,.689),JET,MAT)
		_bar(post,post+Vector3.UP*1.116,.063,SILL)
		cap(post+Vector3.UP*1.064,.08,.133,YELLOW,LAMP,9)
	for y:float in [.662,.993]:_box(p+Vector3.UP*y,Vector3(span,.186,.113),YELLOW,MAT)
	var count:=floori(span/.42)
	for j in count-1:
		var x:=.439+.42*j-span*.5
		for s in [1.,-1.]:
			for k in 2:
				var a:=p+Vector3(x-.195,.571+.33*k,.058*s)
				_face(a,a+Vector3.RIGHT*.194,a+Vector3(.337,.183,.0),a+Vector3(.143,.183,.0),JET,MAT)

const RIG_X:=8.84
const RIG_Z:=3.287
const BARRIER_X:=6.71
const BARRIER_W:=6.79
const BARRIER_Z:=13.127
func equipment()->void:
	var p:=Vector3(0,FLOOR,DOLLY)
	for side:float in [-1.,1.]:
		var rail:=p+Vector3.BACK*(side*.421)
		_box(rail+Vector3.UP*.039,Vector3(15.331,.07,.076),CHROME,STEELWORK)
		_box(rail+Vector3.BACK*side*.281,Vector3(15.136,.012,.053),YELLOW,MAT)
		_box(rail+Vector3.RIGHT*7.549*side+Vector3.UP*.131,Vector3(.232,.227,.154),YELLOW,MAT)
		_fresnel(Vector3(side*RIG_X,FLOOR,RIG_Z))
		_panel(Vector3(side*BARRIER_X,FLOOR,BARRIER_Z),BARRIER_W)
		_flight_case(Vector3(side*9.156,FLOOR,-.919),Vector3(1.351,.879,1.073),TURQUOISE)
		_flight_case(Vector3(side*9.234,FLOOR+.88,-.94),Vector3(1.117,.711,.857),BLUE)
	for i in range(-13,14):
		_box(p+Vector3.RIGHT*.577*i,Vector3(.105,.027,1.183),WALNUT,MAT)
	for side:float in [-1.,1.]:
		for i in range(-6,7):
			var off:=Vector3(.9*i,FLOOR+.002,side*.113+11.596)
			_box(off,Vector3(.6,.007,.1),CHALK,MAT)
		for z in [1.78,7.84]:
			for x in [-2.3,.0,2.3]:
				var arrow:=Vector3(x,FLOOR+.004,z)
				_bar(arrow+Vector3(.319*side,.0,-.31),arrow,.033,YELLOW,MAT)
	_flight_case(Vector3(7.82,FLOOR,8.161),Vector3(2.143,.866,1.186),BLUE)
	_flight_case(Vector3(8.34,FLOOR+.866,8.17),Vector3(.89,.55,.84),PLUM)
	var slate:=Vector3(6.549,1.761,10.841)
	_box(slate,Vector3(4.779,.902,.281),JET,MAT)
	_box(slate+Vector3.UP*.426,Vector3(4.834,.044,.289),GILT,STEELWORK)
	_box(slate-Vector3.UP*.429,Vector3(4.834,.066,.318),GILT,STEELWORK)
	for i in 2:
		var post:=slate+Vector3(1.834*(i*2-1),-.614,.0)
		_box(post,Vector3(.26,2.194,.184),JET,STEELWORK)

func studio_title(signboard:Node3D)->void:
	_sign(signboard,"PASSING WIND PICTURES",Vector3(6.549,1.764,10.994),.578,4.335,CHALK)
	_sign(signboard,"SOUNDSTAGE    /    02",Vector3(6.549,1.764,10.689),.534,4.287,CHALK)
	signboard.get_child(-1).rotation.y=PI

# Broken set dressing. Baked once per bay, revealed as the floor gives way.
func rubble(column:int)->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=7214+column*1601
	for i in 5:
		oval(Vector3(rng.randf_range(-.43,.43),.539,rng.randf_range(-.77,.77)),Vector3(2.383,1.136,2.679),Color("534c4b"),.0,.0,BRICK,13)
	for i in 367:
		var first:=positions.size()
		var x:=rng.randf_range(-2.31,2.31)
		var z:=rng.randf_range(-2.79,2.74)
		var bias:=1.-smoothstep(.0,4.627,Vector2(x*1.23,z).length())
		var y:=.561+smoothstep(.18,.997,bias)*rng.randf_range(.821,1.307)
		var tilt:=Basis.from_euler(Vector3(rng.randf_range(-.748,.749),rng.randf_range(-3.12,3.12),rng.randf_range(-.692,.694)))
		var off:=Vector3(x,y,z)
		if i<18:
			var height:=rng.randf_range(.7,2.218)
			for j in 3:
				var bar:=Vector3(.126*(j-1),.0,.0)
				var tip:=bar+Vector3(.0,height,.0)
				_bar(bar,tip,.022,CHARCOAL)
				_bar(tip,tip+Vector3(.096*j,-.119,.319),.022,CHARCOAL)
			for j in 4:_box(Vector3(.0,height*.211*j,.0),Vector3(.446,.043,.076),GRAY,STEELWORK)
		elif i<35:
			var span:=rng.randf_range(.796,2.612)
			_box(Vector3.ZERO,Vector3(span,.2,.106),SILL,STEELWORK)
			for s in [-1.,1.]:_box(Vector3(.0,.109*s,.0),Vector3(span,.046,.252),CHARCOAL,STEELWORK)
		else:
			var color:Color=[Color("715047"),Color("a2775d"),Color("82828a"),Color("695b54"),Color("908781"),JET,Color("606563"),SILL][rng.randi_range(0,7)]
			var size:=rng.randf_range(.15,.513)
			if i>101:size*=.615
			_box(Vector3.ZERO,Vector3(size*1.976,.86*size,size*1.43),color,BRICK if i%3==0 else LIMESTONE)
		for k in range(first,positions.size()):
			positions[k]=off+tilt*positions[k]
			normals[k]=tilt*normals[k]

# A foam PU Pay coin has its axle along X. Build upright in XY, then
# turn the complete prop so the fluted rim meets the ground.
func medallion()->void:
	cap(Vector3.FORWARD*.479,1.112,.958,GILT,STEELWORK,56,PI*.5)
	for s:float in [-1.,1.]:
		cap(Vector3.BACK*.475*s,1.082,.053,BRASS,MAT,47,s*PI*.5)
		cap(Vector3.BACK*.526*s,.966,.026,BLUE,MAT,47,s*PI*.5)
		cap(Vector3.BACK*.547*s,.881,.014,BREAKER,MAT,47,s*PI*.5)
		cap(Vector3.BACK*.559*s,.831,.011,BRASS,MAT,47,s*PI*.5)
		for j in 29:
			var radial_dir:=Vector3.UP.rotated(Vector3.BACK,TAU*j/29.)
			cap(radial_dir*1.019+Vector3.BACK*.532*s,.034,.017,YELLOW,LAMP,7,s*PI*.5)
	for j in 32:
		var r:=Vector3.UP.rotated(Vector3.BACK,TAU*j/32.)
		_bar(r*1.086+Vector3.FORWARD*.467,r*1.086+Vector3.BACK*.467,.047,BRASS if j%2 else GILT,MAT)
	for j in 4:
		var r:=Vector3.UP.rotated(Vector3.BACK,TAU*j/4.)
		var tilt:=Vector3.BACK.cross(r)
		for k in range(-2,3):
			var point:=r*1.16
			var a:=point+tilt*(k*.105)
			var b:=point+tilt*((k+1)*.105)
			_face(a+Vector3.FORWARD*.314,b+Vector3.FORWARD*.314,b+Vector3.BACK*.314,a+Vector3.BACK*.314,BLUE,MAT)
		for z in [-.338,.338]:_bar(r*1.169+Vector3.BACK*z-tilt*.216,r*1.169+Vector3.BACK*z+tilt*.3,.036,YELLOW,LAMP)

func value(parent:Node3D)->void:
	for j in range(4):
		var spot:=Node3D.new()
		parent.add_child(spot)
		spot.rotation.z=PI*.5*j
		spot.position=Vector3.UP.rotated(Vector3.BACK,PI*.5*j)*1.176
		_sign(spot,"$39.99",Vector3.ZERO,.363,.509,YELLOW)
		spot.get_child(-1).rotation.x=-PI*.5
	for s:float in [-1.,1.]:
		_sign(parent,"PU",Vector3.BACK*.581*s,.984,1.234,BLUE)
		if s<.0:parent.get_child(-1).rotation.y=PI

func path_warning()->void:
	for sign_x:float in [-1.,1.]:
		for k in 13:
			var z:=.854+k*1.144
			_box(Vector3(.946*sign_x,.0,z),Vector3(.078,.014,.774),RED,LAMP)
		for j in 6:
			var p:=Vector3(.0,.005,1.646+j*2.381)
			_bar(p,p+Vector3(.44*sign_x,0,-.424),.057,RED,LAMP)

func target_pad(size:float)->void:
	lathe(Vector3.ZERO,[.0,size-.128,.016,size-.126,.016,size,.0,size],ICE,LAMP,41)
	for s in [-1.,1.]:
		var dir:=Vector3.RIGHT.rotated(Vector3.UP,s*.7854)*size*.474
		_bar(dir,-dir,.037,ICE,LAMP)

func wrap_line()->void:
	for i in 2:
		var p:=Vector3(0,.0,.254*i)
		_box(p,Vector3(6.631,.013,.119),ICE,LAMP)
	for s in [-1.,1.]:
		var a:=Vector3(3.223*s,.0,.068)
		cap(a,.14,.487,BLUE,MAT,12)
		for j in 4:cap(a+Vector3.UP*(.51+j*.261),.074,.231,ICE,LAMP,9)
