extends "res://docs/overnight/sideways.gd"
const Line:=preload("res://scripts/metro_line.gd")

func train(id:int,weather:String)->void:
	var line:Line=g.metro.tracks[id]
	var stop:=3 if id==0 else 2
	line.reset(stop,1)
	var key:=("windward" if id==0 else "crosstown")+weather
	var t:=line.car.global_transform
	var side:float=line.stations[stop].side
	var nose:=t.translated_local(Vector3(0,0,Line.LENGTH+5.103))
	var tail:=t.translated_local(Vector3(0,0,-Line.LENGTH-5.103)).rotated_local(Vector3.UP,PI)
	await aim(key+"arrival",nose,Vector3(3.153*side,1.578,4.567),Vector3(.277,1.14,-.963),49.)
	await aim(key+"head",nose,Vector3(.143,1.63,4.181),Vector3(.0,1.16,.0),41.)
	await aim(key+"cab",nose,Vector3(-1.728,1.714,1.644),Vector3(-.671,1.47,.08),41.)
	await aim(key+"lamps",nose,Vector3(1.387,.804,1.367),Vector3(.948,.609,.31),45.)
	await aim(key+"tail",tail,Vector3(-1.188,1.487,4.817),Vector3(0,1.236,.12),39.)
	line.advance(.0)
	await aim(key+"platform",t,Vector3(3.15*side,1.637,5.184),Vector3(1.37*side,1.048,-1.41),57.)
	await aim(key+"closed",t,Vector3(3.687*side,1.359,.341),Vector3(1.473*side,1.084,.0),59.)
	await aim(key+"saloon",t,Vector3(-.241,1.57,3.905),Vector3(.246,1.019,-2.131),61.)
	await aim(key+"window",t,Vector3(-.456,1.44,.854),Vector3(1.19,1.24,2.411),48.)
	await aim(key+"seating",t,Vector3(-.538,1.476,1.976),Vector3(1.084,.726,2.323),44.)
	await aim(key+"strap",t,Vector3(.144,1.546,2.518),Vector3(.768,1.882,2.925),44.)
	await aim(key+"map",t,Vector3(-.626,1.717,2.671),Vector3(1.206,2.047,2.916),41.)
	await aim(key+"interior",t,Vector3(-.676,1.212,2.626),Vector3(.482,1.331,-.701),59.)
	await aim(key+"end",t,Vector3(.417,1.58,3.118),Vector3(0,1.27,5.56),52.)
	for progress in [.393,.661]:
		line.advance(progress-line.elapsed)
		await aim(key+"slide%d"%roundi(progress*100.),t,Vector3(3.19*side,1.481,.33),Vector3(1.42*side,1.112,.0),66.)
	line.advance(.851)
	await aim(key+"open",t,Vector3(3.687*side,1.359,.341),Vector3(1.473*side,1.084,.0),59.)
	await aim(key+"through",t,Vector3(.267*side,1.67,-.093),Vector3(3.438*side,.901,.097),67.)
	# Look from the far track side so the platform never conceals the chassis.
	var sign_x:float=-side
	await aim(key+"bogie",t,Vector3(sign_x*3.116,-.107,4.345),Vector3(.828*sign_x,-.49,3.277),42.)
	await aim(key+"joint",t,Vector3(sign_x*3.658,1.465,5.736),Vector3(.67*sign_x,1.11,5.46),45.)
	await aim(key+"side",t,Vector3(8.783*sign_x,1.51,1.325),Vector3(.172*sign_x,.987,0),45.)
	await aim(key+"roof",nose,Vector3(1.697,4.916,-.583),Vector3(.0,2.44,-2.944),48.)
	await aim(key+"express",nose,Vector3(7.186*sign_x,2.979,8.794),Vector3(.139,.798,-5.167),46.)

func run()->void:
	if not setup():return
	for car:Node3D in g.vehicle_obstacles:car.hide()
	for person:Node3D in g.people:person.hide()
	for i in 6:await process_frame
	for i in 2:await train(i,"")
	g.city.toggle_golden_hour()
	await train(0,"gold")
	g.city.change_time()
	g.city.toggle_rain(g.camera)
	for i in 2:await train(i,"rain")
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.42).timeout
	if not failed:print("PASS rolling stock")
	quit(int(failed))
