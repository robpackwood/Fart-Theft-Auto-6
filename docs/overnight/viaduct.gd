extends "res://docs/overnight/sideways.gd"
const Line:=preload("res://scripts/metro_line.gd")

func run()->void:
	if not setup():return
	for car:Node3D in g.vehicle_obstacles:car.hide()
	for person:Node3D in g.people:person.hide()
	for i in 6:await process_frame
	var spine:=Transform3D(Basis.IDENTITY,Vector3(-23.,Line.HEIGHT[0],0))
	var upper:=Transform3D(Basis(Vector3.UP,PI*.5),Vector3(0.,Line.HEIGHT[1],-69.))
	print("DATA network ",g.metro.piers.size()," piers ",g.metro.beams.keys())
	for line in [spine,upper]:
		var marks:=[]
		for p:Vector3 in g.metro.piers:
			var at:Vector3=line.affine_inverse()*p
			if absf(at.z)<71 and absf(at.x)<6:marks.append(Vector2(at.x,at.z))
		print("DATA supports ",marks)
	var distance:=3000.
	var pier:=Transform3D.IDENTITY
	for p:Vector3 in g.metro.piers:
		if absf(p.x+18.037)>.001:continue
		if absf(p.z-11.5)<distance:
			pier.origin=p
			distance=absf(p.z-11.5)
	print("DATA pier ",pier.origin)
	await aim("elevated",pier,Vector3(-2.365,1.66,6.87),Vector3(-.09,2.854,.0),59.)
	await aim("trestle",pier,Vector3(-5.41,1.59,8.74),Vector3(-4.917,5.16,.076),58.)
	await aim("ironbase",pier,Vector3(-.683,.545,1.631),Vector3(.0,.569,-.022))
	await aim("ragbolt",pier,Vector3(-.343,.94,.708),Vector3(-.146,.677,.145))
	await aim("chevron",pier,Vector3(-.41,1.63,1.771),Vector3(.014,1.435,.13))
	await aim("web",pier,Vector3(-1.083,1.74,.736),Vector3(-.152,1.658,.0))
	await aim("bracket",pier,Vector3(-1.526,4.85,4.236),Vector3(-.849,5.972,-.041),45.)
	await aim("support",pier,Vector3(-.63,5.72,1.635),Vector3(-.121,6.495,.181))
	await aim("bridgebeam",pier,Vector3(-3.224,5.757,3.13),Vector3(-3.858,6.853,.23),46.)
	await aim("bearing",pier,Vector3(-2.644,6.536,1.629),Vector3(-3.587,7.046,.0))
	await aim("underpass",spine,Vector3(.344,-7.813,3.75),Vector3(-.336,-3.725,-3.57),59.)
	await aim("truss",spine,Vector3(.638,-4.865,5.071),Vector3(.056,-2.056,3.585),62.)
	await aim("spandrel",spine,Vector3(4.29,-2.361,4.673),Vector3(1.37,-1.861,2.841),42.)
	await aim("stringer",spine,Vector3(2.382,-2.146,3.61),Vector3(1.441,-1.946,2.832))
	await aim("trackedge",spine,Vector3(3.193,-.827,5.917),Vector3(1.776,-1.266,5.533))
	await aim("trackway",spine,Vector3(2.242,1.822,8.452),Vector3(-.339,-.939,-1.46),47.)
	await aim("sleeper",spine,Vector3(1.28,-.357,2.116),Vector3(.577,-1.094,1.784))
	await aim("fastclip",spine,Vector3(.357,-.816,1.858),Vector3(.615,-1.103,1.604))
	await aim("spikes",spine,Vector3(.119,-.697,.441),Vector3(.735,-1.126,.221))
	await aim("tread",spine,Vector3(.29,-.713,11.131),Vector3(.726,-1.,11.5))
	await aim("ballast",spine,Vector3(-.12,-.643,2.284),Vector3(-.113,-1.191,1.76))
	await aim("shortbeam",spine,Vector3(2.589,-4.491,-10.471),Vector3(.318,-2.781,-16.19),51.)
	await aim("linebase",upper,Vector3(-3.797,-14.14,13.174),Vector3(-4.948,-14.476,11.511))
	await aim("highline",upper,Vector3(-7.478,-4.811,15.576),Vector3(-.589,-2.992,6.542),52.)
	await aim("overhead",upper,Vector3(-2.167,-14.188,10.95),Vector3(.275,-5.727,-.992),62.)
	await aim("interchange",spine,Vector3(5.987,7.794,-42.373),Vector3(.0,3.154,-62.17),53.)
	g.city.toggle_golden_hour()
	await aim("eveningline",spine,Vector3(7.816,-4.88,6.824),Vector3(.114,-2.693,-2.561),46.)
	await aim("warmpier",pier,Vector3(-1.847,1.231,2.771),Vector3(.087,1.612,.157))
	g.city.change_time()
	g.city.toggle_rain(g.camera)
	await aim("wetsteel",pier,Vector3(-1.74,1.172,2.151),Vector3(.056,1.115,.08))
	await aim("nighttrain",spine,Vector3(-4.16,-7.683,4.23),Vector3(.433,-4.703,-8.352),56.)
	await aim("wettrack",spine,Vector3(-1.703,.186,3.673),Vector3(-.023,-1.079,.092),49.)
	await aim("spanlight",spine,Vector3(3.965,-2.474,7.291),Vector3(1.662,-1.467,5.28))
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.45).timeout
	if not failed:print("PASS viaduct")
	quit(int(failed))
