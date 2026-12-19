extends "res://scripts/studio_parts.gd"

const STOCK:=[
	["shirt",1,60,"Fart Deco"],["shirt",2,90,"Silent But Deadly"],["shirt",3,115,"Gas Pass Racing"],
	["hat",1,45,"Draft snapback"],["hat",2,75,"Beanie weenie"],["hat",3,140,"Windbreaker fedora"],
	["shades",1,45,"Toot-tone aviators"],["shades",2,80,"Afterburners"],
	["shirt",0,0,"Original outfit"],["hat",0,0,"No hat"],["shades",0,0,"No glasses"]
]
var hat:MeshInstance3D
var shades:MeshInstance3D
var hero:Node3D
var wallet:RefCounted
var accessories:={}
var jacket:Mesh
var jersey:Mesh
var last_shirt:=-1
var last_fit:=Vector4i(-1,-1,-1,-1)

func setup(game:Node3D)->void:
	hero=game.player.get_meta("cartoon_hero")
	wallet=game.wallet
	jacket=hero.jacket.mesh
	hero.finish(hero.PURPLE).set_shader_parameter("transfer",preload("res://assets/type/ink.res"))
	hat=MeshInstance3D.new()
	hat.name="Hat"
	shades=MeshInstance3D.new()
	shades.name="Eyewear"
	hero.face.add_child(hat)
	hero.face.add_child(shades)
	hat.material_override=hero.finish(hero.PURPLE)
	shades.material_override=hero.finish(hero.PURPLE)
	wallet.changed.connect(wear)
	cast_lead(game.campaign.logbook.avatar)

func cast_lead(id:int)->void:
	if id!=0:
		hero.choose_lead(id)
		jacket=hero.jacket.mesh
		jersey=jacket
		last_shirt=-1
	wear()

func wear(slot:="",item:=0)->void:
	var shirt:=clampi(item if slot=="shirt" else wallet.get_item("shirt"),0,3)
	if shirt!=last_shirt:
		last_shirt=shirt
		if shirt and not jersey:jersey=hero.make_shirt()
		hero.jacket.mesh=jersey if shirt else jacket
		hero.finish(hero.PURPLE).set_shader_parameter("shirt",float(shirt))
	var fit:=Vector4i(hero.lead_id,shirt,0,0)
	for key in ["hat","shades"]:
		var id:int=item if slot==key else wallet.get_item(key)
		fit[2 if key=="hat" else 3]=id
		var part:=hat if key=="hat" else shades
		part.visible=id in [1,2] or (key=="hat" and id==3)
		if key=="hat":hero.face.finish.set_shader_parameter("cap",part.visible)
		if part.visible:
			var sku:String=key+str(id)+str(hero.lead_id)
			if not accessories.has(sku):
				var designer=get_script().new()
				if key=="hat":designer.milliner(id,hero.lead_id==2)
				else:designer.optics(id,hero.lead_id==2)
				accessories[sku]=designer.bake()
			part.mesh=accessories[sku]
	if fit!=last_fit:
		hero.outfit_serial+=1
		last_fit=fit

func milliner(id:int,long_hair:=false)->void:
	# Fit the band to the temples. Give long hair room around the sides,
	# without scaling the peak, pom or patch out of proportion.
	var width:=.103 if long_hair else .096
	var first:=positions.size()
	match id:
		1:_snapback(width)
		2:_beanie(width)
		3:_fedora(width)
	if id!=2:
		# The twill peak and straw brim use cloth relief without the
		# broad, radial ribbing of the beanie.
		for i in range(first,positions.size()):
			if int(styles[i].x)==KNIT:radial[i]=Vector2(1.,.023)

func _wave_patch(at:Vector3,scale:float,tint:Color)->void:
	const HEIGHTS:=[.011,.026,.018,.009]
	for i in 4:
		_box(at+Vector3((i-1.5)*.007*scale,0.,0.),Vector3(.004,HEIGHTS[i],.002)*scale,tint,SOLID)

func _snapback(width:float)->void:
	var dye:=Color("1c4167")
	var rows:=[
		[.148,width-.021,.099,.004],[.144,width-.01,.111,.006],
		[.147,width-.002,.119,.006],[.152,width,.121,.005],
		[.174,width,.122,.004],[.201,width-.001,.122,.003],
		[.217,width-.004,.117,.001],[.232,width-.011,.109,-.001],
		[.244,width-.024,.095,-.003],[.254,width-.041,.075,-.005],
		[.262,.033,.047,-.007],[.266,.001,.001,-.008]]
	shape(rows,dye,KNIT,.7,48)
	for i in 6:
		var angle:=TAU*i/6.
		var path:=[]
		var radii:=[]
		for j in range(3,rows.size()-1):
			var row:Array=rows[j]
			path.append(Vector3(sin(angle)*row[1],row[0],cos(angle)*row[2]+row[3]))
			radii.append(.00092)
		path.append(Vector3(0,.266,-.008))
		radii.append(.0008)
		sweep(path,radii,dye.lightened(.082),.0,SOLID,6)
	oval(Vector3(0,.266,-.008),Vector3(.009,.005,.009),AMBER,.5,0.,SOLID)
	var bill:=positions.size()
	oval(Vector3(0,.156,.125),Vector3(.083,.005,.071),Color("167a78"),.5,0.,KNIT,36)
	for i in range(bill,positions.size()):
		var p:=positions[i]
		positions[i].y-=1.84*p.x*p.x+.092*(p.z-.125)
		normals[i]=(normals[i]+Vector3(3.68*p.x,.0,.092)*normals[i].y).normalized()
	# Curve the embroidered disc and the four bars against the fabric.
	var patch:=positions.size()
	oval(Vector3(0,.195,.126),Vector3(.027,.027,.003),ALLOY,.7,.0,SOLID,28)
	oval(Vector3(0,.195,.128),Vector3(.022,.022,.003),RED,.7,.0,SOLID,28)
	_wave_patch(Vector3(0,.195,.1318),1.,ALLOY)
	for i in range(patch,positions.size()):
		var p:=positions[i]
		positions[i].z-=p.x*p.x*.061/(width*width)+.41*maxf(.0,p.y-.201)

func _beanie(width:float)->void:
	var dye:=Color("a22a49")
	shape([[.151,width-.004,.114,.004],[.189,width,.121,.004],
		[.213,width-.002,.118,.003],[.231,width-.008,.109,.001],
		[.244,width-.021,.095,-.003],[.255,width-.041,.071,-.005],
		[.263,.03,.043,-.008],[.266,.001,.001,-.01]],dye,KNIT,.7,48)
	shape([[.145,width-.018,.097,.005],[.14,width-.005,.116,.005],
		[.143,width+.005,.126,.004],[.15,width+.008,.13,.004],
		[.181,width+.008,.13,.004],[.19,width+.006,.128,.004],
		[.194,width,.121,.003],[.19,width-.003,.113,.004]],dye.lightened(.08),KNIT,.65,48)
	oval(Vector3(0,.279,-.01),Vector3(.032,.031,.032),AMBER,.6,.0,KNIT,24)
	var patch:=positions.size()
	_box(Vector3(.033,.166,.135),Vector3(.032,.026,.004),ALLOY,SOLID)
	_wave_patch(Vector3(.033,.166,.1372),.66,dye)
	for i in range(patch,positions.size()):
		var t:=positions[i].x/(width+.008)
		positions[i].z-=.13*(1.-sqrt(1.-t*t))

func _fedora(width:float)->void:
	var dye:=Color("ba8a58")
	shape([[.146,width-.013,.102,.003],[.149,width,.119,.002],
		[.154,.152,.163,.0],[.156,.155,.166,.0],
		[.16,.155,.166,.0],[.162,.153,.163,.0],
		[.165,width+.005,.123,.001],[.201,width+.006,.124,.001],
		[.224,width+.003,.122,.0],[.252,width-.004,.113,-.003],
		[.267,width-.01,.105,-.004],[.273,width-.017,.097,-.004],
		[.274,width-.034,.082,-.003],[.265,.036,.057,-.001],
		[.262,.001,.001,.0]],dye,KNIT,.55,56)
	shape([[.165,width+.005,.123,.001],[.167,width+.008,.126,.001],
		[.198,width+.008,.126,.001],[.201,width+.005,.123,.001]],JET,KNIT,.58,56)

func optics(id:int,aviator:=false)->void:
	if id==1 and aviator:
		_aviators()
		return
	var gold:=id==1
	var frame_color:=GILT if gold else Color("bb2047")
	for side in [-1.,1.]:
		var p:=Vector3(side*.038,.113,.122)
		var dim:=Vector3(.034,.026,.006)
		if not gold:dim=Vector3(.038,.022,.009)
		oval(p,dim*1.125,frame_color,.41,.03*side,METAL,32)
		oval(p+Vector3(0,.001,.004),dim,JET,.6,.04*side,LENS,32)
		var arm:=Vector3(side*.071,.126,.12)
		sweep([arm,arm+Vector3(side*.009,0,-.032),Vector3(side*.084,.122,.022),Vector3(side*.082,.105,-.006)],[.004,.004,.003,.003],frame_color,.53,METAL,10)
		oval(arm+Vector3(0,0,.006),Vector3.ONE*.0028,ALLOY,.1,0.,METAL,10)
	sweep([Vector3(-.019,.118,.126),Vector3(0,.124,.129),Vector3(.019,.118,.126)],[.003,.003,.003],frame_color,.2,METAL,10)

func _aviators()->void:
	# Millimetres from the nose. A smooth outer bowl carries the low
	# point under the temple and tapers up toward the nose pads.
	var outline:=PackedVector2Array([
		Vector2(7,115),Vector2(8.5,120.5),Vector2(13,124.1),
		Vector2(21,126.7),Vector2(31,128),Vector2(40,128),
		Vector2(49,126.6),Vector2(56,123.4),Vector2(61,117.8),
		Vector2(63.7,110),Vector2(64,102),Vector2(62.3,94.2),
		Vector2(58,86.8),Vector2(51,81.9),Vector2(43,80),
		Vector2(36,80.9),Vector2(29,84.2),Vector2(21.5,90.1),
		Vector2(15,97.3),Vector2(10.5,104),Vector2(8,110)])
	var brass:=Color("f4ce83")
	var n:=outline.size()
	for side:float in [-1.,1.]:
		var ring:=[]
		var radius:=[]
		var mid:=Vector3(side*.035,.107,.1095)
		for i in n*5+1:
			var j:=i/5
			var c:=outline[j%n].cubic_interpolate(outline[(j+1)%n],outline[(j+n-1)%n],outline[(j+2)%n],(i%5)*.2)*.001
			# Follow the brow back at the hinge. The inner rim sits
			# forward of the nose even at the lowest point of the lens.
			var z:=.1149-.206*c.x-6.9*pow(maxf(c.x-.03,.0),2.)+.002*smoothstep(.121,.128,c.y)
			var point:=Vector3(side*c.x,c.y,z)
			ring.append(point)
			radius.append(.00108)
			if i==0:continue
			var base:=positions.size()
			for v:Vector3 in [mid,point,ring[i-1]]:
				positions.append(v)
				normals.append((Vector3(side*.324,.0,1.)+(v-mid)*6.).normalized())
				colors.append(JET)
				styles.append(Vector2(LENS,.4))
				radial.append(Vector2.ZERO)
			triangles.append_array(PackedInt32Array([base,base+1,base+2,base,base+2,base+1]))
		sweep(ring,radius,brass,.51,METAL,8)
		var hinge:=Vector3(side*.064,.109,.094)
		sweep([hinge,Vector3(side*.071,.11,.09),Vector3(side*.079,.118,.043),Vector3(.078*side,.108,-.007)],[.0018,.0014,.0013,.002],brass,.4,METAL,10)
		oval(hinge,Vector3(.0027,.0019,.0016),brass,.3,.0,METAL)
		oval(Vector3(side*.011,.105,.106),Vector3(.0017,.006,.002),ALLOY,.6,side*.39,METAL)
	curve([Vector3(-.007,.116,.114),Vector3(-.006,.119,.115),Vector3(.0,.1196,.1155),Vector3(.006,.119,.115),Vector3(.007,.116,.114)],[.001,.001,.0009,.001,.001],brass,.3,METAL,10)
	sweep([Vector3(-.031,.1283,.111),Vector3(0,.1283,.113),Vector3(.031,.1283,.111)],[.00084,.00086,.00084],brass,.3,METAL,10)
