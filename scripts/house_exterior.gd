extends "res://scripts/studio_parts.gd"

# The street is local +Z. Split into a complete silhouette and separate
# close joinery so pulling away never removes the walls or windows.
enum { WALL=12, SIDING, PAINTED, SLATE, TILE, BRICK, PANE, LAWN, TIMBER, BUSH, DRIVE, ROOF, GLOW, PLASTER, REEDED, JOINERY, COIR }
const WHITE:=Color("fff3d9")
const INK:=Color("243040")
const SLATS:=Color("92543b")
const BLUE:=Color("285462")
const DUSK:=Color("464753")
const TERRACOTTA:=Color("b84e29")
const SHADE:=Color("46633b")
const PALE:=Color("ebdcc3")

func shell(j:int,open:bool)->void:
	var span:=3.213 if j<2 else 6.257
	var kind:int=[SIDING,WALL,PLASTER,SIDING][j]
	# Omit the wall behind the door for the inhabited property.
	if open:_walls(span,kind)
	else:
		_box(Vector3(0.,span*.5-.052,-.126),Vector3(10.6,span+.104,7.748),Color.WHITE,kind)
		_box(Vector3(0,span*.5,3.871),Vector3(10.6,span,.257),Color.WHITE,kind)
		entry(Vector3(0,0,4.018),false)
	var curb:=.104 if open else .197
	_box(Vector3(0,curb*.5,0),Vector3(10.666,curb,8.07),Color("a89780"),PAINTED)
	_box(Vector3(0,span-.059,0),Vector3(10.74,.168,8.202),WHITE,PAINTED)
	var stories:=1 if j<2 else 2
	if stories==2:
		_box(Vector3(0,3.147,0),Vector3(10.776,.186,8.152),WHITE if j!=2 else INK,PAINTED)
	for i in stories:
		var h:=1.538+i*3.023
		for s:float in [-1.,1.]:
			_window(Vector3(3.188*s,h,4.018),0,j)
			_window(Vector3(3.188*s,h,-4.017),2,j)
			for l:float in [-1.,1.]:
				_window(Vector3(s*5.318,h,l*1.964),int(2-s),j)
		if i==1:_window(Vector3(0,h,4.021),0,j)
	for s:float in [-1.,1.]:
		for l:float in [-1.,1.]:
			_box(Vector3(5.249*s,span*.5,3.949*l),Vector3(.193,span,.191),WHITE if j!=2 else INK,PAINTED)
	match j:
		0:
			_gable(Vector3(0,span,0),5.66,4.42,2.073,SLATE,DUSK)
			_gable(Vector3(0,2.619,4.93),2.393,.915,.923,SLATE,DUSK)
			_chimney(Vector3(-3.33,3.841,-.985))
		1:
			_hip(span)
			_box(Vector3(0,2.645,4.652),Vector3(4.162,.173,1.69),TERRACOTTA,TILE)
			_box(Vector3(-3.9,1.474,4.05),Vector3(.286,2.93,.27),PALE,PAINTED)
		2:
			_box(Vector3(0,6.391,0),Vector3(11.52,.31,8.96),INK,PAINTED)
			_box(Vector3(0,6.524,0),Vector3(11.56,.084,8.999),WHITE,PAINTED)
			_box(Vector3(-.637,3.123,4.563),Vector3(9.87,.22,1.99),INK,PAINTED)
			_box(Vector3(-.637,3.23,4.563),Vector3(9.944,.071,2.026),WHITE,PAINTED)
			_box(Vector3(1.481,3.242,4.12),Vector3(.382,6.239,.515),SLATS,TIMBER)
		3:
			_gable(Vector3(0,span,0),5.644,4.344,2.11,SLATE,Color("325158"))
			_box(Vector3(0,3.108,4.51),Vector3(10.742,.201,2.016),WHITE,PAINTED)
			_box(Vector3(0,6.094,4.51),Vector3(10.743,.173,2.063),Color("406577"),SLATE)
			_chimney(Vector3(3.747,6.849,-2.3))
	for side:float in [-1.,1.]:
		var height:float=[2.643,2.627,3.131,6.124][j]
		var x:float=[1.962,1.798,2.244,4.963][j]
		_box(Vector3(x*side,height*.5,5.292),Vector3(.207,height,.208),WHITE if j!=2 else SLATS,PAINTED)
		_box(Vector3(x*side,.296,5.292),Vector3(.323,.568,.323),PALE,BRICK if j==0 else PAINTED)
		_box(Vector3(x*side,.602,5.292),Vector3(.355,.071,.355),WHITE,PAINTED)
	_box(Vector3(0,.042,4.953),Vector3(10.666 if j==3 else 4.895,.089,1.904),PALE,DRIVE)
	_box(Vector3(0,.019,0),Vector3(13.53,.021,13.692),Color("79a051"),LAWN)
	_box(Vector3(0,.037,6.265),Vector3(1.865,.023,1.336),PALE,DRIVE)

func _walls(h:float,kind:int)->void:
	_box(Vector3(0,h*.5,-3.955),Vector3(10.6,h,.09),Color.WHITE,kind)
	for s:float in [-1.,1.]:
		_box(Vector3(5.248*s,h*.5,0),Vector3(.104,h,8.),Color.WHITE,kind)
		_box(Vector3(3.023*s,h*.5,3.964),Vector3(4.554,h,.072),Color.WHITE,kind)
	_box(Vector3(0,(h+2.376)*.5,3.964),Vector3(1.503,h-2.376,.072),Color.WHITE,kind)

func _window(p:Vector3,quarter:int,j:int)->void:
	var outward:=Vector3.BACK.rotated(Vector3.UP,quarter*PI*.5)
	var x:=Vector3.RIGHT.rotated(Vector3.UP,quarter*PI*.5)
	var w:float=[1.018,.783,1.334,.766][j]
	var h:=.884 if j==2 else .764
	var frame_color:=INK if j==2 else WHITE
	var u:=Vector3.UP
	var scale_box:=func(length_m:float,high:float,d:float)->Vector3:return Vector3(length_m,high,d) if quarter%2==0 else Vector3(d,high,length_m)
	_box(p,scale_box.call(w*2+.184,h*2+.182,.086),frame_color,PAINTED)
	var f:=p+outward*.048
	_face(f-x*w-u*h,f+x*w-u*h,f+x*w+u*h,f-x*w+u*h,Color.WHITE,PANE)
	radial[-4]=Vector2.ZERO
	radial[-3]=Vector2.RIGHT
	radial[-2]=Vector2.ONE
	radial[-1]=Vector2.DOWN
	# A proud frame casts a reveal around each pane and hides the thin
	# black compression gasket at more oblique angles.
	for edge in [-1.,1.]:
		_box(f+x*(w-.012)*edge+outward*.005,scale_box.call(.026,h*2,.022),INK,PAINTED)
		_box(f+u*(h-.012)*edge+outward*.005,scale_box.call(w*2,.026,.022),INK,PAINTED)
		_box(f+x*(w+.027)*edge+outward*.022,scale_box.call(.066,h*2+.132,.078),frame_color,PAINTED)
		_box(f+u*(h+.031)*edge+outward*.022,scale_box.call(w*2+.053,.07,.078),frame_color,PAINTED)
	_box(p+outward*.096-u*(h+.126),scale_box.call(w*2+.333,.093,.315),frame_color,PAINTED)
	_box(f+outward*.009,scale_box.call(.052,h*2,.054),frame_color,PAINTED)
	if j!=2:_box(f+outward*.01+Vector3.UP*.185,scale_box.call(w*2,.051,.052),frame_color,PAINTED)

func _chimney(p:Vector3)->void:
	_box(p+Vector3.UP*.274,Vector3(.671,1.922,.784),Color("9a5235"),BRICK)
	_box(p+Vector3.UP*1.137,Vector3(.852,.137,.956),WHITE,PAINTED)
	_box(p+Vector3.UP*1.252,Vector3(.693,.116,.799),INK,PAINTED)

func _gable(p:Vector3,w:float,d:float,h:float,kind:int,tone:Color)->void:
	# Timber eaves with a recessed triangle of siding at either end.
	for k:float in [-1.,1.]:
		var ridge:=p+Vector3.UP*h
		var s:=Vector3.RIGHT*k*w
		var end:=Vector3.BACK*d*k
		var out:=Vector3.BACK*(d-.377)*k
		_face(p+s+end,p+s-end,ridge-end,ridge+end,tone,kind)
		var lower:=Vector3.DOWN*.091
		_face(p+s-end+lower,p+s+end+lower,ridge+end+lower,ridge-end+lower,WHITE,PAINTED)
		_face(p+out-s*.937,p+out+s*.937,ridge+out+Vector3.RIGHT*.01*k,ridge+out-Vector3.RIGHT*.01*k,Color.WHITE,SIDING)
		_face(p-s+out,p+s+out,p+s+end,p-s+end,WHITE,PAINTED)
		_box(p+s-Vector3.UP*.064,Vector3(.09,.169,d*2),WHITE,PAINTED)
		for sign_z:float in [-1.,1.]:
			_beam(p+s+end*sign_z,ridge+end*sign_z,.139,.119,WHITE)
	_box(p+Vector3.UP*h,Vector3(.162,.101,d*2+.054),tone,kind)
	if w>3.:
		for side:float in [-1.,1.]:
			var vent:=p+Vector3(.0,1.208,side*(d-.35))
			_box(vent,Vector3(1.04,.555,.076),WHITE,PAINTED)
			_box(vent+Vector3.BACK*.046*side,Vector3(.942,.47,.036),INK,PAINTED)
			for k in 5:_box(vent+Vector3(.0,k*.089-.166,side*.093),Vector3(.96,.052,.085),PALE,PAINTED)

func _beam(a:Vector3,b:Vector3,height:float,depth:float,col:Color)->void:
	var first:=positions.size()
	_box(Vector3.ZERO,Vector3(a.distance_to(b),height,depth),col,PAINTED)
	var axis:=Basis(Vector3.BACK,atan2(b.y-a.y,b.x-a.x))
	for i in range(first,positions.size()):
		positions[i]=axis*positions[i]+(a+b)*.5
		normals[i]=axis*normals[i]

func _hip(h:float)->void:
	var a:=Vector3(0,h,0)
	var ridge:=a+Vector3.UP*1.402
	for s:float in [-1.,1.]:
		var x:=Vector3.RIGHT*s*5.722
		var z:=Vector3.BACK*s*4.474
		var b:=Vector3.RIGHT*2.044*s
		_face(a-x+z,a+x+z,ridge+b,ridge-b,TERRACOTTA,TILE)
		_face(a+x+z,a+x-z,ridge+b-Vector3.BACK*.01*s,ridge+b+Vector3.BACK*.01*s,TERRACOTTA,TILE)
		_box(a+z,Vector3(11.469,.181,.13),TERRACOTTA,TILE)
		_box(a+x,Vector3(.12,.181,8.949),TERRACOTTA,TILE)
		for k:float in [-1.,1.]:_bar(a+x+z*k,ridge+b,.102,TERRACOTTA,TILE)
	_box(a,Vector3(11.42,.078,8.93),WHITE,PAINTED)
	_box(ridge,Vector3(4.241,.143,.18),TERRACOTTA,TILE)

func entry(p:Vector3,hero:bool)->void:
	var wood:=BLUE if not hero else Color("704054")
	_box(p+Vector3.UP*1.234,Vector3(1.493,2.282,.088),wood,JOINERY)
	for k in 2:
		var panel:=p+Vector3(0,.39+k*.412,.048)
		_box(panel,Vector3(1.241,.353,.019),wood.darkened(.28),JOINERY)
		_box(panel+Vector3.BACK*.014,Vector3(1.122,.256,.027),wood.lightened(.047),JOINERY)
		for s in [-1.,1.]:
			_box(panel+Vector3(.615*s,.0,.019),Vector3(.039,.364,.049),wood.lightened(.13),JOINERY)
			_box(panel+Vector3(.0,.166*s,.018),Vector3(1.232,.034,.047),wood.lightened(.093),JOINERY)
	_box(p+Vector3(0,.149,.061),Vector3(1.468,.069,.056),GILT,STEELWORK)
	var glass:=p+Vector3(.0,1.65,.069)
	for side in [-1.,1.]:
		_box(glass+Vector3(.617*side,.0,.0),Vector3(.067,1.117,.086),WHITE,PAINTED)
		_box(glass+Vector3(.0,.532*side,.0),Vector3(1.266,.056,.086),WHITE,PAINTED)
		_box(glass+Vector3(.57*side,.0,.0),Vector3(.022,1.041,.043),INK,PAINTED)
		_box(glass+Vector3(.0,.491*side,.0),Vector3(1.167,.022,.043),INK,PAINTED)
	_box(glass,Vector3(.042,1.022,.063),WHITE,PAINTED)
	_box(glass,Vector3(1.143,.042,.063),WHITE,PAINTED)
	var x:=Vector3.RIGHT*.574
	var y:=Vector3.UP*.499
	_face(glass-x-y,glass+x-y,glass+x+y,glass-x+y,Color.WHITE,REEDED)
	radial[-4]=Vector2.ZERO
	radial[-3]=Vector2.RIGHT
	radial[-2]=Vector2.ONE
	radial[-1]=Vector2.DOWN
	var lock:=p+Vector3(.676,.961,.061)
	for offset:float in [.0,.123]:
		var hub:=lock+Vector3.UP*offset
		cap(hub,.048,.027,GILT,STEELWORK,16,PI*.5)
		cap(hub+Vector3.BACK*.028,.031,.013,ALLOY,STEELWORK,14,PI*.5)
	_box(lock+Vector3(.0,.123,.042),Vector3(.007,.026,.006),INK,MAT)
	_bar(lock,lock+Vector3.BACK*.132,.021,GILT)
	_bar(lock+Vector3.BACK*.126,lock+Vector3(-.178,-.017,.126),.024,GILT)
	oval(lock+Vector3(-.18,-.017,.126),Vector3(.033,.027,.027),GILT,.0,.0,STEELWORK,10)
	_box(p+Vector3(.5,1.094,-.114),Vector3(.266,.06,.134),GILT,STEELWORK)

func details(j:int)->void:
	for s:float in [-1.,1.]:
		_box(Vector3(s*.799,1.267,4.078),Vector3(.106,2.361,.163),WHITE,PAINTED)
		# Blender fittings carry both wall lamps, shutters and balcony rails.
		if j==1:
			for n in 6:
				_box(Vector3(.323*s+n*.3*s,2.796,4.718),Vector3(.113,.156,1.988),SLATS,TIMBER)
		elif j==0:
			_beam(Vector3(s*1.983,2.071,5.268),Vector3(s*1.466,2.632,5.268),.114,.115,WHITE)
		if j!=3:
			_box(Vector3(3.754*s,.041,4.655),Vector3(3.057,.098,1.052),Color("483122"),TIMBER)
			_box(Vector3(3.754*s,.072,5.18),Vector3(3.081,.119,.051),Color("785441"),JOINERY)
			for end in [-1.,1.]:
				_box(Vector3(3.754*s+1.516*end,.072,4.655),Vector3(.048,.119,1.014),Color("785441"),JOINERY)
			var petals:Color=[Color("ed4964"),Color("ffb850"),Color("fff2d8")][j]
			for i in 4:
				_border(Vector3((2.67+i*.72)*s,.089,4.661+.076*sin(i*4.)),petals,i*3.121+s+j)
	_box(Vector3(0,2.423,4.082),Vector3(1.836,.117,.196),WHITE,PAINTED)
	_box(Vector3(0,.103,4.397),Vector3(1.523,.024,.641),Color("503b2e"),COIR)
	_box(Vector3(0,.117,4.397),Vector3(1.425,.008,.553),Color("ab7442"),COIR)
	for k in [-1.,1.]:
		_box(Vector3(.652*k,.122,4.397),Vector3(.018,.004,.434),INK,COIR)
		_box(Vector3(.0,.122,4.397+.215*k),Vector3(1.304,.004,.018),INK,COIR)

# These plants share the near-house mesh. Each shoot connects the flower
# to the root and carries alternately placed leaves with a folded midrib.
func _border(at:Vector3,petals:Color,phase:float)->void:
	for stem in 9:
		var a:=stem*2.4+phase
		var spread:=.277*sqrt((stem+.5)/9.)
		var outward:=Vector3(sin(a),0.,cos(a))
		var root:=at+outward*spread*.45
		var tip:=at+outward*spread+Vector3.UP*(.485+.089*cos(a*2.13)-spread*.42)
		var bloom:=stem%3==0
		if bloom:tip.y+=.114
		sweep([root,tip],[.008,.004],SHADE,.0,BUSH,4)
		for side in 7:
			var t:=.157+side*.122
			var branch:=root.lerp(tip,t)
			var lean:=a+side*2.62
			var axis:=Vector3(sin(lean),.087+.46*t,cos(lean))
			var size:=.178+.035*sin(3.34*lean)-.041*t
			var tint:=SHADE.lerp(Color("97bb46"),.081+.47*t+.12*cos(lean))
			_blade(branch,axis*size,Vector3.UP.cross(axis)*.047,tint,BUSH)
		if not bloom:continue
		var normal:=(outward*.43+Vector3(.0,.74,.64)).normalized()
		var first:=normal.cross(Vector3.RIGHT).normalized()
		for k in 7:
			var axis:=first.rotated(normal,a+k*TAU/7.)
			var edge:=normal.cross(axis)
			var color:=petals.lightened(.157+.124*sin(k*3.7+a))
			_blade(tip,axis*.063+normal*.029,edge*.027,color,PAINTED)
		oval(tip+normal*.013,Vector3(.021,.022,.021),AMBER,.0,.0,PAINTED,5)

func _blade(base:Vector3,axis:Vector3,width:Vector3,tint:Color,finish:int)->void:
	var raised:=Vector3.UP*.031 if finish==BUSH else Vector3.ZERO
	var ridge:=base+axis*.537+raised
	var fold:=width.cross(axis).normalized()*.012
	var tip:=base+axis
	for s:float in [-1.,1.]:
		var rim:=ridge+fold+width*s
		var peak:=tip*.55+rim*.45+axis*.107
		var dye:=tint.darkened(.041-.039*s)
		_face(base,rim,peak,tip,dye,finish)
		_face(tip,peak,rim,base,dye,finish)
