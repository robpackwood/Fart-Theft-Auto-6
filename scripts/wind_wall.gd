extends "res://scripts/studio_parts.gd"

# A pair of salvaged fan housings. Community radio fits concert speakers.
# The kitchen order keeps the motors and specifies a gold impeller.
const GOLD:=Color("ffa935")
const BONE:=Color("fff1b5")
const TURQ:=Color("24ced0")
const LACQUER:=Color("5a1625")
const PANEL:=Color("2e3441")
const FRONT:=PI*.5

func ring(p:Vector3,r:float,w:float,d:float,paint:Color,mat:=STEELWORK)->void:
	lathe(p,[.0,r-w,.0,r,d*.74,r,d,r-w*.25,d,r-w,.0,r-w],paint,mat,68,FRONT)

func frame_for(p:Vector3,fan:bool)->void:
	var tint:=GOLD if fan else TURQ
	var shell:=Color("8b2329") if fan else Color("153043")
	_box(p+Vector3(0,0,-.12),Vector3(1.37,1.37,.4),DARK)
	_box(p,Vector3(1.321,1.321,.249),shell,MAT)
	_box(p+Vector3(0,0,.063),Vector3(1.255,1.255,.165),PANEL,WIRE)
	for dx in [-1.,1.]:
		for dy in [-1.,1.]:
			var v:=p+Vector3(dx*.575,dy*.575,.141)
			cap(v,.038,.018,GRAY,STEELWORK,12,FRONT)
			cap(v+Vector3.BACK*.019,.021,.005,ALLOY,STEELWORK,6,FRONT)
			_box(v+Vector3.BACK*.025,Vector3(.026,.006,.002),DARK)
		_box(p+Vector3(dx*.656,0.,.121),Vector3(.024,1.331,.024),GILT,STEELWORK)
		_box(p+Vector3(0.,dx*.653,.121),Vector3(1.328,.032,.027),GILT,STEELWORK)
		_box(p+Vector3(0.,dx*.71,-.17),Vector3(1.313,.055,.319),DARK)
		_box(p+Vector3(.0,dx*.689,.047),Vector3(1.153,.022,.021),tint,LAMP)
	cap(p+Vector3.BACK*.137,.6,.018,DARK,FOAM,70,FRONT)
	ring(p+Vector3.BACK*.15,.612,.071,.183,GRAY)
	ring(p+Vector3.BACK*.32,.617,.028,.03,GILT)
	ring(p+Vector3.BACK*.324,.575,.018,.036,tint,LAMP)
	ring(p+Vector3.BACK*.319,.552,.033,.029,DARK,MAT)
	if fan:
		# Thin circular safety grille, braced in three places.
		for j in 5:ring(p+Vector3.BACK*.333,.19+j*.072,.008,.012,GRAY)
		for j in 3:
			var q:=Vector3(sin(j*TAU/3.),-cos(j*TAU/3.),0.)
			_bar(p+Vector3.BACK*.352+q*.115,p+Vector3.BACK*.352+q*.55,.016,STEEL)
		cap(p+Vector3.BACK*.336,.126,.065,GILT,STEELWORK,36,FRONT)
		cap(p+Vector3.BACK*.402,.098,.006,LACQUER,MAT,36,FRONT)
		for i in range(-2,3):_box(p+Vector3(i*.028,0.,.413),Vector3(.012,.126-.04*absf(i),.01),BONE,LAMP)
	else:
		lathe(p,[.297,.527,.331,.514,.345,.479,.334,.452,.302,.437],JET,FOAM,72,FRONT)
		for j in 15:
			var t:=TAU*j/15.
			cap(p+Vector3(sin(t)*.603,cos(t)*.603,.351),.012,.009,BONE,LAMP,9,FRONT)

func cone()->void:
	lathe(Vector3.ZERO,[.299,.443,.271,.42,.229,.327,.19,.208,.18,.13],GRAY,PAPER,76,FRONT)
	for j in 9:
		var at:=.297+j*.017
		ring(Vector3.BACK*(.22+.45*(at-.297)),at,.006,.005,JET,MAT)
	lathe(Vector3.ZERO,[.186,.166,.234,.146,.268,.099,.286,.048,.291,.0001],DARK,WIRE,64,FRONT)
	ring(Vector3.BACK*.193,.16,.009,.014,GILT)
	ring(Vector3.BACK*.242,.115,.012,.017,TURQ,LAMP)

func impeller()->void:
	cap(Vector3.BACK*.171,.161,.121,LACQUER,STEELWORK,24,FRONT)
	for j in 7:
		var prev:=[]
		for k in 10:
			var u:=k/9.
			var r:=.134+.37*u
			var a:=TAU*j/7.+.367*u*u
			var w:=.27+.132*sin(PI*u)-.111*u
			var row:=[]
			for m in 6:
				var v:=m/5.-.5
				var arc:=a+2.*w*v
				var z:=.236+.084*v+.03*(.5-2.*v*v)-.017*u
				row.append(Vector3(sin(arc)*r,cos(arc)*r,z))
				if m>0 and k>0:_face(prev[m-1],row[m-1],row[m],prev[m],BONE if k==9 else GOLD,STEELWORK)
			prev=row
