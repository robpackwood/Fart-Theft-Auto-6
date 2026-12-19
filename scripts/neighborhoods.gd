extends RefCounted

const Property:=preload("res://scripts/house_exterior.gd")
const ADDRESS:=Vector2i(-2,16)
const NAMES:=["Breezy Pines","Palm Court","Windbreak Park","Turtle Cove"]
const WARDS:=[Rect2i(-3,8,5,4),Rect2i(4,9,6,3),Rect2i(-5,-12,6,3),Rect2i(-16,-2,3,5)]
const BASES:=[&"Cottages",&"Courtyards",&"Villas",&"Townhouses"]
const DETAILS:=[&"Porches",&"Pergolas",&"Louvers",&"Verandas"]
const WALLS:=[
	[Color("779ead"),Color("c69d71"),Color("f1dcbc"),Color("7d9b80"),Color("a56c5d")],
	[Color("efe0be"),Color("dfb084"),Color("f5e1ce"),Color("b4b6a1"),Color("d98a68")],
	[Color("ccc4b7"),Color("88948f"),Color("858e9a"),Color("efe6d3"),Color("bc926d")],
	[Color("8db1b3"),Color("f5ca89"),Color("d88672"),Color("cec0ad"),Color("8799ae")]
]
const BORDERS:=[&"GardenLaurel",&"GardenFern",&"GardenTree"]
const TOPS:=[5.48,4.65,6.57,8.57]
var houses:Dictionary[Vector2i,int]={}
var facings:Dictionary[Vector2i,Vector3]={}
var styles:Dictionary[Vector2i,int]={}
var models:Dictionary[StringName,ArrayMesh]={}
var paint:=ShaderMaterial.new()
var home:Dictionary={}

static func zone(p:Vector2)->int:
	var block:=Vector2i((p/46.).round())
	for i in WARDS.size():
		if WARDS[i].has_point(block):return i
	return -1

func prepare()->void:
	paint.shader=preload("res://scripts/residential.gdshader")
	paint.set_shader_parameter("stucco",preload("res://assets/materials/white_stucco_02_diff.jpg"))
	paint.set_shader_parameter("masonry",preload("res://assets/materials/factory_brick_diff.jpg"))
	paint.set_shader_parameter("turf",preload("res://assets/materials/leafy_grass_diff.jpg"))
	paint.set_shader_parameter("plaster",preload("res://assets/materials/white_stucco_02_nor_gl.jpg"))
	paint.set_shader_parameter("bark",preload("res://assets/materials/bark_brown_02_diff.jpg"))
	var trunk:=Property.new()
	trunk.lathe(Vector3.ZERO,[0.,.216,.178,.185,1.419,.121,2.126,.102,3.182,.05],Color("835636"),Property.TIMBER,10)
	for i in 4:
		var p:=Vector3(.0,1.443+i*.242,0.)
		var t:=Vector3(cos(i*2.4),.0,sin(i*2.4))
		trunk._bar(p,p+Vector3.UP*.927+t*.814,.075,Color("714226"),Property.TIMBER)
	models[&"Trunks"]=trunk.bake()
	for j in 4:
		var part:=Property.new()
		part.shell(j,false)
		models[BASES[j]]=part.bake()
		part=Property.new()
		part.details(j)
		models[DETAILS[j]]=part.bake()

func develop(land:RefCounted,tile:Vector2i,center:Vector2,base:Vector3)->bool:
	var area:=zone(center)
	if area<0 or base.y>.001:return false
	# Avoid putting a flat lawn over a slope or joining the two directions
	# of a divided road. The original avenue network remains unchanged.
	for x in [-9.,9.]:
		for z in [-9.,9.]:
			if land.Relief.altitude(center+Vector2(x,z))>.008:return false
	var hero:=tile==ADDRESS
	var lot:=posmod(tile.x*173+tile.y*43+tile.x*tile.y*5,341)
	var style:=0 if hero else (area if lot%5<3 else (area+1+posmod(lot/5,3))%4)
	var tone:Color=WALLS[style][0 if hero else posmod(lot/3,5)]
	tone.a=1. if hero else float(lot)/341.
	var yaw:=.0 if posmod(tile.y,2)==0 else PI
	if not hero and ((tile.x not in [-1,0] and lot%4==2) or tile.y in [-1,0]):
		yaw=PI*.5 if posmod(tile.x,2)==0 else -PI*.5
	var span:=Vector2(10.6,8.) if absf(sin(yaw))<.5 else Vector2(8.,10.6)
	var bounds:=Rect2(center-span*.5,span)
	houses[tile]=area
	facings[tile]=(Basis(Vector3.UP,yaw)*Vector3.BACK).round()
	styles[tile]=style
	land.lots[tile]=bounds
	land.heights[tile]=TOPS[style]
	land._record(tile,bounds,TOPS[style],Color(tone,1.))
	land._city.register_camera_prop(land._city,base+Vector3.UP*(TOPS[style]*.5),Vector3(span.x,TOPS[style]+.17,span.y))
	if hero:_build_home(land._city,base)
	else:land._instance(BASES[style],base,Vector3.ONE,tone,yaw)
	land._instance(DETAILS[style],base,Vector3.ONE,tone,yaw)
	_garden(land,base,tile,style,lot,yaw)
	return true

func _garden(land:RefCounted,base:Vector3,tile:Vector2i,style:int,lot:int,yaw:float)->void:
	var axes:=Basis(Vector3.UP,yaw)
	var city:Node3D=land._city
	# Mailboxes and porch posts sit in the garden, not in the traffic lanes.
	for side:float in [-1.,1.]:
		var x:float=[1.962,1.798,2.244,4.963][style]
		city.obstacle(city,base+axes*Vector3(side*x,0,5.292),Vector2(.23,.23))
		if style!=3:
			for i in 3:
				var tree:=base+axes*Vector3((2.827+i*.948)*side,.315,4.632)
				var stretch:=.928+sin(lot+float(i))*.218
				land._instance(BORDERS[lot%2],tree,Vector3(1.054,stretch*.81,.976),Color.WHITE,lot*3.239+float(i)*2.4)
	# Plant a deciduous tree beside selected back doors.
	if tile==ADDRESS or lot%4==1:return
	var origin:=base+axes*Vector3(3.875 if lot%2==1 else -3.875,0,-5.961)
	if land.Relief.ground(origin)>.01:return
	var scale:=1.12+.188*sin(lot*.5)
	land._instance(&"Trunks",origin,Vector3.ONE*scale,Color.WHITE,float(lot))
	land._instance(&"GardenTree",origin+Vector3.UP*3.172*scale,Vector3(3.562,3.02,3.562)*scale,Color.WHITE,lot*2.484)
	city.obstacle(city,origin,Vector2(.305,.305))
	city.register_camera_prop(city,origin+Vector3.UP*1.31,Vector3(.34,2.71,.34))

func _build_home(city:Node3D,base:Vector3)->void:
	var location:=Node3D.new()
	location.name="SixBreezyPines"
	location.position=base
	city.add_child(location)
	var part:=Property.new()
	part.shell(0,true)
	var house:=part.mount(location,paint)
	house.name="Home"
	part=Property.new()
	part.entry(Vector3(.75,0.,0.),true)
	var door:=part.mount(location,paint,Vector3(-.75,0.,4.018))
	door.name="FrontDoor"
	part._sign(location,"6",Vector3(1.265,1.847,4.105),.32,.27,Color("fff4bf"))
	part._sign(location,"HOME",Vector3(-2.154,1.163,6.242),.134,.53,Color("fffad0"))
	home={"title":"6 Breezy Pines","kind":"home","step":base+Vector3.BACK*5.51,"door":door,"lot":location,"normal":Vector3.BACK}
