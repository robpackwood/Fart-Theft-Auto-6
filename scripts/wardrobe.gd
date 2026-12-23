extends "res://scripts/studio_parts.gd"

const STOCK:=[
	["shirt",1,60,"Fart Deco"],["shirt",2,90,"Silent But Deadly"],["shirt",3,115,"Gas Pass Racing"],
	["hat",1,45,"Draft snapback"],["hat",2,75,"Beanie weenie"],["hat",3,140,"Windbreaker fedora"],
	["shades",1,45,"Toot-tone aviators"],["shades",2,80,"Afterburners"],
	["shirt",0,0,"Original outfit"],["hat",0,0,"No hat"],["shades",0,0,"No glasses"]
]
var hat:MeshInstance3D
var shades:MeshInstance3D
var aviators:ShaderMaterial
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
	cast_lead(game.campaign.logbook.player_id)

func cast_lead(id:int)->void:
	if id!=0:
		hero.choose_lead(id)
		jacket=hero.jacket.mesh
		jersey=jacket
		last_shirt=-1
	wear()

# Heartbreaker’s gold frames follow her model, including on older saves
# with an empty eyewear slot. Keep purchases intact for the other lead.
func stock_for_lead()->Array:
	if hero.lead_id==2:
		return STOCK.filter(func(piece:Array)->bool:return piece[0]!="shades")
	return STOCK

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
		if key=="shades" and hero.lead_id==2:id=1
		fit[2 if key=="hat" else 3]=id
		var part:=hat if key=="hat" else shades
		part.visible=id in [1,2] or (key=="hat" and id==3)
		if key=="hat":hero.face.finish.set_shader_parameter("cap",part.visible)
		elif id==1 and hero.lead_id==2 and RenderingServer.get_current_rendering_method()=="forward_plus":
			if not aviators:aviators=preload("res://scripts/block_light.gd").eyewear()
			shades.material_override=aviators
		else:shades.material_override=hero.finish(hero.PURPLE)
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

# Lens dimensions in millimetres. Tilt each curved lens back towards the
# ear and cheek. Its analytic normal keeps reflections smooth across strips.
func _lens_vertex(p:Vector2,side:float)->void:
	# Size from the nose bridge and top bar. Clear the cheek on a smile.
	p.x=7.3+(p.x-7.3)*.951
	p.y=127.8+(p.y-127.8)*.911
	var d:=p-Vector2(35,106)
	var depth:=107.45-.321*d.x-.0061*d.x*d.x+.078*d.y-.0027*d.y*d.y
	# Leave the nose pads and hinge seated. Ease the lower rim forward
	# over a smiling cheek and carry the slope into the reflected view.
	var lower:=maxf(.0,110.-p.y)
	depth+=.0047*lower*lower
	positions.append(Vector3(side*p.x,p.y,depth)*.001)
	normals.append(Vector3(side*(.321+.0122*d.x),-.078+.0054*d.y+.0094*lower,1.).normalized())
	colors.append(JET)
	styles.append(Vector2(LENS,.4))
	radial.append(Vector2.ZERO)

func _aviators()->void:
	# Rounded shoulders and a deep teardrop, with the widest point just
	# below the hinge. The wire follows the outer vertices of the glass.
	const PLATED:=18 # Same tinted metal as the watch case.
	var brass:=Color("e7b985")
	var outline:=PackedVector2Array([
		Vector2(7.3,115.5),Vector2(9,121),Vector2(14,124.4),
		Vector2(23,126.7),Vector2(34,127.8),Vector2(45,127.4),
		Vector2(53,125.5),Vector2(58.2,122),Vector2(60.7,116.4),
		Vector2(61.6,109),Vector2(61,100),Vector2(59,92.4),
		Vector2(54.8,86.2),Vector2(48,82),Vector2(40.7,80.7),
		Vector2(33.1,82),Vector2(26.3,85.1),Vector2(20,90.1),
		Vector2(14.6,96.6),Vector2(10.5,103.9),Vector2(8,110)])
	var edge:=PackedVector2Array()
	var n:=outline.size()
	for i in n:
		for step in 4:
			edge.append(outline[i].cubic_interpolate(outline[(i+1)%n],outline[(i+n-1)%n],outline[(i+2)%n],step*.25))
	var count:=edge.size()
	for side:float in [-1.,1.]:
		var ring:=[]
		var radius:=[]
		var center:=positions.size()
		_lens_vertex(Vector2(35,106),side)
		for row in 3:
			var start:=positions.size()
			for i in count:
				_lens_vertex(Vector2(35,106).lerp(edge[i],(row+1)/3.),side)
				var a:=start+i
				var b:=start+(i+1)%count
				# Include the inside surface visible at three-quarter angles.
				if row==0:
					triangles.append_array(PackedInt32Array([center,a,b,center,b,a]))
				else:
					var c:=a-count
					var d:=b-count
					triangles.append_array(PackedInt32Array([c,a,b,c,b,d,c,b,a,c,d,b]))
				if row==2:
					ring.append(positions[a])
					radius.append(.00078)
		ring.append(ring[0])
		radius.append(radius[0])
		sweep(ring,radius,brass,.51,PLATED,8)
		# Pivot, temple wire and a small return behind the ear.
		var hinge:=Vector3(side*.05894,.1107,.09645)
		var pivot:=Vector3(side*.0647,.1107,.09135)
		sweep([hinge,pivot,Vector3(side*.068,.11,.084),Vector3(side*.076,.115,.044),
			Vector3(.081*side,.12,.012),Vector3(.082*side,.121,.003),
			Vector3(.082*side,.120,-.006),Vector3(.081*side,.116,-.014),Vector3(.079*side,.104,-.023)],
			[.0013,.0014,.0011,.001,.00115,.00126,.0014,.0016,.0017],brass,.4,PLATED,10)
		oval(pivot,Vector3(.0017,.0024,.0016),brass,.3,.0,PLATED,10)
		oval(hinge+Vector3.BACK*.0006,Vector3(.0017,.0019,.0013),ALLOY,.3,.0,PLATED,10)
		var pad:=Vector3(side*.0106,.104,.1033)
		sweep([Vector3(side*.008,.11,.11135),pad],[.00073,.00084],brass,.4,PLATED,8)
		oval(pad,Vector3(.0016,.0054,.002),Color("a98364"),.6,side*.39,PLATED,12)
	curve([Vector3(-.0075,.116,.11235),Vector3(-.005,.119,.11335),Vector3(.0,.12,.11385),
		Vector3(.005,.119,.11335),Vector3(.0075,.116,.11235)],[.001,.00092,.00084,.00092,.001],brass,.3,PLATED,10)
	curve([Vector3(-.029,.1276,.10955),Vector3(0,.1284,.11135),Vector3(.029,.1276,.10955)],
		[.00084,.00076,.00084],brass,.3,PLATED,10)
