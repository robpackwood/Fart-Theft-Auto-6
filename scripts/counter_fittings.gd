extends "res://scripts/studio_parts.gd"

# Reusable fittings. Coordinate origin is the middle of the storefront,
# with the entrance at +Z. Mesh tags are shared with the room shader.
const CHALK:=Color("fff2d9")
const COPPER:=Color("b86134")
const ESPRESSO:=Color("4b221e")
const CHROME:=Color("c6d0d7")
const CERAMIC:=Color("e6f1ea")
const VELVET:=Color("77384a")
const MOSS:=Color("468557")
const GLASS:=Color("225264")

func mug(at:Vector3,tint:Color,handle:float)->void:
	lathe(at,[.0,.047,.012,.06,.069,.076,.093,.075,.093,.067,.077,.064],tint,MAT,20)
	cap(at+Vector3.UP*.078,.065,.004,ESPRESSO,MAT,22)
	for j in 3:
		var p:=at+Vector3(0,.0823,-.017+j*.018)
		oval(p,Vector3(.032-.005*j,.001,.011),Color("ebab60"),.0,.0,MAT,8)
	var pts:=[]
	var width:=[]
	for j in 7:
		var a:float=PI*j/6.
		pts.append(at+Vector3(handle*(.064+.041*sin(a)),.051+.028*cos(a),0))
		width.append(.009)
	sweep(pts,width,tint,.0,MAT,7)

func coffee_bar()->void:
	var p:=Vector3(-1.52,1.082,-.029)
	# A two-group lever machine with drip tray, steam wand and gauges.
	_box(p+Vector3(0,.025,0),Vector3(1.055,.053,.53),STEEL,STEELWORK)
	_box(p+Vector3(0,.282,-.184),Vector3(.99,.529,.185),Color("9e3326"),VINYL)
	_box(p+Vector3(0,.486,.0),Vector3(1.12,.212,.47),COPPER,STEELWORK)
	_box(p+Vector3(0,.587,.0),Vector3(1.141,.034,.485),CHROME,STEELWORK)
	for i in 23:_box(p+Vector3((i-11)*.039,.055,.098),Vector3(.021,.005,.296),GRAY,STEELWORK)
	for j in [-1.,1.]:
		cap(p+Vector3(.499*j,.207,.011),.031,.331,CHROME,STEELWORK,14)
		cap(p+Vector3(.195*j,.336,.1),.09,.111,CHARCOAL,MAT,20)
		cap(p+Vector3(.195*j,.326,.1),.091,.023,CHROME,STEELWORK,20)
		cap(p+Vector3(.195*j,.284,.1),.029,.044,CHROME,STEELWORK,16)
		_bar(p+Vector3(.195*j,.35,.14),p+Vector3(.322*j,.35,.366),.019,CHARCOAL,MAT)
		cap(p+Vector3(.38*j,.488,.228),.066,.026,GILT,STEELWORK,24,PI*.5)
		cap(p+Vector3(.38*j,.488,.254),.056,.005,CHALK,MAT,24,PI*.5)
		_bar(p+Vector3(.38*j,.487,.262),p+Vector3(.404*j,.521,.262),.004,RED)
		mug(p+Vector3(.195*j,.061,.11),CERAMIC,j)
		for n in 3:
			cap(p+Vector3((n*.103+.024)*j,.491,.242),.028,.015,JET,MAT,12,PI*.5)
			cap(p+Vector3((n*.103+.024)*j,.491,.26),.012,.005,ICE if n==0 else AMBER,LAMP,10,PI*.5)
		for k in 3:
			var cup:=p+Vector3(.21*j,.612+k*.084,-.014)
			mug(cup,CHALK,j)
	_bar(p+Vector3(.43,.41,.078),p+Vector3(.425,.195,.32),.012,CHROME)
	_bar(p+Vector3(.425,.195,.32),p+Vector3(.4,.123,.307),.012,CHROME)
	for i in 4:
		p=Vector3(1.299+.232*i,1.082,.055)
		cap(p,.108,.015,CHALK,MAT,22)
		if i==3:
			mug(p+Vector3.UP*.016,MOSS,1.)
			continue
		lathe(p,[.011,.059,.09,.08,.107,.083,.13,.069,.146,.032,.146,0],Color("a35431"),MAT,16)
		for j in 9:
			var f:=j*2.39
			oval(p+Vector3(sin(f)*.047,.143,cos(f)*.049),Vector3(.012,.015,.012),ESPRESSO,.0,.0,MAT,6)
	for j in [-1.,1.]:
		for i in 6:
			var bag:=Vector3(j*(1.32+.292*i),1.042,-1.971)
			_box(bag+Vector3.UP*.158,Vector3(.233,.31,.149),[WALNUT,COPPER,GRAY][i%3],PAPER)
			_box(bag+Vector3.UP*.341,Vector3(.222,.054,.071),GILT,PAPER)
			cap(bag+Vector3(0,.16,.074),.067,.01,CHALK,MAT,14,PI*.5)
			oval(bag+Vector3(0,.16,.083),Vector3(.026,.046,.006),ESPRESSO,.0,.41,MAT,9)

func cafe_table(at:Vector3,side:float)->void:
	var p:=at+Vector3(-.442*side,-.204,0)
	cap(p+Vector3.DOWN*.69,.254,.038,JET,STEELWORK,16)
	cap(p+Vector3.DOWN*.654,.043,.653,JET,STEELWORK,14)
	cap(p,.516,.062,WALNUT,WOOD,32)
	cap(p+Vector3.UP*.049,.52,.013,GILT,STEELWORK,32)
	cap(p+Vector3.UP*.056,.50,.009,WALNUT,WOOD,32)
	mug(p+Vector3(.2,.065,.03),CHALK,1.)
	lathe(p+Vector3(-.055,.062,-.101),[.0,.058,.11,.093,.148,.076],MOSS,MAT,12)
	for j in 5:
		var tip:=p+Vector3(.08*sin(j*2.4)-.055,.364+.088*cos(j*4.),.056*cos(j*2.4)-.101)
		_bar(p+Vector3(-.055,.155,-.101),tip,.004,MOSS)
		oval(tip,Vector3(.036,.043,.036),[CHALK,AMBER,RED][j%3],.0,.0,MAT,6)
	for j in [-1.,1.]:
		var chair:=p+Vector3(-.12*side,-.238,.647*j)
		furnishing("chair",chair,VELVET,CHALK,Basis(Vector3.UP,(.0 if j>0. else PI)+.081*side))

func planter(at:Vector3)->void:
	furnishing("palm",at,CERAMIC,CHALK,Basis(Vector3.UP,at.x*.77))

func washer(at:Vector3,side:float,number:int)->void:
	# Front-loading stack facing the aisle.
	for i in 2:
		var p:=Vector3(side*2.869,.619+i*.955,at.z)
		_box(p+Vector3(side*.45,.013,0),Vector3(.921,.939,1.395),CERAMIC,MAT)
		_box(p+Vector3(side*.43,-.438,0),Vector3(.914,.048,1.38),GLASS)
		_box(p+Vector3(-side*.029,.329,0),Vector3(.071,.186,1.39),GRAY,STEELWORK)
		_box(p+Vector3(-side*.075,.33,.281),Vector3(.026,.101,.315),DARK)
		_box(p+Vector3(-side*.091,.331,.251),Vector3(.01,.057,.189),ICE if i==0 else AMBER,LAMP)
		for j in 4:
			_box(p+Vector3(-side*.077,.332,-.566+j*.106),Vector3(.04,.068,.072),[GILT,ICE,CHROME,RED][j],LAMP if number==j else MAT)
		for j in 7:_box(p+Vector3(-side*.071,-.31,.436+j*.032),Vector3(.034,.135,.009),GLASS)
		_box(p+Vector3(-side*.062,-.094,-.369),Vector3(.12,.186,.083),STEEL,STEELWORK)
		var flip:=Transform3D(Basis(Vector3.BACK,side*PI*.5),p+Vector3.DOWN*.078)
		shape([[.0,.32,.32,0],[.067,.342,.342,0],[.107,.312,.312,0],[.112,.26,.26,0],[.069,.248,.248,0]],CHROME,STEELWORK,.0,32,flip)
		shape([[.01,.265,.265,0],[.075,.264,.264,0],[.093,.231,.231,0],[.09,.0001,.0001,0]],Color("123645"),MAT,.0,32,flip)
		for angle in 9:
			var a:=angle*.16-.87
			_box(p+Vector3(-side*.098,-.078+cos(a)*.217,sin(a)*.214),Vector3(.018,.027,.027),CERAMIC,STEELWORK)
	_box(Vector3(2.894*side,2.093,at.z),Vector3(.281,.027,1.46),ICE,LAMP)

func laundry_counter()->void:
	for j in 4:
		var p:=Vector3(-1.926+j*.27,1.083,.097)
		var tint:Color=[AMBER,Color("18a97e"),RED,Color("49b9fa")][j]
		lathe(p,[0.,.082,.28,.092,.309,.066,.318,.033,.354,.033],tint,MAT,14)
		cap(p+Vector3.UP*.337,.047,.064,CHALK,MAT,12)
		cap(p+Vector3.UP*.051,.095,.154,CHALK,MAT,14)
		oval(p+Vector3(.0,.132,.091),Vector3(.066,.051,.015),tint,.0,-.3,MAT,12)
	for n in 2:
		for j in 4:
			var p:=Vector3(1.37+n*.403,1.12+j*.083,.095)
			_box(p,Vector3(.38,.076,.412),[MOSS,AMBER,ICE,CHROME][(n+j)%4],VINYL)
			_box(p+Vector3(0,0,.209),Vector3(.357,.014,.012),CHALK)

func office_side(at:Vector3,side:float,n:int)->void:
	var p:=at-Vector3(.61*side,.917,0)
	if n==1:
		planter(p)
		return
	if n==2:
		_box(p+Vector3(.1*side,.204,0),Vector3(.821,.352,1.644),JET)
		for j in [-1.,1.]:
			_box(p+Vector3(.02*side,.451,.389*j),Vector3(.88,.15,.768),Color("6e3131"),VINYL)
			_box(p+Vector3(.468*side,.651,.389*j),Vector3(.254,.57,.793),VELVET,VINYL)
			_box(p+Vector3(.07*side,.53,.844*j),Vector3(.94,.298,.142),VELVET,VINYL)
			_box(p+Vector3(.07*side,.698,.844*j),Vector3(.94,.048,.151),GILT,STEELWORK)
		return
	# Security turnstile, card reader and signal lamp.
	_box(p+Vector3(0,.506,0),Vector3(.433,1.004,.89),GRAY,STEELWORK)
	_box(p+Vector3(0,1.027,0),Vector3(.455,.054,.94),GILT,STEELWORK)
	_box(p+Vector3(0,1.09,.244),Vector3(.172,.074,.251),JET)
	_box(p+Vector3(0,1.128,.244),Vector3(.144,.011,.156),ICE,LAMP)
	for j in 3:
		var axis:=Vector3(0,sin(j*TAU/3.),cos(j*TAU/3.))
		var hub:=p+Vector3(-.25*side,.604,0)
		_bar(hub,hub+axis*.448-Vector3.RIGHT*side*.618,.036,CHROME)
	_box(p+Vector3(0,.835,.446),Vector3(.3,.04,.018),RED,LAMP)

func reception()->void:
	var at:=Vector3(-1.471,1.08,-.039)
	_box(at+Vector3.UP*.036,Vector3(.49,.06,.287),CHARCOAL)
	_box(at+Vector3.UP*.224,Vector3(.127,.431,.056),CHROME,STEELWORK)
	_box(at+Vector3.UP*.446,Vector3(.865,.51,.073),JET)
	_box(at+Vector3(0,.448,.041),Vector3(.82,.46,.016),Color("0a2937"),MAT)
	for i in 22:
		var high:=.13+.05*sin(i*7.93)+.088*cos(i*2.1)+i*.008
		_box(at+Vector3((i-10.5)*.034,.268+high*.5,.059),Vector3(.019,high,.009),RED if i%3==0 else ICE,LAMP)
	for n in 5:
		_box(Vector3(1.724,1.12+.058*n,.02),Vector3(.519,.058,.461),Color("f1dbb5"),PAPER)
		_box(Vector3(1.722,1.149+.058*n,.02),Vector3(.541,.011,.468),WALNUT,WOOD)
	for i in 3:
		_box(Vector3(.0,1.087+.018*i,.249),Vector3(.32,.02,.215),STEEL,PAPER)

func butcher()->void:
	for j in 3:
		var at:=Vector3(-1.846+j*.563 if j<2 else 1.696,1.083,.093)
		_box(at,Vector3(.544,.022,.422),WALNUT,WOOD)
	for side in [-1.,1.]:
		_bar(Vector3(side*2.18,2.163,-1.746),Vector3(side*3.68,2.163,-1.746),.023,STEEL)
		for i in 6:
			var spot:=Vector3(side*(2.35+.211*i),2.161,-1.746)
			_bar(spot,spot-Vector3.UP*.192,.007,CHALK)
			var p:=spot-Vector3.UP*(.673+.092*cos(i*6.71))
			oval(p+Vector3.UP*.23,Vector3(.091,.278,.092),Color("963422") if i%2==0 else COPPER,.0,.0,MAT,11)
			for j in 4:cap(p+Vector3.UP*(.071+.104*j),.09,.011,ALLOY,MAT,12)
			cap(p+Vector3.UP*.133,.095,.124,CHALK,MAT,14)

func tumble()->void:
	for i in 7:
		var f:=i*2.31
		var c:Color=[AMBER,CHROME,MOSS,RED,VELVET,CHALK,COPPER][i]
		oval(Vector3(.128*cos(f),.096*sin(f),.007*i),Vector3(.079,.054,.025),c.darkened(.21),.0,f,MAT,9)
	# Foam along the inside of the drum.
	for i in 15:
		var p:=Vector3(.182*sin(i*1.43),.166*cos(i*1.43),.056)
		var r:=.008+.009*(1.+cos(.72*i))
		oval(p,Vector3(r,r,r),CERAMIC,.0,.0,MAT,6)

func slicer()->void:
	cap(Vector3.ZERO,.187,.044,CHROME,STEELWORK,48,PI*.5)
	cap(Vector3.BACK*.042,.16,.016,STEEL,STEELWORK,36,PI*.5)
	cap(Vector3.BACK*.055,.038,.018,CHARCOAL,STEELWORK,18,PI*.5)
	for j in 5:bolt(Vector3(.091*sin(j*TAU/5.),.091*cos(j*TAU/5.),.06))

func foam()->void:
	for j in 6:
		var p:=Vector3(.042*cos(j*2.41),.089+.012*sin(j*6.41),.042*sin(j*2.41))
		oval(p,Vector3(.039,.037,.038),CHALK,.0,.0,MAT,9)
