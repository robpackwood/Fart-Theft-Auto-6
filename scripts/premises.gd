extends "res://scripts/showcase.gd"

# Address, activity and decor are separate. Each resident keeps the same
# furnishings after a trip around the island even if the mesh was evicted.
var lamp_hue:=Color.WHITE
var watts:=1.22
var variant:=0
var owner:=0
var mood:=0
var finish_id:=0
var decor:=0
var light_type:=0
var living:=false

func fit_out(f:Dictionary)->void:
	index=f.id
	owner=f.serial
	variant=f.variant
	rng.seed=hash(str(f.step)+str(owner*179))
	plan=rng.randi_range(0,3)
	mood=rng.randi_range(0,9)
	decor=rng.randi_range(0,11)
	light_type=rng.randi_range(0,4)
	var style:=theme(index)
	living=style=="house"
	var work:=style in ["plant","mill","garage","police"]
	var colours:Array=COLOURS[mood]
	var brand:Color=Kit.COLORS[(index+variant)%12]
	tone=colours[0].lerp(brand,rng.randf_range(.083,.479))
	accent=colours[1].lerp(Kit.EDGE[(index+variant)%12],.291)
	veneer=colours[3].lerp(WALNUT,rng.randf_range(.04,.5))
	surface_color=colours[2]
	lamp_hue=Color("ffdbac").lerp(Color("e5efff"),rng.randf_range(.01,.42) if living else rng.randf())
	watts=rng.randf_range(.913,1.363) if not work else 1.385
	w=4.394
	d=3.946
	wall_art=rng.randi_range(0,11)
	var side:=1. if plan%2 else -1.
	desk_x=side*rng.randf_range(.516,.919) if plan>=2 else rng.randf_range(-.243,.243)
	desk_z=rng.randf_range(-1.943,-1.437)
	if work:desk_x*=.641
	if living:
		finish_id=[WOOD,WOOD,MARBLE,WOOD,SPECKLE,CEMENT][decor%6]
	elif style in ["office","library","vinyl","fashion","hotel"]:
		finish_id=[WOOD,MARBLE,WEAVE,WOOD,SPECKLE,BASALT][decor%6]
	elif work:finish_id=SPECKLE
	else:finish_id=[CEMENT,SPECKLE,WOOD,CEMENT,MARBLE,BASALT][decor%6]
	if style in ["diner","bakery","market","perfume"] and decor%3==1:
		finish_id=[ENCAUSTIC,MOSAIC,DELFT][owner%3]
	elif finish_id==WEAVE and decor>5:finish_id=TWEED
	_envelope(style)
	if living:
		_flat(side)
		return
	_counter(style)
	if index>=80 and index<84:
		_offices(side)
		return
	_shop(style,side)

func _envelope(style:String)->void:
	_box(Vector3(0,.063,0),Vector3(9.17,.144,8.157),PLASTER)
	_box(Vector3(0,3.132,.0),Vector3(9.21,.197,8.244),surface_color if light_type!=3 else GRAY,ACOUSTIC)
	var timber:=finish_id==WOOD
	var nx:=rng.randi_range(36,47) if timber else [9,12,14,16][plan] as int
	var nz:=rng.randi_range(3,5) if timber else 11
	var offset:=rng.randf()
	for j in nx:
		var dx:=8.98/nx
		var x:=-4.49+(j+.5)*dx
		var stagger:=fposmod(float(j)*.382+offset,1.) if timber else .0
		for k in range(-1 if timber else 0,nz):
			var a:=clampf(-4.+(k+stagger)*8./nz,-4.,4.)
			var b:=clampf(-4.+(k+1.+stagger)*8./nz,-4.,4.)
			if b-a<.006:continue
			var tile:=veneer.lightened(.15) if timber else tone.lightened(.28) if finish_id==WEAVE else surface_color
			tile=tile.darkened(rng.randf_range(.0,.144 if timber else .06))
			_box(Vector3(x,.138,(a+b)*.5),Vector3(dx-.003,.012,b-a-.003),tile,finish_id)
	var rail_h:=rng.randf_range(.737,1.193)
	var wall:int=[WOOD,CANE,GLAZE,PLASTERED,MARBLE,WOOD][decor%6]
	if living and wall==GLAZE:wall=WOOD
	var paper:=PLASTERED
	match style:
		"house","hotel":paper=[PLASTERED,LEAF_PRINT,SCALLOP,DECO_FAN,PLASTERED,CITRUS][(owner+decor)%6]
		"library","vinyl","film":paper=[DECO_FAN,PLASTERED,STELLA][owner%3]
		"fashion","perfume":paper=LEAF_PRINT if plan%2 else DECO_FAN
		"diner","bakery":wall=[JADE_TILE,DELFT,GLAZE,ENCAUSTIC][owner%4]
		"plant","garage","mill","police":wall=BRUSH if owner%2 else CEMENT
	for side:float in [-1.,1.]:
		_box(Vector3(side*4.49,1.532,0),Vector3(.163,3.081,8.121),surface_color,paper if side<0. or living else PLASTERED)
		_box(Vector3(side*4.378,.12+rail_h*.5,0),Vector3(.082,rail_h,7.983),tone,wall)
		for h:float in [.213,rail_h+.12,2.913]:
			_box(Vector3(side*4.314,h,0),Vector3(.138,.068,8.046),veneer if living else accent if h>.81 else NAVY,WOOD if living else BRUSH)
		_box(Vector3(side*2.652,1.558,4.045),Vector3(3.625,3.128,.136),veneer if living else tone,WOOD if decor%2 else PLASTERED)
		_box(Vector3(side*.839,1.236,3.936),Vector3(.098,2.419,.141),veneer,WOOD)
		for j in 3:
			var z:=-2.65+j*2.59
			if light_type!=2 or j!=1:_luminaire(Vector3(side*2.139,2.961,z),j)
			var pos:=Vector3(side*4.357,1.987,(j-1)*2.515)
			if posmod(j+decor+(2 if side>0 else 0),3)==1 or living and j==2:
				mural(pos,Vector3.LEFT*side,rng.randf_range(1.538,2.256),posmod(wall_art+j+int(side)*3,12))
			else:_window_unit(pos,side)
	# The closing leaf reaches y=2.123. Fill the transom up to the exit sign.
	_box(Vector3(0,2.26,4.024),Vector3(1.701,.28,.188),veneer,WOOD)
	_box(Vector3(0,2.146,3.92),Vector3(1.612,.06,.061),accent,BRUSH)
	_box(Vector3(0,2.759,4.024),Vector3(1.701,.75,.188),tone)
	_box(Vector3(0,2.471,3.91),Vector3(.844,.265,.053),JADE,LAMP)
	_box(Vector3(0,1.526,-4.01),Vector3(9.122,3.064,.144),tone,PLASTERED)
	if decor%4==0 or style in ["diner","bakery"]:
		_box(Vector3(.0,1.279,-3.904),Vector3(8.81,2.345,.078),tone,([JADE_TILE,DELFT,MOSAIC,GLAZE][owner%4] if style in ["diner","bakery"] else GLAZE) if not living else WICKER)
	elif decor%4==1:
		for i in 8:_box(Vector3((i-3.5)*1.091,1.58,-3.912),Vector3(1.084,2.868,.056),surface_color,MARBLE)
	else:
		var count:=rng.randi_range(32,66)
		for i in count:
			_box(Vector3(((i+.5)/count-.5)*8.84,1.584,-3.913),Vector3(3.9/count,2.926,.098),veneer,WOOD)
	if not living:
		_box(Vector3(0,2.422,-3.818),Vector3(5.806,.908,.15),NAVY.lerp(tone,.19),BASALT if decor%4==1 else MAT)
		for sign_y in [-1.,1.]:
			_box(Vector3(0,2.432+.418*sign_y,-3.718),Vector3(5.743,.018,.025),accent,BRUSH if decor%2 else LAMP)
		for side:float in [-1.,1.]:_pot(Vector3(side*3.723,.0,-3.244))
		if light_type%2==0:
			for i in 3:
				var a:=Vector3(-1.03+i*1.03,3.01,desk_z)
				_bar(a,a-Vector3.UP*.489,.017,NAVY)
				lathe(a-Vector3.UP*.537,[.0,.246,.025,.237,.235,.066,.274,.041],accent,BRUSH,24)
				cap(a-Vector3.UP*.558,.191,.026,MILK,LAMP,24)
	var mat:=Vector3(0,.15,3.134)
	pad_mesh(mat,Vector3(1.574,.011,1.107),tone.darkened(.27),WEAVE,.005)
	for j in [-1.,1.]:_box(mat+Vector3(.0,.007,j*.468),Vector3(1.415,.002,.021),accent,WEAVE)
	if decor%3==0 or living:
		_box(Vector3(-2.412,1.753,3.908),Vector3(1.407,.933,.088),WALNUT,WOOD)
		mural(Vector3(-2.412,1.753,3.836),Vector3.FORWARD,1.324,decor)

func _luminaire(at:Vector3,row:int)->void:
	match light_type:
		0:
			_box(at,Vector3(1.876,.125,.604),NAVY,MAT)
			_box(at-Vector3.UP*.069,Vector3(1.691,.04,.461),MILK,LAMP)
			for x in [-.64,.64]:_box(at+Vector3(x,-.102,0),Vector3(.031,.04,.637),STEEL,BRUSH)
		1,2:
			var drop:=.324 if row!=1 else .505
			_bar(at,at-Vector3.UP*drop,.013,GILT)
			cap(at-Vector3.UP*.026,.086,.076,CHARCOAL,BRUSH,16)
			if light_type==1:
				lathe(at-Vector3.UP*drop,[.0,.312,.019,.311,.228,.162,.269,.054],accent,CANE,24)
				cap(at-Vector3.UP*(drop-.008),.294,.009,MILK,LAMP,24)
			else:
				oval(at-Vector3.UP*drop,Vector3(.175,.17,.175),MILK,.0,.0,LAMP,16)
				lathe(at-Vector3.UP*(drop-.061),[.0,.211,.086,.197,.161,.106,.183,.023],accent,BRUSH,24)
		3:
			for i in [-1.,1.]:
				_box(at+Vector3(i*.535,.0,.0),Vector3(.081,.146,2.589),STEEL,BRUSH)
				_box(at+Vector3(i*.535,-.074,.0),Vector3(.051,.021,2.456),MILK,LAMP)
		_:
			cap(at-Vector3.UP*.079,.286,.159,GILT,BRUSH,28)
			cap(at-Vector3.UP*.084,.257,.01,ALLOY,LAMP,28)
			for i in [-1.,1.]:
				cap(at+Vector3(i*.799,.0,0),.091,.112,STEEL,BRUSH,16)
				cap(at+Vector3(i*.799,-.004,0),.072,.014,MILK,LAMP,16)

func _window_unit(pos:Vector3,side:float)->void:
	var inward:=Vector3.LEFT*side
	var frame:=veneer if living else GRAY
	_box(pos,Vector3(.122,1.415,1.991),frame,WOOD)
	_box(pos+inward*.075,Vector3(.046,1.302,1.844),Color("a5c7d6"),25)
	_box(pos+inward*.116-Vector3.UP*.712,Vector3(.187,.052,2.013),surface_color,MARBLE)
	for off in [-.338,.338]:
		_box(pos+inward*.116+Vector3.BACK*off,Vector3(.054,1.293,.032),frame,BRUSH)
	var slats:=rng.randi_range(4,14)
	for j in slats:
		_box(pos+inward*.149+Vector3.UP*(.627-j*.073),Vector3(.082,.023,1.908),surface_color,WOOD)
	if living and decor%2:
		for off in [-.418,.418]:_box(pos+inward*.18+Vector3.BACK*off,Vector3(.007,1.38,.004),ALLOY)
		for k in [-1.,1.]:
			for j in 6:
				_box(pos+inward*(.199+.032*(j%2))+Vector3.BACK*k*(.972-.063*j),Vector3(.081,1.448,.076),tone.lightened(.21),WEAVE)

func _flat(s:float)->void:
	# A sitting area and bedroom flank the permanent path to the host.
	# Rotating the bedroom and changing the partition creates a different
	# circulation pattern without putting a solid object in the doorway.
	var arrangement:=rng.randi_range(0,5)
	var bedroom:=Vector3(-s*rng.randf_range(2.174,2.748),0,-2.443)
	var wall_z:=rng.randf_range(-.934,-.487)
	_bed(bedroom,arrangement%2==1)
	var bed_side:=bedroom-Vector3.RIGHT*s*1.148
	if absf(bed_side.x)<3.948:
		solid(bed_side.x,bed_side.z-.655,.49,.528,1.162)
		bed_side.z-=.655
		pad_mesh(bed_side+Vector3.UP*.431,Vector3(.462,.577,.508),veneer,WOOD,.023)
		_box(bed_side+Vector3(0,.563,.264),Vector3(.392,.184,.021),tone,WOOD)
		_box(bed_side+Vector3(0,.583,.289),Vector3(.139,.016,.026),GILT,BRUSH)
		_reading_light(bed_side+Vector3.UP*.722)
	mural(Vector3(bedroom.x,1.974,-3.79),Vector3.BACK,1.742,wall_art)
	if arrangement in [0,1,3]:
		var wall_width:=rng.randf_range(1.718,2.64)
		var center:=Vector3(-s*(4.36-wall_width*.5),0,wall_z)
		solid(center.x,wall_z,wall_width,.158,2.963)
		if arrangement==0:
			for i in 17:
				var x:=wall_width*((i+.5)/17.-.5)
				_box(center+Vector3(x,1.53,0),Vector3(wall_width/25.,2.923,.146),veneer,WOOD)
		else:
			_box(center+Vector3.UP*1.53,Vector3(wall_width,2.923,.144),surface_color,PLASTERED)
			mural(center+Vector3(0,1.797,.104),Vector3.BACK,wall_width*.78,posmod(wall_art+7,12))
	else:
		_bookcase(Vector3(-s*3.215,0,wall_z+.168))
	var sitting:=Vector3(s*rng.randf_range(2.064,2.909),0,rng.randf_range(.598,1.291))
	if arrangement in [1,2,4]:
		_living(sitting,true)
		# Narrow hand-woven rug.
		_box(sitting+Vector3(0,.15,.31),Vector3(2.474,.008,1.752),accent.lightened(.233),[SAILCLOTH,BOUCLE,KILIM,WEAVE][owner%4])
	else:
		_living(sitting,false)
		_dresser(Vector3(s*3.772,0,.636),s)
		_planting(Vector3(s*3.657,0,2.528))
	var studio:=Vector3(-s*2.749,.0,1.186)
	match arrangement:
		0:_drawing_table(studio)
		1:_mixdesk(studio)
		2:_office(studio,false)
		3:_easel(studio,s)
		4:_dining(studio,false)
		5:_training(studio,true)
	if arrangement==0 or arrangement==4:
		_kitchen(Vector3(s*2.616,.0,-2.328),s)
	else:
		_galley(s)
	if arrangement in [1,3,5]:_planting(Vector3(-s*3.797,.0,2.779))

func _reading_light(p:Vector3)->void:
	cap(p,.109,.032,BRONZED,BRUSH,20)
	lathe(p,[.026,.058,.064,.071,.118,.064,.172,.021,.286,.019],tone,BRUSH,18)
	lathe(p,[.211,.17,.423,.122,.427,.117,.213,.162],MILK,CANE,22)
	cap(p+Vector3.UP*.229,.132,.019,LINEN,LAMP,20)

func _planting(p:Vector3)->void:
	if _vacant(p,Vector2(.829,.829)):_pot(p)

func _galley(s:float)->void:
	var a:=Vector3(s*2.391,0,-3.298)
	solid(a.x,a.z,3.183,.923,2.551)
	_box(a+Vector3.UP*.556,Vector3(3.113,.832,.865),veneer,WOOD)
	_box(a+Vector3.UP*1.021,Vector3(3.181,.099,.935),MILK,BASALT if decor%2 else MARBLE)
	_box(a+Vector3(0,1.457,-.449),Vector3(3.093,.817,.058),MILK,GLAZE)
	for i in 5:
		var at:=a+Vector3((i-2)*.619,.0,0)
		_box(at+Vector3(0,.556,.437),Vector3(.601,.74,.066),veneer,WOOD)
		_box(at+Vector3(0,.776,.489),Vector3(.261,.027,.036),GILT,BRUSH)
		if i!=2 or decor%2:
			_box(at+Vector3(0,2.187,-.211),Vector3(.613,.718,.412),surface_color,WOOD)
			_box(at+Vector3(.221,2.064,.019),Vector3(.024,.192,.045),GILT,BRUSH)
			_box(at+Vector3(0,1.824,-.178),Vector3(.549,.016,.135),MILK,LAMP)
	var basin:=a+Vector3(0,1.083,0)
	pad_mesh(basin,Vector3(.684,.026,.421),STEEL,BRUSH,.011)
	pad_mesh(basin+Vector3.UP*.014,Vector3(.589,.016,.348),GRAY,BRUSH,.007)
	curve([basin+Vector3.FORWARD*.301,basin+Vector3(0,.316,-.301),basin+Vector3(0,.356,-.164),basin+Vector3(0,.268,-.119)],[.023,.02,.016,.021],STEEL,.0,BRUSH,10)
	coffee_pot(basin+Vector3.RIGHT*.949)
	_box(basin-Vector3.RIGHT*.888,Vector3(.58,.033,.44),OAK,WOOD)
	for j in 2:_bread(basin+Vector3(-1.028+j*.27,.026,.0),j)

func _offices(s:float)->void:
	# Keep the reception counter on the approach axis. Fit the work
	# bays to either side, with a corridor to the rear.
	var a:=Vector3(s*2.682,.0,.899)
	var b:=Vector3(-s*2.793,.0,.844)
	match index:
		80:
			if decor%2:_drawing_table(a)
			else:_mixdesk(a)
			_easel(b,-s)
		81:
			_dining(a,true)
			_presentation(b)
		82:
			_sofa(a-Vector3.BACK*.321)
			_table(a+Vector3.BACK*.881)
			if decor%2:_office(b,true)
			else:_living(b,false)
		_:
			_office(a,decor%3==0)
			_office(b,decor%2==0)
	for j in [-1.,1.]:
		var at:=Vector3(j*3.764,.0,-1.576)
		if decor%2 or j==s:_cabinet(at.x,at.z,"post")
		else:_planting(at)
		_planting(Vector3(3.861*j,0,2.833))
	if decor%2:
		# Acoustic screen with a slatted upper section.
		var at:=Vector3(-s*1.559,.0,.744)
		solid(at.x,at.z,.163,2.669,1.621)
		_box(at+Vector3.UP*.613,Vector3(.135,.944,2.655),tone,WEAVE)
		for i in 21:
			_box(at+Vector3(0,1.337,(i-10)*.128),Vector3(.107,.581,.056),veneer,WOOD)
		_box(at+Vector3.UP*1.62,Vector3(.157,.059,2.714),veneer,WOOD)
	_display(Vector3(desk_x-.88,1.067,desk_z),index)

func _shop(style:String,s:float)->void:
	# Signature exhibits are built at physical scale and share the
	# premises mesh with the rest of the fittings.
	var a:=Vector3(s*2.613,.0,1.141)
	var b:=Vector3(-s*2.713,.0,.864)
	var worktop:=Vector3(desk_x-.913,1.068,desk_z+.057)
	match style:
		"bakery","diner":
			if index in [2,27,40,106,116,134]:
				_booth(a.x,1.119)
				_cabinet(-s*3.827,-1.242,style)
				_table(b+Vector3.BACK*.34)
				_chair(b+Vector3.BACK*1.159,1.)
				_chair(b-Vector3.BACK*.472,-1.)
			elif index in [14,26,121,160]:
				_dining(a,false)
				_dining(b,false)
			else:
				_booth(a.x,.957)
				_cabinet(-s*3.884,-1.344,style)
				_cabinet(-s*3.884,1.074,style)
			_display(worktop,index)
			coffee_pot(worktop+Vector3(.768,0,-.141))
			_planting(Vector3(s*3.715,0,2.803))
		"market","perfume","post","library","vinyl":
			for j in [-1.,1.]:
				_cabinet(3.843*j,-1.453,style)
				if j!=s or decor%3==1:_cabinet(3.843*j,.901,style)
			if index==25:
				_island(a,style)
				_mixdesk(b)
				for i in 5:_record(Vector3((i-2)*.929,1.576,-3.711),i)
			elif index in [34,126,141]:
				_bookcase(a)
				_library_table(b)
			elif index==32:
				_island(a,style)
				_planter(b)
			elif index in [104,123,131]:
				if index==123:_bed(a,false,true)
				else:_living(a,false)
				_island(b,style)
			elif index in [12,163]:
				_mixdesk(a)
				_sofa(b)
			elif index in [117,124]:
				_easel(a,s)
				_sculpture(b)
			elif index==15:
				_training(a,true)
				_training(b,true)
			elif index in [13,45]:
				_arcade(a)
				_arcade(b)
			else:
				_pedestal(a,index)
				if index in [0,1,16,23,107,130,140,155]:_island(b,style)
				else:_pedestal(b,index)
			_display(worktop,index)
		"fashion":
			for j:float in [-1.,1.]:
				for i in 2:_rail(Vector3(j*3.697,0,-1.38+i*2.411))
				_dummy(Vector3(j*2.342,0,1.529),j)
			_display(worktop,index)
		"garage","mill","plant":
			for j:float in [-1.,1.]:
				if style=="garage":
					if index in [11,20,49,138]:_rubber(Vector3(j*3.544,0,-1.535),3)
					else:_tool_crib(Vector3(j*3.446,0,-1.327))
					if index==20:_rubber(Vector3(j*2.679,0,.869),2)
					elif j==s and index in [105,109,133,161]:_lab_tank(a)
					else:_pedestal(a if j==s else b,index)
				else:
					for i in 2:
						var p:=Vector3(j*3.469,0,-1.516+i*2.728)
						if style=="mill":_press(p)
						else:_vessel(p)
			_display(worktop,index)
		"police","office","film","hotel","beacon":
			if index in [9,33,128,146]:_bed(a,false,index!=9)
			elif index in [149,154]:_training(a,index!=149)
			elif index in [35,43,148,159]:_office(a,true)
			else:_sofa(a)
			_cabinet(-s*3.886,-1.411,"post")
			if style=="police":_cells(-s)
			elif style in ["beacon","film"]:_projector(b,style=="film")
			elif index==148:_drawing_table(b)
			elif index==22:_living(b,true)
			elif index in [149,154]:_training(b,index!=149)
			elif index in [43,35,159]:_presentation(b)
			else:
				_living(b,false)
				if style=="hotel":_bells()
			_display(worktop,index)
			_planting(Vector3(s*3.822,.0,2.673))

func _cells(s:float)->void:
	solid(s*3.58,1.64,1.58,2.76,2.92)
	for j in 12:
		_bar(Vector3(s*2.784,.11,.33+.239*j),Vector3(s*2.784,2.94,.33+.239*j),.036,GRAY)
	for i in [-1.,1.]:
		_box(Vector3(s*3.575,1.576,1.64+i*1.33),Vector3(1.589,2.847,.103),GRAY)
	for h in [.24,1.29,2.87]:
		_box(Vector3(s*2.784,h,1.617),Vector3(.119,.119,2.69),STEEL,BRUSH)
	_box(Vector3(s*4.051,.481,1.619),Vector3(.539,.121,2.369),STEEL,BRUSH)

func _projector(p:Vector3,film:bool)->void:
	solid(p.x,p.z,1.23,1.23,2.196)
	for i in 3:
		var a:=TAU*i/3.
		_bar(p+Vector3(.581*cos(a),.142,.581*sin(a)),p+Vector3.UP*1.342,.051,GILT)
	cap(p+Vector3.UP*1.327,.361,.48,NAVY,BRUSH,28,PI*.5)
	cap(p+Vector3(0,1.327,.493),.308,.038,accent,LAMP,28,PI*.5)
	if film:
		for s in [-1.,1.]:_record(p+Vector3(.274*s,1.808,.01),3)
	else:
		for n in 6:cap(p+Vector3(0,1.327,.532+n*.021),.299-.04*n,.019,ALLOY if n%2 else GILT,LAMP,24,PI*.5)

func _library_table(p:Vector3)->void:
	_dining(p,true)
	_reading_light(p+Vector3(.507,.958,.0))

func _pedestal(p:Vector3,id:int)->void:
	solid(p.x,p.z,1.07,1.571,1.791)
	pad_mesh(p+Vector3.UP*.458,Vector3(.913,.633,1.418),veneer,WOOD,.037)
	pad_mesh(p+Vector3.UP*.79,Vector3(1.064,.077,1.569),surface_color,MARBLE if plan%2 else BASALT,.026)
	for i in range(2):
		_display(p+Vector3(0,.831,-.353+i*.691),id)
