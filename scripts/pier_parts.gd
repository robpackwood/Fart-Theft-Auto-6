extends "res://scripts/studio_parts.gd"
enum { DECK=11, BRICK, CASTING, SHELL, BEACON, BREAKWATER }
static func industrial()->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://scripts/pier_surface.gdshader")
	mat.set_shader_parameter("deck",preload("res://assets/materials/gravel_concrete_03_diff.jpg"))
	mat.set_shader_parameter("grain",preload("res://assets/materials/gravel_concrete_03_nor_gl.jpg"))
	mat.set_shader_parameter("factory",preload("res://assets/materials/factory_brick_diff.jpg"))
	mat.set_shader_parameter("casting",preload("res://assets/materials/precast_concrete_wall_diff.jpg"))
	return mat

const LIME:=Color("d4f241")
const TEAL:=Color("17796d")
const DEEP:=Color("204749")
const IRON:=Color("424c59")
const PORCELAIN:=Color("e2e6d8")
const PAPRIKA:=Color("b63a18")
const COCOA:=Color("643324")
const WHITE:=Color("fbebcb")
const GOLD:=Color("fabc34")
const VENTS:=[Vector3(-32,88,-12),Vector3(32,88,-12)]

func station()->void:
	_quay()
	for vent:Vector3 in VENTS:
		_tower(vent-Vector3.UP*80.)
		_turbine_hall(signf(vent.x))
	_containment()
	_box(Vector3(0.,21.,45.),Vector3(59.,7.,1.8),Color("0a2c36"))
	for side in [-1.,1.]:
		_box(Vector3(0.,21.+side*3.43,45.98),Vector3(59.25,.18,.22),LIME,LAMP)

func _tower(p:Vector3)->void:
	for n in 32:
		var a:=n*TAU/32.
		var foot:=p+Vector3(cos(a)*26,-1,sin(a)*26)
		for angle:float in [a,a+TAU/32.]:
			_bar(foot,p+Vector3(cos(angle)*24.,9.,sin(angle)*24.),.71,STEEL,MAT)
	lathe(p,[7.2,22.,7.75,25.1,9.5,25.1,9.72,24.],IRON,MAT,48)
	# Continuous profile normals through the waist. Red hazard bands are
	# split at the paint lines so vertex colours cannot bleed into concrete.
	for span:Vector2i in [Vector2i(0,17),Vector2i(17,19),Vector2i(19,21),Vector2i(21,23),Vector2i(23,26)]:
		var rows:=[]
		for k in range(span.x,span.y+1):
			var y:=8.+k*2.7
			rows.append_array([y,15.7+.00338*pow(y-59.,2)])
		lathe(p,rows,PAPRIKA if span.x in [17,21] else Color("cdd0cb"),SHELL,56)
	# Recess the dark inner wall below the throat. A flat solid cap would
	# cut a straight line across every billboard in an elevated view.
	lathe(p,[78.16,16.9,78.31,17.91,78.51,17.91],IRON,MAT,56)
	lathe(p,[78.51,17.91,78.98,17.91],PORCELAIN,MAT,56)
	lathe(p,[78.98,17.91,79.71,17.91,80.,17.64,80.,15.61,79.7,15.38,77.,15.28],IRON,MAT,56)
	lathe(p,[77.,15.28,67.,14.56,64.,.001],Color("223936"),MAT,56)
	lathe(p,[81.08,17.35,81.22,17.35,81.22,17.22,81.08,17.22],STEEL,STEELWORK,56)
	for k in 24:
		var a:=k*TAU/24.
		var edge:=p+Vector3(cos(a)*17.31,80.,sin(a)*17.31)
		_box(edge+Vector3.UP*.55,Vector3(.15,1.1,.15),STEEL,STEELWORK)
		if k%3==0:lathe(edge,[1.08,.5,1.82,.5,2.,.29,2.,.001],RED,BEACON,8)

func _turbine_hall(side:float)->void:
	var stack:=Vector3(66*side,7.,22.)
	var levels:=[0.,29.,32.3,36.,39.3,43.,46.3,48.]
	for n in levels.size()-1:
		var a:float=levels[n]
		var b:float=levels[n+1]
		lathe(stack,[a,3.4-a*1.4/48.,b,3.4-b*1.4/48.],PAPRIKA if n%2 else PORCELAIN,CASTING,24)
	lathe(stack,[48,2.,50,2.4,52,2.3,52,1.88,46,1.77],IRON,MAT,24)
	lathe(stack,[52.,2.3,52.49,2.3],RED,BEACON,24)
	for y in [15.,28.,46.]:
		lathe(stack+Vector3.UP*y,[.0,2.,.32,3.73,.63,3.73,.64,2.],IRON,MAT,24)
	for n in 4:
		var c:=Vector3((13.5+n*14.)*side,15.,32.)
		_box(c,Vector3(13.73,16.,24.),[TEAL,STEEL,IRON,PORCELAIN][n],CASTING)
		_box(c+Vector3.UP*8.,Vector3(14.,.88,24.34),IRON)
		_box(c+Vector3.UP*5.78,Vector3(14.,.32,25.22),STEEL,STEELWORK)
		for floor_n in 2:
			var bay:=c+Vector3(0,6.96-floor_n*4.75,12.05)
			_box(bay,Vector3(13.44,1.96,.41),Color("2e4151"))
			for i in 8:
				var lit:=posmod(i/2+floor_n+n*3+int(side),5)
				_box(bay+Vector3((i-3.5)*1.58,0,.26),Vector3(1.23,1.49,.24),[GOLD,Color("a4ced4"),DEEP,Color("375575"),DARK][lit],LAMP if lit<2 else MAT)
		_box(c+Vector3(0,-3.41,12.09),Vector3(8.15,7.65,.375),CHARCOAL)
		for slot in 7:_box(c+Vector3(0,-6.58+slot*.994,12.38),Vector3(7.24,.87,.28),STEEL if slot else PAPRIKA,MAT)
		_box(c+Vector3(0,.53,12.48),Vector3(9.73,.362,1.98),IRON)
		_box(c+Vector3(0,.327,12.93),Vector3(4.27,.162,.35),WHITE,LAMP)
		if n>1:
			_box(c+Vector3(0,9.54,0),Vector3(8.2,2.71,9.31),STEEL,CASTING)
			_box(c+Vector3(0,11.,0),Vector3(8.42,.39,9.53),IRON,MAT)
			for slot in 4:_box(c+Vector3(0,9.+slot*.415,4.72),Vector3(6.94,.31,.29),JET,MAT)
	_bar(Vector3(side*58,10.,-11.),Vector3(side*58,10.,34.),1.6,TEAL)

func _containment()->void:
	var dome:=Vector3(0,7,21)
	lathe(dome,[0.,18.,22.,18.],PORCELAIN,CASTING,48)
	var dome_rows:=[]
	for i in 13:
		var a:=PI*i/24.
		dome_rows.append_array([22.+sin(a)*15.,maxf(.001,cos(a)*18.)])
	lathe(dome,dome_rows,STEEL,MAT,48)
	lathe(dome,[21.26,18.,21.39,18.63,22.4,18.63,22.55,17.91],TEAL,MAT,48)
	for n in 16:
		var a:=n*TAU/16.
		var path:=[]
		var radii:=[]
		for k in 9:
			var t:=k*PI/18.
			path.append(dome+Vector3(cos(a)*18.12*cos(t),22.+15.09*sin(t),sin(a)*18.12*cos(t)))
			radii.append(.121)
		sweep(path,radii,IRON,0.,MAT,5)
	lathe(dome,[36.61,3.23,37.81,3.23,37.85,.002],IRON,MAT,18)
	_bar(dome+Vector3.UP*37.,dome+Vector3.UP*43.3,.213,STEEL)
	lathe(dome,[42.85,.437,43.8,.437,43.92,.001],RED,BEACON,8)

func _quay()->void:
	_box(Vector3(0,1,0),Vector3(154,12,108),IRON,BREAKWATER)
	_box(Vector3(0,7,0),Vector3(155,1.55,109),STEEL,CASTING)
	_box(Vector3(0,4.3,0),Vector3(155,1.45,109),PAPRIKA)
	for k in range(-10,11):
		var edge:=Vector3(k*7.5,3.,54.5)
		_box(edge,Vector3(1.73,9.82,1.23),JET,MAT)
		_box(edge+Vector3.UP*4.7,Vector3(2.25,.75,1.52),GOLD)
		if k%3==0:
			_bar(edge+Vector3.UP*5.,edge+Vector3.UP*8.81,.172,STEEL)
			_box(edge+Vector3.UP*8.82,Vector3(.92,.95,.94),WHITE,LAMP)
	_box(Vector3(0,12.6,45.),Vector3(11.27,9.85,1.4),DEEP,MAT)
	_box(Vector3(0,11.42,45.82),Vector3(7.49,7.25,.55),CHARCOAL)
	for side in [-1.,1.]:
		_box(Vector3(side*1.74,11.32,46.12),Vector3(3.28,6.95,.39),TEAL)
		_box(Vector3(side*1.74,12.35,46.35),Vector3(2.66,2.16,.14),ICE,LAMP)
		_bar(Vector3(side*6.14,9.38,43.),Vector3(side*6.14,18.,43.),.71,IRON)

func dock()->void:
	_box(Vector3(0,-1.96,-51.),Vector3(38.,3.88,127.),IRON)
	for i in range(-3,4):
		for j in range(23):
			var at:=Vector3(i*5.42,-.09,9.5-j*5.51)
			_box(at,Vector3(5.386,.18,5.485),Color("726f70").lightened(.016*posmod(i*17-j*39,7)),DECK)
	for side in [-1.,1.]:
		_box(Vector3(18.41*side,.44,-51.),Vector3(1.,1.18,127.),GOLD)
		_box(Vector3(19.1*side,-1.,-51.),Vector3(.71,2.34,128.),IRON)
		_box(Vector3(16.55*side,.006,-51.),Vector3(.17,.012,125.),WHITE)
		for n in range(40):
			var p:=Vector3(18.41*side,.501,10.41-n*3.145)
			_box(p,Vector3(1.03,1.103,1.79),CHARCOAL)
			if n%3==0:
				cap(p+Vector3(0,.56,0),.292,.235,RED,LAMP,12)
				cap(p+Vector3(side*.69,-5.,0),.75,4.91,IRON,MAT,12)
			if n%6==0:
				var q:=p+Vector3(0,8.,0)
				_bar(p,q,.089,STEEL)
				_bar(q,q-Vector3.RIGHT*side*1.56,.077,STEEL)
				_box(q-Vector3.RIGHT*side*1.56,Vector3(1.47,.264,1.05),GRAY)
				_box(q-Vector3(side*1.56,.145,0),Vector3(1.309,.063,.912),WHITE,LAMP)
		for n in 28:
			_box(Vector3(side*7.9,.006,8.-n*4.23),Vector3(.164,.012,2.532),WHITE)
		for n in 5:
			var p:=Vector3(14.32*side,1.74,-21.*n)
			_box(p,Vector3(3.11,3.459,8.),PAPRIKA if n%2 else TEAL)
			for i in 18:
				_box(p+Vector3(-side*1.59,0,(i-8.5)*.427),Vector3(.121,3.21,.271),DEEP if n%2==0 else COCOA)
			for k in [-1.,1.]:
				_box(p+Vector3(k*1.36,0,4.033),Vector3(.107,3.44,.13),STEEL,STEELWORK)
				_box(p+Vector3(k*.45,0,4.039),Vector3(.056,3.3,.094),STEEL,STEELWORK)
	_box(Vector3(0,.6,-113.5),Vector3(37.,1.5,1.5),PAPRIKA)

func tractor()->void:
	_box(Vector3(0,1.027,0),Vector3(2.81,.776,4.22),DEEP,STEELWORK)
	_box(Vector3(0,1.47,0),Vector3(3.42,.365,4.76),TEAL)
	for j in [-1.,1.]:
		var x:float=j*1.372
		_box(Vector3(x,.73,0),Vector3(.771,1.05,3.67),CHARCOAL)
		for k in [-1.,1.]:
			_box(Vector3(x,.75+k*.61,.0),Vector3(.869,.174,3.71),JET)
			hub(Vector3(x,.735,k*1.752),.706,JET)
			for i in 16:
				_box(Vector3(x,.75+k*.672,(i-7.5)*.233),Vector3(.894,.109,.116),IRON,STEELWORK)
		for i in 5:
			var p:=Vector3(x,.735,(i-2)*.884)
			for k in 2:
				var radius:=.427 if i in [1,2,3] else .649
				var at:=p+Vector3((.352+k*.04)*j,0,0)
				hub(at,radius if k==0 else radius*.78,IRON if k==0 else TEAL)
			hub(p+Vector3(j*.436,0,0),.163,GILT)
		_box(Vector3(x,1.584,.211),Vector3(.739,.355,2.577),GILT,STEELWORK)
		for n in 4:
			_box(Vector3(x,1.66,.411+n*.407),Vector3(.781,.372,.36),TEAL)
		_box(Vector3(x,1.451,-2.392),Vector3(.608,.231,.145),WHITE,LAMP)
		_box(Vector3(x,1.451,2.392),Vector3(.608,.171,.145),RED,LAMP)
		for n in 7:_box(Vector3(j*.417,1.68,1.521+.109*n),Vector3(.733,.065,.033),DARK)
		var stack:=Vector3(j*1.239,1.651,1.988)
		lathe(stack,[.0,.19,.42,.18,.56,.249,.638,.249,.674,.222,.658,.164,.527,.165],STEEL,STEELWORK,18)
		cap(stack+Vector3.UP*.54,.195,.032,CHARCOAL)
	lathe(Vector3.UP*1.56,[0,1.16,.14,1.31,.255,1.31,.314,1.177,.695,1.073,.813,.703,.816,0],TEAL,MAT,14)
	cap(Vector3.UP*2.319,.774,.211,DEEP,STEELWORK,14)
	cap(Vector3.UP*2.53,.617,.138,GOLD,STEELWORK,20)
	cap(Vector3.UP*2.66,.53,.089,TEAL,MAT,20)
	# A giant brass tuba for a turret.
	lathe(Vector3(0,2.122,-.779),[0,.244,.48,.246,.547,.34,.662,.34,.76,.246,1.47,.196,1.68,.263,1.89,.42,2.03,.674,2.09,.702,2.15,.664,2.12,.581,1.98,.496,1.86,.312,1.65,.184,1.26,.137],GILT,STEELWORK,32,-PI*.5)
	for k in 3:
		cap(Vector3(.264,2.011,-1.65-k*.207),.076,.447,GILT,STEELWORK,12)
		cap(Vector3(.264,2.49,-1.65-k*.207),.086,.061,WHITE,MAT,14)
	_bar(Vector3(-.765,1.636,1.545),Vector3(-.864,3.373,1.77),.021,CHARCOAL)
	_box(Vector3(-1.176,3.201,1.737),Vector3(.624,.351,.033),LIME)
	_box(Vector3(0,1.114,2.21),Vector3(1.137,.349,.21),CHARCOAL)
	cap(Vector3(0,2.743,0),.15,.15,AMBER,LAMP,16)

func hub(p:Vector3,r:float,c:Color)->void:
	shape([[0,.001,.001,0],[.0,r,r,0],[.045,r,r,0],[.06,.811*r,.811*r,0],[.061,.001,.001,0]],c,STEELWORK,0.,20,Transform3D(Basis(Vector3.BACK,-signf(p.x)*PI*.5),p))

func can()->void:
	cap(Vector3.ZERO,.918,2.32,RED,MAT,36)
	for y in [.01,2.26]:
		cap(Vector3.UP*y,.967,.104,STEEL,STEELWORK,36)
		cap(Vector3.UP*2.363,.81,.024,GILT,STEELWORK,36)
	for y in [.36,1.916]:cap(Vector3.UP*y,.924,.15,WHITE,MAT,36)
	cap(Vector3(0,1.213,.86),.699,.109,GOLD,MAT,36,PI*.5)
	oval(Vector3(0,1.24,.971),Vector3(.338,.517,.11),COCOA,.0,.619,MAT,18)
	for j in [-1.,1.]:oval(Vector3(j*.143,1.331,1.073),Vector3(.051,.084,.021),WHITE,.0,.0,MAT)
	_bar(Vector3(-.15,1.083,1.066),Vector3(.151,1.117,1.066),.024,GOLD)
	for i in range(18):
		var a:=i*TAU/18.
		var b:=(i+.82)*TAU/18.
		_bar(Vector3(cos(a)*2.94,.058,sin(a)*2.94),Vector3(cos(b)*2.94,.058,sin(b)*2.94),.067,LIME,LAMP)

func annex(intact_roof:bool)->void:
	_box(Vector3(0,1.534,0),Vector3(4.6,3.068,9.),Color("a44031"),BRICK)
	for side in [-1.,1.]:
		_box(Vector3(0,1.732,side*4.513),Vector3(3.983,2.146,.124),IRON)
		for i in 5:
			_box(Vector3((i-2)*.757,1.715,side*4.59),Vector3(.657,1.869,.086),Color("53717a") if i%3 else Color("efb568"),STEELWORK if i%3 else LAMP)
		_box(Vector3(0,.663,side*4.612),Vector3(4.16,.178,.45),STEEL,MAT)
		for n in 3:
			var p:=Vector3(side*2.32,1.733,(n-1)*3.)
			_box(p,Vector3(.21,1.875,2.283),DEEP,STEELWORK)
			_box(p+Vector3(.091*side,0,0),Vector3(.077,1.723,.138),STEEL)
			_box(p+Vector3(.091*side,0,0),Vector3(.077,.138,2.274),STEEL)
	_box(Vector3(0,2.991,0),Vector3(4.73,.176,9.3),STEEL)
	if intact_roof:
		_box(Vector3(0,3.28,0),Vector3(4.95,.441,9.64),IRON)
		_box(Vector3(0,3.53,0),Vector3(4.99,.117,9.68),WHITE)
		_box(Vector3(0,4.231,0),Vector3(2.21,1.55,3.66),STEEL,STEELWORK)
		for j in 10:_box(Vector3(0,3.765+j*.103,1.844),Vector3(1.95,.07,.067),GRAY)
