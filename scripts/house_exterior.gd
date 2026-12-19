extends "res://scripts/studio_parts.gd"

# The street is local +Z. Split into a complete silhouette and separate
# close joinery so pulling away never removes the walls or windows.
enum { WALL=12, SIDING, PAINTED, SLATE, TILE, BRICK, PANE, LAWN, TIMBER, BUSH, DRIVE, ROOF, GLOW, PLASTER }
const WHITE:=Color("fff3d9")
const INK:=Color("243040")
const SLATS:=Color("92543b")
const BLUE:=Color("285462")
const DUSK:=Color("464753")
const TERRACOTTA:=Color("b84e29")
const SHADE:=Color("46633b")
const PALE:=Color("ebdcc3")
const LANTERN:=Color("ffdc9c")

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
	_box(p+Vector3.UP*1.234,Vector3(1.493,2.282,.088),wood,PAINTED)
	for k in 2:
		_box(p+Vector3(0,.39+k*.443,.049),Vector3(1.256,.346,.036),wood.lightened(.073),PAINTED)
	_box(p+Vector3(0,1.637,.051),Vector3(1.26,1.061,.033),WHITE,PAINTED)
	for s:float in [-1.,1.]:
		for i in 2:_box(p+Vector3(s*.31,1.385+i*.501,.066),Vector3(.568,.454,.018),Color("88a3a7"),PAINTED)
	_box(p+Vector3(.589,1.055,.107),Vector3(.087,.281,.09),GILT,STEELWORK)
	_box(p+Vector3(.537,1.094,.169),Vector3(.211,.055,.068),GILT,STEELWORK)
	_box(p+Vector3(.5,1.094,-.114),Vector3(.266,.06,.134),GILT,STEELWORK)

func details(j:int)->void:
	for s:float in [-1.,1.]:
		_box(Vector3(s*.799,1.267,4.078),Vector3(.106,2.361,.163),WHITE,PAINTED)
		var lantern:=Vector3(1.244*s,2.181,4.125)
		_box(lantern,Vector3(.179,.291,.193),LANTERN,GLOW)
		for k:float in [-1.,1.]:
			_box(lantern+Vector3.UP*k*.148,Vector3(.206,.066,.215),INK,STEELWORK)
			_box(lantern+Vector3(.085*k,0,.095),Vector3(.024,.276,.026),INK,STEELWORK)
		_box(Vector3(s*5.173,1.537,4.09),Vector3(.097,3.071,.097),WHITE,PAINTED)
		var decor:=Color("366268") if j==0 else SLATS
		for floor_id in (2 if j>1 else 1):
			var y:=1.53+floor_id*3.023
			if j==2:
				for n in 7:
					_box(Vector3(4.83*s,y-.844+n*.282,4.098),Vector3(.441,.092,.32),decor,TIMBER)
			else:
				for k:float in [-1.,1.]:
					var x:=s*3.188+k*(1.348 if j==0 else 1.096)
					_box(Vector3(x,y,4.067),Vector3(.413,1.679,.119),decor,TIMBER)
					for n in 11:
						_box(Vector3(x,y-.731+n*.146,4.142),Vector3(.351,.092,.04),decor.lightened(.11),TIMBER)
		if j==3:
			_box(Vector3(2.115*s,3.06,5.292),Vector3(.172,5.996,.186),WHITE,PAINTED)
			for k in 2:
				var h:=.219+k*3.052
				for i in 2:_box(Vector3(3.45*s,h+i*.701,5.292),Vector3(3.062,.082,.141),WHITE,PAINTED)
				for n in 16:_box(Vector3(s*(2.128+n*.177),h+.34,5.292),Vector3(.046,.68,.047),WHITE,PAINTED)
		elif j==1:
			for n in 6:
				_box(Vector3(.323*s+n*.3*s,2.796,4.718),Vector3(.113,.156,1.988),SLATS,TIMBER)
		elif j==0:
			_beam(Vector3(s*1.983,2.071,5.268),Vector3(s*1.466,2.632,5.268),.114,.115,WHITE)
		if j!=3:
			for i in 4:
				var at:=Vector3((2.67+i*.72)*s,.226,4.619+.114*sin(float(i)*4.))
				oval(at,Vector3(.462,.244+.051*cos(i*2.4),.375),SHADE.lightened(.053*i),.0,.0,BUSH,7)
				for n in 3:
					var center:=at+Vector3(.219*sin(n*2.43),.363+.145*sin(n*1.37+i),.209+.18*cos(n*2.81))
					var color:Color=[Color("e44365"),Color("ffb850"),Color("faf2d8")][j]
					for b in 5:
						var a:=b*TAU/5.
						oval(center+Vector3(.034*sin(a),.023*cos(a),.018*cos(a)),Vector3(.03,.023,.021),color,.0,a,PAINTED,4)
	_box(Vector3(.763,2.311,-4.161),Vector3(1.122,.661,.267),Color("737a78"),STEELWORK)
	for n in 9:_box(Vector3(.761,2.11+n*.056,-4.324),Vector3(.986,.029,.101),INK,PAINTED)
	_box(Vector3(0,2.423,4.082),Vector3(1.836,.117,.196),WHITE,PAINTED)
	_box(Vector3(0,.103,4.397),Vector3(1.523,.024,.641),Color("896441"),TIMBER)
	var post:=Vector3(-2.154,.518,5.988)
	_box(post,Vector3(.141,.972,.144),GILT,TIMBER)
	_box(post+Vector3.UP*.612,Vector3(.689,.351,.433),BLUE,PAINTED)
	_box(post+Vector3.UP*.781,Vector3(.724,.067,.487),INK,PAINTED)
	_box(post+Vector3(.359,.76,0),Vector3(.028,.292,.048),RED,PAINTED)
	_box(post+Vector3(.359,.85,.074),Vector3(.026,.105,.158),RED,PAINTED)
