extends "res://docs/overnight/sideways.gd"

func run()->void:
	if not setup():return
	for car:Node3D in g.vehicle_obstacles:car.hide()
	for person:Node3D in g.people:person.hide()
	for i in 7:await process_frame
	var showcase:={}
	var counts:=PackedInt32Array()
	counts.resize(8)
	for entry:Dictionary in g.stores.registry.fronts:
		if entry.trade!="Apartment" and entry.zone!="office":continue
		var room:=posmod(entry.id,4)+(4 if entry.zone=="office" else 0)
		counts[room]+=1
		if not showcase.has(room) and absf(entry.shift)<.01:showcase[room]=entry
	print("DATA interiors ",counts)
	if showcase.size()!=8:failed=true
	var walls:={}
	for room:int in showcase:
		var entry:Dictionary=showcase[room]
		g.stores.windows.update(entry.step,{})
		var lot:Rect2=g.city.island.lots[g.stores.registry.grid(entry.step)]
		var width:=lot.size.y if entry.normal.x else lot.size.x
		var wall:Transform3D=entry.door.get_parent().global_transform
		walls[room]=wall
		print("DATA apartment or office ",room," ",entry.title," ",width," ",wall.origin)
		await aim("neighbour%d"%room,wall,Vector3(-.621,1.327,9.44),Vector3(0,1.734,.0),45.)
		await aim("insidebay%d"%room,wall,Vector3(width*.28,1.365,2.881),Vector3(width*.328,1.38,.0),42.)
		await aim("returnbay%d"%room,wall,Vector3(-width*.272,1.662,2.932),Vector3(-width*.34,1.337,.0),43.)
	g.city.change_time()
	g.city.toggle_rain(g.camera)
	for room:int in showcase:
		g.stores.windows.update(showcase[room].step,{})
		await aim("neighbourwet%d"%room,walls[room],Vector3(-1.041,1.398,7.778),Vector3(0.,1.487,.0),45.)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.41).timeout
	if not failed:print("PASS neighbours")
	quit(int(failed))
