extends "res://scripts/venue_mesh.gd"

# The cook's end of the counter. Dimensions in metres. The tiles and
# polished metal use different treatments of the same shared grain map.
const FINISH:=preload("res://scripts/galley.gdshader")
const IRON:=Color("24232d")
const GOLD:=Color("e6ab5b")
const IVORY:=Color("ffeccc")
const RED:=Color("b32326")
const BRASS:=Color("b07133")
const TIN:=Color("9da7b4")
const SPOON:=Color("d9d1bd")
const TIDE:=Color("115454")
const TIMBER:=Color("904831")
const GAP:=.52
const HEIGHT:=.94
enum { TILE=4, COUNTER, BOARD, WOOD, FIRE, BEAN, LID, TRIM, CROCK, SPILL, CLOTH }
const COLORS:=[Color("e33222"),Color("12a59f"),Color("ffc02e")]

func _lathe(pos:Vector3,profile:Array,tint:Color,kind:int=MAT,segments:=24,angle:=0.)->void:
	var rows:=[]
	for row:Vector2 in profile:rows.append([row.x,row.y,row.y,0.])
	shape(rows,tint,kind,0.,segments,Transform3D(Basis(Vector3.RIGHT,angle),pos))

func _can(p:Vector3,h:float,r:float,tint:Color,kind:int=PADDING)->void:
	_lathe(p,[Vector2(0.,r*.95),Vector2(.003,r),Vector2(h-.003,r),Vector2(h,r*.95),Vector2(h,.0001)],tint,kind)

func _range()->void:
	_box(Vector3(0,.778,-.153),Vector3(2.82,.23,.934),TIN,COUNTER)
	_box(Vector3(0,.824,.312),Vector3(1.61,.126,.042),IRON,STEELWORK)
	_box(Vector3(0,.884,.303),Vector3(1.65,.024,.077),SPOON,STEELWORK)
	for k in 3:
		var p:=Vector3((k-1)*GAP,.893,0)
		_box(p+Vector3.UP*.006,Vector3(.489,.012,.481),IRON,MAT)
		_can(p,.022,.149,TIN,STEELWORK)
		_can(p,.028,.137,IRON,MAT)
		_can(p,.029,.116,TIN,STEELWORK)
		for spoke in 8:
			var facing:=Basis(Vector3.UP,spoke*TAU/8.)
			var step:=facing.z
			_bar(p+step*.117+Vector3.UP*.037,p+step*(.219 if spoke%2==0 else .28)+Vector3.UP*.037,.011,IRON,MAT)
		for side:float in [-1.,1.]:
			for stop:float in [-1.,1.]:
				_bar(p+Vector3(.229*side,.018,.22*stop),p+Vector3(-.229*side,.018,.22*stop),.009,IRON,MAT)
				_bar(p+Vector3(.22*side,.018,.229*stop),p+Vector3(.22*side,.018,-.229*stop),.009,IRON,MAT)
		var dial:=p+Vector3(0,-.063,.352)
		_lathe(dial,[Vector2(-.021,.053),Vector2(.0,.055),Vector2(.008,.046),Vector2(.011,.001)],SPOON,STEELWORK,32,PI*.5)
		_lathe(dial,[Vector2(.009,.045),Vector2(.032,.043),Vector2(.036,.04),Vector2(.036,.001)],IRON,PADDING,32,PI*.5)
		_box(dial+Vector3(0,.025,.038),Vector3(.006,.021,.004),IVORY,MAT)
		for side:float in [-1.,1.]:
			for slot in 10:
				_box(dial+Vector3(side*(.12+slot*.011),0,-.017),Vector3(.0055,.061,.004),Color("12131b"),MAT)

func _bottle(p:Vector3,h:float,pigment:Color,cap:Color)->void:
	_lathe(p,[Vector2(0,.033),Vector2(.006,.04),Vector2(h*.66,.039),Vector2(h*.709,.037),
		Vector2(h*.764,.021),Vector2(h*.81,.018),Vector2(h*.89,.019)],pigment,PADDING)
	_lathe(p,[Vector2(.033,.04),Vector2(h*.366,.0396)],IVORY,MAT)
	_lathe(p,[Vector2(h*.408,.0396),Vector2(h*.49,.0398)],GOLD,STEELWORK)
	_lathe(p,[Vector2(h*.836,.021),Vector2(h*.9,.022),Vector2(h*.91,.011),Vector2(h,.004)],cap,PADDING)

func _pepper(p:Vector3,h:float,c:Color)->void:
	_lathe(p,[Vector2(0,.038),Vector2(.009,.042),Vector2(.018,.034),Vector2(.024,.04),
		Vector2(.031,.039),Vector2(h*.31,.04),Vector2(h*.52,.031),Vector2(h*.68,.026),
		Vector2(h*.722,.029),Vector2(h*.74,.039),Vector2(h*.788,.04),Vector2(h*.81,.021)],c,WOOD)
	oval(p+Vector3.UP*h*.89,Vector3(.045,.041,.045),c,0.,0.,WOOD,24)
	_can(p+Vector3.UP*(h*.89+.036),.014,.012,SPOON,STEELWORK)

func _bell(p:Vector3)->void:
	_can(p,.018,.084,IRON)
	_lathe(p,[Vector2(.018,.066),Vector2(.027,.077),Vector2(.039,.076),Vector2(.06,.072),
		Vector2(.078,.06),Vector2(.091,.039),Vector2(.097,.01)],GOLD,STEELWORK,36)
	_can(p+Vector3.UP*.096,.02,.008,IRON)
	_can(p+Vector3.UP*.115,.011,.024,SPOON,STEELWORK)

func _plates(p:Vector3,count:int)->void:
	for i in count:
		var at:=p+Vector3(.004*cos(i*7.),i*.017,.003*sin(i*4.))
		_lathe(at,[Vector2(0.,.063),Vector2(.008,.081),Vector2(.026,.128),Vector2(.033,.13),Vector2(.036,.127),Vector2(.03,.114),Vector2(.014,.077),Vector2(.014,.001)],IVORY,PADDING,32)
		_lathe(at,[Vector2(.029,.13),Vector2(.033,.131)],TIDE,PADDING,32)

func _stack(p:Vector3,ink:Color)->void:
	for j in 2:
		var q:=p+Vector3.UP*(.12*j)
		_can(q,.121,.049,ink)
		for h:float in [.0,.115]:
			_can(q+Vector3.UP*h,.006,.05,GOLD,STEELWORK)
		_lathe(q,[Vector2(.036,.0495),Vector2(.078,.0495)],IVORY,MAT)
		_sign(host,"BEANS",q+Vector3(0,.057,.051),.02,.061,RED)

var host:Node3D
func _diner()->void:
	_box(Vector3(0,1.22,-.663),Vector3(3.6,1.4,.068),IVORY,TILE)
	_box(Vector3(0,.977,-.61),Vector3(3.1,.168,.036),TIN,STEELWORK)
	_box(Vector3(0,1.046,-.586),Vector3(3.1,.018,.023),IRON,MAT)
	_box(Vector3(0,1.104,-.59),Vector3(3.1,.046,.223),TIMBER,WOOD)
	_box(Vector3(0,1.096,-.468),Vector3(3.1,.013,.024),GOLD,STEELWORK)
	_box(Vector3(0,1.09,-.486),Vector3(3.1,.01,.009),Color("fff7c0"),LAMP)
	_box(Vector3(0,1.403,-.585),Vector3(.921,.363,.049),TIMBER,WOOD)
	_box(Vector3(0,1.403,-.56),Vector3(.894,.344,.022),GOLD,STEELWORK)
	_box(Vector3(0,1.403,-.547),Vector3(.875,.325,.012),Color("133238"),BOARD)
	_sign(host,"THE DUTCH OVEN",Vector3(0,1.388,-.535),.138,.72,IVORY)
	_sign(host,"HOT MEALS    /    SERVED UNDER THE COVERS",Vector3(0,1.297,-.533),.028,.68,Color("ffbd67"))
	for s:float in [-1.,1.]:
		_box(Vector3(s*.404,1.407,-.538),Vector3(.001,.28,.002),GOLD,MAT)
		for i in 3:
			_box(Vector3(s*.384,1.384-i*.023,-.536),Vector3(.034-.008*i,.006,.003),GOLD,MAT)
		for j in 4:
			var c:=Vector3(s*(.579+.179*j),1.596,-.529)
			var metal:=Color("ce6d3d") if j%2==0 else TIN
			_bar(c,c-Vector3.UP*.153,.013,IRON)
			_bar(c-Vector3.UP*.153,c-Vector3.UP*.21,.007,metal)
			_lathe(c-Vector3.UP*.229,[Vector2(-.058,.076),Vector2(-.018,.073),
				Vector2(.0,.061),Vector2(.003,.05),Vector2(.003,.001)],metal,STEELWORK,32,PI*.5)
			_lathe(c-Vector3.UP*.229,[Vector2(.002,.054),Vector2(.005,.053),Vector2(.005,.05)],TIN,STEELWORK,32,PI*.5)
	_plates(Vector3(-.708,.894,-.35),6)
	_plates(Vector3(.856,.894,-.411),3)
	_pepper(Vector3(.57,.894,-.369),.274,Color("54231a"))
	_pepper(Vector3(.466,.894,-.418),.237,Color("cf813f"))
	_bell(Vector3(.843,.894,-.199))
	for i in 5:
		_stack(Vector3(.816+.104*i,1.129,-.552),RED if i%2 else TIDE)
		_bottle(Vector3(-.941+.101*i,1.129,-.536),.24-.028*(i%3),[RED,GOLD,TIDE][i%3],IVORY)
	for i in 3:
		_bottle(Vector3(-.96+.108*i,.895,-.11),.241-.012*i,[TIDE,RED,GOLD][i],RED)
	for j in 2:
		var p:=Vector3(.578+.123*j,1.129,-.534)
		_lathe(p,[Vector2(.0,.041),Vector2(.022,.046),Vector2(.094,.052),Vector2(.099,.049),Vector2(.005,.037)],RED if j==1 else IVORY,PADDING)
		curve([p+Vector3(.046,.02,0),p+Vector3(.076,.029,0),p+Vector3(.078,.069,0),p+Vector3(.047,.077,0)],[.007,.008,.008,.007],IVORY,0.,PADDING,9)
	_bar(Vector3(-1.3,1.585,-.553),Vector3(1.3,1.585,-.553),.012,GOLD)

func _kettle()->ArrayMesh:
	# Reuse the actual casting on the shopfront, separating paint
	# from the brass and adding the contents and gas ring.
	var pot:=preload("res://scripts/casserole.gd").new()
	var form:=pot.pot(.35,false)
	form.free()
	positions=pot.positions
	normals=pot.normals
	styles=pot.styles
	radial=pot.radial
	triangles=pot.triangles
	colors=pot.colors
	for i in positions.size():
		positions[i]*=.35
		var tag:=int(styles[i].x)
		styles[i]=Vector2([CROCK,MAT,STEELWORK,LID,TRIM][tag],.0)
	_can(Vector3.UP*.102,.016,.151,Color("933119"),PADDING)
	var pool:=RandomNumberGenerator.new()
	pool.seed=6147
	for j in 136:
		var t:=j*2.39996
		var p:=Vector3(cos(t),0,sin(t))*.143*sqrt(j/136.)+Vector3.UP*pool.randf_range(.119,.133)
		var dye:Color=[Color("ffac44"),Color("fa852d"),Color("cd3f1d"),Color("f56427")][j%4]
		oval(p,Vector3(.014,.008,.009),dye,0.,t,BEAN,8)
		if j%6==0:
			var start:=positions.size()
			oval(p,Vector3(.013,.008,.011),dye,0.,t,SPILL,9)
			for i in range(start,positions.size()):styles[i].y=t
	for i in 52:
		var angle:=i*TAU/52.
		var ring:=Vector3(cos(angle),0,sin(angle))
		var point:=ring*.133-Vector3.UP*.024
		var start:=positions.size()
		shape([[.0,.006,.006,.0],[.015,.008,.008,.0],[.028,.004,.004,.0],[.048,.001,.001,0.]],Color("26c9ff"),FIRE,angle,6,Transform3D(Basis.IDENTITY,point))
		for j in range(start,positions.size()):positions[j]+=ring*(positions[j].y+.024)*.81
	return bake()

static func finish()->ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=FINISH
	m.set_shader_parameter("grain",preload("res://scripts/material_grain.gd").grain())
	return m

func install(parent:Node3D)->void:
	host=parent
	_range()
	_diner()
	attach(parent,finish())
	host=null
