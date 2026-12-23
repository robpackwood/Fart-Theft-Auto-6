extends "res://docs/overnight/sideways.gd"
const River:=preload("res://scripts/river.gd")

func span(key:String,z:float,weather:String)->void:
	var ring:=absf(z)>590.
	var slope:float=(.121 if z>0. else .2) if ring else .0
	var shape:=Transform3D(Basis(Vector3(1,0,slope),Vector3.UP,Vector3.BACK),Vector3(River.AXIS,0,z))
	var w:=7.12 if ring else 6.12
	var c:=key+weather
	await aim(c+"approach",shape,Vector3(-19.94,2.243,-1.981),Vector3(4.316,2.398,.836),55.)
	await aim(c+"crossing",shape,Vector3(1.234,1.515,1.006),Vector3(9.391,1.98,w-.02),44.)
	await aim(c+"rail",shape,Vector3(-1.947,1.185,w-1.64),Vector3(.991,.661,w+.073),43.)
	await aim(c+"pier",shape,Vector3(6.24,-1.253,w+4.103),Vector3(10.751,-.47,w),47.)
	await aim(c+"soffit",shape,Vector3(-1.325,-2.165,w+8.355),Vector3(-4.135,-.324,w-.42),40.)
	await aim(c+"post",shape,Vector3(-8.632,1.632,w-1.362),Vector3(-10.8,1.015,w),41.)
	await aim(c+"river",shape,Vector3(-3.698,2.128,25.891),Vector3(.347,2.611,2.695),48.)
	await aim(c+"cap",shape,Vector3(8.01,4.823,w+2.092),Vector3(10.8,3.929,w),38.)
	await aim(c+"span",shape,Vector3(4.992,8.014,15.312),Vector3(4.332,2.137,.178),55.)
	if key=="suspend":
		await aim(c+"tower",shape,Vector3(-8.788,6.676,7.559),Vector3(-10.868,7.924,6.138),49.)
		await aim(c+"crest",shape,Vector3(-7.676,11.573,7.742),Vector3(-10.81,10.258,4.862),39.)
		await aim(c+"truss",shape,Vector3(2.437,6.138,1.197),Vector3(10.823,9.801,.0),44.)
		await aim(c+"cable",shape,Vector3(3.016,4.797,7.916),Vector3(.182,4.217,6.121),41.)
	if key=="bow":
		await aim(c+"joint",shape,Vector3(.765,5.337,8.118),Vector3(.061,4.76,w),46.)
		await aim(c+"brace",shape,Vector3(-2.15,3.042,1.88),Vector3(-4.844,3.059,w),38.)

func group(weather:String)->void:
	await span("suspend",0.,weather)
	await span("bow",-207.,weather)
	await span("channel",115.,weather)
	await span("causeway",River.NORTH,weather)
	await span("coastroad",River.SOUTH,weather)

func run()->void:
	if not setup():return
	for car:Node3D in g.vehicle_obstacles:car.hide()
	for person:Node3D in g.people:person.hide()
	if "verify" in requests and not load("res://tests/river_spans.gd").verify(g.city):
		failed=true
		push_error("Bridge span, alignment, fixture or shadow mismatch")
	for i in 8:await process_frame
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
	if not failed:print("PASS river crossings")
	quit(int(failed))
