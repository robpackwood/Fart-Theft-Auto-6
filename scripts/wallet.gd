extends RefCounted

# A single career is shared by both stories, free roam and Island Drive.
# Score can rewind with a checkpoint. The cash ledger never rewinds.
const FILE:="user://garage.cfg"
const KITS:=[
	["FART INJECTION","Nitrous thrust +14%   •   Flow efficiency +12%",[150,425,875]],
	["TURBO BEANS","Engine power +9%   •   Top speed +5%",[225,575,1050]],
	["GRIP STRIP","Tire grip +5%   •   Braking force +8%",[175,475,950]],
	["BUNS OF STEEL","Push force +16%   •   Impact damage −10%",[200,500,975]]
]
# Reuse the shared pocket ledger so cash and unlocks roll back together.
const SPECIALS:={
	"tailor":{"title":"Turbo Treads","cost":675,"effect":"Each sprint burst costs 3 gas instead of 5."},
	"coffee":{"title":"Cold Brew Press","cost":525,"effect":"Each bean paste packet restores up to 65 gas instead of 40."},
	"pranks":{"title":"Subwoofer Shorts","cost":900,"effect":"25% more reach against street crowds and house pests."},
	"laundry":{"title":"Carbon Lining","cost":950,"effect":"30% slower pressure buildup while burgling the house."},
	"deli":{"title":"Gyro Tray","cost":750,"effect":"Lunch Rush aim moves 25% slower. Weak throws reach the door."},
	"tickets":{"title":"Slipstream Valve","cost":1350,"effect":"Adds a quarter second to every nitrous tap at no extra gas cost."},
	"tower":{"title":"Offshore Stash","cost":1450,"effect":"Keep 75% of your cash when the cops bust you."}
}
const MAX_CASH:=99999999
signal changed
signal paid(title:String,amount:int)
var balance:=0
var lifetime:=0
var levels:Array[int]=[0,0,0,0]
var completed:Dictionary={}
var error:=""
var read_only:=false
var tuned:Dictionary={}

# Stored together so a purchase, the balance and the loadout all commit at once.
const POCKET_LIMIT:=8
const JUICE:=40
const SLOTS:=["hat","shades","shirt","blaster"]
var packets:=0
var owned:Dictionary={}
var wearing:Dictionary={}

func owns(slot:String,id:int)->bool:
	return slot in SLOTS and (id==0 or owned.has(slot+"/"+str(id)))

func get_item(slot:String)->int:
	return int(wearing.get(slot,0))

func _receipt(cost:int,reason:String)->void:
	changed.emit()
	if cost>0:paid.emit(reason,-cost)

func has_kit(kind:String)->bool:
	return owned.has("kit/"+kind)

func buy_kit(kind:String)->bool:
	if read_only or not SPECIALS.has(kind) or has_kit(kind):return false
	var kit:Dictionary=SPECIALS[kind]
	if balance<kit.cost:return false
	balance-=kit.cost
	owned["kit/"+kind]=true
	if not _save():
		balance+=kit.cost
		owned.erase("kit/"+kind)
		return false
	_receipt(kit.cost,kit.title)
	return true

func packet_gain()->int:
	return 65 if has_kit("coffee") else JUICE

func equip(slot:String,id:int,cost:int,label:String)->bool:
	if read_only or not slot in SLOTS or id<0 or cost<0:return false
	var sku:=slot+"/"+str(id)
	var bought:=not owns(slot,id)
	if not bought:cost=0
	if cost>balance:return false
	var prev:=get_item(slot)
	if id==prev:return true
	balance-=cost
	if bought:owned[sku]=true
	wearing[slot]=id
	if not _save():
		balance+=cost
		if bought:owned.erase(sku)
		wearing[slot]=prev
		return false
	_receipt(cost,label)
	return true

func order(cost:int,extra:int,label:String)->bool:
	if read_only or cost<0 or cost>balance or packets+extra<0 or packets+extra>POCKET_LIMIT:return false
	balance-=cost
	packets+=extra
	if not _save():
		balance+=cost
		packets-=extra
		return false
	_receipt(cost,label)
	return true

func confiscate()->bool:
	if not balance:return true
	return order(ceili(balance*.25) if has_kit("tower") else balance,0,"Arrested")

func load_career(keep_shades:=false)->void:
	var cfg:=ConfigFile.new()
	if not FileAccess.file_exists(FILE):return
	if cfg.load(FILE)!=OK or cfg.get_value("wallet","version",null)!=1:
		error="Garage save unreadable. Purchases are paused."
		read_only=true
		return
	var cash=cfg.get_value("wallet","cash")
	var earned=cfg.get_value("wallet","earned")
	var tiers=cfg.get_value("wallet","tiers")
	var first=cfg.get_value("wallet","completed")
	if not (cash is int and earned is int and cash>=0 and cash<=MAX_CASH and earned>=cash and tiers is Array and tiers.size()==KITS.size() and first is Dictionary):
		error="Garage save incomplete. Purchases are paused."
		read_only=true
		return
	for value in tiers:
		if not value is int or value<0 or value>3:
			error="Garage save incomplete. Purchases are paused."
			read_only=true
			return
	balance=cash
	lifetime=earned
	levels.assign(tiers)
	completed=first
	# Existing version-one garage saves have no inventory section.
	var saved=cfg.get_value("pocket","packets",0)
	packets=clampi(saved,0,POCKET_LIMIT) if saved is int else 0
	var items=cfg.get_value("pocket","owned",{})
	owned.clear()
	wearing.clear()
	if items is Dictionary:
		for key in items:
			if key is String and items[key]==true:owned[key]=true
	for slot:String in SLOTS:
		# Legacy characters start bare-faced. The new leads keep their choice.
		if slot=="shades" and not keep_shades:continue
		var id=cfg.get_value("pocket",slot,0)
		if id is int and id>=0 and owns(slot,id):wearing[slot]=id
	tuned.clear()

func _save()->bool:
	if read_only:return false
	var cfg:=ConfigFile.new()
	cfg.set_value("wallet","version",1)
	cfg.set_value("wallet","cash",balance)
	cfg.set_value("wallet","earned",lifetime)
	cfg.set_value("wallet","tiers",levels)
	cfg.set_value("wallet","completed",completed)
	cfg.set_value("pocket","packets",packets)
	cfg.set_value("pocket","owned",owned)
	for slot:String in SLOTS:cfg.set_value("pocket",slot,get_item(slot))
	var temp:=FILE+".writing"
	if cfg.save(temp)!=OK or DirAccess.rename_absolute(temp,FILE)!=OK:
		error="Garage could not save. Check available space."
		return false
	error=""
	return true

func award(title:String,amount:int,once:="",with_paste:=false)->bool:
	if amount<=0 or read_only or (once!="" and completed.has(once)):return false
	if once!="":completed[once]=true
	amount=mini(MAX_CASH-balance,amount)
	balance+=amount
	lifetime+=amount
	var added:=with_paste and packets<POCKET_LIMIT
	if added:packets+=1
	if not _save():
		if added:packets-=1
		if once!="":completed.erase(once)
		balance-=amount
		lifetime-=amount
		return false
	changed.emit()
	paid.emit(title+("   +1 paste" if added else ""),amount)
	return true

func stage(tour:bool,beat:int,points:int)->void:
	var purse:=maxi(160,roundi(points*.032)*10)
	award("Battle of the Buns" if tour else "Wedding gig",purse,("buns-" if tour else "aisle-")+str(beat))

func cost(index:int)->int:
	if index<0 or index>=levels.size() or levels[index]>=3:return -1
	return KITS[index][2][levels[index]]

func install(index:int)->bool:
	var price:=cost(index)
	if read_only or price<0 or balance<price:return false
	balance-=price
	levels[index]+=1
	if not _save():
		levels[index]-=1
		balance+=price
		return false
	tuned.clear()
	changed.emit()
	return true

func handling(base:Dictionary)->Dictionary:
	if levels[1]==0 and levels[2]==0:return base
	if not tuned.has(base.name):
		var spec:=base.duplicate()
		spec.power*=1.+levels[1]*.09
		spec.top*=1.+levels[1]*.05
		spec.brakes*=1.+levels[2]*.08
		tuned[base.name]=spec
	return tuned[base.name]

func apply(g:Node3D)->void:
	g.nitrous.pressure=1.+levels[0]*.14
	g.nitrous.efficiency=1.+levels[0]*.12
	g.pushes.leverage=1.+levels[3]*.16

static func dollars(value:int)->String:
	var n:=str(maxi(0,value))
	if n.length()>6:return "$"+n.left(-6)+","+n.substr(n.length()-6,3)+","+n.right(3)
	return "$"+n if n.length()<=3 else "$"+n.left(-3)+","+n.right(3)
