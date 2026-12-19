extends "res://scripts/rail_civil.gd"

const Line:=preload("res://scripts/metro_line.gd")
const IVORY:=Color("ecebdc")
const BLACK:=Color("0a1421")
const ALUMINUM:=Color("9faebe")
const RUBBER:=Color("20232e")
const NAVY:=Color("172b40")
const HONEY:=Color("ffbb35")
const LINER:=Color("bbc9cc")
const GAUGE:=1.418
const EDGE:=5.17

# Extrude a rounded rectangle along the travel axis. The face, rolled
# edge, and side wall share one surface and the same material atlas.
func _pressed(at:Vector3,size:Vector3,radius:float,c:Color,kind:int=ENAMEL)->void:
	var outline:=PackedVector3Array()
	var arm:=size*.5-Vector3(radius,radius,.0)
	for i in 4:
		var v:=Vector3(arm.x if i==0 or i==3 else -arm.x,arm.y if i<2 else -arm.y,.0)
		for j in 6:
			var angle:float=(i+j*.2)*PI*.5
			outline.append(v+Vector3(cos(angle),sin(angle),0)*radius)
	var inset:=minf(radius*.31,minf(size.z*.23,.024))
	var tight:=Vector3(1.-2.*inset/size.x,1.-2.*inset/size.y,1.)
	for i in outline.size():
		var a:=outline[i-1]
		var b:=outline[i]
		var depth:=Vector3.BACK*size.z*.5
		var flank:=depth-Vector3.BACK*inset
		_face(at+a-flank,at+b-flank,at+b+flank,at+a+flank,c,kind)
		_face(at+a+flank,at+b+flank,at+b*tight+depth,at+a*tight+depth,c,kind)
		_face(at+b-flank,at+a-flank,at+a*tight-depth,at+b*tight-depth,c,kind)
		for end:float in [-1.,1.]:
			var start:=positions.size()
			for pt:Vector3 in [Vector3.ZERO,a*tight,b*tight]:
				positions.append(at+pt+depth*end)
				normals.append(Vector3.BACK*end)
				colors.append(c)
				styles.append(Vector2(kind,.0))
				radial.append(Vector2.ZERO)
			triangles.append_array(PackedInt32Array([start,start+2,start+1] if end>.0 else [start,start+1,start+2]))

func coach(paint:Color)->void:
	_box(Vector3(.0,-.178,.0),Vector3(2.879,.363,10.38),IRON,GROOVED)
	_box(Vector3(.0,-.035,.0),Vector3(2.86,.102,10.389),NAVY,CARPET)
	_box(Vector3(0,-.53,0),Vector3(2.71,.37,4.523),IRON,GRILLE)
	_pressed(Vector3(.0,2.412,.0),Vector3(2.937,.461,10.352),.223,IVORY)
	_box(Vector3(.0,2.594,.0),Vector3(2.242,.116,10.341),ALUMINUM,STEELWORK)
	for j in 2:
		for side:float in [-1.,1.]:
			_box(Vector3((.97-.122*j)*side,2.663,.0),Vector3(.076,.047,10.28),DRAB,TRACK)
	for k:float in [-1.,1.]:
		var vent:=Vector3(0,2.695,k*2.433)
		_box(vent,Vector3(1.51,.192,2.719),DRAB,GRILLE)
		_box(vent+Vector3.UP*.104,Vector3(1.384,.062,2.593),CHROME,STEELWORK)
		for n in 13:
			_box(vent+Vector3(.0,.142,(n-6)*.178),Vector3(1.046,.024,.097),IRON,GRILLE)
		var gear:=Vector3(0,-.521,3.358*k)
		_box(gear,Vector3(2.149,.45,2.16),BLACK,TRACK)
		_box(gear+Vector3.UP*.12,Vector3(2.487,.242,1.998),IRON,STEELWORK)
		for side:float in [-1.,1.]:
			for n in 2:
				var hub:=gear+Vector3(.726*side,-.119,.722*(1-2*n))
				var axis:=Vector3.RIGHT*side
				_bar(hub-axis*.107,hub+axis*.107,.315,IRON,STEELWORK)
				_bar(hub,hub+axis*.13,.273,DRAB,STEELWORK)
				_bar(hub,hub+axis*.435,.124,RUBBER,TRACK)
			_box(gear+Vector3(side*1.122,-.08,0),Vector3(.148,.309,2.084),DRAB,GROOVED)
	# Full width passenger doors sit in the central bay of each side.
	for s:float in [-1.,1.]:
		var x:=s*1.37
		_box(Vector3(s*1.384,2.249,0),Vector3(.167,.33,10.341),IVORY,ENAMEL)
		_box(Vector3(s*1.412,2.072,0),Vector3(.133,.226,10.341),NAVY,MAT)
		_box(Vector3(s*1.481,2.307,0),Vector3(.035,.074,10.348),paint,ENAMEL)
		_box(Vector3(s*1.415,-.209,0),Vector3(.121,.255,10.35),paint,ENAMEL)
		for k:float in [-1.,1.]:
			var center:=Vector3(x,.396,k*3.004)
			_box(center,Vector3(.171,.842,4.348),IVORY,FLUTES)
			_box(center+Vector3(.093*s,.289,0),Vector3(.042,.449,4.341),paint,ENAMEL)
			_box(center+Vector3(.094*s,.414,0),Vector3(.055,.094,4.346),NAVY,MAT)
			_box(center+Vector3(.096*s,-.184,0),Vector3(.048,.068,4.344),paint,ENAMEL)
			_box(center+Vector3(.109*s,-.28,0),Vector3(.047,.032,4.351),NAVY,TRACK)
			_box(center+Vector3(.114*s,.34,0),Vector3(.024,.023,4.348),IVORY,STEELWORK)
			for t in [1.18,3.02,4.86]:
				var panel:=Vector3(1.47*s,.184,t*k)
				_box(panel,Vector3(.03,.47,.031),DRAB,STEELWORK)
				_box(panel+Vector3(0,.877,0),Vector3(.042,1.077,.062),DRAB,STEELWORK)
				for n in [.023,.41]:
					_bar(Vector3(1.485*s,n,t*k),Vector3(1.498*s,n,t*k),.014,ALUMINUM)
			if k*s<0.:
				var screen:=Vector3(1.481*s,2.085,k*2.173)
				_box(screen,Vector3(.024,.296,1.873),ALUMINUM,STEELWORK)
				_box(screen+Vector3.RIGHT*s*.016,Vector3(.024,.248,1.83),BLACK,MATRIX)
			_box(Vector3(x,1.34,3.02*k),Vector3(.178,1.142,.237),NAVY,MAT)
			_box(Vector3(x,1.34,4.993*k),Vector3(.178,1.142,.354),NAVY,MAT)
			_box(Vector3(x,1.34,1.053*k),Vector3(.178,1.142,.434),NAVY,MAT)
			for j in 2:
				var bay:=Vector3(x,1.386,(2.086+1.892*j)*k)
				for d:float in [-1.,1.]:
					_box(bay+Vector3(0,d*.526,0),Vector3(.184,.143,1.886),NAVY,MAT)
					_box(bay+Vector3(0,0,d*.799),Vector3(.184,.942,.074),RUBBER,MAT)
				_box(bay+Vector3(.065*s,.303,0),Vector3(.081,.044,1.604),ALUMINUM,STEELWORK)
				for d:float in [-1.,1.]:
					_box(bay+Vector3(s*.052,d*.459,.0),Vector3(.117,.028,1.571),DRAB,STEELWORK)
			_box(Vector3(s*1.424,1.006,.887*k),Vector3(.106,2.004,.105),HONEY,MAT)
		_box(Vector3(1.298*s,.038,0),Vector3(.324,.022,1.633),HONEY,WAY)
		_box(Vector3(1.211*s,-.139,0),Vector3(.587,.209,1.729),CHROME,STEELWORK)

func windows()->void:
	for k:float in [-1.,1.]:
		for s:float in [-1.,1.]:
			_box(Vector3(1.377*s,1.379,3.02*k),Vector3(.027,1.105,3.649),Color.WHITE,MAT)

func nose(paint:Color)->void:
	# Wrapped metal cowl, bowed panes and recessed destination panel.
	_pressed(Vector3(0,1.142,.031),Vector3(2.944,3.012,.285),.244,IVORY)
	_pressed(Vector3(0,1.577,.143),Vector3(2.824,1.956,.19),.271,NAVY)
	_pressed(Vector3(0,1.664,.199),Vector3(2.709,1.677,.132),.19,BLACK,MAT)
	_pressed(Vector3(0,2.225,.253),Vector3(2.326,.374,.067),.079,DRAB,STEELWORK)
	_pressed(Vector3(0,2.225,.285),Vector3(2.25,.316,.032),.055,BLACK,MATRIX)
	_pressed(Vector3(0,.532,.185),Vector3(2.929,.776,.285),.187,paint)
	_pressed(Vector3(0,.137,.247),Vector3(2.903,.412,.17),.152,NAVY)
	_pressed(Vector3(0,.143,.32),Vector3(2.576,.284,.084),.094,DRAB,SHUTTERS)
	_box(Vector3(0,.352,.327),Vector3(2.668,.058,.048),IVORY,ENAMEL)
	_pressed(Vector3(0,-.161,.191),Vector3(2.776,.367,.298),.118,RUBBER,GRILLE)
	_pressed(Vector3(0,-.291,.29),Vector3(2.17,.212,.196),.091,DRAB,TRACK)
	_box(Vector3(0,-.406,.257),Vector3(.582,.322,.532),BLACK,TRACK)
	_pressed(Vector3(0,-.386,.55),Vector3(.44,.283,.124),.063,DRAB,GROOVED)
	for side:float in [-1.,1.]:
		var glass:=Vector3(.651*side,1.487,.274)
		_pressed(glass,Vector3(1.21,1.038,.069),.128,Color("172f42"),WINDSCREEN)
		var front:=Vector3(1.009*side,.614,.337)
		_pressed(front,Vector3(.736,.327,.119),.14,ALUMINUM,STEELWORK)
		_pressed(front+Vector3.BACK*.064,Vector3(.687,.292,.05),.121,BLACK,MAT)
		_pressed(front+Vector3(.279*side,.0,.095),Vector3(.059,.145,.023),.029,AMBER,SIGNAL)
		_box(front+Vector3(-.021*side,.083,.094),Vector3(.46,.025,.016),LIGHT,LENS_GRID)
		for i in 2:
			var lens:=front+Vector3((-.155+.226*i)*side,-.026,.089)
			_pressed(lens,Vector3(.211,.137,.029),.052,CHROME,STEELWORK)
			_pressed(lens+Vector3.BACK*.017,Vector3(.173,.105,.027),.041,LIGHT,LENS_GRID)
		_bar(Vector3(.814*side,.961,.359),Vector3(.426*side,1.381,.36),.019,BLACK,STEELWORK)
		_bar(Vector3(.76*side,1.481,.366),Vector3(.23*side,1.299,.373),.021,BLACK,STEELWORK)
		_bar(Vector3(.814*side,.961,.291),Vector3(.814*side,.961,.376),.046,DRAB)
		for j in 3:
			_box(Vector3((.652+.204*j)*side,.134,.372),Vector3(.039,.307,.03),IRON,TRACK)
		_box(Vector3(1.136*side,-.179,.339),Vector3(.258,.084,.024),CAUTION,HAZARD)
		_bar(Vector3(side*.389,-.217,.281),Vector3(side*.311,-.61,.34),.032,RUBBER)
		_bar(Vector3(side*.311,-.61,.34),Vector3(side*.134,-.553,.443),.031,RUBBER)
		_bar(Vector3(side*.074,-.395,.591),Vector3(side*.074,-.395,.623),.046,BLACK)
	_box(Vector3(0,1.158,-.172),Vector3(1.363,2.284,.083),ALUMINUM,STEELWORK)
	_box(Vector3(0,1.32,-.249),Vector3(.893,.844,.087),NAVY,MAT)
	_box(Vector3(0,2.118,-.249),Vector3(1.301,.252,.106),BLACK,MAT)

func bellows()->void:
	for i in 9:
		var z:=(i-4)*.068
		var x:=.701 if i%2 else .664
		_box(Vector3(.0,2.206,z),Vector3(x*2+.204,.218,.071),RUBBER if i%2 else IRON,MAT)
		for s in [-1.,1.]:
			_box(Vector3(s*x,1.111,z),Vector3(.191,2.226,.071),RUBBER if i%2 else IRON,MAT)
	_box(Vector3(.0,-.026,.0),Vector3(1.369,.107,.757),DRAB,GROOVED)
	for s in [-1.,1.]:
		_box(Vector3(s*1.039,1.146,0),Vector3(.844,2.343,.287),IRON,GROOVED)
		for k in [-1.,1.]:
			_box(Vector3(s*1.042,1.166,.228*k),Vector3(.789,2.312,.129),LINER,STEELWORK)
			_box(Vector3(s*.644,1.109,.304*k),Vector3(.052,2.219,.064),HONEY,MAT)

func door(paint:Color)->void:
	_box(Vector3(0,.41,0),Vector3(.074,.821,.834),ALUMINUM,FLUTES)
	_box(Vector3(0,.649,0),Vector3(.078,.306,.833),paint,ENAMEL)
	_box(Vector3(0,1.897,0),Vector3(.074,.171,.834),ALUMINUM,STEELWORK)
	for k in [-1.,1.]:
		_box(Vector3(.0,1.307,.359*k),Vector3(.075,1.047,.116),ALUMINUM,STEELWORK)
		_box(Vector3(.0,1.036,.394*k),Vector3(.091,1.991,.039),RUBBER,MAT)
		_box(Vector3(.0,1.306,.304*k),Vector3(.078,1.011,.035),BLACK,MAT)
	_box(Vector3(0,.11,0),Vector3(.082,.077,.734),CAUTION,HAZARD)
	_box(Vector3(0,1.919,0),Vector3(.079,.041,.39),AMBER,SIGNAL)
	for n in [.814,1.807]:_box(Vector3(0,n,.0),Vector3(.079,.067,.616),RUBBER,MAT)

func seating(paint:Color)->void:
	for s:float in [-1.,1.]:
		_box(Vector3(.729*s,2.288,0),Vector3(.273,.108,10.239),CHROME,STEELWORK)
		_box(Vector3(.726*s,2.229,0),Vector3(.182,.033,10.155),WHITE,LAMP)
		_box(Vector3(.489*s,.026,0),Vector3(.039,.009,10.345),TILE,WAY)
		_bar(Vector3(.691*s,1.998,-4.671),Vector3(.691*s,1.998,4.671),.023,CHROME)
		for k:float in [-1.,1.]:
			var bench:=Vector3(1.089*s,.466,2.969*k)
			_box(bench-Vector3.UP*.113,Vector3(.447,.206,3.477),IRON,MAT)
			_box(bench+Vector3(.022*s,-.334,0),Vector3(.377,.306,3.391),DRAB,GRILLE)
			for j in 6:
				var seat:=bench+Vector3(0,0,(j-2.5)*.571)
				var cloth:=paint if j not in [0,5] else Color("396490")
				_box(seat,Vector3(.502,.127,.542),cloth,SEAT)
				_box(seat+Vector3(.185*s,.202,0),Vector3(.116,.36,.542),cloth,SEAT)
				_box(seat+Vector3(-.215*s,.024,0),Vector3(.091,.13,.541),cloth.lightened(.152),SEAT)
				if j%2:continue
				var loop:=seat+Vector3(-.402*s,1.427,0)
				_bar(loop+Vector3.UP*.108,loop,.019,IRON,MAT)
				for end in [-1.,1.]:
					_bar(loop,loop+Vector3(0,-.137,.069*end),.015,HONEY,MAT)
				_bar(loop+Vector3(0,-.137,.069),loop+Vector3(0,-.137,-.069),.016,HONEY,MAT)
			for z in [1.034,4.855]:
				var bar:=Vector3(.744*s,0,z*k)
				_bar(bar,bar+Vector3.UP*2.334,.027,HONEY,MAT)
				_bar(bar+Vector3.UP*.859,bar+Vector3(.533*s,.859,0),.02,CHROME)
				_box(bar+Vector3(.284*s,.422,0),Vector3(.524,.738,.067),LINER,STEELWORK)
			var p:=Vector3(1.274*s,2.117,k*2.94)
			_box(p,Vector3(.056,.324,3.252),LINER,MAT)
			var stations:=6 if paint==Line.PAINT[0] else 4
			_box(p+Vector3(-.034*s,.031,0.),Vector3(.028,.042,2.671),paint,MAT)
			for j in stations:
				var z:float=(float(j)/(stations-1)-.5)*2.644*s
				if j==Line.HUB[0 if stations==6 else 1]:
					_box(p+Vector3(-.05*s,.031,z),Vector3(.03,.147,.144),Line.PAINT[1 if stations==6 else 0],SIGNAL)
				_box(p+Vector3(-.056*s,.031,z),Vector3(.033,.102,.102),INK_DOT,MAT)
				_box(p+Vector3(-.078*s,.031,z),Vector3(.02,.062,.061),WHITE,LAMP)
			for sign_z:float in [-1.552,1.552]:
				for dy in [-.121,.121]:
					var bolt:=p+Vector3(-s*.028,dy,sign_z)
					_bar(bolt,bolt-Vector3.RIGHT*s*.012,.018,DRAB)
		_box(Vector3(1.288*s,2.114,0),Vector3(.133,.201,1.626),BLACK,MAT)
		_box(Vector3(1.21*s,2.08,0),Vector3(.04,.04,1.397),AMBER,SIGNAL)
const INK_DOT:=Color("182631")

func _part(parent:Node3D,mesh:Mesh,finish:Material,at:=Vector3.ZERO,reach:=.0)->MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.mesh=mesh
	part.material_override=finish
	part.position=at
	part.visibility_range_end=reach
	if reach>0.:part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part

func _destination(parent:Node3D,line:Line,height:float,width:float)->void:
	_sign(parent,"A   BREEZY PINES",Vector3.ZERO,height,width,Line.TRIM[line.id])
	line.displays.append(parent.get_child(-1))

func install(host:Node3D,line:Line)->void:
	var shell=get_script().new()
	var seats=get_script().new()
	var glass=get_script().new()
	var end=get_script().new()
	var portal=get_script().new()
	var link=get_script().new()
	var tint:Color=Line.PAINT[line.id]
	shell.coach(tint)
	seats.seating(tint)
	glass.windows()
	end.nose(tint)
	portal.door(tint)
	link.bellows()
	var car_body:ArrayMesh=shell.bake()
	var trim:ArrayMesh=seats.bake()
	var screen:ArrayMesh=glass.bake()
	var cab:ArrayMesh=end.bake()
	var gate:ArrayMesh=portal.bake()
	var join:ArrayMesh=link.bake()
	var window:=BoxMesh.new()
	window.size=Vector3(.027,.992,.644)
	line.car=Node3D.new()
	line.car.name="Line"+str(line.id)
	host.add_child(line.car)
	for i in 3:
		var anchor:=Vector3.BACK*(i-1)*Line.LENGTH
		var coach_body:=_part(line.car,car_body,host.finish,anchor)
		coach_body.name="Car"+str(i+1)
		_part(coach_body,trim,host.cabin,Vector3.ZERO,121.)
		_part(coach_body,screen,host.glazing,Vector3.ZERO,377.)
		if i<2:_part(line.car,join,host.cabin,anchor+Vector3.BACK*Line.LENGTH*.5)
		for s:float in [-1.,1.]:
			for k:float in [-1.,1.]:
				var leaf:=_part(coach_body,gate,host.finish,Vector3(1.504*s,.0,.416*k))
				leaf.set_meta("closed",leaf.position.z)
				line.doors.append(leaf)
				_part(leaf,window,host.glazing,Vector3.UP*1.317,377.)
			for k in [-1.,1.]:
				var diagram:=Node3D.new()
				coach_body.add_child(diagram)
				diagram.position=Vector3(1.211*s,2.035,k*2.94)
				diagram.rotation.y=-s*PI*.5
				var count:int=Line.PLACES[line.id].size()
				for j in count:
					var x:float=(float(j)/(count-1)-.5)*2.644
					_sign(diagram,Line.PLACES[line.id][j].to_upper(),Vector3.RIGHT*x,.072,.452,BLACK)
					diagram.get_child(-1).set_meta("fine_type",true)
			var logo:=Node3D.new()
			coach_body.add_child(logo)
			logo.position=Vector3(1.494*s,.643,2.6*s)
			logo.rotation.y=s*PI*.5
			_sign(logo,"GAS CITY   /   "+("A" if line.id==0 else "B")+"0"+str(i+1),Vector3.ZERO,.19,2.432,WHITE)
			var board:=Node3D.new()
			coach_body.add_child(board)
			board.position=Vector3(1.518*s,2.086,-2.173*s)
			board.rotation.y=s*PI*.5
			_destination(board,line,.184,1.639)
			var number:=Node3D.new()
			coach_body.add_child(number)
			number.position=Vector3(1.202*s,2.106,0)
			number.rotation.y=-s*PI*.5
			_sign(number,"CAR 0"+str(i+1),Vector3.ZERO,.109,1.32,WHITE)
		var glow:=OmniLight3D.new()
		glow.position=Vector3(.0,2.113,.0)
		glow.light_color=Color("ebfaff")
		glow.light_energy=1.21
		glow.light_specular=.352
		glow.omni_range=4.941
		glow.distance_fade_enabled=true
		glow.distance_fade_begin=32.
		glow.distance_fade_length=12.
		coach_body.add_child(glow)
	line.head=host.finish
	line.tail=host.tail
	for side:float in [-1.,1.]:
		var face:=_part(line.car,cab,host.finish,Vector3.BACK*side*(Line.LENGTH+5.103))
		face.rotation.y=.0 if side>0. else PI
		line.ends.append(face)
		var light:=SpotLight3D.new()
		face.add_child(light)
		light.position=Vector3(0,.61,.454)
		light.rotation=Vector3(-.154,PI,0.)
		light.light_color=Color("cbe5ff")
		light.light_energy=3.1
		light.spot_angle=24.
		light.spot_range=19.8
		light.distance_fade_enabled=true
		light.distance_fade_begin=52.
		light.distance_fade_length=18.
		line.lamps.append(light)
		var board:=Node3D.new()
		face.add_child(board)
		board.position=Vector3(0,2.224,.318)
		_destination(board,line,.23,2.048)
		_sign(face,"G  C",Vector3(0,.618,.355),.256,1.142,WHITE)
		var notice:=Node3D.new()
		face.add_child(notice)
		notice.rotation.y=PI
		_sign(notice,"NO PASSING GAS",Vector3(.0,2.12,.323),.158,1.208,HONEY)
	for label:Label3D in line.car.find_children("*","Label3D",true,false):
		label.visibility_range_end=6.1 if label.has_meta("fine_type") else 89.
	line.update_displays()
	line._pose()
