extends "res://scripts/studio_parts.gd"

# Close pass. Short-run castings, porcelain and timber. All branches share
# these meshes. The existing skyline atlas still supplies distant lettering.
const PAPER_WHITE:=Color("fff3d8")
const COLORS:=[Color("893246"),Color("186354"),Color("a74621"),Color("82295d"),Color("314c68"),Color("232c45"),Color("274a48"),Color("21616e"),Color("964723"),Color("433450"),Color("255788"),Color("2e393c")]
const EDGE:=[Color("ffc352"),Color("8cde96"),Color("ffd5ba"),Color("ff968e"),Color("afd5ee"),Color("50e8ce"),Color("e1c388"),Color("a7efbe"),Color("f6c851"),Color("ffd5f3"),Color("f4ddaa"),Color("fe6260")]
const GLOW:=Color("fff0b6")
const NIGHT:=Color("172634")

func frame_door(index:int,short:bool)->void:
	var enamel:Color=COLORS[index%12]
	var strip:Color=EDGE[index%12]
	for s:float in [-1.,1.]:
		_box(Vector3(.816*s,1.072,.172),Vector3(.138,2.151,.293),enamel)
		_box(Vector3(.786*s,1.137,.326),Vector3(.021,1.989,.035),strip,STEELWORK)
		_box(Vector3(.828*s,.191,.18),Vector3(.187,.378,.308),NIGHT)
	_box(Vector3(.0,2.125,.166),Vector3(1.836,.087,.36),enamel)
	_box(Vector3(.0,2.091,.334),Vector3(1.542,.021,.036),GLOW,LAMP)
	_box(Vector3(0,.063,.292),Vector3(1.74,.134,.56),GRAY)
	for j in 5:_box(Vector3(0,.134,.382+j*.037),Vector3(1.497,.009,.012),ALLOY,STEELWORK)
	if short:return
	for side:float in [-1.,1.]:
		_box(Vector3(1.367*side,1.141,.16),Vector3(.065,2.28,.174),enamel)
		_box(Vector3(2.74*side,.245,.163),Vector3(2.812,.406,.24),enamel,WOOD)
		_box(Vector3(2.74*side,.46,.227),Vector3(2.828,.062,.35),strip,STEELWORK)
		for i in 9:_box(Vector3(side*(1.484+i*.307),.253,.299),Vector3(.028,.34,.034),NIGHT,WOOD)
		_box(Vector3(4.107*side,1.141,.16),Vector3(.113,2.28,.205),enamel)
		if index%4==2:
			for n in 5:
				_box(Vector3(side*(3.542+n*.108),1.382,.286),Vector3(.033,1.812,.103),strip if n%2 else GILT,STEELWORK)

func display_case(index:int)->void:
	var tint:Color=COLORS[index%12]
	var trim:Color=EDGE[index%12]
	var design:=posmod(index*7+index/3,8)
	for side:float in [-1.,1.]:
		var x:=side*3.448
		match design:
			0:
				# Belle époque theatre chasing lights.
				_box(Vector3(x,2.626,.532),Vector3(1.56,.747,.306),tint)
				for i in 5:
					for j in [-1.,1.]:cap(Vector3(x+(i-2)*.277,2.694+.238*j,.704),.058,.047,GLOW,LAMP,8,PI*.5)
				for n in 3:_box(Vector3(x,2.53+n*.104,.715),Vector3(1.365,.037,.053),trim,STEELWORK)
			1:
				for n in 4:
					_box(Vector3((2.86+n*.294)*side,2.532,.497),Vector3(.237,1.126-n*.176,.323),tint)
					_box(Vector3((2.86+n*.294)*side,2.532,.67),Vector3(.049,.949-n*.176,.036),trim,LAMP)
			2:
				_box(Vector3(x,2.494,.369),Vector3(1.642,.249,.48),tint)
				_box(Vector3(x,2.509,.626),Vector3(1.639,.027,.034),trim,LAMP)
				for i in 7:_box(Vector3(x+(i-3)*.229,2.818,.353),Vector3(.139,.461,.446),WALNUT,WOOD)
			3:
				for n in 3:
					var anchor:=Vector3(side*(2.928+n*.415),2.633,.511)
					_bar(anchor+Vector3.UP*.24,anchor+Vector3.UP*.526,.016,NIGHT)
					lathe(anchor,[0.,.09,.063,.142,.23,.142,.33,.091],trim if n==1 else RED,LAMP,10)
					for y in [.0,.31]:cap(anchor+Vector3.UP*y,.092,.049,NIGHT,MAT,8)
			4:
				# Ribbed aluminum valance and an oval projecting roundel.
				for n in 6:_box(Vector3(x,2.391+n*.102,.382),Vector3(1.538,.084,.49),STEEL,STEELWORK)
				cap(Vector3(x,2.655,.595),.502,.14,tint,MAT,24,PI*.5)
				cap(Vector3(x,2.655,.736),.418,.04,trim,LAMP,24,PI*.5)
				for j in [-1.,1.]:_bar(Vector3(x-.249,2.637+j*.089,.797),Vector3(x+.249,2.694+j*.089,.797),.069,tint)
			5:
				for k in 4:
					_box(Vector3((3.44-.039*k)*side,2.333+.206*k,.387),Vector3(1.544-.247*k,.221,.572),tint)
					_box(Vector3((3.44-.039*k)*side,2.28+.206*k,.682),Vector3(1.544-.247*k,.03,.042),trim,STEELWORK)
			6:
				for n in 3:
					var c:=Vector3(x+side*(n-1)*.424,2.685,.306)
					var r:=.155 if n!=1 else .25
					cap(c,r,.342,trim,LAMP,10,PI*.5)
					cap(c+Vector3.BACK*.343,r*.72,.02,NIGHT,MAT,10,PI*.5)
			_:
				_box(Vector3(x,2.712,.312),Vector3(1.557,.844,.556),tint)
				for i in 5:_bar(Vector3(x-.696+i*.26,2.382,.641),Vector3(x-.413+i*.26,3.052,.641),.063,trim,STEELWORK)
		# Deep sills with merchandise on the pavement side of the glazing.
		var base:=Vector3(2.68*side,.495,.209)
		match index:
			16,27:
				# Glass bottle shoulders, narrow necks and alternating atomizers.
				_box(base,Vector3(1.931,.11,.373),GILT,STEELWORK)
				for n in 5:
					var v:=base+Vector3((n-2)*.339,.062,.032)
					var l:=.216+absf(sin(n*1.31))*.276
					lathe(v,[0.,.112,l,.119,l+.043,.066,l+.073,.044],trim if n%2 else tint,STEELWORK,14)
					cap(v+Vector3.UP*(l+.073),.06,.091,GILT,STEELWORK,12)
					_box(v+Vector3(0,l*.54,.119),Vector3(.144,.125,.026),PAPER_WHITE)
					if index==16:_box(v+Vector3(.025,l+.158,0),Vector3(.147,.021,.046),STEEL)
			13:
				_box(base,Vector3(1.936,.14,.394),NIGHT)
				for n in 3:
					var origin:=base+Vector3(.52*(n-1),.304+.133*(n%2),0.)
					var size:=.397 if n!=1 else .646
					_box(origin,Vector3.ONE*size,RED if n==1 else PAPER_WHITE)
					for j in range(-1,2):
						for i in range(-1,2):
							if (n==1 and (i*j!=0 or (i==0 and j==0))) or (n==0 and i==j) or (n==2 and i*j!=0):
								cap(origin+Vector3(i*.302,j*.302,.506)*size,size*.077,.019,PAPER_WHITE if n==1 else NIGHT,MAT,12,PI*.5)
			24:
				_box(base,Vector3(1.973,.113,.523),NIGHT)
				for n in [-1.,1.]:
					var p:=base+Vector3(n*.482,.393,0)
					_box(p,Vector3(.749,.474,.303),GRAY)
					_box(p+Vector3.UP*.25,Vector3(.329,.129,.185),STEEL,STEELWORK)
					cap(p,.216,.277,NIGHT,MAT,20,PI*.5)
					cap(p+Vector3.BACK*.28,.177,.025,ALLOY,STEELWORK,20,PI*.5)
					cap(p+Vector3.BACK*.311,.148,.039,Color("124065"),STEELWORK,20,PI*.5)
					cap(p+Vector3.BACK*.358,.083,.011,NIGHT,MAT,20,PI*.5)
			0,1,3,7,8,10,21,23,32:
				_box(base+Vector3.UP*.151,Vector3(1.888,.238,.402),WALNUT,WOOD)
				for i in 6:
					var p:=base+Vector3((i-2.5)*.277,.242,.03)
					if index==32:
						cap(p,.106,.163,tint,MAT,10)
						_bar(p,p+Vector3.UP*.614,.012,Color("507137"))
						cap(p+Vector3.UP*.573,.111,.129,trim if i%2 else RED,MAT,9,PI*.5)
					else:
						lathe(p,[.0,.087,.14,.115,.19,.05,.216,.041],trim if i%2 else RED,MAT,10)
						cap(p+Vector3.UP*.213,.044,.029,ALLOY,MAT,8)
			4,5,17,19:
				# Tailor's torso with stand and a narrow collar.
				cap(base,.169,.038,GILT,STEELWORK,10)
				_bar(base,base+Vector3.UP*.56,.029,GILT)
				lathe(base,[.425,.214,.615,.16,.938,.22,1.04,.213,1.13,.072,1.193,.074],trim if side<0 else tint,MAT,16)
				cap(base+Vector3.UP*1.131,.083,.083,ALLOY,STEELWORK,12)
			12,20,25,31:
				var wheel:=base+Vector3.UP*.566
				cap(wheel,.448,.202,NIGHT,MAT,24,PI*.5)
				cap(wheel+Vector3.BACK*.207,.272,.041,trim,STEELWORK,18,PI*.5)
				cap(wheel+Vector3.BACK*.257,.12,.033,tint,MAT,14,PI*.5)
			_:
				for n in 7:
					var rise:=.228+posmod(index*3+n*11,9)*.071
					_box(base+Vector3((n-3)*.251,.5*rise,.0),Vector3(.228,rise,.198),[tint,trim,PAPER_WHITE][n%3],WOOD)
					_box(base+Vector3((n-3)*.251,rise-.095,.105),Vector3(.135,.043,.016),NIGHT)

func marquee(index:int)->void:
	var tint:Color=COLORS[index%12]
	var trim:Color=EDGE[index%12]
	_box(Vector3(0,2.683,.338),Vector3(5.468,.893,.673),tint,MAT)
	for s in [-1.,1.]:
		_box(Vector3(0,2.694+s*.409,.694),Vector3(5.482,.037,.064),trim,STEELWORK)
	if index%3==0:
		for i in 22:
			var x:=(i-10.5)*.32
			var cloth:=tint if i%2 else PAPER_WHITE
			_box(Vector3(x,2.191,.697),Vector3(.321,.097,1.373),cloth)
			_box(Vector3(x,2.081,1.381),Vector3(.321,.247,.066),cloth)
	elif index%3==1:
		for s:float in [-1.,1.]:
			_box(Vector3(s*2.484,2.219,.877),Vector3(3.163,.106,1.771),tint)
			_box(Vector3(s*2.484,2.192,1.76),Vector3(3.158,.05,.069),trim,LAMP)
	else:
		for s:float in [-1.,1.]:
			for j in 3:
				_box(Vector3(s*2.779,2.09-j*.112,.415),Vector3(2.781,.067,.617-j*.118),trim if j==1 else tint)

func ferry(city:Node3D,edge:Vector3,power:bool)->void:
	var col:=Color("176375") if power else Color("9b4931")
	var h:=preload("res://scripts/relief.gd").ground(edge)
	var place:=Vector3(edge.x,h,edge.z)
	_box(Vector3(0,1.325,-1.5),Vector3(6.2,2.85,3.),col)
	_box(Vector3(0,3.139,-1.),Vector3(6.59,.245,4.56),NIGHT)
	_box(Vector3(0,2.7,.861),Vector3(5.98,.776,.434),col)
	for s in [-1.,1.]:
		_box(Vector3(0,2.696+s*.372,1.081),Vector3(6.,.038,.08),GLOW,LAMP)
		_box(Vector3(s*2.,1.424,.024),Vector3(1.71,1.16,.104),NIGHT)
		for j in 4:_box(Vector3(s*(1.396+j*.403),1.425,.083),Vector3(.351,1.054,.047),GRAY,STEELWORK)
		_box(Vector3(s*2.88,1.375,.037),Vector3(.113,2.75,.159),ALLOY,STEELWORK)
		_box(Vector3(s*1.994,.796,.118),Vector3(1.817,.11,.348),STEEL,STEELWORK)
		for j in 6:_box(Vector3(s*(1.178+j*.325),.326,.054),Vector3(.234,.231,.141),AMBER if j%2 else NIGHT)
	_box(Vector3(0,2.209,.359),Vector3(4.462,.235,.157),NIGHT)
	_box(Vector3(0,.016,.39),Vector3(6.512,.089,1.676),GRAY)
	for j in 12:_box(Vector3((j-5.5)*.518,.065,.65),Vector3(.5,.013,1.091),STEEL,STEELWORK)
	for s in [-1.,1.]:
		_box(Vector3(2.78*s,2.641,.385),Vector3(.112,1.134,1.638),col)
		for y in [1.168,1.712]:
			_box(Vector3(s*2.,y,.122),Vector3(1.625,.026,.044),ALLOY)
	var booth:=mount(city,city.shopfronts.enamel,place)
	booth.name="NorthPierGate"
	_sign(booth,"NUCLEAR POWER" if power else "INVOICE MILL",Vector3(0,2.696,1.113),.461,5.647,PAPER_WHITE)
	_sign(booth,"NORTH PIER    /    FREE FERRY",Vector3(0,2.215,.449),.164,3.735,GLOW)
	city.obstacle(booth,Vector3(0,0,-1.5),Vector2(6.2,3.))
	city.register_camera_prop(booth,Vector3(0,1.5,-1.5),Vector3(6.2,3.,3.))
