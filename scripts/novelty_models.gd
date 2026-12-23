extends "res://scripts/studio_parts.gd"

# A rotating toy catalogue from The Whoopee Cushion.
const LIMON:=Color("b4f747")
const TOMATO:=Color("d33930")
const PICKLE:=Color("16845f")
const PEARL:=Color("fff4d7")
const MINT:=Color("47e3ca")
const COLA:=Color("8d1d31")
const NAVY:=Color("233550")
const NOSE:=-PI*.5

static func surface()->ShaderMaterial:
	var material:=ShaderMaterial.new()
	material.shader=preload("res://scripts/novelty.gdshader")
	const Finishes=preload("res://scripts/surface_library.gd")
	Finishes.metal(material)
	Finishes.timber(material)
	return material

func plunger()->void:
	lathe(Vector3.ZERO,[.0,.0001,.0,.024,.008,.03,.142,.027,.148,.036,.155,.022],Color("c97e45"),WOOD,16,NOSE)
	lathe(Vector3(0,0,-.127),[.0,.0001,.0,.034,.018,.037,.021,.063,.038,.08,.06,.094,.09,.117,.106,.133,.115,.138,.127,.137,.13,.118,.11,.107,.062,.068,.057,.003],TOMATO,PADDING,36,NOSE)
	lathe(Vector3(0,0,-.126),[.103,.132,.107,.141,.116,.141,.119,.135],COLA,PADDING,36,NOSE)
	cap(Vector3(0,0,-.132),.038,.014,GILT,STEELWORK,20,NOSE)

func bean()->void:
	oval(Vector3.ZERO,Vector3(.087,.058,.059),Color("ae492b"),.0,.24,MAT,20)
	oval(Vector3(.015,-.038,.0),Vector3(.045,.026,.038),PEARL,.0,.17,MAT,16)

func can()->void:
	cap(Vector3.ZERO,.071,.168,PICKLE,MAT)
	cap(Vector3.UP*.115,.0715,.028,LIMON,MAT)
	cap(Vector3.UP*.028,.0715,.019,LIMON,MAT)
	for y in [.0,.168]:
		cap(Vector3.UP*(y-.004),.075,.009,STEEL,STEELWORK)
	for j in [-1.,1.]:
		oval(Vector3(j*.068,.08,.0),Vector3(.008,.031,.036),PEARL)
		oval(Vector3(j*.074,.076,.0),Vector3(.008,.019,.024),TOMATO,.0,.46,MAT,16)

func build(id:int)->ArrayMesh:
	if id==10:plunger()
	elif id==11:bean()
	else:
		var base:=PICKLE if id==2 else Color("14688d") if id==1 else Color("7e378e")
		var trim:=LIMON if id==2 else AMBER if id==1 else Color("ff95cb")
		# Paired bicycle grips with brass collars.
		for j in [-1.,1.]:
			var at:=Vector3(j*.079,-.14,.016 if j>0. else -.108)
			lathe(at,[.0,.0001,.0,.022,.004,.027,.03,.024,.147,.024,.153,.028,.162,.027,.165,.006],NAVY,PADDING,20)
			for i in 7:cap(at+Vector3.UP*(.018+.014*i),.026,.005,GRAY,PADDING,18)
			cap(at+Vector3.UP*.104,.033,.023,trim,MAT,26)
			_bar(at+Vector3.UP*.157,at+Vector3.UP*.18+Vector3.LEFT*.064*j,.022,STEEL)
		var back:=Vector3(.0,.038,.123)
		lathe(back,[0.,.0001,.009,.04,.022,.075,.052,.093,.249,.096,.281,.085,.289,.075,.29,.0001],base,MAT,32,NOSE)
		for i in 5:cap(back+Vector3.FORWARD*(.058+i*.018),.096,.009,trim if not i else NAVY,PADDING,32,NOSE)
		cap(back+Vector3.FORWARD*.229,.098,.021,PEARL,MAT,32,NOSE)
		for j in [-1.,1.]:
			for i in 3:
				_box(Vector3(j*.094,.048,-.04-.017*i),Vector3(.008,.036,.009),ICE if i!=2 else trim,LAMP)
			_bar(Vector3(.084*j,.089,.007),Vector3(.084*j,.089,-.124),.009,GILT)
		if id==1:
			cap(Vector3(0,.04,-.14),.079,.165,PEARL,MAT,36,NOSE)
			for i in 5:cap(Vector3(0,.04,-.186-.019*i),.088,.009,base,PADDING,36,NOSE)
			cap(Vector3(0,.04,-.285),.095,.039,trim,MAT,36,NOSE)
			cap(Vector3(0,.04,-.325),.076,.006,NAVY,PADDING,28,NOSE)
			var start:=positions.size()
			plunger()
			for i in range(start,positions.size()):positions[i]+=Vector3(.0,.04,-.291)
		elif id==2:
			var start:=positions.size()
			can()
			for i in range(start,positions.size()):positions[i]+=Vector3(.0,.118,-.061)
			lathe(Vector3(.0,.04,-.16),[0.,.064,.12,.066,.125,.082,.153,.082,.158,.072,.16,.045,.109,.037],trim,MAT,28,NOSE)
			cap(Vector3(.0,.04,-.29),.042,.002,NAVY,MAT,28,NOSE)
			for i in 3:
				var q:=Vector3(.0,.04,-.162-i*.023)
				cap(q,.071,.009,STEEL,STEELWORK,26,NOSE)
		elif id==3:
			for j in [1.,-1.]:
				lathe(Vector3(.079*j,.04,-.146),[.0,.033,.077,.047,.132,.063,.167,.094,.191,.115,.201,.115,.201,.107,.181,.084,.14,.057,.116,.05],GILT,STEELWORK,36,NOSE)
				cap(Vector3(.079*j,.04,-.255),.05,.004,NAVY,MAT,20,NOSE)
			oval(Vector3(0,.192,-.049),Vector3(.074,.105,.067),trim,.0,.0,PADDING,24)
			cap(Vector3(0,.109,-.049),.045,.047,PEARL,MAT,20)
	return bake()
