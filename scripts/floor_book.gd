extends RefCounted

# Level zero is always the existing public entrance. The same calculation
# drives the lobby directory, the cabin display, the room and its windows.
enum { STUDIO, PENTHOUSE, BREAKFAST, LOFT, DINING, BOARD, DESKS, EDIT, DRAFT, ARCHIVE, CLINIC, LAB, GREENHOUSE, PILATES, QUIET, VINYL, WORKSHOP, GALLERY, BOOKS, CLUB, BILLIARDS, SCREEN, FITNESS, LOUNGE }
const NAMES:=[
	"Studio apartment","Penthouse","Breakfast room","Artist’s loft","Private dining",
	"Boardroom","Open office","Editing suite","Drawing office","Records archive",
	"Consulting room","Testing lab","Winter garden","Yoga studio","Reading lounge",
	"Listening room","Prototype shop","Private collection","Research library",
	"Residents’ bar","Billiards room","Screening room","Fitness club","Sky lounge"
]
const RESIDENTS:=[STUDIO,LOFT,BREAKFAST,QUIET,GREENHOUSE,DINING,PILATES,BOOKS,FITNESS,VINYL,GALLERY,CLUB,BILLIARDS,SCREEN]
const OFFICES:=[DESKS,BOARD,ARCHIVE,DRAFT,LAB,QUIET,CLINIC,EDIT,GALLERY,WORKSHOP,DINING,BOOKS,SCREEN,GREENHOUSE,BREAKFAST,FITNESS]
const CREATIVE:=[DRAFT,LOFT,WORKSHOP,SCREEN,EDIT,VINYL,GALLERY,ARCHIVE,DESKS,LAB,BOARD,BOOKS,CLUB,QUIET,BILLIARDS]
const VENUES:=[BREAKFAST,CLUB,GALLERY,LOFT,QUIET,FITNESS,DINING,SCREEN,BOOKS,PILATES,VINYL,STUDIO,BILLIARDS,GREENHOUSE]
const PREFIX:=["Atlantic","Alder","Gulf","Wren","Cape","Vista","Cobalt","Horizon","Bay","Laurel","Cypress","Vesper","Bayou","Coral","Port","Cedar","Pearl","Granite","Copper","Mercury","Golden","Reef","Grove","Magnolia"]
const SUFFIX:=["Plaza","Court","Exchange","Point","Heights","Gardens","Terrace","Tower","House","Park","Center","Square","Landing","Quay","Place","Crossing"]

static func key(f:Dictionary,level:int)->int:
	# Unique for every occupied level. Also the seed for the local decorators.
	return ((f.cell.x+64)*128+f.cell.y+64)*64+level

static func title(f:Dictionary)->String:
	var seed_id:=hash(key(f,0))
	var street:String=f.title
	if f.get("zone","") in ["office","house"]:
		return PREFIX[seed_id%PREFIX.size()]+" "+SUFFIX[(seed_id>>8)%SUFFIX.size()]+"   /   "+street
	return street

static func kind(f:Dictionary,level:int)->int:
	if level==0:return -1
	var salt:=hash(key(f,0))
	var residential:bool=f.get("zone","")=="house"
	var office:bool=f.get("zone","")=="office" or f.kind=="tower" or f.plate.style==2
	var uses:Array=RESIDENTS if residential else OFFICES if office else CREATIVE if salt%2 else VENUES
	if level==f.levels-1 and level>=3:
		return PENTHOUSE if residential or salt%3==0 else LOUNGE
	var cycle:=floori((level-1)/float(uses.size()))
	var slot:=posmod(salt+cycle*5+(level-1)*(1 if salt%3 else -1),uses.size())
	return uses[slot]

static func label(f:Dictionary,level:int)->String:
	if level==0:return "Lobby  •  Street exit"
	return NAMES[kind(f,level)]

static func number(level:int)->String:
	return "G" if level==0 else "%02d"%(level+1)

static func height(f:Dictionary,level:int)->float:
	var plate:Dictionary=f.plate
	if level>=plate.podium and plate.has("shaft"):
		return plate.shaft+(level-plate.podium)*1.34
	return plate.base.y+level*plate.pitch

static func plan(f:Dictionary,level:int)->Dictionary:
	var plate:Dictionary=f.plate
	var high:bool=level>=plate.podium
	var center:Vector3=plate.base+plate.setback if high else plate.base
	center.y=height(f,level)
	var span:Vector3=plate.upper if high else plate.size
	var out:Vector3=f.get("normal",Vector3.BACK)
	# A window run faces the same street as the ground entrance.
	var root:=Transform3D(Basis(Vector3.UP,atan2(-out.x,-out.z)),center)
	var width:float=(span.z if out.x else span.x)*.5-.175
	var depth:float=(span.x if out.x else span.z)*.5-.175
	return {"number":level,"type":kind(f,level),"seed":key(f,level),"root":root,
		"w":width,"d":depth,"finish":plate.finish,"height":center.y-plate.base.y}
