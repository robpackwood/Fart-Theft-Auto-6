extends "res://docs/overnight/sideways.gd"

func run()->void:
	if not setup():return
	for car:Node3D in g.vehicle_obstacles:car.hide()
	for person:Node3D in g.people:person.hide()
	for i in 7:await process_frame
	var shops:={}
	var windows:Node3D=g.stores.windows
	for shop:Dictionary in g.stores.registry.fronts:
		if shop.zone=="new" and shop.id==114:shops["watchmaker"]=shop
		if shop.zone in ["house","office","sign"] and not shops.has(shop.zone):
			shops[shop.zone]=shop
	for ref:Dictionary in g.city.shops_open:
		if not shops.has(ref.kind):shops[ref.kind]=ref
	print("DATA entrances ",shops.keys())
	var pose:=Transform3D.IDENTITY
	for key:String in ["house","office","sign","deli","laundry","watchmaker"]:
		if not shops.has(key):continue
		var shop:Dictionary=shops[key]
		windows.update(shop.step,{})
		var door:MeshInstance3D=shop.door
		var wall:=door.global_transform
		# Model coordinates put the hinge at x=0 and the active handle at 1.34.
		await aim("entrance"+key,wall,Vector3(1.521,1.416,3.596),Vector3(.81,1.062,.05),38.)
		if key!="watchmaker":continue
		pose=wall
		await aim("shopknob",wall,Vector3(1.028,1.304,.808),Vector3(1.345,1.067,.093),43.)
		await aim("keyway",wall,Vector3(1.621,.762,.438),Vector3(1.345,.623,.051),39.)
		await aim("rosette",wall,Vector3(1.064,.631,.538),Vector3(1.339,.791,.164),43.)
		await aim("bottomrail",wall,Vector3(.025,.731,1.34),Vector3(.81,.213,.047),38.)
		await aim("entrystep",wall,Vector3(1.523,.274,.927),Vector3(.91,.012,.047),37.)
		await aim("hingeside",wall,Vector3(.588,.987,.813),Vector3(.0,1.417,.039),42.)
		await aim("transom",wall,Vector3(.019,1.451,.987),Vector3(.84,1.894,.0),43.)
		await aim("doorpane",wall,Vector3(1.082,1.517,.919),Vector3(.404,1.36,.03),44.)
		g.stores._stock(shop)
		for angle in [7,19,33,47,68,87]:
			door.rotation_degrees.y=angle
			g.camera.position=wall*Vector3(1.13,1.61,3.21)
			windows.peek(g.stores.visit)
			await aim("swings%02d"%angle,wall,Vector3(1.13,1.61,3.21),Vector3(.793,1.03,.02),43.)
		windows.shut()
		g.stores.visit.enter_room(g.stores)
		# Keep the camera on the room side irrespective of the door orientation.
		var inside:Transform3D=g.stores.visit.global_transform.translated_local(Vector3(-.81,.15,4.006))
		await aim("reverseglass",inside,Vector3(.903,1.417,-2.61),Vector3(.813,1.04,-.03),48.)
		await aim("lobbydoor",inside,Vector3(.295,1.311,-3.29),Vector3(.81,1.235,.0),47.)
		await aim("crashbar",inside,Vector3(.134,1.423,-.981),Vector3(.831,1.024,-.13),39.)
		await aim("panicrail",inside,Vector3(1.179,1.072,-.637),Vector3(1.44,1.04,-.093),46.)
		g.stores.visit.leave_room(g.stores)
		g.stores.visit.close()
		windows.shut()
		door.rotation.y=0.
	if not shops.has("watchmaker"):failed=true
	g.city.toggle_golden_hour()
	await aim("duskbrass",pose,Vector3(2.16,1.615,1.581),Vector3(1.33,.967,.05),39.)
	g.city.change_time()
	g.city.toggle_rain(g.camera)
	await aim("entrieswet",pose,Vector3(.091,1.354,3.395),Vector3(.81,1.007,.08),38.)
	await aim("handlewet",pose,Vector3(1.772,.893,.918),Vector3(1.345,1.067,.093),42.)
	await aim("thresholdwet",pose,Vector3(-.242,.587,1.098),Vector3(.32,.179,.041),42.)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.42).timeout
	if not failed:print("PASS swinging doors")
	quit(int(failed))
