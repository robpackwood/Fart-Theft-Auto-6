extends "res://scripts/floor_fittings.gd"

# Counter displays are modelled in place so there is no scene graph
# per product. A hard limit of one surface keeps all the merchandise
# on a floor together when the room is recycled.
const MOSS:=Color("69924b")
const CYAN:=Color("44abb5")
const DOUGH:=Color("edb761")
const RASPBERRY:=Color("be415d")
const LIME:=Color("a1c948")
const PORCELAIN:=Color("eee8dc")
const COBALT:=Color("23539d")
const WINE:=Color("72283a")

func _display(p:Vector3,id:int)->void:
	var ink:Color=[tone,accent,RED,MOSS,CYAN,GILT,RASPBERRY,COBALT][rng.randi_range(0,7)]
	match id:
		0:
			pad_mesh(p+Vector3.UP*.019,Vector3(.667,.038,.388),DOUGH,WOOD,.016)
			for i in 3:
				var q:=p+Vector3(.12,.039+.056*i,.0)
				cap(q,.131,.056,Color("ffbf35").lightened(.159*i),MAT,24)
				cap(q+Vector3.UP*.026,.132,.018,WINE,MAT,24)
			for i in 4:_box(p+Vector3(-.126-i*.031,.066,.0),Vector3(.024,.056,.158),DOUGH,MAT)
		1,23,32,117,153:
			_basket(p,id)
		2,7,18,101,102,121,157:
			_plate(p,id)
		3,8,10,134:
			pad_mesh(p+Vector3.UP*.023,Vector3(.697,.042,.398),PORCELAIN,MARBLE,.017)
			for n in 6:
				var q:=p+Vector3((n%3-1)*.211,.042,.091*(1 if n<3 else -1))
				if id==3:
					oval(q+Vector3.UP*.066,Vector3(.08,.076,.08),[WINE,WALNUT,DOUGH][n%3],0.,.0,MAT,12)
					cap(q+Vector3.UP*.132,.023,.021,LINEN,MAT,12)
				elif id==134:
					_ring(q+Vector3.UP*.055,.072,.031,DOUGH)
					_ring(q+Vector3.UP*.069,.072,.028,[WINE,LINEN,RASPBERRY][n%3])
				else:
					for j in range(-2,3):
						var radius:=.056-.009*absf(j)
						oval(q+Vector3(.034*j,.05,.011*j*j),Vector3(.036,radius,radius),DOUGH.darkened(.064*absf(j)),0.,j*.133,MAT,10)
		4,5,19,30,135,143:
			for i in 4:
				var pos:=p+Vector3(.0,.037+.071*i,.0)
				pad_mesh(pos,Vector3(.44,.072,.306),[tone,ink,MILK,accent][i],WEAVE,.028,Basis(Vector3.UP,(i-2)*.041),.004)
			for j in 2:
				var at:=p+Vector3(-.116+j*.234,.295,0)
				cap(at,.052,.13,OAK,WOOD,14)
				cap(at+Vector3.UP*.015,.064,.098,tone if j else accent,WEAVE,18)
		6,48,80,81,82,83,108,119,126,141,148:
			_stacks(p,id)
		9,22,33,42,120,123,142:
			var count:=3 if id in [9,123,142] else 1
			for j in count:
				var pos:=p+Vector3(-.106,.051+.098*j,.0)
				pad_mesh(pos,Vector3(.388,.099,.272),MILK if j%2 else surface_color,WEAVE,.038,Basis(Vector3.UP,j*.064),.011)
			var bell:=p+Vector3.RIGHT*.242
			cap(bell,.106,.035,WALNUT,WOOD,18)
			lathe(bell,[.032,.097,.067,.091,.089,.069,.112,.022],GILT,BRUSH,20)
			cap(bell+Vector3.UP*.106,.013,.037,STEEL,BRUSH,12)
			cap(bell+Vector3.UP*.142,.033,.009,GILT,BRUSH,16)
		11,20,31,49,138,150:
			for side in [-1.,1.]:
				var wheel:=p+Vector3(side*.167,.15,.0)
				_ring(wheel,.119,.037,DARK,PI*.5)
				for i in 12:
					var angle:=TAU*i/12.
					_bar(wheel,wheel+Vector3(.116*cos(angle),.116*sin(angle),.0),.006,STEEL)
				cap(wheel-Vector3.BACK*.054,.037,.108,ink,BRUSH,18,PI*.5)
			if id==31:
				for j in [-1.,1.]:
					_bar(p+Vector3(.167*j,.15,.0),p+Vector3(.094*j,.348,.0),.012,RED)
					_bar(p+Vector3(.094*j,.348,.0),p+Vector3(0,.15,.0),.012,RED)
				_bar(p+Vector3(-.092,.348,.0),p+Vector3(.111,.348,.0),.013,RED)
				_box(p+Vector3(-.108,.36,.0),Vector3(.114,.026,.039),DARK)
		12,133,163:
			for i in 14:
				var length:=.376-.014*i
				var xy:=p+Vector3((i-6.5)*.038,.0,-.06)
				cap(xy,.016,length,STEEL if id==133 else GILT,BRUSH,10)
				cap(xy+Vector3.UP*length,.012,.002,DARK,MAT,10)
				_box(xy+Vector3(0,.059,.126),Vector3(.036,.041,.176),MILK,MAT)
				if i%7 in [0,1,3,4,5]:_box(xy+Vector3(.019,.094,.092),Vector3(.021,.032,.103),DARK)
		13,45,129:
			if id==129:_bear(p,ink)
			else:
				for j in [-1.,1.]:
					var q:=p+Vector3(j*.154,.0,0)
					pad_mesh(q+Vector3.UP*.048,Vector3(.278,.081,.231),NAVY,MAT,.024)
					_bar(q+Vector3.UP*.081,q+Vector3(.034,.201,.0),.017,STEEL)
					oval(q+Vector3(.034,.203,.0),Vector3.ONE*.047,RED if j<0 else CYAN,.0,.0,BRUSH,12)
					cap(q+Vector3(.094,.089,.073),.03,.022,AMBER,MAT,16)
		14,21,26,122,127,160:
			var base:=p+Vector3.UP*.038
			cap(p,.214,.037,CHARCOAL,BRUSH,24)
			lathe(base,[.0,.104,.036,.122,.19,.181,.2,.18,.192,.17,.039,.114],ink,BRUSH,26)
			cap(base+Vector3.UP*.172,.159,.012,DOUGH if id!=21 else MOSS,MAT,24)
			if id==122:
				for n in 2:_bar(base+Vector3(n*.033,.099,.0),base+Vector3(.234+n*.055,.463,.0),.006,OAK,WOOD)
			elif id==160:
				for j in [-1.,1.]:
					_bar(base+Vector3.UP*.141,base+Vector3(.279*j,.34,.0),.008,STEEL)
					_box(base+Vector3(.143*j,.239,.0),Vector3.ONE*.067,DOUGH)
			else:
				for i in 5:oval(base+Vector3(.091*sin(i*2.),.184,.103*cos(i*2.)),Vector3(.036,.01,.013),JADE,.0,.0,MAT,8)
		15,17,128,149,154:
			for j in [-1.,1.]:
				var q:=p+Vector3(.101*j,.0,.0)
				if id in [149,154]:
					_ring(q+Vector3.UP*.082,.057,.028,tone if j>0 else accent,PI*.5)
					cap(q+Vector3(0,.082,-.189),.082,.369,tone if j>0 else accent,WEAVE,20,PI*.5)
					_ring(q+Vector3(0,.082,.182),.058,.023,MILK,PI*.5)
				else:
					pad_mesh(q+Vector3.UP*.023,Vector3(.162,.047,.387),MILK,MAT,.022)
					pad_mesh(q+Vector3.UP*.069,Vector3(.151,.074,.376),ink,WEAVE,.036)
					pad_mesh(q+Vector3(0,.13,-.089),Vector3(.146,.122,.176),ink,WEAVE,.053)
					oval(q+Vector3(0,.186,-.102),Vector3(.059,.01,.063),DARK,.0,.0,MAT,12)
					for k in 4:_bar(q+Vector3(-.061,.17-k*.017,k*.029-.024),q+Vector3(.061,.17-k*.017,k*.029-.024),.005,MILK)
		16,104,130,131,155:
			for i in 4:
				var q:=p+Vector3((i-1.5)*.153,0,.055*cos(i*3.))
				var h:=rng.randf_range(.106,.221)
				lathe(q,[.0,.061,.021,.067,h,.067,h+.036,.037,h+.071,.034],BOTTLES[i],BRUSH,18)
				cap(q+Vector3.UP*(h+.049),.043,.041,GILT if id==16 else ALLOY,BRUSH,16)
				cap(q+Vector3.UP*.034,.069,h*.569,LINEN,PAPER,18)
				_box(q+Vector3(0,.067,.071),Vector3(.063,.017,.005),ink)
		24,71,72,100,113,162:
			_electronics(p,id)
		25:
			for i in 4:
				var center:=p+Vector3(0,.011,.031-i*.033)
				_box(center+Vector3.UP*.203,Vector3(.412,.406,.031),Kit.COLORS[(5+i)%12])
			_record(p+Vector3(.091,.262,.053),4)
		27,40,106,116:
			for j in [-1.,1.]:
				var q:=p+Vector3(.126*j,.0,.0)
				if id==106:
					lathe(q,[.0,.018,.235,.098,.259,.099],DOUGH,CANE,20)
					for k in 3:oval(q+Vector3.UP*(.271+.107*k),Vector3.ONE*(.101-.009*k),[RASPBERRY,MILK,MOSS][k],.0,.0,MAT,14)
				else:
					lathe(q,[0.,.064,.204,.092,.237,.088],accent if j>0 else ink,MAT,20)
					cap(q+Vector3.UP*.233,.086,.014,WALNUT if id==27 else MILK,MAT,18)
					_bar(q+Vector3.UP*.23,q+Vector3(j*.061,.419,.0),.009,RED)
		28,29,46,70,107,140,156:
			_cases(p,id,ink)
		_:
			_special(p,id,ink)

func _ring(p:Vector3,r:float,t:float,c:Color,angle:=.0)->void:
	var section:=[]
	for i in 9:
		var a:float=TAU*i/8.
		section.append(t*sin(a))
		section.append(r+t*cos(a))
	lathe(p,section,c,MAT,24,angle)

func _basket(p:Vector3,id:int)->void:
	lathe(p,[0.,.15,.108,.194,.133,.194,.14,.184,.057,.176],DOUGH,CANE,28)
	for i in 10:
		var a:=i*2.4
		var q:=p+Vector3(.109*cos(a),.084+i*.021,.118*sin(a))
		if id in [1,23]:
			oval(q,Vector3(.063,.067,.065),[LIME,RED,AMBER][i%3],.0,.0,MAT,10)
			_bar(q+Vector3.UP*.053,q+Vector3(.01,.089,.0),.005,WALNUT)
		else:
			var top:=p+Vector3(.246*cos(a),.344+.106*sin(a*3.),.151*sin(a))
			_bar(p+Vector3.UP*.085,top,.009,JADE if id==32 else OAK)
			if id==117:
				cap(top,.014,.076,STEEL,BRUSH,10)
				oval(top+Vector3.UP*.087,Vector3(.017,.044,.017),Kit.COLORS[i],.0,.0,MAT,8)
			elif id==32:
				for k in 6:
					var t:=TAU*k/6.
					oval(top+Vector3(cos(t)*.036,sin(t)*.036,0),Vector3(.023,.044,.026),RED if i%2 else MILK,.0,t-PI*.5,MAT,8)
				cap(top,.029,.036,DOUGH,MAT,10,PI*.5)
			else:
				_bar(top-Vector3.RIGHT*.045,top+Vector3.RIGHT*.045,.014,GRAY)
				for k in [-1.,1.]:_bar(top+Vector3.RIGHT*.037*k,top+Vector3(.066*k,.117,0),.008,STEEL)

func _plate(p:Vector3,id:int)->void:
	lathe(p,[0.,.096,.019,.159,.039,.204,.041,.188,.012,.14,.01,.001],MILK,MAT,28)
	var q:=p+Vector3.UP*.021
	if id in [2,18]:
		cap(q+Vector3(0,.094,-.155),.081,.31,DOUGH,MAT,18,PI*.5)
		for i in 9:
			var a:=TAU*i/9.
			oval(q+Vector3(.047*sin(a),.094+.047*cos(a),.155),Vector3.ONE*.029,BOTTLES[i%5],.0,.0,MAT,8)
	elif id==7:
		for i in 7:
			pad_mesh(q+Vector3.UP*(.024+i*.031),Vector3(.244,.037,.194),[DOUGH,JADE,RED,WINE,LINEN,MOSS,DOUGH][i],MAT,.016,Basis(Vector3.UP,.12*i-.39))
		_bar(q+Vector3.UP*.181,q+Vector3.UP*.309,.005,OAK)
		oval(q+Vector3.UP*.256,Vector3.ONE*.034,MOSS,.0,.0,MAT,10)
	elif id==101:
		for j in 3:
			var a:=q+Vector3.UP*(.014+j*.025)
			cap(a,.141-j*.005,.026,DOUGH.lightened(.11*j),MAT,22)
		for k in 5:oval(q+Vector3(.093*sin(k),.099,.064*cos(k)),Vector3.ONE*.037,RASPBERRY,.0,.0,MAT,9)
	else:
		for k in 3:
			var top:=q+Vector3((k-1)*.066,.049,.0)
			oval(top,Vector3(.042,.047,.132),DOUGH if id==102 else WINE,.0,.0,MAT,12)
			for j in 4:_bar(top+Vector3(-.022,.036,(j-2)*.046),top+Vector3(.022,.037,(j-2)*.046+.017),.005,WALNUT)

func _stacks(p:Vector3,id:int)->void:
	for i in 4:
		var pos:=p+Vector3(.0,.027+.051*i,.0)
		var c:Color=BOTTLES[posmod(i+id,5)]
		_box(pos,Vector3(.438,.049,.291),c,PAPER)
		_box(pos+Vector3(.009,.0,.0),Vector3(.429,.037,.289),MILK,PAPER)
		_box(pos+Vector3(-.212,.0,.0),Vector3(.036,.048,.289),c,PAPER)
		_box(pos+Vector3(-.214,.0,.148),Vector3(.021,.028,.009),GILT,MAT)
	if id in [108,119,148]:
		var q:=p+Vector3.UP*.216
		for j in 6:
			var h:=.059+.139*absf(sin(j+id))
			_box(q+Vector3((j-2.5)*.062,h*.5,.0),Vector3(.059,h,.09),LINEN,MARBLE)
	else:
		var q:=p+Vector3(.0,.214,0)
		for j in 6:_box(q+Vector3(-.039,.003,.026*(j-3)),Vector3(.213,.003,.006),GRAY,MAT)
		_bar(q+Vector3(.134,.021,-.088),q+Vector3(.182,.021,.107),.012,STEEL)

func _cases(p:Vector3,id:int,ink:Color)->void:
	if id==107:
		for i in 3:
			var q:=p+Vector3((i-1)*.179,0,.0)
			cap(q,.083,.177,MILK,PAPER,20)
			cap(q+Vector3.UP*.178,.031,.001,WALNUT,WOOD,14)
			cap(q+Vector3.UP*.18,.022,.001,DARK,MAT,14)
		return
	var a:=p+Vector3.UP*.149
	pad_mesh(a,Vector3(.514,.292,.236),ink,BRUSH if id==156 else VINYL,.051)
	for s in [-1.,1.]:
		_box(a+Vector3(.141*s,0,0),Vector3(.036,.301,.244),GILT if id==156 else WALNUT,WOOD)
		_box(a+Vector3(.141*s,.023,.124),Vector3(.064,.046,.021),STEEL,BRUSH)
		_bar(a+Vector3(.071*s,.13,0),a+Vector3(.071*s,.195,0),.016,CHARCOAL)
	_bar(a+Vector3(-.072,.195,0),a+Vector3(.072,.195,0),.016,CHARCOAL)

func _electronics(p:Vector3,id:int)->void:
	if id in [24,71,72]:
		var q:=p+Vector3.UP*.142
		pad_mesh(q,Vector3(.391,.258,.154),JET,BRUSH,.031)
		pad_mesh(q+Vector3.UP*.111,Vector3(.173,.094,.122),GRAY,BRUSH,.021)
		cap(q+Vector3(.144,.117,.0),.036,.039,STEEL,BRUSH,14)
		for i in 6:
			var a:=q+Vector3(.0,.0,.076+.033*i)
			cap(a,.107-i*.005,.033,GRAY if i%2 else DARK,BRUSH,18,PI*.5)
		cap(q+Vector3(.0,.0,.276),.073,.009,CYAN,13,18,PI*.5)
		cap(q+Vector3(.0,.0,.287),.046,.006,NAVY,13,18,PI*.5)
	else:
		for s in [-1.,1.]:
			var q:=p+Vector3(.178*s,.21,.0)
			pad_mesh(q,Vector3(.286,.42,.251),WALNUT,WOOD,.026)
			_box(q+Vector3.BACK*.127,Vector3(.271,.404,.021),DARK)
			for i in 2:
				var cone:=q+Vector3(0,-.069+.184*i,.144)
				var radius:=.113-.049*i
				cap(cone,radius,.019,STEEL,BRUSH,24,PI*.5)
				cap(cone+Vector3.BACK*.021,radius*.84,.019,GRAY,MAT,24,PI*.5)
				oval(cone+Vector3.BACK*.038,Vector3.ONE*radius*.39,GILT,.0,.0,BRUSH,12)

func _bear(p:Vector3,ink:Color)->void:
	var fur:=Color("a07549")
	oval(p+Vector3.UP*.186,Vector3(.153,.168,.13),fur,.0,.0,WEAVE,16)
	oval(p+Vector3.UP*.396,Vector3(.182,.154,.156),fur,.0,.0,WEAVE,16)
	oval(p+Vector3(0,.342,.143),Vector3(.087,.069,.049),LINEN,.0,.0,WEAVE,14)
	oval(p+Vector3(0,.368,.188),Vector3(.031,.017,.013),DARK,.0,.0,MAT,10)
	cap(p+Vector3.UP*.263,.144,.057,ink,WEAVE,20)
	for j in [-1.,1.]:
		oval(p+Vector3(.061*j,.418,.151),Vector3.ONE*.017,CHARCOAL,.0,.0,BRUSH,10)
		oval(p+Vector3(.118*j,.518,.0),Vector3(.069,.065,.044),fur,.0,.0,WEAVE,12)
		oval(p+Vector3(.118*j,.518,.035),Vector3(.047,.041,.021),LINEN,.0,.0,WEAVE,12)
		oval(p+Vector3(.157*j,.192,.048),Vector3(.059,.113,.071),fur,.0,j*.482,WEAVE,10)
		oval(p+Vector3(.091*j,.071,.129),Vector3(.077,.071,.069),LINEN,.0,.0,WEAVE,10)

func _arcade(p:Vector3)->void:
	solid(p.x,p.z,.834,.993,2.16)
	var q:=p+Vector3.UP*.144
	pad_mesh(q+Vector3(0,.942,-.156),Vector3(.816,1.884,.659),NAVY,BRUSH,.034)
	_box(q+Vector3(0,1.824,.201),Vector3(.81,.218,.294),tone,MAT)
	_box(q+Vector3(0,1.834,.357),Vector3(.751,.142,.023),accent,LAMP)
	for j in [-1.,1.]:
		_box(q+Vector3(.389*j,.94,.011),Vector3(.058,1.878,.596),accent,BRUSH)
		_box(q+Vector3(.389*j,1.24,.312),Vector3(.013,.794,.013),ICE,LAMP)
	_box(q+Vector3(0,1.31,.18),Vector3(.698,.627,.075),GRAY,BRUSH)
	_box(q+Vector3(0,1.31,.227),Vector3(.634,.542,.027),DARK,MAT)
	for k in 6:
		for i in 8:
			if rng.randf()>.614:continue
			_box(q+Vector3((i-3.5)*.066,1.229+k*.047,.246),Vector3(.057,.032,.008),[RED,ICE,AMBER][k/2],LAMP)
	_box(q+Vector3(.0,1.091,.248),Vector3(.188,.019,.01),MILK,LAMP)
	pad_mesh(q+Vector3(.0,.861,.25),Vector3(.739,.195,.443),tone,BRUSH,.031)
	_bar(q+Vector3(-.211,.929,.341),q+Vector3(-.211,1.046,.341),.014,STEEL)
	oval(q+Vector3(-.211,1.046,.341),Vector3.ONE*.038,RED,.0,.0,BRUSH,12)
	for i in 3:cap(q+Vector3(.089+i*.081,.954,.347),.029,.021,CAPS[i],MAT,14)
	_box(q+Vector3(0,.547,.19),Vector3(.163,.237,.07),JET)
	_box(q+Vector3(0,.586,.229),Vector3(.018,.082,.009),RED,LAMP)

func _special(p:Vector3,id:int,ink:Color)->void:
	match id:
		35,109,158:
			var at:=p+Vector3.UP*.289
			cap(p,.176,.028,STEEL,BRUSH,18)
			_bar(p,at,.022,GRAY)
			_ring(at,.216,.011,GRAY,PI*.5)
			for i in 4:
				var a:=i*PI*.5
				oval(at+Vector3(.105*sin(a),.105*cos(a),.0),Vector3(.059,.094,.014),ink,.0,-a+.31,BRUSH,12)
			for j in 14:
				var a:=TAU*j/14.
				_bar(at+Vector3.BACK*.056,at+Vector3(.212*sin(a),.212*cos(a),0),.003,STEEL)
			cap(at,.052,.064,ink,BRUSH,16,PI*.5)
		47,114,144,159:
			_box(p+Vector3.UP*.041,Vector3(.317,.081,.143),veneer,WOOD)
			var q:=p+Vector3.UP*.267
			cap(q-Vector3.BACK*.067,.223,.123,GILT,BRUSH,32,PI*.5)
			cap(q+Vector3.BACK*.058,.205,.016,LINEN,MAT,32,PI*.5)
			for i in 12:
				var a:=TAU*i/12.
				var r:=Vector3(cos(a),sin(a),0)
				_bar(q+Vector3.BACK*.078+r*.148,q+Vector3.BACK*.078+r*.19,.007,DARK)
			_bar(q+Vector3.BACK*.081,q+Vector3(.081,.051,.081),.009,WINE)
			_bar(q+Vector3.BACK*.082,q+Vector3(-.092,.092,.082),.005,DARK)
		103,136:
			cap(p,.086,.046,GILT,BRUSH,18)
			for i in 5:
				var q:=p+Vector3(sin(i*2.4)*.198,.488+.12*i,cos(i*2.4)*.158)
				_bar(p+Vector3.UP*.046,q,.0021,STEEL)
				if id==103:
					oval(q,Vector3(.129,.174,.122),Kit.COLORS[i],.0,sin(i)*.24,BRUSH,16)
					cap(q-Vector3.UP*.177,.017,.014,Kit.COLORS[i],MAT,10)
				else:
					pad_mesh(q,Vector3(.172,.172,.017),Kit.COLORS[i],WEAVE,.007,Basis(Vector3.BACK,.785))
		105,111,161:
			for j in [-1.,1.]:
				var q:=p+Vector3(j*.099,.0,.0)
				lathe(q,[0.,.086,.28,.086,.326,.061,.351,.032,.382,.032],RED if id==111 else STEEL,BRUSH,22)
				cap(q+Vector3.UP*.099,.089,.134,LINEN,PAPER,18)
				_bar(q+Vector3(-.067,.371,.0),q+Vector3(.067,.371,.0),.016,GRAY)
				curve([q+Vector3.UP*.378,q+Vector3(.089,.39,.0),q+Vector3(.098,.253,.079),q+Vector3(.061,.186,.108)],[.012,.012,.012,.012],JET,.0,MAT,8)
		110,115,125,151:
			cap(p,.153,.062,veneer,WOOD,18)
			for i in 5:
				var q:=p+Vector3((i-2)*.055,.0,.029*sin(i))
				var a:=q+Vector3(.039*(i-2),.443+.053*sin(i),0)
				_bar(q,a,.011,STEEL)
				if id==110:
					_box(q+Vector3(0,.131,0),Vector3(.044,.196,.007),STEEL,BRUSH)
					_bar(a-Vector3.UP*.138,a,.022,WALNUT)
				else:_bar(a,a+Vector3(.068,.026,.0),.024,ink if id==125 else GRAY)
		112,118,145:
			for i in [-1.,1.]:
				var q:=p+Vector3(.132*i,.131,.0)
				oval(q,Vector3.ONE*.132,DOUGH if id==118 else RED,.0,.0,VINYL,18)
				_ring(q,.132,.005,CHARCOAL)
				_ring(q,.132,.005,CHARCOAL,PI*.5)
				if id==145:
					pad_mesh(q+Vector3(0,-.059,.144),Vector3(.201,.117,.111),WINE,VINYL,.047)
					oval(q+Vector3(-.107*i,-.026,.052),Vector3(.056,.084,.061),RED,.0,.0,VINYL,12)
		124,137:
			for i in 3:
				var q:=p+Vector3((i-1)*.219,.0,.0)
				var h:=rng.randf_range(.178,.334)
				lathe(q,[.0,.067,h*.157,.084,h*.535,.093,h*.71,.072,h*.88,.046,h,.053,h,.04,h*.866,.038],BOTTLES[i],BRUSH,28)
				_ring(q+Vector3.UP*(h*.44),.094,.004,GILT)
		132:
			pad_mesh(p+Vector3.UP*.027,Vector3(.578,.052,.221),WALNUT,WOOD,.019)
			for j in [-1.,1.]:_bar(p+Vector3(.273*j,.024,.0),p+Vector3(.273*j,.487,.0),.017,WALNUT)
			for i in 5:
				var q:=p+Vector3(0,.091+.082*i,.0)
				_bar(q-Vector3.RIGHT*.276,q+Vector3.RIGHT*.276,.008,GILT)
				for j in 8:
					oval(q+Vector3.RIGHT*(-.235+.05*j+(.119 if j>i else .0)),Vector3(.023,.034,.034),BOTTLES[i],.0,.0,MAT,8)
		139:
			for i in 4:
				var base:=p+Vector3((i-1.5)*.125,.0,0)
				for j in range(5+i*2):cap(base+Vector3.UP*.019*j,.051,.017,GILT if i%2 else STEEL,BRUSH,16)
		147,152:
			for i in 3:
				var q:=p+Vector3((i-1)*.194,.0,.0)
				if id==147:
					oval(q+Vector3.UP*.354,Vector3(.088,.362,.022),Kit.COLORS[i],.0,.107,MAT,20)
					_bar(q+Vector3.BACK*.022,q+Vector3(-.063,.647,.024),.006,MILK)
				else:
					_bar(q,q+Vector3.UP*(.179+.096*i),.004,GILT)
					q.y+=.179+.096*i
					oval(q,Vector3(.101,.059,.047),Kit.COLORS[i],.0,.0,BRUSH,14)
					oval(q+Vector3(-.101,0,0),Vector3(.038,.066,.018),DOUGH,.0,.0,MAT,9)
					oval(q+Vector3(.056,.011,.034),Vector3.ONE*.008,DARK,.0,.0,MAT,8)
		_:
			_stacks(p,id)
