extends "res://docs/overnight/streetscape.gd"

func closest(key:String)->Transform3D:
	# Multiple benches in one lot receive generated suffixes. Walk the
	# gameplay registry so each attached prop is counted exactly once.
	var items:Array[Node3D]=[]
	for cell:Array in g.city.street_objects.cells.values():
		for prop in cell:
			if prop.kind==key:items.append(prop.root)
	if items.is_empty():
		push_error("Missing street prop "+key)
		failed=true
		return Transform3D.IDENTITY
	var near:Node3D=items[0]
	for item:Node3D in items:
		if item.global_position.length_squared()<near.global_position.length_squared():near=item
	print("DATA ",key," ",items.size()," nearest ",near.global_transform)
	return near.global_transform

func shot(key:String,pose:Transform3D,eye:Vector3,aim:Vector3,fov:=40.)->void:
	await view(key,pose*eye,pose*aim,fov)

func run()->void:
	if not setup():return
	for i in 6:await process_frame
	var bench:=closest("bench")
	var bin:=closest("bin")
	var paper:=closest("paper_rack")
	var tree:=Transform3D(Basis.IDENTITY,Vector3(-5.69,.16,-5.66))
	var palm:=Transform3D(Basis.IDENTITY,Vector3(INF,INF,INF))
	for tile:Vector2i in g.city.plates:
		if tile.x< -2 or posmod(tile.x-tile.y,3)==0:continue
		var pos:Vector3=g.city.plates[tile].base+Vector3(5.81,.16,5.84)
		if pos.length()<palm.origin.length():palm.origin=pos
	print("DATA palm site ",palm.origin)
	for car:Node3D in g.vehicle_obstacles:car.hide()
	var post:=Transform3D(Basis.IDENTITY,Vector3(-4.47,0,4.42))
	for n:Node3D in g.city.street_signs:
		if n.position.length()<7.:post=n.global_transform
	print("DATA street names ",g.city.street_signs.size()," ",post)
	await shot("names",post,Vector3(.79,1.68,2.37),Vector3(.0,2.178,.0))
	await shot("namescorner",post,Vector3(1.994,1.809,1.617),Vector3(.0,2.154,.0),32.)
	await shot("namesback",post,Vector3(-1.131,2.872,-1.498),Vector3(.0,2.212,.0),37.)
	await shot("namesfoot",post,Vector3(.34,.401,.55),Vector3(0.,.207,.0))
	await shot("namespole",post,Vector3(-.63,1.827,.352),Vector3(.0,1.923,.0),44.)
	await shot("namesdrive",post,Vector3(3.33,1.104,6.894),Vector3(.41,1.86,.0),44.)
	await shot("namesclamp",post,Vector3(.864,2.39,.428),Vector3(.536,2.194,.015),36.)
	await shot("seat",bench,Vector3(1.42,1.24,1.876),Vector3(0,.49,0))
	await shot("seatwalk",bench,Vector3(-3.65,1.62,3.16),Vector3(0.,.83,0.))
	await shot("seatarm",bench,Vector3(-1.154,.916,.394),Vector3(-.641,.611,.021))
	await shot("seatplate",bench,Vector3(.167,.941,.358),Vector3(0.,.798,-.201))
	await shot("seatback",bench,Vector3(-1.215,.992,-.443),Vector3(-.18,.741,-.212))
	await shot("seatlegs",bench,Vector3(.109,.208,.88),Vector3(.611,.239,-.006))
	await shot("binwalk",bin,Vector3(-1.64,1.582,2.527),Vector3(.0,.655,.0))
	await shot("dustbin",bin,Vector3(-.779,1.024,1.256),Vector3(.0,.606,.0))
	await shot("binlabel",bin,Vector3(-.29,.697,.88),Vector3(0.,.602,.244))
	await shot("binlid",bin,Vector3(.184,1.534,.575),Vector3(.0,.902,.023),52.)
	await shot("binhinge",bin,Vector3(.489,1.016,-.767),Vector3(.0,.741,-.163))
	await shot("paperwalk",paper,Vector3(1.97,1.531,3.547),Vector3(.0,.817,.0))
	await shot("paperbox",paper,Vector3(-.74,1.21,1.697),Vector3(.0,.645,.0),41.)
	await shot("paperprint",paper,Vector3(.162,.923,.921),Vector3(.0,.816,.255),47.)
	await shot("paperdoor",paper,Vector3(.734,.536,.846),Vector3(.124,.691,.235))
	await shot("paperhinge",paper,Vector3(-.54,.914,.576),Vector3(-.264,.823,.213))
	await shot("papertop",paper,Vector3(-.457,1.726,-.961),Vector3(0,1.014,.04))
	await shot("bedwalk",tree,Vector3(-1.227,1.473,3.66),Vector3(0.,.518,.0),43.)
	await shot("streetbed",tree,Vector3(.799,1.524,2.467),Vector3(.0,.326,.0))
	await shot("streetbededge",tree,Vector3(1.423,.624,.998),Vector3(.522,.18,.515))
	await shot("streetbedside",tree,Vector3(-.181,.31,1.87),Vector3(.0,.147,.644))
	await shot("palmsoil",palm,Vector3(1.141,1.445,1.42),Vector3(.0,.271,.0),46.)
	g.city.toggle_golden_hour()
	await shot("seatgold",bench,Vector3(-1.48,1.417,1.936),Vector3(0,.43,0))
	await shot("bingold",bin,Vector3(-.454,.71,1.55),Vector3(.0,.517,.0))
	await shot("paperdusk",paper,Vector3(.615,1.166,2.01),Vector3(.0,.651,.0))
	g.city.change_time()
	g.city.toggle_rain(g.camera)
	await shot("nameswet",post,Vector3(.79,1.68,2.37),Vector3(.0,2.178,.0))
	await shot("seatnight",bench,Vector3(1.42,1.24,1.876),Vector3(0,.49,0))
	await shot("binrain",bin,Vector3(-.779,1.024,1.256),Vector3(.0,.606,.0))
	await shot("papernight",paper,Vector3(-.74,1.21,1.697),Vector3(.0,.645,.0),41.)
	await shot("streetbedwet",tree,Vector3(.799,1.524,2.467),Vector3(.0,.326,.0))
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.5).timeout
	if not failed:print("PASS furniture")
	quit(int(failed))
