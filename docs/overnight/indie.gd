extends "res://docs/overnight/sideways.gd"

func run()->void:
	if not setup():return
	for car:Node3D in g.vehicle_obstacles:car.hide()
	for person:Node3D in g.people:person.hide()
	for i in 7:await process_frame
	var shops:={}
	var shifted:=0
	for item:Dictionary in g.stores.registry.fronts:
		if item.zone!="new":continue
		var id:int=item.id-100
		shops[id]=item
		if item.shift!=0.:shifted+=1
	print("DATA ",shops.size()," indies ",shifted," offset ",g.city.independent_count," core")
	var frames:={}
	for id in [0,1,2,4,7,10,12,14,16,17,18,21,23,25,26,28,30,31,33,36,37,38,41,43,46,48,50,51,55,57,59,60,61,62,63]:
		var item:Dictionary=shops[id]
		g.stores.windows.update(item.step,{})
		var wall:Transform3D=item.door.get_parent().get_parent().global_transform
		wall=wall.translated_local(item.door.get_parent().position*Vector3(1,1,0))
		print("DATA store ",id," ",item.title," ",wall.origin," shift ",item.shift)
		frames[id]=wall
		await aim("indie%02d"%id,wall,Vector3(1.239,1.612,7.522),Vector3(.0,1.562,.0),41.)
	for id in [1,4,7,16,18,23,28,36,46,57,60,63]:
		g.stores.windows.update(shops[id].step,{})
		await aim("shelf%02d"%id,frames[id],Vector3(1.975,1.637,2.583),Vector3(2.61,1.296,.158),45.)
	g.city.change_time()
	g.city.toggle_rain(g.camera)
	for id in [0,2,14,25,36,43,48,57,60]:
		g.stores.windows.update(shops[id].step,{})
		await aim("strip%02d"%id,frames[id],Vector3(-1.52,1.33,6.621),Vector3(.0,1.518,.043),45.)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.45).timeout
	if not failed:print("PASS independent displays")
	quit(int(failed))
