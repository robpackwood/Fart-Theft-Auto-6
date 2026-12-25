extends RefCounted

# The lots, skyline grid and lift destinations describe habitable floors.
# These decorative housings occupy only the existing parapet. The same
# address always has the same outline and light colour on both renderers.
const TYPES:=[&"Summit",&"FoldedGlass",&"Belvedere",&"Stacks",&"Terrace",&"TheDraft",&"SilverCrest",
	&"CopperLantern",&"SkyTable",&"RelayHouse",&"Orangery"]
# Keep the first five neighbourhood styles on their existing addresses.
const LOCAL_COUNT:=5
const STATION:=Vector2i(-4,-15)
const CREST:=Vector2i(8,-19)
const LIGHTS:=[Color("ffba70"),Color("85dffe"),Color("fbe6be"),Color("89aefe"),
	Color("6adfd2"),Color("ffc695"),Color("ff896d"),Color("bad8ff")]
var shapes:={}
var finish:=ShaderMaterial.new()
var counts:={}

func _init()->void:
	finish.shader=preload("res://scripts/sky_crown.gdshader")
	finish.set_shader_parameter("sky_lamps",preload("res://assets/detail/sky_lamps.res"))
	preload("res://scripts/surface_library.gd").rooms(finish)
	finish.set_shader_parameter("cladding",preload("res://assets/detail/brightwork.res"))
	finish.set_shader_parameter("night_floors",preload("res://assets/interiors/night_floors.res"))
	for kind:StringName in TYPES:
		shapes[kind]=load("res://assets/detail/"+kind+".res")
		counts[kind]=0

static func family(tile:Vector2i,style:int,height:float)->int:
	var original:=legacy_roof(tile,style,height)
	if original>=0 or style!=2 or height<30. or height>54.:return original
	# Keep all existing tall lanterns. Use the same address as upper_floors.
	if height>44. and absi(hash(tile+Vector2i(1735,10)))%6==0:return -1
	if absi(hash(tile+Vector2i(171,-75)))%10>=3:return -1
	# Vary the outline between adjacent lots on either street.
	var index:=posmod(tile.y+2*tile.x+floori(tile.x*.5),4)
	return TYPES.find(&"CopperLantern")+index

static func legacy_roof(tile:Vector2i,style:int,height:float)->int:
	if style==0 or height<39.9:return -1
	var address:=absi(hash(tile+Vector2i(643,319)))
	if style==1:
		if address%5!=0:return -1
		return 4 if address%2 else 3
	if height<54. and address%5>1:return -1
	if height<64. and address%7==1:return -1
	if height>86.:
		if tile==STATION:return TYPES.find(&"TheDraft")
		if tile==CREST:return TYPES.find(&"SilverCrest")
		return 1 if tile.x<0 else 0
	return (address/17)%LOCAL_COUNT

static func light_color(tile:Vector2i,variation:float)->Color:
	if tile==STATION:return Color(Color("ffa04d"),variation)
	if tile==CREST:return Color(Color("75e4fa"),variation)
	var address:=absi(hash(tile+Vector2i(-37,991)))
	return Color(LIGHTS[(address/5)%LIGHTS.size()],variation)

func mount(grid:RefCounted,tile:Vector2i,style:int,roof:Vector3,plate:Vector3,height:float,tint:Color)->bool:
	var id:=family(tile,style,height)
	if id<0:return false
	var kind:StringName=TYPES[id]
	var address:=absi(hash(tile+Vector2i(-37,991)))
	var side:=address%4
	var span:=Vector2(plate.x,plate.z) if side%2==0 else Vector2(plate.z,plate.x)
	var height_factor:=clampf(height/69.,.71,1.3)*(.92+.233*tint.g)
	if id>=TYPES.find(&"CopperLantern"):
		# Preserve the ceiling height, even on a low-slung podium.
		height_factor=clampf(.104*sqrt(span.x*span.y),.953,1.231)
	if kind==&"TheDraft":height_factor=1.861
	if kind==&"SilverCrest":height_factor=2.084
	var scale:=Vector3(span.x/8.,height_factor,span.y/8.)
	var ink:=light_color(tile,tint.b)
	grid._instance(kind,roof+Vector3.UP*.18,scale,ink,side*PI*.5)
	counts[kind]+=1
	return true
