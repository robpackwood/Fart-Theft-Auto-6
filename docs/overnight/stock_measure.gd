extends "res://docs/overnight/paired.gd"
# Change only rolling stock in a single frozen city. Interleave both
# presentations to limit the effect of background load or clock speeds.
const Line:=preload("res://scripts/metro_line.gd")
const BASE:="res://stock_reference/"

class Reference extends Node3D:
	var finish:=ShaderMaterial.new()
	var cabin:ShaderMaterial
	var glazing:=ShaderMaterial.new()
	var tail:ShaderMaterial

var reference:=Reference.new()
var originals:Array[Line]=[]

func prepare()->void:
	g.add_child(reference)
	reference.finish.shader=load(BASE+"rail_finish.gdshader")
	for key in ["concrete","texture_fleck","fabric"]:
		reference.finish.set_shader_parameter(key,g.metro.finish.get_shader_parameter(key))
	reference.cabin=reference.finish.duplicate()
	reference.cabin.set_shader_parameter("interior",true)
	reference.tail=reference.finish.duplicate()
	reference.tail.set_shader_parameter("tail",true)
	reference.glazing.shader=load(BASE+"metro_window.gdshader")
	for line:Line in g.metro.tracks:
		var old:=Line.new(line.id)
		old.stations=line.stations
		load(BASE+"metro_stock.gd").new().install(reference,old)
		old.car.transform=line.car.transform
		originals.append(old)

func select_candidate(upgraded:bool)->void:
	reference.visible=not upgraded
	for line:Line in g.metro.tracks:line.car.visible=upgraded

func run()->void:
	if not setup():return
	prepare()
	g.camera.fov=56.
	for i in 12:await process_frame
	RenderingServer.render_loop_enabled=false
	for night in [false,true]:
		if night:
			g.city.change_time()
			g.city.toggle_rain(g.camera)
			for mat in [reference.finish,reference.tail,reference.glazing]:mat.set_shader_parameter("wet",true)
		var time:="Rain" if night else "Day"
		for t:float in [.0,.5,1.]:
			var z:=lerpf(13.5,-20.5,t)
			await compare(time+" Gust "+str(t),Vector3(.8-2.2*sin(PI*t),3.3+.58*sin(TAU*t),z),Vector3(2.*cos(PI*t),1.48,z-11.5))
		var car:Transform3D=g.metro.tracks[0].car.global_transform
		await compare(time+" Windward",car*Vector3(.289,1.58,3.182),car*Vector3(-.226,.974,-1.773))
		await compare(time+" platform",car*Vector3(3.662,1.467,.547),car*Vector3(1.414,1.114,.0))
	select_candidate(true)
	RenderingServer.render_loop_enabled=true
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.42).timeout
	if not failed:print("PASS paired stock measurements")
	quit(int(failed))
