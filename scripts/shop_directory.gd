extends RefCounted

# In island_signs.res atlas order. Each address comes from a sign that
# was actually installed, including both sides of corner properties.
const ISLAND := [
	["CUT THE CHEESE","DELICATESSEN  •  AGED IN PRIVATE"],
	["CROP DUSTERS","FRESH PRODUCE  •  LOCAL AIR"],
	["GAS & GO","DRIVE-THRU BEAN BURRITOS"],
	["TOOT SWEET","CHOCOLATES  +  CONFECTIONS"],
	["LET IT RIP","TAILORING & REPAIRS"],
	["THE WIND BREAKER","COATS  •  BOOTS  •  NO RETURNS"],
	["THE BOTTOM LINE","TAXES  &  ASS-ESSMENTS"],
	["SILENT BUT DELI","HOT PASTRAMI  •  QUIET SANDWICHES"],
	["PUFF PASTRY","FRESH AIR-FILLED CROISSANTS"],
	["RIP VAN STINKLE","MATTRESSES  •  SHEETS  •  FILTERS"],
	["AIR BISCUITS","BAKED WITH A LITTLE EXTRA LIFT"],
	["PASSING GAS","24 HOUR FILLING STATION"],
	["BUM NOTES","BRASS  •  WOODWIND  •  KAZOOS"],
	["WHO DEALT IT?","PLAYING CARDS & BOARD GAMES"],
	["GAS OF CLASS","FINE DINING  •  OPEN WINDOWS"],
	["CHEEK TO CHEEK","BALLROOM DANCE ACADEMY"],
	["SMELLS & WHISTLES","FRAGRANCES  •  EMERGENCY CANDLES"],
	["POOT LOCKER","RUNNING SHOES & NOSE CLIPS"],
	["BURRITO BLAST","TWO FOR ONE  •  NO TAKEBACKS"],
	["SECOND WIND","THRIFT STORE  •  PRE-LOVED JEANS"],
	["BLOWOUT SALE","TIRES  •  MUFFLERS  •  EXHAUST"],
	["SPLIT PEAS","SOUP & LOUD LUNCHES"],
	["FART DECO","FINE FURNITURE  •  WIPEABLE SEATS"],
	["HEIRLOOM GAS","BEANS  •  LENTILS  •  FAMILY RECIPE"],
]
const CHEESE := "CUT THE CHEESE"
const DELI := "SILENT BUT DELI"
const OVEN := "THE DUTCH OVEN"
var signs: Dictionary[String,Array] = {}
# Keep baked shopfronts and walking destinations on the same landing.
var mounts:={}
var approaches:={}
func track(batch:MultiMesh,i:int,t:Transform3D)->void:
	var key:=Vector2i((Vector2(t.origin.x,t.origin.z)*100.).round())
	mounts.get_or_add(key,[]).append([batch,i,t])

func align(entry:Vector4,edge:Vector3,step:Vector3,h:float)->void:
	approaches[entry]=step
	var key:=Vector2i((Vector2(edge.x,edge.z)*100.).round())
	var delta:=step-position(entry)
	delta.y=h-edge.y
	if delta.length_squared()<.00001:return
	for mount:Array in mounts.get(key,[]):
		var t:Transform3D=mount[2]
		mount[0].set_instance_transform(mount[1],t.translated(delta))

var slogans: Dictionary[String,String] = {}

func register(title:String, subtitle:String, location:Vector2, facing:Vector2) -> void:
	var list: Array = signs.get_or_add(title,[])
	list.append(Vector4(location.x,location.y,facing.x,facing.y))
	slogans[title] = subtitle.replace("\n","  ")

func on_island(index:int, at:Vector2, facing:Vector2) -> void:
	register(ISLAND[index][0],ISLAND[index][1],at+facing*1.26,facing)

static func position(entry:Vector4) -> Vector3:
	return Vector3(entry.x,0,entry.y)

static func normal(entry:Vector4) -> Vector3:
	return Vector3(entry.z,0,entry.w)

func nearest(city:Node3D, title:String, from:Vector3) -> Vector3:
	var nearest_spot := Vector3.INF
	var best := INF
	for address:Vector4 in signs.get(title,[]):
		var step:Vector3=approaches.get(address,position(address))
		var dist := step.distance_squared_to(from)
		if dist<best and city.clear_at(step,.43):
			best = dist
			nearest_spot = step
	return nearest_spot

# The sign's outward normal selects the street on the correct side of a
# corner property. Keep the pedestrian waypoint at the doorway.
func curb(city:Node3D, title:String, door:Vector3) -> Vector3:
	if not signs.has(title):return Vector3.INF
	for entry:Vector4 in signs[title]:
		# Stores pins the walking threshold. A curb-service sign sits
		# 14 cm farther out on the same landing. Accept either pin.
		if position(entry).distance_squared_to(door)>.2*.2 and not door.is_equal_approx(approaches.get(entry,Vector3.INF)):continue
		var facing := normal(entry)
		var block := 23.
		var along := door.dot(facing)
		var distance := snappedf(along,block)-along
		if distance<2. or distance>9.:continue
		for lane:float in [1.92,.88,.0]:
			var stop := door+facing*(distance-lane)
			if city.clear_at(stop,1.27):return stop
	return Vector3.INF
