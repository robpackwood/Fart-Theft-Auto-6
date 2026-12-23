extends "res://docs/overnight/streetscape.gd"

# Keep each camera relative to the old pole datum. The core lens, island
# spot positions, pools and collision volumes are independent of the shell.
func light(pose:Transform3D,key:String,eye:Vector3,target:Vector3,fov:float=44.)->void:
	await view(key,pose*eye,pose*target,fov)

func run()->void:
	if not setup():return
	for i in 4:await process_frame
	var inner:Array[Vector3]=[]
	var outer:Array[Transform3D]=[]
	var curves:Array[Transform3D]=[]
	for piece in g.city.lamp_lenses:
		if not piece is MultiMeshInstance3D:continue
		var draw:MultiMesh=piece.multimesh
		for j in draw.instance_count:
			var p:Vector3=(piece.global_transform*draw.get_instance_transform(j)).origin
			if absf(p.y-3.15)<.015:inner.append(p-Vector3(0.,3.15,.84))
	for piece:MultiMeshInstance3D in g.city.get_node("IslandStreets").find_children("Streetlights_*","MultiMeshInstance3D",true,false):
		var draw:MultiMesh=piece.multimesh
		for j in draw.instance_count:
			var p:Transform3D=piece.global_transform*draw.get_instance_transform(j)
			if absf(p.basis.z.x*p.basis.z.z)>.1:curves.append(p)
			else:outer.append(p)
	print("DATA core poles ",inner.size()," island ",outer.size()," curves ",curves.size())
	if inner.size()<35 or outer.size()<100 or curves.is_empty():
		push_error("Lamp census failed")
		quit(1)
		return
	inner.sort_custom(func(a,b):return a.length_squared()<b.length_squared())
	outer.sort_custom(func(a,b):return a.origin.length_squared()<b.origin.length_squared())
	curves.sort_custom(func(a,b):return a.origin.length_squared()<b.origin.length_squared())
	for j in 5:print("DATA positions ",j," ",inner[j]," ",outer[j])
	var small:=Transform3D(Basis.IDENTITY,inner[0])
	var tall:=outer[0]
	var roadside:=curves[0]
	print("DATA highway ",roadside)
	await light(small,"townpost",Vector3(-2.41,1.57,3.18),Vector3(0.,1.81,.16),49.)
	await light(small,"townglass",Vector3(-.63,2.19,1.63),Vector3(0.,3.164,.81),38.)
	await light(small,"townsupport",Vector3(-.822,3.74,1.63),Vector3(0.,3.242,.501),36.)
	await light(small,"townstud",Vector3(-.71,.5,.49),Vector3(0,.363,0),42.)
	await light(small,"townspine",Vector3(-.235,1.325,.641),Vector3(0.,1.31,0),39.)
	await light(tall,"boulevard",Vector3(-4.,1.58,6.55),Vector3(0.,2.77,1.),49.)
	await light(tall,"outreach",Vector3(-2.48,6.28,2.19),Vector3(0.,5.139,1.11),38.)
	await light(tall,"highglass",Vector3(1.271,4.1,1.87),Vector3(.0,5.27,1.819),35.)
	await light(tall,"highstud",Vector3(.52,.754,1.169),Vector3(0.,.365,.0),48.)
	await light(tall,"highpost",Vector3(.866,1.389,.61),Vector3(.0,1.504,.0),53.)
	await light(roadside,"roadside",Vector3(5.71,2.21,6.82),Vector3(.0,3.04,.0),43.)
	await light(roadside,"shoulder",Vector3(.814,6.266,3.37),Vector3(.0,5.221,1.851),40.)
	g.city.toggle_golden_hour()
	await light(small,"duskpost",Vector3(-2.41,1.57,3.18),Vector3(0.,1.81,.16),49.)
	await light(tall,"duskarm",Vector3(-2.48,6.28,2.19),Vector3(0.,5.139,1.11),38.)
	g.city.change_time()
	g.city.toggle_rain(g.camera)
	await light(small,"nightpost",Vector3(-2.41,1.57,3.18),Vector3(0.,1.81,.16),49.)
	await light(small,"nightcase",Vector3(-.63,2.19,1.63),Vector3(0.,3.164,.81),38.)
	await light(tall,"nightoutreach",Vector3(-2.48,6.28,2.19),Vector3(0.,5.139,1.11),38.)
	await light(tall,"nightglass",Vector3(1.271,4.1,1.87),Vector3(.0,5.27,1.819),35.)
	await light(roadside,"nightroadside",Vector3(5.71,2.21,6.82),Vector3(.0,3.04,.0),43.)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.5).timeout
	if not failed:print("PASS field lights")
	quit(int(failed))
