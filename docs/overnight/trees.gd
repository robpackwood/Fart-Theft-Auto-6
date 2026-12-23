extends "res://docs/overnight/streetscape.gd"

# Use the same planting locations across builds, regardless of branch topology.
func run()->void:
	if not setup():return
	for i in 4:await process_frame
	var lots:=[[],[],[]]
	var parks:=[]
	var outside:=[]
	for part in g.city.find_children("*","GeometryInstance3D",true,false):
		if part is MultiMeshInstance3D and part.name==&"Trunks":
			var garden:=part.get_parent().get_node("GardenTree") as MultiMeshInstance3D
			if not garden or garden.multimesh.instance_count!=part.multimesh.instance_count:
				push_error("Missing backyard crowns")
				quit(1)
				return
			for j in part.multimesh.instance_count:
				var pose:Transform3D=part.global_transform*part.multimesh.get_instance_transform(j)
				if g.city.has_method("_plant_tree") and not pose.is_equal_approx(garden.global_transform*garden.multimesh.get_instance_transform(j)):
					push_error("Tree and crown transforms differ")
					quit(1)
					return
				outside.append(pose)
		elif part.material_override==g.city.bark:
			var ground:Vector3=part.global_position
			var spread:float=part.global_basis.x.length()
			if part is MultiMeshInstance3D:
				var stem:Transform3D=part.global_transform*part.multimesh.get_instance_transform(6)
				ground=stem.origin-stem.basis.y*.5
				spread=stem.basis.x.length()/.23
			if spread>1.3:parks.append(ground)
			elif spread>.55:lots[g.city._tree_profile(ground)].append(ground)
	print("DATA lots ",lots[0].size()," ",lots[1].size()," ",lots[2].size()," parks ",parks.size()," gardens ",outside.size())
	if parks.is_empty() or outside.is_empty() or lots.any(func(a):return a.is_empty()):
		push_error("Missing street, park or residential trees")
		quit(1)
		return
	parks.sort_custom(func(a,b):return a.length_squared()<b.length_squared())
	outside.sort_custom(func(a,b):return a.origin.length_squared()<b.origin.length_squared())
	print("DATA riverside ",parks.slice(0,5))
	print("DATA island ",outside.slice(0,3))
	for j in 3:
		lots[j].sort_custom(func(a,b):return a.length_squared()<b.length_squared())
		print("DATA type ",j," ",lots[j].slice(0,6))
		var a:Vector3=lots[j][0]
		var height:float=g.city.TREE_PROFILES[j].y
		await view("spray"+str(j),a+Vector3(3.15,1.31,2.37),a+Vector3.UP*1.31*height,50.)
		await view("fork"+str(j),a+Vector3(.96,.95,.947),a+Vector3.UP*1.26*height,48.)
		await view("tips"+str(j),a+Vector3(1.26,1.89*height,1.106),a+Vector3(.34,1.75*height,.41),43.)
	var town:Vector3=lots[0][0]
	await view("buttress",town+Vector3(.499,.335,.425),town+Vector3.UP*.17,43.)
	await view("treebed",town+Vector3(1.29,1.29,.615),town+Vector3.UP*.21,43.)
	await view("bark",town+Vector3(.397,.432,.324),town+Vector3.UP*.43,41.)
	await view("branches",town+Vector3(.27,.7,.29),town+Vector3.UP*1.45,66.)
	var garden:Vector3=outside[0].origin
	await view("jardins",garden+Vector3(5.51,1.61,5.67),garden+Vector3.UP*2.27,51.)
	await view("gardens",garden+Vector3(-5.61,1.61,-4.89),garden+Vector3.UP*2.27,51.)
	await view("gate",garden+Vector3(-1.31,1.75,-1.18),garden+Vector3.UP*2.21,60.)
	var river:Vector3=parks[0]
	await view("riverside",river+Vector3(5.59,1.64,5.73),river+Vector3.UP*2.14,51.)
	await view("shade",river+Vector3(1.34,1.45,-1.11),river+Vector3.UP*2.76,55.)
	g.city.toggle_golden_hour()
	await view("duskwood",town+Vector3(3.15,1.31,2.37),town+Vector3.UP*1.31,50.)
	await view("summer",river+Vector3(5.59,1.64,5.73),river+Vector3.UP*2.14,51.)
	g.city.change_time()
	g.city.toggle_rain(g.camera)
	await view("nightwood",town+Vector3(3.15,1.31,2.37),town+Vector3.UP*1.31,50.)
	await view("wetwood",town+Vector3(.96,.95,.947),town+Vector3.UP*1.26,48.)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.5).timeout
	if not failed:print("PASS tree survey")
	quit(int(failed))
