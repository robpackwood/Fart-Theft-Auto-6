extends "res://docs/overnight/streetscape.gd"

var flight:Node3D

func track(key:String,where:Vector3,aim:=Vector3.ZERO,fov:=42.)->void:
	await view(key,flight.to_global(where),flight.to_global(aim),fov)

func run()->void:
	if not setup():return
	for i in 4:await process_frame
	flight=g.city.get_node("DraftAirship")
	var orbit:RefCounted=g.city.boulevard
	orbit.advance_flight(-orbit._flight_time)
	print("DATA route ",flight.global_transform," parts ",flight.get_child_count())
	var start:=flight.global_transform
	var reference:=Vector3(-6.876205,21.93374,-70.66624)
	await view("airspawn",Vector3(.8,3.3,13.5),Vector3(2.,1.48,2.),56.)
	await view("onair",Vector3(.58,2.77,6.53),reference,32.)
	await view("station",Vector3(-3.4,1.59,-20.5),reference,39.)
	await view("airtrain",Vector3(-1.47,19.14,-52.28),reference+Vector3(0,1.52,0),45.)
	await track("airad",Vector3(8.91,-4.32,17.35))
	await track("airprofile",Vector3(.0,.42,15.62))
	await track("airfront",Vector3(17.73,1.65,7.92))
	await track("airtop",Vector3(1.69,12.42,10.48))
	await track("airreverse",Vector3(-6.84,.25,-16.58))
	await track("airtail",Vector3(-13.91,3.47,8.7),Vector3(-5.29,.0,.0))
	await track("airfin",Vector3(-10.22,2.4,4.91),Vector3(-7.1,1.7,0))
	await track("airbridge",Vector3(4.78,-3.93,5.45),Vector3(0.,-3.29,0),37.)
	await track("aircabin",Vector3(.0,-4.63,5.06),Vector3(0.,-3.35,.8),42.)
	await track("airport",Vector3(-4.09,-3.18,-4.18),Vector3(-1.57,-2.9,-1.21))
	await track("airbelly",Vector3(.0,-8.15,-8.54),Vector3(0,-1.27,0),55.)
	orbit.advance_flight(53.5)
	g.city.toggle_golden_hour()
	await track("airgold",Vector3(9.14,3.5,17.36))
	await track("airlight",Vector3(-8.86,-2.41,15.33))
	orbit.advance_flight(107.)
	g.city.change_time()
	g.city.toggle_rain(g.camera)
	await track("airnight",Vector3(3.01,-6.33,18.09))
	await track("airrain",Vector3(4.78,-3.93,5.45),Vector3(0.,-3.29,0),37.)
	orbit.advance_flight(53.5)
	if not flight.global_transform.is_equal_approx(start):
		failed=true
		push_error("Flight did not return to first position at 214 s")
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.5).timeout
	if not failed:print("PASS broadcast blimp")
	quit(int(failed))
