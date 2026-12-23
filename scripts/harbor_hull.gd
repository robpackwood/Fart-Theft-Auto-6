extends "res://scripts/coastal_landmarks.gd"
# Both hulls point along +X. Baked fittings, rails and marker lights share
# the paint surface with the cabin and move in the same frame as the keel.
const ENAMEL:=Color("ffffffeb")
const CHROME:=Color("ccdad6a3")
const TEAK:=Color("bd854fac")
const INK:=Color("192732")
const PORT:=Color("ff47344a")
const STARBOARD:=Color("26dd864a")
const RUBBER:=Color("222936")
var ferry:=false
var half:=6.5
var beam:=1.94
var deck:=1.35

func craft(large:bool)->ArrayMesh:
	ferry=large
	half=10.8 if ferry else 6.5
	beam=2.88 if ferry else 1.94
	deck=1.93 if ferry else 1.35
	_begin()
	_hull()
	if ferry:_saloon()
	else:_launch()
	_equipment()
	return _surface.commit()

func _rim(u:float)->Vector3:
	var flare:=pow(u,4.)*.73+pow(u,11.)*.267
	var transom:=.107*pow(1.-u,5.)
	var shear:=deck+.39*pow(u,3.)+.13*pow(1.-u,7.)
	return Vector3((u*2.-1.)*half,shear,beam*(1.-flare-transom))

func _section(p:Vector3)->Array:
	var nose:=smoothstep(.0,half,p.x)
	var keel:=Vector3(p.x*.943,-.96,p.z*.39)
	var chine:=Vector3(p.x*.976,-.25,p.z*lerpf(.82,.59,nose))
	var lip:=p-Vector3.UP*.058+Vector3.BACK*.016
	var under:=p-Vector3.UP*.116
	return [p,lip,under,p.lerp(chine,.26),p.lerp(chine,.309),p.lerp(chine,.36),p.lerp(chine,.83),chine,keel]

func _hull()->void:
	var ink:=[IVORY,RUBBER,IVORY,ENAMEL,IVORY,ENAMEL,INK,RED]
	var flip:=Vector3(1,1,-1)
	for i in 24:
		var a:=_rim(i/24.)
		var b:=_rim((i+1)/24.)
		_quad(a*flip,b*flip,b,a,IVORY)
		var r:=_section(a)
		var t:=_section(b)
		# Bottom plating and a centerline keel for the diving camera.
		_quad(r[-1],t[-1],t[-1]*flip,r[-1]*flip,INK)
		var shoe:=Vector3(.0,-.129,.0)
		_strut(r[-1]*Vector3(1.,1.,.0)+shoe,t[-1]*Vector3(1.,1.,.0)+shoe,.153,RED)
		for j in ink.size():
			_quad(r[j],t[j],t[j+1],r[j+1],ink[j])
			_quad(t[j]*flip,r[j]*flip,r[j+1]*flip,t[j+1]*flip,ink[j])
			if i==0:_quad(r[j]*flip,r[j],r[j+1],r[j+1]*flip,ink[j])
			if i==23:_quad(t[j],t[j]*flip,t[j+1]*flip,t[j+1],ink[j])
		for s:float in [-1.,1.]:
			var x:=Vector3(1.,1.,s)
			var rise:=Vector3.UP*(.954 if ferry else .643)
			if ferry or i>12:
				_strut(a*x+rise,b*x+rise,.043,CHROME)
				if i%2==0:_strut(a*x,a*x+rise,.049,CHROME)
				if ferry:_strut(a*x+rise*.49,b*x+rise*.49,.032,CHROME)
	# Round ports in the painted topsides.
	for s:float in [-1.,1.]:
		for i in 5:
			var u:=.238+.095*i
			var p:=_rim(u)
			var c:Vector3=_section(p)[5].lerp(_section(p)[6],.27)
			c.z=(c.z+.029)*s
			for j in 12:
				var x:=Vector2.from_angle(j*TAU/12.)
				var y:=Vector2.from_angle((j+1)*TAU/12.)
				var a:=Vector3(x.x*.233,x.y*.123,x.y*.022*s)
				var b:=Vector3(y.x*.233,y.y*.123,y.y*.022*s)
				_quad(c+a,c+b,c+b*.8,c+a*.8,CHROME)
				_quad(c+a*.81,c+b*.81,c,c+a*.001,GLASS if ferry else INK)

# Horizontal sections of a deckhouse. The wheelhouse tapers fore/aft
# independently, unlike the lower passenger deck.
func _tier(back:float,front:float,width:float,y:float)->Array:
	var rim:=[]
	for s:float in [1.,-1.]:
		for point:Vector2 in [Vector2(back,.88),Vector2(back+.17,1.),Vector2(front-.48,1.),Vector2(front-.147,.83),Vector2(front,.44)]:
			rim.append(Vector3(point.x,y,point.y*width*s))
	return [rim[0],rim[1],rim[2],rim[3],rim[4],rim[9],rim[8],rim[7],rim[6],rim[5]]

func _wall(a:Array,b:Array,ink:Color,bays:=0)->void:
	for i in a.size():
		var j:=(i+1)%a.size()
		_quad(a[j],a[i],b[i],b[j],ink)
		if bays:
			var count:=bays if i in [1,7] else 2 if i in [4,9] else 1
			for k in count:
				_strut(a[i].lerp(a[j],k/float(count)),b[i].lerp(b[j],k/float(count)),.075 if ferry else .057,INK)

func _roof(r:Array,ink:Color)->void:
	for i in 4:_quad(r[i+1],r[i],r[9-i],r[8-i],ink)

func _launch()->void:
	var a:=_tier(-4.83,4.24,1.41,deck-.18)
	var b:=_tier(-4.71,3.62,1.32,deck+.45)
	var c:=_tier(-4.57,2.42,1.16,deck+1.43)
	var d:=_tier(-4.94,2.65,1.37,deck+1.45)
	var e:=_tier(-4.92,2.42,1.3,deck+1.577)
	_wall(a,b,IVORY)
	_wall(b,c,GLASS,5)
	_wall(c,d,INK)
	_wall(d,e,IVORY)
	_roof(e,IVORY)
	_box(Vector3(-.386,deck+1.59,0),Vector3(3.54,.047,1.675),GLASS)
	_box(Vector3(-5.49,deck+.194,0),Vector3(.96,.287,2.18),TEAK)
	_box(Vector3(-6.43,.493,0),Vector3(1.11,.17,2.93),TEAK)
	for s in [-1,1]:
		_box(Vector3(-6.26,1.096,.76*s),Vector3(.48,.161,.44),IRON)
		_strut(Vector3(-3.26,deck+1.5,s*1.19),Vector3(-4.49,deck-.015,s*1.448),.152,ENAMEL)

func _saloon()->void:
	var base:=_tier(-9.68,6.76,2.36,deck-.21)
	var sills:=_tier(-9.59,6.62,2.36,deck+.75)
	var beams:=_tier(-9.58,6.55,2.33,deck+2.02)
	var roof:=_tier(-9.81,6.86,2.48,deck+2.23)
	_wall(base,sills,IVORY)
	_wall(sills,beams,GLASS,12)
	_wall(beams,roof,ENAMEL)
	_roof(roof,IVORY)
	var up:=_tier(-1.55,5.98,1.93,deck+2.23)
	var rim:=_tier(-1.5,6.14,1.91,deck+2.99)
	var window:=_tier(-1.423,6.45,1.91,deck+4.13)
	var cover:=_tier(-1.72,6.62,2.05,deck+4.27)
	_wall(up,rim,IVORY)
	_wall(rim,window,GLASS,5)
	_wall(window,cover,IVORY)
	_roof(cover,IVORY)
	for s:float in [-1.,1.]:
		var end:=Vector3(-9.34,deck+2.23,2.264*s)
		var rail:=end+Vector3.UP*.99
		_strut(rail,rail+Vector3.RIGHT*7.91,.057,CHROME)
		_strut(rail-Vector3.UP*.45,rail+Vector3(7.91,-.45,0),.039,CHROME)
		for i in 7:
			var shift:=Vector3.RIGHT*i*1.312
			_strut(end+shift,rail+shift,.044,CHROME)
		for i in 4:
			var foot:=Vector3(-8.39+i*1.69,deck+2.32,s*1.32)
			_box(foot+Vector3.UP*.21,Vector3(.59,.43,1.115),ENAMEL)
			_box(foot+Vector3(-.275,.648,0),Vector3(.097,.549,1.11),IVORY)
		var stack:=Vector3(-3.72,deck+3.24,.48*s)
		var angle:=Basis(Vector3.BACK,.22)
		_box(stack,Vector3(1.12,2.04,.774),ENAMEL,angle)
		_box(stack+angle.y*.916,Vector3(1.134,.396,.786),IRON,angle)
		_box(stack+angle.y*.559,Vector3(1.134,.126,.786),IVORY,angle)
		# Life rings lashed along the rail and rubber fenders at the dock line.
		for x:float in [-8.32,-2.53,4.26]:
			for j in 16:
				var ring:=Vector3(x,deck+.451,s*2.994)
				var a:=Vector2.from_angle(TAU*j/16.)
				var b:=Vector2.from_angle(TAU*(j+1)/16.)
				_strut(ring+Vector3(a.x,a.y,0)*.316,ring+Vector3(b.x,b.y,0)*.316,.134,IVORY if j%4==0 else RED)
		for x:float in [-8.,-3.36,.03,3.43]:
			var f:=_rim(.5+x/(2.*half))
			f.z=(f.z+.036)*s
			_strut(f-Vector3.UP*1.08,f,.244,RUBBER)

func _equipment()->void:
	var cen:=Vector3(2.64 if ferry else -2.71,deck+(4.27 if ferry else 1.58),0.)
	var tip:=cen+Vector3(-.285,1.79,0)
	_strut(cen,tip,.128,IVORY)
	_box(tip-Vector3.UP*.46,Vector3(.128,.111,2.04),IRON)
	_box(tip+Vector3.UP*.04,Vector3(.325,.2,.277),LIT)
	_strut(cen+Vector3.LEFT*1.255,tip+Vector3.UP*.796,.033,IRON)
	# Hoist and two bands of a tapered signal pennant.
	var hoist:=tip+Vector3(-.035,.706,0.)
	_strut(tip,hoist,.042,CHROME)
	for i in 16:
		for j in 2:
			var a:=_pennant(hoist,i/16.,j*.5)
			var b:=_pennant(hoist,(i+1)/16.,j*.5)
			var c:=_pennant(hoist,(i+1)/16.,(j+1)*.5)
			var d:=_pennant(hoist,i/16.,(j+1)*.5)
			_quad(a,b,c,d,Color("fff5ce9a") if (i<5)==(j==1) else Color("ed432a9a"))
	for s in [-1,1]:
		_box(tip+Vector3(0,-.397,.925*s),Vector3(.181,.172,.201),PORT if s<0 else STARBOARD)
		var p:=cen+Vector3(.66,.115,.714*s)
		_box(p,Vector3(.706,.23,.375),CHROME)

func _pennant(hoist:Vector3,t:float,v:float)->Vector3:
	return hoist+Vector3(-1.28*t,-.25*t-(.54-.39*t)*v,0.)
