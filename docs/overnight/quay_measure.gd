extends "res://docs/overnight/paired.gd"

# Install the old river in the same location, with a private copy of
# its shader. The rest of the city, lighting and camera remain live.
class Reference extends Node3D:
	func register_camera_prop(_city:Node3D,_point:Vector3,_size:Vector3)->void:
		pass

var reference:=Reference.new()
var original:RefCounted
var bank:Node3D

func select_candidate(upgraded:bool)->void:
	reference.visible=not upgraded
	bank.visible=upgraded

func run()->void:
	if not setup():return
	bank=g.city.get_node("River")
	g.city.add_child(reference)
	original=load("res://quay_reference/river.gd").new()
	original.build(reference)
	g.camera.fov=54.
	for i in 12:await process_frame
	RenderingServer.render_loop_enabled=false
	for wet in [false,true]:
		if wet:
			g.city.change_time()
			g.city.toggle_rain(g.camera)
		original.weather(wet)
		var label:="Storm " if wet else "Clear "
		var wall:=Vector3(original.center(24.)+original.half_width(24.),0,24.)
		await compare(label+"boat",wall+Vector3(-7.8,-1.211,-1.96),wall+Vector3(-2.81,-2.362,.51))
		await compare(label+"river",Vector3(136.,1.58,15.526),Vector3(141.,.24,44.252))
		await compare(label+"rail",wall+Vector3(2.33,1.561,-2.714),wall+Vector3(.083,1.138,.051))
		await compare(label+"driver",Vector3(161.11,2.86,44.679),Vector3(159.421,1.66,29.006))
		await compare(label+"Gust",Vector3(.8,3.30,13.5),Vector3(2.,1.48,2.))
	select_candidate(true)
	RenderingServer.render_loop_enabled=true
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.44).timeout
	if not failed:print("PASS paired quay measurements")
	quit(int(failed))
