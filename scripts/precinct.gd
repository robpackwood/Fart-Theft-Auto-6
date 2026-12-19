extends "res://scripts/studio_parts.gd"

# Shared police frontage. The left window displays the badge, the right
# side is a working roller door. The public entrance stays in the middle.
const Relief:=preload("res://scripts/relief.gd")
const GARAGE_X:=2.688
const LINTEL:=2.492
const BLUE:=Color("15304f")
const NIGHT:=Color("0c192e")
const MILK:=Color("e8eddf")
const PANE:=Color("43677a")
const GLITZ:=Color("ffce60")
const SIGN:=Color("6386bd")
const TILE:=Color("999389")
const HAND:=Color("dbb373")
const FLASH:=[Color("4478ff"),Color("53ffe7"),Color("ff766b"),Color("ffbe37")]

func badge(p:Vector3,s:float)->void:
	cap(p,.384*s,.053*s,GILT,STEELWORK,8,PI*.5)
	cap(p+Vector3.BACK*.036*s,.332*s,.073*s,NIGHT,MAT,8,PI*.5)
	for i in 5:
		var angle:=i*TAU*.2
		var spoke:=Vector3(sin(angle),cos(angle),0.)
		var a:=p+Vector3.BACK*.121*s
		var offset:=spoke.cross(Vector3.BACK)*.089*s
		_face(a+offset+spoke*.108*s,a+spoke*.283*s,a-offset+spoke*.108*s,a,GLITZ,STEELWORK)
	cap(p+Vector3.BACK*.13*s,.086*s,.012*s,GLITZ,LAMP,16,PI*.5)

func shell(id:int)->void:
	var flash:Color=FLASH[id%4]
	_box(Vector3(.0,1.574,.0),Vector3(8.97,2.887,.263),BLUE,MAT)
	_box(Vector3(-1.52,-.124,.101),Vector3(5.72,.531,.193),TILE,MAT)
	for i in 4:
		_box(Vector3(.0,.242+.141*i,.132),Vector3(8.874,.134,.126),TILE,STEELWORK)
	for side:float in [-1.,1.]:
		var door:=Vector3(.473*side,1.327,.153)
		_box(door,Vector3(.913,2.342,.083),DARK,MAT)
		_box(door+Vector3.BACK*.054,Vector3(.841,2.233,.054),PANE,STEELWORK)
		_box(door+Vector3(0,-.912,.079),Vector3(.84,.341,.022),GRAY,STEELWORK)
		_box(door+Vector3(0,.344,.092),Vector3(.842,.374,.028),NIGHT,MAT)
		badge(door+Vector3.BACK*.099+Vector3.UP*.346,.47)
		_bar(door+Vector3(-side*.338,-.36,.176),door+Vector3(-side*.338,.192,.176),.028,HAND)
		for y in [-.321,.166]:
			var p:=door+Vector3(-side*.338,y,.176)
			_bar(p,p-Vector3.BACK*.112,.023,GILT)
		if side<0.:
			var pane:=Vector3(-2.682,1.61,.162)
			_box(pane,Vector3(2.688,1.742,.085),NIGHT,MAT)
			_box(pane+Vector3.BACK*.041,Vector3(2.578,1.626,.053),PANE,STEELWORK)
			for i in 12:
				_box(pane+Vector3(0.,-.707+i*.124,.077),Vector3(2.556,.041,.032),SIGN,STEELWORK)
			for i in 9:
				var bar:=pane+Vector3((i-4)*.305,0,.122)
				_bar(bar-Vector3.UP*.831,bar+Vector3.UP*.833,.028,GRAY)
			for y in [-.617,.482]:
				_box(pane+Vector3(.0,y,.123),Vector3(2.69,.052,.062),GRAY,STEELWORK)
			_box(pane+Vector3(.0,-.873,.113),Vector3(2.855,.104,.22),TILE,STEELWORK)
			var shield:=Vector3(-2.688,1.557,.358)
			_box(shield,Vector3(1.172,1.182,.103),BLUE,MAT)
			badge(shield+Vector3.UP*.123+Vector3.BACK*.085,1.)
		else:
			_box(Vector3(GARAGE_X,1.167,.221),Vector3(2.821,2.725,.032),Color("040810"),MAT)
			for i:float in [-1.,1.]:
				var track:=Vector3(GARAGE_X+1.315*i,1.251,.305)
				_box(track,Vector3(.076,2.501,.175),DARK,STEELWORK)
				for j in 5:
					_box(track+Vector3(.0,-.957+j*.17,.091),Vector3(.068,.107,.016),GLITZ,LAMP)
		for idx in 2:
			var center:=Vector3(side*(1.148+idx*3.085),1.353,.172)
			_box(Vector3(center.x,-.075,.171),Vector3(.429,.453,.424),DARK,MAT)
			_box(center,Vector3(.344,2.455,.327),TILE,MAT)
			_box(center+Vector3.DOWN*.891,Vector3(.408,.661,.406),GRAY,STEELWORK)
			for k in 4:_box(center+Vector3(-.12+k*.08,.263,.166),Vector3(.039,1.621,.021),STEEL,STEELWORK)
			_box(center+Vector3(0.,1.084,.066),Vector3(.411,.118,.397),ALLOY,STEELWORK)
		_box(Vector3(1.146*side,1.326,.407),Vector3(.187,.383,.094),DARK,MAT)
		_box(Vector3(1.146*side,1.447,.461),Vector3(.133,.04,.017),ICE,LAMP)
		for i in 4:_box(Vector3(1.146*side,1.192+.05*i,.459),Vector3(.116,.022,.015),GRAY,STEELWORK)
		_box(Vector3(side*3.617,2.772,.433),Vector3(1.101,.204,.075),flash,LAMP)
	_box(Vector3(-1.516,1.408,.286),Vector3(.488,.743,.069),GRAY,MAT)
	for i in 9:_box(Vector3(-1.516,1.11+i*.076,.332),Vector3(.457,.035,.087),STEEL,STEELWORK)
	_box(Vector3(.0,2.611,.306),Vector3(8.864,.083,.778),BLUE,MAT)
	_box(Vector3(.0,2.86,.176),Vector3(8.951,.486,.462),NIGHT,MAT)
	_box(Vector3(.0,3.091,.209),Vector3(9.052,.077,.594),GILT,STEELWORK)
	_box(Vector3(.0,2.621,.704),Vector3(8.934,.046,.057),flash,LAMP)
	_box(Vector3(.0,2.545,.476),Vector3(5.05,.045,.157),MILK,LAMP)
	_box(Vector3(.0,2.428,.381),Vector3(2.016,.207,.176),BLUE,MAT)

# This mesh pivots at the lintel so its bottom edge clears the car.
func shutter()->ArrayMesh:
	_box(Vector3(.0,-1.295,.0),Vector3(2.596,2.59,.038),DARK,STEELWORK)
	for i in 17:
		var p:=Vector3(.0,-.077-i*.152,.026)
		_box(p,Vector3(2.578,.146,.033),BLUE if i in [5,6,7] else SIGN,STEELWORK)
		_box(p+Vector3(.0,.061,.018),Vector3(2.535,.01,.014),STEEL,STEELWORK)
		if i==6:
			for j in 4:
				var window:=p+Vector3((j-1.5)*.582,.0,.021)
				_box(window,Vector3(.481,.128,.019),DARK,MAT)
				_box(window+Vector3.BACK*.012,Vector3(.452,.091,.017),PANE,STEELWORK)
	_box(Vector3(.0,-2.46,.061),Vector3(2.573,.061,.021),GLITZ,STEELWORK)
	return bake()

# Small district offices sit on vacant ground. The high foundation at
# the back accommodates the slope while the public door stays at grade.
func outpost(style:int)->ArrayMesh:
	var trim:Color=FLASH[style]
	var stone:Color=[Color("dedac9"),Color("c9ddd9"),Color("c87d64"),Color("c9b39d")][style]
	_box(Vector3(.0,-.64,-3.72),Vector3(9.044,1.63,7.461),TILE,MAT)
	_box(Vector3(.0,1.61,-3.73),Vector3(8.958,3.062,7.354),stone,MAT)
	_box(Vector3(.0,3.176,-3.65),Vector3(9.323,.182,7.811),NIGHT,STEELWORK)
	_box(Vector3(.0,3.296,-3.65),Vector3(9.402,.067,7.915),trim,STEELWORK)
	for side:float in [-1.,1.]:
		for row in 3:
			var pane:=Vector3(4.506*side,1.825,-1.443-row*2.277)
			_box(pane,Vector3(.096,1.488,1.717),NIGHT,MAT)
			_box(pane+Vector3.RIGHT*side*.058,Vector3(.057,1.369,1.588),PANE,STEELWORK)
			for j in 4:
				_box(pane+Vector3(.116*side,.611-j*.371,.0),Vector3(.183,.043,1.752),STEEL,STEELWORK)
			_box(pane+Vector3(.103*side,-.735,.0),Vector3(.32,.108,1.802),stone,MAT)
		for depth in [-.271,-7.172]:
			_box(Vector3(4.49*side,1.611,depth),Vector3(.096,3.046,.483),BLUE,MAT)
	_box(Vector3(.0,1.352,-7.428),Vector3(1.44,2.52,.079),GRAY,STEELWORK)
	for i in 13:
		_box(Vector3(-2.71,1.719+.062*i,-7.458),Vector3(1.862,.051,.149),NIGHT,STEELWORK)
	# Distinct rooflines for the ridge radio desks, coast lookout posts,
	# low brick substations and the steel-roofed highway offices.
	match style:
		0:
			_box(Vector3(-2.64,4.168,-4.7),Vector3(2.704,1.842,3.253),BLUE,MAT)
			_box(Vector3(-2.64,5.15,-4.7),Vector3(2.975,.188,3.516),STEEL,STEELWORK)
			for x:float in [-.473,.473]:
				var p:=Vector3(-2.64+x,5.2,-4.7)
				_bar(p,p+Vector3.UP*3.838,.065,STEEL)
				_box(p+Vector3.UP*3.755,Vector3(.12,.22,.12),RED,LAMP)
			for i in 5:
				var p:=Vector3(-2.64,5.54+i*.651,-4.7)
				_bar(p-Vector3(.484,.332,0),p+Vector3(.484,.332,0),.029,STEEL)
				_bar(p+Vector3(-.484,.332,0),p+Vector3(.484,-.332,0),.029,STEEL)
		1:
			_box(Vector3(.0,4.43,-3.81),Vector3(5.81,2.231,4.837),PANE,STEELWORK)
			for z in [-6.26,-1.36]:
				for i in 6:
					_box(Vector3(-2.91+i*1.164,4.41,z),Vector3(.091,2.32,.1),MILK,STEELWORK)
			_box(Vector3(.0,3.683,-3.81),Vector3(5.976,.632,4.997),BLUE,MAT)
			_box(Vector3(.0,5.667,-3.81),Vector3(7.231,.224,6.181),MILK,MAT)
		2:
			for x in [-4.43,4.43]:
				_box(Vector3(x,3.61,-3.66),Vector3(.206,.892,7.585),stone,MAT)
			_box(Vector3(.0,3.833,-3.66),Vector3(8.968,.123,7.586),stone,MAT)
		3:
			for i in 8:
				_box(Vector3(i*1.131-3.958,3.433,-3.66),Vector3(1.095,.241,7.691),SIGN,STEELWORK)
	_box(Vector3(2.326,3.794,-5.066),Vector3(2.07,.917,2.241),TILE,STEELWORK)
	for i in 6:
		_box(Vector3(2.326,3.582+i*.1,-3.938),Vector3(1.811,.075,.109),GRAY,STEELWORK)
	return bake()

func part(parent:Node3D,model:ArrayMesh,finish:Material,reach:float)->MeshInstance3D:
	var mesh:=MeshInstance3D.new()
	mesh.mesh=model
	mesh.material_override=finish
	mesh.visibility_range_end=reach
	mesh.visibility_range_end_margin=minf(18.,reach*.08)
	parent.add_child(mesh)
	return mesh

# The sidewalk shader uses 14-metre lot coordinates for joints and wall
# shadows. Fit the concrete to the same height field as the wheels, with
# a narrow bevel into the lawn and a flush connection to the road.
func apron(base:Node3D)->ArrayMesh:
	var deck:=SurfaceTool.new()
	deck.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(-1,16):
		for col in range(-1,14):
			var x:=clampi(col,0,12)
			var z:=clampi(row,0,14)
			var at:=Vector3(.85*x-5.1+.026*(col-x),.0,3.535-.83*z-.026*(row-z))
			var world:=base.transform*at
			var slope:=Relief.gradient(Vector2(world.x,world.z))
			var normal:=base.basis.inverse()*Vector3(-slope.x,1.,-slope.y).normalized()
			at.y=Relief.ground(world)-base.position.y+(.004 if col==x and row==z else -.13)
			deck.set_normal(normal)
			deck.set_tangent(Plane(Vector3.RIGHT.slide(normal).normalized(),1.))
			deck.add_vertex((at+Vector3.BACK*3.45)/14.)
			if col<0 or row<0:continue
			var i:=(row+1)*15+col+1
			for k in [i-16,i,i-15,i-16,i-1,i]:deck.add_index(k)
	return deck.commit()

func stripe(base:Node3D,x:float,z:float,w:float,d:float,color:Color)->void:
	var p:=[Vector3(x,0,z),Vector3(x+w,0,z),Vector3(x+w,0,z-d),Vector3(x,0,z-d)]
	for i in 4:
		p[i].y=Relief.ground(base.transform*p[i])-base.position.y+.013
	_face(p[0],p[1],p[2],p[3],color,MAT)

func station(g:Node3D,at:Vector3,out:Vector3,id:int,title:String,face:ArrayMesh,body:ArrayMesh,panel:ArrayMesh)->MeshInstance3D:
	var base:=Node3D.new()
	base.name="Precinct"+str(id+1)
	base.position=at+Vector3.UP*Relief.ground(at)
	base.rotation.y=atan2(out.x,out.z)
	g.city.add_child(base)
	var finish:Material=g.city.shopfronts.enamel
	if body:
		part(base,body,finish,.0)
		var deck:=part(base,apron(base),g.city.facade_sidewalk,.0)
		deck.name="Driveway"
		deck.scale=Vector3.ONE*14.
		deck.position.z=-3.45
		deck.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for side:float in [-1.,1.]:
			var x:=GARAGE_X+side*1.491
			for i in 4:stripe(base,x-.047,3.51-i*.79,.094,.79,GLITZ)
			for i in 6:stripe(base,x+side*.226-.118,3.49-i*.49,.236,.161,GLITZ)
		part(base,bake(),finish,160.)
		g.city.obstacle(base,Vector3(0.,1.,-3.705),Vector2(9.053,7.503))
		g.city.register_camera_prop(base,Vector3(.0,1.54,-3.65),Vector3(9.35,3.602,7.84))
	part(base,face,finish,342.)
	var gate:=part(base,panel,finish,342.)
	gate.position=Vector3(GARAGE_X,LINTEL,.267)
	g.city.obstacle(base,Vector3(0.,1.,.096),Vector2(8.904,.571))
	g.city.register_camera_prop(base,Vector3(.0,1.6,.305),Vector3(8.98,3.1,.649))
	_sign(base,"GAS CITY   /   AIR POLICE",Vector3(.0,2.862,.426),.427,5.215,MILK)
	_sign(base,title.to_upper(),Vector3(.0,2.421,.479),.154,1.958,GLITZ)
	_sign(base,"G C P D     /     %02d"%(id+1),Vector3(-2.688,1.24,.437),.146,1.035,MILK)
	for label:Label3D in base.find_children("*","Label3D",true,false):
		label.visibility_range_end=161.
		label.visibility_range_end_margin=10.
	return gate
