extends "res://scripts/counter_fittings.gd"

# Each trade has its own silhouette, counter finish and display furniture.
# Share street shells by brand. Cache interiors by individual address.
const PAINT:=[Color("173e50"),Color("0b5890"),Color("0b666b"),Color("32442f"),Color("b43457"),Color("353252"),
	Color("671c2d"),Color("132d39"),Color("195653"),Color("341755"),
	Color("9e3324"),Color("225268"),Color("493232"),Color("182028"),
	Color("1046a0"),Color("63288e"),Color("832630"),Color("0b5a47"),Color("902623")]
const TRIM:=[GILT,ICE,Color("ffb748"),GILT,Color("70f9e0"),Color("ff726e"),
	AMBER,ICE,ALLOY,Color("fa3ccd"),AMBER,ALLOY,GILT,RED,Color("77ceff"),Color("fc58c5"),RED,Color("d69d43"),Color("ffb24f")]
const IVORY:=Color("fff1d6")
const JOBS:={0:"tailor",2:"laundry",3:"coffee",8:"tower",5:"pranks",14:"castle",15:"bell",16:"oven",18:"pizza",1:"tickets"}
const POLES:=[0,6,8,11,12]
const Storefront := preload("res://scripts/storefront_assembly.gd")
var shells:={}
var exterior:ShaderMaterial
# The first sixteen sets come from windows.gd and the original displays.
# venues.py adds the restaurant kitchens and six specialist shops. Keep
# the front, sides and the glass in a swinging door on the same set.
const DISPLAY_COUNT:=28
const SECOND_BAY:={16:25,17:26,18:27}
const STOCK:=[13,14,10,12,19,24,22,4,5,20,8,4,6,21,16,17,23,15,18]
const LATE_DISPLAYS:=[11,12,15,16,17,18,19,20,22,23,25,26,27]
const MAX_CASHIERS:=8
var dill:=preload("res://scripts/deli_mascot.gd").new()
var rooms:={}
var recent:Array[Vector3]=[]
var pending:Dictionary[Vector3,String]={}
var footprints:Array[Rect2]=[]
var entrances:=preload("res://scripts/entrances.gd").new()
var enamel:=preload("res://scripts/novelty_models.gd").surface()

func put(city:Node3D,lot:Node3D,style:int,title:String)->void:
	if not shells.has(style):
		var builder=get_script().new()
		builder.front(style)
		shells[style]=Storefront.assemble(builder,style)
	if not exterior:
		exterior=Storefront.material()
		exterior.set_shader_parameter("wet",city.wet)
	var front_mesh:=MeshInstance3D.new()
	front_mesh.mesh=shells[style]
	front_mesh.material_override=exterior
	front_mesh.visibility_range_end=228.
	lot.add_child(front_mesh)
	var cover:=Storefront.roof(style)
	if not cover.is_empty():
		var shade:Mesh=Storefront.PARTS.get_meta(cover)
		city.shelters.add(&"Shop",lot.global_transform*shade.get_aabb())
	for side in [-1.,1.]:
		var pane=city.block(lot,Vector3(side*2.6,1.32,4.514),Vector3(3.2,1.69,.045),city.GLASS,false)
		var display:int=STOCK[style]
		if side<0:display=SECOND_BAY.get(display,display)
		pane.material_override=city.shop_glass[display]
	if style!=16:
		var off:=.46 if style in [2,3,4,5,7,10,13,14] else -.42 if style==1 else .0
		var high:=style in [8,11,12]
		var plate=city._sign(lot,title,Vector3(off,2.61 if not high else 2.77,5.06),72,IVORY)
		plate.font=city.boulevard.display_font()
		plate.pixel_size=minf((.51 if style in [1,4,7,9,13,15] else .395)/72.,(4.11 if off==0 else 3.75)/plate.font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,72).x)
		if style==18:
			plate.position=Vector3(0,3.25,5.745)
			plate.pixel_size=minf(.76/72.,3.93/plate.font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,72).x)
		plate.name="ShopNameplate"
		plate.outline_size=1
		city.lettering.mount(plate,174.)
		if style>=14:city.restaurant_signs.append(plate)
		else:city.shop_nameplates.append(plate)
	if not JOBS.has(style):
		city.other_shops.append({"lot":lot,"style":style,"title":title})
		lot.set_meta("walk_in",true)
		return
	city.boulevard.districts.recess(lot,style)
	var pivot:=MeshInstance3D.new()
	pivot.position=Vector3(-.81,.16,4.52)
	pivot.name="SwingDoor"
	# Look down the pickup aisle through the door. Keep the oven in one bay.
	var entrance:int=SECOND_BAY.get(STOCK[style],STOCK[style])
	entrances.mount(pivot,float(entrance),true)
	lot.add_child(pivot)
	var marker=city._sign(lot,"OPEN",Vector3(-1.64,1.31,4.605),42,TRIM[style])
	marker.pixel_size=.0043
	marker.outline_size=5
	city.lettering.mount(marker,54.)
	var step:=Vector3(lot.position.x,0,lot.position.z+5.96)
	city.shops_open.append({"door":pivot,"step":step,"lot":lot,"kind":JOBS[style],"style":style,"title":title})
	lot.set_meta("walk_in",true)

func front(id:int)->void:
	var ink:Color=PAINT[id]
	var trim:Color=TRIM[id]
	# Brand-specific blades above the shared Blender shop joinery.
	# The diner gates are batched with their matching stone and enamel.
	if id in [14,15,16,18]:return
	if id in [5,7,9,13]:
		for j in [-1.,1.]:
			for n in 4:
				_box(Vector3(j*(3.55+n*.147),1.47,4.72),Vector3(.063,2.49-n*.164,.33),trim if n%2==0 else ink,LAMP if n%2==0 else MAT)
	var w:=5.53 if id in [1,2,3,4,5,7,10,13,14] else 4.7
	if id in [8,11,12]:
		_box(Vector3(0,2.96,4.73),Vector3(6.44,.41,.6),ink)
		for j in [-1.,1.]:
			_bar(Vector3(j*3.35,3.12,5.035),Vector3(0,3.79,5.035),.085,trim)
			for n in 3:_box(Vector3(0,3.23+n*.19,4.807),Vector3(5.2-n*1.83,.192,.35),ink)
		cap(Vector3(0,3.386,5.),.215,.066,trim,STEELWORK,8,PI*.5)
	elif id in [0,6,9]:
		for j in [-1.,1.]:
			for n in 3:
				_box(Vector3(j*(2.51+n*.22),2.6,4.91),Vector3(.187,1.59-n*.395,.39),ink)
				_box(Vector3(j*(2.51+n*.22),2.6,5.12),Vector3(.087,1.47-n*.395,.025),trim,LAMP)
			for i in 21:
				cap(Vector3((i-10)*.217,2.623+j*.338,5.031),.032,.05,IVORY,LAMP,8,PI*.5)
	elif id in [3,4]:
		var p:=Vector3(-2.061,2.46,5.075)
		lathe(p,[0,.21,.52,.314,.568,.337,.657,.31,.668,0],IVORY,MAT,24)
		cap(p+Vector3.UP*.618,.33,.055,trim,MAT,24)
		_bar(p+Vector3.UP*.57,p+Vector3(.19,1.01,0),.038,trim)
		cap(p+Vector3(0,.32,.26),.124,.048,ink,MAT,16,PI*.5)
	else:
		for j in [-1.,1.]:
			_box(Vector3(0,2.636+j*.352,5.042),Vector3(w,.041,.038),trim,LAMP)
		for n in 3:
			var x:=2.03 if id==1 else -2.23
			_bar(Vector3(x+n*.157-.262,2.419,5.064),Vector3(x+n*.157+.066,2.899,5.064),.058,trim,LAMP)
		if id==2:
			cap(Vector3(-2.,2.66,5.106),.486,.09,IVORY,MAT,32,PI*.5)
			cap(Vector3(-2.,2.66,5.206),.34,.09,ink,STEELWORK,32,PI*.5)
			cap(Vector3(-2.,2.66,5.306),.21,.09,trim,LAMP,32,PI*.5)

# Reuse the same finite rooms whenever a branch opens.
func cache_path(door:Vector3)->String:
	return "res://assets/detail/counters/shop_%d_%d.res"%[floori(door.x),floori(door.z)]

func warm(door:Vector3)->void:
	if rooms.has(door) or pending.has(door) or pending.size()>=4:return
	var path:=cache_path(door)
	if ResourceLoader.exists(path) and ResourceLoader.load_threaded_request(path,"ArrayMesh")==OK:
		pending[door]=path

func _remember(door:Vector3,data:ArrayMesh)->void:
	if rooms.has(door):recent.erase(door)
	elif recent.size()>=MAX_CASHIERS:rooms.erase(recent.pop_front())
	rooms[door]=data
	recent.append(door)

func collect(drain:=false)->void:
	for door:Vector3 in pending.keys():
		var path:=pending[door]
		if not drain and ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
		var data:=ResourceLoader.load_threaded_get(path) as ArrayMesh
		pending.erase(door)
		if data and not drain and not rooms.has(door):_remember(door,data)

func suite(style:int,door:Vector3)->ArrayMesh:
	var data:=rooms.get(door) as ArrayMesh
	if not data and pending.has(door):
		data=ResourceLoader.load_threaded_get(pending[door]) as ArrayMesh
		pending.erase(door)
	if not data and JOBS.has(style) and ResourceLoader.exists(cache_path(door)):
		data=load(cache_path(door)) as ArrayMesh
	# Custom addresses, changes in tenancy and the island deli can still
	# use the original recipe. Never borrow a different store's furniture.
	if not data or data.get_meta("style",-1)!=style or data.get_meta("door",Vector3.INF)!=door:
		var builder=get_script().new()
		builder.interior(style,hash(door))
		data=builder.bake()
		data.set_meta("footprints",builder.footprints)
		data.set_meta("style",style)
		data.set_meta("door",door)
	_remember(door,data)
	return data

func interior(style:int,place:=0)->void:
	var chain:=style in [14,15,18]
	var layout:=posmod(place>>7,6)
	var signature:=posmod(place,12)
	# Keep upholstery, table arrangements, lighting and the art rotation
	# independent. Reuse the address seed without touching simulation RNG.
	var seats:=posmod(place>>13,1024)
	var canopy:=posmod(place>>23,4)
	var fabric:=Color.from_hsv(posmod(place>>6,360)/360.,.52,.51)
	var top:int=[12,24,4,11,12,24][layout]
	var floor_tag:int=[12,15,22,4,ENCAUSTIC if style==15 else MOSAIC,15][layout]
	var theme:Color=[Color("946039"),Color("36445a"),Color("c58252"),Color("395650"),Color("80505c"),Color("693d2b")][signature%6]
	var pigment:Color=PAINT[style]
	var accent:Color=TRIM[style]
	if style==18:
		fabric=Color("932a26")
		theme=Color("6f3325")
		floor_tag=15
	var food:=style>=14 or style==3
	var office:=style in [7,8]
	if chain:
		pigment=pigment.lerp(theme,.22)
		_ceiling(canopy,theme,place)
	var wood:=Color("623d2f") if style in [3,18] else Color("292e38") if office else Color("ad7554") if food else Color("463c39")
	_box(Vector3(0,1.24,-2.55),Vector3(8.68,2.25,.19),pigment)
	_box(Vector3(0,2.328,.8),Vector3(8.6,.02,7.16),IVORY if layout!=4 else GRAY,19)
	_box(Vector3(0,.143,.82),Vector3(8.6,.006,7.19),GRAY)
	footprints.append(Rect2(-2.175,-.575,4.35,.83))
	if style==3 or (chain and floor_tag==WOOD):
		# Stagger actual sawn pieces. The previous grid cut across the
		# wood every 49 cm, more like parquet tiles than long boards.
		for x in range(-20,20):
			var left:=-2.764
			var first:=.66+.47*posmod(x*7+place,4)
			for z in 5:
				var right:=minf(4.402,left+(first if z==0 else 2.095))
				var dye:=wood.lightened(.119+.027*posmod(x*31+z*3,6))
				if style==3:dye=Color("865133").lightened(.024*posmod(x*17+z*5,8))
				_box(Vector3(.217*(x+.5),.152,(left+right)*.5),Vector3(.214,.011,right-left-.003),dye,WOOD)
				left=right
				if left>=4.402:break
	else:
		# Grouted tile and matched baseboard
		for i in range(-9,9):
			for j in range(-5,9):
				var marble:=Color("eecfa3").lerp(Color("fffbe3"),.11*posmod(i*23+j*7,9))
				if (i+j)%2==0:marble=Color("394568") if style in [14,16] else marble.lerp(pigment,.22)
				if style==2:marble=Color("57adb0") if i in [-5,4] or j in [1,6] else CERAMIC
				if office:marble=Color("344156") if (i+j)%2==0 else Color("344962")
				if style==17:marble=Color("1e342f") if (i+j)%2==0 else CHALK
				_box(Vector3(i*.49+.245,.152,j*.49+.245),Vector3(.487,.011,.487),marble if not chain or layout<2 else CHALK,floor_tag if chain else 16 if office else 15)
	for side in [-1.,1.]:
		if style!=17:
			# Stone reveal, interior metal casement and rubber seal.
			var bay:=Vector3(side*2.577,1.334,4.358)
			pad_mesh(bay-Vector3.UP*.782,Vector3(3.235,.066,.372),IVORY,12,.016)
			for edge in [-1.,1.]:
				_box(bay+Vector3(1.543*edge,.0,.0),Vector3(.066,1.622,.351),pigment,STEELWORK)
				_box(bay+Vector3(.0,.767*edge,.0),Vector3(3.137,.061,.328),pigment,STEELWORK)
				_box(bay+Vector3(1.498*edge,.0,.137),Vector3(.031,1.529,.025),JET)
				_box(bay+Vector3(.0,.725*edge,.137),Vector3(3.01,.03,.025),JET)
			_box(bay+Vector3(.023*side,.0,.116),Vector3(.052,1.484,.078),pigment,STEELWORK)
		_box(Vector3(side*4.22,1.234,.79),Vector3(.128,2.22,7.09),pigment,17)
		_box(Vector3(side*4.13,.638,.8),Vector3(.073,.97,7.08),wood,([23,WICKER,JADE_TILE,DELFT,WOOD,23][layout] if chain else WOOD))
		for y in [.212,1.12,2.189]:_box(Vector3(side*4.08,y,.86),Vector3(.059,.037,7.13),accent,LAMP)
		for n in 4:
			var at:=Vector3(side*3.655,1.08,-1.9+n*1.59)
			var seat:=(seats>>(2*(n-1 if side<0. else n+2)))&3 if n>0 else 0
			var size:=Vector2(.81,.95) if n==0 else Vector2(1.22,1.29)
			var foot_center:=Vector2(side*(3.67 if n==0 else 3.376),at.z)
			if n>0 and (style==3 or (chain and seat==1)):
				size=Vector2(.386,.414)
				foot_center.x=side*3.213
				for end in [-1.,1.]:
					footprints.append(Rect2(foot_center+Vector2(-.12*side-.177,end*.647-.147),Vector2(.354,.294)))
			footprints.append(Rect2(foot_center-size*.5,size))
			if chain and n==3 and side>0.:
				# Leave the call button and an approach to the elevator clear.
				planter(Vector3(3.708,.165,2.768))
			elif chain and n>0 and seat==0:
				_ledge(at,side,theme)
			elif chain and n>0 and seat==1:
				cafe_table(at,side)
			elif n>0 and style==2:
				washer(at,side,n)
			elif n>0 and style==3:
				cafe_table(at,side)
			elif n>0 and office:
				office_side(at,side,n)
			elif n==0:
				_box(at,Vector3(.81,1.921,.91),JET)
				_box(at+Vector3(0,.06,.47),Vector3(.751,1.6,.039),Color("212c35"),STEELWORK)
				for s in 5:
					var ledge:=at+Vector3(0,.707-.311*s,.508)
					_box(ledge,Vector3(.79,.036,.168),STEEL,STEELWORK)
					for k in 5:
						var row:=posmod((place>>(s*5))+(6 if side==1. else 0),5) if chain else 0
						var can_color:Color=[RED,AMBER,accent,IVORY,CAPS[1]][(s+k/3+row)%5]
						cap(ledge+Vector3((k-2)*.14,.021,.02),.059,.202,can_color,MAT,8)
						cap(ledge+Vector3((k-2)*.14,.137,.02),.061,.035,IVORY,MAT,8)
			elif food:
				var p:=at+Vector3(-.483*side,-.25,0)
				_box(p,Vector3(1.571,.082,.65),IVORY,top)
				cap(p+Vector3.DOWN*.665,.091,.65,STEEL,STEELWORK,10)
				cap(p+Vector3.DOWN*.67,.32,.052,GRAY,STEELWORK,14)
				for j in [-1.,1.]:
					_box(p+Vector3(0,-.452,j*.55),Vector3(1.59,.434,.416),wood,WOOD)
					pad_mesh(p+Vector3(0,-.248,j*.55),Vector3(1.599,.104,.452),fabric if chain and seat==2 else pigment,VINYL,.044)
					pad_mesh(p+Vector3(0,.003,j*.72),Vector3(1.596,.557,.134),fabric if chain and seat==2 else pigment,VINYL,.053)
					_box(p+Vector3(0,.265,j*.72),Vector3(1.588,.034,.133),accent)
					lathe(p+Vector3(side*.452,.045,j*.085),[0,.04,.165,.067,.178,.042,.22,.023],RED if j==1 else AMBER,MAT,10)
				_box(p+Vector3(.669*side,.126,0),Vector3(.155,.174,.11),STEEL,STEELWORK)
			else:
				_box(at,Vector3(.55,1.84,1.492),wood,WOOD)
				for r in range(4):
					_box(at+Vector3(-side*.17,r*.43-.824,0),Vector3(.655,.05,1.46),IVORY)
					for j in 4:
						_box(at+Vector3(-side*.328,r*.43-.634,j*.351-.53),Vector3(.275,.31,.31),CAPS[(r+j+n)%3])
			# Keep the fluorescent fixtures in utility spaces. Cafés get
			# tracks and downlights, offices have inset louvres.
			var light:=at+Vector3(-side*1.93,1.214,0)
			if style==3 or food:
				if n==0:_box(light+Vector3(.0,.0,2.62),Vector3(.054,.037,6.02),CHARCOAL,STEELWORK)
				for dx in [-.38,.38]:
					var bulb:=light+Vector3(0,-.145,dx)
					cap(bulb,.082,.14,JET,STEELWORK,16)
					cap(bulb+Vector3.DOWN*.004,.067,.02,COPPER,STEELWORK,16)
					cap(bulb+Vector3.DOWN*.008,.057,.014,IVORY,LAMP,16)
			else:
				_box(light,Vector3(1.315,.038,.212),IVORY,LAMP)
				_box(light+Vector3.UP*.02,Vector3(1.381,.04,.279),STEEL,STEELWORK)
				for k in range(-5,6):_box(light+Vector3(.114*k,-.027,.0),Vector3(.011,.018,.226),CHROME,STEELWORK)
			if n>0 and (chain or office or style==3):
				var center:=Vector3(side*4.027,1.674,at.z)
				mural(center,Vector3.LEFT*side,1.271,posmod(n+signature+int(side)*3,12))
			if n>0 and chain and canopy in [1,3]:
				var shade:=at+Vector3(-side*.65,.831,.0)
				_bar(shade,shade+Vector3.UP*.41,.013,GILT)
				oval(shade,Vector3(.142,.147,.142),CHALK,.0,.0,LAMP,16)
				cap(shade+Vector3.UP*.098,.094,.081,theme,11,20)
			elif n>0:
				_bar(at+Vector3(-side*.65,.77,0),at+Vector3(-side*.65,1.22,0),.016,CHARCOAL)
				lathe(at+Vector3(-side*.65,.674,0),[0,.211,.018,.213,.182,.066,.211,.057],accent,STEELWORK,20)
				cap(at+Vector3(-side*.65,.657,0),.184,.02,IVORY,LAMP,18)
	if style==3:
		# Timber baffles, recessed strip and brass nosings at the bar.
		_box(Vector3(0,2.297,-.066),Vector3(4.864,.05,1.348),ESPRESSO)
		for k in range(-24,25):
			_box(Vector3(k*.098,2.235,-.066),Vector3(.064,.092,1.32),wood.lightened(.057*posmod(k,4)),WOOD)
		for j in [-1.,1.]:
			_box(Vector3(.0,2.221,.598*j-.066),Vector3(4.837,.113,.03),GILT,STEELWORK)
			_box(Vector3(.0,2.167,.598*j-.066),Vector3(4.81,.016,.029),IVORY,LAMP)
	# Slatted counter and brass foot rail
	_box(Vector3(0,.549,-.16),Vector3(4.35,.807,.83),wood,WOOD)
	if chain and layout in [1,2,4]:
		_box(Vector3(0,.575,.258),Vector3(4.32,.714,.075),theme,[WICKER,JADE_TILE if style==15 else DELFT,12][layout%3])
	else:
		for i in range(-22,23):
			_box(Vector3(.096*i,.579,.259),Vector3(.079,.74,.075),wood.lightened(.034*posmod(i*3,5)),WOOD)
	pad_mesh(Vector3(0,1.013,-.135),Vector3(4.57,.129,1.03),IVORY,top if chain else 12,.031)
	_box(Vector3(0,.902,.308),Vector3(4.42,.037,.037),accent,LAMP)
	_bar(Vector3(-2.139,.3,.376),Vector3(2.139,.3,.376),.035,GILT)
	for x in [-2.,-.71,.71,2.]:_bar(Vector3(x,.3,.25),Vector3(x,.3,.388),.034,GILT)
	for i in range(-2,3):
		var x:=i*1.13
		var p:=Vector3(x,1.567,-2.385)
		_box(p,Vector3(1.125,1.12,.11),wood,WOOD)
		_box(p+Vector3(0,.0,.059),Vector3(1.035,1.03,.03),INK_BOARD if i%2==0 else pigment,MAT)
		_box(p+Vector3(0,.498,.085),Vector3(1.025,.025,.03),accent,LAMP)
		for j in range(0 if food or office or style==2 else 5):
			_box(p+Vector3(-.093,.11-j*.113,.082),Vector3(.461+.112*((j+i+5)%3),.034,.006),IVORY)
			_box(p+Vector3(.385,.11-j*.113,.082),Vector3(.09,.034,.006),accent)
	_box(Vector3(0,.719,-2.02),Vector3(6.14,.54,.764),GRAY,STEELWORK)
	_box(Vector3(0,1.0,-2.02),Vector3(6.18,.081,.798),STEEL,STEELWORK)
	_box(Vector3(0,.741,.358),Vector3(1.44,.345,.085),pigment)
	# Customer display, till, receipt, card reader and tip jar
	_box(Vector3(.914,1.126,-.01),Vector3(.516,.085,.506),GRAY,STEELWORK)
	_box(Vector3(.914,1.24,-.084),Vector3(.095,.248,.146),CHARCOAL)
	_box(Vector3(.914,1.372,.012),Vector3(.534,.329,.074),JET)
	_box(Vector3(.914,1.372,.051),Vector3(.483,.283,.01),INK_BOARD)
	_box(Vector3(.586,1.103,.216),Vector3(.152,.055,.201),CHARCOAL)
	for j in 3:
		for i in 3:_box(Vector3(.542+.042*i,1.135,.208+j*.039),Vector3(.032,.011,.029),ICE if i==2 else GRAY)
	if style!=17:
		cap(Vector3(-.697,1.077,.047),.091,.17,accent,STEELWORK,18)
		cap(Vector3(-.697,1.241,.047),.097,.016,STEEL,STEELWORK,18)
	if style==3:coffee_bar()
	elif style==2:laundry_counter()
	elif office:reception()
	elif style==17:butcher()
	elif food:
		for i in 3:
			var p:=Vector3(-1.87+i*.353,1.08,-.117)
			lathe(p,[0,.097,.327,.136,.344,.126],IVORY,MAT,14)
			cap(p+Vector3.UP*.334,.143,.034,pigment,MAT,14)
			_bar(p+Vector3.UP*.364,p+Vector3(.048,.536,.025),.012,accent)
			cap(p+Vector3(0,.185,.117),.063,.01,pigment,MAT,16,PI*.5)
		for i in (0 if style==18 else 4):
			var p:=Vector3(1.32+.237*i,1.083,.036)
			cap(p,.112,.017,accent,MAT,16)
			if style==15:
				# A folded shell with two ridged edges, lettuce, cheese and tomatoes.
				for side in [-1.,1.]:
					oval(p+Vector3(0,.079,.041*side),Vector3(.104,.065,.009),AMBER,.0,.0,MAT,18)
				for j in 18:
					var x:=(j-9)*.0091
					var y:=sqrt(maxf(.0,.009-x*x))*.413+.104
					oval(p+Vector3(x,y+.014*sin(float(j)),.021*cos(j*7.)),Vector3(.013,.013,.013),[Color("80a12c"),Color("7e3c25"),AMBER,RED][j%4],.0,.0,MAT,6)
				continue
			if style==16:
				lathe(p,[.015,.061,.087,.099,.109,.103,.109,.089],IVORY,MAT,20)
				cap(p+Vector3.UP*.08,.093,.024,Color("8f3926"),MAT,18)
				for j in 12:
					var a:=j*2.19
					oval(p+Vector3(.051*sin(a),.104,.053*cos(a)),Vector3(.019,.011,.013),WALNUT,.0,.0,MAT,7)
				continue
			lathe(p,[.023,.081,.058,.101,.08,.092],Color("e49339"),MAT,16)
			cap(p+Vector3.UP*.079,.106,.029,Color("542320"),MAT,16)
			cap(p+Vector3.UP*.109,.108,.012,Color("7fa632"),MAT,16)
			lathe(p,[.12,.1,.153,.101,.19,.082,.201,.05,.201,0],Color("efaf45"),MAT,16)
	else:
		for s in [-1.,1.]:
			_bar(Vector3(s*2.94,.16,-.1),Vector3(s*2.94,2.22,-.1),.034,STEEL)
			for i in 5:
				var y:=.306+i*.419
				_box(Vector3(2.94*s,y,0),Vector3(.88,.043,.635),GRAY)
				for j in 2:
					for k in 4:_box(Vector3(2.94*s-.201+j*.406,y+.05+.064*k,.03),Vector3(.385,.061,.493),[accent,CAPS[i%3],GILT,STEEL][j+k&3])
const INK_BOARD:=Color("152339")

# The island shop placements include the normal of the actual entrance.
# Use the level branches and leave hillside steps to the outdoor directory.
func open_delis(city:Node3D)->Dictionary:
	var openings:={}
	var directory:RefCounted=city.directory
	var addresses:Array=directory.signs.get(directory.DELI,[]).duplicate()
	addresses.sort_custom(func(a:Vector4,b:Vector4):return Vector2(a.x,a.y).length_squared()<Vector2(b.x,b.y).length_squared())
	var used:=[]
	var finish:=enamel
	var lobby=get_script().new()
	lobby._vestibule()
	var mesh:ArrayMesh=lobby.bake()
	for p:Vector4 in addresses:
		var step:Vector3=directory.position(p)
		var out:Vector3=directory.normal(p)
		var edge:=step-out*1.26
		var cell:=Vector2i(floori((edge.x-out.x*.29)/23.),floori((edge.z-out.z*.29)/23.))
		if not city.island.lots.has(cell) or cell in used:continue
		var bounds:Rect2=city.island.lots[cell]
		var h:=preload("res://scripts/relief.gd").altitude(bounds.get_center())
		if h>.03 or minf(bounds.size.x,bounds.size.y)<9.28:continue
		if not city.clear_at(step-out*.578,.42) or not city.clear_at(step,.65):continue
		var lot:=Node3D.new()
		lot.name="SilentButDeli"
		lot.transform=Transform3D(Basis(Vector3.UP,atan2(out.x,out.z)),edge-out*4.127+Vector3.UP*h)
		city.add_child(lot)
		var foyer:=MeshInstance3D.new()
		foyer.mesh=mesh
		foyer.material_override=finish
		foyer.visibility_range_end=175.
		foyer.visibility_range_end_margin=12.
		lot.add_child(foyer)
		var leaf:=MeshInstance3D.new()
		leaf.name="SwingDoor"
		leaf.position=Vector3(-.81,.147,4.52)
		leaf.visibility_range_end=175.
		leaf.visibility_range_end_margin=12.
		entrances.mount(leaf,15.,true)
		lot.add_child(leaf)
		var tag:=Label3D.new()
		tag.text="OPEN"
		tag.position=Vector3(1.41,1.51,4.621)
		tag.font=preload("res://scripts/air_type.gd").BOLD
		tag.font_size=56
		tag.pixel_size=.0033
		tag.modulate=ICE
		city.lettering.mount(tag,54.)
		lot.add_child(tag)
		dill.put(city,lot,step,out)
		city.shops_open.append({"door":leaf,"step":step,"lot":lot,"normal":out,"kind":"deli","style":17,"title":directory.DELI})
		used.append(cell)
		city.island.doors[cell]=out
		openings[Vector2i((Vector2(edge.x,edge.z)*100.).round())]=true
		break
	return openings

func _vestibule()->void:
	_box(Vector3(0,2.137,4.245),Vector3(1.59,.081,.368),GILT)
	for j in [-1.,1.]:
		_box(Vector3(.787*j,1.07,4.424),Vector3(.071,2.16,.114),GILT,STEELWORK)
		_box(Vector3(.711*j,1.052,4.423),Vector3(.044,2.08,.045),Color("e8ac6e"),LAMP)
	_box(Vector3(0,.081,4.498),Vector3(1.57,.156,.389),WALNUT,WOOD)
	_box(Vector3(0,.165,4.468),Vector3(1.51,.015,.321),Color("255046"))
	_box(Vector3(1.41,1.51,4.55),Vector3(.792,.293,.111),CHARCOAL)
	_box(Vector3(1.41,1.4,4.614),Vector3(.695,.009,.009),ICE,LAMP)

func _ledge(at:Vector3,side:float,hue:Color)->void:
	var p:=at+Vector3(.037*side,-.047,.0)
	pad_mesh(p,Vector3(.771,.081,1.481),hue,WOOD,.028)
	for i in [-1.,1.]:
		var seat:=p+Vector3(-.678*side,-.261,.354*i)
		var leg:=seat-Vector3.UP*.608
		cap(leg,.186,.034,CHARCOAL,11,22)
		cap(leg,.042,.597,STEEL,11,18)
		cap(seat,.221,.032,STEEL,11,24)
		lathe(seat,[.031,.204,.046,.222,.097,.222,.124,.201,.128,.001],hue,VINYL,24)
		var joint:=p+Vector3(side*.253,-.045,i*.443)
		_bar(joint,joint-Vector3.UP*.814,.037,STEEL)
		var meal:=p+Vector3(-.126*side,.053,i*.342)
		pad_mesh(meal,Vector3(.323,.021,.429),JET,MAT,.01)
		_box(meal+Vector3.UP*.013,Vector3(.248,.013,.306),MILK_PAPER,PAPER)
		lathe(meal+Vector3(.075*side,.014,.096),[.0,.043,.13,.059,.139,.053],PAINT[14 if side>0 else 15],MAT,16)
		cap(meal+Vector3(.075*side,.152,.096),.06,.013,CHALK,MAT,14)
		_bar(meal+Vector3(.075*side,.16,.096),meal+Vector3(.103*side,.272,.096),.005,RED)
		pad_mesh(meal+Vector3(-.015,.06,-.062),Vector3(.173,.082,.122),CHALK,PAPER,.032,Basis(Vector3.UP,.138))

# Narrow acoustic baffles over the queue, or a recessed coffer with
# adjustable downlights. Keep the elevator landing clear on the right.
func _ceiling(kind:int,tint:Color,place:int)->void:
	var width:=1.83+.067*posmod(place>>11,10)
	var y:=2.298
	if kind in [0,3]:
		var count:=12+posmod(place>>16,9)
		for i in count:
			var k:=float(i)/(count-1)-.5
			var offset:=.021*cos(k*9.5) if kind==3 else .0
			_box(Vector3(k*width,y+offset,1.03),Vector3(.058,.086,5.62),tint.lightened(.031*posmod(i+place,5)),WOOD)
		for j in [-1.,1.]:
			_box(Vector3(j*width*.37,2.222,1.03),Vector3(.026,.014,5.37),IVORY,LAMP)
	else:
		pad_mesh(Vector3(0,y,.87),Vector3(width,.082,5.146),tint,WOOD if kind==1 else 19,.032)
		pad_mesh(Vector3(.0,y-.041,.87),Vector3(width-.134,.021,4.99),IVORY if kind==2 else JET,19,.008)
		for i in 4:
			for j in [-1.,1.]:
				var p:=Vector3(j*width*.39,y-.072,-1.15+i*1.342)
				cap(p,.091,.023,STEEL,STEELWORK,16)
				cap(p-Vector3.UP*.006,.069,.009,IVORY,LAMP,16)

const MILK_PAPER:=Color("efdbc7")
