extends "res://docs/overnight/pod_fit.gd"

# Compare one city block in the same build, camera and weather states.
func run()->void:
	if not setup():return
	g.city.weather.hold=180.
	var sports:Node3D
	for car:Node3D in g.vehicle_obstacles:
		if not sports and int(car.get_meta("series",-1))==2:sports=car
		car.hide()
	if not sports:
		push_error("No sports car on test route")
		quit(1)
		return
	for i in 6:await process_frame
	RenderingServer.render_loop_enabled=false
	await shot("block",Vector3(-4.94,1.64,3.68),Vector3(-11.7,2.55,-7.1),50.)
	await shot("masonry",Vector3(-9.51,1.50,-2.93),Vector3(-11.61,1.53,-6.78),41.)
	await shot("entry",Vector3(-4.82,1.58,-9.76),Vector3(-6.93,1.31,-8.46),43.)
	await shot("brick",Vector3(-5.8,2.17,-10.1),Vector3(-6.89,2.31,-9.88),49.)
	await shot("diner",Vector3(10.41,1.53,21.78),Vector3(11.45,1.51,15.70),42.)
	await shot("tower",Vector3(46.,1.78,1.55),Vector3(54.64,6.99,-9.77),62.)
	print("VIEW city and facades")
	var spot:=Vector3(1.83,0.,10.)
	sports.position=spot
	sports.rotation=Vector3.ZERO
	sports.show()
	var hub:Node3D=sports.get_meta("axles")[0]
	for axle:Node3D in sports.get_meta("axles"):
		if axle.position.x>0. and axle.position.z<0.:hub=axle
	for light:String in ["Day","Rain"]:
		if light=="Rain":
			g.city.change_time()
			g.city.toggle_rain(g.camera)
			g._update_headlights(sports)
			g.vehicle_effects.set_running_lenses(sports,true)
		await shot("street"+light,Vector3(.45,.85,4.0),Vector3(.21,.04,6.67),47.)
		await shot("cross"+light,Vector3(-1.12,.46,3.5),Vector3(-.07,.01,4.83),48.)
		await shot("road"+light,Vector3(.35,.63,7.73),Vector3(.11,.0,8.41),56.)
		await shot("auto"+light,spot+Vector3(3.88,1.306,-4.68),spot+Vector3(0,.77,0),34.)
		await shot("wheel"+light,hub.global_position+Vector3(.93,.251,-.33),hub.global_position,41.)
		if light=="Day":
			for axle:Node3D in sports.get_meta("axles"):
				if axle.position.x<0. and axle.position.z<0.:
					await shot("wheelLeft",axle.global_position+Vector3(-.97,.085,-.08),axle.global_position,44.)
		await shot("body"+light,spot+Vector3(1.64,.922,-2.99),spot+Vector3(.61,.53,-1.93),37.)
		await shot("curb"+light,Vector3(-4.01,.62,6.53),Vector3(-5.41,.1,7.95),44.)
		print("VIEW car, asphalt, curb ",light)
	finish()
