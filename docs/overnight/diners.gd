extends "res://docs/overnight/sideways.gd"

func run()->void:
	if not setup():return
	for car:Node3D in g.vehicle_obstacles:car.hide()
	for n:Node3D in g.people:n.hide()
	for i in 5:await process_frame
	var castle:=elevation(Vector2i(0,0),3)
	var bell:=elevation(Vector2i(-1,-2),2)
	var side:=elevation(Vector2i(-1,-2),1)
	var counter:=elevation(Vector2i(0,0),0)
	var total:=0
	var bell_count:=0
	for tile:Vector2i in g.city.plates:
		if (tile.x+tile.y)%3!=0:continue
		total+=1
		if posmod(tile.x-tile.y,2)==1:bell_count+=1
	print("DATA diners ",total," castle ",total-bell_count," bell ",bell_count)
	await aim("slidershop",castle,Vector3(.426,1.621,8.961),Vector3(.0,1.866,.21),42.)
	await aim("tacoshop",side,Vector3(2.69,1.561,8.87),Vector3(-.042,1.783,.221),43.)
	await aim("belltakeout",bell,Vector3(-3.827,1.603,5.496),Vector3(-1.28,1.551,.16))
	await aim("slidertile",castle,Vector3(1.007,1.559,1.212),Vector3(1.352,1.323,.017),47.)
	await aim("sliderglaze",castle,Vector3(1.034,.831,.66),Vector3(1.142,.77,.016),41.)
	await aim("sliderlow",castle,Vector3(-1.587,.452,1.378),Vector3(-1.377,.471,.032))
	await aim("tacotile",side,Vector3(-.998,1.457,1.394),Vector3(-1.298,1.251,.06),42.)
	await aim("tacoglaze",side,Vector3(-1.472,.815,.778),Vector3(-1.242,.756,.03),44.)
	await aim("slidercorner",castle,Vector3(-6.694,1.557,2.815),Vector3(-4.19,1.727,-.25),55.)
	await aim("tacocorner",side,Vector3(-5.688,1.549,2.175),Vector3(-4.319,1.531,-.183),49.)
	await aim("sliderpillar",castle,Vector3(-5.42,1.734,.892),Vector3(-4.358,1.436,-.142))
	await aim("tacopillar",side,Vector3(-5.817,2.672,1.34),Vector3(-4.371,2.59,-.12))
	await aim("sliderbadge",castle,Vector3(-2.253,2.474,1.12),Vector3(-1.533,2.544,.152))
	await aim("tacobadge",side,Vector3(-2.238,2.574,1.21),Vector3(-1.54,2.56,.152))
	await aim("sliderneon",castle,Vector3(-.59,2.069,3.115),Vector3(.0,2.511,.23))
	await aim("taconeon",bell,Vector3(-1.16,1.978,3.062),Vector3(-.111,2.478,.21))
	await aim("sliderroof",castle,Vector3(-2.78,4.022,2.838),Vector3(-.189,3.314,-.236),35.)
	await aim("sliderpeak",castle,Vector3(1.273,3.727,.823),Vector3(.923,3.472,-.058))
	await aim("sliderlip",castle,Vector3(-5.82,3.813,1.516),Vector3(-4.123,3.011,-.148))
	await aim("sliderbrow",castle,Vector3(3.582,1.742,1.861),Vector3(2.293,2.195,.173))
	await aim("tacobrow",side,Vector3(-3.282,2.201,2.019),Vector3(-2.671,2.491,.147))
	await aim("slidercounter",counter,Vector3(-.985,1.513,5.975),Vector3(.0,1.784,.286),51.)
	await aim("slidersky",castle,Vector3(9.54,6.03,7.64),Vector3(1.31,2.24,-1.814),49.)
	g.city.toggle_golden_hour()
	await aim("sliderhour",castle,Vector3(3.871,1.434,5.53),Vector3(1.363,1.658,.112))
	await aim("tacohour",side,Vector3(-4.575,1.651,4.944),Vector3(-2.152,1.641,.055))
	g.city.change_time()
	g.city.toggle_rain(g.camera)
	await aim("sliderstorm",castle,Vector3(-2.42,1.512,7.725),Vector3(.0,1.674,.218),44.)
	await aim("tacostorm",bell,Vector3(-2.988,1.599,7.663),Vector3(.0,1.637,.33),46.)
	await aim("slidersoaked",castle,Vector3(1.836,1.35,1.322),Vector3(1.271,1.134,.028))
	await aim("tacosoaked",side,Vector3(-1.087,1.052,1.225),Vector3(-1.357,1.362,.054))
	await aim("sliderlight",castle,Vector3(-2.541,2.199,2.126),Vector3(-1.03,2.473,.191))
	await aim("tacolight",side,Vector3(-2.528,2.293,2.226),Vector3(-1.071,2.503,.191))
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.45).timeout
	if not failed:print("PASS diner views")
	quit(int(failed))
