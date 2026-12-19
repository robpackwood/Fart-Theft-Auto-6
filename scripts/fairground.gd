extends "res://scripts/counter_fittings.gd"

const NAVY:=Color("162349")
const BERRY:=Color("e52058")
const PURPLE:=Color("60388c")
const STRAW:=Color("ffe199")
const BUTTER:=Color("ffca39")
const TEAL:=Color("078574")
const SAUCE:=Color("b83223")
const BUBBLE:=Color("2fa6e2")
const DYES:=[BERRY,TEAL,Color("db5c13"),BUBBLE,PURPLE,Color("1b5a87")]
const NAMES:=["GUT BUSTERS","THE BIG DIP","BUN RUN","SODA PRESSING","CORN FUSION","BEAN ME UP"]
const DISH:=["CHILI","QUESO","CHILI DOGS","FIZZY POP","SWEET CORN","BAKED BEANS"]
const FLAG:=14
const BOARD:=12
const DECK:=Color("985f3e")

static func loc(i:int)->Vector3:
	return Vector3(-6.61 if i<3 else 6.61,.0,5.891-5.58*(i%3))

func _bulb(p:Vector3,r:float,c:Color)->void:
	oval(p,Vector3.ONE*r,c,.0,.0,LAMP,7)

func _flag(p:Vector3,q:Vector3,dip:float,dye:Color)->void:
	var a:=positions.size()
	var lower:=p.lerp(q,.5)+Vector3.DOWN*dip
	_face(p,q,lower+Vector3.RIGHT*.012,lower-Vector3.RIGHT*.012,dye,FLAG)
	for k in [2,3]:radial[a+k].y=1.

func garland(p:Vector3,q:Vector3,sag:float,count:int,id:int)->void:
	var points:=[]
	var radii:=[]
	for i in count+1:
		var t:=float(i)/count
		var a:=p.lerp(q,t)+Vector3.DOWN*(sag*4.*t*(1.-t))
		points.append(a)
		radii.append(.0125)
		if i>0 and i<count:
			var col:Color=DYES[posmod(i*7+id*3,DYES.size())]
			if i%2:
				var half:=(q-p).normalized()*.234
				_flag(a-half,a+half,.481,col)
			else:
				_bar(a,a+Vector3.DOWN*.129,.024,JET)
				_bulb(a+Vector3.DOWN*.151,.081,BUTTER if i%3 else CHALK)
	sweep(points,radii,NAVY,.0,STEELWORK,6)

func avenue()->void:
	_box(Vector3(0,.004,.768),Vector3(15.35,.094,23.31),DECK,BOARD)
	for side:float in [-1.,1.]:
		for j in 8:
			var bolt_at:=Vector3(4.127*side,.055,10.103-j*2.741)
			_box(bolt_at,Vector3(.142,.012,1.916),CHALK,MAT)
		for j in 4:
			var p:=Vector3(side*4.46,0,9.4-j*5.856)
			cap(p,.146,.42,NAVY,MAT,12)
			_bar(p,p+Vector3.UP*5.49,.062,STEEL)
			_bulb(p+Vector3.UP*5.51,.142,BUTTER)
			for k in 6:cap(p+Vector3.UP*(.45+k*.295),.073,.126,BERRY,MAT,10)
			if j<3:garland(p+Vector3.UP*5.3,p+Vector3.UP*5.3+Vector3.FORWARD*5.856,.59,11,j)
			if side<0.:garland(p+Vector3.UP*5.265,p+Vector3.UP*5.265+Vector3.RIGHT*8.92,.94,17,j)
		for z in [-8.032,-2.056,3.543,9.037]:
			var b:=Vector3(side*5.98,.068,z)
			for j in 3:
				var tilt:=.57*(j-1)
				var p:=b+Vector3(tilt,2.484+(.49 if j==1 else .0),.33*cos(j*3.1))
				_bar(b+Vector3.UP*.54,p,.0079,CHALK)
				oval(p,Vector3(.303,.389,.31),[BUBBLE,BERRY,BUTTER][j],.0,-tilt*.43,MAT,14)
			lathe(b,[.0,.27,.618,.346,.694,.371],TEAL,MAT,12)
			cap(b+Vector3.UP*.624,.365,.061,NAVY,MAT,14)
	for k in 3:
		var end:=Vector3(0,.059,11.42-.53*k)
		_bar(end+Vector3.LEFT*1.146,end+Vector3(.0,0,-.271),.042,BUTTER,MAT)
		_bar(end+Vector3.RIGHT*1.146,end+Vector3(.0,0,-.271),.042,BUTTER,MAT)

# Keep the centre lane wide enough for a direct walk through the arch.
const POSTS:=[.795,2.385]
func barriers()->void:
	for side:float in [-1.,1.]:
		for x:float in POSTS:
			var p:=Vector3(side*x,.046,.0)
			cap(p,.205,.091,NAVY,STEELWORK,14)
			cap(p,.142,.937,BUTTER,MAT,14)
			for y in [.146,.635,.779]:cap(p+Vector3.UP*y,.149,.076,NAVY,MAT,14)
			cap(p+Vector3.UP*.935,.152,.048,STEEL,STEELWORK,14)
			oval(p+Vector3.UP*.978,Vector3(.141,.063,.141),CHALK,.0,.0,LAMP,12)
		for z in [-1.532,-21.149]:
			var base:=Vector3(side*5.68,.063,z)
			for f:float in [-1.,1.]:
				var foot:=base+Vector3.FORWARD*(f*1.051)
				_box(foot,Vector3(.528,.081,.234),NAVY,MAT)
				_bar(foot,foot+Vector3.UP*1.095,.058,STEEL)
			for y:float in [.194,1.072]:
				var line:=base+Vector3.UP*y
				_bar(line+Vector3.FORWARD*1.08,line+Vector3.BACK*1.08,.049,BUTTER,MAT)
			for k in range(-4,5):
				var rod:=base+Vector3.BACK*(k*.21)
				_bar(rod+Vector3.UP*.187,rod+Vector3.UP*1.067,.025,STEEL)
			_box(base+Vector3.UP*.784,Vector3(.088,.34,1.85),NAVY,MAT)
			for k in range(-3,4):
				var pos:=base+Vector3(.0,.631,k*.245)
				_bar(pos,pos+Vector3(.0,.302,.149),.065,BUTTER,MAT)

func entrance()->void:
	barriers()
	for sign_x:float in [-1.,1.]:
		var p:=Vector3(3.831*sign_x,.0,.0)
		_box(p+Vector3.UP*.263,Vector3(.885,.526,.779),NAVY,MAT)
		_box(p+Vector3.UP*.539,Vector3(.903,.093,.794),BUTTER,MAT)
		for offset:float in [-1.,1.]:
			_bar(p+Vector3(.268*offset,.45,0),p+Vector3(.268*offset,4.012,0),.063,STEEL)
		for i in 10:
			var foot:=p+Vector3(.268*(1. if i%2 else -1.),.594+.323*i,0)
			_bar(foot,foot+Vector3(-2.*(foot.x-p.x),.323,.0),.036,STEEL)
		for i in 7:
			var ray:=Vector3.RIGHT.rotated(Vector3.BACK,.392*i+.389)
			var at:=p+Vector3.UP*4.383
			_bar(at+ray*.55,at+ray*1.072,.059,BERRY,MAT)
			_bulb(at+ray*1.114,.085,BUTTER)
	for z:float in [-1.,1.]:
		_box(Vector3(0,4.117,.111*z),Vector3(8.618,1.143,.18),BUTTER,MAT)
		_box(Vector3(0,4.117,.182*z),Vector3(8.419,.988,.062),NAVY,MAT)
		_box(Vector3(0,3.311,.092*z),Vector3(5.644,.413,.09),BERRY,MAT)
		for j in range(-16,17):
			for s:float in [-1.,1.]:
				_bulb(Vector3(j*.251,4.117+s*.502,.225*z),.045,CHALK if j%2 else BUTTER)

func welcome(parent:Node3D)->void:
	_sign(parent,"WIND BREAK",Vector3(0,4.101,.24),.898,7.8,CHALK)
	_sign(parent,"RIVERFRONT   /   STREET FOOD FAIR",Vector3(0,3.315,.16),.308,5.36,CHALK)
	_sign(parent,"THANKS FOR PASSING",Vector3(0,4.101,-.24),.683,7.78,CHALK)
	parent.get_child(-1).rotation.y=PI
	_sign(parent,"PLEASE LEAVE YOUR GAS HERE",Vector3(0,3.315,-.16),.306,5.43,CHALK)
	parent.get_child(-1).rotation.y=PI

func tent(i:int)->void:
	var ink:Color=DYES[i]
	var light:Color=STRAW if i%2 else CHALK
	# Folding steel legs, canopy skirt, counter, panes and floats.
	_box(Vector3(0,.131,0),Vector3(3.776,.195,2.428),NAVY,MAT)
	for x:float in [-1.,1.]:
		for z:float in [-1.,1.]:
			var foot:=Vector3(1.83*x,.081,1.18*z)
			_box(foot+Vector3.UP*.15,Vector3(.214,.325,.214),STEEL)
			_bar(foot,foot+Vector3.UP*2.561,.042,CHROME)
		_box(Vector3(1.847*x,.583,0),Vector3(.11,1.,2.261),ink,MAT)
		_bar(Vector3(1.835*x,1.103,-1.254),Vector3(1.835*x,1.103,1.321),.058,CHROME)
		_bar(Vector3(1.83*x,2.164,1.183),Vector3(.924*x,2.73,1.183),.032,STEEL)
		_box(Vector3(1.639*x,1.809,-.981),Vector3(.329,1.595,.083),ink,PADDING)
		_bulb(Vector3(1.41*x,2.251,.838),.108,AMBER)
		_bar(Vector3(1.41*x,2.251,.838),Vector3(1.41*x,2.67,.838),.023,NAVY)
	for n in 13:
		var w:=3.96/13.
		var x:float=n*w-1.98
		var col:Color=ink if n%2==0 else light
		var peak:=3.38+i%3*.16
		for sign_z:float in [-1.,1.]:
			var a:=Vector3(x,2.687,1.349*sign_z)
			_face(a,a+Vector3.RIGHT*w,Vector3(x+w,peak,0),Vector3(x,peak,0),col,PADDING)
			_box(a+Vector3(w*.5,-.121,0),Vector3(w,.245,.043),col,PADDING)
			for j in 5:
				var t:=float(j)/4.
				var w1:=w*sqrt(maxf(.01,1.-t*t))
				_box(a+Vector3(w*.5,-.235-j*.021,0),Vector3(w1,.026,.042),col,PADDING)
			if sign_z<0.:continue
			_bulb(a+Vector3(w*.5,-.36,.052),.052,BUTTER)
	_box(Vector3(0,1.439,-1.114),Vector3(3.544,2.379,.094),NAVY,MAT)
	_box(Vector3(0,.563,1.136),Vector3(3.74,.928,.246),ink,MAT)
	_box(Vector3(0,.164,1.26),Vector3(3.746,.126,.045),CHROME,STEELWORK)
	_box(Vector3(0,.912,1.27),Vector3(3.746,.068,.045),BUTTER,LAMP)
	_box(Vector3(0,1.059,1.072),Vector3(3.824,.156,.72),WALNUT,WOOD)
	_box(Vector3(0,1.137,1.072),Vector3(3.85,.049,.737),CHROME,STEELWORK)
	_box(Vector3(0,.563,1.274),Vector3(2.211,.463,.05),light,MAT)
	_box(Vector3(0,.563,1.301),Vector3(2.147,.413,.018),NAVY,MAT)
	_box(Vector3(0,2.926,1.114),Vector3(3.313,.593,.131),ink,MAT)
	_box(Vector3(0,2.926,1.181),Vector3(3.206,.503,.036),NAVY,MAT)
	for n in 3:
		_box(Vector3(0,1.023+n*.451,-.851),Vector3(3.581,.064,.457),WALNUT,WOOD)
		for j in 11:
			var at:=Vector3((j-5)*.302,1.055+n*.451,-.817)
			var col:Color=[ink,BUTTER,SAUCE,TEAL][(i+n+j/3)%4]
			var h:=.209+.052*posmod(i+n+j/3,3)
			lathe(at,[.0,.097,h*.77,.097,h*.86,.062,h,.062],col,MAT,9)
			cap(at+Vector3.UP*h,.071,.021,light,STEELWORK,9)
			cap(at+Vector3.UP*.04,.098,.088,light,MAT,9)
	var till:=Vector3(1.42,1.177,1.011)
	_box(till+Vector3.UP*.05,Vector3(.422,.112,.335),STEEL,STEELWORK)
	_box(till+Vector3.UP*.177,Vector3(.29,.197,.088),NAVY,MAT)
	_box(till+Vector3(0,.181,.05),Vector3(.245,.138,.023),TEAL,LAMP)
	for j in 3:
		var at:=Vector3(.585+j*.157,1.162,1.137)
		lathe(at,[.0,.061,.189,.061,.229,.029,.243,.031],[BUTTER,SAUCE,TEAL][j],MAT,13)
		lathe(at+Vector3.UP*.24,[.0,.038,.019,.039,.091,.008],CHALK,MAT,10)
	_food(i)

func _food(i:int)->void:
	var p:=Vector3(-.619,1.162,1.092)
	match i:
		0,1,5:
			for j in 2:
				var dish:=p+Vector3(.689*j-.33,0.,0.)
				lathe(dish,[0.,.215,.197,.287,.223,.288,.232,.243,.029,.212],STEEL,STEELWORK,20)
				cap(dish+Vector3.UP*.215,.247,.008,[SAUCE,BUTTER,COPPER][i%3],MAT,18)
				_bar(dish+Vector3.UP*.19,dish+Vector3(.22,.511,-.041),.022,NAVY)
				for k in 11:
					var at:=dish+Vector3(cos(k*2.4),.0,sin(k*2.4))*sqrt(k+1.)*.057
					oval(at+Vector3.UP*.227,Vector3(.028,.016,.018),MOSS if k%4==0 else COPPER,.0,.0,MAT,7)
		2:
			_box(p+Vector3.UP*.044,Vector3(1.29,.077,.544),NAVY,MAT)
			for j in 7:
				var at:=p+Vector3(.17*(j-3),.112,0.)
				oval(at,Vector3(.077,.062,.187),STRAW,.0,.0,MAT,12)
				oval(at+Vector3.UP*.049,Vector3(.042,.045,.219),SAUCE,.0,.0,MAT,12)
				for k in 4:_bar(at+Vector3(-.021,.094,-.167+k*.083),at+Vector3(.021,.094,-.121+k*.083),.009,BUTTER,MAT)
		3:
			for j in 6:
				var at:=p+Vector3((j-2.5)*.21,.0,.0)
				lathe(at,[.0,.067,.225,.096,.229,.092],BERRY if j%2 else BUBBLE,MAT,14)
				cap(at+Vector3.UP*.223,.099,.021,CHALK,MAT,14)
				_bar(at+Vector3.UP*.226,at+Vector3(.028,.376,.0),.009,RED,MAT)
				cap(at+Vector3.UP*.065,.082,.034,CHALK,MAT,14)
		4:
			_box(p+Vector3.UP*.03,Vector3(1.26,.063,.562),WALNUT,WOOD)
			for j in 8:
				var at:=p+Vector3((j-3.5)*.149,.131,.012)
				oval(at,Vector3(.062,.065,.176),BUTTER,.0,.0,MAT,10)
				for k in 9:cap(at+Vector3.BACK*(k*.03-.127),.071,.018,AMBER,MAT,9,PI*.5)

func header(parent:Node3D,i:int)->void:
	_sign(parent,NAMES[i],Vector3(0,2.923,1.219),.417,2.991,CHALK)
	_sign(parent,DISH[i],Vector3(0,.559,1.334),.298,1.939,CHALK)
	_sign(parent,"$2",Vector3(1.42,1.361,1.093),.107,.211,CHALK)
