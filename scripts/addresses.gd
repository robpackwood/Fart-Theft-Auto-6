extends RefCounted

# Distinct from the mission counter list. No additional actors, rooms or
# input targets are created for distant buildings. One record per entrance.
const Relief:=preload("res://scripts/relief.gd")
const Indies:=preload("res://scripts/independents.gd")
const CLUB_LOTS:=[
	Vector2i(1,-6),Vector2i(-6,6),Vector2i(-4,-7),Vector2i(-6,4),
	Vector2i(-3,6),Vector2i(-8,-4),Vector2i(3,-8),Vector2i(2,7),
	Vector2i(-7,4),Vector2i(-6,-2),Vector2i(3,-12),Vector2i(9,-2)]
const CLUBS:=[
	["THE REAR VIEW","Camera shop","Our cameras catch every toot. We develop in a dark room for obvious reasons."],
	["FLATULENT RECORDS","Record store","Our new single just went gold. The B side went brown."],
	["WIND & DINE","Supper club","The soup comes with a roll. The roll comes with an apology."],
	["BEAN ME UP","Roastery","One espresso shot or two? Three and we have to point you out to sea."],
	["GUST HOUSE","Youth hostel","Please hang the DO NOT DISTURB sign on whichever end needs it."],
	["THE AIR PORT","Luggage shop","Please keep your emissions in the overhead compartment."],
	["FRESH PRINTS","Print shop","Your missing poster is ready. We took out the bit about following the smell."],
	["WHOOSH CYCLES","Cycle shop","That tailwind was all you. We just put air in the tires."],
	["P.U. BLOOMS","Florist","Those roses were red. Then the man at the bus stop sneezed out the wrong end."],
	["THE SNORE FLOOR","Sleep clinic","The microphone goes by your head. We’re trying to rule out a second snorer."],
	["THE READING ROOM","Bookshop","Looking for The Wind in the Willows? Try the bean aisle."],
	["BREAKING WIND","Weather bureau","The forecast was clear until you came in."]
]
const TYPES:=["Cheesemonger","Greengrocer","Drive-through","Candy store","Clothing repairs","Outfitter","Accounts","Sandwich bar","Patisserie","Mattress showroom","Bakery","Filling station","Instrument shop","Game store","Fine dining","Dance studio","Perfumery","Sneaker shop","Taqueria","Thrift store","Tire shop","Soup kitchen","Furniture showroom","Pulse merchant"]
const LINES:=[
	"Do you want the cheese cut here or will you be doing that in the car?",
	"That cabbage is local. The smell has been to three countries.",
	"Your burrito comes with a little foil blanket. Tuck it in before it blows.",
	"Please stop asking which truffles have gas. The bubbles are meant to be there.",
	"Two inches off the waist and a little escape hatch in the back. Tuesday?",
	"We tested this coat in a wind tunnel. Well, a bus full of linebackers.",
	"You can claim it as a business expense if you cleared a meeting with it.",
	"We used to call that the silent special. Then we switched to rye.",
	"Those croissants are 40 percent butter, 60 percent yesterday’s lunch.",
	"All the best mattresses have vents now. That was a very expensive recall.",
	"One biscuit or a whole can? Careful. Both go off when you open them.",
	"Regular, premium, or what the dog did under the seat?",
	"We lost the tuba player. You interested in a sitting position?",
	"House rule. Whoever smells it picks up four.",
	"The chef recommends the pairing. Black beans with a very open window.",
	"One, two, three, lift. And that’s why we don’t do lifts after lunch.",
	"Top notes of cedar. Base notes of whatever just happened in here.",
	"Try a half size bigger. You’re squeaking and it’s throwing off the staff.",
	"You ordered the blast. We thought you knew.",
	"These trousers have had one careful owner. Then one very surprised owner.",
	"The tire’s fine. That hissing started when you bent over.",
	"Today’s special is split pea. Please don’t make it plural.",
	"This chair has a ten-year warranty. Except for that.",
	"My granddad planted these beans. The family’s been blaming him ever since."
]
const CORE:={
	4:["Milkshake bar","The blender broke. Sit on this stool and hold the lid on tight."],
	6:["Hotel","We aired out your room. Now we’re airing out the hallway."],
	7:["Stock exchange","Bean futures are up. Everyone on the trading floor is holding their breath."],
	9:["Video arcade","You’re stuck on level two? Try jumping right as the bean hits."],
	10:["Parcel depot","It’s marked fragile. Stop shaking it. It’s already hissing."],
	11:["Permit office","You need form P.U. in triplicate. One copy for each cheek and one for us."],
	12:["Law office","The court finds that you smelt it. Sentencing is after lunch."],
	13:["Muffler shop","We only work on automotive exhausts. Please pull your pants up."]
}
const HOUSES:=["Garden cottage","Patio house","Hill villa","Townhouse"]
const VISITS:=["Please wipe both feet. The dog has a very complicated alibi.","That’s the good couch. If you feel anything coming, use the wicker one.","We’re expecting company. Can you save that for when they won’t leave?","The upstairs neighbors keep tapping on the floor. They think it’s Morse code."]
var doors:Array[Dictionary]=[]
var streets:Dictionary={}
var plots:Dictionary={}
var highlights:Array[Dictionary]=[]
var buildings:Dictionary[Vector2i,Dictionary]={}
var towers:Array[Dictionary]=[]
var floors:=0
var fronts:Array[Dictionary]=[]
var sectors:Dictionary={}
var moved:=0

static func grid(p:Vector3)->Vector2i:
	return Vector2i(floori(p.x/23.),floori(p.z/23.))

func _index(shop:Dictionary)->void:
	var p:Vector3=shop.step
	doors.append(shop)
	plots[grid(p)]=true
	var cell:=grid(p)
	for x in range(-1,2):
		for y in range(-1,2):
			streets.get_or_add(cell+Vector2i(x,y),[]).append(shop)

func approach(city:Node3D,p:Vector3,out:Vector3)->bool:
	for gap:float in [-.71,-.52,-.3,.0,.25,.5]:
		if not city.clear_at(p+out*gap,.435):return false
	return true

func _add(c:Node3D,edge:Vector3,out:Vector3,title:String,trade:String,line:String,id:int,zone:String)->Dictionary:
	var step:=edge+out*1.26
	step.y=0.
	var offset:=.0
	var side:=Vector3.UP.cross(out)
	if not approach(c,step,out):
		for shift:float in [.44,-.44,.85,-.85,1.26,-1.26,1.76,-1.76,2.24,-2.24,2.72,-2.72,3.24,-3.24]:
			if approach(c,step+side*shift,out):
				offset=shift
				moved+=1
				break
	step+=side*offset
	var address:=grid(step)
	var variation:=posmod(address.x*517+address.y*719+id*19,997)
	var record:={"kind":"visit","step":step,"normal":out,"title":title,"trade":trade,"line":line,"door":null,"id":id,"zone":zone,"serial":fronts.size()+1,"variant":variation,"edge":edge,"shift":offset}
	_index(record)
	fronts.append(record)
	if zone=="landmark":highlights.append(record)
	return record

const STREETS:=["Palm","Cypress","Dune","Juniper","Windward","Coral","Heron","Gull","Harbor","Sunset","Beacon","Marina","Sandpiper","Pelican","Mangrove","Tern"]
const OFFICES:=["Studio offices","Conference center","Business suites","Shared offices"]
const STAFF:=["We’ve moved the suggestion box. Whoever left us a sample can collect it outside.","All meetings are standing room only since the bean incident.","It’s casual Friday. We still expect you to wear pants.","Whoever keeps booking the conference room under the name Silent Bob, we can hear you."]

const POLICE_DESKS:={
	"Holding cells":"If you’re here to report a suspicious package, please stop sitting on it.",
	"North desk":"The silent alarm went off again. We didn’t hear it. We all knew.",
	"City precinct":"Stand behind the glass. We’ll have each suspect sit on the same squeaky chair.",
	"South desk":"You have the right to remain silent. We’d appreciate it if you tried.",
	"Port Puff":"We could smell you coming uphill. Against the wind. In a car.",
	"West Point":"That couldn’t have been the foghorn. The ferry’s been in dry dock all week.",
	"Northwest":"The sniffer dog found your jeans. His union rep is on the way.",
	"Windward":"We released him downwind. It was a condition of his parole.",
	"East Ridge":"You’re only getting one ticket. The second toot was an echo.",
	"Palm Springs":"Those palms were standing up straight when I started my shift.",
	"Belcher Bay":"A burp? Upstairs. We only handle southbound traffic.",
	"Riverside":"An eyewitness saw bubbles. A nosewitness identified you.",
	"South Breeze":"Please blow into the breathalyzer. I can’t believe I have to say which end.",
	"Cypress Hill":"Yes, it sounded like a gunshot. Then the squirrel fell out of the tree holding its nose."
}

func _independent(c:Node3D,edge:Vector3,out:Vector3,slot:int)->void:
	var row:Array=Indies.SHOPS[slot]
	_add(c,edge,out,row[0],row[1],row[3],Indies.FIRST+slot,"new")

func build(g:Node3D)->void:
	var c:Node3D=g.city
	var land:RefCounted=c.island
	var live:={}
	for shop:Dictionary in c.shops_open:
		_index(shop)
		live[shop.step]=true
	_index(land.suburbs.home)
	for shop:Dictionary in c.other_shops:
		var edge:Vector3=shop.lot.position+Vector3.BACK*4.5
		if shop.has("slot"):
			_independent(c,edge,Vector3.BACK,shop.slot)
			continue
		var index:int=shop.style
		_add(c,edge,Vector3.BACK,shop.title,CORE[index][0],CORE[index][1],36+index,"core")
	for id in c.directory.ISLAND.size():
		var title:String=c.directory.ISLAND[id][0]
		for raw:Vector4 in c.directory.signs[title]:
			var p:Vector3=c.directory.position(raw)
			if live.has(p):continue
			var out:Vector3=c.directory.normal(raw)
			var rect:Rect2=land.lots[grid(p)]
			var edge:=p-out*1.26
			edge.y=Relief.altitude(rect.get_center())
			var front:=_add(c,edge,out,title,TYPES[id],LINES[id],id,"sign")
			c.directory.align(raw,edge,front.step,Relief.ground(front.step-out*1.26))
	c.directory.mounts.clear()
	# Spread the remaining shops across the island instead of clustering
	# them in the first sector of the terrain generation loop.
	var candidates:Array[Vector2i]=[]
	for cell:Vector2i in land.lots:
		if not plots.has(cell) and not land.suburbs.houses.has(cell) and not CLUB_LOTS.has(cell):candidates.append(cell)
	candidates.sort_custom(func(a:Vector2i,b:Vector2i):return hash(a)<hash(b))
	var satellite:={}
	for slot in range(c.independent_count,Indies.SHOPS.size()):
		satellite[candidates[slot-c.independent_count]]=slot
	for cell:Vector2i in land.lots:
		if plots.has(cell):continue
		var rect:Rect2=land.lots[cell]
		var mid:=rect.get_center()
		var spot:=Vector3(mid.x,Relief.altitude(mid),mid.y)
		var key:=posmod(cell.x*83+cell.y*41+cell.x*cell.y*17,997)
		if land.suburbs.houses.has(cell):
			var out:Vector3=land.suburbs.facings[cell]
			var district:String=land.suburbs.NAMES[land.suburbs.houses[cell]]
			var style:int=land.suburbs.styles[cell]
			var number:int=land.suburbs.number(cell)
			_add(c,spot+out*4.,out,"%d %s"%[number,district],HOUSES[style],VISITS[key%4],60+style,"house")
		else:
			var out:=Vector3.RIGHT*(1 if cell.x%2==0 else -1) if key%2 else Vector3.BACK*(1 if cell.y%2==0 else -1)
			var edge:=spot+out*(rect.size.x if out.x else rect.size.y)*.5
			var choice:=CLUB_LOTS.find(cell)
			if choice>=0:
				var row:Array=CLUBS[choice]
				_add(c,edge,out,row[0],row[1],row[2],24+choice,"new")
			elif satellite.has(cell):
				_independent(c,edge,out,satellite[cell])
			else:
				var code:int=land.suburbs.number(cell)
				var street:String=STREETS[posmod(cell.x if out.z else cell.y,STREETS.size())]
				var label:="%d %s %s"%[code,street,"Ave" if out.x else "St"]
				if key%5<3:
					_add(c,edge,out,label,"Apartment",VISITS[key%4],60+key%4,"house")
				else:
					_add(c,edge,out,label,OFFICES[key%4],STAFF[key%4],80+key%4,"office")
	for post in g.depot.posts:
		var edge:Vector3=post.door+Vector3.UP*Relief.ground(post.door)
		_add(c,edge,post.out,"Air Police • "+post.title,"Police station",POLICE_DESKS[post.title],70,"landmark")
	_add(c,g.backlot.SITE+g.backlot.BASE+Vector3.BACK*4.1,Vector3.BACK,"Passing Wind Pictures","Film studio","Please wait for the director to call action. We’ve only got one ceiling left.",71,"landmark")
	_add(c,c.lighthouse_entry,Vector3.LEFT,"East Point Light","Lighthouse","The foghorn’s been out for a week. You’re just in time for the night shift.",72,"landmark")
	# The two industrial islands have no road connection. The landward
	# gates share the same entrance and return rules as the high street.
	const Gates:=preload("res://scripts/dunes.gd").FERRY_GATES
	for i in Gates.size():
		var gate:Vector3=Gates[i]
		preload("res://scripts/high_street_details.gd").new().ferry(c,gate,i==0)
		if not i:
			_add(c,gate,Vector3.BACK,"Gas City Nuclear","Ferry to turbine hall","We split the atom. You split a pair of pants. Both events registered downtown.",73,"landmark")
		else:
			_add(c,gate,Vector3.BACK,"Invoice Mill","Ferry to print floor","The ink’s still wet. So is the guy who tested the new pneumatic chair.",74,"landmark")
	for entry in doors:
		if entry.get("zone","")=="landmark":continue
		var cell:=grid(entry.step)
		if not c.plates.has(cell) and not land.plates.has(cell):continue
		var plate:Dictionary=c.plates.get(cell,land.plates.get(cell))
		var count:int=plate.floors
		if count<2:continue
		entry.plate=plate
		entry.levels=count
		entry.cell=cell
		buildings[cell]=entry
		floors+=count-1
		if plate.tower:towers.append(entry)
	for f in fronts:
		var p:Vector3=f.step
		sectors.get_or_add(Vector2i(floori(p.x/48.),floori(p.z/48.)),[]).append(f)

func find(at:Vector3,mission:Dictionary)->Dictionary:
	for shop:Dictionary in streets.get(grid(at),[]):
		if not mission.is_empty() and shop.step!=mission.step:continue
		var out:Vector3=shop.get("normal",Vector3.BACK)
		var gap:Vector3=at-shop.step
		var z:=out.dot(gap)
		if z>=-1.31 and z<1.948 and absf(out.cross(gap).y)<1.735:return shop
	return {}

func nearest(at:Vector3)->Array:
	var picks:={}
	for f in fronts:
		if f.zone in ["house","office","landmark"]:continue
		var prev:Dictionary=picks.get(f.title,{})
		if prev.is_empty() or f.step.distance_squared_to(at)<prev.step.distance_squared_to(at):picks[f.title]=f
	return picks.values()
