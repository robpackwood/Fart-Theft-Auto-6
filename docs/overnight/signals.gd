extends "res://docs/overnight/streetscape.gd"

func phase(t:float)->void:
	g.city.signals.time=t
	g.city.signals.update(g.city,.0)

func run()->void:
	if not setup():return
	for car:Node3D in g.vehicle_obstacles:car.hide()
	for i in 4:await process_frame
	var control:Node3D=g.city.signals
	var origin:Vector2i=Vector2i.ZERO
	var corner:Vector3=control.walk_signs[origin][0].get_parent().get_parent().global_position
	var side:Vector3=control.walk_signs[origin][1].get_parent().get_parent().global_position
	print("DATA ",control.junctions.size()," junctions ",corner," ",side)
	for axis in 2:
		var mesh:ArrayMesh=control.fixtures[axis].mesh
		print("DATA signal ",axis," ",mesh.surface_get_array_index_len(0)/3," ",mesh.get_aabb())
	phase(.72)
	var head:=corner+Vector3.UP*2.77
	var plate:=corner+Vector3.UP*2.022
	await view("signal",Vector3(-2.11,1.56,-2.4),corner+Vector3.UP*1.77,39.)
	await view("green",corner+Vector3(-1.591,2.44,.38),head,36.)
	await view("pole",corner+Vector3(-2.637,1.48,1.776),head-Vector3(.22,.44,.0),42.)
	await view("walk",plate+Vector3(-.802,-.256,.832),plate,34.)
	await view("button",corner+Vector3(.831,1.22,.338),corner+Vector3.UP*1.31,45.)
	await view("anchor",corner+Vector3(-.48,.52,.579),corner+Vector3.UP*.254,41.)
	await view("visor",head+Vector3(.995,.243,.944),head,37.)
	await view("crosswalk",side+Vector3(-1.63,1.34,-1.276),side+Vector3.UP*2.307,54.)
	await view("soffit",corner+Vector3(-.913,1.46,1.07),corner+Vector3(-.736,3.21,0),45.)
	await view("streetlamp",corner+Vector3(-1.761,3.93,1.48),corner+Vector3(-.45,3.241,0),39.)
	phase(7.08)
	await view("amber",corner+Vector3(-1.591,2.44,.38),head,36.)
	await view("clearance",plate+Vector3(-.791,-.2,.659),plate,39.)
	phase(9.26)
	await view("red",corner+Vector3(-1.591,2.44,.38),head,36.)
	await view("wait",plate+Vector3(-.802,-.256,.832),plate,34.)
	await view("lantern",side+Vector3(.33,2.364,1.314),side+Vector3.UP*2.741,42.)
	g.city.toggle_golden_hour()
	await view("sunlit",Vector3(-2.11,1.56,-2.4),corner+Vector3.UP*1.77,39.)
	await view("sunvisor",head+Vector3(.995,.243,.944),head,37.)
	g.city.change_time()
	g.city.toggle_rain(g.camera)
	phase(2.97)
	await view("wetpole",corner+Vector3(-2.637,1.48,1.776),head-Vector3(.22,.44,.0),42.)
	await view("rainwalk",plate+Vector3(-.802,-.256,.832),plate,34.)
	await view("wetsoffit",corner+Vector3(-.913,1.46,1.07),corner+Vector3(-.736,3.21,0),45.)
	await view("rainstreet",Vector3(-2.11,1.56,-2.4),corner+Vector3.UP*1.77,39.)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.5).timeout
	if not failed:print("PASS signals")
	quit(int(failed))
