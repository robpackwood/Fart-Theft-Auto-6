extends "res://docs/overnight/streetscape.gd"

# Three street elevations per shop, facing away from the working door.
# Local +Z faces the camera, origin on the outside of the main wall.
func elevation(tile:Vector2i,face:int)->Transform3D:
	var basis:=Basis(Vector3.UP,face*PI*.5)
	return Transform3D(basis,g.city.plates[tile].base+basis*Vector3(0.,0.,4.5))

func aim(key:String,wall:Transform3D,at:Vector3,toward:Vector3,fov:float=43.)->void:
	await view(key,wall*at,wall*toward,fov)

func run()->void:
	if not setup():return
	for car:Node3D in g.vehicle_obstacles:car.hide()
	for i in 6:await process_frame
	var counts:={}
	var active:={}
	for title:Label3D in g.city.find_children("EntranceDirection","Label3D",true,false):
		var lot:Node3D=title.get_parent().get_parent()
		var tile:=Vector2i(floori(lot.position.x/g.city.BLOCK),floori(lot.position.z/g.city.BLOCK))
		var design:int=g.city._frontage.style(tile,tile.x>=2 and tile.y<=0,tile.x<=-3 and tile.y<=1,(tile.x+tile.y)%3==0)
		counts[design]=counts.get(design,0)+1
		active[tile]=active.get(tile,0)+1
	print("DATA elevations ",counts," on ",active.size()," lots")
	var resort:=elevation(Vector2i(-1,-1),1)
	var brick:=elevation(Vector2i(-2,-2),3)
	var cafe:=elevation(Vector2i(-2,0),2)
	var depot:=elevation(Vector2i(-5,0),2)
	var office:=elevation(Vector2i(2,-1),3)
	var slide:=elevation(Vector2i(0,0),3)
	var bell:=elevation(Vector2i(-1,-2),2)
	var desk:=elevation(Vector2i(-3,1),1)
	var rows:=[resort,brick,cafe,depot,office,slide,bell,desk]
	for i in rows.size():
		var mark:String=["retail","town","cafe","freight","civic","castle","bell","desk"][i]
		var wall:Transform3D=rows[i]
		await aim(mark+"lane",wall,Vector3(1.37,1.68,6.628),Vector3(.09,1.87,.12),46.)
		await aim(mark+"case",wall,Vector3(-.979,1.394,2.244),Vector3(.0,1.116,.27),47.)
		await aim(mark+"eaves",wall,Vector3(3.592,1.432,2.432),Vector3(.821,2.072,.176),38.)
	await aim("townreturn",brick,Vector3(.226,.986,1.2),Vector3(.0,.748,.292))
	await aim("retailpost",resort,Vector3(.154,1.384,1.201),Vector3(.71,1.458,.21))
	await aim("civicbase",office,Vector3(1.359,.49,1.444),Vector3(.215,.491,.336))
	await aim("castlecap",slide,Vector3(3.068,3.611,2.848),Vector3(1.072,2.748,.141))
	await aim("bellside",bell,Vector3(-1.497,2.357,2.524),Vector3(.0,2.546,.16))
	await aim("freighttrim",depot,Vector3(-.281,1.021,1.18),Vector3(.0,.731,.312))
	g.city.toggle_golden_hour()
	await aim("townside",brick,Vector3(2.99,1.551,3.682),Vector3(0.,1.338,.037))
	await aim("retaildusk",resort,Vector3(.742,1.496,2.673),Vector3(.0,1.209,.25))
	g.city.change_time()
	g.city.toggle_rain(g.camera)
	await aim("retailrain",resort,Vector3(-.728,1.409,2.437),Vector3(.0,1.169,.225))
	await aim("civicrain",office,Vector3(.932,1.514,2.58),Vector3(.0,1.192,.15))
	await aim("cafeneon",cafe,Vector3(-1.593,1.651,3.413),Vector3(.0,1.497,.19))
	await aim("castlerain",slide,Vector3(1.514,1.348,3.883),Vector3(.0,1.898,.164))
	await aim("bellrain",bell,Vector3(-.792,1.55,4.13),Vector3(.0,1.732,.32))
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.51).timeout
	if not failed:print("PASS elevations")
	quit(int(failed))
