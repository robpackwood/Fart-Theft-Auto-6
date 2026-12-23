extends "res://docs/overnight/pod_fit.gd"

# Verify that furnished upstairs windows follow the mission power grid.
func brightness()->float:
	var frame:=root.get_texture().get_image()
	var value:=.0
	var total:=0
	for y in range(320,1120,10):
		for x in range(400,2160,10):
			value+=frame.get_pixel(x,y).get_luminance()
			total+=1
	return value/total

func run()->void:
	if not setup():return
	for car:Node3D in g.vehicle_obstacles:car.hide()
	for i in 4:await process_frame
	RenderingServer.render_loop_enabled=false
	var grid:RefCounted=g.city.island
	var sites:={}
	var scores:={}
	for tile:Vector2i in grid.plates:
		var parcel:Dictionary=grid.plates[tile]
		var high:int=parcel.floors-parcel.podium
		var offset:Vector3=parcel.base
		var score:=absf(offset.length()-185.)+maxf(0.,7.-high)*13.+.6*absf(offset.z)
		if not scores.has(parcel.finish) or scores[parcel.finish]>score:
			sites[parcel.finish]=tile
			scores[parcel.finish]=score
	g.city.change_time()
	RenderingServer.global_shader_parameter_set("gas_portrait_time",.5)
	var bright:=.0
	var dimmed:=.0
	for index in [0,1,3,5,7,9,10,13,15]:
		var tile:Vector2i=sites[index]
		var parcel:Dictionary=grid.plates[tile]
		var dir:int=grid.upper_floors.facing(tile)
		var face:=Vector3.BACK.rotated(Vector3.UP,dir*PI*.5)
		var side:=Vector3.UP.cross(face)
		var depth:float=parcel.upper.x if dir%2 else parcel.upper.z
		var height:float=parcel.floors*parcel.pitch
		var aim:Vector3=parcel.base+parcel.setback+face*depth*.5+Vector3.UP*(height-4.62)
		var eye:Vector3=aim+face*6.93+side*2.33
		var key:="bay%02d"%index
		await shot(key,eye,aim,48.)
		bright+=brightness()
		RenderingServer.global_shader_parameter_set("gas_city_power",Vector4(1.,0.,0.,0.))
		await shot(key+"off",eye,aim,48.)
		dimmed+=brightness()
		RenderingServer.global_shader_parameter_set("gas_city_power",Vector4(0.,1.,1.,1.))
		if index in [1,5,9]:
			await shot(key+"up",aim+face*3.46-side*1.15-Vector3.UP*2.,aim,42.)
			await shot(key+"down",aim+face*2.73+side*1.29+Vector3.UP*2.1,aim,46.)
	print("Window brightness before blackout ",bright/9.," during ",dimmed/9.)
	if dimmed>=bright*.94:
		push_error("The blackout left the upper floors lit")
		failed=true
	await shot("avenue",Vector3(46.,4.43,-54.4),Vector3(52.,21.11,-217.1),47.)
	await shot("skyline",Vector3(98.1,39.14,60.11),Vector3(178.,25.,-46.),55.)
	await shot("bay",Vector3(-93.2,11.8,6.2),Vector3(-185.,28.,65.8),51.)
	finish()
