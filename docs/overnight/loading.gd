extends "res://docs/overnight/sideways.gd"
func run()->void:
	if not setup():return
	for car:Node3D in g.vehicle_obstacles:car.hide()
	for person:Node3D in g.people:person.hide()
	for i in 6:await process_frame
	var lots:Array[Transform3D]=[]
	for tile:Vector2i in g.city.plates:
		if tile.x> -3 or tile.y>1 or (tile.x+tile.y)%3==0:continue
		var at:Vector3=g.city.plates[tile].base
		print("DATA warehouse ",lots.size()," ",tile," ",at)
		lots.append(Transform3D(Basis.IDENTITY,at+Vector3(0,0,4.50)))
	for i in lots.size():
		g.stores.windows.update(lots[i].origin+Vector3.BACK*3.,{})
		await aim("goods%02d"%i,lots[i],Vector3(-.232,1.744,7.778),Vector3(.0,1.546,.0),42.)
	var a:=lots[0]
	var b:=lots[9]
	g.stores.windows.update(a.origin+Vector3(23,0,3),{})
	for item:Dictionary in g.stores.registry.fronts:
		if not item.edge.is_equal_approx(a.origin):continue
		print("DATA installed ",item.zone," ",item.title," ",item.shift," ",item.door.global_position)
		if not item.door:failed=true
	await aim("shutterbay",a,Vector3(.34,1.56,3.259),Vector3(.0,1.191,.17))
	await aim("siding",b,Vector3(1.512,.83,1.472),Vector3(.793,1.41,.104))
	await aim("consignment",b,Vector3(-2.363,1.348,2.367),Vector3(-3.157,.538,.713),47.)
	await aim("freightcase",b,Vector3(3.637,.536,2.428),Vector3(3.23,.529,.826),42.)
	await aim("cleat",a,Vector3(2.54,.413,1.636),Vector3(2.81,.516,1.034))
	await aim("stack",b,Vector3(-3.681,1.536,.859),Vector3(-3.3,.878,.66),56.)
	g.city.toggle_golden_hour()
	await aim("shipping",b,Vector3(-4.675,1.367,3.386),Vector3(-3.2,.653,.884),44.)
	g.city.change_time()
	g.city.toggle_rain(g.camera)
	await aim("casewet",a,Vector3(2.13,1.115,2.511),Vector3(3.17,.512,.791))
	await aim("loadingwet",b,Vector3(.143,1.514,4.731),Vector3(.0,1.245,.04),51.)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.45).timeout
	if not failed:print("PASS loading bay")
	quit(int(failed))
