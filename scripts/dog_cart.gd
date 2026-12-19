extends "res://scripts/counter_fittings.gd"

const MUSTARD:=Color("ffbd16")
const KETCHUP:=Color("dc3021")
const STRIPE_RED:=Color("d12525")
const BUN:=Color("eb9c48")
const MEAT:=Color("b53d23")
const ENAMEL:=Color("15465a")

func body()->void:
	var p:=Vector3.UP*.706
	_box(p,Vector3(1.485,.677,.773),KETCHUP,MAT)
	_box(p+Vector3.UP*.342,Vector3(1.627,.115,.893),CHROME,STEELWORK)
	_box(p+Vector3.DOWN*.345,Vector3(1.507,.105,.794),CHROME,STEELWORK)
	for s:float in [-1.,1.]:
		_box(p+Vector3(.704*s,0,0),Vector3(.067,.689,.81),CHROME,STEELWORK)
		var sign_at:=p+Vector3(0,0,s*.392)
		_box(sign_at,Vector3(1.159,.499,.033),MUSTARD,MAT)
		_box(sign_at+Vector3.BACK*s*.016,Vector3(1.121,.458,.039),ENAMEL,MAT)
		for k in range(-4,5):
			_box(p+Vector3(.147*k,.244,.403*s),Vector3(.069,.049,.026),CHALK,MAT)
		var at:=Vector3(-.49,.277,.392*s)
		var basis:=PI*.5*s
		cap(at,.282,.094,JET,FOAM,24,basis)
		cap(at+Vector3.BACK*.096*s,.194,.017,STEEL,STEELWORK,24,basis)
		cap(at+Vector3.BACK*.115*s,.141,.023,ENAMEL,MAT,22,basis)
		cap(at+Vector3.BACK*.136*s,.054,.021,STEEL,STEELWORK,16,basis)
		for i in 7:
			var a:=TAU*i/7.
			cap(at+Vector3(.099*cos(a),.099*sin(a),.136*s),.022,.016,CHROME,STEELWORK,7,basis)
		var caster:=Vector3(.534,.117,.296*s)
		cap(caster,.115,.062,JET,FOAM,18,basis)
		_bar(caster+Vector3.BACK*.062*s,caster+Vector3(.067,.261,.062*s),.027,CHROME)
		_bar(p+Vector3(-.594,.225,.322*s),p+Vector3(-1.003,.401,.322*s),.026,STEEL)
	_bar(Vector3(-1.003,1.109,-.329),Vector3(-1.003,1.109,.329),.032,JET)
	# Roller grill, toasted buns, napkin box and a pair of squeeze bottles.
	var grill:=Vector3(-.182,1.133,.048)
	_box(grill,Vector3(.803,.099,.597),JET,MAT)
	for n in 10:
		var a:=grill+Vector3(.367,.055,(n-4.5)*.054)
		_bar(a,a-Vector3.RIGHT*.734,.022,STEEL)
	for i in 3:
		var a:=grill+Vector3(-.199+.203*i,.113,.016)
		oval(a,Vector3(.047,.05,.231),MEAT,.0,.0,MAT,10)
		for j in 5:
			_box(a+Vector3(.0,.051,(j-2)*.067),Vector3(.051,.004,.014),ESPRESSO,MAT)
	for j in 2:
		var at:=Vector3(.588,1.102,-.258+j*.216)
		lathe(at,[0,.076,.241,.075,.28,.042,.292,.04,.299,.018,.371,.006],KETCHUP if j==0 else MUSTARD,MAT,16)
		cap(at+Vector3.UP*.285,.052,.029,WHITE_CAP,MAT,14)
	_box(Vector3(.526,1.246,.227),Vector3(.292,.296,.227),STEEL,STEELWORK)
	_box(Vector3(.526,1.254,.341),Vector3(.213,.162,.019),JET,MAT)
	_box(Vector3(.526,1.272,.36),Vector3(.177,.115,.026),CHALK,PAPER)
	var pole:=Vector3(-.541,1.061,-.393)
	var canopy:=Vector3(-.011,2.988,-.112)
	_bar(pole,pole+Vector3.UP*1.473,.032,CHROME)
	_bar(pole+Vector3.UP*1.473,canopy,.032,CHROME)
	_parasol(canopy)
	# A warm counter sign hanging above the order window.
	var sign_up:=Vector3(.0,1.975,.247)
	_box(sign_up,Vector3(1.387,.335,.082),MUSTARD,MAT)
	_box(sign_up+Vector3.BACK*.038,Vector3(1.334,.284,.045),STRIPE_RED,MAT)
	for side in [-1.,1.]:
		_bar(sign_up+Vector3(.631*side,-.167,.0),Vector3(.631*side,1.087,.247),.018,CHROME)
	dog(Vector3(.0,2.146,.296),1.099)

const WHITE_CAP:=Color("efe0d2")
func dog(at:Vector3,scale:float)->void:
	for offset in [-1.,1.]:
		oval(at+Vector3(0,.046,.058*offset)*scale,Vector3(.326,.081,.067)*scale,BUN,.0,.0,MAT,15)
	oval(at+Vector3.UP*.104*scale,Vector3(.396,.071,.069)*scale,MEAT,.0,.0,MAT,15)
	var pts:=[]
	var radius:=[]
	for j in 19:
		var x:float=(j-9)/9.
		pts.append(at+Vector3(x*.283,.179-.026*x*x,.032*sin(x*14.))*scale)
		radius.append(.012*scale)
	sweep(pts,radius,MUSTARD,.0,MAT,6)

func _parasol(top:Vector3)->void:
	for i in 12:
		var tint:=MUSTARD if i%2==0 else STRIPE_RED
		var a:=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/12.)
		var b:=a.rotated(Vector3.UP,TAU/12.)
		var ta:=top+a*1.245+Vector3.DOWN*.427
		var tb:=top+b*1.245+Vector3.DOWN*.427
		var lo:=Vector3.DOWN*.14
		_face(top+a*.024,ta,tb,top+b*.024,tint,MAT)
		_face(top+b*.024,tb,ta,top+a*.024,tint.darkened(.16),MAT)
		_face(ta,ta+lo,tb+lo,tb,tint,MAT)
		_face(tb,tb+lo,ta+lo,ta,tint.darkened(.16),MAT)
		_bar(ta,top,.012,CHROME)
		_bar(ta+lo,tb+lo,.012,CHALK,MAT)
	cap(top,.083,.078,STEEL,STEELWORK,16)
