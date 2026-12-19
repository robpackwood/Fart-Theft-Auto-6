extends "res://scripts/character_mesh.gd"

# A headpiece is a single mesh on the head attachment. The shape stays
# independent of the animated portrait so it can fly off during a reaction.
const Garment := preload("res://scripts/citizen_tailor.gd").Garment
const SCALE := .72
const WHITE := Color.WHITE
enum { CROWN = 13, BAND, VISOR, EMBLEM, BUTTON, BRAID, STRAP, RIDGE, TUFT, LINING }
var street := PackedInt32Array()
var distant := PackedInt32Array()
var duty:=false

func make(kind:int) -> ArrayMesh:
	match kind:
		8:_service()
		6:_hardhat()
		4,9:_knit(kind==4)
		_:_baseball()
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=positions
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_COLOR]=colors
	data[Mesh.ARRAY_TEX_UV]=styles
	data[Mesh.ARRAY_TEX_UV2]=radial
	data[Mesh.ARRAY_INDEX]=triangles
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{.006/SCALE:street,.018/SCALE:distant})
	return result

func _connect(start:int,rows:int,columns:int,tint:Color,treatment:Vector2) -> void:
	super._connect(start,rows,columns,tint,treatment)
	var detail:=int(treatment.x)
	if detail==BUTTON:return
	var stride:=2 if rows>=10 else 1
	var n:=maxi(4,columns/2)
	Garment.join_lod(street,start,columns,rows,n,stride)
	if detail in [STRAP,LINING,RIDGE]:return
	var step:=3 if rows>8 else 2
	if detail==EMBLEM:step=2
	n=maxi(4,columns/3)
	if detail==VISOR:n=6
	Garment.join_lod(distant,start,columns,rows,n,step)

# The back of the band rests above the ear. The centre of the crown
# rises towards the peak on the service cap and falls away at the back.
func _crown(rows:Array, detail:int, seams:=false) -> void:
	var first:=positions.size()
	const N:=48
	for row:Array in rows:
		for k in N:
			var a:=TAU*k/N
			var d:=Vector2(sin(a),cos(a))
			var y:float=row[0]+d.y*row[4]
			if row.size()>5:
				y+=float(row[5])*maxf(.0,d.y)**2
			if duty:
				# The opening at the nape sits above a low ponytail.
				var notch:=smoothstep(.897,.99,-d.y)*(1.-smoothstep(.131,.243,y))
				y+=.042*notch
			var weight:=1.
			if seams:
				var top:=smoothstep(.21,.282,y)
				weight-=top*(.018*cos(a*6.)+.011*cos(2.*a-.618))
			positions.append(Vector3(row[1]*d.x*weight,y,row[3]+row[2]*d.y*weight))
			radial.append(d)
	_connect(first,rows.size(),N,WHITE,Vector2(detail,.0))

# Curve the edge down to the temples. The inner rim lies under the band
# while the outer edge is a thin rolled section with a shaded underside.
func _visor(w:float,tip:float,y:float,bow:float,pitch:float) -> void:
	var first:=positions.size()
	const N:=24
	const EDGE:=[[.0,.001],[.122,.004],[.738,.004],[.937,.004],
		[.985,.003],[1.,.002],[1.,-.001],[.983,-.003],[.941,-.004],
		[.733,-.004],[.079,-.005],[.0,-.003]]
	for i in N+1:
		var r:=sin(PI*(float(i)/N-.5))
		var start:=.136-.1*r*r
		var end:=tip-.103*r*r-(tip-.141)*pow(r,8)
		for e:Array in EDGE:
			var t:float=e[0]
			var z:=lerpf(start,end,t)
			var h:float=y-bow*r*r-pitch*t*(1.-r*r)+.004*t*(1.-t)+e[1]
			positions.append(Vector3(w*r,h,z))
			radial.append(Vector2(r,t))
	_connect(first,N+1,EDGE.size(),WHITE,Vector2(VISOR,.0))

func _service() -> void:
	duty=true
	_crown([[.189,.115,.14,-.002,.012],[.183,.127,.151,-.002,.013],
		[.188,.132,.155,-.002,.013],[.224,.132,.154,-.001,.013],
		[.236,.136,.157,.0,.014],[.241,.144,.162,.001,.015],
		[.252,.15,.167,.002,.017,.01],[.272,.158,.174,.006,.018,.02],
		[.288,.16,.18,.007,.021,.025],[.296,.159,.18,.007,.021,.026],
		[.301,.156,.176,.007,.02,.025],[.304,.146,.166,.006,.019,.023],
		[.314,.116,.134,.004,.012,.015],[.325,.069,.083,.001,.007,.006],
		[.329,.001,.001,.0,.0]],CROWN)
	_crown([[.184,.127,.148,-.001,.013],[.187,.135,.159,-.001,.013],
		[.192,.135,.16,-.001,.013],[.224,.136,.159,-.001,.013],
		[.231,.139,.162,-.001,.013],[.234,.134,.153,.0,.013]],BAND)
	_visor(.124,.247,.219,.015,.017)
	# Twisted cord fastened by two metal studs above the patent peak.
	var points:=[]
	var widths:=[]
	for i in 21:
		var a:=(i-10)*.133
		points.append(Vector3(sin(a)*.138,.216+.008*cos(a),cos(a)*.164))
		widths.append(.0058)
	sweep(points,widths,WHITE,.0,BRAID,8)
	for sign_x:float in [-1.,1.]:
		oval(Vector3(sign_x*.135,.219,.038),Vector3(.009,.014,.015),WHITE,.0,.0,BUTTON,12)
	# A pressed shield backed into the pitched, curved crown.
	shape([[.242,.003,.005,.157],[.25,.019,.009,.16],
		[.266,.034,.009,.165],[.281,.036,.009,.171],
		[.299,.035,.009,.177],[.31,.039,.009,.181],
		[.314,.034,.009,.182],[.317,.015,.009,.182],
		[.324,.003,.005,.183]],WHITE,EMBLEM,.0,24)

func _baseball() -> void:
	_crown([[.189,.119,.153,.002,.008],[.181,.127,.164,.003,.011],
		[.186,.13,.168,.003,.011],[.2,.13,.169,.003,.011],
		[.222,.128,.168,.003,.01],[.264,.124,.166,.003,.009],
		[.289,.115,.159,.003,.006],[.307,.101,.147,.003,.006],
		[.322,.083,.126,.002,.004],[.335,.047,.083,-.004,.002],
		[.342,.008,.01,-.008,.0]],CROWN,true)
	_visor(.111,.254,.211,.021,.009)
	oval(Vector3(.0,.343,-.008),Vector3(.013,.007,.013),WHITE,.0,.0,BUTTON,12)
	shape([[.221,.009,.001,.17],[.225,.022,.004,.17],[.234,.035,.006,.17],
		[.255,.04,.007,.168],[.275,.036,.006,.166],[.286,.019,.005,.164],
		[.289,.008,.002,.163]],WHITE,EMBLEM,.0,24)
	# Back adjustment strap with a brass catch.
	var first:=positions.size()
	shape([[.182,.064,.003,-.163],[.185,.066,.006,-.163],
		[.202,.066,.006,-.163],[.205,.064,.003,-.163]],WHITE,STRAP,.0,16)
	for i in range(first,positions.size()):
		var p:=positions[i]
		p.z+=p.x*p.x*4.76
		positions[i]=p
		normals[i]=(normals[i]-Vector3(9.52*p.x*normals[i].z,.0,.0)).normalized()
	shape([[.181,.012,.004,-.161],[.184,.014,.009,-.161],
		[.203,.014,.009,-.161],[.206,.012,.004,-.161]],WHITE,BUTTON,.0,12,
		Transform3D(Basis.IDENTITY,Vector3(.025,.0,.0)))

func _hardhat() -> void:
	_crown([[.182,.125,.159,.002,.01],[.19,.134,.17,.0,.01],
		[.206,.136,.171,.001,.01],[.239,.134,.17,.0,.008],
		[.27,.129,.167,.0,.005],[.292,.12,.157,-.002,.004],
		[.318,.101,.134,-.003,.003],[.337,.066,.089,-.007,.001],
		[.35,.033,.04,-.01,.0],[.353,.001,.001,-.01,.0]],CROWN)
	_crown([[.183,.118,.144,-.004,.01],[.185,.143,.176,-.004,.01],
		[.188,.154,.189,-.004,.01],[.193,.155,.19,-.004,.01],
		[.197,.151,.188,-.004,.01],[.199,.134,.166,-.004,.01]],BAND)
	_visor(.137,.246,.196,.006,.009)
	# Three low moulded ribs on the shell, highest in the centre.
	for s:float in [-1.,.0,1.]:
		var a:=absf(s)
		var dz:=.167-.012*a
		var ry:=.119-.01*a
		var points:=[]
		var widths:=[]
		for i in 17:
			var t:=(i-8)*.168
			points.append(Vector3(s*.046,.231+ry*cos(t),-.002+dz*sin(t)))
			widths.append(.005+(.008-.004*a)*cos(t))
		sweep(points,widths,WHITE,.0,RIDGE,10)
	_crown([[.186,.121,.151,-.008,.007],[.18,.128,.158,-.008,.007],
		[.176,.125,.153,-.008,.007],[.18,.114,.146,-.008,.007]],LINING)
	oval(Vector3(.0,.169,-.168),Vector3(.024,.013,.011),WHITE,.0,.0,BUTTON,12)

func _knit(pom:bool) -> void:
	var height:=.365 if pom else .346
	_crown([[.186,.121,.152,.002,.011],[.218,.129,.17,.003,.012],
		[.253,.128,.17,.003,.011],[.277,.127,.167,.003,.008],
		[height-.051,.121,.159,.002,.006],[height-.039,.113,.147,.001,.005],
		[height-.029,.101,.133,.0,.005],[height-.019,.084,.108,-.004,.004],
		[height-.01,.061,.079,-.011,.003],
		[height-.004,.034,.048,-.017,.002],[height,.001,.001,-.02,.0]],CROWN,true)
	_crown([[.185,.126,.16,.003,.013],[.178,.131,.172,.003,.013],
		[.183,.135,.175,.003,.013],[.219,.136,.176,.003,.012],
		[.231,.137,.177,.003,.012],[.241,.133,.173,.003,.012],
		[.245,.128,.164,.003,.011]],BAND)
	# Wrap the woven patch around the rolled cuff.
	var patch:=positions.size()
	const LABEL:=[[.186,.168,.193],[.188,.177,.223],[.222,.179,.223],[.224,.17,.193]]
	for row in LABEL:
		for i in 20:
			var a:=TAU*i/20.
			var angle:float=-.564+sin(a)*row[2]
			var depth:float=row[1]-.014*(1.-cos(a))
			var rx:=.137+depth-.174
			positions.append(Vector3(rx*sin(angle),row[0]+.012*cos(angle),.003+depth*cos(angle)))
			radial.append(Vector2(sin(a),cos(a)))
	_connect(patch,LABEL.size(),20,WHITE,Vector2(EMBLEM,.0))
	if pom:
		var centre:=Vector3(.0,.388,-.022)
		var first:=positions.size()
		oval(centre,Vector3(.041,.04,.041),WHITE,.0,.0,TUFT,28)
		for i in range(first,positions.size()):
			var p:=positions[i]-centre
			var grain:=sin(p.x*398.+p.y*511.)*sin(p.z*467.+p.x*183.)
			positions[i]+=p*grain*.124
