extends RefCounted

const Pot := preload("res://scripts/casserole.gd")
const Book := preload("res://scripts/shop_directory.gd")
const TILE := Vector2i(1,-2)
const DOOR := Vector3(34.5,0,-28.55)
const CURB := Vector3(34.5,0,-24.92)
const RED := Color("be3031")
const GARNET := Color("7e1b29")
const INK := Color("152a33")
const TOMATO := Color("ff6845")
const GOLD := Color("e6b565")
const BUTTER := Color("fff0c5")
const PEARL := Color("fff7dd")

static func _type(city:Node3D, parent:Node3D, text:String, at:Vector3, height:float, width:float, pigment:Color, reach:=81.) -> Label3D:
	var label:Label3D = city._sign(parent,text,at,64,pigment)
	label.font = city.boulevard.display_font()
	label.outline_size = 0
	label.pixel_size = minf(height/64.,width/label.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,64).x)
	city.lettering.mount(label,reach)
	return label

static func _piece(city:Node3D, lot:Node3D, at:Vector3, size:Vector3, paint:Color, lit:=false) -> void:
	var tile:MeshInstance3D = city.block(lot,at,size,paint,false,lit)
	if not lit:
		tile.material_override = city._static_enamel(paint,.28,.33)

static func install(city:Node3D, lot:Node3D) -> void:
	lot.name = "TheDutchOven"
	city.directory.register(Book.OVEN,"HOT MEALS  •  SERVED UNDER THE COVERS",Vector2(DOOR.x,DOOR.z),Vector2.DOWN)
	city._frontage.blade(lot,"oven",GARNET)
	# A deep enamel lightbox and two tiers of raised brass edging.
	var panel := Vector3(0,2.747,4.82)
	_piece(city,lot,panel-Vector3.BACK*.15,Vector3(4.23,.867,.3),INK)
	_piece(city,lot,panel,Vector3(4.32,.826,.061),GOLD)
	_piece(city,lot,panel+Vector3.BACK*.04,Vector3(4.25,.757,.063),GARNET)
	_piece(city,lot,panel+Vector3.BACK*.076,Vector3(4.077,.648,.02),RED)
	var nameplate := _type(city,lot,Book.OVEN,panel+Vector3(0,.091,.11),.435,3.81,PEARL,159.)
	nameplate.name = "ShopNameplate"
	city.shop_nameplates.append(nameplate)
	_type(city,lot,"R E S T A U R A N T",panel+Vector3(0,-.186,.111),.135,1.68,BUTTER)
	for side:float in [-1.,1.]:
		_piece(city,lot,panel+Vector3(side*1.376,-.187,.102),Vector3(.915,.016,.016),GOLD,true)
		for j in 3:
			var at := panel+Vector3(side*2.31,.125-j*.132,-.037)
			_piece(city,lot,at,Vector3(1.20-.243*j,.109,.064),INK)
			_piece(city,lot,at+Vector3.BACK*.04,Vector3(1.125-.243*j,.055,.045),TOMATO if j!=1 else GOLD,true)
		for j in 2:
			_piece(city,lot,panel+Vector3(side*2.061,.274-j*.548,.074),Vector3(.039,.039,.018),BUTTER,true)
	# Heat makes the lid hop. Repeated fittings go into the same batches
	# as the rest of the block and the moving sculpture is a single draw.
	var pot := Pot.new().pot(1.036)
	pot.position = Vector3(0,3.187,5.045)
	pot.visibility_range_end = 133.
	pot.visibility_range_end_margin = 14.
	lot.add_child(pot)
	_piece(city,lot,Vector3(0,3.154,4.94),Vector3(1.05,.08,.776),INK)
	_piece(city,lot,Vector3(0,3.167,5.33),Vector3(1.018,.024,.009),GOLD,true)
	city.register_camera_prop(lot,pot.position+Vector3.UP*.34,Vector3(1.37,.763,1.04))
	var board := Vector3(2.53,1.297,4.716)
	_piece(city,lot,board,Vector3(.843,.79,.047),GOLD)
	_piece(city,lot,board+Vector3.BACK*.026,Vector3(.81,.76,.027),INK)
	_type(city,lot,"BED & BEANS",board+Vector3(0,.26,.044),.086,.72,Color("ffc060"),34.)
	_type(city,lot,"HOUSE SPECIAL",board+Vector3(0,.118,.044),.054,.68,Color("ffc3a8"),27.)
	_type(city,lot,"THE COMFORTER",board+Vector3(0,.035,.044),.079,.73,PEARL,30.)
	_type(city,lot,"CHILI FOR TWO",board+Vector3(0,-.095,.044),.06,.679,PEARL,27.)
	_type(city,lot,"ONE BLANKET",board+Vector3(0,-.181,.044),.06,.679,PEARL,27.)
	_type(city,lot,"NO ESCAPE",board+Vector3(0,-.271,.044),.064,.679,TOMATO,27.)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0,2.715,5.8)
	lamp.light_color = Color("ffae61")
	lamp.omni_range = 4.14
	lamp.light_energy = .768
	lamp.visible = city.night
	lot.add_child(lamp)
	city.restaurant_lights.append(lamp)
