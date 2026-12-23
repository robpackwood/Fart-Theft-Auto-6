extends "res://scripts/pier_parts.gd"

# Mesh library for the backup turbine at Gas City Nuclear.
# Local +Z points out to sea, toward the person climbing the ladder.
const Type:=preload("res://scripts/air_type.gd")
const BRASS:=Color("e79749")
const CHILI:=Color("da3125")
const MINT:=Color("78faca")
const CHEESE:=Color("ffcb18")
const NIGHT:=Color("0f2130")
const MID:=Color("156874")
const SIGNAL:=Color("ff531c")
const BLUE:=Color("449aec")
const HALF:=PI*.5

static func print_plate(root:Node3D,p:Vector3,message:String,height:float,width:float,dye:Color,narrow:=true)->Label3D:
	var tag:=Label3D.new()
	tag.font=Type.NARROW if narrow else Type.HEAD
	tag.font_size=94
	tag.text=message
	tag.modulate=dye
	tag.outline_size=0
	tag.pixel_size=minf(height/94.,width/tag.font.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,94).x)
	tag.position=p
	tag.double_sided=false
	tag.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	tag.alpha_cut=Label3D.ALPHA_CUT_OPAQUE_PREPASS
	tag.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(tag)
	return tag

func seam(center:Vector3,radius:float,thickness:float,dye:Color,kind:int=STEELWORK,vertical:=false)->void:
	var ring:=[]
	for i in 11:
		var a:float=i*TAU/10.
		ring.append_array([sin(a)*thickness,radius+cos(a)*thickness])
	lathe(center,ring,dye,kind,52,HALF if vertical else .0)

func fenders()->void:
	for side:float in [-1.,1.]:
		# A pair of protective fenders leave a slot for swimmers.
		var pontoon:=Vector3(side*2.285,-6.82,1.152)
		pad_mesh(pontoon,Vector3(1.753,1.421,3.34),NIGHT,MAT,.34)
		for j in 3:
			var f:=pontoon+Vector3.BACK*((j-1)*1.312)
			cap(f,.515,1.01,STEEL,CASTING,16)
			cap(f+Vector3.UP*.955,.56,.13,IRON,MAT,16)
		pad_mesh(pontoon+Vector3.UP*1.172,Vector3(1.987,.293,3.631),GOLD,MAT,.059)
		for j in 8:
			_box(pontoon+Vector3(0,1.331,(j-3.5)*.427),Vector3(1.91,.037,.398),IRON,MAT)
		for edge:float in [-1.,1.]:
			_box(pontoon+Vector3(.943*edge,1.388,0),Vector3(.088,.12,3.574),CHEESE,LAMP)
		var lamp:=pontoon+Vector3(side*.692,1.32,1.518)
		cap(lamp,.172,1.11,TEAL,MAT,16)
		cap(lamp+Vector3.UP*1.06,.201,.55,MINT,LAMP,16)
		cap(lamp+Vector3.UP*1.604,.238,.057,NIGHT,MAT,16)
		for k in range(3):
			var q:=Vector3(side*1.821,-2.25-k*1.01,-.39)
			_box(q,Vector3(1.694,.93,.087),NIGHT,MAT)
			for j:float in [-1.,1.]:
				_bar(q+Vector3(.624*j,-.227,.086),q+Vector3(.0,.225,.086),.09,CHEESE,LAMP)
		# Thrown line and a lifebuoy.
		var safe:=Vector3(side*1.961,-.894,-.264)
		seam(safe,.513,.13,SIGNAL,MAT,true)
		for i in 4:
			var a:=TAU*i/4.
			var r:=Vector3(sin(a),cos(a),0)
			var v:=Vector3(r.y,-r.x,0)
			_bar(safe+r*.505-v*.102,safe+r*.505+v*.102,.148,WHITE)
		seam(safe,.682,.013,PORCELAIN,MAT,true)
		_bar(safe+Vector3.UP*.61,safe+Vector3(0,.61,-.405),.041,IRON)

# The foot plate, seat and handles are in the same space as ride_pose.
const SEAT:=.665
const GRIP:=Vector3(.351,.908,.345)
const ROTOR:=Vector3(1.215,1.073,-.339)
const TAP:=Vector3(.689,1.702,-.378)
const CONTACT:=Vector3(.312,1.757,-.618)

func dais()->void:
	pad_mesh(Vector3(0,.063,.048),Vector3(4.17,.124,2.14),NIGHT,MAT,.057)
	pad_mesh(Vector3(0,.113,.048),Vector3(4.083,.046,2.091),MID,MAT,.022)
	_box(Vector3(0,.136,.901),Vector3(3.963,.033,.043),CHEESE,LAMP)
	for i in range(-16,17):
		_box(Vector3(i*.118,.14,.989),Vector3(.053,.017,.083),CHEESE if i%2 else NIGHT,MAT)
	for side:float in [-1.,1.]:
		for n in 5:
			var p:=Vector3((.378+.321*n)*side,.133,.509)
			pad_mesh(p,Vector3(.295,.041,.586),IRON,STEELWORK,.012)
			for a in range(-6,7):
				_box(p+Vector3(0,.023,.041*a),Vector3(.246,.006,.012),JET,MAT)
		var foot:=Vector3(.154*side,.154,.482)
		pad_mesh(foot,Vector3(.209,.057,.391),JET,MAT,.024)
		for n in 11:_box(foot+Vector3(0,.03,(n-5)*.032),Vector3(.173,.008,.011),STEEL,STEELWORK)
		for j in 3:
			var hold:=Vector3((1.985-j*.61)*side,.14,.831)
			cap(hold,.031,.025,STEEL,STEELWORK,6)
		var offset:=Vector3(side*2.183,.005,0)
		for j in 4:
			var post:=offset+Vector3.BACK*(1.+j*1.41)
			cap(post,.122,.059,IRON,STEELWORK,8)
			cap(post,.042,1.099,GOLD,MAT,10)
			cap(post+Vector3.UP*1.074,.061,.094,WHITE,LAMP,12)
		for y:float in [.524,1.033]:
			_bar(offset+Vector3(0,y,.988),offset+Vector3(0,y,5.26),.04,GOLD,MAT)
		for j in range(7):
			var arrow:=Vector3(.0,.011,1.58+j*.557)
			_bar(arrow,arrow+Vector3(side*.281,0,.19),.022,GOLD,MAT)
	# Back panel. Rounded corners, two recessed brass name strips.
	pad_mesh(Vector3(0,1.126,-.817),Vector3(3.941,2.21,.349),MID,MAT,.16)
	pad_mesh(Vector3(0,1.137,-.716),Vector3(3.817,2.046,.18),NIGHT,MAT,.089)
	for y:float in [.264,1.92,2.109]:
		_box(Vector3(0,y,-.601),Vector3(3.56,.018,.048),GILT,STEELWORK)
	for s:float in [-1.,1.]:
		for i in 9:
			var q:=Vector3(s*1.844,.318+i*.211,-.639)
			cap(q,.023,.047,BRASS,STEELWORK,6,HALF)
	_shell()

func _shell()->void:
	# Porcelain intake bowl with brass mounting collar and dark gasket.
	var p:=Vector3.ZERO
	lathe(p,[.135,.28,.165,.29,.187,.281,.226,.179,.38,.173],PORCELAIN,PADDING,40)
	seam(Vector3.UP*.184,.238,.022,BRASS)
	shape([[.251,.13,.17,-.018],[.302,.21,.249,.012],[.38,.26,.307,.023],
		[.451,.271,.331,.027],[.47,.269,.323,.027],[.479,.187,.233,.027],[.39,.149,.219,.027]],
		Color("f4f4e6"),PADDING,.0,48)
	shape([[.472,.265,.326,.023],[.499,.284,.337,.025],[.537,.265,.328,.027],
		[.542,.18,.231,.027],[.53,.166,.217,.027],[.476,.173,.22,.027]],NIGHT,MAT,.0,54)
	shape([[.48,.278,.337,.025],[.498,.286,.343,.025],[.507,.284,.341,.025]],BRASS,STEELWORK,.0,54)
	pad_mesh(Vector3(0,.745,-.394),Vector3(.582,.683,.361),PORCELAIN,MAT,.093)
	pad_mesh(Vector3(0,1.087,-.394),Vector3(.62,.08,.386),WHITE,MAT,.039)
	for side:float in [-1.,1.]:
		var grip:=Vector3(side*GRIP.x,GRIP.y,GRIP.z)
		var post:=grip+Vector3(0,-.765,-.371)
		cap(post,.082,.218,IRON,STEELWORK)
		curve([post,post+Vector3.UP*.478,post+Vector3(.0,.561,.079),grip+Vector3(.0,-.198,-.049),grip+Vector3.DOWN*.129,grip],
			[.038,.038,.039,.04,.032,.032],BRASS,.0,STEELWORK,16)
		cap(grip+Vector3.DOWN*.119,.037,.241,CHARCOAL,MAT,24)
		for j in 9:seam(grip+Vector3.UP*(j-4)*.024,.036,.003,IRON,MAT)
		cap(grip+Vector3.UP*.104,.044,.028,GILT,STEELWORK)
		oval(grip+Vector3.UP*.126,Vector3(.037,.019,.037),RED,.0,.0,LAMP,18)
		_pipework(side)
		housing(Vector3(ROTOR.x*side,ROTOR.y,ROTOR.z))
	# Three little breaker windows above the operator.
	for i in 3:
		var socket:=CONTACT+Vector3.RIGHT*((i-2)*CONTACT.x)
		pad_mesh(socket,Vector3(.274,.171,.084),GILT,STEELWORK,.032)
		pad_mesh(socket+Vector3.BACK*.037,Vector3(.241,.131,.071),JET,MAT,.031)

func _pipework(side:float)->void:
	var line:=[]
	for point:Vector3 in [Vector3(.053,.266,.0),Vector3(.669,.266,.0),Vector3(.815,.394,.0),
			Vector3(.815,.599,-.426),Vector3(1.152,.557,-.491)]:line.append(point*Vector3(side,1,1))
	curve(line,[.117,.119,.118,.117,.12],BRASS,.0,STEELWORK,16)
	for n in 4:
		var start:=Vector3(side*(.362+n*.092),.265,-.003)
		_bar(start-Vector3.RIGHT*.021,start+Vector3.RIGHT*.021,.141,STEEL if n else TEAL)
	var rise:=Vector3(side*1.739,.151,-.302)
	cap(rise,.126,1.693,BRASS,STEELWORK,28)
	for i in 5:
		seam(rise+Vector3.UP*(.144+i*.36),.121,.024,GILT)
	for i in 10:
		var origin:=rise+Vector3(0,.411+i*.07,.135)
		_box(origin,Vector3(.141,.044,.03),NIGHT,MAT)
	var head:=rise+Vector3.UP*1.669
	seam(head,.149,.032,NIGHT,MAT)
	cap(head,.167,.145,TEAL,MAT,24)
	cap(head+Vector3.UP*.136,.124,.145,AMBER,LAMP,24)
	oval(head+Vector3.UP*.282,Vector3(.124,.096,.124),AMBER,.0,.0,LAMP,22)
	var dial_pos:=Vector3(TAP.x*side,TAP.y,TAP.z)
	cap(dial_pos+Vector3.FORWARD*.232,.161,.229,IRON,STEELWORK,24,HALF)
	cap(dial_pos,.135,.017,ALLOY,MAT,40,HALF)
	seam(dial_pos,.145,.023,BRASS,STEELWORK,true)
	for k in range(17):
		var a:=lerpf(-2.312,2.312,k/16.)
		var u:=Vector3(sin(a),cos(a),.0)
		var center:=dial_pos+Vector3.BACK*.022
		_bar(center+u*(.083 if k%4==0 else .096),center+u*.12,.0065 if k%4==0 else .003,CHILI if k>12 else CHARCOAL,MAT)
	oval(dial_pos+Vector3.BACK*.032,Vector3(.024,.024,.018),IRON,.0,.0,STEELWORK,16)

func housing(p:Vector3)->void:
	cap(p+Vector3.FORWARD*.267,.466,.138,DARK,MAT,48,HALF)
	lathe(p,[-.256,.497,.106,.495,.159,.471,.16,.44,-.17,.435],MID,MAT,58,HALF)
	seam(p+Vector3.BACK*.142,.467,.025,BRASS,STEELWORK,true)
	for j in 3:seam(p+Vector3.BACK*.163,.139+j*.116,.006,IRON,STEELWORK,true)
	for i in 8:
		var at:=Vector3(cos(TAU*i*.125),sin(TAU*i*.125),0)
		var lug:=p+at*.462+Vector3.BACK*.154
		_bar(p+Vector3.BACK*.169+at*.081,lug,.008,STEEL)
		cap(lug,.022,.025,STEEL,STEELWORK,6,HALF)
	cap(p+Vector3.BACK*.089,.103,.096,IRON,STEELWORK,24,HALF)
	cap(p+Vector3.BACK*.184,.061,.028,BRASS,STEELWORK,8,HALF)
	_box(p+Vector3(.0,.683,-.23),Vector3(.59,.208,.168),DEEP,MAT)

func rotor()->void:
	cap(Vector3.FORWARD*.101,.127,.204,IRON,STEELWORK,40,HALF)
	for i in 9:
		# Twisted vanes widen and sweep as they approach the casing.
		var basis:=Basis(Vector3.BACK,i*TAU/9.)
		var prior:=[]
		for k in 11:
			var t:=k*.1
			var a:=Vector3(.063*t*t,.094+.32*t,.0)
			var edge:=Vector3(.024+.059*t,.002-.01*t,.043-.029*t)
			var rim:=[basis*(a-edge),basis*(a+edge)]
			if k>0:
				var c:=CHEESE if k>8 else STEEL
				_face(prior[0],prior[1],rim[1],rim[0],c,STEELWORK)
				_face(prior[1],prior[0],rim[0],rim[1],c,STEELWORK)
			prior=rim

func pressure()->void:
	_bar(Vector3.DOWN*.021,Vector3.UP*.109,.0075,CHILI,MAT)

func switch_light()->void:
	pad_mesh(Vector3.ZERO,Vector3(.203,.091,.042),MINT,LAMP,.015)

func label_board(parent:Node3D)->void:
	print_plate(parent,Vector3(0,2.014,-.567),"GAS  CITY    •    EMERGENCY  STOOL",.17,2.207,WHITE)
	for j in 2:
		var side:=j*2-1
		print_plate(parent,Vector3(ROTOR.x*side,1.753,-.474),"INTAKE" if not j else "OUTPUT",.161,.522,CHEESE)
		print_plate(parent,Vector3(side*1.137,.392,.019),"DO NOT" if not j else "FLUSH",.124,.578,WHITE)
		_box(Vector3(side*1.137,.392,-.057),Vector3(.62,.183,.141),CHILI,MAT)
		_bar(Vector3(side*1.137,.137,-.055),Vector3(side*1.137,.4,-.055),.051,STEEL,MAT)
