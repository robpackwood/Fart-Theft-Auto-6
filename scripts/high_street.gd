extends "res://scripts/venue_mesh.gd"

# The same indexed fittings can appear on many addresses. The first indices
# describe the silhouette. Screws, rungs and ironwork disappear independently
# of the big platforms, using Godot's projected error at the current resolution.
const BLACK:=Color("222630")
const BLUE:=Color("425768")
const GALV:=Color("919896")
const HONEY:=Color("c29354")
const HIDE:=Color("82443a")
const WHITE:=Color("e6dfcc")
const LIGHT:=Color("ffe0a3")
const GREEN:=Color("47794a")
const SAND:=Color("b3a18a")
enum { TRIM=4, PATINA, SCREEN, LATH, POT, LEAF, COIL, LINEN, PLANK, GLASS, BEACON, PETAL }
var edge_count:=0
var medium_count:=0

func far_shape()->void:
	edge_count=triangles.size()

func mid_shape()->void:
	medium_count=triangles.size()

func mesh()->ArrayMesh:
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=positions
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_COLOR]=colors
	data[Mesh.ARRAY_TEX_UV]=styles
	data[Mesh.ARRAY_INDEX]=triangles
	var levels:={}
	if medium_count>edge_count and medium_count<triangles.size():levels[.046]=triangles.slice(0,medium_count)
	if edge_count>0 and edge_count<triangles.size():levels[.127]=triangles.slice(0,edge_count)
	var out:=ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],levels)
	return out

# A channel with a rectangular rather than a round section.
func beam(a:Vector3,b:Vector3,w:float,d:float,paint:Color,kind:int=PATINA)->void:
	var forward:=(b-a).normalized()
	var normal:=Vector3.BACK if absf(forward.z)<.85 else Vector3.RIGHT
	var u:=normal.cross(forward).normalized()*w*.5
	var v:=forward.cross(u).normalized()*d*.5
	_face(a-u+v,b-u+v,b+u+v,a+u+v,paint,kind)
	_face(a+u-v,b+u-v,b-u-v,a-u-v,paint,kind)
	_face(a+u+v,b+u+v,b+u-v,a+u-v,paint,kind)
	_face(a-u-v,b-u-v,b-u+v,a-u+v,paint,kind)

func landing(stair:bool)->void:
	# Riveted fire balcony, with a stair opening along the front edge.
	_box(Vector3(0,.037,.379),Vector3(4.46,.105,.826),BLACK,SCREEN)
	for j:float in [-1.,1.]:
		_box(Vector3(1.805*j,.034,1.035),Vector3(.84,.112,.604),BLUE,SCREEN)
		_box(Vector3(2.2*j,.032,.669),Vector3(.085,.18,1.369),BLUE,PATINA)
		_box(Vector3(2.196*j,.572,1.33),Vector3(.055,1.18,.056),BLACK,PATINA)
		_box(Vector3(2.196*j,1.15,.665),Vector3(.058,.054,1.382),BLUE,TRIM)
	_box(Vector3(0,1.15,1.325),Vector3(4.50,.058,.067),GALV,PATINA)
	_box(Vector3(0,.542,1.325),Vector3(4.44,.046,.049),BLUE,PATINA)
	if stair:
		for d:float in [.811,1.297]:
			beam(Vector3(-1.42,-.016,d),Vector3(1.42,3.064,d),.152,.081,BLACK)
			beam(Vector3(-1.42,.92,d),Vector3(1.42,4.,d),.051,.049,GALV)
	far_shape()
	if stair:
		for i in 16:
			var t:=(float(i)+.5)/16.
			var p:=Vector3(-1.42+t*2.84,t*3.08+.092,1.061)
			_box(p,Vector3(.201,.044,.52),BLUE,SCREEN)
			if i%3==0:
				for d:float in [.811,1.297]:
					_box(Vector3(p.x,p.y+.339,d),Vector3(.034,.98,.038),GALV,PATINA)
	else:
		_box(Vector3(0,.035,1.045),Vector3(2.79,.101,.55),BLUE,SCREEN)
	for j:float in [-1.,1.]:
		var x:=2.09*j
		beam(Vector3(x,-.726,.017),Vector3(x,0,1.271),.077,.088,BLUE)
		_box(Vector3(x,-.356,.056),Vector3(.098,.877,.117),BLACK)
		_box(Vector3(.763*j,.63,1.32),Vector3(.049,1.078,.046),BLUE,PATINA)
		for i in 3:_box(Vector3(x,.216+i*.319,.541),Vector3(.032,.029,1.071),BLUE)
	mid_shape()
	for i in range(-12,13):
		_box(Vector3(i*.17,.62,1.329),Vector3(.025,1.062,.025),BLUE,STEELWORK)
	for i in 6:
		for j:float in [-1.,1.]:
			_box(Vector3(2.19*j,.62,.205+i*.183),Vector3(.027,1.064,.026),BLUE)
			_box(Vector3(2.19*j,.072,.207+i*.18),Vector3(.095,.039,.039),GALV,STEELWORK)
	for i in 13:
		_box(Vector3((i-6)*.333,-.037,.346),Vector3(.043,.107,.728),BLACK,PATINA)

func veranda(full:bool)->void:
	# A cast concrete balcony with smoked sea glass or wrought iron infill.
	var half:=2.39 if full else 1.44
	var z:=1.338 if full else 1.058
	_box(Vector3(0,.056,z*.478),Vector3(2.*half,.178,z*1.085),WHITE,TRIM)
	_box(Vector3(0,.19,z),Vector3(2.*half,.11,.146),SAND,PADDING)
	_box(Vector3(0,1.143,z),Vector3(2.*half,.076,.085),HONEY,STEELWORK)
	for j:float in [-1.,1.]:
		_box(Vector3(j*(half-.061),.648,z),Vector3(.066,1.032,.072),BLACK,STEELWORK)
		_box(Vector3(j*(half-.061),1.143,z*.5),Vector3(.073,.077,z),WHITE,TRIM)
	if full:
		_box(Vector3(0,.675,z-.037),Vector3(2.*half-.13,.773,.051),Color("3f7480"),GLASS)
		for j:float in [-1.,1.]:
			_box(Vector3(j*(half-.062),.675,z*.5),Vector3(.051,.773,z-.05),Color("516b7b"),GLASS)
	else:
		_box(Vector3(0,.418,z),Vector3(2.*half-.11,.322,.05),BLUE,LATH)

	far_shape()
	for j:float in [-1.,1.]:
		_box(Vector3(.335*half*j,.655,z),Vector3(.05,.966,.083),BLUE,PATINA)
		_box(Vector3(j*(half-.18),-.057,z*.46),Vector3(.12,.175,z*.966),GALV)
		_box(Vector3(j*(half-.18),-.158,z*.776),Vector3(.25,.073,.256),LIGHT,LAMP)
	if full:
		_box(Vector3(-.59,.454,.526),Vector3(.914,.104,.596),HONEY,PLANK)
		for j:float in [-1.,1.]:
			_box(Vector3(-.59+j*.32,.296,.51),Vector3(.075,.332,.41),BLACK,PATINA)
		_box(Vector3(-1.39,.483,.49),Vector3(.429,.158,.509),WHITE,TRIM)
		_box(Vector3(-1.535,.732,.49),Vector3(.147,.602,.496),WHITE,TRIM)
		_planter(Vector3(1.51,.938,1.464),1.135)
	else:
		for j:float in [-1.,1.]:
			_box(Vector3(j*(half-.061),.399,z*.5),Vector3(.036,.312,z-.02),BLACK,LATH)
		_planter(Vector3(.763,.944,z+.116),.888)
		_cloth(z)
	mid_shape()
	if not full:
		for i in range(-7,8):
			_box(Vector3(i*.177,.712,z),Vector3(.024,.912,.028),BLACK,STEELWORK)
		for i in 6:
			for j:float in [-1.,1.]:
				_box(Vector3(j*(half-.061),.708,.15+i*.153),Vector3(.029,.888,.024),BLACK,STEELWORK)
	var bloom:=Vector3(1.51,1.081,1.464) if full else Vector3(.763,1.087,z+.116)
	_bouquet(bloom,1.06 if full else .78)

func _planter(p:Vector3,span:float)->void:
	_box(p,Vector3(span,.267,.226),HIDE,POT)
	_box(p+Vector3.UP*.117,Vector3(span+.047,.056,.26),HONEY,POT)
	_box(p+Vector3.UP*.14,Vector3(span-.037,.028,.206),Color("3d3022"),MAT)
	for j:float in [-1.,1.]:
		_box(p+Vector3(span*.354*j,0,-.008),Vector3(.046,.314,.265),BLACK,PATINA)
		_box(p+Vector3(span*.354*j,.109,-.102),Vector3(.046,.188,.074),BLACK,PATINA)

func _cloth(z:float)->void:
	# Looped over the rail. The loose side pleats towards the lower hem.
	var profile:=[Vector2(-.095,.816),Vector2(-.076,1.169),Vector2(-.048,1.209),Vector2(.046,1.208),
		Vector2(.073,1.174),Vector2(.086,.888),Vector2(.093,.617)]
	var prev:Array[Vector3]=[]
	for i in 18:
		var col:Array[Vector3]=[]
		var x:=-1.233+.055*i
		for uv:Vector2 in profile:
			var y:=uv.y+(.011*cos(i*1.433)+.019*i/17.)*maxf(0.,1.16-uv.y)
			var fold:=.051*sin(i*1.391)*(1.234-y)
			col.append(Vector3(x,y,z+uv.x+fold))
		if i>0:
			for k in range(profile.size()-1):
				_face(prev[k],prev[k+1],col[k+1],col[k],WHITE,LINEN)
				_face(col[k],col[k+1],prev[k+1],prev[k],SAND,LINEN)
		prev=col

func _leaf(a:Vector3,b:Vector3,span:Vector3,tint:Color,kind:int)->void:
	var mid:=a.lerp(b,.48)
	_face(a,mid+span,b,mid-span*.83,tint,kind)
	_face(a,mid-span*.83,b,mid+span,tint.darkened(.21),kind)

func _bouquet(p:Vector3,w:float)->void:
	for i in 30:
		var a:=p+Vector3(w*(float(i)/30.-.48),.0,.064*sin(4.1*i))
		var heading:=Vector3(cos(i*1.79),0,sin(i*1.79))
		var x:=heading.cross(Vector3.UP)
		var length:=.169+.174*absf(sin(3.834*i))
		var d:=(Vector3.UP*.79+heading*.61)*length
		var end:=a+d
		if i%4==1:
			end=a+Vector3(.034,.032,.16)
			var tip:=end+Vector3(.043,-length,.058)
			_leaf(end,tip,Vector3(.055,.023,.01),GREEN,LEAF)
			_leaf(tip,tip+Vector3(.096,-.19,.028),Vector3(-.048,.0,.021),GREEN,LEAF)
		_leaf(a,end,x*.043,GREEN,LEAF)
		var lateral:=a.lerp(end,.48)
		_leaf(lateral,end+x*.134,heading*.069,Color("65a442"),LEAF)
		_leaf(lateral,end-x*.128,heading*.046,Color("548829"),LEAF)
		if i%3==0:
			for j in 5:
				var ray:=Vector3.RIGHT.rotated(Vector3.UP,TAU*j/5.+i)
				var tip:=end+(ray+Vector3.UP*.71)*.085
				_leaf(end,tip,ray.cross(Vector3.UP)*.056,Color("f75c58"),PETAL)

func condenser()->void:
	# Folded sheet metal, a louvred intake, fan shroud and paired pipes.
	_box(Vector3(.0,.341,.28),Vector3(.96,.611,.414),WHITE,PADDING)
	_box(Vector3(.0,.67,.266),Vector3(1.,.073,.466),GALV,STEELWORK)
	_box(Vector3(-.156,.356,.497),Vector3(.544,.537,.041),BLUE,COIL)
	_box(Vector3(.346,.253,.498),Vector3(.182,.285,.036),BLACK,LATH)
	far_shape()
	for j:float in [-1.,1.]:
		_box(Vector3(j*.327,.016,.252),Vector3(.073,.065,.537),BLACK,PATINA)
		_box(Vector3(j*.327,.016,.052),Vector3(.066,.572,.089),BLUE,PATINA)
		beam(Vector3(j*.327,-.201,.082),Vector3(j*.327,.0,.471),.033,.041,BLUE)
		_box(Vector3(j*.484,.34,.28),Vector3(.021,.52,.33),BLUE,LATH)
	_box(Vector3(.346,.491,.495),Vector3(.188,.081,.029),BLUE,TRIM)
	_box(Vector3(.283,.498,.515),Vector3(.045,.019,.012),Color("58e1a2"),LAMP)
	for h:float in [.131,.233]:
		_bar(Vector3(-.467,h,.28),Vector3(-.655,h,.28),.024,HONEY)
		_bar(Vector3(-.655,h,.28),Vector3(-.655,h,0),.024,HONEY)
	mid_shape()
	for x:float in [-.383,.077,.413]:
		for y:float in [.124,.582]:
			_box(Vector3(x,y,.521),Vector3(.022,.023,.015),GALV,STEELWORK)

func fins()->void:
	# Solar screens spanning an office facade. Outermost posts carry lights.
	for j:float in [-1.,1.]:
		_box(Vector3(j*2.36,1.54,.167),Vector3(.125,3.08,.438),WHITE,TRIM)
		_box(Vector3(j*2.36,1.54,.392),Vector3(.04,3.082,.026),LIGHT,LAMP)
	_box(Vector3(0,.065,.264),Vector3(4.95,.226,.66),BLUE,PATINA)
	_box(Vector3(0,.213,.544),Vector3(4.95,.064,.093),WHITE,TRIM)
	far_shape()
	for x:float in [-1.59,-.793,.0,.793,1.59]:
		_box(Vector3(x,1.54,.112),Vector3(.067,3.08,.313),WHITE,TRIM)
		_box(Vector3(x,1.54,.275),Vector3(.034,3.08,.025),HONEY,STEELWORK)
	for i in 3:
		_box(Vector3(.0,.061,.174+i*.123),Vector3(4.79,.077,.061),HONEY,PATINA)
	mid_shape()
	for x:float in [-1.975,.0,1.975]:
		_box(Vector3(x,-.051,.305),Vector3(.432,.036,.167),LIGHT,LAMP)
	for h:float in [.337,2.819]:
		for j:float in [-1.,1.]:
			_box(Vector3(2.36*j,h,.399),Vector3(.107,.081,.04),BLUE,PATINA)
