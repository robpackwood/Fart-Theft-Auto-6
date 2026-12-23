extends "res://scripts/counter_fittings.gd"

const BIRCH:=Color("ce9568")
const PALE:=Color("ffe8c0")
const TERRAZZO:=Color("ded4b8")
const PINE:=Color("35736b")
const CLOTH:=Color("f3dfca")
const OCEAN:=Color("254859")
const CORNFLOWER:=Color("396587")
const INK:=Color("161827")
const OCHRE:=Color("f99d38")
const TILE:=Color("4a8f9c")
const VERMILION:=Color("eb603b")
const STREET_GLASS:=47
const WARM:=Color("ffdc90")

func build()->void:
	# Compact open-plan bungalow, with a separate sleeping nook.
	_box(Vector3(0,3.074,0),Vector3(10.449,.09,7.858),CLOTH,MAT)
	_box(Vector3(0,1.554,-3.862),Vector3(10.435,3.013,.056),OCEAN,17)
	_box(Vector3(-3.385,1.533,-3.82),Vector3(3.576,2.947,.018),PINE,LEAF_PRINT)
	_box(Vector3(-3.251,2.131,-3.791),Vector3(2.218,.545,.034),OCEAN,WOOD)
	_box(Vector3(0,.049,0),Vector3(10.427,.116,7.854),WALNUT,WOOD)
	for n in 35:
		var z:=n*.221-3.781
		for i in range(-1,5):
			var x:=i*2.38-3.939+.723*(n%3)
			var left:=maxf(-5.187,x-1.187)
			var right:=minf(5.187,x+1.187)
			if left>=right:continue
			var c:=BIRCH.darkened(.153+.088*cos(i*1.362+n*3.45))
			_box(Vector3((left+right)*.5,.107,z),Vector3(right-left,.015,.217),c,WOOD)
	for s:float in [-1.,1.]:
		_box(Vector3(s*5.154,1.543,0),Vector3(.054,3.,7.84),CLOTH,MAT)
		_box(Vector3(s*2.967,1.548,3.891),Vector3(4.399,3.,.057),PINE,MAT)
		_box(Vector3(s*5.105,.203,0),Vector3(.084,.184,7.69),PALE,WOOD)
		_box(Vector3(s*2.968,.203,3.811),Vector3(4.412,.184,.084),PALE,WOOD)
		_box(Vector3(s*5.063,2.935,0),Vector3(.158,.192,7.673),PALE,WOOD)
		_box(Vector3(.792*s,1.258,3.852),Vector3(.096,2.353,.122),BIRCH,WOOD)
		for face_sign:float in [-1.,1.]:
			var p:=Vector3(s*5.083,1.715,1.911*face_sign)
			_box(p,Vector3(.086,1.765,2.133),WHITE_WOOD,WOOD)
			_box(p-Vector3.RIGHT*s*.051,Vector3(.057,1.592,1.954),Color.WHITE,STREET_GLASS)
			_box(p-Vector3.RIGHT*s*.09,Vector3(.078,1.617,.067),WHITE_WOOD,WOOD)
			for row in 13:
				var center:=p+Vector3(-.133*s,.796-row*.059,0)
				var tilt:=Vector3(-.031*s,.016,.0)
				var edge:=Vector3.BACK*.973
				_face(center-edge-tilt,center+edge-tilt,center+edge+tilt,center-edge+tilt,PALE,WOOD)
				_face(center-edge+tilt,center+edge+tilt,center+edge-tilt,center-edge-tilt,PALE,WOOD)
				_box(center-tilt,Vector3(.006,.008,1.942),PALE,WOOD)
			for k:float in [-1.,1.]:
				var chain:=p+Vector3(-.164*s,.437,k*.647)
				_box(chain,Vector3(.004,.747,.008),CLOTH,WIRE)
			_bar(p+Vector3(-.228*s,1.044,-1.27),p+Vector3(-.228*s,1.044,1.27),.023,INK,STEELWORK)
			for k:float in [-1.,1.]:
				for pleat in 5:
					var pleat_at:=p+Vector3(-s*(.203+.027*sin(pleat*3.)),.022,k*(.83+pleat*.086))
					_box(pleat_at,Vector3(.094,2.022,.09),OCEAN.lightened(.04*pleat),TWEED)
			_box(p+Vector3(-s*.129,-.892,0),Vector3(.289,.085,2.431),WHITE_WOOD,WOOD)
		_box(Vector3(0,2.953,3.788*s),Vector3(10.2,.154,.167),PALE,WOOD)
	_box(Vector3(0,2.711,3.895),Vector3(1.602,.652,.042),PINE,MAT)
	_box(Vector3(0,2.431,3.843),Vector3(1.722,.122,.096),BIRCH,WOOD)
	_box(Vector3(-1.528,1.545,-2.426),Vector3(.133,3.,2.883),CLOTH,MAT)
	_box(Vector3(-1.532,1.514,-.987),Vector3(.178,3.,.113),BIRCH,WOOD)
	_mat(Vector3(.0,.12,3.271),1.517,.862,OCEAN,PALE)
	_mat(Vector3(2.849,.119,1.129),3.736,2.596,VERMILION,PALE)
	_mat(Vector3(-3.323,.119,-1.784),3.143,3.643,PINE,CLOTH)
	_sleep()
	_kitchen()
	_stereo()
	_lounge()
	_ceiling(Vector3(-3.216,3.033,-1.006))
	_ceiling(Vector3(1.814,3.033,.106))

const WHITE_WOOD:=Color("f8e4b8")

func _ceiling(p:Vector3)->void:
	cap(p-Vector3.UP*.21,.074,.207,INK,STEELWORK,16)
	cap(p-Vector3.UP*.31,.224,.142,BIRCH,WOOD,28)
	cap(p-Vector3.UP*.367,.203,.069,WARM,LAMP,24)
	for i in 3:
		var axis:=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/3.)
		var perp:=axis.cross(Vector3.UP)
		var a:=p-Vector3.UP*.261+axis*.19
		var b:=a+axis*.84
		_face(a-perp*.058,a+perp*.058,b+perp*.112,b-perp*.112,WALNUT,WOOD)
		_face(a+perp*.058,a-perp*.058,b-perp*.112,b+perp*.112,BIRCH,WOOD)

func _mat(p:Vector3,w:float,d:float,base:Color,rim:Color)->void:
	_box(p,Vector3(w,.017,d),base,KILIM if p.x>2. else HERRINGBONE if p.x<-.1 else TWEED)
	for k:float in [-1.,1.]:
		for inset:float in [.065,.151]:
			_box(p+Vector3(k*(w*.5-inset),.009,0),Vector3(.039,.006,d-inset*2),rim,FOAM)
			_box(p+Vector3(0,.009,k*(d*.5-inset)),Vector3(w-inset*2,.006,.039),rim,FOAM)
		for i in 25:
			_box(p+Vector3((i-12)*w*.038,.0,d*k*.504),Vector3(.026,.014,.068),rim,FOAM)

func _sleep()->void:
	var p:=Vector3(-3.253,.129,-2.347)
	_box(p+Vector3(0,.233,0),Vector3(1.841,.418,2.576),WALNUT,WOOD)
	_box(p+Vector3(0,.734,-1.214),Vector3(1.913,1.381,.156),BIRCH,WOOD)
	for i in 17:_box(p+Vector3((i-8)*.105,.728,-1.124),Vector3(.053,1.297,.056),WALNUT,WOOD)
	pad_mesh(p+Vector3.UP*.534,Vector3(1.901,.243,2.32),WHITE_WOOD,BOUCLE,.081)
	furnishing("quilt",p+Vector3(0,.706,.421),CORNFLOWER,CLOTH,Basis.from_scale(Vector3(1.36,1.,1.12)),TWEED)
	for side:float in [-1.,1.]:
		var lean:=Basis(Vector3.RIGHT,.21)*Basis(Vector3.BACK,side*.048)
		furnishing("pillow",p+Vector3(side*.46,.706,-.807),CLOTH,PALE,lean.scaled_local(Vector3(1.28,1.03,1.16)),BOUCLE)
		cushion(p+Vector3(side*.536,.912,-.564),Vector3(.502,.459,.258),OCHRE if side>0. else VERMILION,OCHRE_LEAF if side>0. else HERRINGBONE,Basis(Vector3.BACK,.168*side)*Basis(Vector3.RIGHT,-.284))
	var stand:=Vector3(-4.661,.111,-3.056)
	_box(stand+Vector3.UP*.315,Vector3(.722,.628,.652),BIRCH,WOOD)
	for i in 2:
		_box(stand+Vector3(0,.197+i*.252,.323),Vector3(.607,.197,.049),WALNUT,WOOD)
		_box(stand+Vector3(0,.197+i*.252,.387),Vector3(.189,.041,.09),GILT,STEELWORK)
	_lamp(stand+Vector3.UP*.627)
	# Open wardrobe with a hanging rail and folded clothes.
	p=Vector3(-4.674,.116,.658)
	_box(p+Vector3(-.312,1.137,0),Vector3(.056,2.279,1.946),WALNUT,WOOD)
	for s in [-1.,1.]:_box(p+Vector3(0,1.137,.959*s),Vector3(.723,2.279,.053),BIRCH,WOOD)
	for h in [.084,.649,2.02,2.272]:_box(p+Vector3.UP*h,Vector3(.731,.053,1.928),BIRCH,WOOD)
	_bar(p+Vector3(0,1.913,-.94),p+Vector3(0,1.913,.94),.019,STEEL)
	for i in 10:
		var a:=p+Vector3(.021,1.376,(i-4.5)*.166)
		var dye:Color=[OCEAN,CLOTH,VERMILION,PINE,INK,CORNFLOWER,GILT][i%7]
		_bar(a+Vector3.UP*.37,a+Vector3.UP*.551,.011,GILT)
		pad_mesh(a,Vector3(.449,.831,.126),dye,TWEED if i%3 else FOAM,.055)
		var peak:=a+Vector3.UP*.46
		for edge in [-1.,1.]:_bar(peak,a+Vector3(edge*.253,.309,0),.018,WALNUT,WOOD)
		for s in [-1.,1.]:
			oval(a+Vector3(s*.227,.196,0),Vector3(.105,.209,.079),dye,.0,.24*s,FOAM,8)
	for k in 3:
		for i in 5:pad_mesh(p+Vector3(.069,.165+i*.094,(k-1)*.594),Vector3(.466,.084,.528),[PINE,OCHRE,CLOTH,INK,OCEAN][(i+k)%5],TWEED if i%2 else FOAM,.034)

func _lamp(p:Vector3)->void:
	cap(p,.122,.039,GILT,STEELWORK,18)
	cap(p,.021,.397,GILT,STEELWORK,12)
	lathe(p,[.29,.21,.534,.133],WARM,LAMP,22)
	cap(p+Vector3.UP*.526,.136,.009,BIRCH,WOOD,22)

func _kitchen()->void:
	var p:=Vector3(-.182,.114,-3.447)
	_box(p+Vector3.UP*.462,Vector3(2.44,.918,.704),PINE,WOOD)
	pad_mesh(p+Vector3.UP*.932,Vector3(2.478,.084,.802),TERRAZZO,15,.015)
	for n in 4:
		var q:=p+Vector3((n-1.5)*.598,.493,.346)
		_box(q,Vector3(.558,.812,.069),PINE.lightened(.06),WOOD)
		_box(q+Vector3(0,1.516,-.104),Vector3(.59,.724,.518),BIRCH,WOOD)
		_box(q+Vector3(0,1.524,.149),Vector3(.572,.699,.04),PINE,WOOD)
		for dy in [.301,1.286]:
			_box(q+Vector3(0,dy,.102 if dy<1. else .202),Vector3(.251,.023,.058),GILT,STEELWORK)
	_box(p+Vector3(0,1.332,-.339),Vector3(2.427,.719,.068),TILE,DELFT)
	_box(p+Vector3(0,1.641,-.147),Vector3(2.417,.021,.251),WARM,LAMP)
	_box(p+Vector3(-.791,.978,.003),Vector3(.677,.019,.667),INK,11)
	for k in 2:
		for i in 2:
			var heat:=p+Vector3(-.968+i*.324,.991,-.162+k*.298)
			cap(heat,.133,.009,STEEL,11,32)
			cap(heat+Vector3.UP*.006,.127,.008,JET,11,32)
			for j in 3:
				cap(heat+Vector3.UP*(.013+.002*j),.084-.021*j,.002,GRAY if j%2==0 else INK,11,24)
		var base:=p+Vector3(-.099,.979,-.199+.139*k)
		lathe(base,[.0,.058,.133,.053,.153,.043,.158,.04],CERAMIC if k else CHARCOAL,15,18)
		cap(base+Vector3.UP*.15,.037,.026,GILT,11,20)
	var spout:=p+Vector3(.49,1.,-.204)
	_box(spout+Vector3(0,-.024,.21),Vector3(.657,.023,.487),STEEL,STEELWORK)
	_box(spout+Vector3(0,-.013,.21),Vector3(.583,.013,.407),GRAY,STEELWORK)
	curve([spout,spout+Vector3.UP*.412,spout+Vector3(0,.412,.214),spout+Vector3(0,.29,.214)],[.021,.022,.019,.018],STEEL,.0,STEELWORK,10)
	mug(p+Vector3(-.117,.978,.293),WHITE_WOOD,1.)
	for i in 3:
		var can:=p+Vector3(.831,.987+i*.183,.121)
		cap(can,.099,.184,STEEL,STEELWORK,18)
		cap(can+Vector3.UP*.015,.101,.151,VERMILION if i==1 else AMBER,MAT,16)
	var fridge:=Vector3(1.52,1.092,-3.381)
	_box(fridge,Vector3(.839,1.94,.802),OCEAN,STEELWORK)
	for i in 2:
		pad_mesh(fridge+Vector3(0,-.321+i*.969,.416),Vector3(.82,1.26-i*.611,.061),CLOTH,STEELWORK,.024)
		_box(fridge+Vector3(-.302,.051+i*.501,.495),Vector3(.036,.433,.089),STEEL,STEELWORK)
	for i in 5:
		var note:=fridge+Vector3(.166+.163*cos(float(i)*2.),.119+.146*i,.453)
		_box(note,Vector3(.134,.105,.011),[PALE,VERMILION,TILE][i%3],PAPER)
		_box(note+Vector3.UP*.022,Vector3(.027,.029,.041),PINE,MAT)

func _stereo()->void:
	var p:=Vector3(3.473,.128,-3.329)
	_box(p+Vector3.UP*.406,Vector3(2.891,.766,.831),BIRCH,WOOD)
	_box(p+Vector3(0,.43,.413),Vector3(2.826,.619,.035),INK,WOOD)
	for n in 64:
		if n%16==0:continue
		var q:=p+Vector3((n-32)*.043,.414,.449+sin(float(n)*4.23)*.014)
		_box(q,Vector3(.038,.509+.051*cos(float(n)*3.59),.07),[INK,OCEAN,PALE,CORNFLOWER,VERMILION,WALNUT][(n+n/7)%6],MAT)
		_box(q+Vector3(0,-.185,.042),Vector3(.028,.063,.018),CLOTH,PAPER)
	for s:float in [-1.,1.]:
		var speaker:=p+Vector3(1.045*s,1.287,.026)
		_box(speaker,Vector3(.586,.993,.483),WALNUT,WOOD)
		_box(speaker+Vector3(0,0,.236),Vector3(.538,.952,.061),INK,MAT)
		for i in 2:
			var pod:=speaker+Vector3(0,-.166+.454*i,.273)
			var r:=.219-i*.122
			cap(pod,r,.059,GRAY,STEELWORK,28,PI*.5)
			cap(pod+Vector3.BACK*.061,r*.89,.018,JET,FOAM,28,PI*.5)
			cap(pod+Vector3.BACK*.078,r*.34,.029,OCHRE if i==0 else GILT,MAT,18,PI*.5)
	frame(p+Vector3(.0,.809,.042),.983,.737,.157,GRAY)
	cap(p+Vector3(-.096,.968,.057),.306,.047,STEEL,STEELWORK,40)
	cap(p+Vector3(-.096,1.017,.057),.291,.016,INK,VINYL,52)
	cap(p+Vector3(-.096,1.035,.057),.084,.006,VERMILION,PAPER,28)
	_bar(p+Vector3(.327,1.071,-.211),p+Vector3(.116,1.079,.212),.017,STEEL)
	_box(p+Vector3(.116,1.06,.212),Vector3(.079,.056,.066),CLOTH,MAT)
	_box(p+Vector3(0,2.333,-.396),Vector3(2.937,1.067,.108),WALNUT,WOOD)
	_box(p+Vector3(0,2.333,-.332),Vector3(2.78,.939,.038),INK,MAT)

func _lounge()->void:
	var sofa:=Vector3(3.126,.132,3.014)
	for s in [-1.,1.]:
		for k in [-1.,1.]:
			var foot:=sofa+Vector3(1.363*s,.004,k*.442)
			_bar(foot,foot+Vector3(-.055*s,.177,-.043*k),.047,WALNUT,WOOD)
			cap(foot,.048,.043,GILT,11,16)
	pad_mesh(sofa+Vector3.UP*.237,Vector3(3.096,.252,1.067),PINE.darkened(.21),TWEED,.072)
	pad_mesh(sofa+Vector3(0,.546,.41),Vector3(3.012,.777,.211),PINE,TWEED,.074,Basis(Vector3.RIGHT,.127))
	for i in 3:
		var x:=(i-1)*.868
		var cushion:=sofa+Vector3(x,.452,-.093)
		pad_mesh(cushion,Vector3(.856,.211,.879),PINE,TWEED,.085,Basis(Vector3.RIGHT,.039),.023)
		_bar(cushion+Vector3(-.346,.01,-.442),cushion+Vector3(.346,.01,-.442),.006,PINE.darkened(.13),TWEED)
		var back:=sofa+Vector3(x,.799,.216)
		var lean:=Basis(Vector3.RIGHT,.233)
		pad_mesh(back,Vector3(.86,.678,.234),PINE.lightened(.061),TWEED,.095,lean,.059)
		for u in [-1.,1.]:
			oval(back+lean*Vector3(.207*u,.052,-.142),Vector3(.018,.018,.017),PINE.darkened(.133),.0,.0,TWEED,12)
	for s in [-1.,1.]:
		pad_mesh(sofa+Vector3(1.435*s,.516,0),Vector3(.251,.609,1.065),PINE,TWEED,.081)
		var tilt:=Basis(Vector3.BACK,-.227*s)*Basis(Vector3.UP,.319*s)*Basis(Vector3.RIGHT,.278)
		cushion(sofa+Vector3(1.059*s,.818,-.128),Vector3(.557,.543,.261),VERMILION,OCHRE_LEAF if s>0. else SAILCLOTH,tilt)
		cushion(sofa+Vector3(.818*s,.704,-.304),Vector3(.532,.342,.204),OCHRE,HERRINGBONE,tilt)
	mural(Vector3(3.066,2.013,3.809),Vector3.FORWARD,2.184,6)
	mural(Vector3(-1.417,1.896,-2.415),Vector3.RIGHT,1.53,4)
	var p:=Vector3(3.15,.13,1.239)
	for x in [-.57,.57]:
		for z in [-.29,.29]:_box(p+Vector3(x,.208,z),Vector3(.077,.447,.077),WALNUT,WOOD)
	pad_mesh(p+Vector3.UP*.43,Vector3(1.544,.066,.789),BIRCH,WOOD,.021)
	mug(p+Vector3(.46,.469,.052),CLOTH,1.)
	for j in 3:
		var book:=p+Vector3(-.27,.498+j*.065,.042)
		_box(book,Vector3(.351,.051,.284),CLOTH,PAPER)
		for top in [-1.,1.]:
			_box(book+Vector3.UP*.029*top,Vector3(.364,.007,.299),[OCEAN,VERMILION,CLOTH][j],STELLA if j==2 else PAPER)
		_box(book+Vector3.RIGHT*.179,Vector3(.021,.064,.298),[OCEAN,VERMILION,CLOTH][j],PAPER)
		for z in [-.083,.082]:_box(book+Vector3(.191,0,z),Vector3(.003,.059,.009),GILT,11) 
	var frame_at:=Vector3(-3.112,1.743,3.783)
	_box(frame_at,Vector3(2.733,1.596,.114),WALNUT,WOOD)
	_box(frame_at-Vector3.BACK*.076,Vector3(2.582,1.44,.044),Color("e6765d"),MAT)
	oval(frame_at+Vector3(.091,.129,-.102),Vector3(.479,.479,.031),OCHRE,.0,.0,LAMP,28)
	for row in 10:
		_box(frame_at+Vector3(0,-.671+row*.063,-.155),Vector3(2.587,.066,.019),OCEAN.lightened(.037*row),MAT)
		_box(frame_at+Vector3(.084+.034*sin(row*4.),-.671+row*.063,-.176),Vector3(.44+.22*sin(row*2.774),.029,.027),OCHRE,MAT)
