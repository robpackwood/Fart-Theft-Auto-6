extends "res://docs/overnight/sideways.gd"

# Anchor the shot to the mounting post. The print design and type can
# change without moving either camera between editions.
func run()->void:
	if not setup():return
	for car:Node3D in g.vehicle_obstacles:car.hide()
	for person:Node3D in g.people:person.hide()
	for i in 7:await process_frame
	var panels:Array[Transform3D]=[]
	var designs:={}
	for i in range(0,g.city.billboard_letters.size(),2):
		var label:Label3D=g.city.billboard_letters[i]
		var lot:Node3D=label.get_parent()
		var wall:=lot.global_transform*Transform3D(Basis.IDENTITY,Vector3(-2.65,1.88,6.58))
		if designs.has(label.text):continue
		designs[label.text]=true
		panels.append(wall)
	print("DATA ",g.city.billboard_letters.size()/2," roadside boards, ",panels.size()," designs")
	for i in panels.size():
		var wall:=panels[i]
		print("DATA print ",i," ",designs.keys()[i]," ",wall.origin)
		await aim("roadad%02d"%i,wall,Vector3(.175,-.157,2.106),Vector3(.0,-.025,.068),41.)
	var a:=panels[0]
	await aim("adstreet",a,Vector3(-2.125,-.328,4.713),Vector3(.195,-.389,.065),49.)
	await aim("admetal",a,Vector3(-1.835,-.049,-.766),Vector3(-.755,.201,-.137))
	await aim("adrim",a,Vector3(1.454,.089,.674),Vector3(.897,.282,.077))
	await aim("adbase",a,Vector3(.396,-1.439,.587),Vector3(.0,-1.587,.0))
	g.city.toggle_golden_hour()
	await aim("adgold",panels[3],Vector3(1.314,-.533,3.361),Vector3(.18,-.132,.065),39.)
	g.city.change_time()
	g.city.toggle_rain(g.camera)
	for i in panels.size():
		await aim("rainad%02d"%i,panels[i],Vector3(-.804,-.245,2.625),Vector3(-.076,-.04,.061),37.)
	await aim("adlight",a,Vector3(.156,-.035,.717),Vector3(.699,.362,.13))
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.45).timeout
	if not failed:print("PASS roadside advertising")
	quit(int(failed))
