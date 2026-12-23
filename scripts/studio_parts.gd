extends "res://scripts/venue_mesh.gd"

# Stamped fittings and lathed profiles are baked in batches. The platters,
# styli, needles, faders and caps get independent pivots.
const CHARCOAL:=Color("131821")
const DARK:=Color("0b0d14")
const GRAY:=Color("414557")
const STEEL:=Color("aeb1ba")
const ALLOY:=Color("e8debc")
const JET:=Color("242533")
const WALNUT:=Color("9c5030")
const GILT:=Color("c59958")
const RED:=Color("fc4022")
const AMBER:=Color("ffad29")
const ICE:=Color("58ffef")
const CAPS:=[Color("ff7546"),Color("40e3d1"),Color("ffbf48")]
enum { WOOD=4, VINYL, PAPER, FOAM, WIRE, LED, PAD }

# Keep panel indices in the same order as the 4 × 4 swatch book.
enum { LEAF_PRINT=26, CITRUS, DECO_FAN, SCALLOP, DELFT, JADE_TILE, ENCAUSTIC, MOSAIC,
	WICKER, BOUCLE, HERRINGBONE, TWEED, KILIM, SAILCLOTH, OCHRE_LEAF, STELLA }

# The Blender set is authored in metres. Decode once per shape. Appending
# into the existing room mesh keeps its material, culling and draw count.
const FITTINGS:=preload("res://assets/interiors/fittings.res")
static var pieces:Dictionary={}

func furnishing(label:String,at:Vector3,dye:Color,trim:=Color.WHITE,frame:=Basis.IDENTITY,finish:=-1)->void:
	if not pieces.has(label):
		pieces[label]=FITTINGS.surface_get_arrays(FITTINGS.surface_find_by_name(label))
	var part:Array=pieces[label]
	var points:PackedVector3Array=part[Mesh.ARRAY_VERTEX]
	var ink:PackedColorArray=part[Mesh.ARRAY_COLOR]
	var tags:PackedVector2Array=part[Mesh.ARRAY_TEX_UV]
	var faces:PackedInt32Array=part[Mesh.ARRAY_INDEX]
	var source:PackedVector3Array=part[Mesh.ARRAY_NORMAL]
	var offset:=positions.size()
	var rotation:=frame.inverse().transposed()
	positions.append_array(Transform3D(frame,at)*points)
	var palette:=[Color.WHITE,dye,trim]
	for i in points.size():
		var role:=roundi(tags[i].y)
		colors.append(ink[i]*palette[role])
		styles.append(Vector2(finish if role==1 and finish>=0 else tags[i].x,.0))
		normals.append((rotation*source[i]).normalized())
	radial.resize(positions.size())
	for vertex in faces:
		triangles.append(offset+vertex)

func mount(parent:Node3D,finish:Material,at:=Vector3.ZERO)->MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.mesh=bake()
	part.material_override=finish
	part.position=at
	parent.add_child(part)
	return part

func lathe(p:Vector3,shape_points:Array,c:Color,kind:int=PADDING,sides:=48,ang:=.0)->void:
	var rows:=[]
	for i in range(0,shape_points.size(),2):
		rows.append([shape_points[i],shape_points[i+1],shape_points[i+1],.0])
	shape(rows,c,kind,.0,sides,Transform3D(Basis(Vector3.RIGHT,ang),p))

func cap(p:Vector3,r:float,height:float,c:Color,kind:int=STEELWORK,sides:=32,ang:=.0)->void:
	var chamfer:=minf(r*.21,minf(.002,height*.3))
	lathe(p,[.0,.0001,.0,r-chamfer,chamfer,r,height-chamfer,r,height,r-.75*chamfer,height,.0001],c,kind,sides,ang)

func bolt(p:Vector3,r:=.0045)->void:
	cap(p,r,.0017,STEEL,STEELWORK,10)
	_box(p+Vector3.UP*.0019,Vector3(.001,.0004,r*1.5),DARK)
	_box(p+Vector3.UP*.0019,Vector3(r*1.5,.0004,.001),DARK)

func frame(p:Vector3,w:float,d:float,h:float,tint:Color)->void:
	_box(p+Vector3.UP*(h*.5-.004),Vector3(w-.011,h-.008,d-.008),CHARCOAL,FOAM)
	_box(p+Vector3.UP*(h-.025),Vector3(w,.044,d),tint,STEELWORK)
	_box(p+Vector3.UP*(h-.002),Vector3(w-.005,.004,d-.005),JET)
	for j in [-1.,1.]:
		for k in [-1.,1.]:
			cap(p+Vector3(w*.38*j,-.015,k*d*.38),.042,.015,DARK,FOAM,20)

func turntable()->void:
	frame(Vector3.ZERO,.746,.746,.14,GRAY)
	var p:=Vector3(-.041,.1405,-.005)
	cap(p,.287,.012,DARK,FOAM,88)
	lathe(p,[.008,.274,.011,.289,.014,.289,.016,.287,.039,.287,.041,.289,.045,.288,.046,.278,.046,.0001],STEEL,STEELWORK,128)
	lathe(p,[.017,.288,.038,.288],DARK,MAT,128)
	# Three rows of strobe markings around the platter rim.
	for row in 3:
		var count:=130+row*13
		for i in count:
			var a:=TAU*i/count
			var r:=Vector3(sin(a),0,cos(a))
			var t:=Vector3.UP.cross(r)*(.0025+row*.00031)
			var center:=p+r*.2883+Vector3.UP*(.021+row*.0068)
			var h:=Vector3.UP*.00138
			_face(center-t-h,center+t-h,center+t+h,center-t+h,ALLOY,STEELWORK)
	cap(p+Vector3.UP*.046,.276,.009,CHARCOAL,FOAM,96)
	for j in 2:
		var base:=Vector3(.285,.14,-.222)
		cap(base,.061-j*.012,.026+.012*j,DARK if not j else STEEL,STEELWORK,40)
	cap(Vector3(.285,.176,-.222),.028,.04,CHARCOAL,STEELWORK)
	_box(Vector3(.282,.151,.074),Vector3(.017,.021,.33),DARK)
	_box(Vector3(.282,.168,.102),Vector3(.05,.017,.032),STEEL,STEELWORK)
	_box(Vector3(.282,.177,.102),Vector3(.051,.003,.004),AMBER,LAMP)
	cap(Vector3(.309,.141,.271),.009,.008,ICE,LAMP,14)
	var start:=Vector3(-.297,.143,.294)
	_box(start,Vector3(.081,.009,.065),DARK)
	_box(start+Vector3.UP*.008,Vector3(.074,.013,.054),STEEL,STEELWORK)
	_box(start+Vector3(-.026,.016,.0),Vector3(.004,.001,.043),RED,LAMP)
	for j in 2:
		var q:=start+Vector3(.11+j*.048,.002,-.029)
		_box(q,Vector3(.041,.009,.021),GRAY,STEELWORK)
		_box(q+Vector3(.0,.007,-.006),Vector3(.028,.002,.004),ICE if not j else DARK,LAMP)
	var pwr:=Vector3(-.315,.14,.151)
	cap(pwr,.034,.02,DARK,FOAM,32)
	cap(pwr+Vector3.UP*.018,.031,.007,RED,LAMP,32)
	cap(pwr+Vector3.UP*.025,.03,.015,STEEL,STEELWORK,32)
	_box(pwr+Vector3.UP*.041,Vector3(.031,.002,.004),DARK)

func platter()->void:
	lathe(Vector3.ZERO,[0.,.261,.001,.265,.004,.265,.005,.261,.005,.249,.0044,.247,.0042,.095,.005,.091,.005,.0001],DARK,VINYL,150)
	cap(Vector3.UP*.005,.0081,.021,ALLOY,STEELWORK,32)
	for i in 4:
		var r:=.106+i*.037
		lathe(Vector3.ZERO,[.0043,r,.0047,r+.00045,.0043,r+.001],Color("323240"),STEELWORK,120)

func stylus()->void:
	var p:=Vector3.ZERO
	var end:=Vector3(-.149,-.019,.316)
	curve([p,Vector3(-.032,.0,.132),Vector3(-.052,.0,.24),end],[.009,.0063,.006,.0065],STEEL,.0,STEELWORK,16)
	_bar(Vector3(.001,0,-.008),Vector3(.011,.0,-.092),.009,GRAY)
	for j in 3:
		cap(Vector3(.008,.0,-.079+j*.014),.022,.011,CHARCOAL if j!=1 else STEEL,STEELWORK,24,PI*.5)
	for i in 2:
		cap(Vector3(-.021-i*.005,.0,-.003),.023,.014,STEEL,STEELWORK,28)
	var tip:=end+Vector3(-.023,-.004,.008)
	_box(tip,Vector3(.057,.018,.024),JET)
	_box(tip+Vector3(.026,.004,.014),Vector3(.008,.008,.036),STEEL,STEELWORK)
	_box(tip+Vector3(.0,-.012,.0),Vector3(.035,.012,.019),RED)
	_bar(tip+Vector3(-.013,-.012,0),tip+Vector3(-.02,-.022,0),.002,ALLOY)
	bolt(tip+Vector3.UP*.009)

func dial(p:Vector3,c:Color,indicator:float)->void:
	cap(p,.038,.006,DARK,FOAM)
	cap(p+Vector3.UP*.006,.032,.007,c,LAMP)
	lathe(p,[.012,.03,.041,.028,.044,.026,.044,.001],JET,FOAM,38)
	for i in 24:
		var d:=Vector3(sin(i*TAU/24.),0,cos(i*TAU/24.))
		_bar(p+d*.03+Vector3.UP*.013,p+d*.028+Vector3.UP*.04,.00154,GRAY,MAT)
	cap(p+Vector3.UP*.044,.021,.002,STEEL,STEELWORK)
	var at:=p+Vector3.UP*.047
	_bar(at,at+Vector3(sin(indicator),.0,-cos(indicator))*.026,.0026,ALLOY,LAMP)

func console()->void:
	frame(Vector3.ZERO,.666,.777,.14,GRAY)
	for i in 5:
		var x:float=(i-2)*.11965
		dial(Vector3(x,.141,-.2328),CAPS[i] if i<3 else ALLOY,[-.41,.82,.28,-.63,.05][i])
		_box(Vector3(x,.142,-.031),Vector3(.012,.002,.218),DARK)
		for s in [-1.,1.]:
			_box(Vector3(x+s*.007,.143,-.031),Vector3(.002,.002,.216),GRAY,STEELWORK)
	for i in 3:
		var x:float=(i-1)*.199
		_box(Vector3(x,.148,.254),Vector3(.177,.015,.144),DARK)
		_box(Vector3(x,.156,.254),Vector3(.166,.014,.134),GRAY,STEELWORK)
		_box(Vector3(x,.16,.254),Vector3(.16,.014,.125),DARK)

func slider()->void:
	_box(Vector3.ZERO,Vector3(.074,.027,.043),DARK)
	_box(Vector3(0,.013,0),Vector3(.077,.013,.047),STEEL,STEELWORK)
	for j in [-1.,1.]:
		_box(Vector3(0,.021,j*.017),Vector3(.077,.009,.013),GRAY)
	_box(Vector3.UP*.021,Vector3(.075,.002,.005),Color("f9edcc"),LAMP)

func button(i:int)->void:
	var x:float=(i-1)*.199
	_box(Vector3(x,.0,0),Vector3(.154,.02,.116),CAPS[i].darkened(.41))
	_box(Vector3(x,.009,0),Vector3(.151,.018,.112),CAPS[i],PAD)
	for j in 5:
		var y:float=[.009,.018,.031,.017,.011][j]
		_box(Vector3(x+(j-2)*.014,.0185,0),Vector3(.007,.001,y*2.),CHARCOAL)

func speaker()->void:
	_box(Vector3(0,.309,-.195),Vector3(.47,.618,.364),WALNUT,WOOD)
	_box(Vector3(0,.309,-.018),Vector3(.45,.594,.036),CHARCOAL,FOAM)
	var p:=Vector3(0,.217,0)
	lathe(p,[-.006,.201,.006,.205,.009,.202,.01,.19,.01,.163],STEEL,STEELWORK,72,PI*.5)
	lathe(p,[.012,.19,.012,.168,.024,.162,.027,.156,.025,.151,.014,.144,.0,.141],DARK,FOAM,72,PI*.5)
	lathe(p,[.002,.144,-.023,.054,-.019,.048,.004,.042,.021,.022,.026,.002],GRAY,PAPER,72,PI*.5)
	lathe(p,[.012,.19,.012,.188],GILT,STEELWORK,72,PI*.5)
	for i in 8:
		var v:=Vector3(sin(i*PI*.25),cos(i*PI*.25),.056)
		cap(p+v*.179,.008,.002,DARK,MAT,12,PI*.5)
	var upper:=Vector3(0,.51,0)
	cap(upper,.082,.01,DARK,FOAM,56,PI*.5)
	cap(upper+Vector3.BACK*.011,.073,.005,GRAY,STEELWORK,56,PI*.5)
	cap(upper+Vector3.BACK*.016,.063,.004,DARK,FOAM,48,PI*.5)
	oval(upper+Vector3.BACK*.018,Vector3(.04,.04,.021),GILT,.0,.0,STEELWORK,28)
	_box(Vector3(.17,.527,.005),Vector3(.051,.016,.004),ICE,LAMP)
	for side in [-1.,1.]:
		for y in [.035,.575]:
			cap(Vector3(side*.196,y,.003),.007,.001,STEEL,STEELWORK,12,PI*.5)

func bridge()->void:
	_box(Vector3(0,.219,-.164),Vector3(1.418,.438,.31),WALNUT,WOOD)
	_box(Vector3(0,.219,-.01),Vector3(1.38,.408,.027),CHARCOAL,FOAM)
	_box(Vector3(0,.217,.012),Vector3(1.33,.324,.024),GRAY,MAT)
	for signum in [-1.,1.]:
		_box(Vector3(.381*signum,.252,.025),Vector3(.352,.212,.016),DARK,FOAM)
		for n in 3:
			var x:float=signum*(.582+.027*n)
			_box(Vector3(x,.27,.027),Vector3(.023,.193,.014),DARK)
			for i in 15:
				_box(Vector3(x,.198+i*.0105,.036),Vector3(.015,.0068,.005),ICE if i<9 else (AMBER if i<12 else RED),LED)
		for j in 4:
			cap(Vector3(signum*(.09+j*.08),.104,.028),.019,.008,CHARCOAL,FOAM,18,PI*.5)
			cap(Vector3(signum*(.09+j*.08),.104,.036),.013,.029,STEEL,STEELWORK,18,PI*.5)
		for j in 21:
			_box(Vector3(signum*(.354+j*.013),.104,.025),Vector3(.008,.038,.004),DARK)
	_box(Vector3(0,.251,.024),Vector3(.39,.159,.021),DARK)
	_box(Vector3(0,.103,.03),Vector3(.064,.023,.012),RED,LAMP)
	_box(Vector3(0,.446,-.091),Vector3(1.405,.019,.16),WALNUT,WOOD)

func needle()->void:
	var ink:=Color("2a1225")
	_bar(Vector3.ZERO,Vector3.UP*.146,.00165,ink,MAT)
	_box(Vector3(0,.031,0),Vector3(.007,.062,.001),ink,MAT)
	cap(Vector3.ZERO,.014,.005,CHARCOAL,MAT,18,PI*.5)

func furniture()->void:
	_box(Vector3(.0,-.071,.0),Vector3(3.77,.125,1.54),WALNUT,WOOD)
	_box(Vector3(.0,-.007,.07),Vector3(3.05,.013,1.25),DARK,FOAM)
	_box(Vector3(.0,.021,.617),Vector3(3.41,.078,.21),WALNUT,WOOD)
	_box(Vector3(.0,.064,.613),Vector3(3.41,.009,.012),GILT,STEELWORK)
	for s in [-1.,1.]:
		_box(Vector3(s*1.18,.028,.1),Vector3(.089,.089,.814),WALNUT,WOOD)
		_box(Vector3(s*1.196,.071,.1),Vector3(.009,.006,.813),GILT,STEELWORK)
		_box(Vector3(s*.36,.055,.1),Vector3(.036,.09,.813),WALNUT,WOOD)
		_box(Vector3(s*1.437,.822,-1.018),Vector3(.12,2.94,.135),JET)
		_box(Vector3(s*1.797,.84,-.221),Vector3(.28,3.,1.61),CHARCOAL,WIRE)
		for i in 15:
			_box(Vector3(s*1.641,.84,.51-i*.104),Vector3(.092,2.9,.05),WALNUT,WOOD)
		for n in 3:
			var a:=Vector3(s*(.39+n*.062),.017,-.19)
			curve([a,a+Vector3(-.052*s,.134,-.096),a+Vector3(.015,.078,-.112),a+Vector3(.024,.067,-.187)],
				[.008,.008,.008,.008],RED if n==1 else DARK,.0,FOAM)
	_box(Vector3(0,-.18,-1.05),Vector3(4.,.79,.133),JET)
	_box(Vector3(0,.22,-.987),Vector3(4.12,.064,.181),WALNUT,WOOD)
	_box(Vector3(0,.255,-.958),Vector3(4.12,.009,.011),GILT,STEELWORK)
	_box(Vector3(0,1.928,-1.002),Vector3(4.12,.064,.105),GRAY,STEELWORK)
	for i in 13:
		_box(Vector3(0,1.828-i*.052,-.982-i*.015),Vector3(3.12,.009,.092),JET,STEELWORK)

func microphone()->void:
	# Scissor-arm condenser and shockmount.
	var a:=Vector3.ZERO
	var b:=a+Vector3(-.125,.514,-.27)
	var c:=b+Vector3(.413,-.047,.17)
	cap(a,.074,.023,DARK,FOAM)
	cap(a+Vector3.UP*.02,.037,.098,STEEL,STEELWORK)
	cap(a+Vector3.UP*.118,.028,.041,JET)
	for q in [a+Vector3.UP*.155,b,c]:
		cap(q-Vector3.BACK*.025,.042,.05,CHARCOAL,MAT,24,PI*.5)
		cap(q+Vector3.BACK*.025,.013,.01,STEEL,STEELWORK,18,PI*.5)
	for i in [-1.,1.]:
		_bar(a+Vector3(.019*i,.135,0),b+Vector3(.019*i,.0,.0),.009,GRAY)
		_bar(b+Vector3.UP*.021*i,c+Vector3.UP*.021*i,.009,GRAY)
	var p:=c+Vector3(.088,-.026,.03)
	var capsule:=p+Vector3.BACK*.057
	_bar(c,p,.016,STEEL)
	cap(p-Vector3.BACK*.079,.048,.136,CHARCOAL,STEELWORK,48,PI*.5)
	cap(capsule,.053,.014,GILT,STEELWORK,48,PI*.5)
	lathe(capsule,[.006,.047,.013,.063,.092,.065,.114,.06,.134,.046,.142,.025,.144,.0],JET,FOAM,44,PI*.5)
	for i in 12:
		var d:=Vector3(sin(TAU*i/12.),cos(TAU*i/12.),0)
		_bar(p+d*.069,p+Vector3.BACK*.048+d*.058,.0021,STEEL)
	for z in [-.015,.033]:
		lathe(p,[z,.07,z,.076,z+.008,.076,z+.008,.066],GILT,STEELWORK,36,PI*.5)
	curve([p-Vector3.BACK*.085,p+Vector3(-.06,-.079,-.088),b+Vector3(.056,-.096,-.001),b-Vector3.RIGHT*.022,a+Vector3(-.023,.233,.0),a+Vector3(.1,.025,-.2)],
		[.007,.007,.006,.006,.006,.006],DARK,.0,FOAM)

func coffee()->void:
	cap(Vector3.ZERO,.114,.011,GILT,STEELWORK)
	cap(Vector3.UP*.011,.103,.008,DARK,FOAM)
	lathe(Vector3.ZERO,[.018,.06,.032,.063,.213,.08,.217,.082],ALLOY,MAT)
	lathe(Vector3.ZERO,[.055,.067,.069,.071,.157,.08,.17,.077],WALNUT,WOOD)
	lathe(Vector3.ZERO,[.205,.08,.208,.087,.222,.087,.233,.079,.241,.078,.249,.068,.249,.001],Color("e7d8be"),MAT)

# Framed local prints share one atlas. Map the corners in UV2 so cut
# paper, bevelled surround and the artwork can all stay in one draw.
func mural(p:Vector3,n:Vector3,width:float,cell:int)->void:
	var right:=Vector3.UP.cross(n)
	var along:=right.abs()
	var depth:=n.abs()
	var h:=width*.54
	_box(p,along*width+depth*.071+Vector3.UP*h,CHARCOAL,WOOD)
	_box(p+n*.038,along*(width-.064)+depth*.018+Vector3.UP*(h-.064),ALLOY,PAPER)
	for s in [-1.,1.]:
		_box(p+n*.051+Vector3.UP*(s*(h*.5-.014)),along*width+depth*.018+Vector3.UP*.029,GILT,STEELWORK)
		_box(p+n*.051+right*(s*(width*.5-.014)),along*.029+depth*.018+Vector3.UP*h,GILT,STEELWORK)
	var a:=right*(width*.457)
	var b:=Vector3.UP*(width*.2285)
	var c:=p+n*.049
	var start:=positions.size()
	_face(c-a-b,c+a-b,c+a+b,c-a+b,Color.WHITE,18)
	var cell_uv:=Vector2(cell%3,floori(cell/3.))
	for i in 4:
		var corner:Vector2=[Vector2(.014,.98),Vector2(.986,.98),Vector2(.986,.02),Vector2(.014,.02)][i]
		radial[start+i]=(cell_uv+corner)/Vector2(3.,4.)

# Rounded upholstery with a raised centre. The face grids share their
# boundary positions so a tilted pad keeps a smooth silhouette at any angle.
func pad_mesh(p:Vector3,size:Vector3,tint:Color,kind:int,radius:float,tilt:=Basis.IDENTITY,loft:=.0)->void:
	var half_size:=size*.5
	var r:=minf(radius,half_size[half_size.min_axis_index()]*.912)
	var core:=half_size-Vector3.ONE*r
	var steps:=PackedFloat32Array([-1.,-.47,.0,.0,.0,.47,1.])
	for axis in 3:
		var u:=(axis+1)%3
		var v:=(axis+2)%3
		for side in [-1.,1.]:
			var origin:=positions.size()
			for y in 7:
				for x in 7:
					var a:=Vector3.ZERO
					a[axis]=side
					a[u]=steps[x]*side
					a[v]=steps[y]
					var n:=a.normalized()
					var q:=Vector3.ZERO
					q[axis]=side*core[axis]
					q[u]=signf(float(x-3))*core[u]*side
					q[v]=signf(float(y-3))*core[v]
					var b:=Vector3.ONE-(q/core)*(q/core)
					var full:=b[u]*b[v]
					var offset:=n*(r+loft*full)
					var crease:=maxf(absf(n[u]),absf(n[v]))
					if loft>.0:
						n[u]+=q[u]*b[v]*loft*1.8/(core[u]*core[u])
						n[v]+=q[v]*b[u]*loft*1.8/(core[v]*core[v])
					positions.append(p+tilt*(q+offset))
					normals.append(tilt*n.normalized())
					colors.append(tint.darkened(.083*crease+.067*(1.-full)))
					styles.append(Vector2(kind,0))
					radial.append(Vector2.ZERO)
					if x and y:
						var i:=origin+x+7*y
						triangles.append_array(PackedInt32Array([i-8,i-1,i-7,i-7,i-1,i]))

# A sewn cushion closes around one seam. Fabric pinches near the corners
# and bows where it holds the filling. The compressed edge casts a thin
# shadow around the piping even without screen-space ambient occlusion.
func cushion(center:Vector3,size:Vector3,tint:Color,pattern:int,pose:Basis)->void:
	const STEPS:=12
	var row:=STEPS+1
	var half:=size*.5
	var grid:=PackedVector3Array()
	grid.resize(row*row)
	for y in row:
		for x in row:
			var uv:=Vector2(x,y)*(2./STEPS)-Vector2.ONE
			var ax:=absf(uv.x)
			var ay:=absf(uv.y)
			var taper:=Vector2(1.-.092*ay*ay,1.-.092*ax*ax)
			var a:=uv*taper
			var height:=sqrt(maxf(.0,(1.-pow(ax,2.36))*(1.-pow(ay,2.36))))
			var pinch:=.05*sin(uv.y*9.+uv.x)*ax*ax+.051*sin(uv.x*13.+uv.y*2.)*ay*ay
			grid[y*row+x]=Vector3(a.x,a.y,height*(1.+pinch))*half
	for sign_z in [-1.,1.]:
		var origin:=positions.size()
		for y in row:
			for x in row:
				var idx:=y*row+x
				var a:=grid[idx]
				var u:=grid[idx+int(x<STEPS)]-grid[idx-int(x>0)]
				var v:=grid[idx+row*int(y<STEPS)]-grid[idx-row*int(y>0)]
				var norm:=u.cross(v).normalized()
				if x==0 or x==STEPS or y==0 or y==STEPS:
					norm=Vector3((x-6.)*3. if x==0 or x==STEPS else a.x,(y-6.)*3. if y==0 or y==STEPS else a.y,.0).normalized()
				a.z*=sign_z
				norm.z*=sign_z
				positions.append(center+pose*a)
				normals.append(pose*norm)
				styles.append(Vector2(pattern,0))
				colors.append(tint.darkened(.188*(1.-absf(norm.z))))
				radial.append(Vector2.ZERO)
				if x and y:
					var i:=origin+idx
					if sign_z>0.:
						triangles.append_array(PackedInt32Array([i-1-row,i-1,i-row,i-row,i-1,i]))
					else:
						triangles.append_array(PackedInt32Array([i-1-row,i-row,i-1,i-row,i,i-1]))
	var seam:=[]
	var widths:=[]
	for side in 4:
		for n in STEPS:
			var idx:int=[n,STEPS+row*n,row*row-1-n,(STEPS-n)*row][side]
			seam.append(center+pose*grid[idx])
			widths.append(.0046)
	seam.append(seam[0])
	widths.append(.0046)
	curve(seam,widths,tint.darkened(.218),.0,FOAM,5)

# Curved leaf with independent front and rear winding and vein coordinates.
func blade(base:Vector3,dir:Vector3,reach:float,rise:float,droop:float,breadth:float,tint:Color)->void:
	var crosswise:=dir.cross(Vector3.UP)
	var ink:=42 if tint.g>.394 else 43
	var prev:Vector3
	var prev_edge:Vector3
	for sign_x in [-1.,1.]:
		for i in 8:
			var t:=i/7.
			var chord:=pow(maxf(.0,sin(t*PI)),.73)*(.92+.28*t)+.009
			var middle:=base+dir*reach*t+Vector3.UP*(rise*t-droop*t*t)
			var edge:Vector3=middle+crosswise*breadth*chord*sign_x+Vector3.UP*(.27+.11*sin(19.*t))*breadth*chord
			if i:
				var c:=tint.darkened(.25*(1.-t))
				_face(prev,prev_edge,edge,middle,c,ink)
				_face(prev,middle,edge,prev_edge,c,ink)
				var a:=positions.size()-8
				for j in 8:
					radial[a+j]=Vector2(.5+.5*sign_x*[.0,1.,1.,.0,.0,.0,1.,1.][j],t-(1./7. if j in [0,1,4,7] else .0))
			prev=middle
			prev_edge=edge
