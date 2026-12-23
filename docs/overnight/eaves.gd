extends "res://docs/overnight/sideways.gd"

func run()->void:
	if not setup():return
	for car:Node3D in g.vehicle_obstacles:car.hide()
	for i in 6:await process_frame
	var land:RefCounted=g.city.island
	var streets:RefCounted=land.suburbs
	var row:=[streets.ADDRESS,Vector2i(-33,-3),Vector2i(-32,-3)]
	var district:=[]
	for key:Vector2i in g.city.plates:
		var loc:Dictionary=g.city.plates[key]
		if absf(g.city.camera_roofs[key]-loc.shaft-1.47)<.005:
			district.append(loc.base+Vector3.UP*(loc.shaft-.03))
	print("DATA mansard buildings ",district.size())
	if district.is_empty():
		push_error("Missing mansard roofs")
		quit(1)
		return
	var apartment:=Transform3D(Basis.IDENTITY,district[0])
	for weather in ["", "gold", "rain"]:
		if weather=="gold":g.city.toggle_golden_hour()
		if weather=="rain":
			g.city.change_time()
			g.city.toggle_rain(g.camera)
		for i in row.size():
			var tile:Vector2i=row[i]
			var offset:Vector2=land.lots[tile].get_center()
			var out:Vector3=streets.facings[tile]
			var y:float=6.257 if i==2 else 3.213
			var wall:=Transform3D(Basis(Vector3.UP.cross(out),Vector3.UP,out),Vector3(offset.x,y,offset.y))
			var side:=4.908 if i==1 else 3.284
			var name:String=["shingle","pantile","shingletall"][i]+weather
			await aim(name+"pass",wall,Vector3(7.701,3.682,8.21),Vector3(1.418,.493,1.632),46.)
			await aim(name+"edge",wall,Vector3(side+1.382,1.95,4.776),Vector3(side,.721,3.291),39.)
			await aim(name+"hill",wall,Vector3(side+.871,1.915,1.741),Vector3(side,.761,.982),43.)
			if i==0:
				await aim("frontpeak"+weather,wall,Vector3(2.327,1.03,6.247),Vector3(1.259,-.04,5.611),41.)
		await aim("chimneys"+weather,apartment,Vector3(3.236,3.021,5.338),Vector3(2.638,2.14,3.394),41.)
		await aim("ridge"+weather,apartment,Vector3(6.156,3.02,6.543),Vector3(2.517,1.584,3.823),49.)
		await aim("rooflights"+weather,apartment,Vector3(-.826,1.307,6.386),Vector3(-.049,.898,4.738),44.)
		await aim("roofstreet"+weather,apartment,Vector3(4.791,-2.671,11.972),Vector3(.0,1.,4.687),47.)
		await aim("dormer"+weather,apartment,Vector3(-1.618,1.67,10.127),Vector3(-.327,.857,4.471),44.)
		await aim("dormerbay"+weather,apartment,Vector3(1.66,1.034,6.009),Vector3(.821,.764,4.493),43.)
		await aim("dormerslate"+weather,apartment,Vector3(-1.801,1.298,5.468),Vector3(-1.185,.71,4.51),42.)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.41).timeout
	if not failed:print("PASS eaves")
	quit(int(failed))
