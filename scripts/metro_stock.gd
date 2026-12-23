extends "res://scripts/rail_civil.gd"

const ObjectValues := preload("res://scripts/object_values.gd")

const Line:=preload("res://scripts/metro_line.gd")
const IVORY:=Color("ecebdc")
const BLACK:=Color("0a1421")
const ALUMINUM:=Color("9faebe")
const RUBBER:=Color("20232e")
const NAVY:=Color("172b40")
const HONEY:=Color("ffbb35")
const LINER:=Color("bbc9cc")
const STOCK:=preload("res://assets/detail/carriages.res")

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
			_box(Vector3(s*1.424,1.006,.887*k),Vector3(.106,2.004,.105),HONEY,MAT)
		_box(Vector3(1.298*s,.038,0),Vector3(.324,.022,1.633),HONEY,WAY)
		_box(Vector3(1.211*s,-.139,0),Vector3(.587,.209,1.729),CHROME,STEELWORK)

func windows()->void:
	for k:float in [-1.,1.]:
		for s:float in [-1.,1.]:
			_box(Vector3(1.377*s,1.379,3.02*k),Vector3(.027,1.105,3.649),Color.WHITE,MAT)

# Stations and their interchange positions are route-specific. The
# printed labels are live children of the same car as these diagrams.
func diagrams(paint:Color)->void:
	for s:float in [-1.,1.]:
		for k:float in [-1.,1.]:
			var p:=Vector3(1.274*s,2.036,k*2.94)
			_box(p,Vector3(.056,.26,3.252),LINER,MAT)
			var stations:=6 if paint==Line.PAINT[0] else 4
			_box(p+Vector3(-.034*s,.031,0.),Vector3(.028,.042,2.671),paint,MAT)
			for j in stations:
				var z:float=(float(j)/(stations-1)-.5)*2.644*s
				if j==Line.HUB[0 if stations==6 else 1]:
					_box(p+Vector3(-.05*s,.031,z),Vector3(.03,.147,.144),Line.PAINT[1 if stations==6 else 0],SIGNAL)
				_box(p+Vector3(-.056*s,.031,z),Vector3(.033,.102,.102),INK_DOT,MAT)
				_box(p+Vector3(-.078*s,.031,z),Vector3(.02,.062,.061),WHITE,LAMP)
			for sign_z:float in [-1.552,1.552]:
				for dy in [-.103,.103]:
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

func _assembly(parent:Node3D,key:String,paint:Color,finish:Material,at:=Vector3.ZERO,reach:=.0)->MeshInstance3D:
	var mesh:ArrayMesh=STOCK.get_meta(key)
	var part:=_part(parent,mesh,finish,at,reach)
	part.name=key
	ObjectValues.write(part, "line_color",Vector3(paint.r,paint.g,paint.b))
	if reach==.0:shadow(part,mesh)
	return part

func _destination(parent:Node3D,line:Line,height:float,width:float)->void:
	_sign(parent,"A   BREEZY PINES",Vector3.ZERO,height,width,Line.TRIM[line.id])
	line.displays.append(parent.get_child(-1))

func install(host:Node3D,line:Line)->void:
	var shell=get_script().new()
	var maps=get_script().new()
	var glass=get_script().new()
	var tint:Color=Line.PAINT[line.id]
	shell.coach(tint)
	maps.diagrams(tint)
	glass.windows()
	var car_body:ArrayMesh=shell.bake()
	var trim:ArrayMesh=maps.bake()
	var screen:ArrayMesh=glass.bake()
	var window:=BoxMesh.new()
	window.size=Vector3(.017,.97,.598)
	line.car=Node3D.new()
	line.car.name="Line"+str(line.id)
	host.add_child(line.car)
	for i in 3:
		var anchor:=Vector3.BACK*(i-1)*Line.LENGTH
		var coach_body:=_part(line.car,car_body,host.finish,anchor)
		coach_body.name="Car"+str(i+1)
		_part(coach_body,trim,host.cabin,Vector3.ZERO,121.)
		_part(coach_body,screen,host.glazing,Vector3.ZERO,377.)
		_assembly(coach_body,"Ceiling",tint,host.cabin,Vector3.ZERO,121.)
		for k:float in [-1.,1.]:
			_assembly(coach_body,"Cooler",tint,host.finish,Vector3.BACK*2.433*k)
			_assembly(coach_body,"Bogie",tint,host.finish,Vector3.BACK*3.358*k)
		if i<2:_assembly(line.car,"Gangway",tint,host.cabin,anchor+Vector3.BACK*Line.LENGTH*.5)
		for s:float in [-1.,1.]:
			for k:float in [-1.,1.]:
				var bench:=_assembly(coach_body,"Bench",tint,host.cabin,Vector3.BACK*2.969*k,121.)
				var bay:=_assembly(coach_body,"Bay",tint,host.finish,Vector3.BACK*3.032*k,112.)
				if s<.0:
					bench.rotation.y=PI
					bay.rotation.y=PI
				var leaf:=_assembly(coach_body,"Leaf",tint,host.finish,Vector3(Line.LEAF_X*s,.0,.416*k))
				leaf.set_meta("closed",leaf.position.z)
				line.doors.append(leaf)
				_part(leaf,window,host.glazing,Vector3.UP*1.317,377.)
			for k in [-1.,1.]:
				var diagram:=Node3D.new()
				coach_body.add_child(diagram)
				diagram.position=Vector3(1.211*s,1.96,k*2.94)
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
		var face:=_assembly(line.car,"Cab",tint,host.finish,Vector3.BACK*side*(Line.LENGTH+5.103))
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
