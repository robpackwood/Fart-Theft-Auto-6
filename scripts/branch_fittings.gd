extends "res://scripts/studio_parts.gd"

# All furniture dimensions are in metres. Keep the main passage open and
# record the actual foot of each fixture for the walker and camera.
const Kit:=preload("res://scripts/high_street_details.gd")
const BRUSH:=11
const CANE:=21
const CEMENT:=22
const GLAZE:=23
const BASALT:=24
const MILK:=Color("fcf0da")
const LINEN:=Color("ead3b4")
const JADE:=Color("29866c")
const NAVY:=Color("172439")
const PLASTER:=Color("d8cfbb")
const OAK:=Color("af774b")
const BOTTLES:=[Color("395945"),Color("b86436"),Color("af313e"),Color("c69037"),Color("315474")]
const LEAVES:=[Color("276753"),Color("518947"),Color("659447")]
var obstacles:Array[Rect2]=[]
var heights:Array[float]=[]
var tone:Color
var accent:Color
var index:int
var plan:int
var desk_x:=.0
var desk_z:=-1.5

const Indies:=preload("res://scripts/independents.gd")

static func theme(id:int)->String:
	if id>=Indies.FIRST:return Indies.SHOPS[id-Indies.FIRST][2]
	match id:
		0,1,23,32:return "market"
		2,7,14,18,21,26:return "diner"
		3,8,10,27,40:return "bakery"
		4,5,17,19:return "fashion"
		6,35,43,47,48,80,81,82,83:return "office"
		9,22,33,42:return "hotel"
		11,20,31,49:return "garage"
		25:return "vinyl"
		12,13,15,24,29,30,34,45:return "library"
		16:return "perfume"
		46:return "post"
		60,61,62,63:return "house"
		70:return "police"
		71:return "film"
		72:return "beacon"
		73:return "plant"
		74:return "mill"
	return "library"

func solid(x:float,z:float,w:float,d:float,h:float)->void:
	obstacles.append(Rect2(x-w*.5,z-d*.5,w,d))
	heights.append(h)

func _counter(style:String)->void:
	var p:=Vector3(desk_x,0,desk_z)
	solid(p.x,p.z,3.527,.93,1.389)
	_box(p+Vector3.UP*.554,Vector3(3.454,.824,.793),tone,WOOD)
	_box(p+Vector3.UP*.2,Vector3(3.414,.135,.816),NAVY)
	match plan:
		0:
			for j in 27:
				_box(p+Vector3((j-13)*.128,.596,.41),Vector3(.049,.647,.069),OAK if j%3 else WALNUT,WOOD)
		1:
			_box(p+Vector3(0,.603,.418),Vector3(3.436,.667,.062),LINEN,GLAZE)
		_:
			for j in 5:
				var at:=p+Vector3((j-2)*.673,.6,.412)
				_box(at,Vector3(.658,.636,.079),accent,BRUSH)
				_box(at+Vector3.BACK*.044,Vector3(.62,.601,.024),tone,CANE if plan==2 else BASALT)
	var material_id:int=[WOOD,BRUSH,BASALT,12][plan]
	pad_mesh(p+Vector3.UP*1.008,Vector3(3.552,.112,.96),LINEN,material_id,.023)
	_box(p+Vector3(0,.948,.477),Vector3(3.522,.022,.021),accent,LAMP)
	_box(p+Vector3(.859,1.102,0),Vector3(.451,.071,.357),GRAY)
	_box(p+Vector3(.86,1.224,0),Vector3(.117,.189,.091),STEEL)
	_box(p+Vector3(.852,1.33,0),Vector3(.54,.283,.088),NAVY)
	_box(p+Vector3(.852,1.332,.046),Vector3(.501,.234,.012),Color("153037"))
	for k in 3:_box(p+Vector3(.84,1.269+k*.047,.054),Vector3(.369-.043*k,.016,.01),ICE,LAMP)
	if style not in ["bakery","diner"]:
		_box(p+Vector3(.099,1.071,.161),Vector3(.314,.014,.393),MILK,PAPER)
		for j in 5:_box(p+Vector3(.064,1.079,.079+j*.033),Vector3(.179,.002,.005),GRAY,MAT)
		_bar(p+Vector3(.173,1.087,.288),p+Vector3(.231,1.087,.064),.009,tone)

func _pot(p:Vector3)->void:
	solid(p.x,p.z,.61,.61,1.21)
	lathe(p,[.143,.16,.177,.198,.557,.277,.567,.291,.583,.292,.599,.284,.614,.261,.594,.248,.534,.234],Color("b75f42"),MAT,28)
	cap(p+Vector3.UP*.547,.253,.018,WALNUT.darkened(.71),44,28)
	for i in 21:
		var a:=i*2.4
		var dir:=Vector3(cos(a),.0,sin(a))
		var t:=i/20.
		var q:=p+dir*(.167-.131*t)+Vector3.UP*(.677+.574*t)
		_bar(p+Vector3.UP*.551,q,.008,JADE)
		blade(q,dir,.254-.125*t,.37+.29*t,.41-.193*t,.075+.029*cos(i),LEAVES[i%3])

func _bread(p:Vector3,i:int)->void:
	oval(p+Vector3.UP*.097,Vector3(.136,.083,.113),Color("d89748"),0.,.0,MAT,8)
	for k in 3:_bar(p+Vector3((k-1)*.062,.161,-.061),p+Vector3((k-1)*.062+.027,.171,.045),.013,LINEN)

func coffee_pot(p:Vector3)->void:
	cap(p,.119,.263,STEEL,STEELWORK,16)
	cap(p+Vector3.UP*.266,.123,.033,NAVY,MAT,16)
	_bar(p+Vector3(.134,.051,0),p+Vector3(.17,.223,0),.026,GRAY)
	_bar(p+Vector3(-.069,.141,0),p+Vector3(-.21,.24,0),.029,GILT)

func _record(p:Vector3,i:int)->void:
	cap(p,.261,.023,CHARCOAL,MAT,22,PI*.5)
	cap(p+Vector3.BACK*.025,.094,.012,Kit.EDGE[(i+index)%12],MAT,12,PI*.5)
	cap(p+Vector3.BACK*.04,.015,.007,MILK,MAT,8,PI*.5)

func _cabinet(x:float,z:float,style:String)->void:
	var side:=signf(x)
	var p:=Vector3(x,.0,z)
	solid(x,z,.712,2.136,2.099)
	_box(p+Vector3(side*.298,1.132,0),Vector3(.065,2.017,2.145),NAVY,WOOD)
	for s:float in [-1.,1.]:_box(p+Vector3(0,1.13,s*1.024),Vector3(.678,2.,.072),tone,WOOD)
	for tier in 5:
		var base:=p+Vector3(0,.306+tier*.441,0)
		_box(base,Vector3(.742,.061,2.118),OAK,WOOD)
		_box(base-Vector3.RIGHT*side*.356,Vector3(.042,.057,2.127),GILT,STEELWORK)
		if tier==4:break
		for j in 8:
			var q:=base+Vector3(0,.033,(j-3.5)*.239)
			var roll:=posmod(tier*5+index+j*17+int(z*24),29)
			var ink:Color=BOTTLES[roll%5]
			if style in ["bakery","diner","market","perfume"]:
				if style=="bakery" and tier<2:
					_bread(q,j)
				else:
					lathe(q,[0.,.083,.172,.083,.221,.042,.28,.042],ink,STEELWORK,7)
					_box(q+Vector3(-side*.084,.105,.0),Vector3(.023,.086,.118),MILK,MAT)
			else:
				var h:=.218+roll*.005
				_box(q+Vector3(.0,h*.5,0),Vector3(.404,h,.215),OAK if style=="post" else ink,MAT)
				_box(q+Vector3(-side*.207,h*.667,.0),Vector3(.018,.042,.146),LINEN)
				if style=="post":_box(q+Vector3(-side*.208,h*.5,.0),Vector3(.021,h,.032),WALNUT)
	_box(p+Vector3(0,2.186,0),Vector3(.608,.079,2.138),accent,LAMP)

func _island(p:Vector3,style:String)->void:
	solid(p.x,p.z,1.09,1.861,1.23)
	_box(p+Vector3.UP*.491,Vector3(.937,.714,1.736),tone,WOOD)
	_box(p+Vector3.UP*.858,Vector3(1.091,.092,1.861),OAK,WOOD)
	if style=="vinyl":
		for i in 13:
			var q:=p+Vector3(0,1.142,(i-6)*.123)
			_box(q,Vector3(.681,.481,.036),Kit.COLORS[(i+plan)%12])
			if i==12:_record(q+Vector3.BACK*.022,i)
		return
	for i in 3:
		for j in 5:
			var q:=p+Vector3((i-1)*.299,.914,(j-2)*.312)
			var ink:Color=BOTTLES[(i*3+j+index)%5]
			if style=="market":
				if index==32:
					_bar(q,q+Vector3.UP*.411,.015,JADE)
					oval(q+Vector3.UP*.422,Vector3(.123,.127,.116),accent if j%2 else RED,.0,.0,MAT,6)
				else:
					oval(q+Vector3.UP*.107,Vector3(.131,.129,.137),[JADE,RED,AMBER][j%3],.0,.0,MAT,6)
					_bar(q+Vector3.UP*.209,q+Vector3(.031,.279,.0),.016,WALNUT)
			elif style=="perfume":
				lathe(q,[.0,.071,.152,.095,.186,.042,.264,.041],ink,STEELWORK,9)
				cap(q+Vector3.UP*.25,.067,.069,GILT,STEELWORK,9)
			else:
				_box(q+Vector3.UP*.077,Vector3(.244,.146,.291),ink)
				_box(q+Vector3.UP*.156,Vector3(.203,.019,.113),MILK,MAT)

func _table(p:Vector3)->void:
	solid(p.x,p.z,.987,.91,1.)
	cap(p+Vector3.UP*.141,.316,.052,GRAY)
	_bar(p+Vector3.UP*.19,p+Vector3.UP*.889,.046,GILT)
	cap(p+Vector3.UP*.838,.479,.081,OAK,WOOD,20)
	cap(p+Vector3.UP*.922,.137,.019,MILK,MAT,16)
	lathe(p+Vector3.UP*.942,[.0,.055,.014,.061,.129,.071,.134,.068,.129,.061,.024,.054],tone,MAT,18)
	cap(p+Vector3.UP*1.049,.062,.005,Color("522e20"),MAT,16)
	curve([p+Vector3(.06,1.058,.0),p+Vector3(.104,1.052,.0),p+Vector3(.101,.994,.0),p+Vector3(.056,.964,.0)],[.009,.009,.009,.009],tone,.0,MAT,7)

func _booth(x:float,z:float)->void:
	_table(Vector3(x,.0,z))
	for s:float in [-1.,1.]:
		var q:=Vector3(x,.0,z+s*.864)
		solid(x,q.z,1.467,.779,1.161)
		_box(q+Vector3.UP*.33,Vector3(1.388,.357,.664),NAVY)
		pad_mesh(q+Vector3.UP*.557,Vector3(1.432,.176,.612),tone,VINYL,.066)
		for i in 7:pad_mesh(q+Vector3((i-3)*.204,.878,s*.316),Vector3(.193,.799,.163),tone.lightened(.118),VINYL,.069)
		_box(q+Vector3(.0,1.283,s*.322),Vector3(1.451,.034,.169),accent)

func _sofa(p:Vector3)->void:
	solid(p.x,p.z,2.183,.824,1.184)
	var suede:=tone.lerp(WALNUT,.24)
	var upholstery:int=[TWEED,VINYL,BOUCLE,HERRINGBONE][plan]
	for j in [-1.,1.]:
		for k in [-1.,1.]:
			var foot:=p+Vector3(j*.925,.145,k*.301)
			cap(foot,.036,.154,WALNUT,WOOD,12)
			cap(foot,.039,.031,GILT,STEELWORK,12)
	pad_mesh(p+Vector3.UP*.362,Vector3(2.126,.208,.755),suede,VINYL,.062)
	pad_mesh(p+Vector3.UP*.289,Vector3(2.142,.036,.776),WALNUT,WOOD,.014)
	for j in 3:
		var seat:=p+Vector3((j-1)*.598,.556,.072)
		pad_mesh(seat,Vector3(.591,.201,.677),suede.lightened(.087),upholstery,.077,Basis.IDENTITY,.016)
		var backrest:=seat+Vector3(0,.293,-.354)
		var lean:=Basis(Vector3.RIGHT,-.147)
		pad_mesh(backrest,Vector3(.598,.702,.211),suede,upholstery,.086,lean,.033)
		for k in [-1.,1.]:
			oval(backrest+lean*Vector3(.144*k,.087,.115),Vector3(.013,.013,.009),suede.darkened(.24),.0,.0,VINYL,8)
	for s:float in [-1.,1.]:
		pad_mesh(p+Vector3(s*.991,.594,0),Vector3(.188,.635,.863),suede,upholstery,.068)
		var angle:=Basis(Vector3.BACK,-s*.226)*Basis(Vector3.RIGHT,-.34)*Basis(Vector3.UP,-s*.247)
		cushion(p+Vector3(s*.648,.873,-.012),Vector3(.447,.439,.217),accent,[SAILCLOTH,OCHRE_LEAF,STELLA,16][(index+plan)%4],angle)

func _rail(p:Vector3)->void:
	solid(p.x,p.z,.869,2.219,1.85)
	for s:float in [-1.,1.]:
		var foot:=p+Vector3(0,.197,s*1.062)
		_bar(foot,foot+Vector3.UP*1.612,.024,GILT)
		_bar(foot-Vector3.RIGHT*.327,foot+Vector3.RIGHT*.327,.04,GRAY)
	_bar(p+Vector3(0,1.809,-1.062),p+Vector3(0,1.809,1.062),.025,GILT)
	for n in 10:
		var q:=p+Vector3(0,.0,-.91+n*.2)
		_bar(q+Vector3.UP*1.824,q+Vector3.UP*1.663,.019,ALLOY)
		_box(q+Vector3.UP*1.199,Vector3(.54,.89,.149),Kit.COLORS[(index+n/2)%12])
		for s:float in [-1.,1.]:_box(q+Vector3(s*.302,1.467,.0),Vector3(.121,.342,.146),Kit.EDGE[(index+n/2)%12])

func _dummy(p:Vector3,s:float)->void:
	solid(p.x,p.z,.763,.763,1.792)
	cap(p+Vector3.UP*.13,.336,.064,STEEL)
	_bar(p+Vector3.UP*.194,p+Vector3.UP*.987,.029,GILT)
	lathe(p,[.667,.315,.921,.262,1.13,.186,1.447,.252,1.559,.22,1.641,.092],tone if s<0 else accent,MAT,16)
	cap(p+Vector3.UP*1.628,.089,.114,OAK,WOOD,12)
	cap(p+Vector3.UP*1.128,.203,.074,GRAY,MAT,14)
	_box(p+Vector3(.0,1.163,.21),Vector3(.128,.083,.023),GILT,STEELWORK)

func _rubber(p:Vector3,n:int)->void:
	solid(p.x,p.z,1.069,1.069,1.28)
	for j in n+2:
		var q:=p+Vector3.UP*(.149+j*.271)
		lathe(q,[.0,.292,.01,.439,.048,.499,.233,.499,.266,.442,.269,.291,.0,.292],CHARCOAL,PADDING,18)
		for i in 3:cap(q+Vector3.UP*(.08+i*.054),.502,.017,DARK,MAT,18)
		cap(q+Vector3.UP*.267,.297,.012,STEEL)

func _press(p:Vector3)->void:
	solid(p.x,p.z,1.446,1.755,1.86)
	_box(p+Vector3.UP*.439,Vector3(1.414,.876,1.68),NAVY)
	for side in [-1.,1.]:
		_box(p+Vector3(.629*side,1.268,0),Vector3(.156,.848,1.59),tone)
	for j in 3:
		var a:=p+Vector3(-.691,1.161+j*.18,-.527+j*.528)
		_bar(a,a+Vector3.RIGHT*1.382,.183,STEEL)
		_box(a+Vector3(.69,.178,0),Vector3(.92,.028,.501),Color("fff1dc"))
		for k in 5:_box(a+Vector3(.68,.194,k*.072-.164),Vector3(.694 if k else .28,.005,.024),NAVY)
	for j in 9:_box(p+Vector3(0,.921+j*.034,.872),Vector3(1.027,.032,.55),Color("fff1dc") if j%2 else Color("e8d7bd"))

func _vessel(p:Vector3)->void:
	solid(p.x,p.z,1.18,1.18,2.953)
	lathe(p,[.14,.469,.298,.58,2.276,.58,2.422,.331,2.513,.165],STEEL,STEELWORK,18)
	for y in [.319,1.836,2.23]:cap(p+Vector3.UP*y,.602,.091,RED,STEELWORK,18)
	_bar(p+Vector3.UP*2.511,p+Vector3.UP*3.082,.099,GRAY)
	_box(p+Vector3(.0,1.17,.593),Vector3(.56,.513,.134),NAVY)
	for j in 3:cap(p+Vector3((j-1)*.141,1.226,.673),.042,.033,ICE if j else RED,LAMP,10,PI*.5)

func _bells()->void:
	for i in 11:
		var at:=Vector3((i-5)*.258,1.775,-3.791)
		_bar(at,at-Vector3.UP*.222,.013,GILT)
		_box(at-Vector3.UP*.196,Vector3(.079,.121,.038),accent)

# Curved blades with a folded centre rib. Each pair of strips is drawn
# on both sides so the undersides are visible from a low camera.
func blade(base:Vector3,dir:Vector3,reach:float,rise:float,droop:float,breadth:float,tint:Color)->void:
	var crosswise:=dir.cross(Vector3.UP)
	var ink:=42 if tint.g>.394 else 43
	var prev:Vector3
	var prev_edge:Vector3
	for sign_x in [-1.,1.]:
		for i in 8:
			var t:=i/7.
			var chord:=pow(maxf(.0,sin(t*PI)),.73)*(.92+.28*t)+.009
			var middle:=base+dir*reach*t+Vector3.UP*(rise*t-droop*t*t)
			var edge:Vector3=middle+crosswise*breadth*chord*sign_x+Vector3.UP*(.27+.11*sin(19.*t))*breadth*chord
			if i:
				var c:=tint.darkened(.25*(1.-t))
				_face(prev,prev_edge,edge,middle,c,ink)
				_face(prev,middle,edge,prev_edge,c,ink)
				var a:=positions.size()-8
				for j in 8:
					radial[a+j]=Vector2(.5+.5*sign_x*[.0,1.,1.,.0,.0,.0,1.,1.][j],t-(1./7. if j in [0,1,4,7] else .0))
			prev=middle
			prev_edge=edge
