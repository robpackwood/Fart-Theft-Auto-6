extends "res://docs/overnight/fleet.gd"

func run()->void:
	if not setup():return
	for car:Node3D in g.vehicle_obstacles:
		car.hide()
	for i in 7:await process_frame
	var drain:=Vector3(3.91,0.,7.28)
	var cover:=Vector3(1.7,0.,11.5)
	var corner:=Vector3(4.5,.14,4.5)
	for key in ["StormGrates","UtilityCovers","TactileCrossingPads"]:
		var shapes:MultiMesh=g.city.get_node(key).multimesh
		var nearest:=Vector3.INF
		for index in shapes.instance_count:
			var at:=shapes.get_instance_transform(index).origin
			if at.distance_to(corner)<nearest.distance_to(corner):nearest=at
		print("DATA ",key," count ",shapes.instance_count," near ",nearest)
	await frame("inlet",drain+Vector3(-.873,.89,1.12),drain+Vector3(-.24,0.,0.),32.)
	await frame("hatch",cover+Vector3(.28,1.186,.96),cover,39.)
	await frame("crossing",corner+Vector3(-1.9,.994,-.45),corner+Vector3(.5,.10,.84),43.)
	await frame("apron",corner+Vector3(-.92,1.69,-1.184),corner+Vector3(.55,.0,.55),43.)
	await frame("pavement",Vector3(-5.57,.52,12.89),Vector3(-6.73,.17,10.48),37.)
	await frame("stops",Vector3(-9.91,1.085,11.80),Vector3(-10.445,.48,14.32),46.)
	await frame("bollard",Vector3(3.61,.284,4.116),Vector3(4.68,.28,4.76),32.)
	await frame("beacon",Vector3(4.08,2.13,1.047),Vector3(4.69,2.50,4.77),36.)
	await frame("lights",Vector3(2.648,2.56,5.489),Vector3(4.72,2.66,4.72),36.)
	await frame("lane",Vector3(1.65,1.48,14.27),Vector3(1.86,.1,9.42),56.)
	await frame("along",Vector3(3.059,1.22,10.4),Vector3(4.36,.55,4.52),53.)
	await frame("surface",Vector3(.5,.742,7.42),Vector3(-.21,0.,5.95),37.)
	await frame("stripe",Vector3(.685,.603,8.52),Vector3(.10,.045,7.53),36.)
	await frame("markings",Vector3(3.35,.72,1.88),Vector3(1.90,.01,4.60),49.)
	g.city.change_time()
	g.city.toggle_rain(g.camera)
	await frame("wetdrain",drain+Vector3(-1.28,.652,.89),drain+Vector3(-.26,0.,.06),39.)
	await frame("wethatch",cover+Vector3(-.535,.924,.95),cover,43.)
	await frame("wetstreet",Vector3(.14,1.5,13.29),Vector3(2.37,.71,5.5),51.)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.5).timeout
	if not failed:print("PASS paving_views")
	quit(int(failed))
