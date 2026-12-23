extends "res://docs/overnight/sideways.gd"
const Line:=preload("res://scripts/metro_line.gd")

func street(q:Dictionary)->Transform3D:
	var base:Basis=g.metro.tracks[q.line].base.basis
	if base.z.dot(q.out)<.0:base=base.rotated(Vector3.UP,PI)
	return Transform3D(base,q.at)

func platform(q:Dictionary)->Transform3D:
	var t:Transform3D=g.metro.tracks[q.line].base
	t.origin+=t.basis.z*Line.ROWS[q.line][q.index]
	if q.side<0:t.basis=t.basis.rotated(Vector3.UP,PI)
	return t

func run()->void:
	if not setup():return
	for car:Node3D in g.vehicle_obstacles:car.hide()
	for person:Node3D in g.people:person.hide()
	for i in 7:await process_frame
	for q:Dictionary in g.metro.stops:
		print("DATA stop ",q.name," at ",q.at," gap ",q.side*q.z," height ",q.y," side ",q.side)
	var a:Dictionary=g.metro.tracks[0].stations[3]
	var b:Dictionary=g.metro.tracks[1].stations[2]
	var c:Dictionary=g.metro.tracks[0].stations[2]
	var ca:=street(a)
	var cb:=street(b)
	var cc:=street(c)
	var road_a:float=-a.side*signf(ca.basis.x.dot(g.metro.tracks[0].base.basis.x))
	var road_b:float=-b.side*signf(cb.basis.x.dot(g.metro.tracks[1].base.basis.x))
	var sa:=platform(a)
	var sb:=platform(b)
	var sc:=platform(c)
	g.metro.tracks[0].reset(2,1)
	g.metro.tracks[1].reset(1,1)
	await aim("stationa",ca,Vector3(-1.365,1.657,4.999),Vector3(.0,1.795,1.),47.)
	await aim("stationb",cb,Vector3(.383,1.649,4.399),Vector3(.0,1.679,1.),52.)
	await aim("stationc",cc,Vector3(1.432,1.515,4.557),Vector3(.0,1.68,.974),55.)
	await aim("liftbutton",ca,Vector3(.415,1.39,1.859),Vector3(.679,1.239,1.1),37.)
	await aim("liftdoor",cb,Vector3(-.765,1.373,2.582),Vector3(-.019,1.47,1.07),45.)
	await aim("liftname",ca,Vector3(-1.258,2.23,3.228),Vector3(.051,2.722,1.21),37.)
	await aim("shaft",ca,Vector3(road_a*3.782,2.005,2.771),Vector3(road_a*.33,3.06,.405),62.)
	await aim("metrolift",cb,Vector3(road_b*3.828,1.435,5.496),Vector3(road_b*.215,3.645,.687),56.)
	await aim("firstfloor",ca,Vector3(road_a*2.849,6.321,1.368),Vector3(road_a*.471,5.819,.0),43.)
	await aim("platforma",sa,Vector3(2.206,1.66,13.213),Vector3(3.106,1.38,6.55),57.)
	await aim("platformb",sb,Vector3(2.909,1.616,-13.654),Vector3(3.155,1.316,-6.289),58.)
	await aim("hub",sc,Vector3(2.979,1.622,10.928),Vector3(2.669,1.327,4.594),59.)
	await aim("seats",sa,Vector3(2.179,1.304,1.283),Vector3(4.01,.554,.008),45.)
	await aim("seatpan",sb,Vector3(3.026,.831,-.596),Vector3(4.13,.612,-.251))
	await aim("footrest",sa,Vector3(3.213,.371,1.469),Vector3(4.011,.236,.886))
	await aim("tactile",sa,Vector3(2.489,1.206,2.487),Vector3(1.903,.017,1.913),49.)
	await aim("stepback",sb,Vector3(1.127,.719,9.076),Vector3(1.912,-.084,7.111))
	await aim("stationboard",sa,Vector3(2.347,1.639,7.652),Vector3(3.169,2.292,5.459))
	await aim("waiting",sb,Vector3(2.033,1.164,6.552),Vector3(3.269,2.418,4.688),56.)
	await aim("canopy",sa,Vector3(1.797,1.706,3.691),Vector3(3.941,2.35,2.559))
	await aim("standlight",sb,Vector3(2.154,1.329,3.255),Vector3(2.866,2.73,2.638))
	await aim("raisedroof",sa,Vector3(.256,4.736,14.53),Vector3(3.716,2.67,7.449))
	await aim("platformside",sb,Vector3(6.88,.638,3.378),Vector3(4.399,.814,.354))
	await aim("express",sc,Vector3(2.351,1.593,20.428),Vector3(1.248,1.292,15.219),53.)
	var gap:float=a.z*a.side
	await aim("metroexit",sa,Vector3(1.921,1.519,gap+.888),Vector3(4.269,1.527,gap),58.)
	await aim("upperentry",sa,Vector3(2.141,1.641,gap-.047),Vector3(4.381,2.057,gap),46.)
	await aim("liftcanopy",sa,Vector3(1.077,4.335,gap+3.365),Vector3(4.661,2.721,gap),39.)
	await aim("topbay",sa,Vector3(7.841,2.212,gap+3.485),Vector3(4.971,1.267,gap),51.)
	g.city.toggle_golden_hour()
	await aim("metrogold",ca,Vector3(1.194,1.655,5.487),Vector3(.228,1.706,.742),46.)
	await aim("lateplatform",sb,Vector3(2.719,1.572,10.23),Vector3(3.319,1.378,4.541),53.)
	g.city.change_time()
	g.city.toggle_rain(g.camera)
	await aim("metrorain",ca,Vector3(-1.42,1.509,5.327),Vector3(-.204,1.784,.644),47.)
	await aim("metrodark",cb,Vector3(.553*road_b,1.672,4.788),Vector3(.089,1.721,.817),49.)
	await aim("nightboard",sb,Vector3(2.384,1.812,7.689),Vector3(3.223,2.357,5.438))
	await aim("lasttrain",sc,Vector3(2.492,1.532,13.097),Vector3(2.894,1.363,4.81),55.)
	await aim("seatwet",sb,Vector3(1.982,1.228,-1.585),Vector3(4.01,.612,.045))
	await aim("afterservice",sa,Vector3(1.276,1.683,15.01),Vector3(3.102,1.322,7.911),52.)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.45).timeout
	if not failed:print("PASS stations")
	quit(int(failed))
