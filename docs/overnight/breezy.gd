extends "res://docs/overnight/sideways.gd"

func run()->void:
	if not setup():return
	for car:Node3D in g.vehicle_obstacles:car.hide()
	for person:Node3D in g.people:person.hide()
	var house:Dictionary=g.city.island.suburbs.home
	g.stores.windows.update(house.step,{})
	var wall:Transform3D=house.lot.global_transform.translated_local(Vector3(0.,0.,4.018))
	await aim("breezypines",wall,Vector3(.41,1.582,8.271),Vector3(.0,1.646,.003),41.)
	await aim("frontdoor",wall,Vector3(.438,1.484,3.55),Vector3(.0,1.221,.05),41.)
	await aim("pineslock",wall,Vector3(.81,1.245,.893),Vector3(.526,1.13,.068),44.)
	await aim("welcomehome",wall,Vector3(-.382,1.128,1.514),Vector3(.24,1.071,.044),45.)
	var crossing:RefCounted=g.stores
	crossing._stock(house)
	for angle in [35,79]:
		house.door.rotation_degrees.y=angle
		await aim("breezy%02d"%angle,wall,Vector3(-.177,1.412,3.562),Vector3(.0,1.272,.0),41.)
	house.door.rotation.y=0.
	await aim("homeinside",wall,Vector3(.285,1.326,-2.992),Vector3(.0,1.21,-.078),49.)
	await aim("insideknob",wall,Vector3(.182,1.413,-.88),Vector3(.491,1.116,-.082),42.)
	g.city.change_time()
	g.city.toggle_rain(g.camera)
	await aim("homewet",wall,Vector3(-.452,1.334,3.422),Vector3(0.,1.216,.13),42.)
	await aim("backlate",wall,Vector3(-2.66,1.629,7.348),Vector3(.14,1.748,.0),49.)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.41).timeout
	if not failed:print("PASS Breezy Pines entrance")
	quit(int(failed))
