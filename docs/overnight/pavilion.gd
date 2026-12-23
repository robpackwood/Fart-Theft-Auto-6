extends "res://docs/overnight/streetscape.gd"

func run()->void:
	if not setup():return
	for car:Node3D in g.vehicle_obstacles:car.hide()
	for i in 4:await process_frame
	var original:bool=ProjectSettings.get_setting("application/config/version","")=="3.8.0"
	var stores:=0
	var fine:=0
	for part:MeshInstance3D in g.city.find_children("StreamlineFrontage","MeshInstance3D",true,false):
		if original:continue
		var origin:=part.global_position
		var stock:float=part.get_instance_shader_parameter("trade_display")
		if stock<.0 or stock>15. or (origin.x==-11.5 and origin.z==-11.5 and stock!=13.) or (origin.x==11.5 and origin.z==-34.5 and stock!=10.):
			push_error("Corner display at "+str(origin)+" uses "+str(stock))
			failed=true
		stores+=1
	for pattern in ["WindowBoxes*","UpperCasements"]:
		for group:MultiMeshInstance3D in g.city.find_children(pattern,"MultiMeshInstance3D",true,false):
			var batch:=group.multimesh
			for index in batch.instance_count:
				var p:=batch.get_instance_transform(index).origin
				if p.y<2.1 or maxf(absf(p.x),absf(p.z))>5.32:
					push_error("Bad window location "+str(p))
					failed=true
				fine+=1
	print("DATA ",stores," corner sets, ",fine," window details")
	if not original and (stores<2 or fine==0):failed=true
	for light in ["","dusk","night","fallback"]:
		if light=="dusk":g.city.toggle_golden_hour()
		if light=="night":
			g.city.change_time()
			g.city.toggle_rain(g.camera)
		if light=="fallback":
			RenderingServer.global_shader_parameter_set("gas_rt",false)
		await view(light+"suits",Vector3(-5.466,1.363,-6.081),Vector3(-6.991,1.192,-7.164),49.)
		await view(light+"washer",Vector3(17.429,1.512,-28.794),Vector3(16.063,1.1,-29.832),52.)
		await view(light+"corner",Vector3(-5.28,1.586,-5.728),Vector3(-6.97,1.18,-6.97),47.)
		await view(light+"return",Vector3(-4.742,1.471,-7.271),Vector3(-6.842,1.208,-7.046),41.)
		await view(light+"canopy",Vector3(-3.254,3.191,-5.127),Vector3(-7.49,2.922,-7.486),48.)
		await view(light+"terrace",Vector3(-7.89,5.521,-3.716),Vector3(-10.234,5.68,-8.369),46.)
		await view(light+"villa",Vector3(-3.273,6.523,-3.629),Vector3(-11.473,6.146,-10.446),48.)
		await view(light+"streetview",Vector3(-1.986,1.613,-3.057),Vector3(-9.429,3.89,-8.979),61.)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.5).timeout
	if not failed:print("PASS pavilion")
	quit(int(failed))
