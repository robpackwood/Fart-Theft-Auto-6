extends "res://scripts/home_furniture.gd"

# Rita and Ed kept the wallpaper, bought a walnut hi-fi and spent the
# rest of the renovation budget on a spectacularly conspicuous clock.
const Layout:=preload("res://scripts/heist_floor.gd")
const SAGE:=Color("8fba79")
const VIOLET:=Color("5b3752")
const ROSE:=Color("ce5864")
const SUNSET:=Color("e78a48")
const TURQUOISE:=Color("287478")
const BRASS:=Color("e9ad50")
const TOAST:=Color("b26438")
const RIND:=Color("ffd83f")
const ONYX:=Color("141428")
const INLAY:=Color("59372e")
const PLUM:=Color("823c56")
const BROCADE:=Color("f8d28b")

func room()->void:
	_floorboards()
	_shell()
	_pantry()
	_study()
	_bedside()
	_hall()

func _floorboards()->void:
	_box(Vector3(0,-.23,0),Vector3(16.34,.46,11.64),INK,WOOD)
	_box(Vector3(0,-.062,0),Vector3(16.19,.112,11.46),INLAY,WOOD)
	# Inlaid oak borders between the kitchen tile and the original parquet.
	for i in 41:
		var z:=(i-20)*.279
		var x:=-2.59
		for j in 7:
			var l:=minf(7.97-x,1.88+.22*sin(i*7.8+j*.15) if j>0 else .31+fposmod(i*.665,1.78))
			if l<.004:break
			var dye:=BIRCH.lerp(TOAST,.53+.36*sin(7.6*i-.67*j))
			_box(Vector3(x+l*.5,.003,z),Vector3(l-.003,.015,.275),dye,WOOD)
			x+=l
	_box(Vector3(-5.27,.001,0),Vector3(5.35,.022,11.26),PALE,ENCAUSTIC)
	for x in [-2.6,2.56]:
		_box(Vector3(x,.013,0),Vector3(.244,.012,11.37),ESPRESSO,WOOD)
		for side in [-1.,1.]:_box(Vector3(x+side*.098,.02,0),Vector3(.02,.005,11.28),BRASS,STEELWORK)
	_mat(Vector3(5.06,.021,-.22),3.79,3.62,ROSE,BROCADE)
	_mat(Vector3(.0,.021,1.67),1.84,4.33,TURQUOISE,PALE)
	_mat(Vector3(-.31,.022,-3.63),3.43,2.91,PLUM,BROCADE)
	_mat(Vector3(-5.12,.023,-2.56),2.69,1.03,PINE,CLOTH)
	_mat(Vector3(.0,.023,4.97),1.86,.85,BIRCH,BLACK_BROWN)
	for side in [-1.,1.]:
		_box(Vector3(side*8.109,-.074,0),Vector3(.122,.113,11.52),BRASS,STEELWORK)
		_box(Vector3(0,-.073,side*5.756),Vector3(16.12,.114,.099),BRASS,STEELWORK)

const BLACK_BROWN:=Color("32201c")
func _shell()->void:
	for i in 3:
		var x:=(i-1)*5.31
		var tint:Color=[SAGE,VIOLET,TURQUOISE][i]
		_box(Vector3(x,1.46,-5.63),Vector3(5.32,2.92,.16),tint,17)
		_box(Vector3(x,1.94,-5.539),Vector3(5.29,1.84,.012),tint,[JADE_TILE,DECO_FAN,LEAF_PRINT][i])
		for y in [.125,1.,2.86]:_box(Vector3(x,y,-5.497),Vector3(5.32,.083,.098),TOAST,WOOD)
		for y in [.19,1.067,2.80]:_box(Vector3(x,y,-5.467),Vector3(5.3,.016,.069),BRASS,STEELWORK)
	for s in [-1.,1.]:
		_box(Vector3(7.996*s,.455,.0),Vector3(.192,.91,11.28),PINE,17)
		_box(Vector3(7.996*s,.93,.0),Vector3(.218,.071,11.36),TOAST,WOOD)
		_box(Vector3(7.99*s,.973,.0),Vector3(.076,.023,11.35),BRASS,STEELWORK)
		_box(Vector3(4.45*s,.16,5.61),Vector3(7.16,.32,.154),OCEAN,17)
		_box(Vector3(4.45*s,.332,5.61),Vector3(7.16,.054,.164),BIRCH,WOOD)
		_box(Vector3(.87*s,.198,5.61),Vector3(.14,.396,.27),GILT,STEELWORK)
	_box(Vector3(0,.016,5.64),Vector3(1.65,.043,.206),BRASS,STEELWORK)
	for i in 4:_box(Vector3(0,.038,5.561+i*.047),Vector3(1.64,.008,.012),INLAY,WOOD)
	for rect:Rect2 in Layout.WALLS:
		var center:=rect.get_center()
		var base:=Vector3(center.x,0,center.y)
		var along:=Vector3.RIGHT if rect.size.x>rect.size.y else Vector3.BACK
		var w:=maxf(rect.size.x,rect.size.y)
		var size:=Vector3(rect.size.x,0,rect.size.y)
		var cross:=along.cross(Vector3.UP).abs()
		var hue:=PINE if center.x<-2.5 else PLUM if center.x>2. else VIOLET
		_box(base+Vector3.UP*.52,size+Vector3.UP*1.04,hue,17)
		_box(base+Vector3.UP*.123,size+cross*.066+Vector3.UP*.196,TOAST,WOOD)
		var count:=maxi(1,roundi(w/.645))
		for j in count:
			var at:=base+along*((j+.5)/count-.5)*w
			_box(at+Vector3.UP*.574,along*(w/count-.085)+cross*.243+Vector3.UP*.633,hue.lightened(.09),WOOD)
			_box(at+Vector3.UP*.574,along*(w/count-.155)+cross*.259+Vector3.UP*.545,hue,WOOD)
		_box(base+Vector3.UP*.963,size+cross*.091+Vector3.UP*.039,BRASS,STEELWORK)
		_box(base+Vector3.UP*1.029,size+cross*.12+Vector3.UP*.104,BIRCH,WOOD)
		for side in [-1.,1.]:
			var end:Vector3=base+along*(.5*w-.085)*side
			_box(end+Vector3.UP*.538,Vector3(.29,1.077,.29),TOAST,WOOD)
			pad_mesh(end+Vector3.UP*1.096,Vector3(.315,.083,.315),BRASS,STEELWORK,.021)
	for x in [-6.43,3.86,6.68]:
		var p:=Vector3(x,1.983,-5.465)
		_box(p,Vector3(1.56,1.332,.104),BIRCH,WOOD)
		_box(p+Vector3.BACK*.06,Vector3(1.39,1.151,.037),OCEAN,25)
		for j in 10:
			pad_mesh(p+Vector3(.0,.536-j*.12,.122),Vector3(1.43,.023,.133),PALE,WOOD,.007,Basis(Vector3.RIGHT,-.51))
		for s in [-1.,1.]:
			_box(p+Vector3(.54*s,.0,.16),Vector3(.018,1.22,.021),INLAY,FOAM)
		_box(p+Vector3(0,-.646,.075),Vector3(1.71,.09,.309),BIRCH,WOOD)
	mural(Vector3(-1.36,2.08,-5.423),Vector3.BACK,1.57,2)
	mural(Vector3(5.229,2.016,-5.412),Vector3.BACK,.912,1)

func _cupboard(p:Vector3,size:Vector2,side:bool,drawers:int,dye:Color)->void:
	var long:=Vector3.BACK if side else Vector3.RIGHT
	var axis:=Vector3.RIGHT if side else Vector3.BACK
	var dim:=long*size.x+axis*size.y
	_box(p+Vector3.UP*.088,dim*.92+Vector3.UP*.146,BLACK_BROWN,WOOD)
	_box(p+Vector3.UP*.507,dim+Vector3.UP*.759,dye,WOOD)
	var step:=size.x/drawers
	for j in drawers:
		var at:=p+long*(j-(drawers-1)*.5)*step+axis*(size.y*.5)
		for k in 2:
			var q:=at+Vector3.UP*(.38+.366*k)
			var h:=.464 if k==0 else .211
			pad_mesh(q,long*(step-.018)+axis*.056+Vector3.UP*h,dye,WOOD,.015)
			_box(q+axis*.033,long*(step-.126)+axis*.021+Vector3.UP*(h-.085),dye.darkened(.096),WOOD)
			_bar(q+axis*.087-long*.12,q+axis*.087+long*.12,.017,BRASS)
			for s in [-1.,1.]:_bar(q+axis*.035+long*.088*s,q+axis*.083+long*.088*s,.014,BRASS)
	_box(p+Vector3.UP*.904,dim+Vector3.UP*.068+axis*.087,TERRAZZO,15)
	_box(p+Vector3.UP*.866,dim+Vector3.UP*.021+axis*.083,COPPER,STEELWORK)

func _pantry()->void:
	_cupboard(Vector3(-5.56,0,-5.061),Vector2(4.66,.912),false,6,SAGE)
	_cupboard(Vector3(-7.45,0,-2.66),Vector2(3.764,.814),true,5,SAGE)
	_cupboard(Vector3(-5.04,0,-.055),Vector2(2.04,1.13),false,3,TURQUOISE)
	var board:=Vector3(-5.269,.94,-.09)
	pad_mesh(board+Vector3.UP*.019,Vector3(1.126,.046,.657),BIRCH,WOOD,.021,Basis(Vector3.UP,.199))
	mug(board+Vector3(.849,0,.191),ROSE,1.)
	var plate:=Vector3(-4.93,.957,-5.08)
	pad_mesh(plate,Vector3(1.112,.047,.831),ONYX,MAT,.021)
	for x in 2:
		for z in 2:
			var burner:=plate+Vector3(x*.545-.28,.027,z*.404-.196)
			cap(burner,.16,.019,GRAY,STEELWORK,24)
			cap(burner+Vector3.UP*.023,.115,.011,ONYX,STEELWORK,24)
	var kettle:=plate+Vector3(-.28,.058,-.19)
	lathe(kettle,[0,.106,.041,.147,.208,.165,.261,.103,.266,.001],ROSE,STEELWORK,20)
	sweep([kettle+Vector3(-.108,.206,0),kettle+Vector3(-.183,.446,0),kettle+Vector3(.166,.446,0),kettle+Vector3(.109,.205,0)],[.021,.022,.022,.021],ONYX)
	_bar(kettle+Vector3(.094,.113,0),kettle+Vector3(.284,.246,0),.042,BRASS)
	for i in 5:
		var p:=Vector3(-7.46,.94,-2.207+i*.287)
		cap(p,.094,.268,[ROSE,SAGE,CLOTH,SUNSET,PALE][i],PADDING,24)
		cap(p+Vector3.UP*.257,.107,.029,BRASS)
		cap(p+Vector3.UP*.041,.097,.122,WHITE_WOOD,PAPER)
	for i in 2:
		var p:=Vector3(-7.388+i*.968,.0,4.84)
		pad_mesh(p+Vector3.UP*.578,Vector3(.951,1.139,1.157),CERAMIC,MAT,.061)
		_box(p+Vector3(.0,1.133,.421),Vector3(.941,.13,.201),TURQUOISE,MAT)
		for j in 5:cap(p+Vector3(-.35+j*.095,1.21,.44),.03,.012,ICE if j==1 else CHROME,LAMP if j==1 else STEELWORK,10)
		cap(p+Vector3(.327,1.196,.417),.071,.037,STEEL)
		cap(p+Vector3.UP*1.146,.358,.042,CHROME)
		cap(p+Vector3.UP*1.189,.317,.014,GLASS)
		cap(p+Vector3.UP*1.204,.253,.011,OCEAN)
	for i in 3:
		var at:=Vector3(-3.826+.434*i,0,5.084)
		furnishing("palm",at,ROSE if i==1 else PALE,CHALK,Basis(Vector3.UP,i*1.3).scaled_local(Vector3.ONE*(.593+.095*i)))

func _study()->void:
	var p:=Vector3(6.02,0,-4.155)
	for s in [-1.,1.]:
		var end:=p+Vector3(s*.984,0,0)
		_box(end+Vector3.UP*.459,Vector3(.42,.84,.759),TOAST,WOOD)
		for j in 3:
			var q:=end+Vector3(0,.224+j*.244,.401)
			pad_mesh(q,Vector3(.404,.211,.059),BIRCH,WOOD,.015)
			_box(q+Vector3.BACK*.067,Vector3(.145,.025,.073),BRASS,STEELWORK)
	pad_mesh(p+Vector3.UP*.86,Vector3(2.552,.106,1.042),TOAST,WOOD,.036)
	pad_mesh(p+Vector3.UP*.919,Vector3(1.256,.021,.711),PINE,VINYL,.009)
	_lamp(p+Vector3(-.935,.921,-.233))
	mug(p+Vector3(.846,.918,.291),PALE,-1.)
	for i in 6:
		var paper:=p+Vector3(.583+.082*sin(2.*i),.927+.005*i,-.088+.016*i)
		pad_mesh(paper,Vector3(.217,.004,.326),PALE,PAPER,.001,Basis(Vector3.UP,.156*i))
	_box(Vector3(3.611,.839,-5.168),Vector3(1.068,1.669,.586),INLAY,WOOD)
	for j in 4:
		var shelf:=Vector3(3.616,.133+.398*j,-5.062)
		_box(shelf,Vector3(1.101,.049,.623),TOAST,WOOD)
		for i in 8:
			var q:=shelf+Vector3((i-3.5)*.127,0,.109)
			var height:=.265+.061*sin(i*1.49+j*2.1)
			_box(q+Vector3.UP*(height*.5+.03),Vector3(.12,height,.294),[ROSE,SAGE,CHALK,PLUM,OCEAN,SUNSET][posmod(i+j*7,6)],PAPER)
			_box(q+Vector3(0,.084,.149),Vector3(.122,.021,.01),BRASS)
	_cupboard(Vector3(7.562,0,-1.548),Vector2(2.47,.626),true,4,TOAST)
	for i in 3:
		var q:=Vector3(7.53,.943,-2.451+i*.811)
		lathe(q,[.0,.144,.042,.124,.231,.201,.401,.116,.458,.089,.541,.084],SUNSET if i==1 else PINE,MAT,20)
		cap(q+Vector3.UP*.536,.098,.024,BRASS,STEELWORK,20)
	p=Vector3(5.,.0,1.21)
	for s in [-1.,1.]:
		for k in [-1.,1.]:cap(p+Vector3(.868*s,.0,.439*k),.058,.256,TOAST,WOOD,12)
		pad_mesh(p+Vector3(.974*s,.456,.02),Vector3(.221,.516,1.068),PLUM,BOUCLE,.103)
	pad_mesh(p+Vector3.UP*.251,Vector3(2.09,.266,1.022),PLUM,BOUCLE,.089)
	for j in 3:
		var center:=p+Vector3((j-1)*.573,.433,-.126)
		pad_mesh(center,Vector3(.571,.189,.766),ROSE,BOUCLE,.081)
		pad_mesh(center+Vector3(.0,.276,.466),Vector3(.571,.652,.273),ROSE,BOUCLE,.11,Basis(Vector3.RIGHT,.19))
	for s in [-1.,1.]:
		cushion(p+Vector3(s*.626,.727,-.039),Vector3(.504,.469,.19),BROCADE if s>0 else TURQUOISE,OCHRE_LEAF if s>0. else HERRINGBONE,Basis(Vector3.BACK,s*.26)*Basis(Vector3.RIGHT,.317))
	p=Vector3(7.494,0,2.915)
	pad_mesh(p+Vector3.UP*.326,Vector3(.766,.562,1.891),BIRCH,WOOD,.054)
	_box(p+Vector3(.02,.719,0),Vector3(.158,.376,.256),CHARCOAL,STEELWORK)
	pad_mesh(p+Vector3(.0,1.22,0),Vector3(.114,.942,1.668),ONYX,MAT,.047)
	_box(p+Vector3(-.066,1.223,0),Vector3(.021,.889,1.618),OCEAN,LAMP)
	for j in 6:_box(p+Vector3(-.082,1.224,(j-2.5)*.264),Vector3(.017,.751,.263),[CHALK,BRASS,SAGE,TURQUOISE,ROSE,VIOLET][j],LAMP)
	_box(p+Vector3(-.098,1.221,.0),Vector3(.01,.181,1.22),ONYX)
	for i in 2:
		furnishing("palm",Vector3(6.641+.765*i,.0,5.116),TURQUOISE,BIRCH,Basis(Vector3.UP,i*1.364).scaled_local(Vector3.ONE*(.926+i*.195)))

func _bedside()->void:
	var p:=Vector3(-1.56,0,-4.447)
	_box(p+Vector3.UP*.256,Vector3(1.792,.441,2.083),INLAY,WOOD)
	pad_mesh(p+Vector3(0,.758,-.991),Vector3(1.813,1.443,.183),PLUM,BOUCLE,.071)
	for j in 11:pad_mesh(p+Vector3((j-5)*.149,.951,-.894),Vector3(.16,.816,.141),ROSE,BOUCLE,.064)
	pad_mesh(p+Vector3.UP*.536,Vector3(1.784,.254,1.99),WHITE_WOOD,BOUCLE,.092)
	furnishing("quilt",p+Vector3(0,.694,.331),TURQUOISE,BROCADE,Basis.from_scale(Vector3(1.242,1.,.843)),TWEED)
	for s in [-1.,1.]:
		furnishing("pillow",p+Vector3(s*.41,.715,-.589),CLOTH,ROSE,Basis(Vector3.RIGHT,.32).scaled_local(Vector3(1.17,1.,1.02)),BOUCLE)
		cushion(p+Vector3(s*.522,.881,-.349),Vector3(.462,.433,.211),OCHRE if s>0. else ROSE,STELLA,Basis(Vector3.BACK,s*.131)*Basis(Vector3.RIGHT,-.236))
	for x in [.43,1.85]:
		_box(Vector3(x,1.761,-5.455),Vector3(.146,.532,.111),BRASS,STEELWORK)
		oval(Vector3(x,1.945,-5.356),Vector3(.128,.154,.129),WARM,0.,0.,LAMP,14)
	_box(Vector3(1.14,.032,-5.324),Vector3(.69,.064,.409),BIRCH,WOOD)

func _hall()->void:
	var p:=Vector3(-2.131,.0,4.598)
	_box(p+Vector3.UP*.369,Vector3(.65,.647,1.719),PINE,WOOD)
	pad_mesh(p+Vector3.UP*.756,Vector3(.706,.152,1.775),PALE,DELFT,.062)
	_lamp(p+Vector3(0,.836,.528))
	for i in 4:
		pad_mesh(p+Vector3(0,.866+i*.059,-.473),Vector3(.37,.054,.529),[TOAST,PLUM,CHALK,SUNSET][i],PAPER,.016,Basis(Vector3.UP,.149*i))
	for i in 3:
		furnishing("palm",Vector3(1.993,.0,.474+i*.574),SAGE,CHROME,Basis(Vector3.UP,i*1.23).scaled_local(Vector3.ONE*(.723+.151*i)))
	# A trail of orphaned socks from the washer.
	for i in 3:
		var sock:=Vector3(-5.535+.626*i,.044,4.273-.43*i)
		var tilt:=Basis(Vector3.UP,.741*i)
		var dye:Color=[CORNFLOWER,ROSE,OCHRE][i]
		pad_mesh(sock,Vector3(.103,.035,.256),dye,HERRINGBONE,.016,tilt)
		pad_mesh(sock+tilt*Vector3(-.042,0,.114),Vector3(.182,.036,.094),dye,HERRINGBONE,.016,tilt)
		pad_mesh(sock+tilt*Vector3(0,.006,-.102),Vector3(.115,.044,.035),CLOTH,FOAM,.015,tilt)

func loot(index:int)->void:
	match index:
		0:
			lathe(Vector3.ZERO,[0,.001,.002,.139,.028,.157,.293,.149,.328,.112,.392,.115],TURQUOISE,PADDING,36)
			cap(Vector3.UP*.098,.156,.162,PALE,PAPER)
			for j in 3:cap(Vector3.UP*(.341+.018*j),.129,.014,BRASS)
			cap(Vector3.UP*.395,.086,.004,INK,MAT)
			for i in 11:
				var a:=i*2.401
				cap(Vector3(cos(a)*.065,.402+i*.004,sin(a)*.058),.044,.012,BRASS if i%2 else CHROME)
			for i in 3:
				pad_mesh(Vector3((i-1)*.062,.47,.029),Vector3(.087,.198,.014),SAGE,PAPER,.006,Basis(Vector3.BACK,(1-i)*.4))
		1:
			for i in 5:
				var tilt:=Basis(Vector3.UP,sin(i*3.641)*.384)
				var p:=Vector3((i%2-.5)*.271,.044+floori(i/2.)*.081,.014*cos(i))
				pad_mesh(p,Vector3(.264,.079,.158),PALE,PAPER,.013,tilt)
				for s in [-1.,1.]:pad_mesh(p+Vector3.UP*s*.041,Vector3(.268,.008,.161),SAGE,PAPER,.003,tilt)
				pad_mesh(p,Vector3(.084,.097,.174),BROCADE,PAPER,.009,tilt)
			for i in 4:cap(Vector3(.288+.066*cos(i),.0,.176+.046*sin(i)),.041,.036+i*.027,BRASS)
		2:
			pad_mesh(Vector3(0,.05,0),Vector3(.631,.099,.368),BRASS,STEELWORK,.027)
			pad_mesh(Vector3(0,.837,0),Vector3(.496,1.566,.303),INLAY,WOOD,.034)
			pad_mesh(Vector3(0,1.498,.0),Vector3(.678,.743,.353),BRASS,STEELWORK,.043)
			for s in [-1.,1.]:
				var a:=Vector3(s*.433,1.845,.0)
				pad_mesh((a+Vector3.UP*2.213)*.5,Vector3(.621,.118,.476),TOAST,WOOD,.038,Basis(Vector3.BACK,-s*.675))
				_bar(Vector3(.252*s,.103,.133),Vector3(.252*s,1.229,.133),.031,BRASS)
			var dial_at:=Vector3(0,1.511,.183)
			cap(dial_at,.298,.037,BLACK_BROWN,WOOD,40,PI*.5)
			cap(dial_at+Vector3.BACK*.042,.267,.018,PALE,PAPER,40,PI*.5)
			for i in 12:
				var a:=i*TAU/12.
				var q:=dial_at+Vector3(sin(a)*.218,cos(a)*.218,.067)
				pad_mesh(q,Vector3(.017,.062,.012),BLACK_BROWN,WOOD,.004,Basis(Vector3.BACK,-a))
			var origin:=dial_at+Vector3.BACK*.087
			_bar(origin,origin+Vector3(.142,.131,0),.013,BLACK_BROWN)
			_bar(origin,origin+Vector3(-.123,.039,0),.018,BLACK_BROWN)
			cap(origin,.031,.027,ROSE,STEELWORK,16,PI*.5)
			_box(Vector3(0,1.896,.183),Vector3(.192,.182,.08),BLACK_BROWN)
			cap(Vector3(.0,1.944,.208),.117,.032,BRASS,STEELWORK,28,PI*.5)
			cap(Vector3(.0,1.944,.233),.095,.012,ONYX,MAT,28,PI*.5)
			pad_mesh(Vector3(0,1.844,.207),Vector3(.294,.023,.147),TOAST,WOOD,.008)
			for s in [-1.,1.]:
				var pivot:=Vector3(s*.099,1.94,.241)
				var tilt:=Basis(Vector3.UP,-s*.342)
				pad_mesh(pivot+tilt*Vector3(.047*s,0,0),Vector3(.094,.144,.023),ROSE,WOOD,.006,tilt)
				for i in 4:
					_bar(pivot+tilt*Vector3(.006*s,-.044+i*.03,.013),pivot+tilt*Vector3(.085*s,-.044+i*.03,.013),.006,BRASS)
				cap(pivot-Vector3.UP*.078,.012,.155,BRASS)
				cap(Vector3(.299*s,1.192,.179),.022,.024,TOAST,WOOD,20,PI*.5)

func pendulum()->void:
	_bar(Vector3.ZERO,Vector3.DOWN*.672,.016,BRASS)
	cap(Vector3.DOWN*.664,.126,.058,BRASS,STEELWORK,24,PI*.5)
	cap(Vector3(0,-.664,.06),.081,.016,TOAST,WOOD,24,PI*.5)

# The garden is outside the playable floor. Keep the porch low in the
# overhead view and leave a clear axis down the path for the getaway.
func garden()->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=3195
	_box(Vector3(0,-.783,0),Vector3(57,.62,56),Color("21443b"),19)
	_box(Vector3(0,-.436,12.024),Vector3(48,.17,3.166),Color("755e59"),22)
	_box(Vector3(0,-.496,17.),Vector3(50,.179,6.911),GRAY,22)
	for i in 22:
		var x:=(i-10.5)*1.63
		_box(Vector3(x,-.356,11.878),Vector3(1.61,.091,2.85),Color("93877d"),22)
		_box(Vector3(x,-.343,13.418),Vector3(1.615,.16,.192),PALE,22)
		if i%2==0:_box(Vector3(x,-.393,15.437),Vector3(1.36,.021,.149),PALE,MAT)
	for i in 15:
		var x:=(i-7)*.163
		_box(Vector3(x,-.031,7.478),Vector3(.156,.079,3.554),BIRCH.lerp(TOAST,rng.randf()),WOOD)
		for z in [5.858,7.57,9.067]:bolt(Vector3(x,.011,z),.011)
	for i in 3:
		_box(Vector3(0,-.17-.097*i,9.411+i*.343),Vector3(2.59,.142,.34),BIRCH,WOOD)
		_box(Vector3(0,-.095-.097*i,9.539+i*.343),Vector3(2.59,.023,.059),GILT,STEELWORK)
	for s:float in [-1.,1.]:
		_box(Vector3(1.213*s,-.196,7.516),Vector3(.102,.403,3.554),INLAY,WOOD)
		# Low brick beds and alternating flowers.
		for i in 11:
			var x:=(i*.622+1.657)*s
			var tint:=TOAST.lerp(ROSE,rng.randf()*.307)
			for z in [6.117,7.942]:
				for k in 2:_box(Vector3(x,-.393+k*.173,z),Vector3(.611,.164,.241),tint,22)
			_box(Vector3(x,-.286,7.027),Vector3(.621,.24,1.676),INLAY,MAT)
			for j in 3:
				var p:=Vector3(x+rng.randf_range(-.09,.09),-.135,6.566+.46*j)
				var dye:=PINE.lerp(MOSS,rng.randf())
				oval(p,Vector3(.382,.498,.386)*rng.randf_range(.71,1.15),dye,0.,.12,20,9)
				for n in 9:
					var angle:=n*2.4+i*.37+j
					var dir:=Vector3(sin(angle),0,cos(angle))
					blade(p+Vector3.UP*.143,dir,.28+.087*sin(angle*8.),.77-.029*n,.579-.064*n,.092,dye)
				for k in 4:
					var a:=rng.randf()*TAU
					var bud:=p+Vector3(.25*sin(a),rng.randf_range(.243,.46),.25*cos(a))
					var flower:Color=[ROSE,BROCADE,OCHRE,PALE][posmod(k+i+j,4)]
					_bar(p,bud,.007,dye,MAT)
					for petal in 4:
						var axis:=Vector3(cos(petal*PI*.5+a),.274,sin(petal*PI*.5+a))
						oval(bud+axis*.046,Vector3(.053,.043,.042),flower,0.,.0,MAT,6)
					oval(bud+Vector3.UP*.035,Vector3(.032,.034,.029),OCHRE,0.,0.,MAT,6)
		# Fence rails and a run of individually cut white pickets.
		for i in 42:
			var x:=(1.43+i*.209)*s
			var top:=.575+.058*cos(i*.792)
			_box(Vector3(x,.0,10.312),Vector3(.146,.926,.076),WHITE_WOOD,WOOD)
			_box(Vector3(x,.49,10.312),Vector3(.148,.096,.074),WHITE_WOOD,WOOD)
			for side in [-1.,1.]:_bar(Vector3(x+.061*side,.517,10.312),Vector3(x,top,10.312),.029,WHITE_WOOD,WOOD)
		for h in [-.172,.271]:_box(Vector3(5.693*s,h,10.222),Vector3(8.734,.114,.069),TOAST,WOOD)
		for i in 7:
			var p:=Vector3((1.395+i*1.508)*s,.093,10.312)
			_box(p,Vector3(.199,1.043,.214),BIRCH,WOOD)
			_box(p+Vector3.UP*.551,Vector3(.248,.08,.248),PALE,WOOD)
			cap(p+Vector3.UP*.591,.073,.061,BRASS,STEELWORK,12)
		for j in 15:
			var z:=(-7.21+j*1.036)
			var p:=Vector3((8.798+rng.randf()*.49)*s,-.224,z)
			var green:=PINE.lerp(MOSS,rng.randf())
			oval(p,Vector3(.982,1.133,.953)*rng.randf_range(.71,.989),green,.0,.17,20,10)
			for k in 4:
				var a:=rng.randf()*TAU
				oval(p+Vector3(.397*cos(a),.516,.382*sin(a)),Vector3(.487,.454,.51),green.lightened(k*.033),.0,.0,20,9)
		for z in [6.127,8.418]:
			var p:=Vector3(s*1.237,.0,z)
			_box(p+Vector3.UP*.271,Vector3(.16,.716,.164),BIRCH,WOOD)
			pad_mesh(p+Vector3.UP*.65,Vector3(.244,.066,.242),BRASS,STEELWORK,.021)
			oval(p+Vector3.UP*.786,Vector3(.131,.133,.131),WARM,0.,0.,LAMP,16)
			cap(p+Vector3.UP*.894,.087,.026,BRASS)
		furnishing("palm",Vector3(2.087*s,-.401,8.691),ROSE,GILT,Basis(Vector3.UP,s*.981).scaled_local(Vector3.ONE*1.218))

	# Curbside mailbox, hinged door, raised red flag and an unpaid bill.
	var post:=Vector3(-1.936,-.435,9.478)
	_box(post+Vector3.UP*.522,Vector3(.126,1.067,.121),BIRCH,WOOD)
	_bar(post+Vector3.UP*.404,post+Vector3(0,.997,.373),.042,TOAST,WOOD)
	_box(post+Vector3(0,1.049,.096),Vector3(.326,.088,.621),BIRCH,WOOD)
	pad_mesh(post+Vector3(0,1.317,.094),Vector3(.409,.48,.598),TURQUOISE,STEELWORK,.142)
	pad_mesh(post+Vector3(0,1.303,.379),Vector3(.388,.411,.079),OCEAN,STEELWORK,.036)
	_box(post+Vector3(0,1.371,.446),Vector3(.27,.037,.021),ONYX)
	_box(post+Vector3(.01,1.369,.498),Vector3(.207,.013,.117),PALE,PAPER)
	_box(post+Vector3(.207,1.55,.18),Vector3(.027,.433,.039),ROSE,STEELWORK)
	_box(post+Vector3(.207,1.733,.227),Vector3(.031,.098,.119),VERMILION,STEELWORK)

func satchel()->void:
	var p:=Vector3(.0,.139,.208)
	pad_mesh(p,Vector3(.354,.369,.121),INLAY,VINYL,.039)
	pad_mesh(p+Vector3(.0,-.127,.074),Vector3(.351,.123,.109),TOAST,VINYL,.032)
	for s in [-1.,1.]:
		var anchor:=p+Vector3(.118*s,-.14,.133)
		_box(anchor,Vector3(.043,.061,.018),GILT,STEELWORK)
		var upper:=Vector3(.119*s,.481,.072)
		sweep([p+Vector3(.122*s,.07,.03),upper+Vector3(0,.017,.067),upper+Vector3(0,.082,-.054),upper+Vector3(.024*s,.026,-.143)],[.024,.022,.021,.018],INLAY,.0,VINYL,9)

func front()->void:
	# After the player clears the door the camera moves down to the porch.
	# Replace the plan cut with the actual wall while it is below the lens.
	var dye:=Color("4a7971")
	_box(Vector3(.0,2.232,5.652),Vector3(16.232,4.427,.184),PINE,17)
	for j in 24:
		_box(Vector3(0,.049+j*.189,5.792),Vector3(16.212,.199,.069),dye.lightened(.047*sin(j*7.21)),WOOD)
		_box(Vector3(0,.095+j*.189,5.828),Vector3(16.212,.052,.021),dye.darkened(.041),WOOD)
	_box(Vector3(0,.31,5.913),Vector3(16.198,.621,.188),TOAST,22)
	_box(Vector3(0,.631,5.927),Vector3(16.262,.083,.238),PALE,WOOD)
	_box(Vector3(0,3.25,6.125),Vector3(16.446,.159,1.123),BIRCH,WOOD)
	_box(Vector3(0,3.18,6.687),Vector3(16.612,.281,.103),PALE,WOOD)
	var door:=Vector3(.0,1.283,5.961)
	_box(door,Vector3(1.849,2.572,.196),PINE,WOOD)
	_box(door+Vector3.BACK*.128,Vector3(1.546,2.544,.207),ONYX,WOOD)
	_box(door+Vector3.BACK*.219,Vector3(1.422,2.431,.092),Color("812c26"),WOOD)
	_box(door+Vector3(.0,1.317,.083),Vector3(2.13,.211,.314),WHITE_WOOD,WOOD)
	_box(door+Vector3(.0,1.458,.086),Vector3(2.273,.096,.417),TOAST,WOOD)
	_box(door+Vector3(.0,.724,.277),Vector3(1.223,.701,.058),PINE,WOOD)
	for s in [-1.,1.]:
		_box(door+Vector3(s*.899,-.018,.159),Vector3(.181,2.67,.191),WHITE_WOOD,WOOD)
		_box(door+Vector3(s*.771,-.018,.217),Vector3(.089,2.63,.11),BIRCH,WOOD)
		for y in [.298,-.248,-.819]:
			var bottom:=door+Vector3(.335*s,y-.088,.276)
			_box(bottom,Vector3(.541,.402,.072),TOAST,WOOD)
			_box(bottom+Vector3.BACK*.047,Vector3(.452,.35,.046),Color("89372e"),WOOD)
		for j in 3:
			_box(door+Vector3(.187*j*s+.098*s,.73,.309),Vector3(.164,.548,.047),WARM if j%2 else BROCADE,LAMP)
		for block in 2:
			var frame_at:=Vector3((2.791+3.364*block)*s,1.787,5.973)
			_box(frame_at,Vector3(2.017,1.831,.264),INLAY,WOOD)
			for i in 4:
				for j in 3:
					var cell:=frame_at+Vector3((i-1.5)*.461,(j-1)*.536,.154)
					_box(cell,Vector3(.43,.493,.062),Color("ffbe7c").darkened(.111*j),LAMP)
			# Horizontal wood blinds, valance, sill, side shutters.
			for j in 17:
				var slat:=frame_at+Vector3(.0,.753-.095*j,.201)
				_box(slat,Vector3(1.857,.053,.071),BIRCH,WOOD)
			for j in [-1.,1.]:
				_box(frame_at+Vector3(j*.981,.0,.172),Vector3(.127,1.817,.16),WHITE_WOOD,WOOD)
				_box(frame_at+Vector3(.0,j*.861,.172),Vector3(2.166,.121,.207),WHITE_WOOD,WOOD)
				_box(frame_at+Vector3(j*1.223,.0,.148),Vector3(.327,1.711,.121),PINE,WOOD)
				for n in 14:_box(frame_at+Vector3(j*1.223,.72-.109*n,.216),Vector3(.26,.076,.063),TURQUOISE,WOOD)
			_box(frame_at+Vector3(.0,-.882,.266),Vector3(2.34,.118,.471),PALE,WOOD)
		var lamp:=Vector3(1.297*s,1.979,6.122)
		_box(lamp+Vector3.FORWARD*.191,Vector3(.129,.466,.155),GILT,STEELWORK)
		_bar(lamp+Vector3.FORWARD*.212,lamp,.031,TOAST)
		lathe(lamp,[.126,.06,.136,.174,.168,.173,.313,.033,.35,.024],BRASS,STEELWORK,8)
		lathe(lamp,[-.199,.071,-.177,.101,.134,.137],WARM,LAMP,8)
		for i in 6:
			var dir:=Vector3(cos(i*PI/3.),.0,sin(i*PI/3.))
			_bar(lamp+dir*.108+Vector3.DOWN*.199,lamp+dir*.151+Vector3.UP*.138,.012,INLAY)
		cap(lamp-Vector3.UP*.222,.126,.036,BRASS,STEELWORK,8)
	var lock:=Vector3(.618,1.156,6.236)
	pad_mesh(lock,Vector3(.13,.299,.052),BRASS,STEELWORK,.021)
	cap(lock+Vector3.UP*.071,.037,.047,INLAY,STEELWORK,16,PI*.5)
	cap(lock-Vector3.UP*.051,.022,.139,BRASS,STEELWORK,16,PI*.5)
	oval(lock+Vector3(0,-.052,.129),Vector3.ONE*.059,GILT,0.,0.,STEELWORK,14)
	pad_mesh(Vector3(-.019,1.513,6.326),Vector3(.973,.229,.063),ONYX,WOOD,.023)
	for s in [-1.,1.]:cap(Vector3(s*.434,1.513,6.356),.019,.013,BRASS,STEELWORK,12,PI*.5)
