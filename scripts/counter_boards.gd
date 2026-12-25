extends RefCounted

# One layout for street views and walk-in service.
const T:=preload("res://scripts/air_type.gd")
var room:Node3D
const COPY:={
	"pizza":["SLICES","PANS","COMBOS","SIDES","DRINKS"],
	"coffee":["COFFEE","ICED","MILK","CAKES","EXTRAS"],
	"deli":["BREAD","CHEESE","MEATS","PICKLES","SIDES"],
	"laundry":["WASH","DRY","PRESS","TAILOR","CARE"],
	"tower":["GUESTS","OFFICES","LIFT","FLOORS","VISITS"],
	"castle":["SLIDERS","FRIES","COMBOS","SHAKES","EXTRAS"],
	"oven":["CHILI","DESSERT","SPECIALS","SIDES","TAKEOUT"],
	"bell":["TACOS","NACHOS","COMBOS","BURRITOS","DRINKS"],
	"tailor":["HEMS","REPAIRS","CUSTOM","DYE","DRY CLEAN"],
	"pranks":["POP","TOOT","THE RACK","HISS","HONK"],
	"tickets":["CITY","COAST","DEPARTURES","MARINA","RIVER"]
}
var boards:Array[Label3D]=[]
const LISTS:={
	"pizza":["Pepperoni  5|Cheese  5|Sausage  5|Veggie  5|Chili  5","Deep dish|Charge  12|Red sauce|Extra cheese|Hot peppers","Big Rear|Deal  18|Large pie|Extra gas|Free paste","Breadsticks|Garlic knots|Bean paste  7|Marinara|Ranch","Cola  2|Orange  2|Lemon  2|Root beer|Iced tea"],
	"coffee":["Short  5|Tall  7|Dark  8|Double  9|Triple  10","Cold brew|Iced mocha|Flat white|Latte|Frosty","Oat|Almond|Soy|Whole|Bean","Air biscuit|Windmill|Muffin|Eclair|Toot tart","Cream|Foam|Bean dust|Syrup|Paste  7"],
	"deli":["White|Wheat|Wry|Hoagie|Hero","Gouda|Swiss|Provolone|Brie|Cheddar","Salami|Mortadella|Ham|Pastrami|Roast beef","Dill|Sour|Pickled egg|Relish|Sauce","Slaw|Potatoes|Olives|Beans|Paste  7"],
	"laundry":["Cold|Warm|Hot|Extra hot|Run","Silk|Wool|Socks|Trousers|Underwear","Shirts|Pants|Pleats|Kilts|Curtains","Patch|Resize|Button|Hem|Zip","Fold|Fluff|Steam|Seal|Apologize"],
	"tower":["Sign in|Badge|Day pass|Catering|Lobby","Leasing|Staff|Payroll|Accounts|Insurance","Going up|Hold door|Stand back|No beans|Thank you","Atrium|Press|Trading|The board|Roof","Monday|To Friday|Nine to five|Bring ID|No gas"],
	"bell":["Soft shell  4|Crunchy  5|Fiesta  6|Extra salsa|Fire sauce","Cheese  4|Loaded  7|Extra beans|Guac  2|Pico  1","Crunchwrap|Bean bowl|Chalupa|Hot combo|Soda","Bean  5|Baja  8|Grande  9|Supreme  10|Paste  7","Cola  2|Freeze  4|Orange  2|Lemon  2|Baja  3"],
	"castle":["Single  5|Double  12|Triple  16|Pickles|Onions","Small  2|Medium  3|Large  4|Garlic  1|Ranch  1","Royal  18|Family|Classic|Extra fries|Sauce","Vanilla  5|Chocolate  6|Banana  5|Strawberry|Caramel","Paste  7|Ketchup|Hot sauce|Malt  2|Mayo"],
	"oven":["Cup  5|Bowl  8|Pot  10|Extra heat|Jalapeño","Pie  4|Pudding  6|Gelato  8|Brownie  5|Coffee  3","Comforter|Chili|Two for 18|Lunch|Dinner","Corn  2|Mac  3|Beans  2|Slaw  2|Bread  1","Tub  8|Paste  7|Combo  12|Couples  18|Lids  1"]
}
var items:Array[Label3D]=[]
var till:Label3D
var crest:Label3D
func _tag(pos:Vector3,width:float,size:float)->Label3D:
	var lab:=Label3D.new()
	lab.font=T.NARROW
	lab.font_size=80
	lab.pixel_size=size/80.
	lab.modulate=T.PAPER
	lab.outline_size=0
	lab.position=pos
	lab.set_meta("width",width)
	lab.set_meta("height",size)
	lab.double_sided=false
	lab.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	room.add_child(lab)
	return lab

func _mark(lab:Label3D,words:String)->void:
	lab.text=words
	lab.pixel_size=minf(lab.get_meta("height")/80.,lab.get_meta("width")/maxf(1.,lab.font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,80).x))

func setup(parent:Node3D)->void:
	room=parent
	for j in 5:boards.append(_tag(Vector3((j-2)*1.13,1.851,-2.283),.923,.214))
	for j in 5:
		for i in 5:items.append(_tag(Vector3((j-2)*1.13,1.666-.124*i,-2.284),.891,.101))
	crest=_tag(Vector3(0,.748,.413),1.315,.182)
	till=_tag(Vector3(.914,1.38,.063),.447,.087)
	till.modulate=T.MINT

func voltage(fraction:float)->void:
	var tint:=Color("222434").lerp(Color.WHITE,fraction)
	for label:Label3D in boards+items:label.modulate=T.PAPER*tint
	crest.modulate=T.PAPER*tint
	till.modulate=T.MINT*tint

func show_menu(shop:Dictionary)->void:
	for i in 5:_mark(boards[i],COPY[shop.kind][i])
	for i in items.size():
		items[i].visible=shop.kind in LISTS
		if items[i].visible:_mark(items[i],LISTS[shop.kind][i/5].split("|")[i%5].to_upper())
	_mark(till,"ORDER HERE" if shop.kind in ["coffee","deli","bell","castle","oven","pizza"] else "WELCOME")
	_mark(crest,shop.title)
