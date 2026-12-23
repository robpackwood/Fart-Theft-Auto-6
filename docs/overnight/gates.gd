extends "res://docs/overnight/sideways.gd"

func run()->void:
	if not setup():return
	for car:Node3D in g.vehicle_obstacles:car.hide()
	for n:Node3D in g.people:n.hide()
	for i in 6:await process_frame
	var c:=elevation(Vector2i(0,0),0)
	var t:=elevation(Vector2i(-1,-2),0)
	await aim("drawbridge",c,Vector3(2.671,1.692,5.52),Vector3(.0,1.643,.213),51.)
	await aim("rampart",c,Vector3(4.269,2.818,2.695),Vector3(3.628,3.046,.317))
	await aim("frontlogo",c,Vector3(-2.57,2.637,1.773),Vector3(-1.821,2.59,.528))
	await aim("frontcrown",c,Vector3(4.582,4.911,1.432),Vector3(3.638,3.54,.117),46.)
	await aim("tacobell",t,Vector3(-2.211,1.664,6.814),Vector3(-.019,2.074,.374),46.)
	await aim("tacogate",t,Vector3(-5.305,2.239,3.322),Vector3(-3.26,3.124,.363),53.)
	await aim("tacocrest",t,Vector3(-2.881,4.262,2.24),Vector3(-3.251,3.533,.58),47.)
	await aim("chime",t,Vector3(-4.792,3.751,1.913),Vector3(-3.328,3.493,.616))
	await aim("takeaway",t,Vector3(-1.49,1.521,2.904),Vector3(-.299,1.206,.082),52.)
	g.city.change_time()
	g.city.toggle_rain(g.camera)
	await aim("drivein",c,Vector3(.659,1.628,7.751),Vector3(.0,1.957,.35),45.)
	await aim("midnight",t,Vector3(-1.211,1.654,7.226),Vector3(-.045,2.021,.277),43.)
	await aim("gatewet",t,Vector3(-4.711,2.819,3.527),Vector3(-3.222,3.12,.601),47.)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.45).timeout
	if not failed:print("PASS diner fronts")
	quit(int(failed))
