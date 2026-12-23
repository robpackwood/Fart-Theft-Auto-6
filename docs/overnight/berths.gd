extends "res://docs/overnight/sideways.gd"

func landing(key:String,side:float,z:float)->void:
	var water:RefCounted=g.city.island.river
	var wall:Vector3=water._bank(side,z)
	var along:Vector3=(water._bank(side,z+2.)-water._bank(side,z-2.)).normalized()
	var out:=Vector3.UP.cross(along)*-side
	var berth:=Transform3D(Basis(out,Vector3.UP,along),wall+out*2.91-Vector3.UP*2.67)
	await aim(key+"walk",berth,Vector3(-3.29,4.28,-2.115),Vector3(-.714,.11,.158),52.)
	await aim(key+"hull",berth,Vector3(4.98,1.319,-2.653),Vector3(-.241,.402,.042),40.)
	await aim(key+"above",berth,Vector3(.311,4.812,2.31),Vector3(-.476,.283,-.113),54.)
	await aim(key+"line",berth,Vector3(-.41,1.868,-3.824),Vector3(-1.116,.611,-1.943),41.)
	await aim(key+"bow",berth,Vector3(1.51,.893,-3.644),Vector3(.094,.346,-1.545),41.)
	await aim(key+"fender",berth,Vector3(2.317,.655,-.936),Vector3(.788,.331,-.61),39.)
	await aim(key+"motor",berth,Vector3(1.373,1.43,3.387),Vector3(.427,.517,1.971),38.)
	await aim(key+"oars",berth,Vector3(.984,2.311,.997),Vector3(-.116,.361,.072),44.)
	await aim(key+"pier",berth,Vector3(-1.003,1.443,4.19),Vector3(-1.908,.611,2.104),47.)
	await aim(key+"ladder",berth,Vector3(-.842,1.637,.389),Vector3(-2.53,1.58,.0),52.)
	await aim(key+"low",berth,Vector3(3.141,.438,3.981),Vector3(.0,.423,.16),42.)
	await aim(key+"all",berth,Vector3(7.863,3.126,1.402),Vector3(-.937,1.721,-1.311),43.)

func wall(key:String,side:float,z:float)->void:
	var river:RefCounted=g.city.island.river
	var base:Vector3=river._bank(side,z)
	var along:Vector3=(river._bank(side,z+2.)-river._bank(side,z-2.)).normalized()
	var t:=Transform3D(Basis(Vector3.UP.cross(along)*-side,Vector3.UP,along),base)
	await aim(key+"post",t,Vector3(-1.455,1.605,-1.894),Vector3(.0,.884,.083),43.)
	await aim(key+"edge",t,Vector3(-1.82,1.305,-3.171),Vector3(-.046,.569,.648),39.)
	await aim(key+"street",t,Vector3(-2.419,1.64,-4.11),Vector3(-.316,1.346,5.124),51.)
	await aim(key+"base",t,Vector3(3.735,-1.142,1.503),Vector3(.061,-.759,-.078),59.)
	await aim(key+"course",t,Vector3(2.094,-1.016,1.644),Vector3(.071,-.846,1.383),51.)
	await aim(key+"lamp",t,Vector3(-.64,1.387,-.699),Vector3(.0,1.18,.0),38.)

func group(weather:String)->void:
	await landing("tender"+weather,1.,24.)
	await landing("cutter"+weather,-1.,44.)
	await landing("dory"+weather,1.,-30.)
	await wall("quaypost"+weather,-1.,-96.)
	await wall("dockwall"+weather,1.,156.)
	await wall("ropewalk"+weather,1.,-34.)

func run()->void:
	if not setup():return
	for car:Node3D in g.vehicle_obstacles:car.hide()
	for person:Node3D in g.people:person.hide()
	for i in 8:await process_frame
	if "verify" in requests and not load("res://tests/shoreline.gd").verify(g.city):
		push_error("Misaligned quay or boat")
		failed=true
	await group("")
	g.city.toggle_golden_hour()
	await group("gold")
	g.city.change_time()
	g.city.toggle_rain(g.camera)
	await group("rain")
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.42).timeout
	if not failed:print("PASS river berths")
	quit(int(failed))
