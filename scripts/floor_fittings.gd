extends "res://scripts/branch_fittings.gd"

# All parts are batched into one indexed surface per floor. A central aisle
# from the elevator to the view stays clear even on a narrow setback.
const Book:=preload("res://scripts/floor_book.gd")
const MARBLE:=12
const MIRROR:=13
const SPECKLE:=15
const WEAVE:=16
const PLASTERED:=17
const DISPLAY:=46
const PRINT:=18
const ACOUSTIC:=19
const COLOURS:=[
	[Color("295256"),Color("e0ab72"),Color("f2eadb"),Color("976545")],
	[Color("404c63"),Color("ddb386"),Color("e8e6e2"),Color("654332")],
	[Color("586247"),Color("df8053"),Color("ece2ce"),Color("a06c45")],
	[Color("84463c"),Color("c2a17b"),Color("e7d7b9"),Color("683e2b")],
	[Color("216588"),Color("d29242"),Color("f4eee2"),Color("957353")],
	[Color("343e42"),Color("b39567"),Color("c8c3b8"),Color("553933")],
	[Color("72556d"),Color("e59b75"),Color("ede5e1"),Color("935d45")],
	[Color("43556f"),Color("69bba8"),Color("d9e3e2"),Color("967256")],
	[Color("264736"),Color("c6ae67"),Color("f0e6d1"),Color("714731")],
	[Color("6c392e"),Color("79adac"),Color("e0d3bc"),Color("a67e56")]
]
var w:=4.
var d:=4.
var style_id:=0
var rng:=RandomNumberGenerator.new()
var surface_color:Color
var veneer:Color
var feature_at:=Vector3.ZERO
var feature_name:=""
var feature_line:=""
var lamps:Array[Vector3]=[]
var wall_art:=0
var window_sill:=.44
var glass_width:=.0
var glass_height:=.0

func build(p:Dictionary)->void:
	w=p.w
	d=p.d
	style_id=p.type
	rng.seed=p.seed*977
	var palette:Array=COLOURS[(p.finish+rng.randi_range(0,9))%COLOURS.size()]
	tone=palette[0].lerp(palette[1],rng.randf_range(0.,.14))
	accent=palette[1]
	surface_color=palette[2]
	veneer=palette[3]
	plan=rng.randi_range(0,3)
	index=rng.randi_range(0,23)
	wall_art=rng.randi_range(0,11)
	var s:=1. if plan%2 else -1.
	_skin(s)
	_furnish(s)
	_details(s)
	_trim(s)

func _skin(s:float)->void:
	var home:=style_id in [Book.STUDIO,Book.PENTHOUSE,Book.LOFT,Book.BREAKFAST,Book.QUIET,Book.BOOKS,Book.LOUNGE,Book.VINYL,Book.PILATES]
	var clinical:=style_id in [Book.LAB,Book.CLINIC,Book.WORKSHOP,Book.GREENHOUSE]
	var club:=style_id in [Book.CLUB,Book.SCREEN,Book.VINYL,Book.BILLIARDS]
	var carpet:=style_id in [Book.BOARD,Book.SCREEN,Book.EDIT,Book.DESKS,Book.BILLIARDS]
	var material_id:=WOOD if home else WEAVE if carpet else SPECKLE if clinical else MARBLE
	if style_id in [Book.BREAKFAST,Book.GREENHOUSE] and plan%2==1:
		material_id=ENCAUSTIC if style_id==Book.BREAKFAST else JADE_TILE
	elif carpet and plan%2==0:
		material_id=TWEED if style_id==Book.BOARD else HERRINGBONE
	var floor_color:=veneer.lightened(.2) if home else tone.lightened(.13) if carpet else surface_color
	var nx:=ceili(2.*w/(.217 if home else .926))
	var nz:=ceili(2.*d/(2.327 if home else .926))
	var dx:=2.*w/nx
	var dz:=2.*d/nz
	_box(Vector3(0,.043,0),Vector3(w*2,.184,d*2),GRAY,MAT)
	for i in nx:
		var stagger:=rng.randf_range(.19,.86) if home else .0
		for k in range(-1 if home else 0,nz):
			var left:=maxf(-d,-d+(k+stagger)*dz)
			var right:=minf(d,-d+(k+stagger+1.)*dz)
			var p:=Vector3(-w+(i+.5)*dx,.139,(left+right)*.5)
			_box(p,Vector3(dx-.003,.011,right-left-.003),floor_color.darkened(rng.randf_range(.0,.127 if home else .049)),material_id)
	_box(Vector3(0,3.004,0),Vector3(w*2,.092,d*2),CHARCOAL if club else surface_color,ACOUSTIC)
	_box(Vector3(0,1.55,d+.055),Vector3(w*2,.0+2.905,.11),veneer if home or club else surface_color,WOOD if home or club else PLASTERED)
	for j in [-1.,1.]:
		var tint:=tone if j==s and not clinical else surface_color
		var facing:=PLASTERED
		if j==s and not clinical:
			if club:facing=STELLA if plan==1 else DECO_FAN
			elif home and plan!=0:facing=[LEAF_PRINT,SCALLOP,CITRUS,DECO_FAN,PLASTERED,WICKER][(wall_art+plan)%6]
		_box(Vector3(j*(w+.054),1.537,.0),Vector3(.109,2.94,d*2+.123),tint,facing)
		_box(Vector3(j*(w-.018),.211,0),Vector3(.048,.138,d*2),veneer,WOOD)
		_box(Vector3(j*(w-.035),.285,0),Vector3(.037,.018,d*2),accent,BRUSH)
		_box(Vector3(j*(w-.073),2.87,0),Vector3(.153,.162,d*2),veneer if home else CHARCOAL,WOOD if home else MAT)
		_box(Vector3(j*(w-.129),2.789,0),Vector3(.027,.01,d*2),ALLOY,LAMP)
		_box(Vector3(j*(w*.5+.55),.203,d-.021),Vector3(w-1.12,.123,.046),veneer,WOOD)
		if club or j==s:
			for k in range(ceili(d*4.4)):
				var z:float=d-.041-.106*k
				_box(Vector3(j*(w-.047),1.526,z),Vector3(.072,2.542,.072),veneer.lightened(.034*posmod(k,4)),WOOD)
	# Real opening, with mullions, return trim, a lower spandrel and a radiator.
	window_sill=.284 if home or style_id==Book.LOUNGE else .644 if clinical else .487
	glass_width=w*2-.50
	glass_height=2.723-window_sill
	_box(Vector3(0,window_sill*.5,-d),Vector3(w*2,window_sill,.154),CHARCOAL,BRUSH)
	_box(Vector3(0,window_sill,-d+.032),Vector3(w*2,.069,.269),veneer,WOOD)
	_box(Vector3(0,2.855,-d),Vector3(w*2,.31,.231),CHARCOAL,BRUSH)
	for j in [-1.,1.]:
		_box(Vector3(j*(w-.113),1.47,-d),Vector3(.279,2.894,.195),CHARCOAL,BRUSH)
		_box(Vector3(j*(w-.229),1.514,-d+.113),Vector3(.043,2.38,.043),STEEL,BRUSH)
	var panes:=clampi(roundi(w*.72),2,5)*2+1
	for i in range(1,panes):
		var x:=glass_width*(float(i)/panes-.5)
		_box(Vector3(x,1.526,-d+.008),Vector3(.061,2.476,.107),CHARCOAL,BRUSH)
		_box(Vector3(x+.017,1.526,-d+.065),Vector3(.009,2.476,.009),STEEL,BRUSH)
	if home:
		for j in [-1.,1.]:
			var spread:=rng.randf_range(.42,.85)
			for i in 11:
				var x:float=j*(w-.19-spread*i/11.)
				_box(Vector3(x,1.536,-d+.193+.03*cos(i*PI)),Vector3(spread/10.,2.693,.136),surface_color.darkened(.073*(i%3)),BOUCLE if plan%2 else WEAVE)
	else:
		for i in range(rng.randi_range(2,9)):
			_box(Vector3(0,2.638-i*.066,-d+.137),Vector3(glass_width,.025,.083),STEEL,BRUSH)
	# Pendant positions are tied to the seating bays, not a uniform grid.
	for j in [-1.,1.]:
		var x:float=j*(w*.58)
		for z in [-d*.49,d*.4]:
			lamps.append(Vector3(x,2.693,z))
			if clinical or carpet:
				_box(Vector3(x,2.918,z),Vector3(1.46,.082,.454),GRAY,BRUSH)
				_box(Vector3(x,2.867,z),Vector3(1.376,.026,.386),EDGE_WHITE,LAMP)
				for n in 7:_box(Vector3(x+(n-3)*.211,2.847,z),Vector3(.017,.022,.411),STEEL,BRUSH)
			elif plan<2:
				_bar(Vector3(x,2.956,z),Vector3(x,2.448,z),.014,JET)
				lathe(Vector3(x,2.402,z),[.0,.318,.035,.319,.19,.198,.264,.077,.282,.027],accent if j!=s else tone,BRUSH,24)
				cap(Vector3(x,2.391,z),.293,.019,ALLOY,LAMP,24)
			else:
				cap(Vector3(x,2.839,z),.392,.099,STEEL,BRUSH,24)
				cap(Vector3(x,2.831,z),.359,.013,ALLOY,LAMP,24)
	if clinical or style_id==Book.DESKS:
		for x in [-1.,1.]:
			var p:=Vector3(x*.872,2.926,.0)
			_box(p,Vector3(.456,.052,.543),GRAY,MAT)
			for i in 9:_box(p+Vector3(0,-.031,(i-4)*.051),Vector3(.417,.026,.024),STEEL,BRUSH)

const EDGE_WHITE:=Color("e7f5ff")
func _vacant(at:Vector3,size:Vector2)->bool:
	var area:=Rect2(Vector2(at.x,at.z)-size*.5,size)
	if not Rect2(-w,-d,w*2,d*2).encloses(area):return false
	for taken:Rect2 in obstacles:
		if area.grow(.114).intersects(taken):return false
	return true

func _trim(s:float)->void:
	for side in [-1.,1.]:
		if side<0. and style_id in [Book.PILATES,Book.FITNESS]:
			var mid:=Vector3(-w+.086,1.707,-d*.179)
			var span:=minf(5.159,d*1.188)
			_box(mid,Vector3(.061,1.961,span+.112),veneer,WOOD)
			for j in [-1.,1.]:
				_box(mid+Vector3(.048,.948*j,.0),Vector3(.039,.038,span+.087),STEEL,BRUSH)
				_box(mid+Vector3(.048,.0,(span*.5+.028)*j),Vector3(.042,1.922,.038),STEEL,BRUSH)
				_box(mid+Vector3(.126,-.579,j*span*.424),Vector3(.241,.055,.054),STEEL,BRUSH)
			_bar(mid+Vector3(.231,-.579,-span*.495),mid+Vector3(.231,-.579,span*.495),.042,OAK,WOOD)
			continue
		var n:=2 if style_id in [Book.GALLERY,Book.LOFT,Book.CLINIC] or d>=4.6 else 1
		for i in n:
			var z:float=(-.50+i*.625)*d if n>1 else -.22*d
			var breadth:=minf(2.228,d*.493) if n>1 else minf(2.782,d*.68)
			var panel:=Vector3((w-.086)*side,1.945,z)
			if not _wall_unit(panel,side,breadth):
				mural(panel,Vector3.LEFT*side,breadth,posmod(wall_art+i+int(side+1)*2,12))
	var near:=Vector3(s*(w-.501),0,d-.538)
	var far:=Vector3(-s*(w-.549),0,-d+.628)
	if w>3.25 and _vacant(near,Vector2(.74,.74)):_pot(near)
	if w>4.26 and d>3.68 and _vacant(far,Vector2(.74,.74)):_pot(far)
	for j in [-1.,1.]:
		var x:float=j*(w*.5+.47)
		_box(Vector3(x,2.331,d-.025),Vector3(.114,.074,.079),BRONZED,BRUSH)
		_box(Vector3(x,2.274,d-.066),Vector3(.086,.073,.078),MILK,LAMP)
	# Elevator mat with two brass inlaid stripes.
	_box(Vector3(0,.149,d-.73),Vector3(2.23,.007,1.24),tone.darkened(.33),WEAVE)
	for k in [0.,1.]:_box(Vector3(0,.154,d-1.227+k*.043),Vector3(2.131,.002,.017),accent,MAT)
const BRONZED:=Color("976840")

# Side bays fit the body of the tower. The center is a clear route
# between the landing and the observation rail. Allow for the camera
# moving through it as well as the width of a standing adult.
func _furnish(s:float)->void:
	var x:=minf(w-1.162,w*.61)
	var z:=minf(d-1.62,d*.42)
	var a:=Vector3(s*x,0,-z*.44)
	var b:=Vector3(-s*x,0,.15)
	var long:=d>=4.28
	var wide:=w>=3.775
	var center:=Vector3.ZERO
	match style_id:
		Book.STUDIO,Book.PENTHOUSE:
			_bed(a,style_id==Book.PENTHOUSE)
			_living(b,wide)
			if long:_kitchen(Vector3(-s*x,0,d-1.18),s)
			if style_id==Book.PENTHOUSE and wide:
				_dresser(Vector3(s*(w-.299),0,1.23),s)
			feature_name="Bedside note"
			feature_line="Check-out is at eleven. The minibar beans are complimentary. Opening the window costs forty dollars."
		Book.LOFT,Book.GALLERY:
			_easel(a,s)
			if style_id==Book.GALLERY:
				_sculpture(b)
				if long:_sculpture(Vector3(s*x,0,d-1.438))
			else:
				_drawing_table(b)
				if long:_bookcase(Vector3(s*x,0,d-.396))
			feature_name="Artist’s statement"
			feature_line="The piece was called Still Life. Then the fruit bowl started moving."
		Book.DESKS,Book.EDIT,Book.DRAFT:
			if style_id==Book.DRAFT:_drawing_table(a)
			else:_office(a,style_id==Book.EDIT)
			if style_id==Book.EDIT:
				_mixdesk(b)
			else:
				_office(b,plan==2)
				if long:_filing(Vector3(s*x,0,d-.618))
			feature_name="Read memo"
			feature_line="Someone keeps sharing their air with the entire office. Please use the private meeting room for that."
		Book.BOARD,Book.DINING:
			_dining(a,style_id==Book.BOARD)
			if style_id==Book.BOARD:
				_presentation(b)
			else:
				_kitchen(b,-s)
				if long:_bookcase(Vector3(-s*x,0,d-.406))
			feature_name="Read place card"
			feature_line="Emergency meeting. The minutes from last week say ‘motion passed’ but nobody remembers voting."
		Book.ARCHIVE,Book.BOOKS:
			for j in [-1.,1.]:
				for k in (3 if long else 2):
					var pos:=Vector3(j*x,0,-d+1.051+(1.92 if long else 1.634)*k)
					if style_id==Book.ARCHIVE:_filing(pos)
					else:_bookcase(pos)
			feature_name="Search the stacks"
			feature_line="Local History, Volume 6. The Great Blackout lasted three hours. The smell outlasted it by two days."
		Book.LAB,Book.CLINIC:
			_bench(a,style_id==Book.LAB)
			if style_id==Book.CLINIC:_bed(b,false,true)
			else:_lab_tank(b)
			feature_name="Read the chart"
			feature_line="Air sample 12. The readings went off the chart. The intern went out the window."
		Book.GREENHOUSE:
			for j in [-1.,1.]:
				var p:=Vector3(j*x,0,-.41)
				_planter(p)
				if long:_planter(p+Vector3.BACK*2.39)
			feature_name="Plant label"
			feature_line="The rare silent trumpet blooms once a year. Everyone knows the exact minute."
		Book.PILATES,Book.FITNESS:
			_training(a,style_id==Book.PILATES)
			_training(b,style_id==Book.PILATES)
			if long:_bookcase(Vector3(s*x,0,d-.467))
			feature_name="Class notice"
			feature_line="Please exhale on the way up. We’ve had to move the class downstairs twice."
		Book.VINYL:
			_mixdesk(a)
			_living(b,wide)
			if long:_bookcase(Vector3(s*x,0,d-.426))
			feature_name="Liner notes"
			feature_line="The bassist left before the encore. Somebody in the crowd hit every note anyway."
		Book.WORKSHOP:
			_bench(a,false)
			_tool_crib(b)
			feature_name="Inspect prototype"
			feature_line="A chair that apologizes automatically. We’ve worn out the voice box."
		Book.CLUB,Book.BREAKFAST:
			_kitchen(a,s,style_id==Book.CLUB)
			_dining(b,false)
			if long:_filing(Vector3(s*x,0,d-.52))
			feature_name="Read the menu"
			feature_line="Tonight’s special comes with a side of beans and your very own table out on the loading dock."
		Book.BILLIARDS:
			_pool(a)
			_living(b,wide)
			feature_name="House rules"
			feature_line="No moving the cue ball without a cue. Yes, that includes using the wind."
		Book.SCREEN:
			_presentation(a,true)
			_living(b,wide)
			feature_name="Coming attractions"
			feature_line="A silent movie with one very loud subplot. The man behind you has already seen it twice."
		_:
			_living(a,wide)
			if style_id==Book.QUIET:_bookcase(b)
			else:_kitchen(b,-s,true)
			feature_name="Guest book"
			feature_line="‘Breathtaking view.’ Someone underlined the first word six times."
	if long and wide and plan%2:
		# Compact hall console, clear of the landing.
		_dresser(Vector3(-s*(w-.301),0,1.78),-s)
	feature_at=Vector3(.34*s,0,-.188)
	if style_id in [Book.CLINIC,Book.LAB,Book.WORKSHOP,Book.ARCHIVE]:
		# Equipment bays have flush wayfinding strips, not carpet.
		for side in [-1.,1.]:
			var edge:float=side*minf(.872,w*.319)
			_box(Vector3(edge,.145,-.11),Vector3(.074,.003,d*1.441),accent,MAT)
			for row in 7:_box(Vector3(edge+side*.146,.145,-d*.728+row*.379),Vector3(.217,.003,.074),accent,MAT)
	elif style_id in [Book.STUDIO,Book.CLUB,Book.PENTHOUSE,Book.VINYL,Book.QUIET,Book.BILLIARDS,Book.BOOKS,Book.LOUNGE]:
		var carpet:=Vector3(0,.148,-d*.157)
		var span:=minf(1.536,w*.466)
		var width:=d*(.829 if plan==1 else 1.169)
		var textile:int=[KILIM,TWEED,HERRINGBONE,SAILCLOTH][(wall_art+plan)%4]
		_box(carpet,Vector3(span,.004,width),tone,textile)
		for side in [-1.,1.]:
			_box(carpet+Vector3(side*(span*.5-.061),.003,0),Vector3(.021,.002,width-.089),accent,WEAVE)
			_box(carpet+Vector3(0,.003,side*(width*.5-.056)),Vector3(span-.103,.002,.023),accent,WEAVE)
			for j in 37:
				_box(carpet+Vector3((j-18)*span/38.,.002,side*width*.5),Vector3(.014,.004,.076),LINEN,WEAVE)
	elif style_id in [Book.BREAKFAST,Book.DINING] and plan<2:
		var stripe:=MOSAIC if plan==0 else ENCAUSTIC
		for row in range(-2,3):
			_box(Vector3(.0,.146,row*d*.284),Vector3(1.342,.004,d*.284-.005),surface_color,stripe)

func _bed(p:Vector3,luxury:bool,medical:=false)->void:
	var width:=1.38 if luxury else 1.147 if not medical else .844
	solid(p.x,p.z,width+.077,2.207,1.166)
	var base:=Vector3(width,.241,2.104)
	if luxury:_box(p+Vector3(.0,.151,.212),Vector3(width+.71,.012,2.54),accent,KILIM if plan%2 else BOUCLE)
	_box(p+Vector3.UP*.194,Vector3(width-.147,.103,1.989),DARK,WOOD)
	_box(p+Vector3.UP*.32,base,veneer if not medical else STEEL,WOOD if not medical else BRUSH)
	pad_mesh(p+Vector3.UP*.523,base+Vector3(.05,-.037,.04),MILK,WEAVE,.061)
	var quilt_tag:int=WEAVE if medical else [SAILCLOTH,BOUCLE,TWEED,WEAVE][plan]
	furnishing("quilt",p+Vector3(.0,.667,.391),EDGE_WHITE if medical else tone.lightened(.16),MILK if medical else accent,Basis.from_scale(Vector3(width/1.38,.86,1.)),quilt_tag)
	for i in range(2 if luxury else 1):
		var x:=(i-.5)*.678 if luxury else .0
		var slope:=Basis(Vector3.RIGHT,.211)*Basis(Vector3.UP,x*.144)
		furnishing("pillow",p+Vector3(x,.671,-.721),MILK,accent,slope)
		if luxury:
			cushion(p+Vector3(x*.85,.807,-.512),Vector3(.42,.335,.202),accent,HERRINGBONE,slope*Basis(Vector3.RIGHT,-.49))
	_box(p+Vector3(0,.699,-1.047),Vector3(width+.12,1.12,.066),veneer if not medical else STEEL,WOOD if not medical else BRUSH)
	if not medical:
		for i in 8:
			pad_mesh(p+Vector3(width*((i+.5)/8.-.5),.986,-.979),Vector3(width/8.-.011,.461,.098),tone,VINYL,.044)
	else:
		for j in [-1.,1.]:
			for k in [-1.,1.]:
				var a:=p+Vector3(j*width*.492,.298,k*.63)
				_bar(a,a+Vector3.UP*.611,.014,STEEL)
			_bar(p+Vector3(j*width*.492,.907,-.63),p+Vector3(j*width*.492,.907,.63),.018,STEEL)

func _living(p:Vector3,wide:bool)->void:
	if wide:
		_sofa(p+Vector3.FORWARD*.68)
		_table(p+Vector3.BACK*.529)
	else:
		solid(p.x,p.z,1.101,1.22,1.182)
		for j in [-1.,1.]:
			for k in [-1.,1.]:
				var leg:=p+Vector3(j*.427,.144,k*.352)
				_bar(leg,leg+Vector3(-j*.054,.283,-k*.05),.037,veneer,WOOD)
			pad_mesh(p+Vector3(.458*j,.662,.0),Vector3(.163,.518,.93),tone,VINYL,.073)
		pad_mesh(p+Vector3.UP*.414,Vector3(.984,.173,.921),tone,VINYL,.061)
		pad_mesh(p+Vector3(.0,.575,.066),Vector3(.754,.19,.816),tone.lightened(.071),VINYL,.074,Basis.IDENTITY,.02)
		pad_mesh(p+Vector3(0,.881,-.366),Vector3(.963,.628,.221),tone,VINYL,.091,Basis(Vector3.RIGHT,-.168),.031)
		pad_mesh(p+Vector3(.121,.784,-.094),Vector3(.468,.259,.171),accent,[OCHRE_LEAF,SAILCLOTH,HERRINGBONE,STELLA][plan],.068,Basis(Vector3.BACK,-.12),.018)
	var lamp:=p+Vector3(.44,0,-1.187)
	cap(lamp+Vector3.UP*.147,.169,.038,CHARCOAL,BRUSH,16)
	_bar(lamp+Vector3.UP*.154,lamp+Vector3.UP*1.81,.017,GILT)
	lathe(lamp,[1.523,.268,1.883,.162,1.89,.155,1.526,.259],LINEN,WEAVE,16)
	cap(lamp+Vector3.UP*1.539,.211,.014,ALLOY,LAMP,16)

func _legs(p:Vector3,width:float,depth:float,y:float)->void:
	for j in [-1.,1.]:
		for k in [-1.,1.]:
			_box(p+Vector3(width*.433*j,(y+.145)*.5,k*depth*.394),Vector3(.052,y-.145,.052),CHARCOAL,BRUSH)

func _office(p:Vector3,dual:bool)->void:
	solid(p.x,p.z+.173,1.487,1.579,1.49)
	_legs(p,1.407,.715,.909)
	_box(p+Vector3.UP*.931,Vector3(1.471,.073,.772),veneer,WOOD)
	for i in range(2 if dual else 1):
		var q:=p+Vector3((i-.5)*.664 if dual else .0,.973,-.158)
		_box(q+Vector3.UP*.021,Vector3(.264,.035,.192),JET)
		_box(q+Vector3.UP*.195,Vector3(.06,.344,.044),STEEL,BRUSH)
		_box(q+Vector3.UP*.348,Vector3(.644,.389,.044),CHARCOAL)
		var panel:=q+Vector3(.0,.348,.0229)
		var x:=Vector3.RIGHT*.307
		var y:=Vector3.UP*.172
		_face(panel-x-y,panel+x-y,panel+x+y,panel-x+y,Color("4feaef") if i==0 else Color("ffb75c"),DISPLAY)
		radial[-4]=Vector2.ZERO
		radial[-3]=Vector2.RIGHT
		radial[-2]=Vector2.ONE
		radial[-1]=Vector2.DOWN
		_box(q+Vector3(.283,.165,.023),Vector3(.012,.005,.003),ICE,LAMP)
		var backend:=q+Vector3(.071,.311,-.024)
		curve([backend,backend+Vector3(.064,-.139,-.065),q+Vector3(.023,.006,-.236)],[.004,.005,.005],DARK,.0,WIRE,5)
	var key:=p+Vector3(0,.994,.176)
	_box(key,Vector3(.493,.034,.165),STEEL,BRUSH)
	for j in 4:
		for i in 12:_box(key+Vector3((i-5.5)*.039,.019,(j-1.5)*.038),Vector3(.035,.016,.034),JET)
	var mouse:=p+Vector3(.406,.986,.189)
	_box(mouse-Vector3.UP*.014,Vector3(.224,.006,.254),JET,VINYL)
	oval(mouse,Vector3(.036,.026,.061),MILK,.0,.0,MAT,12)
	_box(mouse+Vector3(.0,.024,-.026),Vector3(.006,.012,.02),JET)
	var stack:=p+Vector3(-.494,.981,.184)
	for i in 3:
		var item:=stack+Vector3(i*.014,i*.017,i*.005)
		_box(item,Vector3(.228,.016,.291),[tone,JET,JADE][i],VINYL)
		_box(item+Vector3(.007,.0,.003),Vector3(.219,.009,.288),LINEN,PAPER)
	var pencil:=stack+Vector3(-.02,.05,.013)
	_bar(pencil,pencil+Vector3(.092,.0,-.093),.005,AMBER,MAT)
	_chair(p+Vector3.BACK*.673,1.)

func _chair(p:Vector3,s:float)->void:
	furnishing("chair",p+Vector3.UP*.61,tone,accent,Basis(Vector3.UP,.0 if s>0. else PI))

func _dining(p:Vector3,board:bool)->void:
	solid(p.x,p.z,1.54,2.468,1.137)
	_legs(p,1.44,1.568,.873)
	_box(p+Vector3.UP*.911,Vector3(1.481,.082,1.654),veneer if board else MILK,WOOD if board else MARBLE)
	for j in [-1.,1.]:
		for k in [-1.,1.]:
			_chair(p+Vector3(j*.358,0,k*1.019),k)
			var q:=p+Vector3(j*.341,.956,k*.531)
			if board:
				_box(q,Vector3(.277,.022,.311),MILK,PAPER)
				for i in 6:_box(q+Vector3(.0,.012,(i-3)*.026),Vector3(.171,.001,.006),GRAY,MAT)
			else:
				cap(q,.177,.029,MILK,MAT,18)
				cap(q+Vector3.UP*.024,.123,.014,LINEN,MAT,18)
				_bar(q+Vector3(.221,.025,.121),q+Vector3(.221,.025,-.123),.009,STEEL)
			cap(q+Vector3(-.147,.0,-.229*k),.048,.116,accent,BRUSH,12)
	coffee_pot(p+Vector3.UP*.96)

func _dresser(p:Vector3,s:float)->void:
	if not _vacant(p,Vector2(.563,1.595)):return
	solid(p.x,p.z,.544,1.595,1.096)
	_box(p+Vector3.UP*.592,Vector3(.497,.899,1.538),veneer,WOOD)
	_box(p+Vector3.UP*1.059,Vector3(.552,.069,1.587),MILK,MARBLE)
	for i in 3:
		var at:=p+Vector3(-.263*s,.326+i*.267,.0)
		_box(at,Vector3(.039,.247,1.509),veneer.lightened(.089),WOOD)
		_box(at+Vector3(-.044*s,.04,.0),Vector3(.053,.019,.317),GILT,BRUSH)

func _bookcase(p:Vector3)->void:
	solid(p.x,p.z,1.51,.558,2.471)
	_box(p+Vector3.UP*1.313,Vector3(1.502,2.326,.423),veneer.darkened(.41),WOOD)
	for j in [-1.,1.]:
		_box(p+Vector3(.728*j,1.319,.133),Vector3(.055,2.34,.308),veneer,WOOD)
	for k in 6:
		var at:=p+Vector3(.0,.226+k*.433,.174)
		_box(at,Vector3(1.493,.045,.282),veneer,WOOD)
		if k==5:break
		var x:=-.673
		while x<.604:
			var width:=rng.randf_range(.038,.104)
			var y:=rng.randf_range(.231,.373)
			var ink:Color=[tone,accent,LINEN,NAVY,JADE,CHARCOAL,WALNUT][rng.randi_range(0,6)]
			var spine:=at+Vector3(x+width*.5,y*.5+.025,.029)
			_box(spine,Vector3(width-.004,y,.223),ink,PAPER)
			_box(spine+Vector3(0,y*.289,.116),Vector3(width*.711,.019,.007),GILT,MAT)
			x+=width

func _filing(p:Vector3)->void:
	solid(p.x,p.z,1.35,.671,1.853)
	_box(p+Vector3.UP*.985,Vector3(1.339,1.674,.572),GRAY,BRUSH)
	for j in [-1.,1.]:
		for i in 5:
			var at:=p+Vector3(j*.328,.347+i*.32,.309)
			_box(at,Vector3(.634,.302,.088),tone.lightened(.28),BRUSH)
			_box(at+Vector3(0,.051,.059),Vector3(.215,.071,.033),MILK,PAPER)
			_box(at+Vector3(0,-.059,.093),Vector3(.243,.038,.051),STEEL,BRUSH)
	for i in 4:
		_box(p+Vector3(-.31+i*.02,1.854+.081*i,0),Vector3(.49,.072,.512),LINEN,PAPER)

func _kitchen(p:Vector3,s:float,bar:=false)->void:
	solid(p.x,p.z,1.288,2.042,1.423)
	var q:=p+Vector3(s*.203,0,0)
	_box(q+Vector3.UP*.574,Vector3(.863,.84,1.977),veneer,WOOD)
	_box(q+Vector3.UP*1.021,Vector3(.984,.089,2.047),MILK,MARBLE)
	for i in 4:
		var at:=q+Vector3(-s*.431,.574,(i-1.5)*.481)
		_box(at,Vector3(.035,.718,.46),tone,WICKER if plan==3 and bar else WOOD)
		_box(at+Vector3(-s*.052,.221,0),Vector3(.069,.018,.179),GILT,BRUSH)
	if bar:
		for i in 9:
			var z:=q+Vector3(.211*s,1.067,(i-4)*.196)
			var h:=rng.randf_range(.214,.335)
			lathe(z,[0.,.06,h*.63,.06,h*.76,.021,h,.021],BOTTLES[i%5],BRUSH,10)
			cap(z+Vector3.UP*(h*.19),.062,h*.294,LINEN,MAT,10)
			cap(z+Vector3.UP*h,.026,.027,GILT,BRUSH,10)
	else:
		coffee_pot(q+Vector3(0,1.067,-.495))
		_box(q+Vector3(0,1.081,.264),Vector3(.521,.029,.734),OAK,WOOD)
		for i in 3:_bread(q+Vector3(0,1.109,.039+i*.223),i)
	for i in [-1.,1.]:
		var pos:=p+Vector3(-s*.504,0,i*.504)
		cap(pos+Vector3.UP*.143,.16,.042,CHARCOAL,BRUSH,16)
		_bar(pos+Vector3.UP*.173,pos+Vector3.UP*.74,.034,STEEL)
		cap(pos+Vector3.UP*.745,.212,.095,accent,VINYL,18)

func _easel(p:Vector3,s:float)->void:
	solid(p.x,p.z,1.508,1.286,2.071)
	for i in [-1.,1.]:
		_bar(p+Vector3(i*.463,.147,.324),p+Vector3(i*.12,2.057,-.181),.033,OAK,WOOD)
	_bar(p+Vector3(0,.147,-.517),p+Vector3(0,2.117,.0),.033,OAK,WOOD)
	_box(p+Vector3(0,1.07,.289),Vector3(1.548,.059,.367),WALNUT,WOOD)
	mural(p+Vector3(0,1.512,.205),Vector3.BACK,1.459,(wall_art+8)%12)
	for i in 6:cap(p+Vector3((i-2.5)*.126,1.106,.392),.047,.084,Kit.COLORS[i*2],MAT,12)
	cap(p+Vector3(.606*s,1.105,.39),.076,.168,ALLOY,BRUSH,12)
	for i in 5:
		_bar(p+Vector3(.606*s,1.25,.39),p+Vector3(.606*s+.046*(i-2),1.495+.03*(i%2),.396),.009,WALNUT)

func _sculpture(p:Vector3)->void:
	solid(p.x,p.z,.873,.864,2.261)
	_box(p+Vector3.UP*.631,Vector3(.847,.954,.852),MILK,MARBLE)
	cap(p+Vector3.UP*1.115,.289,.081,BRONZED,BRUSH,24)
	for i in 4:
		var g:=p+Vector3(.134*sin(2.*i),1.348+i*.223,.0)
		oval(g,Vector3(.228,.297,.166),accent if i%2 else tone,.0,.34*sin(i),BRUSH,14)

func _drawing_table(p:Vector3)->void:
	solid(p.x,p.z,1.525,1.417,1.369)
	_legs(p,1.42,1.104,1.014)
	_box(p+Vector3.UP*1.054,Vector3(1.501,.079,1.22),OAK,WOOD)
	_box(p+Vector3.UP*1.1,Vector3(1.187,.012,.841),Color("305777"),PAPER)
	for i in 21:
		var z:=(i-10)*.039
		_box(p+Vector3(0,1.11,z),Vector3(1.12,.001,.003),LINEN,PAPER)
		_box(p+Vector3(z*1.33,1.111,0),Vector3(.003,.001,.791),LINEN,PAPER)
	for k in range(7):
		var a:=p+Vector3(-.521+.117*k,1.115,-.266+.048*(k%2))
		_box(a,Vector3(.086,.005,.164+float(k%3)*.07),ICE,MAT)
	for i in 2:cap(p+Vector3(-.649+.124*i,1.144,-.526),.058,1.079,LINEN,PAPER,14,PI*.5)

func _presentation(p:Vector3,cinema:=false)->void:
	solid(p.x,p.z,1.56,.804,2.064)
	_box(p+Vector3.UP*.466,Vector3(1.469,.591,.632),veneer,WOOD)
	_box(p+Vector3.UP*.783,Vector3(1.506,.057,.682),CHARCOAL,BRUSH)
	for j in [-1.,1.]:
		_bar(p+Vector3(.574*j,.801,.0),p+Vector3(.533*j,1.27,.0),.026,STEEL)
	if cinema:
		mural(p+Vector3.UP*1.514,Vector3.BACK,1.525,5)
	else:
		_box(p+Vector3.UP*1.483,Vector3(1.514,.974,.072),JET,BRUSH)
		_box(p+Vector3(0,1.483,.048),Vector3(1.471,.932,.038),Color("1a3d50"),MAT)
		for i in 12:
			var h:=rng.randf_range(.079,.512)
			_box(p+Vector3((i-5.5)*.094,1.223+h*.5,.074),Vector3(.068,h,.013),ICE if i%4 else CORAL_TINT,LAMP)
	for j in [-1.,1.]:
		cap(p+Vector3(.34*j,.453,.303),.164,.054,GRAY,BRUSH,16,PI*.5)
		cap(p+Vector3(.34*j,.453,.34),.104,.035,CHARCOAL,MAT,14,PI*.5)

const CORAL_TINT:=Color("fa7355")
func _mixdesk(p:Vector3)->void:
	solid(p.x,p.z,1.5,1.093,1.551)
	_legs(p,1.482,1.016,.898)
	_box(p+Vector3.UP*.924,Vector3(1.491,.065,1.031),veneer,WOOD)
	_box(p+Vector3.UP*.994,Vector3(1.241,.079,.76),GRAY,BRUSH)
	for j in [-1.,1.]:
		var pos:=p+Vector3(j*.594,1.343,-.344)
		_box(pos,Vector3(.289,.605,.283),CHARCOAL,WOOD)
		for i in [-1.,1.]:
			cap(pos+Vector3(0,i*.139,.142),.097,.034,GRAY,BRUSH,18,PI*.5)
			cap(pos+Vector3(0,i*.139,.181),.058,.018,accent,MAT,12,PI*.5)
	for i in 14:
		var q:=p+Vector3((i-6.5)*.078,1.033,.0)
		_box(q+Vector3(0,.011,.158),Vector3(.015,.021,.387),DARK,MAT)
		_box(q+Vector3(0,.033,rng.randf_range(.039,.307)),Vector3(.053,.043,.073),MILK,MAT)
		for k in 3:cap(q+Vector3(0,.008,-.112-.075*k),.023,.038,CAPS[k],BRUSH,10)

func _bench(p:Vector3,lab:bool)->void:
	solid(p.x,p.z,1.492,.964,1.697)
	_box(p+Vector3.UP*.584,Vector3(1.414,.856,.846),tone if not lab else EDGE_WHITE,BRUSH)
	_box(p+Vector3.UP*1.045,Vector3(1.477,.071,.938),STEEL,BRUSH)
	for i in 4:
		var q:=p+Vector3(.0,.296+.197*i,.425)
		_box(q,Vector3(1.365,.184,.066),GRAY,BRUSH)
		_box(q+Vector3(0,.014,.059),Vector3(.634,.022,.067),STEEL,BRUSH)
	for i in 6:
		var q:=p+Vector3((i-2.5)*.218,1.082,.134*cos(i*2.))
		if lab:
			var h:=rng.randf_range(.147,.318)
			lathe(q,[0.,.079,.044,.079,h*.511,.039,h*.65,.021,h,.021],tone.lightened(.214),BRUSH,12)
			cap(q+Vector3.UP*h,.031,.025,CAPS[i%3],MAT,14)
			cap(q+Vector3.UP*.019,.084,.065,BOTTLES[i%5],MAT,12)
		else:
			cap(q,.087,.159,CHARCOAL,BRUSH,14)
			cap(q+Vector3.UP*.16,.043,.065,STEEL,BRUSH,12)
			_bar(q+Vector3.UP*.22,q+Vector3(.034,.366,.054),.013,RED)

func _lab_tank(p:Vector3)->void:
	solid(p.x,p.z,1.41,1.132,2.217)
	for j in [-1.,1.]:
		var a:=p+Vector3(j*.336,.142,.0)
		lathe(a,[0.,.223,.123,.29,1.362,.29,1.483,.222,1.527,.137,1.543,.062],STEEL,BRUSH,24)
		for y in [.157,.337,1.252,1.358]:
			cap(a+Vector3.UP*y,.308,.037,tone if y<1.33 else RED,BRUSH,20)
		_bar(a+Vector3.UP*1.482,a+Vector3.UP*1.93,.047,GILT)
		cap(a+Vector3(0,1.758,0),.123,.174,GRAY,BRUSH,16,PI*.5)
		cap(a+Vector3(0,1.758,.177),.096,.01,MILK,MAT,16,PI*.5)
		_bar(a+Vector3(0,1.758,.19),a+Vector3(.062,1.818,.19),.007,RED)
	_bar(p+Vector3(-.34,2.061,0),p+Vector3(.34,2.061,0),.043,STEEL)

func _tool_crib(p:Vector3)->void:
	_bench(p,false)
	obstacles[-1]=obstacles[-1].expand(Vector2(p.x,p.z-.56))
	heights[-1]=2.154
	var a:=p+Vector3(0,1.573,-.485)
	_box(a,Vector3(1.392,1.117,.074),OAK,WOOD)
	for i in 10:
		var q:=a+Vector3(.123*(i-4.5),.294,.068)
		_bar(q,q-Vector3.UP*(.297+.048*i),.023,STEEL)
		cap(q,.045,.04,CAPS[i%3],BRUSH,12,PI*.5)
		_box(q-Vector3.UP*(.289+.048*i),Vector3(.056,.149,.061),GRAY)

func _planter(p:Vector3)->void:
	solid(p.x,p.z,1.099,1.955,2.171)
	_box(p+Vector3.UP*.355,Vector3(1.067,.419,1.922),veneer,WOOD)
	for i in 3:
		_box(p+Vector3.UP*(.23+i*.135),Vector3(1.081,.018,1.934),CHARCOAL,BRUSH)
	_box(p+Vector3.UP*.552,Vector3(1.083,.041,1.939),veneer.lightened(.16),WOOD)
	_box(p+Vector3.UP*.564,Vector3(.975,.041,1.839),WALNUT.darkened(.64),44)
	var tropical:=p.x>0. if plan%2 else p.x<0.
	for i in 9:
		var start:=p+Vector3(sin(i*7.441)*.279,.579,(i-4)*.189)
		for j in 5:
			var t:=j/4.
			var dir:=Vector3.RIGHT.rotated(Vector3.UP,2.39*j+i)
			var y:=rng.randf_range(.189,.446)
			blade(start,dir,.246-.15*t,y+.296*t,y*.947-.102*t,.054+.034*t,LEAVES[(i+j)%3])
	for i in 5:
		var root:=p+Vector3(rng.randf_range(-.214,.214),.58,(i-2)*.331)
		var h:=rng.randf_range(.542,1.353)
		var tilt:=Vector3(rng.randf_range(-.123,.123),h,.09*cos(i*4.2))
		var top:=root+tilt
		curve([root,root+Vector3.UP*(h*.517),top],[.019,.016,.009],LEAVES[i%3],.0,MAT,7)
		for j in 7:
			var angle:=float(j)*2.4+i*1.71
			var pt:=root+tilt*(.38+.091*j)
			var spread:=Vector3(sin(angle),0,cos(angle))
			var a:=pt+spread*(.176-.016*j)+Vector3.UP*.167
			_bar(pt,a,.007,LEAVES[i%3])
			blade(a,spread,.294-j*.013,.25+.039*j,.371-.027*j,.083+.021*sin(i*1.824),LEAVES[(j+i)%3])
		if tropical:
			var tint:Color=[Color("f35414"),Color("f1942d"),Color("d4281c")][i%3]
			var stalk:=top+Vector3(.087,.288,-.047)
			_bar(top,stalk,.01,JADE)
			for k in 6:
				var v:=Vector3.RIGHT.rotated(Vector3.UP,k*PI+float(i))
				var joint:=stalk-Vector3.UP*(k*.036)
				curve([joint,joint+v*.066+Vector3.UP*.022,joint+v*(.103+.011*k)+Vector3.UP*.092],[.011,.038,.002],tint.lightened(.074*k),.0,MAT,7)
		else:
			var head:=top+Vector3.UP*.246
			_bar(top,head,.014,LEAVES[0])
			for j in 9:
				var dir:=Vector3.RIGHT.rotated(Vector3.UP,j*2.4)
				var petal:=head+dir*.055
				curve([head,petal+Vector3.UP*.011,petal+dir*.048-Vector3.UP*.012],[.008,.034,.002],MILK,.0,MAT,6)
			cap(head+Vector3.UP*.008,.039,.034,Color("eeb632"),MAT,12)
	var label:=p+Vector3(.376*signf(-p.x),.586,.712)
	_bar(label,label+Vector3.UP*.203,.008,BRONZED)
	_box(label+Vector3.UP*.219,Vector3(.156,.091,.015),LINEN,PAPER)
	for i in 3:_box(label+Vector3(.0,.23-i*.015,.008),Vector3(.111-i*.016,.006,.003),CHARCOAL,MAT)

func _training(p:Vector3,yoga:bool)->void:
	_box(p+Vector3.UP*.156,Vector3(.932,.022,2.176),tone,WEAVE)
	if yoga:
		solid(p.x,p.z-.793,.742,.51,.712)
		for i in 3:
			_box(p+Vector3(0,.249+i*.148,-.763),Vector3(.321,.14,.209),accent if i==1 else JADE,WEAVE)
		cap(p+Vector3(-.331,.163,-.793),.078,.29,STEEL,BRUSH,14)
	else:
		solid(p.x,p.z,.918,2.149,1.411)
		_box(p+Vector3.UP*.229,Vector3(.913,.118,2.149),GRAY,BRUSH)
		_box(p+Vector3.UP*.299,Vector3(.711,.045,1.94),DARK,MAT)
		for j in [-1.,1.]:
			_bar(p+Vector3(.412*j,.279,-.434),p+Vector3(.412*j,1.466,-.784),.046,STEEL)
			_bar(p+Vector3(.412*j,1.261,-.71),p+Vector3(.412*j,1.206,-.059),.038,CHARCOAL)
		_box(p+Vector3(0,1.461,-.788),Vector3(.927,.382,.183),JET,BRUSH)
		_box(p+Vector3(0,1.482,-.679),Vector3(.443,.211,.039),NAVY,MAT)
		for i in 9:_box(p+Vector3((i-4)*.04,1.476+.024*sin(i),-.652),Vector3(.021,.044,.008),ICE,LAMP)

func _pool(p:Vector3)->void:
	solid(p.x,p.z,1.406,2.634,1.129)
	_legs(p,1.29,2.421,.855)
	_box(p+Vector3.UP*.829,Vector3(1.408,.239,2.616),veneer,WOOD)
	_box(p+Vector3.UP*.961,Vector3(1.294,.061,2.465),Color("11614d"),WEAVE)
	for j in [-1.,1.]:
		_box(p+Vector3(.656*j,.992,0),Vector3(.117,.098,2.628),veneer,WOOD)
		_box(p+Vector3(0,.992,1.247*j),Vector3(1.406,.098,.137),veneer,WOOD)
		for k in [-1.,0.,1.]:
			cap(p+Vector3(.591*j,.973,1.185*k),.073,.073,DARK,MAT,14)
	for i in 10:
		var row:=floori((sqrt(8.*i+1.)-1.)*.5)
		var col:=i-row*(row+1)*.5
		oval(p+Vector3((col-row*.5)*.076,1.031,-.573+row*.071),Vector3.ONE*.039,[RED,AMBER,MILK,NAVY,CHARCOAL][i%5],.0,.0,BRUSH,12)
	oval(p+Vector3(0,1.031,.713),Vector3.ONE*.039,MILK,.0,.0,BRUSH,12)
	_bar(p+Vector3(.647,1.061,-.817),p+Vector3(.647,1.061,.753),.013,OAK,WOOD)

func _wall_unit(base:Vector3,side:float,breadth:float)->bool:
	var inward:=Vector3.LEFT*side
	var mid:=base-Vector3.UP*.238
	if style_id in [Book.PILATES,Book.FITNESS]:
		_box(mid,Vector3(.052,1.984,breadth),veneer,WOOD)
		for j in [-1.,1.]:
			_box(mid+inward*.031+Vector3.BACK*(j*breadth*.244),Vector3(.021,1.862,breadth*.483),tone.lightened(.24),WICKER if plan%2 else WOOD)
			_box(mid+inward*.086+Vector3(0,-.585,j*breadth*.44),Vector3(.164,.043,.043),STEEL,BRUSH)
		_bar(mid+inward*.167+Vector3(0,-.585,-breadth*.5),mid+inward*.167+Vector3(0,-.585,breadth*.5),.042,OAK,WOOD)
		return true
	if style_id in [Book.VINYL,Book.EDIT,Book.SCREEN]:
		for i in 4:
			var q:=mid+Vector3.BACK*((i-1.5)*breadth*.25)
			pad_mesh(q,Vector3(.117,1.697,breadth*.231),tone.darkened(.16+.15*(i%2)),TWEED,.038)
			for j in 7:
				var rib:=q+Vector3.BACK*((j-3)*breadth*.028)
				_box(rib+inward*.058,Vector3(.039,1.608,.028),veneer if style_id==Book.VINYL else CHARCOAL,WOOD)
		return true
	if style_id in [Book.LAB,Book.WORKSHOP,Book.CLINIC]:
		var split:=maxi(3,ceili(breadth/.463))
		var width:=breadth/split
		var p:=base+Vector3.UP*.192
		_box(p,Vector3(.114,.937,breadth),STEEL,BRUSH)
		for j in split:
			var door:=p+inward*.083+Vector3.BACK*((j+.5-split*.5)*width)
			_box(door,Vector3(.061,.884,width-.016),tone if style_id==Book.WORKSHOP else MILK,MAT)
			_box(door+inward*.046+Vector3.UP*.293,Vector3(.037,.043,width*.51),STEEL,BRUSH)
			_box(door+inward*.041+Vector3.DOWN*.363,Vector3(.028,.044,width*.63),accent if j%2 else tone,MAT)
		_box(p-Vector3.UP*.486,Vector3(.088,.027,breadth*.934),EDGE_WHITE,LAMP)
		return true
	if style_id in [Book.ARCHIVE,Book.GREENHOUSE]:
		_box(base,Vector3(.061,1.538,breadth),CHARCOAL,BRUSH)
		for i in 9:
			var p:=base-Vector3.UP*.648+Vector3.UP*(i*.162)
			_box(p+inward*.042,Vector3(.093,.116,breadth-.102),STEEL,BRUSH)
			_box(p+inward*.093+Vector3.DOWN*.053,Vector3(.017,.012,breadth-.102),DARK)
		return true
	return false

func _details(s:float)->void:
	# Different structural rhythms for commercial and residential floors.
	if style_id in [Book.LOFT,Book.GALLERY,Book.GREENHOUSE,Book.WORKSHOP,Book.LAB]:
		var beam:=veneer if style_id==Book.LOFT else STEEL
		var ink:=WOOD if style_id==Book.LOFT else BRUSH
		for k in range(-1,2):
			var p:=Vector3(0,2.839,d*k*.717)
			_box(p,Vector3(w*2,.194,.053),beam,ink)
			_box(p+Vector3.DOWN*.086,Vector3(w*2,.033,.175),beam,ink)
		for j in [-1.,1.]:
			var v:=Vector3(j*.336,2.806,-d+.147)
			_bar(v,v+Vector3.BACK*(2.*d-.301),.051,BRONZED if j<0. else STEEL)
			for k in 4:
				var a:=v+Vector3.BACK*(d*(.24+.485*k))
				_bar(a,a+Vector3.BACK*.074,.066,CHARCOAL)
		if style_id in [Book.GALLERY,Book.LOFT]:
			for side in [-1.,1.]:
				var rail:=Vector3(side*(w-.944),2.659,-d+.451)
				_box(rail+Vector3.BACK*(d-.451),Vector3(.045,.052,d*2-.902),CHARCOAL,BRUSH)
				for k in [-1,0,1]:
					var bulb:=Vector3(rail.x,rail.y,k*d*.474)
					var tip:=bulb+Vector3(side*.118,-.172,0)
					_bar(bulb,tip,.071,JET)
					_bar(tip,tip+Vector3(side*.023,-.031,0),.063,MILK,LAMP)
	elif style_id in [Book.VINYL,Book.CLUB,Book.BOARD,Book.BILLIARDS,Book.SCREEN]:
		var bays:=ceili(d/.393)
		for i in bays:
			var p:=Vector3(.0,2.91,d*((i+.5)*2./bays-1.))
			_box(p,Vector3(minf(2.372,w*.804),.098,.086),veneer,WOOD)
		for j in [-1.,1.]:
			_box(Vector3(j*minf(1.186,w*.402),2.89,.0),Vector3(.051,.061,2.*d),accent,LAMP)
	_occupied_bays(s)

func _occupied_bays(s:float)->void:
	# Additional fittings sit outside the centre passage and the door pocket.
	for j in [-s,s]:
		var at:=Vector3(j*maxf(1.68,w*.55),0,-d+.937)
		var rear:=Vector3(j*maxf(1.836,w*.536),0,d-1.162)
		if style_id in [Book.FITNESS,Book.PILATES]:
			if j==s and _vacant(at,Vector2(1.392,.687)):_equipment(at,style_id==Book.PILATES)
			if _vacant(rear,Vector2(1.19,.717)):_seat_recovery(rear)
		elif style_id in [Book.STUDIO,Book.PENTHOUSE,Book.QUIET,Book.LOUNGE]:
			if j==-s and _vacant(at,Vector2(1.213,.897)):_seat_recovery(at)
			if j==s and _vacant(rear,Vector2(1.692,.455)) and w>=3.282:
				_divide(rear,plan%2==1)
		elif style_id in [Book.GREENHOUSE,Book.VINYL]:
			if _vacant(at,Vector2(1.599,.726)):_bench_of_plants(at)
		elif style_id in [Book.CLINIC,Book.EDIT,Book.DESKS,Book.DRAFT,Book.LOFT]:
			if j==-s and _vacant(rear,Vector2(1.679,.459)) and w>=3.418:
				_divide(rear,style_id==Book.LOFT or plan%2==1)
			if _vacant(at,Vector2(1.131,.73)):_seat_recovery(at)
		elif style_id in [Book.BREAKFAST,Book.CLUB,Book.DINING]:
			if j==s and _vacant(at,Vector2(1.482,.663)):_buffet(at)
			elif j!=s and _vacant(at,Vector2(1.599,.726)):_bench_of_plants(at)
		elif style_id==Book.GALLERY and _vacant(at,Vector2(.776,.776)):
			_box(at+Vector3.UP*.662,Vector3(.586,1.046,.586),surface_color,MARBLE)
			solid(at.x,at.z,.598,.598,1.854)
			for i in 4:
				var pos:=at+Vector3.UP*(1.272+i*.136)
				pad_mesh(pos,Vector3(.538,.164,.318),tone if i%2 else accent,BRUSH,.066,Basis(Vector3.UP,i*.741))

func _seat_recovery(p:Vector3)->void:
	solid(p.x,p.z,1.076,.576,.635)
	for j in [-1.,1.]:
		for k in [-1.,1.]:
			var leg:=p+Vector3(.431*j,.142,.197*k)
			_bar(leg,leg+Vector3(-.076*j,.329,-.033*k),.024,BRONZED)
	pad_mesh(p+Vector3.UP*.455,Vector3(1.073,.061,.544),veneer,WOOD,.024)
	pad_mesh(p+Vector3.UP*.54,Vector3(1.049,.156,.529),tone,BOUCLE if plan%2 else HERRINGBONE,.061,Basis.IDENTITY,.019)
	for j in 2:
		pad_mesh(p+Vector3(.267,.676+.053*j,.0),Vector3(.338,.051,.366),surface_color if j else accent,TWEED,.023)

func _divide(p:Vector3,timber:bool)->void:
	solid(p.x,p.z,1.542,.343,2.261)
	for side in [-1.,1.]:
		_box(p+Vector3(.679*side,.194,.0),Vector3(.071,.082,.341),STEEL,BRUSH)
		_box(p+Vector3(.735*side,1.194,.0),Vector3(.051,2.129,.068),veneer if timber else STEEL,WOOD if timber else BRUSH)
		_box(p+Vector3(.0,1.264+side*.953,.0),Vector3(1.476,.058,.058),veneer if timber else STEEL,WOOD if timber else BRUSH)
	if timber:
		for i in 14:_box(p+Vector3((i-6.5)*.102,1.297,.0),Vector3(.052,1.916,.064),veneer,WOOD)
	else:
		for i in 17:
			var q:=p+Vector3((i-8)*.082,1.281,.033*cos(i*PI))
			pad_mesh(q,Vector3(.104,1.886,.091),tone.lightened(.29+.077*(i%2)),WEAVE,.029)

func _equipment(p:Vector3,yoga:bool)->void:
	solid(p.x,p.z,1.336,.594,1.141)
	for side in [-1.,1.]:
		var a:=p+Vector3(.569*side,.148,0)
		_box(a+Vector3.UP*.028,Vector3(.11,.054,.584),CHARCOAL,BRUSH)
		_box(a+Vector3.UP*.442,Vector3(.068,.881,.073),veneer if yoga else STEEL,BRUSH)
	for row in 2:
		var a:=p+Vector3.UP*(.476+.442*row)
		_box(a,Vector3(1.291,.054,.342),veneer if yoga else STEEL,WOOD if yoga else BRUSH)
		for j in 5:
			var b:=a+Vector3((j-2)*.234,.119,-.166)
			if yoga:
				cap(b,.099,.384,[accent,tone,JADE][(j+row)%3],WEAVE,20,PI*.5)
				cap(b+Vector3.BACK*.384,.046,.008,LINEN,MAT,18,PI*.5)
				cap(b+Vector3.BACK*.391,.024,.008,CHARCOAL,MAT,16,PI*.5)
			else:
				_bar(b,b+Vector3.BACK*.324,.027,STEEL)
				for z in [.0,.241]:
					cap(b+Vector3.BACK*z,.091,.081,JET,MAT,8,PI*.5)
					cap(b+Vector3.BACK*(z+.081),.046,.007,accent if row else GRAY,MAT,14,PI*.5)

func _bench_of_plants(p:Vector3)->void:
	solid(p.x,p.z,1.438,.48,1.184)
	_legs(p,1.312,.387,.613)
	_box(p+Vector3.UP*.616,Vector3(1.427,.054,.47),veneer,WOOD)
	for i in 4:
		var q:=p+Vector3((i-1.5)*.337,.648,.0)
		lathe(q,[.0,.074,.171,.121,.181,.122,.2,.125],BRONZED if i%2 else surface_color,MARBLE,16)
		cap(q+Vector3.UP*.197,.113,.013,DARK,45,14)
		for n in 7:
			var dir:=Vector3.RIGHT.rotated(Vector3.UP,n*2.391+i)
			blade(q+Vector3.UP*.2,dir,.146,.214+.043*cos(i),.108,.045,LEAVES[(i+n)%3])

func _buffet(p:Vector3)->void:
	solid(p.x,p.z,1.451,.573,1.52)
	_box(p+Vector3.UP*.567,Vector3(1.411,.843,.535),veneer,WOOD)
	_box(p+Vector3.UP*.994,Vector3(1.446,.052,.565),surface_color,MARBLE)
	for i in [-1.,1.]:
		_box(p+Vector3(.346*i,.576,.278),Vector3(.66,.745,.03),tone,WICKER)
		_bar(p+Vector3(.087*i,.754,.326),p+Vector3(.087*i,.613,.326),.016,BRONZED)
	for i in 2:
		var q:=p+Vector3((i-1)*.409,1.023,.0)
		cap(q,.164,.063,JET,BRUSH,22)
		lathe(q,[.053,.14,.123,.14,.181,.169,.387,.151,.443,.083,.457,.025],tone if i else STEEL,BRUSH,24)
		cap(q+Vector3.UP*.444,.053,.067,CHARCOAL,MAT,14)
		_bar(q+Vector3(0,.218,.132),q+Vector3(0,.229,.261),.019,STEEL)
	for j in 7:cap(p+Vector3(.471,1.021+j*.026,.0),.151,.023,LINEN,MARBLE,22)
